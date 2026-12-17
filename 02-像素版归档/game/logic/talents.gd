extends RefCounted
const Rules=preload("res://logic/rules.gd")
const TITLES=["汲取","逐风","破冰步","冰棱折射","星芒连舞","寒流回转","六芒星","霜刃","逆境施法","冰晶护体"]
const ICON=[0,3,5,5,1,3,4,5,2,0]
var cfg:Dictionary=Rules.data.talents
var learned:Array=[]
var deck:Array=[]
var note:=""

func _init():
	learned=[randi_range(0,2)]
	deck=range(TITLES.size())
	deck.erase(learned[0])
	deck.shuffle()

func describe(i:int)->String:
	return ["击败敌人恢复 %d 生命"%cfg.siphon,"闪避成功恢复 %d 法力"%cfg.refund,"碎冰立即重置闪避","冰晶同时向两侧分裂","三连击收招放出追踪星","击败敌人重置冰晶","天赋上限提升至六个","第三段挥击冻结敌人","半血以下施法少耗 %d 法力"%cfg.discount,"碎冰后无敌 %.2f 秒"%cfg.grace][i]

func level(kills:int)->int: return 1+floori(kills/maxf(1.,cfg.per_level))
func cap()->int: return 6 if 6 in learned else 5
func next_level()->int: return 1+learned.size()*maxi(1,int(cfg.interval))
func pending(kills:int)->bool: return learned.size()<cap() and level(kills)>=next_level()

func take(i:int,kills:int):
	if not pending(kills) or i<0 or i>=3: return
	var id:int=deck[i]
	learned.append(id)
	var rest=deck.slice(0,3)
	rest.erase(id)
	deck=deck.slice(3)+rest
	note="已领悟 "+TITLES[id]+"   ·   "+describe(id)

func pack()->Dictionary: return {"learned":learned.duplicate(),"deck":deck.duplicate()}

func valid(d:Variant)->bool:
	if not d is Dictionary or not d.get("learned") is Array or not d.get("deck") is Array: return false
	if d.learned.is_empty() or d.learned.size()>6 or d.learned.size()+d.deck.size()!=TITLES.size(): return false
	var ids:=[]
	for v in d.learned+d.deck:
		if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or v<0 or v>=TITLES.size() or int(v)!=v or int(v) in ids: return false
		ids.append(int(v))
	return ids[0]<3 and (d.learned.size()<=5 or 6 in ids.slice(0,5))

func restore(d:Dictionary):
	learned.clear()
	deck.clear()
	for i in d.learned: learned.append(int(i))
	for i in d.deck: deck.append(int(i))
