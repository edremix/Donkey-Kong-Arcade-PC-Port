extends RefCounted
const Tracker=preload("res://achievements.gd")
static func run(game,failures:Array[String]):
 var old=game.achievements
 var messages:Array=[]
 var a=Tracker.new(func(m):
  messages.append(m)
  if old.emit.is_valid():old.emit.call(m))
 a.scored(100000)
 if not messages.is_empty():failures.append("achievements fired before a credit")
 a.new_credit()
 a.scored(9999)
 if not messages.is_empty():failures.append("score threshold fired early")
 a.scored(10000);a.scored(10000)
 if messages.filter(func(m):return m.get("name")=="score_10000").size()!=1:failures.append("duplicate score event")
 a.scored(100000)
 for stage in range(4):
  a.begin_stage(1,stage,[{"kind":"hat"},{"kind":"hammer"}])
  a.pickup("hat");a.frame(true);a.finish(stage,1,100000,5000)
 if not a.sent.has("all_four_one_credit") or not a.sent.has("collect_and_escape"):failures.append("stage/item achievement missing")
 a.finish(3,5,100000,5000)
 a.pickup("hammer")
 for i in range(4):a.hammer_hit()
 a.jumped(3)
 for name in ["third_rescue","fifth_rescue","hammer_four_in_one","three_in_one_arc"]:
  if not a.sent.has(name):failures.append("missing event: "+name)
 a.new_credit();a.begin_stage(1,0,[]);a.died();a.begin_stage(1,0,[]);a.finish(0,1,0,0)
 if a.sent.has("clean_stage") or a.sent.has("forty_five_second_clear"):failures.append("death reset a stage challenge")
 a.new_credit();a.begin_stage(1,0,[])
 for i in range(2701):a.frame(true)
 a.finish(0,1,0,0)
 if a.sent.has("forty_five_second_clear"):failures.append("slow stage awarded fast clear")
 a.assisted("rewind");a.new_credit()
 if not a.casual:failures.append("new credit restored Ranked eligibility")
 a.loaded()
 if not a.casual or a.cleared_mask!=0:failures.append("loaded state retained counters or Ranked eligibility")
 a.game_over(12345);a.game_over(99999)
 if messages.filter(func(m):return m.t=="lboard").size()!=1:failures.append("leaderboard submitted twice")
 a.presence(2,2,12345)
 # Actual game hooks: successful load and rewind taint the same non-rewindable tracker.
 game.achievements=a
 game.start_game();game.mode="play";game.points(10000,game.player,false)
 if not a.sent.has("score_10000"):failures.append("game score hook missing")
 game.reset_history();game.advance_frame(1.0/60,Vector3.ZERO,false)
 a.casual=false
 game.advance_frame(1.0/60,Vector3.ZERO,true)
 if not a.casual:failures.append("actual rewind did not mark Casual")
 var snapshot=game.capture_state()
 if not game.restore_state(snapshot) or not a.casual:failures.append("restore hook missing")
 game.self_test=true
 var previous_directory=game.timeline.directory
 game.timeline.directory=preload("res://data_paths.gd").user("achievement-tests")
 game.mode="play"
 a.casual=false
 if not game.save_current_slot() or not a.casual:failures.append("creating a save state did not mark Casual")
 if not game.load_current_slot():failures.append("actual load hook failed")
 game.timeline.directory=previous_directory
 if not messages.any(func(m):return m.t=="save_loaded"):failures.append("state load notification missing")
 game.achievements=old
 print("ACHIEVEMENT_TESTS_OK: thresholds, all events, death/time limits, sticky Casual, game hooks and leaderboard")
