class_name ScenarioPanel
extends PanelContainer

## One investment-scenario card.
## Emits `changed` whenever any input changes so main.gd can refresh totals.
## Emits `remove_requested` when the user clicks "×".

signal changed(result: Dictionary)
signal remove_requested(panel: Node)

var _index: int
var _color: Color
var _result: Dictionary = {}

# --- Input nodes ---
var _name_edit: LineEdit
var _principal_spin: SpinBox
var _return_spin: SpinBox
var _inflation_spin: SpinBox
var _years_spin: SpinBox
var _months_spin: SpinBox
var _contrib_spin: SpinBox
var _compounding_check: CheckBox
var _inflation_check: CheckBox

# --- Result labels ---
var _nominal_label: Label
var _real_label: Label
var _contributed_label: Label
var _gain_label: Label


func _init(p_index: int, p_color: Color) -> void:
	_index = p_index
	_color = p_color


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_ui()
	_recalculate()


# ═══════════════════════════════════════════════════
# Public API
# ═══════════════════════════════════════════════════

func get_result() -> Dictionary:
	return _result.duplicate()


func get_scenario_name() -> String:
	if is_instance_valid(_name_edit) and _name_edit.text != "":
		return _name_edit.text
	return "Scenario %d" % _index


func get_color() -> Color:
	return _color


# ═══════════════════════════════════════════════════
# UI Construction
# ═══════════════════════════════════════════════════

func _build_ui() -> void:
	# Card background with colored left border
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.11, 0.13, 0.17)
	bg.border_color = _color
	bg.border_width_left = 4
	bg.corner_radius_top_right = 6
	bg.corner_radius_bottom_right = 6
	add_theme_stylebox_override("panel", bg)

	var outer := MarginContainer.new()
	outer.add_theme_constant_override("margin_left", 22)
	outer.add_theme_constant_override("margin_right", 22)
	outer.add_theme_constant_override("margin_top", 16)
	outer.add_theme_constant_override("margin_bottom", 16)
	add_child(outer)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	outer.add_child(vbox)

	vbox.add_child(_build_header_row())
	vbox.add_child(_build_flags_row())
	vbox.add_child(_build_inputs_row())
	vbox.add_child(_build_separator())
	vbox.add_child(_build_results_row())

	# Initial dimming of disabled fields
	_update_field_states()


func _build_header_row() -> Control:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)

	# Color dot
	var dot := ColorRect.new()
	dot.color = _color
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(dot)

	# Scenario name
	_name_edit = LineEdit.new()
	_name_edit.text = "Scenario %d" % _index
	_name_edit.placeholder_text = "Scenario %d" % _index
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_size_override("font_size", 22)
	_style_lineedit(_name_edit)
	_name_edit.text_changed.connect(func(_t: String) -> void: _recalculate())
	hbox.add_child(_name_edit)

	# Spacer
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp)

	# Remove button
	var rm := Button.new()
	rm.text = "×"
	rm.custom_minimum_size = Vector2(38, 38)
	rm.add_theme_font_size_override("font_size", 24)
	rm.add_theme_color_override("font_color", Color(1, 1, 1))
	_style_btn(rm, Color(0.45, 0.12, 0.12))
	rm.pressed.connect(func() -> void: remove_requested.emit(self))
	hbox.add_child(rm)

	return hbox


func _build_flags_row() -> Control:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)

	_compounding_check = _make_checkbox("Apply Compounding (Return Rate)")
	_compounding_check.toggled.connect(func(_p: bool) -> void: _update_field_states(); _recalculate())
	hbox.add_child(_compounding_check)

	_inflation_check = _make_checkbox("Apply Inflation Adjustment")
	_inflation_check.toggled.connect(func(_p: bool) -> void: _update_field_states(); _recalculate())
	hbox.add_child(_inflation_check)

	return hbox


func _build_inputs_row() -> Control:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)

	# Column 1 — Principal + Duration
	var col1 := VBoxContainer.new()
	col1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col1.add_theme_constant_override("separation", 6)
	hbox.add_child(col1)

	_principal_spin = _add_field(col1, "Starting Principal", 0.0, 1e12, 100.0)

	var dur_row := HBoxContainer.new()
	dur_row.add_theme_constant_override("separation", 8)
	col1.add_child(dur_row)

	var yr_vb := VBoxContainer.new()
	yr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dur_row.add_child(yr_vb)
	_years_spin = _add_field(yr_vb, "Duration (Years)", 0.0, 999.0, 1.0)

	var mo_vb := VBoxContainer.new()
	mo_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dur_row.add_child(mo_vb)
	_months_spin = _add_field(mo_vb, "Months (0–11)", 0.0, 11.0, 1.0)

	# Column 2 — Rates
	var col2 := VBoxContainer.new()
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col2.add_theme_constant_override("separation", 6)
	hbox.add_child(col2)

	_return_spin = _add_field(col2, "Annual Return (%)", 0.0, 10000.0, 0.1)
	_inflation_spin = _add_field(col2, "Annual Inflation (%)", 0.0, 100.0, 0.1)

	# Column 3 — Monthly contribution
	var col3 := VBoxContainer.new()
	col3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col3.add_theme_constant_override("separation", 6)
	hbox.add_child(col3)

	_contrib_spin = _add_field(col3, "Monthly Contribution", -1e9, 1e12, 10.0)

	return hbox


func _build_separator() -> Control:
	var sep := HSeparator.new()
	var sty := StyleBoxFlat.new()
	sty.bg_color = Color(0.22, 0.25, 0.30)
	sep.add_theme_stylebox_override("separator", sty)
	return sep


func _build_results_row() -> Control:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)

	var lbl_r := Label.new()
	lbl_r.text = "Results:"
	lbl_r.add_theme_font_size_override("font_size", 15)
	lbl_r.add_theme_color_override("font_color", Color(0.45, 0.50, 0.56))
	lbl_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(lbl_r)

	_nominal_label = _make_result_pair(hbox, "Nominal End", Color(0.28, 0.88, 0.52))
	_real_label = _make_result_pair(hbox, "Real End", Color(0.28, 0.75, 0.95))
	_contributed_label = _make_result_pair(hbox, "Contributed", Color(0.7, 0.72, 0.76))
	_gain_label = _make_result_pair(hbox, "Net Gain", Color(0.28, 0.88, 0.52))

	return hbox


# ═══════════════════════════════════════════════════
# Helpers — widget factories
# ═══════════════════════════════════════════════════

func _add_field(parent: Control, label_text: String,
		min_v: float, max_v: float, step: float) -> SpinBox:
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.52, 0.58, 0.65))
	parent.add_child(lbl)

	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step
	spin.allow_greater = true
	spin.allow_lesser = (min_v < 0.0)
	spin.value = 0.0
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.value_changed.connect(func(_v: float) -> void: _recalculate())
	parent.add_child(spin)
	return spin


func _make_result_pair(parent: Control, title: String, color: Color) -> Label:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	parent.add_child(vb)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", Color(0.42, 0.48, 0.54))
	vb.add_child(t)

	var v := Label.new()
	v.text = "0.00"
	v.add_theme_font_size_override("font_size", 23)
	v.add_theme_color_override("font_color", color)
	vb.add_child(v)

	return v


func _make_checkbox(text: String) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = false
	cb.add_theme_font_size_override("font_size", 16)
	cb.add_theme_color_override("font_color", Color(0.75, 0.80, 0.86))
	return cb


func _style_lineedit(le: LineEdit) -> void:
	var sty := StyleBoxFlat.new()
	sty.bg_color = Color(0.08, 0.10, 0.14)
	sty.border_color = Color(0.22, 0.27, 0.35)
	sty.set_border_width_all(1)
	sty.set_corner_radius_all(4)
	sty.content_margin_left = 6
	sty.content_margin_right = 6
	le.add_theme_stylebox_override("normal", sty)
	le.add_theme_color_override("font_color", Color(0.90, 0.92, 0.95))
	le.add_theme_color_override("font_placeholder_color", Color(0.4, 0.45, 0.52))


func _style_btn(btn: Button, color: Color) -> void:
	var pair := func(c: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(4)
		s.content_margin_left = 8;  s.content_margin_right = 8
		s.content_margin_top = 4;   s.content_margin_bottom = 4
		return s
	btn.add_theme_stylebox_override("normal",  pair.call(color))
	btn.add_theme_stylebox_override("hover",   pair.call(color.lightened(0.18)))
	btn.add_theme_stylebox_override("pressed", pair.call(color.darkened(0.12)))


# ═══════════════════════════════════════════════════
# Logic
# ═══════════════════════════════════════════════════

func _update_field_states() -> void:
	if not is_instance_valid(_return_spin):
		return
	var comp_on := _compounding_check.button_pressed
	var infl_on := _inflation_check.button_pressed

	_return_spin.editable    = comp_on
	_return_spin.modulate.a  = 1.0 if comp_on else 0.38

	_inflation_spin.editable   = infl_on
	_inflation_spin.modulate.a = 1.0 if infl_on else 0.38


func _recalculate() -> void:
	if not is_instance_valid(_principal_spin):
		return

	var params := {
		"principal":           _principal_spin.value,
		"annual_return":       _return_spin.value,
		"annual_inflation":    _inflation_spin.value,
		"years":               int(_years_spin.value),
		"months":              int(_months_spin.value),
		"monthly_contribution": _contrib_spin.value,
		"apply_compounding":   _compounding_check.button_pressed,
		"apply_inflation":     _inflation_check.button_pressed,
	}

	_result = Calculator.calculate(params)
	_update_result_labels()
	changed.emit(_result)


func _update_result_labels() -> void:
	var nom := _result.get("nominal_end", 0.0) as float
	var real := _result.get("real_end", 0.0) as float
	var contrib := _result.get("total_contributed", 0.0) as float
	var gain := _result.get("net_gain", 0.0) as float

	_nominal_label.text = Formatter.format_full(nom)
	_real_label.text    = Formatter.format_full(real)
	_contributed_label.text = Formatter.format_full(contrib)
	_gain_label.text    = Formatter.format_full(gain)

	var pos_color := Color(0.28, 0.88, 0.52)
	var neg_color := Color(0.90, 0.30, 0.30)
	_gain_label.add_theme_color_override("font_color",
			pos_color if gain >= 0.0 else neg_color)
	_nominal_label.add_theme_color_override("font_color",
			pos_color if nom >= 0.0 else neg_color)
