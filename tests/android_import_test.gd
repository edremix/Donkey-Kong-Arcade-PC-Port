extends SceneTree
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var importer=load("res://rom_importer.gd").new()
	var result=importer.import_zip(args[0],args[1])
	print(JSON.stringify(result))
	if not result.ok:quit(1);return
	if not importer.current(args[1]):push_error("Completed marker did not validate");quit(2);return
	var invalid=args[1]+"/not-a-zip.zip";var file=FileAccess.open(invalid,FileAccess.WRITE);file.store_string("not a ROM");file.close()
	if importer.import_zip(invalid,args[1]).ok:push_error("Malformed ZIP accepted");quit(3);return
	var source=ZIPReader.new();source.open(args[0])
	var bad=ZIPPacker.new();var bad_path=args[1]+"/damaged.zip";bad.open(bad_path)
	var damaged=false
	for name in source.get_files():
		var bytes=source.read_file(name)
		if not damaged and name.get_file()=="c_5et_g.bin":bytes[0]^=1;damaged=true
		bad.start_file(name);bad.write_file(bytes);bad.close_file()
	bad.close();source.close()
	if not damaged or importer.import_zip(bad_path,args[1]).ok:push_error("Damaged chip accepted");quit(4);return
	if not importer.current(args[1]):push_error("Bad selection damaged the completed import");quit(5);return
	print("ANDROID_IMPORT_TEST_OK")
	quit(0)
