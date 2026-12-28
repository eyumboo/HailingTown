extends SceneTree
## 逐关实战。使用预置满级队伍跑进度、背包和两种规模。独立的数值模拟不以此计算胜率。
const Cup=preload("res://core/cup.gd")
const Journey=preload("res://core/journey.gd")
const Duel=preload("res://battle/duel.gd")
const Venues=preload("res://ui/cup_venues.gd")
var checks:=0
var errors:=0
var wins:=0
var matches:=0


func verify(ok:bool,tag:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error("ladder "+tag)


func fight(entry) -> Dictionary:
	var d:=Duel.new()
	verify(d.start_trainer(entry.lineup,entry.opponents),"start")
	d.bind_bag(entry.bag)
	for count in 3000:
		if not d.outcome.is_empty(): break
		var side:=d.tick()
		if side==1:
			d.resolve(side,d.choose_ai())
		elif side==0:
			var options:=d.options(0)
			var pick:=-1
			for i in 4:
				if not options[i].enabled: continue
				if pick<0 or options[i].get("damage",0)>options[pick].get("damage",0): pick=i
			if pick>=0: d.resolve(0,pick)
	matches+=1
	verify(d.outcome in ["won","lost"],"outcome "+str(entry.entry))
	return d.snapshot()


func _initialize() -> void:
	seed(26013)
	var file:="user://ladder-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())+".json"
	var t:=Journey.new()
	t.file_path=file
	var initial:int=t.coins
	var rivals:=Cup.Rivals.team(2,6,true)
	for unit in rivals: t.discover(unit.id)
	t.storage=t.party.duplicate()
	t.party=rivals
	for order in [[],[0],[0,2,2],[-1,1,2],[0,4,6],[0,1,2,3],[2,1,3,4,2,5]]:
		verify(not Cup.new().register(t,0,order,false),"不合法的队列")
	verify(not Cup.new().register(t,3,[0,1,2],false),"不能越级")
	for k in 4:
		var which:=Venues.active(k)
		verify(which==[0,0,1,2][k] and Venues.ART[which].get_width()>=1200,"场馆画幅")
	for index in 12:
		verify(Cup.next_match(t)==index,"解锁 "+str(index))
		for n in [3,6]:
			var balance:int=t.coins
			var done:=false
			for j in 12:
				var team:=Cup.Rivals.team((11+index-j)%12,6,true)
				for u in team: t.discover(u.id)
				t.party=team
				var order:=range(6)
				if j>0: order.shuffle()
				order.resize(n)
				var entry:=Cup.new()
				verify(entry.register(t,index,order,false),"报名 "+str(index))
				var s:=fight(entry)
				var report:=entry.settle(t,s)
				verify(not report.is_empty() and entry.settle(t,s).is_empty(),"同局仅一次")
				if s.outcome=="won":
					verify(report.reward!="" and entry.first_win==(n==3),"首胜 "+str(index))
					verify(t.marks.has("cup_%d_%d"%[n,index]),"赛制")
					done=true
					wins+=1
					break
				verify(t.coins==balance,"败场无首胜")
			verify(done,"可取胜 "+str(index)+" "+str(n))
			if not done: break
			verify(t.coins==balance+(Cup.COINS[index/3] if n==3 else 0),"首胜计数")
		if not Cup.cleared(t,index): break
		verify(t.save(),"保存")
		t=Journey.new()
		t.restore(file)
		verify(t.loaded and Cup.next_match(t)==index+1,"重载")
	verify(t.coins==initial+1290 and wins==24,"十二场共享一次奖励")
	var free:=Cup.new()
	var before:=[t.party,t.bag,t.marks,t.coins].duplicate(true)
	verify(free.register(t,11,[4,2,1],true),"自由选择")
	var final_state:=fight(free)
	verify(free.settle(t,final_state)!={} and [t.party,t.bag,t.marks,t.coins]==before,"自由赛隔离")
	print("P13_LADDER checks=",checks," errors=",errors," wins=",wins," matches=",matches)
	quit(0 if errors==0 else 1)
