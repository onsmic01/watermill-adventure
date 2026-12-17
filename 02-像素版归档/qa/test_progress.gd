extends GutTest

const Relics = preload("res://logic/relics.gd")
const Talents = preload("res://logic/talents.gd")
const Rules = preload("res://logic/rules.gd")


func test_duplicate_grant_becomes_dust():
	var gear = Relics.new()
	gear.grant(1)
	gear.grant(1)
	assert_eq(gear.dust, 1)
	assert_eq(gear.slots, [1])
	assert_eq(gear.rank[1], 1)


func test_full_slots_and_swap():
	var gear = Relics.new()
	for id in [1, 5, 2]:
		gear.grant(id)
	gear.switch_slot()
	assert_eq(gear.slots, [1, 5])
	assert_eq(gear.value(2), 0.0)
	gear.selected = 1
	gear.switch_slot()
	gear.selected = 2
	gear.switch_slot()
	assert_eq(gear.value(1), 0.0)
	assert_gt(gear.value(2), 0.0)
	assert_gt(gear.value(5), 0.0)


func test_pity_at_configured_limit():
	var gear = Relics.new()
	gear.cfg = gear.cfg.duplicate(true)
	gear.cfg.drop_percent = 0
	for i in range(int(gear.cfg.pity) - 1):
		assert_eq(gear.field_drop(0), "")
	assert_ne(gear.field_drop(0), "")
	assert_eq(gear.dry, 0)


func test_relic_save_and_invalid_slots():
	var gear = Relics.new()
	gear.grant(5)
	var data = JSON.parse_string(JSON.stringify(gear.pack()))
	var loaded = Relics.new()
	assert_true(loaded.valid(data))
	loaded.restore(data)
	assert_eq(loaded.value(5), gear.value(5))
	for invalid in [[5, 5], [2], [5, 1, 2]]:
		data.slots = invalid
		assert_false(loaded.valid(data))


func test_talent_choice_level_and_normal_cap():
	var t = Talents.new()
	var threshold = int(t.cfg.interval * t.cfg.per_level)
	assert_false(t.pending(threshold - 1))
	assert_true(t.pending(threshold))
	t.restore({"learned": [0,1,2,3,4], "deck": [5,6,7,8,9]})
	t.take(1, 999)
	assert_eq(t.learned.size(), 5)


func test_sixth_talent_round_trip():
	var t = Talents.new()
	t.restore({"learned": [0,1,2,3,6], "deck": [5,4,7,8,9]})
	t.take(1, int(5 * t.cfg.interval * t.cfg.per_level))
	assert_eq(t.learned, [0,1,2,3,6,4])
	var data = JSON.parse_string(JSON.stringify(t.pack()))
	var loaded = Talents.new()
	assert_true(loaded.valid(data))
	loaded.restore(data)
	assert_eq(loaded.pack(), t.pack())
	assert_false(loaded.pending(999))
	data.learned = [0,1,2,3,4,6]
	assert_false(loaded.valid(data))


func test_progress_config_bounds():
	var table = Rules.data.duplicate(true)
	assert_true(Rules.valid_progress(table))
	table.relics.drop_percent = 101
	assert_false(Rules.valid_progress(table))
	table.relics.drop_percent = 100
	table.guild.promotion[2] = table.guild.promotion[1]
	assert_false(Rules.valid_progress(table))

func test_liujin_save_bounds():
	var path=preload("res://logic/liujin_path.gd").new()
	assert_true(path.valid([false,0.,0.]))
	assert_true(path.valid([true,836.,1630.]))
	assert_false(path.valid([true,1300.,1630.]))
	assert_false(path.valid([false,0.0,999.]))
	assert_false(path.valid([false,INF,0.]))
	assert_false(path.valid([0,0,0]))
	assert_false(path.valid([]))

func test_hamlet_save_bounds():
	var path=preload("res://logic/liujin_path.gd").new()
	assert_false(path.wild.new_walls.is_empty())
	for wall in path.wild.new_walls:
		var p:Vector2=wall.get_center()
		assert_false(path.valid([false,p.x,p.y]))
		assert_true(path.valid([false,p.x,wall.end.y+16.]))
