class_name SwarmRescueRules
extends RefCounted
## Pure, seeded lane-rescue simulation; visuals and platform services live outside.

enum Cell { RESCUE, BEACON, STORM }
const ROW_COUNT: int = 18
const ROW_SECONDS: float = 1.6
const MAX_FLEET: int = 72
var rows: Array[PackedInt32Array] = []
var fleet: int = 12
var score: int = 0
var lane: int = 1
var row_index: int = 0
var elapsed: float = 0.0
var done: bool = false

func start(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	rows.clear()
	for i: int in range(ROW_COUNT):
		var row := PackedInt32Array([Cell.STORM, Cell.STORM, Cell.STORM])
		var rescue_lane: int = rng.randi_range(0, 2)
		row[rescue_lane] = Cell.RESCUE
		row[(rescue_lane + rng.randi_range(1, 2)) % 3] = Cell.BEACON
		rows.append(row)
	fleet = 12
	score = 0
	lane = 1
	row_index = 0
	elapsed = 0.0
	done = false

func resolve_cell(cell: int) -> void:
	if done:
		return
	match cell:
		Cell.RESCUE:
			var rescued: int = mini(6, MAX_FLEET - fleet)
			fleet += rescued
			score += rescued * 2
		Cell.BEACON:
			score += fleet
		Cell.STORM:
			fleet = maxi(0, fleet - 10)
			done = fleet == 0

func advance(delta: float) -> void:
	if done or rows.is_empty():
		return
	elapsed += maxf(0.0, delta)
	while elapsed + 0.000001 >= ROW_SECONDS and not done:
		elapsed = maxf(0.0, elapsed - ROW_SECONDS)
		resolve_cell(rows[row_index][clampi(lane, 0, 2)])
		row_index += 1
		if row_index == ROW_COUNT:
			done = true


func mission_completed() -> bool:
	return done and row_index == ROW_COUNT and fleet > 0
