extends SceneTree
## 搭配 0.2.1 和 0.2.2 的两个 Windows 程序，同一隔离目录三次启动。
## 仅使用两个版本共有的接口，旧程序写入、首次迁移、再次读取。
const Journey = preload("res://core/journey.gd")
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
var errors := 0
var checks := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_valid_int() or args[0] not in ["--write","--migrate","--read"]:
		quit(2)
		return
	var path := "user://p9-transfer-%s.json" % args[1]
	if args[0]=="--write": _write(path)
	else: _read(path,args[0]=="--migrate")
	print("P9-UPGRADE ",args[0]," checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _check(ok: bool, reason: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error("upgrade "+reason)


func _write(path: String) -> void:
	var trip := Journey.new()
	trip.restore(path)
	_check(not trip.loaded and Journey.VERSION==4,"fresh 0.2.1")
	trip.hero="c2"
	trip.following=false
	trip.trainer_won=true
	trip.boss_won=true
	trip.travel_to("vault")
	trip.feet=Vector2(300,201)
	trip.vault.bell_a=true
	trip.vault.bell_b=true
	trip.vault.hidden=true
	trip.vault.elite=true
	var u: Dictionary = trip.party[0]
	Growth.award(u,170)
	Growth.spend(u,5)
	Growth.spend(u,5)
	Growth.spend(u,1)
	Growth.equip(u,3,8)
	u.hp=37
	var young: Dictionary = trip.party[1]
	trip.bag.crystal=4
	trip.use_item("crystal",1)
	trip.use_item("crystal",1)
	_check(young.level==1 and young.stage==2,"legacy crystal evolution")
	var stored:=Species.make("ex07")
	Growth.ensure(stored)
	Growth.award(stored,210)
	stored.hp=0
	trip.storage.append(stored)
	trip.bag.chest=3
	trip.cooldowns["ex42"]=9.5
	_check(trip.save(),"prior save")
	_check(young.stage==2 and stored.stage==1 and u.stage==1,"early forms")
	_check(trip.bag.crystal==2 and trip.bag.chest==3 and Growth.free_points(u)==9,"old inventory and unspent points")


func _read(path: String, first: bool) -> void:
	var archive:=path+".p6.bak"
	var original:=FileAccess.get_file_as_string(path if first else archive)
	var raw: Dictionary = JSON.parse_string(original)
	_check(raw.version==4 and Journey.VERSION==5,"version")
	var trip:=Journey.new()
	trip.restore(path)
	_check(trip.loaded and trip.error.is_empty() and trip.hero=="c2" and not trip.following and trip.boss_won,"journey")
	_check(trip.trainer_won and trip.zone=="vault" and trip.feet==Vector2(300,201),"position")
	_check(trip.vault.bell_a and trip.vault.bell_b and trip.vault.hidden and trip.vault.elite and not trip.vault.boss,"progress")
	_check(trip.evolutions.is_empty() and trip.party[1].level==1 and trip.party[1].stage==2 and trip.storage[0].stage==1 and trip.storage[0].hp==0,"no downgrade or replay")
	var u:Dictionary=trip.party[0]
	_check(u.level==5 and u.stage==1 and u.xp==14 and u.hp==37,"lead")
	_check(u.iv==raw.party[0].iv.map(func(n):return int(n)) and u["trait"].name==raw.party[0]["trait"],"individual")
	_check(u.points==[0,1,0,0,0,2] and Growth.free_points(u)==9,"manual + banked points")
	_check(trip.bag.crystal==5 and trip.bag.chest==(3 if first else 2),"one time compensation")
	if first:
		_check(u.moves==[0,1,2,8] and Growth.equip(u,0,5),"guard as only free move")
		trip.use_item("chest")
		_check(trip.bag.crystal==5 and trip.bag.chest==2,"no duplicate crystal")
		_check(trip.save(),"save upgraded")
	_check(u.moves==[5,1,2,8] and Growth.valid_moves(u,u.moves),"loadout")
	_check(trip.bag.potion==5 and trip.bag.revive==2,"medicine")
	_check(FileAccess.get_file_as_string(archive)==original,"retained original")
	var v5:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(v5.version==5 and v5.bag.crystal==5,"persist conversion")
	trip.vault_action("hidden")
	_check(trip.bag.crystal==5 and trip.bag.chest==2,"hidden not reissued")
