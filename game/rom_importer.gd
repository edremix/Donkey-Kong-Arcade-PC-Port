extends RefCounted
# Offline static-data conversion. Never executes ROM instructions.
const REVISION=1
const LIMIT=2*1024*1024
var status:=""
var mutex:=Mutex.new()
func progress(value:String):
	mutex.lock();status=value;mutex.unlock()
func get_status()->String:
	mutex.lock();var value=status;mutex.unlock();return value
func hash_bytes(bytes:PackedByteArray)->String:
	var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(bytes);return hash.finish().hex_encode()
func write_json(path:String,value):
	var file=FileAccess.open(path,FileAccess.WRITE)
	if file==null:return false
	file.store_string(JSON.stringify(value));return file.get_error()==OK
func remove_owned(path:String,root:String):
	if not path.begins_with(root+"/"):return
	var dir=DirAccess.open(path)
	if dir==null:return
	for child in dir.get_files():dir.remove(child)
	for child in dir.get_directories():remove_owned(path.path_join(child),root)
	DirAccess.remove_absolute(path)
func current(root:String)->bool:
	var marker=JSON.parse_string(FileAccess.get_file_as_string(root+"/game/prepare.done")) if FileAccess.file_exists(root+"/game/prepare.done") else null
	if not marker is Dictionary or marker.get("revision")!=REVISION or not marker.get("files") is Dictionary:return false
	if marker.files.size()!=17:return false
	for name in marker.files:
		if ".." in name or name.begins_with("/"):return false
		var path=root+"/game/assets/"+name
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=marker.files[name]:return false
	return true
func import_zip(path:String,root:String)->Dictionary:
	progress("Checking ROM archive")
	var file=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>LIMIT:return {"ok":false,"error":"Cannot read archive (maximum 2 MB)."}
	var bytes=file.get_buffer(file.get_length());file.close()
	# Bound decompression using ZIP central-directory lengths before ZIPReader allocates anything.
	var end=-1
	for i in range(bytes.size()-22,maxi(-1,bytes.size()-65558),-1):
		if bytes.decode_u32(i)==0x06054b50:end=i;break
	if end<0:return {"ok":false,"error":"Not a supported ZIP archive."}
	var count=bytes.decode_u16(end+10);var offset=bytes.decode_u32(end+16)
	if count>128 or bytes.decode_u16(end+4)!=0 or bytes.decode_u16(end+6)!=0:return {"ok":false,"error":"Unsupported ZIP structure."}
	var total=0
	for i in range(count):
		if offset+46>bytes.size() or bytes.decode_u32(offset)!=0x02014b50:return {"ok":false,"error":"Damaged ZIP directory."}
		var size=bytes.decode_u32(offset+24);total+=size
		if size>65536 or total>1024*1024:return {"ok":false,"error":"Unexpected archive contents."}
		offset+=46+bytes.decode_u16(offset+28)+bytes.decode_u16(offset+30)+bytes.decode_u16(offset+32)
	var source=root+"/selected.zip";DirAccess.make_dir_recursive_absolute(root)
	var copy=FileAccess.open(source,FileAccess.WRITE)
	if copy==null:return {"ok":false,"error":"Cannot write private app data."}
	copy.store_buffer(bytes);copy.close()
	var zip=ZIPReader.new()
	if zip.open(source)!=OK:return {"ok":false,"error":"Cannot open ZIP archive."}
	var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://rom_manifest.json"))
	var chips={}
	for name in manifest:
		var matches:Array=[]
		for entry in zip.get_files():
			if entry.replace("\\","/").get_file().to_lower()==name:matches.append(entry)
		if matches.size()!=1:zip.close();return {"ok":false,"error":"Missing or duplicated chip: "+name}
		var data=zip.read_file(matches[0])
		if data.size()!=int(manifest[name].length) or hash_bytes(data)!=manifest[name].sha256:
			zip.close();return {"ok":false,"error":"Unsupported or damaged ROM chip: "+name}
		chips[name]=data
	zip.close()
	var staging=root+"/staging";remove_owned(staging,root)
	DirAccess.make_dir_recursive_absolute(staging+"/assets/music")
	progress("Converting graphics and level data")
	var rom:PackedByteArray=[]
	for name in ["c_5et_g.bin","c_5ct_g.bin","c_5bt_g.bin","c_5at_g.bin"]:rom.append_array(chips[name])
	var pixels={"sprites":decode(chips,["l_4m_b.bin","l_4n_b.bin","l_4r_b.bin","l_4s_b.bin"],16,128),"tiles":decode(chips,["v_5h_b.bin","v_3pt.bin"],8,256),"kong_poses":{},"stage_sequences":[],"palettes":[]}
	for name in {"idle":0x385c,"chest_left":0x39cf,"chest_right":0x39f7}:
		var address={"idle":0x385c,"chest_left":0x39cf,"chest_right":0x39f7}[name];var poses=[]
		for i in range(0,40,4):
			var p=address+i
			if rom[p]!=0:poses.append({"x":int(rom[p])-0x2b,"y":int(rom[p+3])-0x40,"code":rom[p+1]&127,"flip":bool(rom[p+1]&128),"palette":rom[p+2]&15})
		pixels.kong_poses[name]=poses
	for i in range(5):
		var sequence=[]
		for j in [2,3,4,5,6][i]:sequence.append(int(rom[[0x3a65,0x3a67,0x3a6a,0x3a6e,0x3a73][i]+j])-1)
		pixels.stage_sequences.append(sequence)
	for group in range(16):
		var colors=["#00000000"]
		for j in range(1,4):
			var i=group*4+j;var a=chips["c-2k.bpr"][i];var b=chips["c-2j.bpr"][i]
			var r=255-(((b>>1)&1)*33+((b>>2)&1)*71+((b>>3)&1)*151)
			var g=255-(((a>>2)&1)*33+((a>>3)&1)*71+(b&1)*151)
			var blue=255-((a&1)*85+((a>>1)&1)*170)
			colors.append("#%02x%02x%02x"%[r,g,blue])
		pixels.palettes.append(colors)
	var boards={}
	for stage in [1,2,3]:
		var records=[];var p={1:0x3b5d,2:0x3be5,3:0x3c8b}[stage]
		while rom[p]!=0xaa and p<0x3cf0:
			records.append({"id":p,"type":rom[p],"x2":int(rom[p+1])-16,"y2":rom[p+2],"x1":int(rom[p+3])-16,"y1":rom[p+4]});p+=5
		var items=[]
		for j in range(3):
			var a={1:0x3e3c,2:0x3e48,3:0x3e54}[stage]+j*4
			items.append({"x":int(rom[a])-16,"y":rom[a+3],"sprite":rom[a+1],"palette":rom[a+2],"kind":["hat","bag","umbrella"][j]})
		if stage!=2:
			var h=0x3e10 if stage==1 else 0x3e14
			for j in range(2):items.append({"x":int(rom[h+j*2])-16,"y":rom[h+j*2+1],"sprite":30,"palette":7,"kind":"hammer"})
		boards[str(stage)]={"records":records,"items":items}
	if not write_json(staging+"/assets/pixels.json",pixels) or not write_json(staging+"/assets/boards.json",{"revision":2,"boards":boards}):return {"ok":false,"error":"Not enough storage."}
	progress("Rendering music locally")
	if not render_music(chips["s_3i_b.bin"],staging+"/assets/music"):return {"ok":false,"error":"Cannot write music. Check free space."}
	write_json(staging+"/assets/import-info.json",{"format":1,"game":"Donkey Kong Arcade PC-Port by edremix","set":"dkong US","chips":manifest})
	progress("Finishing import")
	var previous=root+"/previous";var game=root+"/game"
	remove_owned(previous,root)
	if DirAccess.dir_exists_absolute(game):
		if DirAccess.rename_absolute(game,previous)!=OK:return {"ok":false,"error":"Cannot replace old data."}
	if DirAccess.rename_absolute(staging,game)!=OK:
		if DirAccess.dir_exists_absolute(previous):DirAccess.rename_absolute(previous,game)
		return {"ok":false,"error":"Cannot commit imported data."}
	DirAccess.rename_absolute(source,game+"/dkong.zip")
	var files={}
	for name in ["pixels.json","boards.json","import-info.json"]:files[name]=FileAccess.get_sha256(game+"/assets/"+name)
	for name in DirAccess.get_files_at(game+"/assets/music"):files["music/"+name]=FileAccess.get_sha256(game+"/assets/music/"+name)
	if files.size()!=17 or not write_json(game+"/prepare.done",{"revision":REVISION,"files":files}):return {"ok":false,"error":"Import incomplete. Please retry."}
	remove_owned(previous,root);progress("Ready");return {"ok":true}
func decode(chips:Dictionary,names:Array,size:int,count:int)->Array:
	var data:PackedByteArray=[]
	for name in names:data.append_array(chips[name])
	var result=[]
	for n in range(count):
		var pixels=[];pixels.resize(size*size)
		for y in range(size):
			for x in range(size):
				var bit=n*(128 if size==16 else 64)+y*8+(x%8)+(data.size()*2 if x>=8 else 0);var value=0
				for plane in range(2):
					var off=bit+(data.size()*4 if plane==0 else 0)
					value|=((data[off>>3]>>(7-(off&7)))&1)<<(1-plane)
				pixels[x*size+(size-1-y)]=value
		result.append(pixels)
	return result
func frequency(rom:PackedByteArray,code:int)->float:
	var raw=(int(rom[0x600+(code&15)*2])<<8)|rom[0x601+(code&15)*2]
	return (raw>>(4-((code>>4)&3)))*(400000.0/34)/65536
func render_music(rom:PackedByteArray,path:String)->bool:
	var patterns=[];var pointer=0x300
	for id in range(0x16):
		var bytes=[]
		while pointer<0x4cc:
			var b=rom[pointer];pointer+=1
			if b==0:break
			bytes.append(b)
		patterns.append(bytes)
	var tracks={"barrels":[1,true],"factory":[2,true],"rivets":[4,true],"warning":[5,true],"hammer":[6,true],"point":[8,true],"death":[9,false],"intro":[10,false],"intermission":[16,true],"rescue_odd":[17,true],"rescue_even":[19,true],"stage_clear":[20,true],"kong_fall":[21,true]}
	var report={"format":"ROM score rendered as PCM; approximate DAC envelope, no CPU emulator","rate":22050,"tracks":{}}
	for name in tracks:
		var notes=[];var duration=0;var bytes=patterns[tracks[name][0]];var i=0;var seconds=0.0
		while i<bytes.size():
			var a=bytes[i];i+=1
			if a<128:duration=a;a=bytes[i];i+=1
			var b=bytes[i] if a&64 else -1
			if b>=0:i+=1
			var note={"seconds":duration*(128.0*32/400000),"a":frequency(rom,a),"b":0.0 if b<0 else frequency(rom,b)}
			notes.append(note);seconds+=note.seconds
		var count=int(floor(seconds*22050+0.5));var data=PackedByteArray();data.resize(count*2)
		var phases=[0.0,0.0];var cursor=0;var elapsed=0.0
		for note in notes:
			var end=mini(count,int(floor((elapsed+note.seconds)*22050+0.5)));var start=cursor
			while cursor<end:
				var sample=0.0;var t=(cursor-start)/22050.0
				for ch in range(2):
					var hz=note.b if ch else note.a
					if hz==0:continue
					phases[ch]=fmod(phases[ch]+hz/22050,1.0)
					var index=int(floor(phases[ch]*64))&63
					sample+=(int(rom[0x6c0+index])-48)/48.0
				var envelope=0.28+0.72*exp(-t/0.16) if tracks[name][1] else 1.0
				var value=int(clamp(floor(sample*minf(1,t/0.002)*minf(1,(end-cursor)/(22050.0*0.004))*envelope*10000+0.5),-32767,32767))
				data.encode_s16(cursor*2,value);cursor+=1
			elapsed+=note.seconds
		var header=PackedByteArray();header.resize(44)
		for pair in [[0,"RIFF"],[8,"WAVEfmt "],[36,"data"]]:
			var text=pair[1].to_ascii_buffer()
			for j in text.size():header[pair[0]+j]=text[j]
		header.encode_u32(4,36+data.size());header.encode_u32(16,16);header.encode_u16(20,1);header.encode_u16(22,1);header.encode_u32(24,22050);header.encode_u32(28,44100);header.encode_u16(32,2);header.encode_u16(34,16);header.encode_u32(40,data.size())
		var file=FileAccess.open(path+"/"+name+".wav",FileAccess.WRITE)
		if file==null:return false
		file.store_buffer(header);file.store_buffer(data)
		if file.get_error()!=OK:return false
		report.tracks[name]={"pattern":tracks[name][0],"notes":notes.size(),"seconds":count/22050.0}
	return write_json(path+"/scores.json",report)
