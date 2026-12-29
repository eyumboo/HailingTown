extends SceneTree
## 分进程检查 0.2.17 旧档中的珍稀个体、队伍设置与三个独立槽位。只在隔离目录运行。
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
	if args.size()!=2 or args[0] not in ["--write","--play","--read"] or not args[1].is_valid_int() or not OS.get_user_data_dir().replace("\\","/").contains("/.tools/runtime-p26-"):
		quit(2)
		return
	for slot in range(1,4):
		var path:=Slots.path_for(slot,"user://amber-upgrade-"+args[1]+".json")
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
			t.marks.bloom_net=true
			t.marks.bloom_boss=true
			var prior:Dictionary=load("res://ui/sky_trip.gd").new().fighter("bud12",38)
			prior.rare=slot!=2
			prior.nickname="小风"+str(slot)
			t.storage.append(prior)
			t.discover("bud12")
			t.travel_to("coral")
			t.feet=Vector2(406,620)
			_check(t.VERSION==16 and t.save(),"0.2.17 写入旧档")
		else:
			_check(t.loaded and t.VERSION==17 and t.boss_won and t.marks.has_all(["story_bread","sky_altar","bloom_net","bloom_boss"]),"继承三地首胜和尾声")
			_check(t.party.size()==2 and t.party[1].get("rare",false) and t.party[1].get("favorite",false),"保留珍稀收藏")
			_check(t.coins==slot*1000+39 and t.party[1].nickname=="浪花"+str(slot) and t.following==(slot!=3),"槽位隔离")
			_check(t.hero==("c2" if slot==2 else "a1"),"主角")
			_check(t.marks.has("field_coral_shell")==(slot!=1),"星贝独立")
			_check(not t.marks.has("amber_trial") and not t.marks.has("tale_trial"),"无测试记录")
			_check(t.seen.has("bud12") and not t.storage.is_empty() and t.storage[0].nickname=="小风"+str(slot) and t.storage[0].get("rare",false)==(slot!=2),"腹地伙伴")
			if args[0]=="--play":
				_check(t.zone=="coral" and t.feet.distance_to(Vector2(406,620))<2.,"旧位置")
				_check(not t.marks.has("amber_portal") and not t.seen.has("sun19"),"旧档未冒领")
				var tales=load("res://core/legends.gd")
				t.travel_to("sunken")
				t.feet=load("res://world/amber/layout.gd").SPAWN.sunken
				for id in ["sun01","sun16","sun19","sun20"]:
					var u:Dictionary=tales.unit(t,id,40,slot==3,slot!=1)
					u.locked=true
					t.storage.append(u)
					t.discover(id)
					if slot==3: t.hunt.record(u)
				t.marks.amber_portal=true
				t.marks.tale_join_sun19=true
				if slot!=1: t.marks.tale_done_sun19=true
				if slot==3: t.marks.tale_rare_sun19=true
				_check(t.save(),"新版写入")
			else:
				_check(t.zone=="sunken" and t.feet.distance_to(load("res://world/amber/layout.gd").SPAWN.sunken)<2.,"沙海位置")
				_check(t.marks.has("amber_portal") and t.marks.has("tale_join_sun19") and t.marks.has("tale_done_sun19")== (slot!=1) and t.marks.has("tale_rare_sun19")== (slot==3),"列传分槽")
				_check(t.seen.has("sun19") and t.storage.size()==5,"四种新增个体")
				if t.storage.size()==5:
					_check(t.storage[1].stage==2 and t.storage[2].stage==0 and t.storage[3].stage==int(slot!=1) and t.storage[4].stage==2,"自然进化、单形态与剧情觉醒")
					for i in range(1,5):
						_check(t.storage[i].get("rare",false)==(slot==3) and t.storage[i].get("locked",false),"珍稀与锁定")
			var backup:=path+".p25.bak"
			_check(FileAccess.file_exists(backup),"上版备份")
			if FileAccess.file_exists(backup):
				_check(JSON.parse_string(FileAccess.get_file_as_string(backup)).version==16,"备份仍是原版")
	print("P26_SLOTS %s checks=%d errors=%d"%[args[0],checks,failed])
	quit(int(failed>0))
