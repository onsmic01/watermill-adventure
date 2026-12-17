extends RefCounted
const Rules=preload("res://logic/rules.gd")
const NAMES=["春泉之心","流萤灯","赤焰纹章","风隼羽","镜月铃","极光星砂"]
const GRADES=["精良","稀有","史诗"]
const TINT=[Color("89dfaf"),Color("88ceff"),Color("dbabff")]
const STAT=["heal","sparks","pulse","haste","shadow","chill"]
const NOTES=["击碎冻结的敌人，恢复 %d 生命。","每次碎冰放出 %d 颗追踪星。","受伤释放火环，对附近敌人造成 %d 伤害。","碎冰时，冰晶和晶潮靴冷却缩短 %.2f 秒。","闪避时留下残影，挥击造成 %d 伤害。","追踪星命中时冻结目标 %.2f 秒。"]
const TIPS=["搭配晶潮靴，闪避贴近后挥击回血。","搭配极光星砂，让追踪星再次冻结敌人。","搭配星雨发夹，受击时同时反击远近敌人。","用 Q 冰晶起手，连续碎冰加速循环。","配合晶潮靴，在起点挥击，在终点冻结。","搭配流萤灯、星雨发夹或星芒连舞。"]
var cfg:Dictionary=Rules.data.relics
var rank:=[0,0,0,0,0,0]
var slots:Array=[]
var dust:=0
var clears:=0
var dry:=0
var selected:=0
var jobs:=[0,0,0]
var paid:=[0,0,0]
var guild:Dictionary=Rules.data.guild
var feedback:=""

func pack()->Dictionary:
	return {"jobs":jobs.duplicate(),"paid":paid.duplicate(),"rank":rank.duplicate(),"slots":slots.duplicate(),"dust":dust,"clears":clears,"dry":dry}

func valid(data:Variant)->bool:
	if not data is Dictionary or not data.get("rank") is Array or data.rank.size()!=6: return false
	if not data.get("slots") is Array or data.slots.size()>2: return false
	for k in ["dust","clears","dry"]:
		if typeof(data.get(k)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(data[k]) or data[k]<0 or data[k]>99999999 or int(data[k])!=data[k]: return false
	for n in data.rank:
		if n not in [0,1,2,3,0.,1.,2.,3.]: return false
	for field in ["jobs","paid"]:
		if not data.get(field) is Array or data[field].size()!=3: return false
		for n in data[field]:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0 or n>99999999 or int(n)!=n: return false
	var seen:=[]
	for i in data.slots:
		if i not in [0,1,2,3,4,5,0.,1.,2.,3.,4.,5.] or int(i) in seen or data.rank[int(i)]==0: return false
		seen.append(int(i))
	return true

func restore(data:Dictionary):
	for i in 6: rank[i]=int(data.rank[i])
	for i in 3:
		jobs[i]=int(data.jobs[i])
		paid[i]=int(data.paid[i])
	slots.clear()
	for i in data.slots: slots.append(int(i))
	dust=int(data.dust)
	clears=int(data.clears)
	dry=int(data.dry)
	selected=slots.front() if slots else 0

func value(i:int)->float:
	return cfg[STAT[i]][rank[i]-1] if i in slots else 0.

func grant(i:int)->String:
	selected=i
	if rank[i]:
		dust+=1
		return NAMES[i]+"重复，转化为 1 星尘"
	rank[i]=1
	if slots.size()<2:
		slots.append(i)
		return "已佩戴 "+NAMES[i]
	return "获得 "+NAMES[i]

func field_drop(kind:int)->String:
	jobs[0]+=1
	dry+=1
	if dry<cfg.pity and randf()*100.>=cfg.drop_percent: return ""
	dry=0
	return grant(kind)

func chest()->String:
	jobs[2]+=1
	clears+=1
	var pool:=[]
	for i in range(3,6):
		if not rank[i]: pool.append(i)
	if pool.is_empty():
		dust+=1
		return grant(randi_range(3,5))+"，额外 +1"
	return grant(pool.pick_random())

func switch_slot():
	if not rank[selected]: feedback="尚未获得这件遗物。"
	elif selected in slots:
		slots.erase(selected)
		feedback="已卸下"+NAMES[selected]
	elif slots.size()==2: feedback="请先点击上方已佩戴的遗物，选择卸下。"
	else:
		slots.append(selected)
		feedback="已佩戴"+NAMES[selected]

func upgrade(b):
	var n:int=rank[selected]
	if not n or n==3: return
	if dust<cfg.upgrade[n-1] or b.coins<cfg.gold[n-1]:
		feedback="材料不足。重复遗物会自动转为星尘。"
		return
	dust-=int(cfg.upgrade[n-1])
	b.coins-=int(cfg.gold[n-1])
	rank[selected]+=1
	feedback=NAMES[selected]+" 已升至"+GRADES[n]


const TITLES=["见习","青铜","白银","黄金","星辉"]
func total()->int: return paid[0]+paid[1]+paid[2]

func grade()->int:
	var g:=0
	for i in 5:
		if total()>=guild.promotion[i]: g=i
	return g

func ready(i:int)->bool: return jobs[i]>=guild.goal[i]

func cash(i:int,b):
	if not ready(i):
		feedback="进度自动记录，完成后再来领取。"
		return
	var before:=grade()
	jobs[i]-=int(guild.goal[i])
	paid[i]+=1
	dust+=int(guild.dust[i])
	b.coins+=int(guild.gold[i])
	feedback="获得 %d 金币和 %d 星尘。"%[guild.gold[i],guild.dust[i]]
	if grade()>before: feedback+="  晋升为"+TITLES[grade()]+"冒险者！"
