extends RefCounted
const DataPaths = preload("res://data_paths.gd")
## Bounded immutable history and checksummed, replace-on-success save files.
const CAPACITY = 601 # current snapshot plus 20 seconds at 30 snapshots/second
const MAGIC = "DKSTATE1"
const MAX_BYTES = 2 * 1024 * 1024
const FIELDS = ["mode","stage","level","score","lives","bonus","bonus_clock","clock","stage_clock","transition","platforms","ladders","enemies","items","rivets","player","velocity","floor_index","climbing","facing","grounded","hammer","barrel_clock","spring_clock","invincible","popups","goal_floor","lifts","round_index","jump_token","jump_enemy_count","jump_down","demo_clock","clear_duration","footstep_distance","footstep_count","stage_state"]
var capacity := CAPACITY
var history: Array[PackedByteArray] = []
var head := -1
var count := 0
var directory := DataPaths.user("states")

func _init(size: int = CAPACITY) -> void:
	capacity=maxi(2,size)
	history.resize(capacity)

func clear() -> void:
	history.clear()
	history.resize(capacity)
	head=-1
	count=0

func push(state: Dictionary) -> void:
	head=(head+1)%capacity
	history[head]=var_to_bytes(state)
	count=mini(count+1,capacity)

func previous() -> Dictionary:
	if count<2:return {}
	head=(head-1+capacity)%capacity
	count-=1
	var decoded = bytes_to_var(history[head])
	return decoded if decoded is Dictionary else {}

func seconds_available() -> float:
	return maxf(0,float(count-1)/30.0)

func digest(bytes: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish()

func slot_path(slot: int) -> String:
	return directory+"/slot"+str(slot)+".dks"

func save_slot(slot: int, state: Dictionary) -> Error:
	if slot<1 or slot>3:return ERR_INVALID_PARAMETER
	var payload := var_to_bytes(state)
	if payload.size()>MAX_BYTES:return ERR_OUT_OF_MEMORY
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error!=OK:return error
	var target := slot_path(slot)
	var temp := target+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return FileAccess.get_open_error()
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_buffer(digest(payload))
	file.store_buffer(payload)
	file.flush()
	error=file.get_error()
	file.close()
	if error!=OK:return error
	return DirAccess.rename_absolute(temp,target)

func load_slot(slot: int) -> Dictionary:
	if slot<1 or slot>3:return {"ok":false,"reason":"UNGUELTIGER SLOT"}
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):return {"ok":false,"reason":"SLOT IST LEER"}
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null:return {"ok":false,"reason":"LESEN FEHLGESCHLAGEN"}
	var size := file.get_length()
	if size<40 or size>MAX_BYTES+40:return {"ok":false,"reason":"SPIELSTAND DEFEKT"}
	if file.get_buffer(8).get_string_from_ascii()!=MAGIC:return {"ok":false,"reason":"FALSCHES FORMAT"}
	var expected := file.get_buffer(32)
	var payload := file.get_buffer(size-40)
	file.close()
	if expected!=digest(payload):return {"ok":false,"reason":"SPIELSTAND DEFEKT"}
	var decoded = bytes_to_var(payload)
	if not decoded is Dictionary or decoded.get("format",0) not in [1,2]:return {"ok":false,"reason":"FALSCHES FORMAT"}
	return {"ok":true,"state":decoded}

