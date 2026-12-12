extends RefCounted
const DataPaths = preload("res://data_paths.gd")
const RATIOS=[0.0,4.0/3,16.0/9,21.0/9,32.0/9]
const LABELS=["ORIGINAL","4:3","16:9","21:9","32:9"]
var language:=0 if OS.get_locale_language()=="de" else 1
var settings_path:=DataPaths.user("display.cfg")
var ratio:=0
var hd:=false
var mobile_full:=false
var opened:=false
var selected:=0
var was_paused:=false
var input_mode:=0
var mobile_preview:=false
var last_size:=Vector2i.ZERO
var last_pad:=false
var stick_latched:=false
func is_mobile():return OS.has_feature("mobile") or mobile_preview
func launcher_mode():return OS.get_environment("RECOMPLAUNCHER")=="1" or Engine.get_meta("recomplauncher",false)
func rows():return (5 if is_mobile() else 4)+(1 if launcher_mode() else 0)
func load_settings():
 var c=ConfigFile.new()
 if c.load(settings_path)==OK:
  language=clampi(c.get_value("view","language",language),0,1)
  ratio=clampi(c.get_value("view","ratio",0),0,4)
  hd=c.get_value("view","hd",false)
  mobile_full=c.get_value("view","full",false)
  input_mode=clampi(c.get_value("view","input",0),0,2)
func save():
 var c=ConfigFile.new()
 c.set_value("view","ratio",ratio);c.set_value("view","hd",hd);c.set_value("view","full",mobile_full)
 c.set_value("view","input",input_mode)
 c.set_value("view","language",language)
 c.save(settings_path)
func apply(g,resize=true):
 var size=DisplayServer.window_get_size()
 last_size=size
 var connected=g.pad.active_device>=0 and g.pad.active_device in Input.get_connected_joypads()
 last_pad=connected
 if is_mobile():
  g.show_touch=input_mode==1 or (input_mode==0 and not connected)
  if OS.has_feature("mobile"):
   DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
 var h:=344 if g.show_touch else 272
 var w:=224 if is_mobile() or ratio==0 else roundi(h*RATIOS[ratio])
 var root=g.get_tree().root
 root.content_scale_size=Vector2i(w,h)
 root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_INTEGER if OS.has_feature("mobile") and not mobile_full else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
 g.position=Vector2((w-224)/2.0,0)
 if OS.has_feature("mobile"):
  DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,mobile_full)
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if mobile_full else DisplayServer.WINDOW_MODE_WINDOWED)
 elif resize and DisplayServer.get_name()!="headless":
  var available=DisplayServer.screen_get_usable_rect().size-Vector2i(80,100)
  var factor=minf(3.0,minf(float(available.x)/w,float(available.y)/h))
  DisplayServer.window_set_size(Vector2i(roundi(w*factor),roundi(h*factor)))
 g.touch_points.clear()
 g.queue_redraw()
func toggle(g):
 opened=not opened
 if opened:
  was_paused=g.paused;g.paused=true
 else:g.paused=was_paused
 g.touch_points.clear()
func change(g,row):
 if row==0:
  if is_mobile():mobile_full=not mobile_full
  else:ratio=wrapi(ratio+1,0,5)
 elif row==1:
  hd=not hd;g.sprite_cache.clear();g.glyph_cache.clear()
 elif is_mobile() and row==2:input_mode=wrapi(input_mode+1,0,3)
 elif row==(3 if is_mobile() else 2):language=1-language
 elif launcher_mode() and row==rows()-2:
  g.get_tree().quit();return
 else:
  toggle(g);return
 apply(g);save()
func input(g,event):
 if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_BACK:
  toggle(g);return true
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_F7:toggle(g);return true
  if opened:
   if event.keycode==KEY_ESCAPE:toggle(g)
   elif event.keycode in [KEY_UP,KEY_DOWN]:selected=wrapi(selected+(1 if event.keycode==KEY_DOWN else -1),0,rows())
   elif event.keycode in [KEY_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT]:change(g,selected)
   return true
 if opened and event is InputEventJoypadMotion:
  if event.axis==JOY_AXIS_LEFT_Y:
   if absf(event.axis_value)<0.35:stick_latched=false
   elif absf(event.axis_value)>0.65 and not stick_latched:
    selected=wrapi(selected+(1 if event.axis_value>0 else -1),0,rows());stick_latched=true
  return true
 if opened and event is InputEventJoypadButton:
  if event.pressed:
   if event.button_index==JOY_BUTTON_DPAD_UP:selected=wrapi(selected-1,0,rows())
   elif event.button_index==JOY_BUTTON_DPAD_DOWN:selected=wrapi(selected+1,0,rows())
   elif event.button_index==JOY_BUTTON_A:change(g,selected)
   elif event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]:toggle(g)
  return true
 var click=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT)
 if click:
  if opened:
   for row in rows():
    if Rect2(12,76+row*29,200,25).has_point(event.position):selected=row;change(g,row)
   return true
  if Rect2(0,24,40,13).has_point(event.position):toggle(g);return true
 return opened
func draw_frame(g):
 var margin:float=g.position.x
 if margin<=0:return
 var h:=344 if g.show_touch else 272
 for side in [-1,1]:
  var x:float=-margin if side<0 else 224
  g.draw_rect(Rect2(x,0,margin,h),Color("080f1d") if hd else Color("080808"))
  for y in range(0,h,24):
   g.draw_line(Vector2(x,y),Vector2(x+margin,y+24),Color("122033"),0.5,true)
  g.draw_line(Vector2(0 if side<0 else 224,0),Vector2(0 if side<0 else 224,h),Color("e94467"),1,true)
  if margin>90:
   var center:float=x+margin/2
   if side<0:
    g.text("DONKEY",Vector2(center-24,66),g.RED)
    g.text("KONG",Vector2(center-16,80),g.GOLD)
    if g.kong_poses.has("idle"):
     for piece in g.kong_poses.idle:
      g.sprite(int(piece.code),Vector2(center-24,112)+Vector2(piece.x,piece.y),g.rom_palettes[int(piece.palette)],piece.flip)
   else:
    g.text("ARCADE",Vector2(center-24,92),g.CYAN)
    g.text("HD" if hd else "CLASSIC",Vector2(center-(8 if hd else 28),112),g.GOLD)
    g.text("F7 BILD",Vector2(center-28,180),g.WHITE)
func draw_ui(g):
 if opened:
  g.draw_rect(Rect2(4,48,216,198),Color("091421"))
  g.centered("BILD UND OPTIK",61,g.CYAN)
  var view=("VOLLBILD" if mobile_full else "ORIGINAL") if is_mobile() else LABELS[ratio]
  var entries=["FORMAT  "+view,"OPTIK   "+("HD" if hd else "CLASSIC")]
  if is_mobile():
   entries.append("INPUT  "+["AUTO","TOUCH","GAMEPAD"][input_mode])
  entries.append("SPRACHE DEUTSCH" if language==0 else "LANGUAGE ENGLISH")
  if launcher_mode():entries.append("QUIT")
  entries.append("ZURUECK")
  for i in entries.size():
   g.draw_rect(Rect2(12,76+i*29,200,25),Color("294361") if i==selected else Color("132339"))
   g.centered(entries[i],85+i*29,g.WHITE)
  g.centered("OHNE STRECKEN",225,g.GOLD)
  g.centered("SELECT ODER B ZURUECK",237,g.CYAN)
 else:
  g.draw_rect(Rect2(0,24,40,13),Color("122033"))
  g.text("BILD",Vector2(4,27),g.CYAN)
func upscale(source:Image)->Image:
 # Scale2x preserves the pixel silhouette while connecting diagonal contours.
 var w=source.get_width();var h=source.get_height()
 var out=Image.create(w*2,h*2,false,Image.FORMAT_RGBA8)
 for y in h:
  for x in w:
   var e=source.get_pixel(x,y)
   var b=source.get_pixel(x,maxi(0,y-1));var d=source.get_pixel(maxi(0,x-1),y)
   var f=source.get_pixel(mini(w-1,x+1),y);var v=source.get_pixel(x,mini(h-1,y+1))
   out.set_pixel(x*2,y*2,d if d==b and b!=f and d!=v else e)
   out.set_pixel(x*2+1,y*2,f if b==f and b!=d and f!=v else e)
   out.set_pixel(x*2,y*2+1,d if d==v and d!=b and v!=f else e)
   out.set_pixel(x*2+1,y*2+1,f if v==f and d!=v and b!=f else e)
 return out
func enhance(image:Image)->Image:
 var out=upscale(upscale(image))
 var original=out.duplicate()
 for y in out.get_height():
  for x in out.get_width():
   var c=original.get_pixel(x,y)
   if c.a==0:continue
   if y==0 or original.get_pixel(x,y-1).a==0:c=c.lightened(0.23)
   elif y==out.get_height()-1 or original.get_pixel(x,y+1).a==0:c=c.darkened(0.22)
   out.set_pixel(x,y,c)
 return out


func refresh(g):
 if not is_mobile():return
 var connected=g.pad.active_device>=0 and g.pad.active_device in Input.get_connected_joypads()
 if DisplayServer.window_get_size()!=last_size or connected!=last_pad:apply(g,false)

