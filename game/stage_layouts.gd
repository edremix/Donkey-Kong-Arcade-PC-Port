extends RefCounted
const AssetFiles = preload("res://asset_files.gd")
## Static board data decoded from the supplied US arcade ROM. Stage 1 is kept in main.gd.
var boards: Dictionary
func _init() -> void:
	boards=JSON.parse_string(FileAccess.get_file_as_string(AssetFiles.path("boards.json"))).boards

func floor_at(platforms: Array, x: float, y: float) -> int:
	for i in platforms.size():
		var p: Dictionary = platforms[i]
		if x>=p.x1-1 and x<=p.x2+1 and absf(p.y1-y)<0.1:return i
	return -1

func build(stage: int) -> Dictionary:
	var board: Dictionary = boards[str(stage)]
	var platforms: Array = []
	var ladders: Array = []
	for r in board.records:
		if int(r.type) not in [2,3,5]:continue
		platforms.append({"key":int(r.id),"x1":float(r.x1),"x2":float(r.x2),"y1":float(r.y1),"y2":float(r.y2),"belt":18.0 if int(r.type)==3 else 0.0,"style":"belt" if int(r.type)==3 else ("rivet" if int(r.type)==5 else "girder"),"motion":"fixed","dead":stage==2 and int(r.id)==0x3c85})
	platforms.sort_custom(func(a,b):return a.x1<b.x1 if a.y1==b.y1 else a.y1>b.y1)
	for p in platforms:
		if stage==1 and p.style=="belt":
			if p.y1==128:p.belt=18.0 if p.x1<0 else -18.0
			elif p.y1==208:p.motion="bottom"
			else:p.motion="kong"
	for r in board.records:
		if int(r.type) not in [0,1]:continue
		var x := float(r.x1)+1.0
		var top := minf(r.y1,r.y2)
		var bottom := maxf(r.y1,r.y2)
		var lower := floor_at(platforms,x,bottom)
		var upper := floor_at(platforms,x,top)
		if lower<0 or upper<0:continue # DK's escape ladders are drawn separately.
		ladders.append({"key":int(r.id),"x":x,"lower":lower,"upper":upper,"broken":false,"retractable":stage==1 and int(r.type)==1})
	var items: Array = board.items.duplicate(true)
	for item in items:
		var support := -1
		var distance := INF
		for i in platforms.size():
			var p: Dictionary = platforms[i]
			if item.x>=p.x1 and item.x<=p.x2 and p.y1>=item.y and p.y1-item.y<distance:
				support=i
				distance=p.y1-item.y
		item.floor=support
	var spawn := floor_at(platforms,16,232 if stage==2 else 248)
	var goal := floor_at(platforms,140,88)
	return {"platforms":platforms,"ladders":ladders,"items":items,"spawn":spawn,"goal":goal}
