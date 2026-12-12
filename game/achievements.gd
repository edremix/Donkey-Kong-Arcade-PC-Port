extends RefCounted
# Session state deliberately lives outside Timeline.FIELDS: rewind cannot restore Ranked eligibility.
var emit:Callable
var casual:=false
var run_active:=false
var sent:Dictionary={}
var stage_key:=""
var stage_deaths:=0
var stage_frames:=0
var collected:=0
var total_items:=0
var hammer_hits:=0
var cleared_mask:=0
var frame_total:=0
var last_presence:=""
func _init(sender:Callable=Callable()):emit=sender
func send(kind:String,fields:Dictionary={}):
 if emit.is_valid():
  var message=fields.duplicate();message["t"]=kind;emit.call(message)
func unlock(event:String):
 if sent.has(event):return
 sent[event]=true;send("event",{"name":event})
func assisted(reason:String):
 if casual:return
 casual=true;send("casual",{"reason":reason})
func loaded():
 assisted("save_state");send("save_loaded");restored()
func restored():
 # Unstored counters must not combine pre-load progress with the restored world.
 sent.clear();stage_key="";stage_deaths=1;stage_frames=0
 collected=0;total_items=0;hammer_hits=0;cleared_mask=0;run_active=true
func new_credit():
 sent.clear();cleared_mask=0;stage_key="";frame_total=0;run_active=true
 # casual stays true until the process/session ends, including subsequent credits.
func begin_stage(level:int,stage:int,items:Array):
 var key="%d:%d"%[level,stage]
 if key!=stage_key:
  stage_deaths=0;stage_frames=0
 stage_key=key;collected=0;hammer_hits=0
 total_items=items.filter(func(i):return i.kind!="hammer").size()
func frame(playing:bool):
 if playing and run_active:stage_frames+=1;frame_total+=1
func pickup(kind:String):
 if not run_active:return
 if kind=="hammer":hammer_hits=0
 else:collected+=1
func hammer_hit():
 if not run_active:return
 hammer_hits+=1
 if hammer_hits>=4:unlock("hammer_four_in_one")
func jumped(count:int):
 if run_active and count>=3:unlock("three_in_one_arc")
func scored(value:int):
 if not run_active:return
 for threshold in [10000,40000,100000]:
  if value>=threshold:unlock("score_%d"%threshold)
func died():
 if run_active:stage_deaths+=1;hammer_hits=0
func finish(stage:int,level:int,score:int,bonus:int):
 if not run_active:return
 unlock(["clear_girders","clear_conveyors","clear_elevators","clear_rivets"][stage])
 cleared_mask|=1<<stage
 if cleared_mask==15:unlock("all_four_one_credit")
 if stage_deaths==0:
  unlock("clean_stage")
  if total_items>0 and collected==total_items:unlock("collect_and_escape")
  if stage_frames<=45*60:unlock("forty_five_second_clear")
 if bonus>=5000:unlock("bonus_bank")
 if stage==3:
  if level>=3:unlock("third_rescue")
  if level>=5:unlock("fifth_rescue")
 scored(score)
func game_over(score:int):
 if run_active:send("lboard",{"id":1,"value":score});run_active=false
func presence(level:int,stage:int,score:int):
 var value="Level %d | %s | Score %d"%[level,["Girders","Conveyors","Elevators","Rivets"][stage],score]
 if value!=last_presence:last_presence=value;send("presence",{"text":value})
