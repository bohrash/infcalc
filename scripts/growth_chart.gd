class_name GrowthChart
extends Control

## Custom Control that draws a multi-series line chart using Godot's draw_* API.
## Call update_series() to refresh data; the control redraws automatically.

const PAD_LEFT   := 62.0
const PAD_TOP    := 36.0
const PAD_RIGHT  := 10.0
const PAD_BOTTOM := 28.0

var _series: Array = []   # Array of {name, color, nominal: Array[float], real: Array[float]}
var _show_real := false
var _toggle_btn: Button
var _no_data_shown := true


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	clip_contents = true

	_toggle_btn = Button.new()
	_toggle_btn.text = "Show Real Values"
	_toggle_btn.toggle_mode = true
	_toggle_btn.custom_minimum_size = Vector2(160, 28)
	_toggle_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_toggle_btn.position = Vector2(4, 4)
	_toggle_btn.add_theme_font_size_override("font_size", 12)

	var s_n := StyleBoxFlat.new()
	s_n.bg_color = Color(0.18, 0.25, 0.32)
	s_n.set_corner_radius_all(4)
	s_n.content_margin_left = 10; s_n.content_margin_right = 10
	s_n.content_margin_top = 4;   s_n.content_margin_bottom = 4
	_toggle_btn.add_theme_stylebox_override("normal", s_n)

	var s_p := StyleBoxFlat.new()
	s_p.bg_color = Color(0.14, 0.42, 0.55)
	s_p.set_corner_radius_all(4)
	s_p.content_margin_left = 10; s_p.content_margin_right = 10
	s_p.content_margin_top = 4;   s_p.content_margin_bottom = 4
	_toggle_btn.add_theme_stylebox_override("pressed", s_p)

	_toggle_btn.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	_toggle_btn.toggled.connect(_on_toggle)
	add_child(_toggle_btn)


func _on_toggle(pressed: bool) -> void:
	_show_real = pressed
	_toggle_btn.text = "Show Nominal Values" if pressed else "Show Real Values"
	queue_redraw()


## Replace all series data and trigger a redraw.
func update_series(data: Array) -> void:
	_series = data
	_no_data_shown = data.is_empty()
	queue_redraw()


func _draw() -> void:
	var rc := get_rect()
	var draw_rect := Rect2(
		PAD_LEFT, PAD_TOP,
		rc.size.x - PAD_LEFT - PAD_RIGHT,
		rc.size.y - PAD_TOP - PAD_BOTTOM
	)

	if draw_rect.size.x < 10.0 or draw_rect.size.y < 10.0:
		return

	# Background
	draw_rect(draw_rect, Color(0.08, 0.09, 0.12))

	var font := ThemeDB.fallback_font
	var font_size_small := 15
	var muted := Color(0.45, 0.5, 0.58)

	if _series.is_empty():
		var msg := "Add scenarios to see chart"
		draw_string(font, draw_rect.get_center() - Vector2(90, -6), msg,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, muted)
		return

	# ---- Collect min/max across all active series ----
	var min_val := INF
	var max_val := -INF
	var max_months := 0

	for s in _series:
		var arr: Array = s.real if _show_real else s.nominal
		if arr.is_empty():
			continue
		for v: float in arr:
			if v < min_val: min_val = v
			if v > max_val: max_val = v
		if arr.size() > max_months:
			max_months = arr.size()

	if max_months == 0:
		return

	if is_equal_approx(min_val, max_val):
		min_val -= 1.0
		max_val += 1.0

	# Add 5% padding on y axis
	var y_range := max_val - min_val
	min_val -= y_range * 0.05
	max_val += y_range * 0.05
	y_range = max_val - min_val

	# ---- Mapping helpers ----
	var map_x := func(m: int) -> float:
		if max_months <= 1:
			return draw_rect.position.x
		return draw_rect.position.x + float(m) / float(max_months - 1) * draw_rect.size.x

	var map_y := func(val: float) -> float:
		return draw_rect.position.y + draw_rect.size.y - (val - min_val) / y_range * draw_rect.size.y

	# ---- Horizontal grid lines + Y labels ----
	var grid_steps := 5
	for i in range(grid_steps + 1):
		var val := min_val + y_range * float(i) / float(grid_steps)
		var y: float = map_y.call(val)
		draw_line(
			Vector2(draw_rect.position.x, y),
			Vector2(draw_rect.position.x + draw_rect.size.x, y),
			Color(0.18, 0.20, 0.25), 1.0
		)
		var label := Formatter.format_number(val)
		draw_string(font, Vector2(2, y + 4), label, HORIZONTAL_ALIGNMENT_LEFT,
				PAD_LEFT - 4, font_size_small, muted)

	# ---- Vertical grid lines + X labels (every 12 months) ----
	var x_step := 12 if max_months > 12 else 1
	var m := 0
	while m < max_months:
		var x: float = map_x.call(m)
		draw_line(
			Vector2(x, draw_rect.position.y),
			Vector2(x, draw_rect.position.y + draw_rect.size.y),
			Color(0.18, 0.20, 0.25), 1.0
		)
		var year_label := "Y%d" % (m / 12)
		draw_string(font,
				Vector2(x - 8, draw_rect.position.y + draw_rect.size.y + 14),
				year_label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size_small, muted)
		m += x_step

	# ---- Axes ----
	var axis_color := Color(0.32, 0.36, 0.44)
	draw_line(
		Vector2(draw_rect.position.x, draw_rect.position.y),
		Vector2(draw_rect.position.x, draw_rect.position.y + draw_rect.size.y),
		axis_color, 1.5
	)
	draw_line(
		Vector2(draw_rect.position.x, draw_rect.position.y + draw_rect.size.y),
		Vector2(draw_rect.position.x + draw_rect.size.x, draw_rect.position.y + draw_rect.size.y),
		axis_color, 1.5
	)

	# ---- Series lines ----
	for s in _series:
		var arr: Array = s.real if _show_real else s.nominal
		var color: Color = s.color
		if arr.size() < 2:
			continue
		for i in range(arr.size() - 1):
			var x1: float = map_x.call(i)
			var y1: float = map_y.call(float(arr[i]))
			var x2: float = map_x.call(i + 1)
			var y2: float = map_y.call(float(arr[i + 1]))
			draw_line(Vector2(x1, y1), Vector2(x2, y2), color, 2.0)

	# ---- Legend ----
	var leg_x := draw_rect.position.x + 8.0
	var leg_y := draw_rect.position.y + 8.0
	for s in _series:
		draw_rect(Rect2(leg_x, leg_y - 1, 18, 3), s.color)
		draw_string(font, Vector2(leg_x + 24, leg_y + 5), s.name,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.88, 0.90, 0.94))
		leg_y += 16.0

	# ---- Title ----
	var chart_title := "Real Growth" if _show_real else "Nominal Growth"
	draw_string(font, Vector2(draw_rect.position.x + 4, draw_rect.position.y - 8),
			chart_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
			Color(0.5, 0.55, 0.65))
