extends RefCounted
# Read once. Game systems share this snapshot, including HUD and save validation.
static func matches(value:Variant,base:Variant)->bool:
	if base is Dictionary:
		if not value is Dictionary: return false
		for k in base:
			if not value.has(k) or not matches(value[k],base[k]): return false
	elif base is Array:
		if not value is Array or value.size()!=base.size(): return false
		for i in base.size():
			if not matches(value[i],base[i]): return false
	elif typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value) or value>1000000 or value<0. or (base>0. and value==0.):
		return false
	return true

static func valid_progress(t:Dictionary)->bool:
	for seq in [t.guild.goal,t.guild.gold,t.guild.dust,t.guild.promotion,t.relics.gold,t.relics.upgrade,[t.talents.per_level,t.talents.interval,t.relics.pity]]:
		for n in seq:
			if int(n)!=n: return false
	if t.guild.promotion[0]!=0 or t.relics.drop_percent>100: return false
	for i in range(1,5):
		if t.guild.promotion[i]<=t.guild.promotion[i-1]: return false
	return true

static func read_table()->Dictionary:
	var built_in:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://config/stats.json"))
	if not OS.has_feature("editor"):
		var path:=OS.get_executable_path().get_base_dir().path_join("config/stats.json")
		if FileAccess.file_exists(path):
			var user_table:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
			if matches(user_table,built_in) and valid_progress(user_table) and user_table.player.hp>=1 and user_table.player.mana>=1 and user_table.monsters.hp.min()>=1:
				print("STATS_TABLE config/stats.json")
				return user_table
			push_warning("Invalid config/stats.json, using bundled settings")
	return built_in

static var data:Dictionary=read_table()
static var player:Dictionary=data.player
static var gear:Dictionary=data.gear
static var ice:Dictionary=data.ice
static var sword:Dictionary=data.sword
static var monsters:Dictionary=data.monsters
static var duration:Dictionary=data.duration
