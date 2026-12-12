extends RefCounted
## Installer builds load ROM-derived data from the installation directory.
static func path(name: String) -> String:
 if OS.has_feature("rom_free_android"):return "user://romfree/game/assets/"+name
 var supplied=OS.get_environment("DKONG_ASSETS_DIR")
 if not supplied.is_empty():return supplied.path_join(name)
 if OS.has_feature("external_assets"):
  return OS.get_executable_path().get_base_dir().path_join("assets").path_join(name)
 return "res://assets/"+name
static func wav(name: String) -> AudioStreamWAV:
 var file=path(name)
 if OS.has_feature("external_assets") or not file.begins_with("res://"):return AudioStreamWAV.load_from_file(file)
 return load(file).duplicate()

