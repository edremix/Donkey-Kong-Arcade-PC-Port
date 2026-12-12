extends Control
const Importer=preload("res://rom_importer.gd")
const ROOT="user://romfree"
var importer=Importer.new()
var worker:Thread
var picker:FileDialog
var status:Label
var button:Button
var native_activity
var german:=OS.get_locale_language()=="de"
func _ready():
	RenderingServer.set_default_clear_color(Color("101b2c"))
	if OS.has_feature("rom_free_android"):
		var service=preload("res://android_achievements.gd").new();service.name="AndroidAchievements";get_tree().root.add_child.call_deferred(service)
	# Recover a cancelled atomic swap before checking the completed marker.
	if not DirAccess.dir_exists_absolute(ROOT+"/game") and DirAccess.dir_exists_absolute(ROOT+"/previous"):DirAccess.rename_absolute(ROOT+"/previous",ROOT+"/game")
	if importer.current(ROOT):call_deferred("play");return
	var box=VBoxContainer.new();box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);box.offset_left=14;box.offset_right=-14;box.offset_top=22;box.offset_bottom=-16;box.add_theme_constant_override("separation",12);add_child(box)
	var title=Label.new();title.text="DONKEY KONG\nARCADE PC-PORT\n1.1.0";title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_size_override("font_size",18);box.add_child(title)
	var credit=Label.new();credit.text="by edremix";credit.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;credit.add_theme_font_size_override("font_size",12);box.add_child(credit)
	status=Label.new();status.text="Diese App enthält keine ROM.\nWähle deine eigene unterstützte US dkong.zip. Die Daten werden nur auf diesem Gerät aufbereitet." if german else "This app includes no ROM.\nSelect your supported US dkong.zip. Data is converted locally on this device."
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.add_theme_font_size_override("font_size",13);status.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(status)
	button=Button.new();button.text="ROM auswählen" if german else "Select ROM";button.custom_minimum_size.y=36;button.add_theme_font_size_override("font_size",14);button.pressed.connect(choose);box.add_child(button);button.grab_focus()
	var quit=Button.new();quit.text="Beenden" if german else "Quit";quit.add_theme_font_size_override("font_size",13);quit.custom_minimum_size.y=30;quit.pressed.connect(func():get_tree().quit());box.add_child(quit)
	picker=FileDialog.new();picker.access=FileDialog.ACCESS_FILESYSTEM;picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE;picker.use_native_dialog=true
	picker.filters=PackedStringArray(["*.zip;ZIP archive;application/zip","*;All files"]);picker.file_selected.connect(selected);add_child(picker)
	for kept in [ROOT+"/game/dkong.zip",ROOT+"/previous/dkong.zip",ROOT+"/selected.zip"]:
		if FileAccess.file_exists(kept):selected(kept);break
func choose():
	if Engine.has_singleton("JavaClassWrapper"):
		native_activity=Engine.get_singleton("JavaClassWrapper").wrap("org.edremix.dkong.MobileActivity").getInstance()
		if native_activity!=null:native_activity.chooseRom();button.disabled=true;return
	picker.popup_centered_ratio(0.9)
func selected(path:String):
	if worker!=null:return
	button.disabled=true
	worker=Thread.new();worker.start(func():return importer.import_zip(path,ROOT))
func _process(_delta):
	if native_activity!=null and worker==null:
		var state=native_activity.getRomState()
		if state==2:
			var path=native_activity.getRomPath();native_activity.clearRomResult();selected(path)
		elif state==-1:
			status.text=native_activity.getRomError();native_activity.clearRomResult();button.disabled=false;button.grab_focus()
		elif state==0:button.disabled=false
	if worker==null:return
	status.text=("ROM wird geprüft und aufbereitet …\n" if german else "Checking and converting your ROM …\n")+importer.get_status()
	if not worker.is_alive():
		var result=worker.wait_to_finish();worker=null
		if result.ok:play()
		else:status.text=("Import fehlgeschlagen:\n" if german else "Import failed:\n")+str(result.error);button.disabled=false;button.grab_focus()
func play():get_tree().change_scene_to_file("res://Main.tscn")
func _exit_tree():
	if worker!=null:worker.wait_to_finish()
