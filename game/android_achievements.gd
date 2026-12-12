extends Node
# Game-side Recomp Achievements protocol v1; Android uses an authenticated local TCP channel.
# No account API or remote endpoint. See upstream docs/SPEC.md (game implementations permitted).
var auto_intent:=true
var session:=""
var port:=0
var secret:=""
var peer:StreamPeerTCP
var queued:Array[PackedByteArray]=[]
var wire:Array[PackedByteArray]=[]
var offset:=0
var input:=""
var frame:=0
var retry:=0.0
var intent_timer:=0.0
var connected:=false
var casual_reason:=""
func _ready():
	if auto_intent:read_intent()
func read_intent():
	if not Engine.has_singleton("AndroidRuntime"):return
	var activity=Engine.get_singleton("AndroidRuntime").getActivity()
	if activity==null:return
	var intent=activity.getIntent()
	var value=intent.getStringExtra("RL_SESSION")
	var launcher=intent.getStringExtra("RECOMPLAUNCHER")
	Engine.set_meta("recomplauncher",launcher=="1" or (value is String and not value.is_empty()))
	if value is String and value!=session:set_session(value)
func set_session(value:String):
	if value==session:return
	if peer!=null:peer.disconnect_from_host()
	peer=null;wire.clear();queued.clear();offset=0;connected=false;input=""
	var parts=value.split(":")
	if parts.size()!=3 or parts[0]!="tcp" or not parts[1].is_valid_int() or parts[2].length()>128 or parts[2].is_empty() or "\n" in parts[2] or "\r" in parts[2]:
		session="";return
	port=int(parts[1])
	if port<1 or port>65535:session="";return
	session=value;secret=parts[2];retry=0
	if Engine.get_meta("dk_credit_started",false):casual_reason="continued_session"
func send_message(message:Dictionary):
	if session.is_empty():return
	var copy=message.duplicate()
	if copy.t=="casual":casual_reason=str(copy.reason)
	elif copy.t!="presence":copy.frame=frame
	if queued.size()>=4096:
		queued.clear();casual_reason="event_overflow"
		queued.append((JSON.stringify({"t":"casual","reason":casual_reason})+"\n").to_utf8_buffer())
	queued.append((JSON.stringify(copy)+"\n").to_utf8_buffer())
func _process(delta:float):
	frame+=1;intent_timer+=delta;retry-=delta
	if auto_intent and intent_timer>=1:intent_timer=0;read_intent()
	if session.is_empty():return
	if peer==null:
		if retry>0:return
		peer=StreamPeerTCP.new();peer.connect_to_host("127.0.0.1",port);retry=2
	peer.poll()
	var state=peer.get_status()
	if state==StreamPeerTCP.STATUS_ERROR or state==StreamPeerTCP.STATUS_NONE:
		# A partially sent line is retried whole; duplicate events are harmless to the launcher.
		if not wire.is_empty():
			for i in range(wire.size()-1,-1,-1):
				if wire[i].get_string_from_utf8().begins_with("{") and '"t":"hello"' not in wire[i].get_string_from_utf8():queued.push_front(wire[i])
		peer=null;wire.clear();offset=0;connected=false;input="";return
	if state!=StreamPeerTCP.STATUS_CONNECTED:return
	if not connected:
		connected=true;wire.append((secret+"\n").to_utf8_buffer())
		wire.append((JSON.stringify({"t":"hello","sdk":1,"console":"","memory":false,"version":"1.1.0"})+"\n").to_utf8_buffer())
		if not casual_reason.is_empty():wire.append((JSON.stringify({"t":"casual","reason":casual_reason})+"\n").to_utf8_buffer())
	while peer.get_available_bytes()>0:
		var result=peer.get_partial_data(mini(peer.get_available_bytes(),65536))
		if result[0]!=OK:break
		input+=result[1].get_string_from_utf8()
		if input.length()>262144:peer.disconnect_from_host();input="";break
		while "\n" in input:
			var end=input.find("\n");var message=JSON.parse_string(input.left(end));input=input.substr(end+1)
			if message is Dictionary and message.get("t")=="list":wire.append('{"t":"list_ok","rules":0,"boards":0,"presence":false}\n'.to_utf8_buffer())
	while not queued.is_empty():wire.append(queued.pop_front())
	flush()
func flush():
	if peer==null or peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED:return
	while not wire.is_empty():
		var bytes=wire[0];var sent=peer.put_partial_data(bytes.slice(offset))
		if sent[0]!=OK or sent[1]==0:return
		offset+=sent[1]
		if offset<bytes.size():return
		wire.pop_front();offset=0
func _exit_tree():
	while not queued.is_empty():wire.append(queued.pop_front())
	flush()
	if peer!=null:peer.disconnect_from_host()
