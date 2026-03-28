extends Control

## Main — root of the application scene.
## Builds all UI programmatically and orchestrates scenario panels,
## the growth chart, the total bar, and CSV export.

# ── State ──────────────────────────────────────────────────────────────
var _scenario_panels: Array[ScenarioPanel] = []
var _scenario_counter: int = 0

# ── Node refs ──────────────────────────────────────────────────────────
var _scroll_content: VBoxContainer
var _chart: GrowthChart
var _total_nominal_lbl: Label
var _total_real_lbl: Label
var _total_contrib_lbl: Label
var _toast: PanelContainer = null


# ───────────────────────────────────────────────────────────────────────
func _ready() -> void:
	_build_ui()
	_add_scenario()   # Start with one scenario pre-loaded


# ═══════════════════════════════════════════════════════════════════════
# UI Construction
# ═══════════════════════════════════════════════════════════════════════

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Canvas background
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.09, 0.10, 0.13)
	add_theme_stylebox_override("panel", bg_style)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	add_child(vbox)

	# 1. Header
	vbox.add_child(_build_header())

	# 2. Scroll area (expands to fill)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_scroll_content = VBoxContainer.new()
	_scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_content.add_theme_constant_override("separation", 6)
	scroll.add_child(_scroll_content)

	# Bottom padding inside scroll
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 8)
	_scroll_content.add_child(pad)

	# 3. Growth chart (fixed height, outside scroll)
	var chart_panel := PanelContainer.new()
	chart_panel.custom_minimum_size = Vector2(0, 380)
	var cp_style := StyleBoxFlat.new()
	cp_style.bg_color = Color(0.09, 0.10, 0.14)
	cp_style.border_color = Color(0.18, 0.21, 0.28)
	cp_style.border_width_top = 1
	chart_panel.add_theme_stylebox_override("panel", cp_style)
	vbox.add_child(chart_panel)

	_chart = GrowthChart.new()
	chart_panel.add_child(_chart)

	# 4. Total bar (fixed at bottom)
	vbox.add_child(_build_total_bar())


func _build_header() -> Control:
	var panel := PanelContainer.new()
	var sty := StyleBoxFlat.new()
	sty.bg_color = Color(0.07, 0.08, 0.11)
	sty.border_color = Color(0.18, 0.22, 0.30)
	sty.border_width_bottom = 1
	panel.add_theme_stylebox_override("panel", sty)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)

	# Title
	var title := Label.new()
	title.text = "Inflation & Compounding Calculator"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title)

	# Buttons
	var add_btn := Button.new()
	add_btn.text = "+ Add Scenario"
	add_btn.add_theme_font_size_override("font_size", 18)
	_style_btn(add_btn, Color(0.14, 0.46, 0.64))
	add_btn.pressed.connect(_add_scenario)
	hbox.add_child(add_btn)

	var csv_btn := Button.new()
	csv_btn.text = "⬇ Export CSV"
	csv_btn.add_theme_font_size_override("font_size", 18)
	_style_btn(csv_btn, Color(0.22, 0.30, 0.40))
	csv_btn.pressed.connect(_export_csv)
	hbox.add_child(csv_btn)

	return panel


func _build_total_bar() -> Control:
	var panel := PanelContainer.new()
	var sty := StyleBoxFlat.new()
	sty.bg_color = Color(0.07, 0.09, 0.12)
	sty.border_color = Color(0.18, 0.50, 0.40)
	sty.border_width_top = 2
	panel.add_theme_stylebox_override("panel", sty)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 36)
	margin.add_child(hbox)

	var heading := Label.new()
	heading.text = "TOTAL — ALL SCENARIOS"
	heading.add_theme_font_size_override("font_size", 17)
	heading.add_theme_color_override("font_color", Color(0.38, 0.62, 0.58))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(heading)

	_total_nominal_lbl  = _make_total_pair(hbox, "Nominal End")
	_total_real_lbl     = _make_total_pair(hbox, "Real End")
	_total_contrib_lbl  = _make_total_pair(hbox, "Contributed")

	return panel


func _make_total_pair(parent: Control, title: String) -> Label:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	parent.add_child(vb)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", Color(0.42, 0.48, 0.55))
	vb.add_child(t)

	var v := Label.new()
	v.text = "0.00"
	v.add_theme_font_size_override("font_size", 26)
	v.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	vb.add_child(v)

	return v


# ═══════════════════════════════════════════════════════════════════════
# Scenario management
# ═══════════════════════════════════════════════════════════════════════

func _add_scenario() -> void:
	_scenario_counter += 1
	var color: Color = Calculator.get_scenario_color(_scenario_panels.size())
	var panel := ScenarioPanel.new(_scenario_counter, color)
	panel.changed.connect(_on_scenario_changed)
	panel.remove_requested.connect(_on_remove_requested)

	# Insert before the bottom padding (last child of scroll_content)
	_scroll_content.add_child(panel)
	_scroll_content.move_child(panel, _scroll_content.get_child_count() - 2)

	_scenario_panels.append(panel)
	_refresh_totals()


func _on_scenario_changed(_result: Dictionary) -> void:
	_refresh_totals()


func _on_remove_requested(panel: Node) -> void:
	_scenario_panels.erase(panel)
	panel.queue_free()
	_refresh_totals()


# ═══════════════════════════════════════════════════════════════════════
# Totals + chart refresh
# ═══════════════════════════════════════════════════════════════════════

func _refresh_totals() -> void:
	var t_nom := 0.0
	var t_real := 0.0
	var t_contrib := 0.0
	var chart_series: Array = []

	for p: ScenarioPanel in _scenario_panels:
		if not is_instance_valid(p):
			continue
		var r: Dictionary = p.get_result()
		t_nom    += r.get("nominal_end", 0.0) as float
		t_real   += r.get("real_end",    0.0) as float
		t_contrib += r.get("total_contributed", 0.0) as float
		chart_series.append({
			"name":    p.get_scenario_name(),
			"color":   p.get_color(),
			"nominal": r.get("nominal_series", []),
			"real":    r.get("real_series",    []),
		})

	if is_instance_valid(_total_nominal_lbl):
		_total_nominal_lbl.text = Formatter.format_full(t_nom)
		_total_nominal_lbl.add_theme_color_override("font_color",
				Color(0.28, 0.88, 0.52) if t_nom >= 0.0 else Color(0.90, 0.30, 0.30))

	if is_instance_valid(_total_real_lbl):
		_total_real_lbl.text = Formatter.format_full(t_real)
		_total_real_lbl.add_theme_color_override("font_color",
				Color(0.28, 0.75, 0.95) if t_real >= 0.0 else Color(0.90, 0.30, 0.30))

	if is_instance_valid(_total_contrib_lbl):
		_total_contrib_lbl.text = Formatter.format_full(t_contrib)

	if is_instance_valid(_chart):
		_chart.update_series(chart_series)


# ═══════════════════════════════════════════════════════════════════════
# CSV Export
# ═══════════════════════════════════════════════════════════════════════

func _export_csv() -> void:
	var lines: PackedStringArray = []
	lines.append("Scenario,Month,Nominal Value,Real Value")

	for p: ScenarioPanel in _scenario_panels:
		if not is_instance_valid(p):
			continue
		var r: Dictionary = p.get_result()
		var safe_name: String = p.get_scenario_name().replace(",", ";")
		var nom_arr: Array = r.get("nominal_series", [])
		var real_arr: Array = r.get("real_series", [])
		for m: int in range(nom_arr.size()):
			var rv: float = float(real_arr[m]) if m < real_arr.size() else 0.0
			lines.append("%s,%d,%.2f,%.2f" % [safe_name, m, float(nom_arr[m]), rv])

	DisplayServer.clipboard_set("\n".join(lines))
	_show_toast("✓ CSV copied to clipboard!")


# ═══════════════════════════════════════════════════════════════════════
# Toast notification
# ═══════════════════════════════════════════════════════════════════════

func _show_toast(message: String) -> void:
	if is_instance_valid(_toast):
		_toast.queue_free()

	_toast = PanelContainer.new()
	var sty := StyleBoxFlat.new()
	sty.bg_color = Color(0.12, 0.48, 0.32, 0.96)
	sty.set_corner_radius_all(6)
	_toast.add_theme_stylebox_override("panel", sty)

	var lbl := Label.new()
	lbl.text = message
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	_toast.add_child(lbl)

	add_child(_toast)
	await get_tree().process_frame
	_toast.position = Vector2((size.x - _toast.size.x) / 2.0, size.y - 120.0)

	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_callback(_toast.queue_free)


# ═══════════════════════════════════════════════════════════════════════
# Style helpers
# ═══════════════════════════════════════════════════════════════════════

func _style_btn(btn: Button, color: Color) -> void:
	var mk := func(c: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(5)
		s.content_margin_left = 14; s.content_margin_right = 14
		s.content_margin_top  = 7;  s.content_margin_bottom = 7
		return s
	btn.add_theme_stylebox_override("normal",  mk.call(color))
	btn.add_theme_stylebox_override("hover",   mk.call(color.lightened(0.18)))
	btn.add_theme_stylebox_override("pressed", mk.call(color.darkened(0.14)))
	btn.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
