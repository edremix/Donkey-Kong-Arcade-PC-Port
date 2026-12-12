extends Node2D
const Achievements=preload("res://achievements.gd")
var achievements=Achievements.new()
var achievement_presence_clock:=0.0
const DataPaths = preload("res://data_paths.gd")
const AssetFiles = preload("res://asset_files.gd")
const RELEASE_VERSION = "1.1.0"
const Localization = preload("res://localization.gd")
const PadRouter = preload("res://pad_input.gd")
const Timeline = preload("res://timeline.gd")
const DisplayOptions = preload("res://display_options.gd")
const StageLayouts = preload("res://stage_layouts.gd")
## Independent fixed-step game. No ROM interpreter, CPU emulator or libretro dependency.
const RED = Color("e94467")
const CYAN = Color("62d9e8")
const BLUE = Color("546de8")
const GOLD = Color("e4a858")
const WHITE = Color("fff1d7")
const MARIO_COLORS = [Color.TRANSPARENT, Color("ffb855"), Color("ff0000"), Color("0000aa")]
const KONG_COLORS = [Color.TRANSPARENT, Color("a55226"), Color("efb77b"), Color("fff0c4")]
const FIRE_COLORS = [Color.TRANSPARENT, Color("f24d27"), Color("ffaf36"), Color("fff09b")]
var sprite_pixels: Array
var tile_pixels: Array
var sprite_cache := {}
var glyph_cache := {}
var rng := RandomNumberGenerator.new()
var mode := "title"
var stage := 0
var level := 1
var score := 0
var high_score := 0
var lives := 3
var bonus := 5000
var bonus_clock := 0.0
var clock := 0.0
var stage_clock := 0.0
var transition := 0.0
var accumulator := 0.0
var platforms: Array = []
var ladders: Array = []
var enemies: Array = []
var items: Array = []
var rivets: Array = []
var player := Vector2.ZERO
var velocity := Vector2.ZERO
var floor_index := 0
var climbing := -1
var facing := 1
var grounded := true
var hammer := 0.0
var barrel_clock := 0.0
var spring_clock := 0.0
var invincible := 0.0
var jump_down := false
var touch_points := {}
var mouse_held := false
var paused := false
var sound_on := true
var audio: AudioStreamPlayer
var sounds := {}
var popups: Array = []
var self_test := false
var auto_demo := false
var demo_clock := 0.0
var goal_floor := 0
var lifts: Array = []
var kong_poses := {}
var rom_palettes: Array = []
var stage_sequences: Array = []
var round_index := 0
var jump_token := 0
var jump_enemy_count := 0
var show_touch := false
var pad = PadRouter.new()
var music: AudioStreamPlayer
var music_tracks := {}
var music_key := ""
var effect_players: Array[AudioStreamPlayer] = []
var effect_cursor := 0
var clear_duration := 2.6
var walk_voice: AudioStreamPlayer
var footstep_distance := 8.0
var footstep_count := 0
var timeline = Timeline.new()
var history_tick := 0
var is_rewinding := false
var state_menu := false
var selected_slot := 1
var slot_info: Array = []
var toast := ""
var toast_time := 0.0
var pending_audio := {}
var layouts = StageLayouts.new()
var stage_state := {}
var display_options = DisplayOptions.new()

func _ready() -> void:
	achievements.emit=func(message):
		if OS.has_feature("rom_free_android"):
			var mobile=get_node_or_null("/root/AndroidAchievements")
			if mobile!=null:mobile.send_message(message)
		elif OS.get_environment("DKONG_ACH_BRIDGE")=="1":print("DKACH:"+JSON.stringify(message))
	for argument in OS.get_cmdline_user_args():
		if argument in ["--self-test","--demo"] or argument.begins_with("--stage="):achievements.assisted("debug")
	DisplayServer.window_set_title("Donkey Kong "+RELEASE_VERSION)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display_options.load_settings()
	display_options.mobile_preview="--mobile-preview" in OS.get_cmdline_user_args()
	if "--touch" in OS.get_cmdline_user_args():display_options.input_mode=1
	show_touch = OS.has_feature("mobile")
	apply_screen_layout()
	pad.load_profiles()
	pad.poll()
	Input.joy_connection_changed.connect(_on_pad_connection)
	var data = JSON.parse_string(FileAccess.get_file_as_string(AssetFiles.path("pixels.json")))
	sprite_pixels = data.sprites
	tile_pixels = data.tiles
	kong_poses = data.kong_poses
	stage_sequences = data.stage_sequences
	for palette in data.palettes:
		var colors: Array = []
		for color in palette: colors.append(Color(color))
		rom_palettes.append(colors)
	rng.seed = 1981
	var save := ConfigFile.new()
	if save.load(DataPaths.user("scores.cfg")) == OK:
		high_score = save.get_value("game", "high_score", 0)
	for i in 4:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -15
		add_child(voice)
		effect_players.append(voice)
	audio = effect_players[0]
	music = AudioStreamPlayer.new()
	music.volume_db = -10
	add_child(music)
	walk_voice=AudioStreamPlayer.new()
	walk_voice.volume_db=-7
	walk_voice.stream=procedural_walk()
	add_child(walk_voice)
	make_sounds()
	load_music()
	setup_stage()
	var args := OS.get_cmdline_user_args()
	if "--touch" in args:
		show_touch = true
		apply_screen_layout()
	self_test = "--self-test" in args
	refresh_slots()
	auto_demo = "--demo" in args
	if self_test:
		call_deferred("run_tests")
	elif auto_demo:
		start_game()
	for arg in args:
		if arg.begins_with("--stage="):
			start_game()
			stage = clampi(int(arg.split("=")[1]), 0, 3)
			setup_stage()
			mode = "play"
			invincible = 0
		if arg.begins_with("--capture="):
			capture_later(arg.substr(10))
	if "--state-menu" in args:state_menu=true
	if "--display-menu" in args:display_options.toggle(self)
	if "--hd" in args:display_options.hd=true
	if "--english" in args:display_options.language=1
	if "--german" in args:display_options.language=0
	for arg in args:
		if arg.begins_with("--ratio="):
			display_options.ratio=clampi(int(arg.substr(8)),0,4)
			apply_screen_layout()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():display_options.toggle(self)

func apply_screen_layout() -> void:
	display_options.apply(self)

func capture_later(path: String) -> void:
	await get_tree().create_timer(3.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()

func make_sounds() -> void:
	for kind in ["jump", "point", "die", "start", "hammer", "win"]:
		var rate := 22050
		var duration: float = {"jump":0.17,"point":0.1,"die":0.8,"start":0.6,"hammer":0.16,"win":0.85}[kind]
		var bytes := PackedByteArray()
		bytes.resize(int(duration * rate) * 2)
		for i in range(bytes.size() / 2):
			var t := float(i) / rate
			var f := 440.0
			match kind:
				"jump": f = 250.0 + 1050.0 * t
				"point": f = 1100.0
				"die": f = 600.0 - 550.0 * t / duration
				"hammer": f = 140.0 + 90.0 * sin(t * 140.0)
				"start", "win": f = [262.0,330.0,392.0,523.0][mini(3, int(t * 6))]
			var envelope := minf(1.0, t * 70.0) * (1.0 - t / duration)
			var sample := int((1.0 if sin(TAU * f * t) > 0 else -1.0) * 11000.0 * envelope)
			bytes.encode_s16(i * 2, sample)
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = rate
		stream.data = bytes
		sounds[kind] = stream

func sfx(kind: String) -> void:
	if sound_on and not self_test:
		var voice: AudioStreamPlayer = effect_players[effect_cursor]
		for candidate in effect_players:
			if not candidate.playing:
				voice=candidate
				break
		effect_cursor=(effect_cursor+1)%effect_players.size()
		voice.stream = sounds[kind]
		voice.play()

func load_music() -> void:
	for key in ["barrels","factory","rivets","warning","hammer","point","death","intro","intermission","rescue_odd","rescue_even","stage_clear","kong_fall"]:
		var track: AudioStreamWAV = AssetFiles.wav("music/"+key+".wav")
		if key in ["barrels","factory","rivets","warning","hammer"]:
			track.loop_mode=AudioStreamWAV.LOOP_FORWARD
			track.loop_begin=0
			track.loop_end=track.data.size()/2
		music_tracks[key]=track
	sounds.point=music_tracks.point

func desired_music() -> String:
	if mode=="intro":return "intro"
	if mode=="intermission":return "intermission"
	if mode=="clear":
		if stage==3 and clear_duration-transition<music_tracks.kong_fall.get_length():return "kong_fall"
		if stage==3:return "rescue_odd" if level%2==1 else "rescue_even"
		return "stage_clear"
	if mode=="dead":return "death" if transition<=1.4 else ""
	if mode!="play":return ""
	if hammer>0:return "hammer"
	if bonus<1000:return "warning"
	return ["barrels","factory","","rivets"][stage]

func update_music() -> void:
	if is_rewinding:
		stop_transient_audio()
		music.stop()
		return
	var wanted := desired_music()
	if not pending_audio.is_empty():
		music.stop()
		music_key=""
		if pending_audio.get("track","")==wanted:
			music_key=wanted
			if not wanted.is_empty() and pending_audio.get("playing",false) and not self_test:
				music.stream=music_tracks[wanted]
				music.play(float(pending_audio.get("position",0.0)))
		pending_audio.clear()
	if wanted!=music_key:
		music_key=wanted
		music.stop()
		if not wanted.is_empty() and not self_test:
			music.stream=music_tracks[wanted]
			music.play()
	music.stream_paused=paused or not sound_on or pad.calibrating or state_menu
	for voice in effect_players:voice.stream_paused=paused or not sound_on or pad.calibrating or state_menu
	walk_voice.stream_paused=paused or not sound_on or pad.calibrating or state_menu

func stop_transient_audio() -> void:
	for voice in effect_players:voice.stop()
	if is_instance_valid(walk_voice):walk_voice.stop()

func capture_state() -> Dictionary:
	var fields := {}
	for field in Timeline.FIELDS:
		var value = get(field)
		fields[field]=value.duplicate(true) if value is Array or value is Dictionary else value
	var wanted := desired_music()
	var audio_state := {"track":wanted,"position":music.get_playback_position() if wanted==music_key else 0.0,"playing":music.playing if wanted==music_key else not wanted.is_empty()}
	if not pending_audio.is_empty():audio_state=pending_audio.duplicate(true)
	return {"format":2,"layout_revision":2,"fields":fields,"rng_seed":rng.seed,"rng_state":rng.state,"music":audio_state}

func compatible_state(state: Dictionary) -> Dictionary:
	if state.get("format",0)==1 and state.get("fields") is Dictionary and state.fields.get("stage",-1)==0:
		var migrated := state.duplicate(true)
		migrated.format=2
		migrated.layout_revision=2
		migrated.fields.stage_state={}
		return migrated
	return state

func valid_state(state: Dictionary) -> bool:
	state=compatible_state(state)
	if state.get("format",0)!=2 or state.get("layout_revision",0)!=2 or not state.get("fields") is Dictionary:return false
	var fields: Dictionary = state.fields
	for field in Timeline.FIELDS:
		if not fields.has(field) or typeof(fields[field])!=typeof(get(field)):return false
	if fields.mode not in ["intro","intermission","ready","play","dead","clear","over"]:return false
	if fields.stage<0 or fields.stage>3 or fields.level<1 or fields.level>100000:return false
	if fields.platforms.is_empty() or fields.platforms.size()>64 or fields.ladders.size()>64 or fields.enemies.size()>256:return false
	if fields.floor_index<0 or fields.floor_index>=fields.platforms.size() or fields.goal_floor<0 or fields.goal_floor>=fields.platforms.size():return false
	if fields.climbing < -1 or fields.climbing>=fields.ladders.size():return false
	if not fields.player.is_finite() or not fields.velocity.is_finite():return false
	for p in fields.platforms:
		if not p is Dictionary:return false
		for key in ["x1","x2","y1","y2","belt"]:
			if not p.get(key) is float and not p.get(key) is int:return false
			if not is_finite(float(p[key])):return false
		if p.x2<=p.x1:return false
	for l in fields.ladders:
		if not l is Dictionary or not l.get("lower") is int or not l.get("upper") is int:return false
		if l.lower<0 or l.upper<0 or l.lower>=fields.platforms.size() or l.upper>=fields.platforms.size():return false
		if not l.has("x") or not l.get("broken") is bool:return false
	if not state.get("rng_state") is int or not state.get("rng_seed") is int or not state.get("music") is Dictionary:return false
	if not state.music.get("track") is String or not state.music.get("playing") is bool:return false
	if state.music.track!="" and not music_tracks.has(state.music.track):return false
	if not state.music.get("position") is float and not state.music.get("position") is int:return false
	if not is_finite(float(state.music.position)) or state.music.position<0:return false
	return true

func restore_state(state: Dictionary) -> bool:
	state=compatible_state(state)
	if not valid_state(state):return false
	achievements.assisted("state_restore")
	achievements.restored()
	for field in Timeline.FIELDS:
		var value = state.fields[field]
		set(field,value.duplicate(true) if value is Array or value is Dictionary else value)
	rng.seed=state.rng_seed
	rng.state=state.rng_state
	high_score=maxi(high_score,score)
	pending_audio=state.music.duplicate(true)
	stop_transient_audio()
	return true

func reset_history() -> void:
	timeline.clear()
	history_tick=0
	is_rewinding=false
	if mode not in ["title","over"]:timeline.push(capture_state())

func advance_frame(dt: float, c: Vector3, rewind_held: bool) -> void:
	if state_menu or pad.calibrating or display_options.opened:return
	if rewind_held and timeline.count>0:
		if not is_rewinding:
			toast_time=0
			achievements.assisted("rewind")
		is_rewinding=true
		var previous: Dictionary = timeline.previous()
		if not previous.is_empty():restore_state(previous)
		return
	if is_rewinding:
		is_rewinding=false
		jump_down=c.z>0
		history_tick=0
	if paused:return
	tick(dt,c)
	if mode not in ["title","over"]:
		history_tick+=1
		if history_tick>=2:
			history_tick=0
			timeline.push(capture_state())

func rewind_requested() -> bool:
	if Input.is_physical_key_pressed(KEY_R):return true
	pad.poll()
	if pad.active_device>=0 and pad.states.has(pad.active_device):
		if pad.states[pad.active_device].buttons.get(JOY_BUTTON_LEFT_SHOULDER,false):return true
	for p in touch_points.values():
		if p.y>=322 and p.x<56:return true
	return false

func notify(message: String) -> void:
	toast=message
	toast_time=2.0

func refresh_slots() -> void:
	slot_info.clear()
	for slot in range(1,4):
		var result: Dictionary = timeline.load_slot(slot)
		if result.ok and valid_state(result.state):
			slot_info.append({"ok":true,"stage":result.state.fields.stage,"level":result.state.fields.level,"score":result.state.fields.score})
		else:slot_info.append({"ok":false,"reason":"ALTE VERSION" if result.ok and result.state.get("format",0)==1 else result.get("reason","SPIELSTAND DEFEKT")})

func save_current_slot() -> bool:
	if mode in ["title","over"]:
		notify("KEIN SPIEL ZUM SPEICHERN")
		return false
	var error: Error = timeline.save_slot(selected_slot,capture_state())
	if error!=OK:
		notify("SPEICHERN FEHLGESCHLAGEN")
		return false
	achievements.assisted("save_state")
	refresh_slots()
	notify("SLOT "+str(selected_slot)+" GESPEICHERT")
	return true

func load_current_slot() -> bool:
	var result: Dictionary = timeline.load_slot(selected_slot)
	if not result.ok:
		notify(result.reason)
		return false
	if not restore_state(result.state):
		notify("ALTES LEVELFORMAT" if result.state.get("format",0)==1 else "SPIELSTAND DEFEKT")
		return false
	achievements.loaded()
	state_menu=false
	paused=true
	touch_points.clear()
	mouse_held=false
	jump_down=true
	reset_history()
	notify("SLOT "+str(selected_slot)+" GELADEN")
	return true

func toggle_state_menu() -> void:
	if pad.calibrating:return
	state_menu=not state_menu
	if state_menu:
		is_rewinding=false
		refresh_slots()
	else:jump_down=controls().z>0

func close_state_menu() -> void:
	state_menu=false
	jump_down=controls().z>0

func _on_pad_connection(device: int, connected: bool) -> void:
	var was_active: bool = pad.active_device==device
	pad.connected(device,connected)
	if was_active and not connected and mode=="play":paused=true

func start_game() -> void:
	if OS.has_feature("rom_free_android"):Engine.set_meta("dk_credit_started",true)
	achievements.new_credit()
	stage = 0
	level = 1
	round_index = 0
	score = 0
	lives = 3
	paused = false
	setup_stage()
	mode = "intro"
	transition = music_tracks.intro.get_length()+0.1
	state_menu=false
	reset_history()

func beam(x1: float, y1: float, x2: float, y2: float, belt := 0.0) -> void:
	platforms.append({"x1":x1,"y1":y1,"x2":x2,"y2":y2,"belt":belt})

func ladder(x: float, lower: int, upper: int, broken := false) -> void:
	ladders.append({"x":x,"lower":lower,"upper":upper,"broken":broken})

func surface(p: Dictionary, x: float) -> float:
	return lerpf(p.y1, p.y2, clampf((x-p.x1)/(p.x2-p.x1),0,1))

func setup_stage() -> void:
	platforms.clear()
	ladders.clear()
	enemies.clear()
	items.clear()
	rivets.clear()
	popups.clear()
	lifts.clear()
	clock = 0.0
	stage_clock = 0.0
	bonus = mini(8000,4000+level*1000)
	bonus_clock = 0.0
	barrel_clock = 1.2
	spring_clock = 1.0
	hammer = 0.0
	climbing = -1
	grounded = true
	footstep_distance=8.0
	if is_instance_valid(walk_voice):walk_voice.stop()
	velocity = Vector2.ZERO
	invincible = 1.0
	stage_state={}
	var placement := {}
	match stage:
		0:
			beam(0,246,223,234)
			beam(0,206,207,218)
			beam(16,188,223,176)
			beam(0,148,207,160)
			beam(16,130,223,118)
			beam(0,90,207,102)
			beam(88,66,151,66)
			ladder(184,0,1)
			ladder(80,0,1,true)
			ladder(32,1,2)
			ladder(112,1,2)
			ladder(184,2,3)
			ladder(64,2,3,true)
			ladder(32,3,4)
			ladder(112,3,4,true)
			ladder(184,4,5)
			ladder(96,4,5)
			ladder(136,5,6)
			items = [{"x":160.0,"floor":1,"kind":"hammer"},{"x":48.0,"floor":4,"kind":"hammer"}]
		1:
			placement=setup_arcade_board()
		2:
			placement=setup_arcade_board()
		3:
			placement=setup_arcade_board()
	goal_floor = platforms.size()-1 if stage==0 else int(placement.goal)
	floor_index=int(placement.get("spawn",0))
	var start_x := 24.0 if stage==0 else 16.0
	player = Vector2(start_x,surface(platforms[floor_index],start_x))
	facing = 1

	achievements.begin_stage(level,stage,items)

func setup_arcade_board() -> Dictionary:
	var data: Dictionary = layouts.build(stage)
	platforms=data.platforms
	ladders=data.ladders
	items=data.items
	if stage==1:
		spring_clock=0.65
		barrel_clock=0.8
		stage_state={"released":0}
	elif stage==2:
		spring_clock=1.0
		for offset in [4.0,56.0,108.0,168.0,220.0,272.0]:
			var point := lift_position(offset)
			lifts.append({"index":platforms.size(),"offset":offset,"x":point.x})
			beam(point.x-8,point.y,point.x+7,point.y)
			platforms[-1].style="lift"
			platforms[-1].key=-100-lifts.size()
		spawn_fire(68,layouts.floor_at(platforms,68,208))
		spawn_fire(212,layouts.floor_at(platforms,212,144))
	elif stage==3:
		spring_clock=0.8
		for y in [208.0,168.0,128.0,88.0]:
			for x in [60.0,164.0]:rivets.append({"x":x,"floor":layouts.floor_at(platforms,x,y),"taken":false,"pending":false})
	return data

func lift_position(distance: float) -> Vector2:
	var phase := fposmod(distance,304.0)
	return Vector2(40,241-phase) if phase<152 else Vector2(104,89+phase-152)

func belt_direction() -> float:
	return 1.0 if int(stage_clock/12.0)%2==0 else -1.0

func kong_position() -> float:
	return 24.0+128.0*(1.0-absf(fposmod(stage_clock,12.0)/6.0-1.0))

func belt_velocity(p: Dictionary) -> float:
	if p.get("motion","")=="bottom":return p.belt*belt_direction()
	if p.get("motion","")=="kong":return p.belt*(1.0 if fposmod(stage_clock,12.0)<6.0 else -1.0)
	return p.belt

func ladder_open(l: Dictionary) -> bool:
	if not l.get("retractable",false):return not l.broken
	if climbing>=0 and ladders[climbing].get("key")==l.key:return true
	return fposmod(stage_clock+(0.0 if l.x<112 else 1.4),6.0)<2.5

func spawn_fire(x: float, fi: int) -> void:
	enemies.append({"kind":"fire","x":x,"y":surface(platforms[fi],x),"floor":fi,"dir":1 if rng.randf()>0.5 else -1,"timer":0.0,"decision":rng.randf_range(0.6,2.0),"climb":-1,"target_floor":fi,"scored":false})

func _input(event: InputEvent) -> void:
	if OS.get_environment("RECOMPLAUNCHER")=="1" and DisplayServer.get_name()!="headless" and not DisplayServer.window_is_focused() and (event is InputEventJoypadButton or event is InputEventJoypadMotion):return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		event=make_input_local(event)
	if display_options.input(self,event):return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		var was_calibrating: bool = pad.calibrating
		var edges: Dictionary = pad.feed(event)
		if was_calibrating:return
		if state_menu:
			if edges.get("up",false):selected_slot=wrapi(selected_slot-1,1,4)
			if edges.get("down",false):selected_slot=wrapi(selected_slot+1,1,4)
		if event is InputEventJoypadButton and event.pressed:
			if event.button_index==JOY_BUTTON_RIGHT_SHOULDER:
				toggle_state_menu()
				return
			if state_menu:
				match event.button_index:
					JOY_BUTTON_X:save_current_slot()
					JOY_BUTTON_A:load_current_slot()
					JOY_BUTTON_B,JOY_BUTTON_START:close_state_menu()
				return
		if state_menu:return
		if mode in ["title","over"] and (edges.get("start",false) or edges.get("jump",false)):
			start_game()
		elif (mode=="play" or paused) and edges.get("start",false):paused=not paused
		return
	if pad.calibrating and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		pad.cancel_calibration()
		return
	if pad.calibrating and event is InputEventKey:return
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			press_at(event.position)
		else:
			touch_points.erase(event.index)
	elif event is InputEventScreenDrag:
		touch_points[event.index] = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_held = event.pressed
		if event.pressed:
			touch_points[-1] = event.position
			press_at(event.position)
		else:
			touch_points.erase(-1)
	elif event is InputEventMouseMotion and mouse_held:
		touch_points[-1] = event.position
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F4:
			toggle_state_menu()
			return
		if event.keycode==KEY_F5:
			save_current_slot()
			return
		if event.keycode==KEY_F8:
			load_current_slot()
			return
		if event.keycode==KEY_F6:
			selected_slot=wrapi(selected_slot+1,1,4)
			notify("SLOT "+str(selected_slot))
			return
		if state_menu:
			match event.keycode:
				KEY_UP:selected_slot=wrapi(selected_slot-1,1,4)
				KEY_DOWN:selected_slot=wrapi(selected_slot+1,1,4)
				KEY_S:save_current_slot()
				KEY_L,KEY_ENTER:load_current_slot()
				KEY_ESCAPE:close_state_menu()
			return
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			if mode in ["title","over"]: start_game()
		elif event.keycode in [KEY_P,KEY_ESCAPE]:
			if mode == "play" or paused: paused = not paused
		elif event.keycode == KEY_M:
			sound_on = not sound_on
		elif event.keycode == KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif event.keycode == KEY_F2:
			show_touch = not show_touch
			apply_screen_layout()
		elif event.keycode == KEY_F3:
			pad.begin_calibration()
			if mode=="play":paused=true

func press_at(p: Vector2) -> void:
	if pad.calibrating:
		if p.y>=200:pad.cancel_calibration()
		return
	if state_menu:
		if p.y>=70 and p.y<190:selected_slot=clampi(1+int((p.y-70)/40),1,3)
		elif p.y>=194 and p.y<219:
			if p.x<112:save_current_slot()
			else:load_current_slot()
		elif p.y>=222:close_state_menu()
		return
	if show_touch and p.y>=322:
		if p.x>=56 and p.x<112:save_current_slot()
		elif p.x>=112 and p.x<168:load_current_slot()
		elif p.x>=168:toggle_state_menu()
		return
	if mode=="title" and p.y>=212 and p.y<=225:
		pad.begin_calibration()
		return
	if mode=="title" and p.y>=170 and p.y<185:
		toggle_state_menu()
		return
	if mode in ["title","over"]:
		start_game()
	elif (mode=="play" or paused) and p.y < 24 and p.x > 192:
		paused = not paused

func controls() -> Vector3:
	var c := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): c.x -= 1
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): c.x += 1
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W): c.y -= 1
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): c.y += 1
	if Input.is_physical_key_pressed(KEY_SPACE): c.z = 1
	var joy: Vector3 = pad.vector()
	c.x=clampf(c.x+joy.x,-1,1)
	c.y=clampf(c.y+joy.y,-1,1)
	c.z=maxf(c.z,joy.z)
	for p in touch_points.values():
		if p.y < 272 or p.y>=320: continue
		if p.x > 152: c.z = 1
		elif p.x < 120:
			var delta: Vector2 = p - Vector2(56,288)
			if absf(delta.x) > absf(delta.y): c.x = signf(delta.x)
			else: c.y = signf(delta.y)
	return c

func _process(delta: float) -> void:
	achievement_presence_clock+=delta
	if achievement_presence_clock>=5.0:
		achievement_presence_clock=0.0
		if mode not in ["title","over"]:achievements.presence(level,stage,score)
	display_options.refresh(self)
	toast_time=maxf(0,toast_time-delta)
	accumulator += minf(delta, 0.1)
	while accumulator >= 1.0/60.0:
		accumulator -= 1.0/60.0
		if not self_test: advance_frame(1.0/60.0, controls(),rewind_requested())
	update_music()
	queue_redraw()

func tick(dt: float, c: Vector3) -> void:
	if paused or display_options.opened: return
	clock += dt
	if mode == "title" or mode == "over": return
	if mode=="intro":
		transition-=dt
		if transition<=0:
			mode="intermission"
			transition=music_tracks.intermission.get_length()+0.1
		return
	if mode == "intermission":
		transition -= dt
		if transition<=0:
			mode = "ready"
			transition = 1.0
		return
	if mode == "ready":
		transition -= dt
		if transition <= 0: mode = "play"
		return
	if mode == "dead":
		transition -= dt
		if transition <= 0:
			if lives <= 0:
				achievements.game_over(score)
				mode = "over"
				save_score()
			else:
				setup_stage()
				mode = "ready"
				transition = 1.2
		return
	if mode == "clear":
		transition -= dt
		if transition <= 0:
			advance_round()
			setup_stage()
			mode = "intermission"
			transition = music_tracks.intermission.get_length()+0.1
		return
	achievements.frame(true)
	stage_clock += dt
	update_lifts()
	if stage==2 and mode!="play":return
	bonus_clock += dt
	if bonus_clock >= 1.5:
		bonus_clock -= 1.5
		bonus -= 100
		if bonus <= 0: die()
	invincible = maxf(0,invincible-dt)
	hammer = maxf(0,hammer-dt)
	if auto_demo:
		demo_clock += dt
		c = Vector3(1 if fmod(demo_clock,5.0)<2.5 else -1,-1,1 if fmod(demo_clock,1.3)<0.1 else 0)
	var before_move := player
	move_player(dt,c)
	update_footsteps(before_move,c)
	if stage==0 and stage_clock>2 and player.x<21 and player.y>232 and invincible<=0:die()
	if stage==1 and absf(player.x-112)<12 and player.y>112 and player.y<152 and invincible<=0:die()
	if stage==3 and absf(player.x-112)<21 and player.y>56 and player.y<=89 and invincible<=0:die()
	update_enemies(dt)
	update_items()
	for popup in popups:
		popup.life -= dt
		popup.y -= dt * 12
	popups = popups.filter(func(p): return p.life>0)
	if mode != "play": return
	if stage != 3 and floor_index == goal_floor and grounded:
		clear_stage()
	elif stage == 3:
		for r in rivets:
			if not r.taken and not r.pending and floor_index == r.floor and climbing<0 and absf(player.y-surface(platforms[r.floor],r.x))<21 and absf(player.x-r.x)<3:
				r.pending = true
				points(100,player)
			if r.pending and (absf(player.x-r.x)>5 or floor_index!=r.floor):
				r.taken = true
				r.pending = false
		if rivets.all(func(r): return r.taken): clear_stage()

func advance_round() -> void:
	round_index += 1
	var sequence: Array = stage_sequences[mini(level-1,4)]
	if round_index >= sequence.size():
		level += 1
		round_index = 0
		sequence = stage_sequences[mini(level-1,4)]
	stage = int(sequence[round_index])

func update_footsteps(before: Vector2, c: Vector3) -> void:
	var walking := grounded and climbing<0 and absf(c.x)>0.1 and absf(player.x-before.x)>0.01
	var ladder_moving := climbing>=0 and absf(c.y)>0.1 and absf(player.y-before.y)>0.01
	if mode!="play" or not (walking or ladder_moving):
		footstep_distance=8.0
		walk_voice.stop()
		return
	footstep_distance += absf(player.x-before.x) if walking else absf(player.y-before.y)
	if footstep_distance>=8.0:
		footstep_distance=fmod(footstep_distance,8.0)
		footstep_count+=1
		if sound_on and not self_test:walk_voice.play()

func update_lifts() -> void:
	for lift in lifts:
		var p: Dictionary = platforms[lift.index]
		var previous: float = p.y1
		var old_x: float = (p.x1+p.x2)/2.0
		var next := lift_position(stage_clock*30.0+lift.offset)
		p.x1=next.x-8
		p.x2=next.x+7
		p.y1 = next.y
		p.y2 = next.y
		if grounded and floor_index==lift.index:
			if absf(next.x-old_x)>20:
				grounded = false
				velocity.y = 0
			else:
				player.y += next.y-previous
				for ceiling in platforms:
					if ceiling.get("style","")=="lift":continue
					if player.x>=ceiling.x1 and player.x<=ceiling.x2 and player.y-16<=ceiling.y1+7 and player.y>ceiling.y1:die()

func move_player(dt: float, c: Vector3) -> void:
	var jumping := c.z>0 and not jump_down
	jump_down = c.z>0
	if climbing >= 0:
		var l: Dictionary = ladders[climbing]
		player.x = l.x
		var bottom := surface(platforms[l.lower],l.x)
		var top := surface(platforms[l.upper],l.x)
		var sideways := absf(c.x)>0.35 and absf(c.x)>=absf(c.y)
		if sideways and player.y-top<=6.0:
			player.y = top
			floor_index = l.upper
			climbing = -1
			grounded = true
		elif sideways and bottom-player.y<=6.0:
			player.y = bottom
			floor_index = l.lower
			climbing = -1
			grounded = true
		else:
			player.y += c.y * 30.0 * dt
			if player.y <= top:
				player.y = top
				floor_index = l.upper
				climbing = -1
				grounded = true
			elif player.y >= bottom:
				player.y = bottom
				floor_index = l.lower
				climbing = -1
				grounded = true
			return
	if grounded and absf(c.y)>0.3 and absf(c.y)>absf(c.x) and hammer <= 0:
		for i in ladders.size():
			var l: Dictionary = ladders[i]
			if not ladder_open(l) or absf(player.x-l.x)>6: continue
			if (c.y<0 and floor_index==l.lower) or (c.y>0 and floor_index==l.upper):
				climbing = i
				grounded = false
				player.x = l.x
				player.y += c.y
				return
	if c.x != 0: facing = int(signf(c.x))
	velocity.x = c.x * 46.0
	if grounded and stage==1:
		velocity.x += belt_velocity(platforms[floor_index])
	if jumping and grounded and hammer <= 0:
		jump_token += 1
		jump_enemy_count = 0
		velocity.y = -108
		grounded = false
		sfx("jump")
	var old_y := player.y
	player.x = clampf(player.x+velocity.x*dt,7,217)
	if grounded:
		var p: Dictionary = platforms[floor_index]
		if player.x < p.x1-3 or player.x > p.x2+3:
			grounded = false
			velocity.y = 0
		else:
			player.y = surface(p,player.x)
	if not grounded:
		velocity.y += 300 * dt
		player.y += velocity.y * dt
		if stage==2 and velocity.y<0:
			for ceiling in platforms:
				if player.x<ceiling.x1 or player.x>ceiling.x2:continue
				var underside: float = ceiling.y1+7
				if old_y-16>=underside and player.y-16<=underside:
					if ceiling.get("style","")=="lift":die()
					player.y=underside+16
					velocity.y=0
					break
		if velocity.y > 0:
			for i in platforms.size():
				var p: Dictionary = platforms[i]
				var sy := surface(p,player.x)
				if player.x>=p.x1-2 and player.x<=p.x2+2 and old_y<=sy+0.5 and player.y>=sy:
					if stage==3 and rivets.any(func(r): return r.taken and r.floor==i and absf(player.x-r.x)<4): continue
					if velocity.y>190: die()
					if p.get("dead",false):die()
					player.y = sy
					floor_index = i
					velocity.y = 0
					grounded = true
					break
	if grounded and stage==3 and rivets.any(func(r): return r.taken and r.floor==floor_index and absf(player.x-r.x)<3):
		grounded = false
		player.y += 2
		velocity.y = 0
	if player.y > 265: die()

func update_enemies(dt: float) -> void:
	if stage == 0:
		barrel_clock -= dt
		if barrel_clock <= 0:
			barrel_clock = maxf(1.1,3.0-float(level)*0.15)
			enemies.append({"kind":"barrel","x":60.0,"y":surface(platforms[5],60),"floor":5,"dir":1,"fall":-1,"scored":false,"timer":0.0})
	if stage == 1:
		barrel_clock -= dt
		if barrel_clock<=0:
			barrel_clock = 2.7
			for i in platforms.size():
				var p: Dictionary = platforms[i]
				if p.get("style","")!="belt" or p.y1==88:continue
				var direction := signf(belt_velocity(p))
				enemies.append({"kind":"pan","x":p.x1+4 if direction>0 else p.x2-4,"y":p.y1,"floor":i,"dir":direction,"timer":0.0,"scored":false})
		spring_clock-=dt
		var quota := mini(5,level)
		if spring_clock<=0 and enemies.filter(func(e):return e.kind=="fire").size()<quota:
			var x := 88.0 if player.x<=112 else 136.0
			spawn_fire(x,layouts.floor_at(platforms,x,128))
			enemies[-1].launch=0.5
			enemies[-1].landing_x=x
			stage_state.released+=1
			spring_clock=0.6 if stage_state.released<quota else 2.2
	if stage == 2:
		spring_clock -= dt
		if spring_clock<=0:
			spring_clock = maxf(1.2,2.8-float(level)*0.15)
			var hop := 54.0+rng.randi_range(0,5)
			enemies.append({"kind":"spring","x":8.0,"y":88.0,"floor":goal_floor,"dir":1,"timer":0.0,"scored":false,"hop":hop,"fall_x":8+3*hop,"falling":false})
	if stage==3:
		spring_clock-=dt
		if spring_clock<=0 and enemies.filter(func(e):return e.kind=="fire").size()<mini(5,level+2):
			var fi := rng.randi_range(0,4)
			var p: Dictionary = platforms[fi]
			spawn_fire(p.x2-6 if player.x<=112 else p.x1+6,fi)
			spring_clock=maxf(1.3,2.8-level*0.1)
	for e in enemies:
		e.timer += dt
		if e.kind == "barrel":
			if e.fall>=0:
				e.y += 67*dt
				if e.y>=surface(platforms[e.fall],e.x):
					e.floor = e.fall
					e.fall = -1
					e.y = surface(platforms[e.floor],e.x)
					e.dir = 1 if e.floor%2==1 else -1
			else:
				e.x += e.dir*(48+level*3)*dt
				e.y = surface(platforms[e.floor],e.x)
				var p: Dictionary = platforms[e.floor]
				if e.x>p.x2-3 or e.x<p.x1+3:
					if e.floor==0: e.x = -100
					else: e.fall = e.floor-1
				elif e.floor>0:
					for l in ladders:
						if l.upper==e.floor and absf(e.x-l.x)<1.0 and rng.randf()<0.06:
							e.fall = l.lower
							e.x = l.x
		elif e.kind == "fire":
			update_fire(e,dt)
		elif e.kind == "pan":
			var p: Dictionary = platforms[e.floor]
			var speed := belt_velocity(p)*1.5
			e.x += speed*dt
			e.dir=signf(speed)
			if p.y1==128 and ((p.x1<0 and e.x>p.x2-5) or (p.x1>0 and e.x<p.x1+5)):e.x=-100
			elif e.x<p.x1-8 or e.x>p.x2+8:e.x=-100
		elif e.kind == "spring":
			if e.falling:e.y+=150*dt
			else:
				e.x+=(100+mini(level,5)*5)*dt
				var phase: float = fposmod(e.x-8,e.hop)/e.hop
				e.y=88-24*4*phase*(1-phase)
				if e.x>=e.fall_x:
					e.x=e.fall_x
					e.y=88
					e.falling=true
			if e.y>260: e.x=-100
		if e.x < -20: continue
		var separation := Vector2(e.x,e.y-7)-Vector2(player.x,player.y-8)
		if hammer>0 and absf(e.x-(player.x+facing*13))<17 and absf(e.y-player.y)<20:
			achievements.hammer_hit()
			points(300,Vector2(e.x,e.y-12))
			e.x = -100
			sfx("hammer")
		elif absf(separation.x)<9 and absf(separation.y)<10 and invincible<=0:
			die()
		elif not grounded and climbing<0 and absf(separation.x)<12 and player.y<e.y-12 and player.y>e.y-40 and e.get("scored_jump",-1)!=jump_token:
			e.scored_jump = jump_token
			jump_enemy_count += 1
			achievements.jumped(jump_enemy_count)
			if jump_enemy_count<=4:points([100,200,200,300][jump_enemy_count-1],player-Vector2(0,16))
	enemies = enemies.filter(func(e): return e.x>=-20)

func update_fire(e: Dictionary, dt: float) -> void:
	if e.get("launch",0.0)>0:
		e.launch=maxf(0,e.launch-dt)
		var progress: float = 1.0-e.launch/0.5
		e.x=lerpf(112,e.landing_x,progress)
		e.y=lerpf(144,128,progress)-sin(progress*PI)*18
		return
	var speed := 17.0+mini(level,5)*2.0
	if hammer>0: speed *= 0.8
	if e.climb>=0:
		var l: Dictionary = ladders[e.climb]
		var target := surface(platforms[e.target_floor],l.x)
		e.x = l.x
		e.y = move_toward(e.y,target,speed*dt)
		if absf(e.y-target)<0.1:
			e.floor = e.target_floor
			e.climb = -1
			e.decision = 0.6
		return
	e.decision -= dt
	if e.decision<=0:
		e.decision = rng.randf_range(0.7,1.8)
		if rng.randf()<0.65:
			e.dir = signf(player.x-e.x) * (-1 if hammer>0 else 1)
			if e.dir==0:e.dir=1
	var p: Dictionary = platforms[e.floor]
	var next_x: float = e.x+e.dir*speed*dt
	var hole := stage==3 and rivets.any(func(r):return r.taken and r.floor==e.floor and absf(next_x-r.x)<5)
	var margin := 8.0 if stage==0 else 4.0
	if next_x<p.x1+margin or next_x>p.x2-margin or hole:
		e.dir *= -1
	else: e.x=next_x
	e.y = surface(p,e.x)
	for i in ladders.size():
		var l: Dictionary = ladders[i]
		if l.broken or absf(e.x-l.x)>1:continue
		if stage>0 and not ladder_open(l):continue
		if e.floor!=l.lower and e.floor!=l.upper:continue
		var other: int = l.upper if e.floor==l.lower else l.lower
		var target_y := surface(platforms[other],l.x)
		if stage in [2,3] and target_y>e.y and player.y<=e.y:continue
		var approaches := absf(target_y-player.y)<absf(e.y-player.y)
		if rng.randf() < (0.25 if approaches else 0.015):
			e.climb=i
			e.target_floor=other
			e.x=l.x
			break

func update_items() -> void:
	for item in items:
		var contact: bool = absf(player.x-item.x)<9 and floor_index==item.floor and absf(player.y-surface(platforms[item.floor],item.x))<15 if stage==0 else absf(player.x-item.x)<10 and absf(player.y-8-item.y)<14
		if contact:
			achievements.pickup(item.kind)
			if item.kind == "hammer":
				hammer = 8.0
				sfx("hammer")
			else: points(300,player)
			item.x = -100
	items = items.filter(func(i):return i.x>=0)

func points(amount: int, where: Vector2, play_sound := true) -> void:
	var old := score
	score += amount
	achievements.scored(score)
	high_score = maxi(high_score,score)
	if old<7000 and score>=7000: lives+=1
	popups.append({"x":where.x,"y":where.y-12,"text":str(amount),"life":1.0})
	if play_sound:sfx("point")

func die() -> void:
	if mode != "play": return
	achievements.died()
	lives -= 1
	mode = "dead"
	transition = 2.2
	hammer = 0
	walk_voice.stop()
	sfx("die")
	save_score()

func clear_stage() -> void:
	if mode != "play": return
	achievements.finish(stage,level,score,bonus)
	walk_voice.stop()
	points(bonus,Vector2(112,110),false)
	mode = "clear"
	var tune := ("rescue_odd" if level%2==1 else "rescue_even") if stage==3 else "stage_clear"
	clear_duration = maxf(2.6,music_tracks[tune].get_length()+(music_tracks.kong_fall.get_length() if stage==3 else 0)+0.1)
	transition = clear_duration
	save_score()

func save_score() -> void:
	if self_test: return
	var cfg := ConfigFile.new()
	cfg.set_value("game","high_score",high_score)
	cfg.save(DataPaths.user("scores.cfg"))

func texture_for(pixels: Array, size: int, colors: Array) -> ImageTexture:
	var image := Image.create(size,size,false,Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			image.set_pixel(x,y,colors[int(pixels[y*size+x])])
	if display_options.hd:image=display_options.enhance(image)
	return ImageTexture.create_from_image(image)

func sprite(code: int, pos: Vector2, colors := MARIO_COLORS, flip := false, angle := 0.0) -> void:
	var key := str(code)+str(colors)
	if not sprite_cache.has(key): sprite_cache[key] = texture_for(sprite_pixels[code%128],16,colors)
	draw_set_transform(pos.round()+Vector2(8,8),angle,Vector2(-1,1) if flip else Vector2.ONE)
	var rect := Rect2(Vector2(-8,-8),Vector2(16,16))
	draw_texture_rect(sprite_cache[key],rect,false)
	draw_set_transform(Vector2.ZERO)

func tile(code: int, pos: Vector2, colors: Array) -> void:
	var key := "tile"+str(code)+str(colors)
	if not glyph_cache.has(key):glyph_cache[key]=texture_for(tile_pixels[code],8,colors)
	draw_texture_rect(glyph_cache[key],Rect2(pos.round(),Vector2(8,8)),false)

func ui_text(value: String) -> String:
	return Localization.translate(value,display_options.language)

func text(value: String, pos: Vector2, color := WHITE, spacing := 8) -> void:
	value=ui_text(value)
	for i in value.length():
		var code := -1
		var ch := value[i].to_upper()
		if ch==".":
			draw_rect(Rect2(pos+Vector2(i*spacing+3,6),Vector2(1,1)),color)
			continue
		if ch==":":
			draw_rect(Rect2(pos+Vector2(i*spacing+3,2),Vector2(1,1)),color)
			draw_rect(Rect2(pos+Vector2(i*spacing+3,5),Vector2(1,1)),color)
			continue
		if ch>="0" and ch<="9": code = ch.unicode_at(0)-48
		elif ch>="A" and ch<="Z": code = ch.unicode_at(0)-65+0x11
		elif ch=="-": code=0x2c
		elif ch=="!": code=0x38
		elif ch==".": code=0x2e
		if code<0: continue
		var key := str(code)+str(color)
		if not glyph_cache.has(key): glyph_cache[key]=texture_for(tile_pixels[code],8,[Color.TRANSPARENT,color,color,color])
		draw_texture_rect(glyph_cache[key],Rect2(pos+Vector2(i*spacing,0),Vector2(8,8)),false)

func centered(value: String,y: float,color := WHITE) -> void:
	value=ui_text(value)
	text(value,Vector2((224-value.length()*8)/2.0,y),color)

func draw_ladder(l: Dictionary) -> void:
	var x: float = l.x
	var y1 := surface(platforms[l.upper],x)
	var y2 := surface(platforms[l.lower],x)
	var color := WHITE if stage==1 else (Color("ffdc00") if stage==3 else CYAN)
	for y in range(int(y1),int(y2),4):
		if l.broken and y>y1+9 and y<y2-9: continue
		if l.get("retractable",false) and not ladder_open(l) and y>y1+8 and y<y2-8:continue
		draw_rect(Rect2(x-4,y,1,4),color)
		draw_rect(Rect2(x+3,y,1,4),color)
		draw_rect(Rect2(x-3,y+2,6,1),color)

func draw_beam(p: Dictionary, index: int) -> void:
	if display_options.hd:
		draw_line(Vector2(p.x1,p.y1-0.5),Vector2(p.x2,p.y2-0.5),Color(0.4,0.65,1,0.22),2.5,true)
	var color := RED if stage==0 else (Color("ffad2f") if stage==1 else (Color("ff278a") if stage==2 else BLUE))
	if p.get("style","")=="lift":
		sprite(68,Vector2(p.x1,p.y1-4),[Color.TRANSPARENT,Color("ff278a"),Color("ff278a"),Color("ff278a")])
		return
	for x in range(int(p.x1),int(p.x2),8):
		if stage==3 and rivets.any(func(r):return r.taken and r.floor==index and absf(x+4-r.x)<1):continue
		var y := int(surface(p,x))
		if stage==3:
			tile(0xb0,Vector2(x,y),[Color.TRANSPARENT,Color("0000ff"),Color("00ffff"),WHITE])
			continue
		if p.get("style","")=="belt":
			draw_rect(Rect2(x,y,8,1),WHITE)
			draw_rect(Rect2(x,y+1,8,5),color)
			draw_rect(Rect2(x,y+6,8,1),WHITE)
			continue
		draw_rect(Rect2(x,y,8,1),color)
		draw_rect(Rect2(x,y+6,8,1),color)
		draw_line(Vector2(x,y+1),Vector2(x+6,y+5),color,1)
		draw_line(Vector2(x+6,y+1),Vector2(x,y+5),color,1)
	if p.get("style","")=="belt":
		var phase := fposmod(clock*belt_velocity(p),8)
		for x in range(int(p.x1)-8,int(p.x2)+8,8):
			var hole := Rect2(x+2+phase,p.y1+2,5,3).intersection(Rect2(p.x1,p.y1+2,p.x2-p.x1+1,3))
			if hole.has_area():draw_rect(hole,Color.BLACK)
		var pulley := 80+int(clock*8)%3
		if p.y1==128:
			sprite(pulley,Vector2(p.x2-11 if p.x1<0 else p.x1-4,p.y1-4),rom_palettes[0])
		else:
			sprite(pulley,Vector2(p.x1,p.y1-4),rom_palettes[0])
			sprite(pulley,Vector2(p.x2-15,p.y1-4),rom_palettes[0],true)

func draw_arcade_details() -> void:
	if stage in [1,2]:
		var color := WHITE if stage==1 else CYAN
		for x in [68,84]:
			for y in range(24,88,4):
				draw_rect(Rect2(x-4,y,1,4),color)
				draw_rect(Rect2(x+3,y,1,4),color)
				draw_rect(Rect2(x-3,y+2,6,1),color)
	if stage==1:
		for y in range(144,168,8):
			for x in range(96,128,8):
				draw_line(Vector2(x,y),Vector2(x+7,y+7),GOLD,1)
				draw_line(Vector2(x,y+7),Vector2(x+7,y),GOLD,1)
	if stage==2:
		for x in [40,104]:
			draw_rect(Rect2(x-1,100,2,144),Color("a52b00"))
			for y in [94,240]:
				draw_rect(Rect2(x-8,y,16,10),Color("ffce00"))
				draw_rect(Rect2(x-5,y+3,10,4),Color("a52b00"))
	if stage==3:
		for x in [72,152]:draw_rect(Rect2(x,55,2,33),CYAN)

func draw_kong() -> void:
	var x := 24.0
	var y := 53.0
	if stage in [1,2]:y=56
	if stage==1:x=kong_position()
	if stage==3: x=88; y=56
	if mode=="title": x=88; y=64
	if mode=="clear" and stage==3:y+=minf(175,pow(maxf(0,clear_duration-transition-0.3),2)*22)
	var pose := "idle"
	if fmod(clock,5.0)>3.0: pose = "chest_left" if int(clock*4)%2==0 else "chest_right"
	for piece in kong_poses[pose]:
		sprite(int(piece.code),Vector2(x+piece.x,y+piece.y),rom_palettes[int(piece.palette)],piece.flip)
	if mode=="title": return
	var girl_y := 34.0 if stage==0 else (19.0 if stage==3 else 27.0)
	var girl_x := 104.0 if stage in [0,3] else 88.0
	sprite(16,Vector2(girl_x,girl_y),rom_palettes[9])
	sprite(17+int(clock*2)%2,Vector2(girl_x,girl_y+16),rom_palettes[10])
	if int(clock)%4<2:text("HELP!",Vector2(126,33) if stage==0 else Vector2(girl_x+24,girl_y+5),CYAN)

func _draw() -> void:
	display_options.draw_frame(self)
	draw_game()
	if not state_menu and not pad.calibrating and paused and mode in ["intro","intermission"]:
		draw_rect(Rect2(16,109,192,37),Color(0,0,0,0.92))
		centered("PAUSE",114,RED)
		centered("II ZUM WEITER" if show_touch else "START ODER P",131,CYAN)
	if is_rewinding:
		draw_rect(Rect2(0,24,176,14),Color(0,0,0,0.9))
		text("REWIND "+str(int(ceil(timeline.seconds_available())))+" S",Vector2(8,27),CYAN)
	if toast_time>0:
		var toast_y := 252 if state_menu else 24
		draw_rect(Rect2(0,toast_y,224,13),Color.BLACK)
		centered(toast.substr(0,28),toast_y+3,GOLD)

	display_options.draw_ui(self)

func draw_game() -> void:
	draw_rect(Rect2(0,0,224,344),Color.BLACK)
	text("1UP",Vector2(16,1),RED)
	text("HIGH SCORE",Vector2(80,1),RED)
	text(str(score).pad_zeros(6),Vector2(0,10))
	text(str(high_score).pad_zeros(6),Vector2(96,10))
	text("II",Vector2(202,10),CYAN)
	if state_menu:
		draw_state_menu()
		return
	if pad.calibrating:
		centered("GAMEPAD EINRICHTEN",55,CYAN)
		var name: String = Input.get_joy_name(pad.active_device) if pad.active_device>=0 else "GAMEPAD VERBINDEN"
		centered(name.substr(0,24).to_upper(),80,WHITE)
		centered(PadRouter.LABELS[clampi(pad.calibration_step-(1 if pad.waiting_release else 0),0,5)],123,RED)
		centered("DANN LOSLASSEN" if pad.waiting_release else "TASTE ODER STICK",147,WHITE)
		centered("TIPPEN ABBRECHEN" if show_touch else "ESC ABBRECHEN",215,CYAN)
		return
	if mode=="intro":
		for i in platforms.size():draw_beam(platforms[i],i)
		var progress: float = 1.0-transition/(music_tracks.intro.get_length()+0.1)
		var base := Vector2(82,lerpf(208,53,clampf(progress*1.5,0,1)))
		draw_ladder({"x":106.0,"lower":0,"upper":5,"broken":false})
		for piece in kong_poses["idle"]:
			sprite(int(piece.code),base+Vector2(piece.x,piece.y),rom_palettes[int(piece.palette)],piece.flip)
		sprite(16,base+Vector2(35,-12),rom_palettes[9])
		sprite(17,base+Vector2(35,4),rom_palettes[10])
		return
	if mode=="intermission":
		centered("HOW HIGH CAN YOU",37,CYAN)
		centered("GET!",51,CYAN)
		for i in range(round_index+1):
			var base := Vector2(82,225-i*30)
			for piece in kong_poses.idle:
				sprite(int(piece.code),base+Vector2(piece.x,piece.y),rom_palettes[int(piece.palette)],piece.flip)
			text(str((i+1)*25)+"M",Vector2(144,base.y+12),WHITE)
		if show_touch:draw_controls()
		return
	if mode=="title":
		centered("DONKEY KONG",40,RED)
		draw_kong()
		centered("1 PLAYER",112,CYAN)
		centered("START ODER A" if pad.active_device>=0 else "ENTER ODER TIPPEN",143)
		centered("ZUM STARTEN",156)
		centered("SPIELSTAENDE" if show_touch else "F4 SPIELSTAENDE",174,CYAN)
		centered("STEUERKREUZ" if show_touch else "PFEILE  LAUFEN",188,CYAN)
		centered("JUMP  SPRINGEN" if show_touch else "SPACE   SPRINGEN",201,CYAN)
		centered("GAMEPAD EINRICHTEN" if show_touch else "F3 GAMEPAD SETUP",216,GOLD)
		centered("II  PAUSE" if show_touch else "P PAUSE   M TON",227,GOLD)
		centered("1981  NINTENDO",244,RED)
		centered("V"+RELEASE_VERSION,258,CYAN)
		if show_touch:draw_controls()
		return
	if stage>0:draw_arcade_details()
	for l in ladders: draw_ladder(l)
	for i in platforms.size(): draw_beam(platforms[i],i)
	draw_kong()
	if stage==0:
		for y in [56,72]:
			for x in [0,10]:sprite(24,Vector2(x,y),rom_palettes[11])
		sprite(73,Vector2(8,231),rom_palettes[12])
		if stage_clock>2: sprite(64+int(clock*5)%4,Vector2(8,216),rom_palettes[4])
	if stage==1:
		sprite(73,Vector2(104,128),rom_palettes[12])
		sprite(64+int(clock*5)%4,Vector2(104,112),rom_palettes[4])
	for r in rivets:
		if not r.taken:
			draw_rect(Rect2(r.x-3,surface(platforms[r.floor],r.x)-1,6,9),Color("ffdb00"))
	for item in items:
		if stage>0:
			sprite(int(item.sprite),Vector2(item.x-8,item.y-8),rom_palettes[int(item.palette)])
			continue
		if item.kind=="hammer":
			draw_hammer(Vector2(item.x,surface(platforms[item.floor],item.x)-15),true)
			continue
		var code := 58
		if item.kind=="umbrella":code=117
		elif item.kind=="bag":code=116
		sprite(code,Vector2(item.x-8,surface(platforms[item.floor],item.x)-21),[Color.TRANSPARENT,CYAN,GOLD,WHITE])
	for e in enemies:
		var code := 21
		var colors: Array = rom_palettes[8]
		var angle := 0.0
		match e.kind:
			"barrel":
				if e.fall>=0: code=22+int(clock*9)%2
				else: angle=float(int(clock*9)%4)*PI/2.0
			"fire": code = (77 if stage==3 else 61)+int(clock*7)%2; colors=rom_palettes[4]
			"pan": code=75; colors=rom_palettes[8]
			"spring": code=60 if not e.falling and fposmod(e.x-8,e.hop)/e.hop<0.1 else 59; colors=rom_palettes[1]
		sprite(code,Vector2(e.x-8,e.y-14),colors,e.dir<0,angle)
	if invincible<=0 or int(clock*12)%2==0:
		var code := 0
		if climbing>=0: code=3+int(clock*7)%2
		elif not grounded: code=14
		elif absf(velocity.x)>0: code=int(clock*8)%3
		if hammer>0: code=8+int(clock*7)%2
		if mode=="dead":code=120+mini(2,int((2.2-transition)*4))
		sprite(code,player-Vector2(8,16),MARIO_COLORS,facing>0)
		if hammer>0:
			draw_hammer(player+Vector2(facing*12,-17),int(clock*7)%2==0)
	text("L"+str(level),Vector2(184,25),CYAN)
	text(str(bonus).pad_zeros(4),Vector2(184,35),RED if bonus<1000 else WHITE)
	for i in mini(lives,6): sprite(0,Vector2(i*12,252),MARIO_COLORS)
	for popup in popups: text(popup.text,Vector2(popup.x-12,popup.y),CYAN)
	if mode in ["ready","over","clear"] or paused:
		draw_rect(Rect2(16,109,192,37),Color(0,0,0,0.92))
		var title := "READY!"
		var subtitle: String = ["25 M  FAESSER","50 M  FOERDERBAND","75 M  AUFZUEGE","100 M  NIETEN"][stage]
		if mode=="over":title="GAME OVER";subtitle="ENTER ODER TIPPEN"
		elif mode=="clear":title="GESCHAFFT!";subtitle="BONUS "+str(bonus)
		if paused:title="PAUSE";subtitle="II ZUM WEITER" if show_touch else "START ODER P"
		centered(title,114,RED)
		centered(subtitle,131,CYAN)
	if show_touch:draw_controls()

func draw_hammer(pos: Vector2, upright: bool) -> void:
	sprite(30 if upright else 31,pos-Vector2(8,8),rom_palettes[7])

func draw_controls() -> void:
	draw_rect(Rect2(0,272,224,48),Color("10121a"))
	var c := controls()
	for entry in [[Rect2(36,274,40,14),"UP",c.y<0],[Rect2(36,306,40,14),"DN",c.y>0],[Rect2(8,288,40,18),"LT",c.x<0],[Rect2(64,288,40,18),"RT",c.x>0]]:
		draw_rect(entry[0],Color("344b68") if entry[2] else Color("1c293b"))
		text(entry[1],entry[0].position+Vector2(12,4),CYAN)
	draw_circle(Vector2(185,296),21,RED if c.z>0 else Color("65233b"))
	text("JUMP",Vector2(169,292),WHITE)
	for i in 4:
		draw_rect(Rect2(i*56,322,55,22),RED if i==0 and is_rewinding else Color("1c293b"))
		var label: String = ["RW","SAVE","LOAD","SLOT"+str(selected_slot)][i]
		text(label,Vector2(i*56+(56-label.length()*8)/2.0,329),CYAN)

func draw_state_menu() -> void:
	centered("SPIELSTAENDE",33,CYAN)
	centered("DREI SPEICHERPLAETZE",49,WHITE)
	for i in 3:
		var y := 70+i*40
		draw_rect(Rect2(8,y,208,37),Color("3d3040") if selected_slot==i+1 else Color("111b29"))
		text("SLOT "+str(i+1),Vector2(16,y+5),GOLD if selected_slot==i+1 else CYAN)
		if slot_info.size()>i and slot_info[i].ok:
			text("L"+str(slot_info[i].level),Vector2(96,y+5),WHITE)
			text(str([25,50,75,100][slot_info[i].stage])+"M",Vector2(152,y+5),CYAN)
			text("PUNKTE "+str(slot_info[i].score).pad_zeros(6),Vector2(16,y+21),WHITE)
		else:
			var label := "LEER" if slot_info.size()<=i or slot_info[i].get("reason","")=="SLOT IST LEER" else ("ALT V05" if slot_info[i].get("reason","")=="ALTE VERSION" else "DEFEKT")
			text(label,Vector2(96,y+18),WHITE)
	draw_rect(Rect2(8,194,102,24),Color("304c48"))
	draw_rect(Rect2(114,194,102,24),Color("3a3554"))
	text("SPEICHERN",Vector2(23,202),WHITE)
	text("LADEN",Vector2(145,202),WHITE)
	draw_rect(Rect2(8,222,208,24),Color("1c293b"))
	centered("ZURUECK",230,CYAN)
	centered("X SAVE  A LOAD  B ENDE",257,GOLD)

func find_ladder(lower: int, upper: int, x: float) -> int:
	for i in ladders.size():
		var l: Dictionary = ladders[i]
		if l.lower==lower and l.upper==upper and absf(l.x-x)<1:return i
	return -1

func run_tests() -> void:
	var failures: Array[String] = []
	run_language_tests(failures)
	run_mobile_tests(failures)
	run_display_tests(failures)
	run_layout_tests(failures)
	run_io_tests(failures)
	run_timeline_tests(failures)
	start_game()
	var sequence_seen: Array = []
	for n in 20:
		sequence_seen.append(stage)
		advance_round()
	if sequence_seen != [0,3,0,2,3,0,1,2,3,0,1,0,2,3,0,1,0,2,0,3]:failures.append("US stage progression changed")
	start_game()
	mode = "play"
	invincible = 1000
	var initial_y := player.y
	move_player(1.0/60,Vector3(0,0,1))
	if grounded or velocity.y>=0: failures.append("jump did not start")
	for n in 60: move_player(1.0/60,Vector3.ZERO)
	if not grounded or absf(player.y-initial_y)>1: failures.append("jump did not land on original beam")
	player = Vector2(184,surface(platforms[0],184))
	floor_index=0
	move_player(1.0/60,Vector3(0,-1,0))
	for n in 100: move_player(1.0/60,Vector3(0,-1,0))
	if floor_index!=1: failures.append("ladder traversal failed")
	mode="play"
	grounded=true
	climbing=-1
	player=Vector2(60,206)
	footstep_distance=8
	var step_before := footstep_count
	update_footsteps(player,Vector3(1,0,0))
	if footstep_count!=step_before:failures.append("footstep plays without movement")
	update_footsteps(player-Vector2(1,0),Vector3(1,0,0))
	if footstep_count!=step_before+1:failures.append("walking footstep missing")
	grounded=false
	update_footsteps(player-Vector2(1,-1),Vector3(1,0,0))
	if footstep_count!=step_before+1:failures.append("footstep plays in jump")
	climbing=0
	update_footsteps(player-Vector2(0,1),Vector3(0,1,0))
	if footstep_count!=step_before+2:failures.append("ladder footstep missing")
	update_footsteps(player,Vector3(0,1,0))
	if footstep_count!=step_before+2:failures.append("footstep plays on stopped ladder")
	climbing=-1
	# Reproduce the second US screen: stop just short of a shared ladder exit,
	# then move sideways, including a diagonal Bluetooth-stick input.
	for s in 4:
		stage=s
		setup_stage()
		mode="play"
		for li in ladders.size():
			var l: Dictionary = ladders[li]
			if l.broken:continue
			for upper_exit in [true,false]:
				climbing=li
				grounded=false
				floor_index=l.lower if upper_exit else l.upper
				var target: int = l.upper if upper_exit else l.lower
				var edge := surface(platforms[target],l.x)
				player=Vector2(l.x,edge+(2.0 if upper_exit else -2.0))
				move_player(1.0/60.0,Vector3(1,0,0))
				if climbing>=0 or not grounded or floor_index!=target or player.x<=l.x:
					failures.append("ladder side exit blocked on screen "+str(s)+" ladder "+str(li))
	stage=3
	setup_stage()
	mode="play"
	var bottom_ladder := find_ladder(0,1,12)
	player=Vector2(12,surface(platforms[0],12))
	floor_index=0
	for frame in 75:move_player(1.0/60.0,Vector3(0,-1,0))
	for frame in 15:move_player(1.0/60.0,Vector3(1,-0.5,0))
	if climbing>=0 or floor_index!=1 or player.x<20:failures.append("second screen re-grabs next ladder during horizontal exit")
	climbing=bottom_ladder
	grounded=false
	player=Vector2(12,228)
	move_player(1.0/60.0,Vector3(1,0,0))
	if climbing!=bottom_ladder or player.x!=12:failures.append("side exit teleported from ladder midpoint")
	# Check that every non-rivet stage has a playable ladder route to its goal.
	for s in [0]:
		stage=s
		setup_stage()
		mode="play"
		var routes: Array = [[0,3,4,6,8,10],[0,2,4,6,8],[0,2,4,6,8]][s]
		for li in routes:
			var l: Dictionary = ladders[li]
			player=Vector2(l.x,surface(platforms[l.lower],l.x))
			floor_index=l.lower
			grounded=true
			climbing=-1
			for frame in 110: move_player(1.0/60.0,Vector3(0,-1,0))
			if floor_index!=l.upper:failures.append("stage "+str(s)+" ladder "+str(li)+" is impassable")
		if floor_index!=goal_floor:failures.append("stage goal is unreachable "+str(s))
	stage=2
	setup_stage()
	var lift: Dictionary = lifts[0]
	floor_index=lift.index
	grounded=true
	player=Vector2(lift.x,platforms[lift.index].y1)
	stage_clock=0.1
	update_lifts()
	stage_clock=0.2
	grounded=true
	player.y=platforms[lift.index].y1
	var lift_y := player.y
	update_lifts()
	if absf(player.y-lift_y)<1:failures.append("elevator did not carry player")
	stage=3
	setup_stage()
	enemies.clear()
	spawn_fire(12,0)
	var fire: Dictionary = enemies[0]
	fire.climb=find_ladder(0,1,12)
	fire.target_floor=1
	for frame in 200:
		update_fire(fire,1.0/60.0)
		if fire.climb<0:break
	if fire.floor!=1 or absf(fire.y-surface(platforms[1],12))>1:failures.append("fire enemy ladder traversal failed")
	rivets[0].taken=true
	fire.x=58.0
	fire.dir=1
	fire.decision=100.0
	update_fire(fire,0.2)
	if fire.x>59 or fire.dir>=0:failures.append("fire crossed removed rivet")
	for s in 4:
		stage=s
		setup_stage()
		mode="play"
		invincible=1000
		for n in 600: tick(1.0/60,Vector3.ZERO)
		if not is_finite(player.x) or not is_finite(player.y):failures.append("non-finite position on stage "+str(s))
	stage=3
	setup_stage()
	mode="play"
	for r in rivets:r.taken=true
	tick(1.0/60,Vector3.ZERO)
	if mode!="clear":failures.append("rivet victory failed")
	mode="play"
	lives=1
	die()
	tick(3,Vector3.ZERO)
	if mode!="over":failures.append("game-over transition failed")
	preload("res://achievement_tests.gd").run(self,failures)
	if failures.is_empty():print("SELF_TEST_OK: snapshots, RNG replay, rewind branching/death/levels, three persistent slots, corrupt-state rejection, ladders, footsteps, controllers, music, gameplay")
	else:
		for error in failures:push_error(error)
	await get_tree().create_timer(0.05).timeout
	get_tree().quit(0 if failures.is_empty() else 1)

func run_language_tests(failures: Array[String]) -> void:
	for label in Localization.EN:
		if Localization.translate(label,0)!=label:failures.append("German UI changed "+label)
		if Localization.translate(label,1)!=Localization.EN[label]:failures.append("English label missing "+label)
	if Localization.translate("SLOT 2 GESPEICHERT",1)!="SLOT 2 SAVED":failures.append("dynamic save translation")
	if Localization.translate("75 M  AUFZUEGE",1)!="75 M  ELEVATORS":failures.append("stage translation")
	var saved_options=display_options
	var options=DisplayOptions.new()
	options.settings_path=DataPaths.user("language-test.cfg")
	options.language=1
	options.save()
	var restored=DisplayOptions.new()
	restored.settings_path=options.settings_path
	restored.load_settings()
	if restored.language!=1:failures.append("language preference did not persist")
	display_options=options
	var before=capture_state()
	options.change(self,2)
	if options.language!=0 or capture_state()!=before:failures.append("language change altered game state")
	display_options=saved_options
	apply_screen_layout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(options.settings_path))

func run_mobile_tests(failures: Array[String]) -> void:
	var previous_touch=show_touch
	var previous_input=display_options.input_mode
	display_options.mobile_preview=true
	display_options.input_mode=1
	display_options.apply(self,false)
	if get_tree().root.content_scale_size!=Vector2i(224,344):failures.append("portrait touch layout")
	if display_options.rows()!=(6 if display_options.launcher_mode() else 5):failures.append("portrait menu must have language and no orientation row")
	display_options.input_mode=2
	display_options.apply(self,false)
	if show_touch or get_tree().root.content_scale_size!=Vector2i(224,272):failures.append("portrait gamepad layout")
	display_options.opened=true
	display_options.selected=1
	var event=InputEventJoypadButton.new()
	event.button_index=JOY_BUTTON_DPAD_DOWN;event.pressed=true
	display_options.input(self,event)
	if display_options.selected!=2:failures.append("gamepad cannot select input mode")
	display_options.opened=false
	display_options.mobile_preview=false
	display_options.input_mode=previous_input
	show_touch=previous_touch
	display_options.apply(self,false)

func run_display_tests(failures: Array[String]) -> void:
	var old_ratio=display_options.ratio
	var old_hd=display_options.hd
	for i in 5:
		display_options.ratio=i
		display_options.apply(self,false)
		var logical=get_tree().root.content_scale_size
		if i>0 and absf(float(logical.x)/logical.y-DisplayOptions.RATIOS[i])>0.005:failures.append("display aspect incorrect")
		if absf(position.x*2+224-logical.x)>0.01:failures.append("game not centered")
	var pixel=Image.create(16,16,false,Image.FORMAT_RGBA8)
	pixel.set_pixel(8,8,Color.RED)
	var enhanced=display_options.enhance(pixel)
	if enhanced.get_size()!=Vector2i(64,64) or enhanced.get_pixel(0,0).a!=0:failures.append("HD upscale size or transparency")
	paused=false
	display_options.toggle(self)
	var before=clock
	advance_frame(1.0/60,Vector3.ZERO,true)
	if not paused or clock!=before:failures.append("display menu must pause simulation and rewind")
	display_options.toggle(self)
	if paused:failures.append("display menu pause restoration")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=position+Vector2(20,30)
	_input(click)
	if not display_options.opened:failures.append("display click coordinate conversion")
	display_options.toggle(self)
	display_options.ratio=old_ratio
	display_options.hd=old_hd
	display_options.apply(self,false)

func run_layout_tests(failures: Array[String]) -> void:
	for s in [1,2,3]:
		stage=s
		setup_stage()
		mode="play"
		invincible=1000
		var expected := {1:9,2:27,3:6}
		if platforms.size()!=expected[s]:failures.append("ROM platform count mismatch "+str(s))
		for li in ladders.size():
			var l: Dictionary=ladders[li]
			stage_clock=0
			climbing=-1
			grounded=true
			floor_index=l.lower
			player=Vector2(l.x,surface(platforms[l.lower],l.x))
			for frame in 360:
				move_player(1.0/60,Vector3(0,-1,0))
				if floor_index==l.upper and climbing<0:break
			if floor_index!=l.upper:failures.append("ROM ladder blocked "+str(s)+":"+str(li))
		if s==1:
			if belt_velocity(platforms[5])<=0 or belt_velocity(platforms[6])>=0:failures.append("middle belts must feed central oil")
			if goal_floor!=7:failures.append("conveyor goal must be Kong belt")
		if s==2:
			if lift_position(10).y<=lift_position(20).y or lift_position(170).y>=lift_position(180).y:failures.append("lift directions reversed")
			if not platforms[0].dead:failures.append("elevator bottom must be fatal")
		if s==3 and rivets.size()!=8:failures.append("rivet count mismatch")
	stage=0
	setup_stage()
	var legacy := capture_state()
	legacy.format=1
	legacy.erase("layout_revision")
	legacy.fields.erase("stage_state")
	if not valid_state(legacy):failures.append("legacy barrel state rejected")
	legacy.fields.stage=3
	if valid_state(legacy):failures.append("legacy redesigned board accepted")

func test_pad_button(router, device: int, button: int, pressed: bool) -> Dictionary:
	var event := InputEventJoypadButton.new()
	event.device=device
	event.button_index=button
	event.pressed=pressed
	return router.feed(event)

func test_pad_axis(router, device: int, axis: int, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device=device
	event.axis=axis
	event.axis_value=value
	router.feed(event)

func run_io_tests(failures: Array[String]) -> void:
	var router = PadRouter.new()
	router.allow_poll=false
	router.allow_save=false
	test_pad_button(router,7,JOY_BUTTON_DPAD_RIGHT,true)
	if router.vector().x!=1:failures.append("controller with nonzero ID cannot move")
	test_pad_button(router,7,JOY_BUTTON_DPAD_RIGHT,false)
	test_pad_axis(router,7,JOY_AXIS_LEFT_Y,-0.9)
	if router.vector().y>=-0.5:failures.append("Bluetooth stick axis ignored")
	router.connected(7,false)
	if router.vector()!=Vector3.ZERO:failures.append("disconnected controller stays held")
	router.connected(12,true)
	test_pad_button(router,12,JOY_BUTTON_A,true)
	if router.vector().z!=1:failures.append("reconnected controller new ID ignored")
	test_pad_button(router,12,JOY_BUTTON_A,false)
	router.begin_calibration()
	for binding in [[0,-1.0],[0,1.0],[1,-1.0],[1,1.0]]:
		test_pad_axis(router,12,binding[0],binding[1])
		test_pad_axis(router,12,binding[0],0)
	for button in [5,8]:
		test_pad_button(router,12,button,true)
		test_pad_button(router,12,button,false)
	if router.calibrating:failures.append("controller calibration cannot complete")
	test_pad_button(router,12,5,true)
	if router.vector().z!=1:failures.append("remapped jump ignored")
	test_pad_button(router,12,5,false)
	if not test_pad_button(router,12,8,true).get("start",false):failures.append("remapped start ignored")
	pad=PadRouter.new()
	pad.allow_poll=false
	pad.allow_save=false
	mode="title"
	var start_event := InputEventJoypadButton.new()
	start_event.device=7
	start_event.button_index=JOY_BUTTON_A
	start_event.pressed=true
	_input(start_event)
	if mode!="intro":failures.append("A cannot start from title")
	mode="play"
	paused=false
	start_event.button_index=JOY_BUTTON_START
	_input(start_event)
	if not paused:failures.append("controller Start cannot pause")
	start_event.pressed=false
	_input(start_event)
	start_event.pressed=true
	_input(start_event)
	if paused:failures.append("controller Start cannot resume")
	_on_pad_connection(7,false)
	if not paused:failures.append("Bluetooth disconnect did not pause")
	paused=false
	for key in music_tracks:
		if music_tracks[key].get_length()<=0.1 or music_tracks[key].data.is_empty():failures.append("empty music "+key)
	mode="play"
	stage=0
	hammer=0
	bonus=5000
	if desired_music()!="barrels":failures.append("barrel music not selected")
	hammer=3
	if desired_music()!="hammer":failures.append("hammer music not selected")
	hammer=0
	bonus=900
	if desired_music()!="warning":failures.append("warning music not selected")
	bonus=5000
	mode="clear"
	stage=3
	level=1
	clear_duration=10
	transition=10
	if desired_music()!="kong_fall":failures.append("Kong fall music missing")
	transition=6
	if desired_music()!="rescue_odd":failures.append("rescue music missing after fall")
	mode="play"
	stage=0
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,true)
	self_test=false
	update_music()
	var stream_before = music.stream
	sfx("jump")
	if not music.playing or music.stream!=stream_before:failures.append("jump interrupted music")
	sound_on=false
	update_music()
	if not music.stream_paused:failures.append("mute did not pause music")
	sound_on=true
	paused=true
	update_music()
	if not music.stream_paused:failures.append("pause did not pause music")
	paused=false
	self_test=true
	music.stop()
	music_key=""
	for voice in effect_players:voice.stop()
	AudioServer.set_bus_mute(0,muted)

func run_timeline_tests(failures: Array[String]) -> void:
	var original_timeline = timeline
	var original_slot := selected_slot
	var ring = Timeline.new(5)
	for i in 8:ring.push({"frame":i})
	if ring.count!=5:failures.append("rewind ring is unbounded")
	for expected in [6,5,4,3]:
		if ring.previous().get("frame",-1)!=expected:failures.append("rewind ring order failed")
	if not ring.previous().is_empty():failures.append("rewind crossed oldest frame")
	ring.push({"frame":99})
	if ring.previous().get("frame",-1)!=3:failures.append("rewind resurrected discarded future")
	# Replay from snapshots on every screen, including lifts and ladders.
	for s in 4:
		stage=s
		level=1
		round_index=0
		setup_stage()
		mode="play"
		paused=false
		invincible=1000
		var snapshot := capture_state()
		var initial_position := player
		if not valid_state(snapshot):failures.append("own snapshot invalid on screen "+str(s))
		for frame in 180:tick(1.0/60.0,Vector3.ZERO)
		var expected := capture_state()
		if not restore_state(snapshot):failures.append("snapshot restore rejected")
		for frame in 180:tick(1.0/60.0,Vector3.ZERO)
		var replay := capture_state()
		if var_to_bytes(expected.fields)!=var_to_bytes(replay.fields) or expected.rng_state!=replay.rng_state:
			failures.append("simulation diverged after restore on screen "+str(s))
		if snapshot.fields.player!=initial_position:failures.append("snapshot aliases live game")
	stage=3
	setup_stage()
	mode="play"
	var saved_ladder := find_ladder(0,1,12)
	climbing=saved_ladder
	grounded=false
	player=Vector2(12,228)
	var on_ladder := capture_state()
	climbing=-1
	player.x=180
	restore_state(on_ladder)
	if climbing!=saved_ladder or player!=Vector2(12,228):failures.append("ladder state not restored")
	# Files are isolated from the user's three slots, including overwrite/restart.
	var storage = Timeline.new()
	storage.directory=DataPaths.user("timeline-tests")
	for slot in range(1,4):
		score=slot*111
		if storage.save_slot(slot,capture_state())!=OK:failures.append("slot save failed "+str(slot))
	var reopened = Timeline.new()
	reopened.directory=storage.directory
	for slot in range(1,4):
		var read: Dictionary = reopened.load_slot(slot)
		if not read.ok or read.state.fields.score!=slot*111:failures.append("persistent slot mixed up "+str(slot))
	score=999
	if reopened.save_slot(1,capture_state())!=OK or reopened.load_slot(1).state.fields.score!=999:failures.append("slot overwrite failed")
	var corrupt := FileAccess.open(reopened.slot_path(3),FileAccess.READ_WRITE)
	corrupt.seek(45)
	corrupt.store_8(corrupt.get_8() ^ 0xff)
	corrupt.close()
	if reopened.load_slot(3).ok:failures.append("corrupted state accepted")
	var invalid := capture_state()
	invalid.fields.climbing=9999
	var before_invalid := player
	if restore_state(invalid) or player!=before_invalid:failures.append("invalid restore mutated game")
	timeline=reopened
	selected_slot=2
	if not load_current_slot() or not paused or score!=222 or climbing!=saved_ladder:failures.append("quick load did not restore and pause")
	selected_slot=3
	var before_bad := var_to_bytes(capture_state().fields)
	if load_current_slot() or before_bad!=var_to_bytes(capture_state().fields):failures.append("bad slot changed live state")
	# Undo a death, then branch the future instead of replaying old inputs.
	timeline=Timeline.new()
	stage=0
	level=1
	round_index=0
	setup_stage()
	mode="play"
	paused=false
	lives=3
	invincible=1000
	reset_history()
	for frame in 180:advance_frame(1.0/60.0,Vector3.ZERO,false)
	die()
	for frame in 30:advance_frame(1.0/60.0,Vector3.ZERO,false)
	for frame in 30:advance_frame(1.0/60.0,Vector3.ZERO,true)
	if mode!="play" or lives!=3:failures.append("rewind cannot undo death")
	var rewound_clock := stage_clock
	var remaining: int = timeline.count
	advance_frame(1.0/60.0,Vector3(1,0,0),false)
	advance_frame(1.0/60.0,Vector3(1,0,0),false)
	if is_rewinding or stage_clock<=rewound_clock or timeline.count!=remaining+1:failures.append("rewind branch did not resume")
	# Cross a screen transition and rewind back across it.
	stage=0
	round_index=0
	setup_stage()
	mode="play"
	reset_history()
	mode="clear"
	transition=0.001
	for frame in 2:advance_frame(1.0/60.0,Vector3.ZERO,false)
	if stage!=3:failures.append("transition setup failed")
	advance_frame(1.0/60.0,Vector3.ZERO,true)
	if stage!=0 or mode!="play":failures.append("rewind cannot cross screen transition")
	timeline=original_timeline
	selected_slot=original_slot
	state_menu=false
	is_rewinding=false
	paused=false
	pending_audio.clear()
	refresh_slots()

func procedural_walk() -> AudioStreamWAV:
	# Original procedural replacement; no historical sample or ROM bytes.
	var pcm=PackedByteArray()
	var noise=RandomNumberGenerator.new()
	noise.seed=81199
	for i in 1764:
		var t=float(i)/22050.0
		var sample=(sin(TAU*170*t)*0.6+noise.randf_range(-1,1)*0.4)*exp(-t*65)*0.32
		pcm.append(int(clampf(sample,-1,1)*127)+128)
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate=22050
	stream.data=pcm
	return stream

