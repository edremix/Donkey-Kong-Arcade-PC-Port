extends RefCounted
## The launcher entry point supplies this one root; ordinary launches keep user://.
static func user(relative: String) -> String:
 var root=OS.get_environment("DKONG_DATA_DIR")
 if root.is_empty():return "user://"+relative
 return root.path_join("user").path_join(relative)
