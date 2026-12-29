class_name RideCharts
extends Node
## The chart of a workout ridden on its own, over a backdrop of its own (R58): the power,
## heart-rate and cadence series, the legend keys that show them (R322) and a structured
## workout's plan chart lying under them. The ride screen owns it: `build` puts it into the
## screen, `begin` readies it for a new ride, `tick` says when the samples are due and the
## screen hands the fresh series over.

## How often the workout chart is redrawn: samples come once a second.
const CHART_EVERY_S: float = 1.0
## The workout chart spans at least this long at first, so its start is not stretched.
const CHART_MIN_S: float = 600.0

## A workout on its own: no world behind the screen, a chart instead of map and profile.
var backdrop: ColorRect = ColorRect.new()
var panel: PanelContainer = PanelContainer.new()
var chart: RideChart = RideChart.new()
## The live chart's legend by series, each key showing or hiding its line (R322).
var legend: Dictionary[String, Button] = {}
## A structured workout's steps above the chart, the part done dimmed.
var plan_chart: WorkoutChart = WorkoutChart.new()
var _left: float = 0.0


## Builds over `host`: the backdrop goes to the very bottom, the chart panel above it.
func build(host: Control) -> void:
	backdrop.color = Color(0.07, 0.08, 0.1)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.hide()
	host.add_child(backdrop)
	host.move_child(backdrop, 0)
	# Between the HUD and the workout panel, from the top down to the buttons.
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 308.0
	panel.offset_right = -398.0
	panel.offset_top = 24.0
	panel.offset_bottom = -92.0
	chart.min_duration = CHART_MIN_S
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows: VBoxContainer = VBoxContainer.new()
	var keys: HBoxContainer = HBoxContainer.new()
	keys.add_theme_constant_override("separation", 16)
	# i18n-begin
	for entry: Array in [
		["power", "Power", UiTheme.POWER_COLOR],
		["heart_rate", "Heart rate", UiTheme.HEART_RATE_COLOR],
		["cadence", "Cadence", UiTheme.CADENCE_COLOR],
	]:
		# i18n-end
		var series: String = entry[0]
		var key_name: String = entry[1]
		var key_color: Color = entry[2]
		# The choice holds for later rides until RideBack closes.
		var key: Button = chart.legend_key(series, key_name, key_color)
		legend[series] = key
		keys.add_child(key)
	rows.add_child(keys)
	# A structured workout's steps lie behind the power and heart rate, on the same scales.
	var area: Control = Control.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for one: Control in [plan_chart, chart]:
		one.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		area.add_child(one)
	plan_chart.modulate = Color(1, 1, 1, 0.4)
	plan_chart.hide()
	rows.add_child(area)
	panel.add_child(rows)
	panel.hide()
	host.add_child(panel)
	host.move_child(panel, 1)


## Readies for a new ride: the chart on its own when there is no course, its series clear.
func begin(on_its_own: bool) -> void:
	backdrop.visible = on_its_own
	panel.visible = on_its_own
	chart.set_series(PackedVector2Array(), PackedVector2Array(), PackedVector2Array())
	show_legend(PackedVector2Array(), PackedVector2Array())
	_left = 0.0


## Counts the redraw down (R58): true on the frame the screen fetches the fresh series.
func tick(delta: float) -> bool:
	if not panel.visible:
		return false
	_left -= delta
	if _left > 0.0:
		return false
	_left = CHART_EVERY_S
	return true


## Keys only for what a sensor measures so far; power always comes from the trainer.
func show_legend(heart_rate: PackedVector2Array, cadence: PackedVector2Array) -> void:
	legend["heart_rate"].visible = not heart_rate.is_empty()
	legend["cadence"].visible = not cadence.is_empty()


## A structured workout's steps over the chart, its time axis as long as the workout. Moved
## out of the ride's screen on 24.12 (section В) with the rest of the chart's own work.
func show_plan(workout: Dictionary, ftp: float) -> void:
	var plan: Dictionary = workout.get("plan", {})
	plan_chart.visible = not plan.is_empty()
	chart.min_duration = CHART_MIN_S
	chart.power_range = Vector2.ZERO
	if plan.is_empty():
		return
	var steps: Array = plan["steps"]
	plan_chart.set_steps(steps, ftp)
	var duration: float = plan["duration_s"]
	chart.min_duration = duration
	chart.power_range = Vector2(0.0, plan_chart.top_w())


## Time into a structured workout: ahead of the ride's once steps were skipped (#139).
static func elapsed_of(state: Dictionary) -> float:
	var workout: Variant = state["workout"]
	if workout is Dictionary:
		var progress: Variant = workout["progress"]
		if progress is Dictionary:
			return progress["elapsed_s"]
	return state["elapsed_s"]
