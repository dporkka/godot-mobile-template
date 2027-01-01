extends GutTest

func test_seed_reproduces_routes() -> void:
	var a := SwarmRescueRules.new()
	var b := SwarmRescueRules.new()
	a.start(42)
	b.start(42)
	assert_eq(a.rows, b.rows)

func test_rescues_and_storms_are_bounded() -> void:
	var rules := SwarmRescueRules.new()
	rules.start(7)
	rules.fleet = SwarmRescueRules.MAX_FLEET - 1
	rules.resolve_cell(SwarmRescueRules.Cell.RESCUE)
	assert_eq(rules.fleet, SwarmRescueRules.MAX_FLEET)
	rules.fleet = 2
	rules.resolve_cell(SwarmRescueRules.Cell.STORM)
	assert_eq(rules.fleet, 0)

func test_scoring_and_terminal_state() -> void:
	var rules := SwarmRescueRules.new()
	rules.start(1)
	rules.resolve_cell(SwarmRescueRules.Cell.BEACON)
	assert_eq(rules.score, 12)
	rules.fleet = 1
	rules.resolve_cell(SwarmRescueRules.Cell.STORM)
	assert_true(rules.done)
	assert_false(rules.mission_completed(), "early loss is not mission completion")
	rules.resolve_cell(SwarmRescueRules.Cell.BEACON)
	assert_eq(rules.score, 12)

func test_route_is_finite_and_always_has_a_safe_lane() -> void:
	var rules := SwarmRescueRules.new()
	for route_seed: int in range(30):
		rules.start(route_seed)
		assert_eq(rules.rows.size(), SwarmRescueRules.ROW_COUNT)
		for row: PackedInt32Array in rules.rows:
			assert_eq(row.size(), 3)
			assert_true(row.has(SwarmRescueRules.Cell.RESCUE))
			assert_true(row.has(SwarmRescueRules.Cell.BEACON))
			assert_true(row.has(SwarmRescueRules.Cell.STORM))

func test_fixed_steps_finish_and_reset() -> void:
	var rules := SwarmRescueRules.new()
	rules.start(42)
	for i: int in range(SwarmRescueRules.ROW_COUNT):
		if rules.done:
			break
		var row: PackedInt32Array = rules.rows[rules.row_index]
		rules.lane = row.find(SwarmRescueRules.Cell.RESCUE)
		rules.advance(SwarmRescueRules.ROW_SECONDS)
	assert_true(rules.done)
	assert_eq(rules.row_index, SwarmRescueRules.ROW_COUNT)
	assert_true(rules.mission_completed())
	rules.start(42)
	assert_false(rules.done)
	assert_eq(rules.row_index, 0)
	assert_eq(rules.fleet, 12)

func test_game_scene_emits_completion_once() -> void:
	var packed: PackedScene = load("res://games/swarm_rescue/swarm_rescue.tscn") as PackedScene
	var game: SwarmRescue = packed.instantiate() as SwarmRescue
	add_child_autofree(game)
	game.start(42)
	watch_signals(game)
	game.rules.fleet = 1
	game.rules.resolve_cell(SwarmRescueRules.Cell.STORM)
	game._physics_process(0.0)
	game._physics_process(0.0)
	assert_signal_emit_count(game, "finished", 1)


func test_safe_playfield_lane_mapping() -> void:
	var field: Rect2 = SwarmRescue.field_for(Rect2i(20, 60, 500, 840), Vector2i(540, 960), Vector2(1080, 1920))
	assert_eq(field, Rect2(40, 120, 1000, 1680))
	assert_eq(SwarmRescue.lane_at(40.0, field), 0)
	assert_eq(SwarmRescue.lane_at(540.0, field), 1)
	assert_eq(SwarmRescue.lane_at(1039.0, field), 2)
	assert_eq(SwarmRescue.lane_at(0.0, field), 0)
	assert_eq(SwarmRescue.lane_at(1080.0, field), 2)

func test_last_sector_storm_is_not_success() -> void:
	var rules := SwarmRescueRules.new()
	rules.start(42)
	rules.row_index = SwarmRescueRules.ROW_COUNT - 1
	rules.fleet = 1
	rules.lane = rules.rows[rules.row_index].find(SwarmRescueRules.Cell.STORM)
	rules.advance(SwarmRescueRules.ROW_SECONDS)
	assert_true(rules.done)
	assert_eq(rules.row_index, SwarmRescueRules.ROW_COUNT)
	assert_false(rules.mission_completed())

func test_late_drag_and_cancel_preserve_committed_lane() -> void:
	var game := SwarmRescue.new()
	add_child_autofree(game)
	game.start(42)
	var row: PackedInt32Array = game.rules.rows[0]
	var rescue_lane: int = row.find(SwarmRescueRules.Cell.RESCUE)
	var storm_lane: int = row.find(SwarmRescueRules.Cell.STORM)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = game.lane_center(storm_lane)
	game._unhandled_input(touch)
	game._physics_process(SwarmRescueRules.ROW_SECONDS - 0.01)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = game.lane_center(rescue_lane)
	game._unhandled_input(drag)
	assert_eq(game.rules.lane, storm_lane, "ignore another finger")
	drag.index = 0
	game._unhandled_input(drag)
	assert_eq(game.rules.lane, rescue_lane, "last active lane is selected immediately")
	game._physics_process(0.02)
	assert_eq(game.rules.fleet, 18)
	game.cancel_input()
	drag.position = game.lane_center(storm_lane)
	game._unhandled_input(drag)
	assert_eq(game.rules.lane, rescue_lane, "cancelled touch cannot steer")
