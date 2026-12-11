extends RefCounted
## Installer builds load ROM-derived data from the installation directory.
static func path(name: String) -> String:
 var supplied=OS.get_environment("DKONG_ASSETS_DIR")
 if not supplied.is_empty():return supplied.path_join(name)
 if OS.has_feature("external_assets"):
  return OS.get_executable_path().get_base_dir().path_join("assets").path_join(name)
 return "res://assets/"+name
static func wav(name: String) -> AudioStreamWAV:
 if OS.has_feature("external_assets"):return AudioStreamWAV.load_from_file(path(name))
 return load(path(name)).duplicate()

