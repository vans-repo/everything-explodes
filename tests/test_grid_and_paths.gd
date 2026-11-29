# test_grid_and_paths.gd — GridLevel parsing, Pathfinder, and every room.

extends RefCounted


func test_parses_layout(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S.#", "..E"]))
	t.check(level.errors.is_empty(), "valid layout has no errors: %s" % [level.errors])
	t.check(level.size == Vector2i(3, 2), "size is 3x2")
	t.check(level.start == Vector2i(0, 0) and level.exit == Vector2i(2, 1), "start and exit found")
	t.check(level.is_blocked(Vector2i(2, 0)), "# blocks")
	t.check(level.is_blocked(Vector2i(-1, 0)) and level.is_blocked(Vector2i(3, 1)), "out of bounds blocks")
	t.check(level.is_walkable(Vector2i(1, 1)), ". is walkable")


func test_rejects_bad_layouts(t) -> void:
	t.check(not GridLevel.from_rows(PackedStringArray(["S..", ".."])).errors.is_empty(), "ragged rows rejected")
	t.check(not GridLevel.from_rows(PackedStringArray(["...", "..E"])).errors.is_empty(), "missing start rejected")
	t.check(not GridLevel.from_rows(PackedStringArray(["S?E"])).errors.is_empty(), "unknown symbol rejected")


func test_cell_world_conversion(t) -> void:
	var s := GridLevel.CELL_SIZE
	t.check(GridLevel.cell_to_world(Vector2i(2, 3)) == Vector2(2.5 * s, 3.5 * s), "cell centre")
	t.check(GridLevel.world_to_cell(Vector2(2.9 * s, 3.1 * s)) == Vector2i(2, 3), "world to cell")
	t.check(GridLevel.world_to_cell(Vector2(-1, -1)) == Vector2i(-1, -1), "negative positions floor correctly")
	t.check(GridLevel.chebyshev(Vector2i(0, 0), Vector2i(3, -2)) == 3, "chebyshev distance")


func test_path_avoids_furniture_and_corners(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S..", ".#.", "..E"]))
	var pf := Pathfinder.new()
	pf.setup(level)
	var path := pf.find_path(level.start, level.exit)
	t.check(not path.is_empty(), "path found")
	t.check(path[0] == level.start and path[path.size() - 1] == level.exit, "path runs start to exit")
	t.check(not path.has(Vector2i(1, 1)), "path avoids furniture")
	for i in range(1, path.size()):
		t.check(pf.can_step_directly(path[i - 1], path[i]),
				"every step is legal: %s -> %s" % [path[i - 1], path[i]])


func test_step_rules(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S..", ".#.", "..E"]))
	var pf := Pathfinder.new()
	pf.setup(level)
	t.check(pf.can_step_directly(Vector2i(0, 0), Vector2i(1, 0)), "orthogonal step")
	t.check(not pf.can_step_directly(Vector2i(0, 0), Vector2i(1, 1)), "can't step onto furniture")
	t.check(not pf.can_step_directly(Vector2i(1, 0), Vector2i(2, 1)), "can't cut a furniture corner")
	t.check(not pf.can_step_directly(Vector2i(0, 0), Vector2i(2, 0)), "can't step two cells")
	var open := GridLevel.from_rows(PackedStringArray(["S.", ".E"]))
	pf.setup(open)
	t.check(pf.can_step_directly(Vector2i(0, 0), Vector2i(1, 1)), "diagonal step in the open")


func test_unreachable_is_empty(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S#E"]))
	var pf := Pathfinder.new()
	pf.setup(level)
	t.check(pf.find_path(level.start, level.exit).is_empty(), "walled-off exit has no path")


func test_prefers_visited_cells(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S...E", ".....", "....."]))
	var pf := Pathfinder.new()
	pf.setup(level)
	t.check(not pf.find_path(level.start, level.exit).has(Vector2i(2, 1)),
			"with nothing visited, the straight route is used")
	for x in range(1, 4):
		pf.mark_visited(Vector2i(x, 1))
	t.check(pf.find_path(level.start, level.exit).has(Vector2i(2, 1)),
			"a slightly longer route over visited cells is preferred")


func test_every_room_is_valid_and_solvable(t) -> void:
	# CLAUDE.md rule 9: never assume a level is solvable; check it.
	for file in DirAccess.get_files_at("res://levels/rooms"):
		if not file.ends_with(".tres"):
			continue
		var data: LevelData = load("res://levels/rooms/" + file)
		var level := GridLevel.from_data(data)
		t.check(level.errors.is_empty(), "%s parses: %s" % [file, level.errors])
		var pf := Pathfinder.new()
		pf.setup(level)
		t.check(not pf.find_path(level.start, level.exit).is_empty(), "%s: exit reachable" % file)
		t.check(not level.hazards.has(level.start) and not level.hazards.has(level.exit),
				"%s: start and exit are hazard-free" % file)
		# A route that never touches a hazard must exist. This is a design
		# check with full knowledge, NOT gameplay: in play the pathfinder
		# never sees hazards. Flags are used here to mark them solid.
		var safe := Pathfinder.new()
		safe.setup(level)
		for hazard_cell in level.hazards:
			safe.set_flagged(hazard_cell, true)
		t.check(not safe.find_path(level.start, level.exit).is_empty(),
				"%s: a hazard-free route to the exit exists" % file)
