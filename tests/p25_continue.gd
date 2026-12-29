extends SceneTree
## 分进程检查 0.2.16 旧档中的珍稀个体、队伍设置与三个独立槽位。只在隔离目录运行。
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
	if args.size()!=2 or args[0] not in ["--write","--play","--read"] or not args[1].is_valid_int() or not OS.get_user_data_dir().replace("\\","/").contains("/.tools/runtime-p25-"):
		quit(2)
		return
	for slot in range(1,4):
		var path:=Slots.path_for(slot,"user://bloom-upgrade-"+args[1]+".json")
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
			for mark in ["bay_portal","bay_boss","bay_door","rt_hangar_boss","visit_coral"]:
				t.marks[mark]=true
			if slot!=1: t.marks.field_coral_shell=true
			t.travel_to("coral")
			t.feet=Vector2(406,620)
			_check(t.save(),"旧版写入")
		else:
			_check(t.loaded and t.zone=="coral" and t.boss_won and t.marks.has("story_bread"),"旧首胜和尾声")
			_check(t.party.size()==2 and t.party[1].get("rare",false) and t.party[1].get("favorite",false),"珍稀收藏")
			_check(t.coins==slot*1000+39 and t.party[1].nickname=="浪花"+str(slot) and t.following==(slot!=3),"槽位隔离")
			_check(t.hero==("c2" if slot==2 else "a1"),"主角")
			var cave=load("res://ui/bloom_route.gd")
			_check(cave.entry(t).open and not cave.entry(t).done and t.feet.distance_to(cave.LANDING)<2.,"洞口旧位置")
			_check(t.marks.has("field_coral_shell")==(slot!=1),"星贝独立")
			_check(not t.marks.has("bloom_trial") and not t.marks.has("bloom_boss"),"无临时进度")
			if args[0]=="--play":
				_check(not t.marks.has("bloom_0_left") and not t.seen.has("bud12"),"旧档未冒领")
				var unit:Dictionary=load("res://ui/sky_trip.gd").new().fighter("bud12",38)
				unit.rare=slot!=2
				unit.nickname="小风"+str(slot)
				t.storage.append(unit)
				t.discover(unit.id)
				t.marks.bloom_0_left=true
				if slot==3: t.marks.bloom_0_right=true
				_check(t.save(),"新版写入")
			else:
				_check(t.marks.has("bloom_0_left") and t.marks.has("bloom_0_right")== (slot==3),"记住各档机关")
				_check(t.seen.has("bud12") and t.storage.size()==1,"新族可保存")
				if t.storage.size()==1:
					var unit:Dictionary=t.storage[0]
					_check(unit.id=="bud12" and unit.level==38 and unit.stage==2 and unit.get("rare",false)==(slot!=2),"新族最终形态")
					_check(unit.nickname=="小风"+str(slot),"新族昵称")
	print("P25_SLOTS %s checks=%d errors=%d"%[args[0],checks,failed])
	quit(int(failed>0))
