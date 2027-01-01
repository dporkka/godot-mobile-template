class_name SwarmRescue
extends Node2D
## One-finger rescue mission: shepherd drones through a storm corridor.
## Uses the template's game-shell contract and no native plugins.

signal finished(score: int)
const INK := Color("#0d172b")
const LINE := Color("#29405c")
const MINT := Color("#67e8c3")
const GOLD := Color("#ffc56e")
const RED := Color("#f58491")
var rules := SwarmRescueRules.new()
var _started: bool = false
var _sent: bool = false
var _finger: int = -1


func start(rng_seed: int) -> void:
	rules.start(rng_seed)
	_started = false
	_sent = false
	_finger = -1
	queue_redraw()

func best_score_key() -> String:
	return "best_swarm_rescue"

func cancel_input() -> void:
	_finger = -1

func _unhandled_input(event: InputEvent) -> void:
	if rules.done:
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and _finger == -1:
			_finger = touch.index
			_aim(touch.position.x)
			_started = true
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _finger:
			cancel_input()
			get_viewport().set_input_as_handled()
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and drag.index == _finger:
		_aim(drag.position.x)
		get_viewport().set_input_as_handled()

func _aim(x: float) -> void:
	rules.lane = lane_at(x, playfield())

func _physics_process(delta: float) -> void:
	if _started and not rules.done:
		rules.advance(delta)
	if rules.done and not _sent:
		_sent = true
		finished.emit(rules.score)
	queue_redraw()

func _draw() -> void:
	var size: Vector2 = get_viewport_rect().size
	var field: Rect2 = playfield()
	var w: float = field.size.x
	var h: float = field.size.y
	var font: Font = ThemeDB.fallback_font
	var text_size: int = maxi(18, int(w * 0.045))
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	draw_set_transform(field.position)
	draw_rect(Rect2(float(rules.lane) * w / 3.0, h * 0.26, w / 3.0, h * 0.56), Color(MINT, 0.07))
	var top: float = h * 0.26
	var bottom: float = h * 0.76
	for i: int in range(1, 3):
		var x: float = w * float(i) / 3.0
		draw_line(Vector2(x, top), Vector2(x, bottom), LINE, 3.0)
	draw_string(font, Vector2(w * 0.07, h * 0.13), "SWARM RESCUE", HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, MINT)
	draw_string(font, Vector2(w * 0.07, h * 0.18), "Fleet %d    Score %d" % [rules.fleet, rules.score], HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Color.WHITE)
	draw_string(font, Vector2(w * 0.07, h * 0.22), "Sector %d / %d" % [mini(rules.row_index + 1, SwarmRescueRules.ROW_COUNT), SwarmRescueRules.ROW_COUNT], HORIZONTAL_ALIGNMENT_LEFT, -1, int(text_size * 0.75), Color("#a3b8cc"))
	draw_rect(Rect2(w * 0.07, h * 0.235, w * 0.86, 8), LINE)
	draw_rect(Rect2(w * 0.07, h * 0.235, w * 0.86 * float(rules.row_index) / SwarmRescueRules.ROW_COUNT, 8), MINT)
	if not rules.done and rules.row_index < rules.rows.size():
		var progress: float = rules.elapsed / SwarmRescueRules.ROW_SECONDS
		var y: float = lerpf(top + h * 0.02, bottom, progress)
		var row: PackedInt32Array = rules.rows[rules.row_index]
		for i: int in range(3):
			var color: Color = MINT if row[i] == SwarmRescueRules.Cell.RESCUE else (GOLD if row[i] == SwarmRescueRules.Cell.BEACON else RED)
			var rescue_amount: int = mini(6, SwarmRescueRules.MAX_FLEET - rules.fleet)
			var name_text: String = "RESCUE +%d" % rescue_amount if row[i] == SwarmRescueRules.Cell.RESCUE else ("SIGNAL +%d" % rules.fleet if row[i] == SwarmRescueRules.Cell.BEACON else "STORM -10")
			var center: Vector2 = Vector2((float(i) + 0.5) * w / 3.0, y)
			var rect := Rect2(center - Vector2(w * 0.145, h * 0.034), Vector2(w * 0.29, h * 0.068))
			draw_rect(rect, Color(color, 0.16))
			draw_rect(rect, color, false, 3.0)
			var label_size: int = int(text_size * 0.68)
			draw_string(font, rect.position + Vector2(0, rect.size.y * 0.62), name_text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, label_size, color)
	var fleet_center := Vector2((float(rules.lane) + 0.5) * w / 3.0, bottom)
	for i: int in range(rules.fleet):
		var col: int = i % 9
		var row_number: int = floori(float(i) / 9.0)
		var p: Vector2 = fleet_center + Vector2((float(col) - 4.0) * w * 0.024, float(row_number) * h * 0.012)
		var radius: float = w * 0.009
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -radius), p + Vector2(radius, 0), p + Vector2(0, radius), p + Vector2(-radius, 0)]), MINT)
	var hint: String = "Tap or drag to choose a lane" if not _started else "Rescue drones • avoid storms • relay signals"
	draw_string(font, Vector2(0, h * 0.92), hint, HORIZONTAL_ALIGNMENT_CENTER, w, int(text_size * 0.68), Color("#a3b8cc"))


## The same safe playfield is used for rendering and touch hit testing.
static func field_for(safe: Rect2i, window_size: Vector2i, viewport_size: Vector2) -> Rect2:
	var margins: Array[int] = SafeArea.compute_margins(safe, window_size, viewport_size)
	var origin := Vector2(margins[0], margins[1])
	var extent: Vector2 = viewport_size - origin - Vector2(margins[2], margins[3])
	return Rect2(origin, extent.max(Vector2.ONE))

func playfield() -> Rect2:
	var window_size: Vector2i = DisplayServer.window_get_size()
	var safe := Rect2i(Vector2i.ZERO, window_size)
	if SafeArea.fake_insets.x >= 0:
		safe = Rect2i(0, SafeArea.fake_insets.x, window_size.x,
			maxi(1, window_size.y - SafeArea.fake_insets.x - SafeArea.fake_insets.y))
	elif OS.has_feature("mobile"):
		safe = DisplayServer.get_display_safe_area()
	return field_for(safe, window_size, get_viewport_rect().size)

static func lane_at(x: float, field: Rect2) -> int:
	return clampi(floori((x - field.position.x) / maxf(field.size.x, 1.0) * 3.0), 0, 2)

func lane_center(lane: int) -> Vector2:
	var field: Rect2 = playfield()
	return field.position + Vector2((float(lane) + 0.5) * field.size.x / 3.0, field.size.y * 0.5)
