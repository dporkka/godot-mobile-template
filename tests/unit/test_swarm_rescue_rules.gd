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
	rules.resolve_cell(SwarmRescueRules.Cell.BEACON)
	assert_eq(rules.score, 12)

func test_route_is_finite_and_always_has_a_safe_lane() -> void:
	var rules := SwarmRescueRules.new()
	for route_seed: int in range(30):
		rules.start(route_seed)
		assert_eq(rules.rows.size(), SwarmRescueRules.ROW_COUNT)
		for row: PackedInt32Array in rules.rows:
			assert_eq(row.size(), 3)
			assert_true(row.has(SwarmRescueRules.Cell.RESCUE) or row.has(SwarmRescueRules.Cell.BEACON))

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
