extends RefCounted
const Rules=preload("res://logic/rules.gd")
const FORMAT=1
var folder:="user://journeys/white-traveler-v1"
var confirm_until:=0
var last_path:=""

func collect(s)->Dictionary:
	var enemies:Array=[]
	for f in s.mine.outside:
		enemies.append([f.hp,f.respawn])
	var data:={
		"format":FORMAT,"layout":2,"countryside":true,"hamlets":true,"free_travel":s.towers.free,"orders":s.taken.duplicate(),"delivered":s.delivered,"cave":s.found_cave,
		"health":s.battle.health,"mana":s.battle.mana,"coins":s.battle.coins,"kills":s.battle.killed,
		"owned":s.bag.owned,"worn":s.bag.equipped,"hidden":s.bag.concealed,"hair":s.bag.hair,
		"model":s.bag.model,"cloth":s.bag.cloth,"stowed":s.sprite.stowed,"zoom":s.zoom_level,"time":s.time,"hour":s.world_clock.hour,
		"mode":s.weather.mode,"rain":s.weather.rain,"cloud":s.weather.cloud,"enemies":enemies,
		"beacons":s.beacons.lit.duplicate(),"spring_cd":s.beacons.cooldown,"talents":s.talents.pack(),"relics":s.relics.pack(),"stage":s.mine.stage,"boots":s.mine.worn,"indoor":s.inside and not s.mine.active,"x":1680 if s.mine.active else s.hero.position.x,"y":-680 if s.mine.active else s.hero.position.y,"dir":s.facing,"flip":s.sprite.flip_h
	}
	if s.trip.active:
		data.x=s.trip.path.GATE.x
		data.y=s.trip.path.GATE.y
		var local:Vector2=s.trip.path.local_point(s.hero.position)
		data.liujin=[s.trip.in_town,local.x,local.y]
	return data

func valid(s,d:Variant)->bool:
	if not d is Dictionary or d.get("format")!=FORMAT: return false
	if typeof(d.get("hamlets",false))!=TYPE_BOOL: return false
	if typeof(d.get("countryside",false))!=TYPE_BOOL: return false
	if typeof(d.get("free_travel",false))!=TYPE_BOOL: return false
	if typeof(d.get("model",0)) not in [TYPE_INT,TYPE_FLOAT] or d.get("model",0) not in [0,1,0.,1.]: return false
	if typeof(d.get("boots",false))!=TYPE_BOOL or d.get("stage",0) not in [0,1,2,3,0.,1.,2.,3.]: return false
	if d.has("beacons") and not s.beacons.valid(d.beacons): return false
	var cd=d.get("spring_cd",0.)
	if typeof(cd) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(cd) or cd<0 or cd>1000000: return false
	if d.has("talents") and not s.talents.valid(d.talents): return false
	if d.has("relics"):
		if not s.relics.valid(d.relics): return false
		if d.get("stage",0)==3 and d.relics.clears<1: return false
	if d.has("hour") and (typeof(d.hour) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(d.hour) or d.hour<0. or d.hour>=24.): return false
	var limits={"health":[1,1000000],"mana":[0,1000000],"coins":[0,999999999],"kills":[0,999999999],
		"owned":[0,15],"worn":[0,15],"hidden":[0,15],"hair":[0,4],"cloth":[0,4],"zoom":[.84,1.76],
		"time":[0,99999999],"mode":[0,2],"rain":[0,1],"cloud":[0,1],"x":[-1080,2616],"y":[-1152,2184],"dir":[0,4]}
	for k in limits:
		if typeof(d.get(k)) not in [TYPE_INT,TYPE_FLOAT]: return false
		if not is_finite(d[k]) or d[k]<limits[k][0] or d[k]>limits[k][1]: return false
		if k not in ["time","rain","cloud","x","y","zoom","mana"] and int(d[k])!=d[k]: return false
	for k in ["delivered","cave","stowed","indoor","flip"]:
		if typeof(d.get(k))!=TYPE_BOOL: return false
	if not d.get("orders") is Array or d.orders.size()!=3: return false
	for item in d.orders:
		if not item is bool: return false
	if d.delivered and d.orders.has(false): return false
	var worn:=int(d.worn)
	if (worn&int(d.owned))!=worn or worn in [7,11,13,14,15]: return false
	if not d.get("enemies") is Array or d.enemies.size()!=s.mine.outside.size(): return false
	for i in d.enemies.size():
		var e=d.enemies[i]
		if not e is Array or e.size()!=2: return false
		for n in e:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n): return false
		if e[0]<0 or e[0]>1000000 or e[1]<0. or e[1]>90.: return false
		if (e[0]==0)!=(e[1]>0.): return false
	if d.has("liujin") and (d.indoor or not s.trip.path.valid(d.liujin)): return false
	if d.indoor: return s.Ground.ROOM.has_point(Vector2(d.x,d.y)) or Rect2(556,574,168,105).has_point(Vector2(d.x,d.y))
	return s.ground.allows(Vector2(d.x,d.y))

func save(s)->String:
	confirm_until=0
	if s.battle.down>0.: return "倒下时无法记录，醒来后再试。"
	var data=collect(s)
	if not valid(s,data): return "暂时无法记录当前位置。"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK: return "无法创建存档目录。"
	var id:=int(Time.get_unix_time_from_system()*1000.)
	var name:="trip-%015d.json"%id
	while FileAccess.file_exists(folder+"/"+name):
		id+=1
		name="trip-%015d.json"%id
	var path:=folder+"/"+name
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: return "保存失败，旧记录已保留。"
	file.store_string(JSON.stringify(data,"",true,true))
	file.flush()
	var err:=file.get_error()
	file.close()
	if err!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))!=OK:
		return "写入失败，旧记录已保留。"
	last_path=path
	if s.beacons.active>=0: return "已存档   ·   未完成的星碑试炼需重开"
	if s.mine.active: return "矿井阶段已保存   ·   读档时从洞口继续"
	return "已保存旅程   ·   F9 读取最近进度"

# 旧版站在新墙体内的存档只在读取副本中迁移。保留原文件，已合法的落点不变。
func adapt_layout(s,d:Dictionary):
	# 仅迁移旧版郊野中被新增墙体覆盖的合法位置。原始文件不写回。
	if not d.has("hamlets") and not d.indoor and d.has("liujin"):
		var point=d.liujin
		if point is Array and point.size()==3 and point[0] is bool and not point[0]:
			for n in [point[1],point[2]]:
				if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n): return
			var at:=Vector2(point[1],point[2])
			var road=s.trip.path
			for wall in road.wild.new_walls:
				if not wall.has_point(at): continue
				if not d.has("countryside") and not road.legacy_land(at): break
				var front:=Vector2(at.x,wall.end.y+16.)
				if road.allows(false,front): point[2]=front.y
				break
	# 扩图前已有的林间位置可能落入新湖或建筑，沿纵向退回原驿道。
	if not d.has("countryside") and d.has("liujin") and not d.indoor:
		var old=d.liujin
		var path=s.trip.path
		if old is Array and old.size()==3 and old[0] is bool and not old[0] and not path.valid(old):
			for n in [old[1],old[2]]:
				if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n): return
			if path.legacy_land(Vector2(old[1],old[2])):
				old[2]=path.sample(old[1]).x
	if d.has("layout") or d.indoor: return
	if d.has("liujin"):
		if s.trip.path.valid(d.liujin): return
		var loc=d.liujin
		if not loc is Array or loc.size()!=3 or loc[0]!=false: return
		if typeof(loc[1]) not in [TYPE_FLOAT,TYPE_INT] or typeof(loc[2]) not in [TYPE_FLOAT,TYPE_INT]: return
		if not is_finite(loc[1]) or not is_finite(loc[2]) or loc[1]<0 or loc[1]>s.trip.path.finish.x: return
		var pos:=Vector2(loc[1],loc[2])
		if s.trip.path.building_at(pos):
			loc[2]=s.trip.path.sample(loc[1]).x
		return
	var pos:=Vector2(d.x,d.y)
	if s.ground.allows(pos) or not s.Ground.WORLD.grow(-20).has_point(pos): return
	if absf(pos.x-s.Ground.river(pos.y))<s.Ground.bank(pos.y)+9: return
	for radius in range(4,360,4):
		for i in 32:
			var at:=pos+Vector2.from_angle(i*TAU/32.)*radius
			if s.ground.allows(at):
				d.x=at.x
				d.y=at.y
				return

func read_latest(s)->Dictionary:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)): return {}
	var names:=DirAccess.get_files_at(folder)
	names.sort()
	names.reverse()
	for file_name in names:
		if not file_name.begins_with("trip-") or not file_name.ends_with(".json"): continue
		var f:=FileAccess.open(folder+"/"+file_name,FileAccess.READ)
		if not f or f.get_length()>128000: continue
		var parser:=JSON.new()
		var status:=parser.parse(f.get_as_text())
		f.close()
		if status!=OK or not parser.data is Dictionary: continue
		var data:Dictionary=parser.data
		if typeof(data.get("indoor"))==TYPE_BOOL and typeof(data.get("x")) in [TYPE_INT,TYPE_FLOAT] and typeof(data.get("y")) in [TYPE_INT,TYPE_FLOAT]:
			adapt_layout(s,data)
		if valid(s,data):
			last_path=folder+"/"+file_name
			return parser.data
	return {}

func load_latest(s)->String:
	var d:=read_latest(s)
	if d.is_empty(): return "还没有可读取的记录。按 F5 保存旅程。"
	if confirm_until<=Time.get_ticks_msec():
		confirm_until=Time.get_ticks_msec()+4500
		return "再次按 F9 或点读取，确认放弃未保存的进度。"
	confirm_until=0
	s.restart()
	s.towers.free=d.get("free_travel",false)
	if d.indoor: s.change_room(true)
	for i in 3: s.taken[i]=d.orders[i]
	s.delivered=d.delivered
	s.found_cave=d.cave
	s.mine.stage=int(d.get("stage",0))
	if d.has("beacons"): s.beacons.lit=d.beacons.duplicate()
	s.beacons.cooldown=d.get("spring_cd",0.)
	if d.has("talents"): s.talents.restore(d.talents)
	if d.has("relics"): s.relics.restore(d.relics)
	elif s.mine.stage==3: s.relics.clears=1
	s.mine.worn=s.relics.clears>0 and d.get("boots",false)
	s.battle.health=mini(int(d.health),Rules.player.hp)
	s.battle.mana=minf(d.mana,Rules.player.mana)
	s.battle.coins=int(d.coins)
	s.battle.killed=int(d.kills)
	s.battle.guard=1.35
	s.bag.owned=int(d.owned)
	s.bag.equipped=int(d.worn)
	s.bag.concealed=int(d.hidden)
	s.bag.cloth=int(d.cloth)
	s.bag.model=int(d.get("model",0))
	s.bag.hair=int(d.hair)
	s.bag.apply()
	for i in d.enemies.size():
		var f=s.battle.foes[i]
		f.hp=mini(int(d.enemies[i][0]),f.max_hp)
		f.respawn=d.enemies[i][1]
		f.visible=f.hp>0
	s.sprite.stowed=d.stowed
	s.sprite.flip_h=d.flip
	s.facing=int(d.dir)
	s.sprite.aim=Vector2.from_angle((2.-s.facing)*PI/4.)*Vector2(-1 if d.flip else 1,1)
	s.time=d.time
	s.world_clock.hour=d.get("hour",fposmod(10.+24.*s.time/s.world_clock.DAY,24.))
	s.world_clock.tick_time(0.)
	s.weather.mode=int(d.mode)
	s.weather.rain=d.rain
	s.weather.cloud=d.cloud
	s.weather.daylight.color=s.weather.light(s)
	s.refresh()
	s.hero.position=Vector2(d.x,d.y)
	s.zoom_level=d.zoom
	if not s.inside:
		s.cam.zoom=Vector2.ONE*d.zoom
		s.cam.position=s.hero.position-Vector2(0,34)
	s.follow(0.)
	s.cam.force_update_scroll()
	s.animate(false)
	s.expiry=0.
	s.vitals.queue_redraw()
	if d.has("liujin"): s.trip.restore(s,d.liujin[0],Vector2(d.liujin[1],d.liujin[2]))
	return "已读取旅程   ·   位置、装备与订单已恢复"
