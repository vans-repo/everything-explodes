# test_flags.gd — flagging (GDD §3.1): input gesture, pathfinder, game rules.

extends RefCounted


func _walk_until_stopped(character: GridCharacter) -> void:
	for i in 1000:
		if not character.is_moving():
			return
		character.advance(0.02)


func _press(input: PointerInput, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	input._unhandled_input(e)


func test_long_press_flags_and_is_not_a_tap(t) -> void:
	var input := PointerInput.new()
	var taps := []
	var flag_requests := []
	input.tapped.connect(func(p): taps.append(p))
	input.flag_requested.connect(func(p): flag_requests.append(p))
	_press(input, Vector2(100, 100), true)
	input._process(0.2)
	t.check(flag_requests.is_empty(), "no flag before the long-press time")
	input._process(0.3)
	t.check(flag_requests.size() == 1, "flag fires while the finger is still down")
	_press(input, Vector2(100, 100), false)
	t.check(taps.is_empty(), "releasing after a long press is not a tap")
	# A quick press is still a tap.
	_press(input, Vector2(50, 50), true)
	input._process(0.1)
	_press(input, Vector2(52, 50), false)
	t.check(taps.size() == 1 and flag_requests.size() == 1, "quick press taps without flagging")
	input.free()


func test_moving_finger_cancels_long_press(t) -> void:
	var input := PointerInput.new()
	var flag_requests := []
	input.flag_requested.connect(func(p): flag_requests.append(p))
	_press(input, Vector2(100, 100), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(200, 100)
	input._unhandled_input(drag)
	input._process(1.0)
	t.check(flag_requests.is_empty(), "a drag never becomes a long press")
	input.free()


func test_right_click_flags(t) -> void:
	var input := PointerInput.new()
	var flag_requests := []
	input.flag_requested.connect(func(p): flag_requests.append(p))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = Vector2(10, 20)
	input._unhandled_input(click)
	t.check(flag_requests == [Vector2(10, 20)], "right-click requests a flag")
	input.free()


func test_pathfinder_avoids_flags(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S...E", "....."]))
	var pf := Pathfinder.new()
	pf.setup(level)
	pf.set_flagged(Vector2i(2, 0), true)
	var path := pf.find_path(level.start, level.exit)
	t.check(not path.is_empty() and not path.has(Vector2i(2, 0)), "route goes around the flag")
	pf.set_flagged(Vector2i(2, 0), false)
	t.check(pf.find_path(level.start, level.exit).has(Vector2i(2, 0)), "unflagging restores the direct route")


func test_flag_blocking_only_route(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S...E"]))
	var pf := Pathfinder.new()
	pf.setup(level)
	pf.set_flagged(Vector2i(2, 0), true)
	t.check(pf.find_path(level.start, level.exit).is_empty(), "no route across a flag")
	t.check(pf.reachable_ignoring_flags(level.start, level.exit), "but reachable if flags are ignored")
	t.check(pf.can_step_directly(Vector2i(1, 0), Vector2i(2, 0)), "step mode can still step onto the flag")
	t.check(pf.find_path(level.start, Vector2i(2, 0)).is_empty(), "no route to a flagged cell")


func test_route_can_start_on_a_flag(t) -> void:
	var level := GridLevel.from_rows(PackedStringArray(["S...E"]))
	var pf := Pathfinder.new()
	pf.setup(level)
	pf.set_flagged(Vector2i(2, 0), true)
	t.check(not pf.find_path(Vector2i(2, 0), level.exit).is_empty(), "standing on a flag doesn't trap you")
	t.check(pf.find_path(level.start, level.exit).is_empty(), "the flag still blocks other routes afterwards")


func test_game_flag_rules(t) -> void:
	var game = load("res://core/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_level_data(load("res://levels/rooms/m1_room_a.tres"))   # no hazards
	var character: GridCharacter = game.get_node("Character")
	game.handle_cell_tap(Vector2i(0, 0))   # skip the intro
	t.check(game.handle_flag_request(Vector2i(1, 2)) == "ignored", "can't flag furniture")
	t.check(game.handle_flag_request(Vector2i(0, 0)) == "ignored", "can't flag the cell you stand on")
	t.check(game.handle_flag_request(Vector2i(1, 0)) == "flagged", "flag a floor cell")
	t.check(game.flags.has(Vector2i(1, 0)), "flag recorded")
	t.check(game.handle_flag_request(Vector2i(1, 0)) == "unflagged", "same gesture again removes it")

	# Preview is recomputed when a flag lands on it.
	t.check(game.handle_cell_tap(Vector2i(0, 5)) == "preview", "preview down the left column")
	game.handle_flag_request(Vector2i(0, 3))
	t.check(not game._preview_path.has(Vector2i(0, 3)), "preview no longer crosses the new flag")

	# Flagged destination, and a flag that blocks the only way through.
	t.check(game.handle_cell_tap(Vector2i(0, 3)) == "flagged_target", "can't route to a flagged cell")
	game.handle_flag_request(Vector2i(0, 3))   # remove it again
	game.handle_flag_request(Vector2i(1, 0))
	game.handle_flag_request(Vector2i(0, 1))
	game.handle_flag_request(Vector2i(1, 1))   # start corner now fenced in by flags
	t.check(game.handle_cell_tap(Vector2i(4, 4)) == "blocked_by_flag", "message when only route crosses a flag")
	t.check(game.handle_cell_tap(Vector2i(1, 1)) == "step", "can still step onto a flag deliberately")
	_walk_until_stopped(character)
	t.check(character.cell == Vector2i(1, 1), "stepped onto the flag")
	t.check(game.handle_cell_tap(Vector2i(4, 4)) == "preview", "routes can start from the flag you stand on")

	# Flags clear when the room restarts.
	game.load_level_data(load("res://levels/rooms/m1_room_a.tres"))
	t.check(game.flags.is_empty(), "flags cleared on restart")
	game.queue_free()
	await t.process_frame
