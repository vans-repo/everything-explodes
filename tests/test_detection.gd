# test_detection.gd — floor numbers, danger tiers, the shared pulse, and
# the greybox game rules (hits, chalk, auto-pause).

extends RefCounted


func _walk_until_stopped(character: GridCharacter) -> void:
	for i in 1000:
		if not character.is_moving():
			return
		character.advance(0.02)


func test_hazards_parse_as_walkable_floor(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S.m", "..E"]))
	t.check(level.errors.is_empty(), "m is a known symbol")
	t.check(level.hazards.has(Vector2i(2, 0)), "mine recorded")
	t.check(level.is_walkable(Vector2i(2, 0)), "a mine cell is walkable floor (rule 3)")
	var def: HazardDefinition = level.hazards[Vector2i(2, 0)]
	t.check(def.id == "floor_mine" and def.hidden, "definition comes from data")


func test_pathfinder_ignores_hidden_hazards(t) -> void:
	# Rule 2: the shortest route goes straight over the mine, because the
	# pathfinder must not know it's there.
	var level := GridLevel.from_rows(PackedStringArray(["S.m.E"]))
	var pf := Pathfinder.new()
	pf.setup(level)
	t.check(pf.find_path(level.start, level.exit).has(Vector2i(2, 0)), "route crosses the unknown mine")


func test_floor_numbers(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray([
		"m.m..",
		".S...",
		"m#..E",
	]))
	t.check(Detection.floor_number(level, Vector2i(1, 1)) == 3, "counts all 8 neighbours")
	t.check(Detection.floor_number(level, Vector2i(1, 0)) == 2, "edge cell")
	t.check(Detection.floor_number(level, Vector2i(0, 1)) == 2, "counts through furniture (walls ignored)")
	t.check(Detection.floor_number(level, Vector2i(4, 2)) == 0, "far cell is 0")
	t.check(Detection.floor_number(level, Vector2i(0, 0)) == 0, "a cell never counts itself")


func test_danger_tiers(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S......m"]))
	t.check(Detection.danger_tier(level, Vector2i(0, 0)) == 0, "out of range: silent")
	t.check(Detection.danger_tier(level, Vector2i(4, 0)) == 1, "distance 3: tier 1")
	t.check(Detection.danger_tier(level, Vector2i(5, 0)) == 2, "distance 2: tier 2")
	t.check(Detection.danger_tier(level, Vector2i(6, 0)) == 3, "distance 1: tier 3")
	t.check(Detection.danger_tier(level, Vector2i(7, 0)) == 3, "on top: tier 3")
	var walled := GridLevel.from_rows(PackedStringArray(["S.#mE"]))
	t.check(Detection.danger_tier(walled, Vector2i(1, 0)) == 2, "walls do not block the beep (distance 2 through the wall)")
	var diagonal := GridLevel.from_rows(PackedStringArray(["S..", "...", "..m"]))
	t.check(Detection.danger_tier(diagonal, Vector2i(0, 0)) == 2, "diagonal distance is Chebyshev")


func test_nearest_hazard_wins(t) -> void:
	# Two mines: the nearer one decides the tier (GDD §7.1).
	var level := GridLevel.from_rows(PackedStringArray(["m.S.......m"]))
	t.check(Detection.danger_tier(level, Vector2i(2, 0)) == 2, "nearest mine (distance 2) sets the tier")


func test_pulse_drives_both_outputs(t) -> void:
	var pulse := DangerPulse.new()
	pulse.settings = load("res://detection/default_detection.tres")
	var pulses: Array[int] = []
	pulse.pulsed.connect(func(tier): pulses.append(tier))
	pulse.advance(1.0)
	t.check(pulses.is_empty(), "tier 0 is silent")
	pulse.set_tier(2)
	pulse.advance(0.01)
	t.check(pulses == [2], "a new tier pulses immediately")
	pulse.advance(pulse.settings.pulse_intervals[1] + 0.01)
	t.check(pulses == [2, 2], "then repeats at the tier's interval")
	pulse.set_tier(0)
	pulse.advance(5.0)
	t.check(pulses.size() == 2, "silent again at tier 0")
	pulse.free()


func _make_game(t, rows: PackedStringArray):
	var game = load("res://core/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	var data := LevelData.new()
	data.level_name = "test"
	data.layout = rows
	game.load_level_data(data)
	game.handle_cell_tap(Vector2i(-5, -5))   # skip the intro
	return game


func test_hit_rules(t) -> void:
	var game = await _make_game(t, PackedStringArray(["S.m....E"]))
	var character: GridCharacter = game.get_node("Character")
	# Walk right into the mine: route mode would pause first, so step by hand.
	game.handle_cell_tap(Vector2i(1, 0))
	_walk_until_stopped(character)
	t.check(game.chalk.get(Vector2i(1, 0)) == 1, "chalk number recorded on entry")
	game.handle_cell_tap(Vector2i(2, 0))
	_walk_until_stopped(character)
	t.check(game.hits == 1, "stepping on the mine is a hit")
	t.check(game.flags.has(Vector2i(2, 0)), "the hit cell is flagged for the player")
	t.check(not game.visited.has(Vector2i(2, 0)), "a hit cell is not 'proven safe'")
	t.check(not game.chalk.has(Vector2i(2, 0)), "no chalk number on a hit cell")
	game.handle_cell_tap(Vector2i(1, 0))
	_walk_until_stopped(character)
	game.handle_cell_tap(Vector2i(2, 0))   # deliberate step onto the flag
	_walk_until_stopped(character)
	t.check(game.hits == 2, "the mine stays active: a second hit")
	game.load_level_data(game._level_data)
	t.check(game.hits == 0 and game.chalk.size() == 1 and game.flags.is_empty(), "restart resets everything learned")
	game.queue_free()
	await t.process_frame


func test_auto_pause_when_danger_rises(t) -> void:
	var game = await _make_game(t, PackedStringArray([
		"S.......",
		"........",
		".......m",
		"E.......",
	]))
	var character: GridCharacter = game.get_node("Character")
	t.check(game.danger_tier == 0, "start is quiet")
	game.handle_cell_tap(Vector2i(7, 0))
	game.handle_cell_tap(Vector2i(7, 0))   # confirm a route along the top row
	_walk_until_stopped(character)
	t.check(character.cell == Vector2i(4, 0), "paused on the first cell where danger appeared (distance 3)")
	t.check(game.danger_tier == 1, "tier 1 there")
	game.handle_cell_tap(Vector2i(7, 0))
	game.handle_cell_tap(Vector2i(7, 0))
	_walk_until_stopped(character)
	t.check(character.cell == Vector2i(5, 0), "paused again when the tier rose to 2")
	game.queue_free()
	await t.process_frame


func test_step_mode_does_not_pause_message(t) -> void:
	var game = await _make_game(t, PackedStringArray(["S...mE"]))
	var character: GridCharacter = game.get_node("Character")
	game.handle_cell_tap(Vector2i(1, 0))
	_walk_until_stopped(character)
	t.check(character.cell == Vector2i(1, 0) and game.danger_tier == 1, "a single step just arrives")
	game.queue_free()
	await t.process_frame
