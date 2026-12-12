extends RefCounted
const DataPaths = preload("res://data_paths.gd")
## Device-independent controller state, including reconnects and per-GUID bindings.
const STEPS = ["left","right","up","down","jump","start"]
const LABELS = ["LINKS","RECHTS","OBEN","UNTEN","SPRINGEN","START UND PAUSE"]
var states := {}
var active_device := -1
var profiles := {}
var calibrating := false
var calibration_step := 0
var pending := {}
var waiting_release := false
var release_binding := {}
var allow_save := true
var allow_poll := true

func load_profiles() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(DataPaths.user("controllers.cfg"))==OK:
		var saved = cfg.get_value("controllers","profiles",{})
		if saved is Dictionary: profiles=saved

func ensure_device(device: int) -> void:
	if not states.has(device): states[device]={"buttons":{},"axes":{}}

func device_key(device: int) -> String:
	if device not in Input.get_connected_joypads():return "generic"
	var guid := Input.get_joy_guid(device)
	return guid if not guid.is_empty() else "generic"

func defaults(action: String) -> Array:
	match action:
		"left":return [{"kind":"button","index":JOY_BUTTON_DPAD_LEFT},{"kind":"axis","index":JOY_AXIS_LEFT_X,"sign":-1}]
		"right":return [{"kind":"button","index":JOY_BUTTON_DPAD_RIGHT},{"kind":"axis","index":JOY_AXIS_LEFT_X,"sign":1}]
		"up":return [{"kind":"button","index":JOY_BUTTON_DPAD_UP},{"kind":"axis","index":JOY_AXIS_LEFT_Y,"sign":-1}]
		"down":return [{"kind":"button","index":JOY_BUTTON_DPAD_DOWN},{"kind":"axis","index":JOY_AXIS_LEFT_Y,"sign":1}]
		"jump":return [{"kind":"button","index":JOY_BUTTON_A},{"kind":"button","index":JOY_BUTTON_B}]
		"start":return [{"kind":"button","index":JOY_BUTTON_START}]
	return []

func binding_strength(state: Dictionary, binding: Dictionary) -> float:
	if binding.get("kind","")=="button":return 1.0 if state.buttons.get(int(binding.get("index",-1)),false) else 0.0
	if binding.get("kind","")=="axis":
		var value: float = float(state.axes.get(int(binding.get("index",-1)),0.0))*float(binding.get("sign",1))
		return clampf((value-0.25)/0.75,0,1)
	return 0.0

func strength_for(device: int, action: String) -> float:
	if not states.has(device):return 0
	var profile = profiles.get(device_key(device),{})
	var bindings: Array = defaults(action)
	if profile is Dictionary and profile.get(action) is Dictionary:bindings=[profile[action]]
	var value := 0.0
	for b in bindings:value=maxf(value,binding_strength(states[device],b))
	return value

func connected(device: int, present: bool) -> void:
	if present:
		ensure_device(device)
		if active_device<0:active_device=device
	else:
		states.erase(device)
		if active_device==device:active_device=-1

func poll() -> void:
	if OS.get_environment("RECOMPLAUNCHER")=="1" and DisplayServer.get_name()!="headless" and not DisplayServer.window_is_focused():
		for state in states.values():
			state.buttons.clear()
			state.axes.clear()
		return
	if not allow_poll:return
	for device in Input.get_connected_joypads():
		ensure_device(device)
		if active_device<0:active_device=device
		for button in JOY_BUTTON_MAX:states[device].buttons[button]=Input.is_joy_button_pressed(device,button)
		for axis in JOY_AXIS_MAX:states[device].axes[axis]=Input.get_joy_axis(device,axis)

func vector() -> Vector3:
	poll()
	if active_device<0:return Vector3.ZERO
	return Vector3(strength_for(active_device,"right")-strength_for(active_device,"left"),strength_for(active_device,"down")-strength_for(active_device,"up"),strength_for(active_device,"jump"))

func begin_calibration() -> void:
	calibrating=true
	calibration_step=0
	pending.clear()
	waiting_release=false

func cancel_calibration() -> void:
	calibrating=false
	pending.clear()

func feed(event: InputEvent) -> Dictionary:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):return {}
	var device := event.device
	ensure_device(device)
	var old_start := strength_for(device,"start")>0.5
	var old_jump := strength_for(device,"jump")>0.5
	var old_up := strength_for(device,"up")>0.5
	var old_down := strength_for(device,"down")>0.5
	var candidate := {}
	if event is InputEventJoypadButton:
		states[device].buttons[event.button_index]=event.pressed
		if event.pressed:candidate={"kind":"button","index":event.button_index}
	else:
		states[device].axes[event.axis]=event.axis_value
		if absf(event.axis_value)>0.3:active_device=device
		if absf(event.axis_value)>0.75:candidate={"kind":"axis","index":event.axis,"sign":signf(event.axis_value)}
	if not candidate.is_empty():active_device=device
	if calibrating:
		if waiting_release:
			if device==active_device and binding_strength(states[device],release_binding)<0.2:waiting_release=false
		elif not candidate.is_empty():
			pending[STEPS[calibration_step]]=candidate
			calibration_step+=1
			release_binding=candidate
			waiting_release=true
			if calibration_step==STEPS.size():
				profiles[device_key(device)]=pending.duplicate(true)
				calibrating=false
				if allow_save:
					var cfg := ConfigFile.new()
					cfg.set_value("controllers","profiles",profiles)
					cfg.save(DataPaths.user("controllers.cfg"))
		return {}
	return {"start":not old_start and strength_for(device,"start")>0.5,"jump":not old_jump and strength_for(device,"jump")>0.5,"up":not old_up and strength_for(device,"up")>0.5,"down":not old_down and strength_for(device,"down")>0.5}

