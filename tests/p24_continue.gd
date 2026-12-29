extends SceneTree
## 分进程检查 0.2.15 旧档中的珍稀个体、队伍设置与三个独立槽位。只在隔离目录运行。
const Slots=preload("res://core/save_slots.gd")
const Journey=preload("res://core/journey.gd")
var checks:=0
var failed:=0


func _check(condition:bool,label:String)->void:
	checks+=1
	if not condition:
		push_error(label)
		failed+=1


func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["--write","--play","--read"] or not args[1].is_valid_int() or not OS.get_user_data_dir().replace("\\","/").contains("/.tools/runtime-p24-"):
		quit(2)
		return
	for slot in range(1,4):
		var path:=Slots.path_for(slot,"user://upgrade-"+args[1]+".json")
		var t:=Journey.new()
		t.restore(path)
		if args[0]=="--write":
			if t.loaded or FileAccess.file_exists(path):
				quit(2)
				return
			t.hero="c2" if slot==2 else "a1"
			t.coins=slot*1000+39
			t.following=slot!=3
			t.marks.adopt_start=true
			t.marks.adopt_ember=true
			t.marks.adopt_tide=true
			_check(t.adopt_pair(),"收养")
			t.party[1].rare=true
			t.party[1].favorite=true
			t.party[1].nickname="浪花"+str(slot)
			t.marks.sky_altar=true
			t.marks.story_bread=true
			t.boss_won=true
			t.marks.visit_shore=true
			t.travel_to("shore")
			t.feet=Vector2(405,520)
			_check(t.save(),"旧版写入")
		else:
			_check(t.loaded and t.zone=="shore" and t.boss_won and t.marks.has("story_bread"),"旧首胜和尾声")
			_check(t.party.size()==2 and t.party[1].get("rare",false) and t.party[1].get("favorite",false),"珍稀收藏")
			_check(t.coins==slot*1000+39 and t.party[1].nickname=="浪花"+str(slot) and t.following==(slot!=3),"槽位隔离")
			_check(t.hero==("c2" if slot==2 else "a1"),"主角")
			var stories=load("res://core/reunions.gd")
			if args[0]=="--play":
				_check(stories.info(t,"ninth").open and stories.info(t,"bread").open,"旧进度恢复重逢")
				_check(stories.act(t,"ninth",0).ok,"支线接续")
				_check(t.save(),"新版写入")
			else:
				_check(stories.info(t,"ninth").step==1,"新版重读")
	print("P24_SLOTS %s checks=%d errors=%d"%[args[0],checks,failed])
	quit(int(failed>0))
