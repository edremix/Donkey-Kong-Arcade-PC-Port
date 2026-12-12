extends SceneTree
var sender
var ticks:=0
func _initialize():call_deferred("start")
func start():
	sender=load("res://android_achievements.gd").new();sender.auto_intent=false;root.add_child(sender)
	sender.set_session(OS.get_cmdline_user_args()[0])
	sender.send_message({"t":"casual","reason":"debug"})
	for event in ["clear_girders","clear_conveyors","clear_elevators","clear_rivets","all_four_one_credit","clean_stage","collect_and_escape","forty_five_second_clear","bonus_bank","third_rescue","fifth_rescue","score_10000","score_40000","score_100000","hammer_four_in_one","three_in_one_arc"]:sender.send_message({"t":"event","name":event})
	sender.send_message({"t":"save_loaded"});sender.send_message({"t":"lboard","id":1,"value":12345});sender.send_message({"t":"presence","text":"Android protocol test"})
func _process(_delta)->bool:
	ticks+=1
	if ticks>360:print("ANDROID_CHANNEL_TEST_DONE");quit()
	return false
