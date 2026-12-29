extends RefCounted
## 三个按键直接改变画面中的物件。提示只求当前局面到终点的下一步，不替玩家解题。
const GAMES := {
	"sun15":{
		"name":"解缆","rule":"把两根绳索调到铜环处。绳太短或太长都拉不动。",
		"labels":["左缆","右缆"],"actions":["松左 2 · 收右 1","两缆各收 1","松右 1"],
		"kind":"balance","start":[5,1],"goal":[3,5],"delta":[[-2,1],[1,1],[0,-1]]},
	"sun15_rise":{
		"name":"同一股力","rule":"两只绞盘各有六个卡齿。让两支指针对准各自的金点。",
		"labels":["船头","船尾"],"actions":["头进两格","尾进两格","头进尾退一格"],
		"kind":"dial","start":[4,2],"goal":[1,5],"delta":[[2,0],[0,2],[1,-1]]},
	"sun16":{
		"name":"剪去焦花","rule":"剪过的灯会换一次明暗。让五盏灯都亮起来。",
		"labels":["一","二","三","四","五"],"actions":["剪一、二","剪二、三、四","剪四、五"],
		"kind":"switch","start":[0,1,0,1,0],"goal":[1,1,1,1,1],"delta":[[1,1,0,0,0],[0,1,1,1,0],[0,0,0,1,1]]},
	"sun17":{
		"name":"梦里的声音","rule":"从左往右，把每颗梦泡送给能发出这声音的伙伴。",
		"labels":["沙沙","叮当","哗啦"],"actions":["树叶","风铃","小溪"],
		"kind":"echo","order":[1,0,2,0,1],"goal":[1,0,2,0,1]},
	"sun18":{
		"name":"空位也有星光","rule":"从 1 号星顺时针走，依次落在 3、4、2、5。踩错会回到起点。",
		"labels":["一","二","三","四","五"],"actions":["走一格","走两格","走三格"],
		"kind":"orbit","goal":[0,2,3,1,4]},
	"sun19":{
		"name":"昨天的脚印","rule":"脚印由左向右出现。沿原路返回，从最后一枚开始踩。",
		"labels":["左","中","右"],"actions":["向左","向前","向右"],
		"kind":"echo","order":[0,0,2,1,2],"goal":[2,1,2,0,0]},
	"sun19_rise":{
		"name":"把影子牵回来","rule":"从左往右，照着镜子走。左右互换，中间仍向前。",
		"labels":["左","中","右"],"actions":["向左","向前","向右"],
		"kind":"echo","order":[1,2,2,0,1,0],"goal":[1,0,0,2,1,2]},
	"sun20":{
		"name":"迎风的缺口","rule":"竖起四片鳞墙，只给中间的小脚印留门。再按一次可放下。",
		"labels":["西","西南","门","东南","东"],"actions":["翻转西侧三片","翻转东侧三片","翻转门旁两片"],
		"kind":"switch","start":[0,1,0,1,0],"goal":[1,1,0,1,1],"delta":[[1,1,1,0,0],[0,0,1,1,1],[0,1,0,1,0]]},
	"ember":{
		"name":"灰下的火种","rule":"火过旺就会烧光干草。把炉火和余炭同时停在金线。",
		"labels":["炉火","余炭"],"actions":["添柴  +2 / −1","拢灰  −1 / +2","压火  −1 / −1"],
		"kind":"balance","start":[1,3],"goal":[4,3],"delta":[[2,-1],[-1,2],[-1,-1]]},
	"tide":{
		"name":"替小蟹引水","rule":"每次把一滴水引到下一池。三座池子的水都齐线，小蟹才能爬过去。",
		"labels":["浅滩","低坎","潮池"],"actions":["浅滩 → 低坎","低坎 → 潮池","潮池 → 浅滩"],
		"kind":"balance","start":[4,2,0],"goal":[2,2,2],"delta":[[-1,1,0],[0,-1,1],[1,0,-1]]},
	"bud01":{
		"name":"把一拍借给它","rule":"晷面六格，绕一圈回到起点。把两只鸟的影子都拨回金点。",
		"labels":["雏鸟","琴鸟"],"actions":["雏鸟进一拍","琴鸟退两拍","一起退一拍"],
		"kind":"dial","start":[5,4],"goal":[0,0],"delta":[[1,0],[0,-2],[-1,-1]]},
	"bud08":{
		"name":"合帆之前","rule":"把礁缝里的气泡分给白帆和黑须，两边各留三颗。",
		"labels":["白帆","礁缝","黑须"],"actions":["礁缝 → 白帆","白帆 → 黑须","黑须 → 礁缝"],
		"kind":"balance","start":[1,5,0],"goal":[3,0,3],"delta":[[1,-1,0],[-1,0,1],[0,1,-1]]}
}
var clip:=""
var data:Dictionary
var value:Array=[]
var history:=[]
var hint:=-1
var feedback:=""
var flash:=0.
var active:=-1


func reset(key:String)->void:
	clip=key
	data=GAMES[clip]
	value=data.get("start",[]).duplicate()
	if data.kind=="orbit": value=[0]
	history.clear()
	hint=-1
	feedback=""
	active=-1
	flash=0.


func solved()->bool:
	return value==data.goal


func undo()->void:
	if history.is_empty(): return
	value=history.pop_back()
	feedback="已撤回上一步。"
	hint=-1
	flash=0.


func _next(prev:Array,k:int)->Array:
	var result:=prev.duplicate()
	for i in result.size():
		var n:int=prev[i]+data.delta[k][i]
		match data.kind:
			"dial": n=posmod(n,6)
			"switch": n=n%2
			"balance":
				if n<0 or n>6: return []
		result[i]=n
	return result


func press(k:int)->void:
	if k<0 or k>2 or solved(): return
	hint=-1
	active=k
	flash=.35
	feedback=""
	if data.kind=="echo":
		if data.goal[value.size()]!=k:
			feedback="这一步没有回应。看看下一枚记号朝哪边。" if clip!="sun17" else "梦泡轻轻摇了摇，换一种声音试试。"
			return
		history.append(value.duplicate())
		value.append(k)
	elif data.kind=="orbit":
		history.append(value.duplicate())
		var dest:int=(value.back()+k+1)%5
		if dest!=data.goal[value.size()]:
			value=[0]
			feedback="星光断了。从 1 号星重新出发，先去 3 号。"
		else: value.append(dest)
	else:
		var after:=_next(value,k)
		if after.is_empty():
			feedback="这一侧已经到头了，换个方向。"
			return
		history.append(value)
		value=after
	if history.size()>80: history.pop_front()


func guide()->int:
	if solved(): return -1
	if data.kind=="echo": return data.goal[value.size()]
	if data.kind=="orbit": return posmod(data.goal[value.size()]-value.back(),5)-1
	var queue:=[[value,-1]]
	var visited:={}
	visited[value]=true
	while not queue.is_empty():
		var current:Array=queue.pop_front()
		for k in 3:
			var after:=_next(current[0],k)
			if after.is_empty() or visited.has(after): continue
			var first:int=k if current[1]<0 else current[1]
			if after==data.goal: return first
			visited[after]=true
			queue.append([after,first])
	return -1


func suggest()->void:
	hint=guide()
	feedback="可以试试「"+data.actions[hint]+"」。" if hint>=0 else "按退格键让机关复原。"
