# test_movement.gd — character movement, input rules, camera maths, and the
# tap rules of GDD §3.1 on the real game scene.

extends RefCounted


# Drive the character in small time steps until it stops (or give up).
func _walk_until_stopped(character: GridCharacter) -> void:
	for i in 1000:
		if not character.is_moving():
			return
		character.advance(0.02)


func test_enters_each_cell_once_in_order(t) -> void:
	var c := GridCharacter.new()
	var entered: Array[Vector2i] = []
	c.cell_entered.connect(func(cell): entered.append(cell))
	c.place_at(Vector2i(0, 0))
	c.follow_path([Vector2i(1, 0), Vector2i(2, 1), Vector2i(2, 2)])
	_walk_until_stopped(c)
	t.check(entered == [Vector2i(1, 0), Vector2i(2, 1), Vector2i(2, 2)], "entered cells in order: %s" % [entered])
	t.check(c.cell == Vector2i(2, 2), "ends on the last cell")
	t.check(c.position == GridLevel.cell_to_world(Vector2i(2, 2)), "rests exactly on the cell centre")
	c.free()


func test_cell_changes_at_halfway(t) -> void:
	var c := GridCharacter.new()
	c.cells_per_second = 4.0
	c.place_at(Vector2i(0, 0))
	c.follow_path([Vector2i(1, 0)])
	c.advance(0.1)   # 40% of the step
	t.check(c.cell == Vector2i(0, 0), "still in the old cell before halfway")
	c.advance(0.05)  # 60%
	t.check(c.cell == Vector2i(1, 0), "in the new cell after halfway")
	c.free()


func test_stop_before_halfway_turns_back(t) -> void:
	var c := GridCharacter.new()
	var entered: Array[Vector2i] = []
	c.cell_entered.connect(func(cell): entered.append(cell))
	c.place_at(Vector2i(0, 0))
	c.follow_path([Vector2i(1, 0), Vector2i(2, 0)])
	c.advance(0.1)
	c.stop()
	_walk_until_stopped(c)
	t.check(c.cell == Vector2i(0, 0) and entered.is_empty(), "turned back without entering a new cell")
	t.check(c.position == GridLevel.cell_to_world(Vector2i(0, 0)), "back on the original cell centre")
	c.free()


func test_stop_after_halfway_finishes_step(t) -> void:
	var c := GridCharacter.new()
	var entered: Array[Vector2i] = []
	c.cell_entered.connect(func(cell): entered.append(cell))
	c.place_at(Vector2i(0, 0))
	c.follow_path([Vector2i(1, 0), Vector2i(2, 0)])
	c.advance(0.15)
	c.stop()
	_walk_until_stopped(c)
	t.check(c.cell == Vector2i(1, 0) and entered == [Vector2i(1, 0)], "finished the step it had started")
	c.free()


func test_tap_and_pinch_rules(t) -> void:
	t.check(PointerInput.is_tap(Vector2(100, 100), Vector2(110, 105), 0.2), "small quick press is a tap")
	t.check(not PointerInput.is_tap(Vector2(100, 100), Vector2(200, 100), 0.2), "a drag is not a tap")
	t.check(not PointerInput.is_tap(Vector2(100, 100), Vector2(100, 100), 1.0), "a long press is not a tap")
	t.check(PointerInput.pinch_direction(200.0, 120.0) == -1, "fingers together = zoom out")
	t.check(PointerInput.pinch_direction(200.0, 300.0) == 1, "fingers apart = zoom in")
	t.check(PointerInput.pinch_direction(200.0, 205.0) == 0, "tiny change = nothing")


func test_camera_zoom_maths(t) -> void:
	var cell := GridLevel.CELL_SIZE
	var portrait := Vector2(720, 1280)
	var landscape := Vector2(1280, 720)
	t.check(is_equal_approx(GameCamera.follow_zoom(portrait), 720.0 / (7.0 * cell)), "7 cells across in portrait")
	t.check(is_equal_approx(GameCamera.follow_zoom(landscape), 720.0 / (7.0 * cell)), "7 cells across the short side in landscape")
	var big_level := Vector2(14, 20) * cell
	var z := GameCamera.overview_zoom(portrait, big_level)
	t.check(big_level.x * z <= portrait.x and big_level.y * z <= portrait.y, "overview fits the whole large level")
	var tiny_level := Vector2(3, 3) * cell
	t.check(GameCamera.overview_zoom(portrait, tiny_level) <= GameCamera.follow_zoom(portrait),
			"overview never zooms in past follow mode")


func test_intro_overview_settles_on_character(t) -> void:
	var game = load("res://core/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	var camera: GameCamera = game.get_node("Camera")
	t.check(camera.in_intro and camera.mode == GameCamera.Mode.OVERVIEW, "level starts in the overview")
	await t.create_timer(GameCamera.INTRO_SECONDS + 0.3).timeout
	t.check(not camera.in_intro and camera.mode == GameCamera.Mode.FOLLOW,
			"after the intro the camera follows the character")
	game.queue_free()
	await t.process_frame


func test_tap_rules_in_game_scene(t) -> void:
	var game = load("res://core/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_level_data(load("res://levels/rooms/m1_room_a.tres"))   # no hazards; start (0,0)
	var character: GridCharacter = game.get_node("Character")
	t.check(game.handle_cell_tap(Vector2i(6, 9)) == "intro_skipped", "first tap skips the overview intro")
	t.check(game.handle_cell_tap(Vector2i(1, 2)) == "blocked", "furniture tap is refused")
	t.check(game.handle_cell_tap(Vector2i(0, 0)) == "ignored", "tapping own cell does nothing")
	t.check(game.handle_cell_tap(Vector2i(1, 1)) == "step", "adjacent diagonal tap steps immediately")
	_walk_until_stopped(character)
	t.check(character.cell == Vector2i(1, 1), "stepped to (1,1)")
	t.check(game.handle_cell_tap(Vector2i(5, 9)) == "preview", "distant tap previews")
	t.check(not character.is_moving(), "preview alone doesn't move")
	t.check(game.handle_cell_tap(Vector2i(6, 0)) == "preview", "different distant tap replaces preview")
	t.check(game.handle_cell_tap(Vector2i(6, 0)) == "confirm", "same tap again confirms")
	t.check(character.is_moving(), "confirmed route starts walking")
	t.check(game.handle_cell_tap(Vector2i(3, 3)) == "stopped", "any tap while walking stops")
	_walk_until_stopped(character)
	t.check(game.visited.has(character.cell), "the cell it stopped on is visited")
	game.handle_cell_tap(Vector2i(5, 9))
	game.handle_cell_tap(Vector2i(5, 9))
	_walk_until_stopped(character)
	t.check(character.cell == Vector2i(5, 9), "reached the exit via route mode")
	game.queue_free()
	await t.process_frame
