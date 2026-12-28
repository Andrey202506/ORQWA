class_name RideTopLine
extends PanelContainer
## The one row at the top centre of the ride's screen (раздел В): the speed, the way gone, the
## climb and the time, each with its unit; under them the strip of the distance covered and how
## much is left. The figures are 24 px: only the power of the left block is large (запись Claude
## 22.12, ответ 1: «Крупно (40) только мощность. Скорость, дистанция, набор, время: 24»).

## The metrics of the row, in the order the rider reads them.
const FIGURES: Array[String] = ["speed", "distance", "elevation_gain", "elapsed"]
## The size of the row's figures.
const FIGURE_SIZE: int = 24
## The same conversions the HUD's figures use.
const KM_PER_MILE: float = 1.609344
const METERS_PER_FOOT: float = 0.3048

var imperial: bool = false:
	set(value):
		imperial = value
		_redraw()

var _catalogue: Dictionary[String, Dictionary] = {}
var _figures: Dictionary[String, Label] = {}
var _units: Dictionary[String, Label] = {}
var _values: Dictionary[String, Variant] = {}
var _strip: ProgressBar = ProgressBar.new()
var _left: Label = Label.new()


func _init() -> void:
	for metric: Dictionary in OrqwaApp.hud_metrics():
		_catalogue[metric["id"]] = metric
	add_theme_stylebox_override("panel", RideStyle.panel())
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", UiTheme.FAR)
	for id: String in FIGURES:
		var figure: VBoxContainer = VBoxContainer.new()
		figure.add_theme_constant_override("separation", 0)
		figure.tooltip_text = tr(_caption(id))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var value: Label = UiTheme.value(FIGURE_SIZE, true)
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var unit: Label = Label.new()
		unit.add_theme_font_size_override("font_size", UiTheme.HINT)
		unit.add_theme_color_override("font_color", UiTheme.RIDE_MUTED)
		unit.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		row.add_child(value)
		row.add_child(unit)
		_figures[id] = value
		_units[id] = unit
		figure.add_child(row)
		line.add_child(figure)
	rows.add_child(line)
	# The strip of the way gone: a thin bar, its fill the accent of the app.
	_strip.custom_minimum_size = Vector2(0, 6)
	_strip.min_value = 0.0
	_strip.max_value = 1.0
	_strip.step = 0.001
	_strip.show_percentage = false
	_strip.add_theme_stylebox_override("background", RideStyle.strip())
	var gone: StyleBoxFlat = UiTheme.box(UiTheme.ACCENT, UiTheme.RADIUS_BUTTON, 0, 0)
	_strip.add_theme_stylebox_override("fill", gone)
	rows.add_child(_strip)
	_left.add_theme_font_size_override("font_size", UiTheme.HINT)
	_left.add_theme_color_override("font_color", UiTheme.RIDE_MUTED)
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_left)
	add_child(rows)
	_units["speed"].text = RideUnits.speed(imperial)
	_units["distance"].text = RideUnits.distance(imperial)
	_units["elevation_gain"].text = RideUnits.elevation(imperial)
	hide()


## The row is shown only on a course: without one there is no way gone and nothing left (R23).
func show_line() -> void:
	show()


## The figures of one state: `ride_state()["metrics"]` (whose distances are in km), with the way
## gone and the way left in metres from `position_m` and `remaining_m`.
func show_values(metrics: Dictionary, travelled_m: float, left_m: float) -> void:
	for id: String in _values.keys():
		_values[id] = null
	for id: String in _figures:
		_values[id] = metrics.get(id)
	_update_figures()
	var left_k: Variant = metrics.get("remaining")
	var left_s: Variant = metrics.get("time_remaining")
	var left_km: float = 0.0
	if left_k != null:
		left_km = left_k
	if left_km > 0.0:
		_left.text = tr("Left: %s · %s") % [_distance(left_km), _duration_of(left_s)]
	elif travelled_m > 0.0:
		_left.text = _distance(travelled_m / 1000.0)
	else:
		_left.text = ""
	var whole: float = travelled_m + left_m
	_strip.value = clampf(travelled_m / whole, 0.0, 1.0) if whole > 0.0 else 0.0


func _redraw() -> void:
	_units["speed"].text = RideUnits.speed(imperial)
	_units["distance"].text = RideUnits.distance(imperial)
	_units["elevation_gain"].text = RideUnits.elevation(imperial)
	_update_figures()


func _update_figures() -> void:
	for id: String in _figures:
		_figures[id].text = _figure(id, _values.get(id))


## One figure of the row: the value in the rider's units and digits, "--" while unknown.
func _figure(id: String, value: Variant) -> String:
	if value == null:
		return "--"
	var number: float = value
	if id == "elapsed":
		return UiTheme.duration(number)
	if id == "speed":
		return RideUnits.number(number / (KM_PER_MILE if imperial else 1.0), 1)
	if id == "distance":
		return RideUnits.number(number / (KM_PER_MILE if imperial else 1.0), 1)
	return RideUnits.number(number / (METERS_PER_FOOT if imperial else 1.0), 0)


## A distance in kilometres, in the rider's units and digits, with its unit: "7.0 km".
func _distance(kilometres: float) -> String:
	var value: float = kilometres / (KM_PER_MILE if imperial else 1.0)
	return "%s %s" % [RideUnits.number(value, 1), RideUnits.distance(imperial)]


func _duration_of(value: Variant) -> String:
	if value == null:
		return "--"
	var seconds: float = value
	return UiTheme.duration(seconds)


func _caption(id: String) -> String:
	var metric: Dictionary = _catalogue.get(id, {})
	var caption: String = metric.get("caption", id)
	return caption
