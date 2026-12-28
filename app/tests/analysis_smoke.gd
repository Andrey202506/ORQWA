extends SceneTree
## Headless checks of the analysis across rides: the Analysis tab (R61), the power curve and a
## ride's power records on its summary (R62), the power profile (R63), fitness, fatigue and form
## and the weekly bars (R64), the progress and the FTP the rides show (R65).
## Run: godot --headless --path app -s res://tests/analysis_smoke.gd

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# A window of the large kind: the curve and the profile stand side by side in it.
	root.size = Vector2i(1600, 900)
	_power_curve_chart()
	_radar_chart()
	_fitness_and_weeks()
	_progress_chart()
	await _analysis_tab()
	if not _failed:
		print("ANALYSIS SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## The power curve (R62): durations named as riders say them, curves scaled to their data.
func _power_curve_chart() -> void:
	var labels: PackedStringArray = PackedStringArray()
	for seconds: float in [5.0, 60.0, 90.0, 1200.0, 3600.0, 5400.0]:
		labels.append(PowerCurveChart.duration_label(seconds))
	_expect(labels, ["5 s", "1 min", "1:30", "20 min", "1 h", "1:30:00"], "durations")
	var chart: PowerCurveChart = PowerCurveChart.new()
	chart.size = Vector2(600, 300)
	root.add_child(chart)
	chart.add_curve(PackedVector2Array(), Color.WHITE)
	var curves: Array = chart.get("_curves")
	_check(curves.is_empty(), "an empty curve is left out")
	chart.add_curve(PackedVector2Array([Vector2(1, 900), Vector2(7200, 210)]), Color.WHITE)
	var longest: float = chart.get("_longest")
	var highest: float = chart.get("_highest")
	_check(longest == 7200.0 and highest == 900.0, "scaled to it")
	var step: float = chart.call("_value_step")
	var top: float = chart.call("_top_value")
	_check(step == 250.0 and top == 1000.0, "round grid lines: %s to %s" % [step, top])
	# Efforts as the core gives them, in W/kg on request.
	chart.clear()
	var efforts: Array = [
		{"duration_s": 5.0, "power": 812.0, "watts_per_kg": 11.6, "start_unix_s": 0},
		{"duration_s": 300.0, "power": 312.4, "watts_per_kg": 4.46, "start_unix_s": 0},
	]
	chart.add_efforts(efforts, Color.WHITE, true)
	var added: Array = chart.get("_curves")
	var first: Dictionary = added[0]
	var points: PackedVector2Array = first["points"]
	_check(points[1] == Vector2(300, 4.46), "per kilogram on the curve: %s" % points)
	# The durations under the time axis stand below the digits of the value axis (MENYU.md,
	# этап 6, п. 3): the line of "1 s" clears the "0" by a visible gap.
	var font: Font = chart.get_theme_default_font()
	var plot: Rect2 = chart.call("_plot")
	var zero_bottom: float = (
		plot.end.y + PowerCurveChart.FONT_SIZE * 0.35 + font.get_descent(PowerCurveChart.FONT_SIZE)
	)
	var ticks_top: float = chart.size.y - 4.0 - font.get_ascent(PowerCurveChart.FONT_SIZE)
	_check(
		ticks_top - zero_bottom >= 6.0,
		"the durations stand clear of the values: %.1f px" % (ticks_top - zero_bottom)
	)
	chart.free()


## The power profile (R63): a spoke per duration, rides missing on some of them.
func _radar_chart() -> void:
	var tab: AnalysisTab = AnalysisTab.new()
	root.add_child(tab)
	var axes: Array = [
		{"duration_s": 5.0, "period": 800.0, "best": 1000.0, "share": 0.8},
		{"duration_s": 60.0, "period": null, "best": 450.0, "share": null},
		{"duration_s": 300.0, "period": 350.0, "best": 350.0, "share": 1.0},
	]
	tab.call("_fill_radar", axes, false)
	var radar: RadarChart = tab.get("_radar")
	var spokes: Array = radar.get("_spokes")
	var shares: Array = spokes.map(func(spoke: Dictionary) -> float: return spoke["share"])
	_check(shares == [0.8, -1.0, 1.0], "a spoke without a ride of the period: %s" % [shares])
	var values: Array = spokes.map(func(spoke: Dictionary) -> String: return spoke["value"])
	_check(values == ["800 W", "--", "350 W"], "the period's values: %s" % [values])
	tab.free()


## Form's bands as intervals.icu names them, and the weeks' bars for each metric (R64).
func _fitness_and_weeks() -> void:
	var bands: PackedStringArray = PackedStringArray()
	for form: float in [30.0, 10.0, 0.0, -20.0, -40.0]:
		bands.append(FitnessChart.band(form))
	_expect(bands, ["Transition", "Fresh", "Grey zone", "Optimal", "High risk"], "form bands")
	_check(FitnessChart.short_date(86400 * 20738) == "12 Oct", "a short date")
	var weeks: PackedStringArray = PackedStringArray()
	for monday: int in [20738, 20724]:
		weeks.append(FitnessChart.week_dates(86400 * monday))
	_expect(weeks, ["12–18 Oct", "28 Sep – 4 Oct"], "a week's days, Monday to Sunday (R140)")
	var tab: AnalysisTab = AnalysisTab.new()
	root.add_child(tab)
	var week: Dictionary = {
		"start_unix_s": 86400 * 20738,
		"rides": 3,
		"time_s": 4.5 * 3600.0,
		"distance_m": 120000.0,
		"climbing_m": 900.0,
		"stress": 240.0,
		"power_zones": PackedFloat64Array([0.0, 7200.0, 3600.0, 0.0, 1800.0, 0.0, 0.0]),
		"heart_rate_zones": PackedFloat64Array([0.0, 9000.0, 7200.0, 0.0, 0.0]),
	}
	var time: PackedFloat64Array = tab.call("_week_values", week, 0)
	var zones: PackedFloat64Array = tab.call("_week_values", week, 5)
	_check(time == PackedFloat64Array([4.5]), "hours a week: %s" % time)
	_check(zones.size() == 7 and zones[1] == 2.0, "hours in each power zone: %s" % zones)
	tab.set("_imperial", true)
	var miles: PackedFloat64Array = tab.call("_week_values", week, 1)
	_check(absf(miles[0] - 74.56) < 0.01, "miles in imperial units: %s" % miles)
	var hours: Callable = tab.call("_week_format", 0)
	var written: String = hours.call(4.5)
	_check(written == "4:30 h", "hours written as h:mm: %s" % written)
	tab.set("_weeks", [week])
	var metric: OptionButton = tab.get("_weekly_metric")
	metric.select(5)
	tab.call("_fill_weekly")
	var legend: HFlowContainer = tab.get("_zone_legend")
	_check(legend.get_child_count() == 7, "the power zones named under stacked bars")
	tab.free()


## Progress (R65): weeks named by their days (R140), months by name, gaps where nothing was
## ridden.
func _progress_chart() -> void:
	var chart: TrendChart = TrendChart.new()
	root.add_child(chart)
	var october: int = 86400 * 20727
	chart.set_periods(PackedInt64Array([october - 86400 * 30, october]), true)
	var month: String = chart.call("_period_name", 1, true)
	_check(month == "Oct 2026", "a month in full: %s" % month)
	chart.set_periods(PackedInt64Array([86400 * 20738]), false)
	var week: String = chart.call("_period_name", 0, true)
	_check(week == "12–18 Oct", "a week Monday to Sunday: %s" % week)
	chart.add_series(PackedFloat64Array([250.0, -1.0]), Color.WHITE, "20 min", false, false)
	var span: Vector2 = chart.call("_value_range")
	_check(span.x < 250.0 and span.y > 250.0, "room around the values: %s" % span)
	chart.free()


## The Analysis tab (R61) after History, its figures from the efforts the core gives (R62),
## and a ride's power records on its summary.
func _analysis_tab() -> void:
	var main: Control = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var start: StartPage = main.get_node("StartPage")
	var tab_bar: TabBar = start.get("_tab_bar")
	_check(tab_bar.get_tab_title(StartPage.Tab.ANALYSIS) == "Analysis", "an Analysis tab")
	var tabs: TabContainer = start.get("_tabs")
	tabs.current_tab = StartPage.Tab.ANALYSIS
	for i: int in range(6):
		await process_frame
	var analysis: AnalysisTab = start.get("_analysis")
	var empty: Label = analysis.get("_empty")
	var content: Control = analysis.get("_content")
	var scroll: ScrollContainer = analysis.get("_scroll")
	var period: Control = analysis.get("_period")
	_check(scroll.is_ancestor_of(period), "the period scrolls with the sections")
	var radar: Control = analysis.get("_radar")
	var curve: Control = analysis.get("_chart")
	var per_kg: Control = analysis.get("_per_kg")
	var compare: Control = analysis.get("_compare")
	var settings: Node = per_kg.get_parent()
	var card: Control = settings.get_parent().get_parent() as Control
	_check(
		(
			compare.get_parent() == settings
			and card.is_ancestor_of(radar)
			and card.is_ancestor_of(curve)
		),
		"one power card: its choices in a row over the curve and the profile"
	)
	# MENYU.md, этап 6, п. 3: the period, the units and the comparison are one line by the
	# card's heading, on the card itself rather than above it.
	var heading: Label = settings.get_child(0) as Label
	_check(
		(
			heading != null
			and heading.text == "Power"
			and period.get_parent() == settings
			and period.get_index() < per_kg.get_index()
			and per_kg.get_index() < compare.get_index()
		),
		"the period, the units and the comparison follow the card's heading"
	)
	_check(
		(
			absf(period.get_global_rect().position.y - per_kg.get_global_rect().position.y) <= 0.5
			and (
				absf(compare.get_global_rect().position.y - per_kg.get_global_rect().position.y)
				<= 0.5
			)
			and card.get_global_rect().encloses(period.get_global_rect())
		),
		"the three filters stand on one line, inside the card: %s" % period.get_global_rect()
	)
	# The sentence above the radar wraps inside the card and keeps its edge's padding clear.
	var profile: Control = radar.get_parent() as Control
	var profile_about: Label = profile.get_child(1) as Label
	var edge_gap: float = card.get_global_rect().end.x - profile_about.get_global_rect().end.x
	_check(
		(
			profile_about.autowrap_mode != TextServer.AUTOWRAP_OFF
			and profile_about.get_line_count() >= 2
			and edge_gap >= float(UiTheme.MIDDLE) - 0.5
		),
		"the sentence above the radar wraps clear of the card's edge: %.1f px" % edge_gap
	)
	# A ticked box under the pointer keeps its place and its text: no state adds margins.
	var theme: Theme = UiTheme.build()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box: StyleBox = theme.get_stylebox(state, "CheckBox")
		_check(box.get_minimum_size() == Vector2.ZERO, "no margins on a %s check box" % state)
	_check(empty.visible != content.visible, "the curve or why there is none")
	var efforts: Array = [
		{"duration_s": 5.0, "power": 812.0, "watts_per_kg": 11.6, "start_unix_s": 0},
		{"duration_s": 300.0, "power": 312.4, "watts_per_kg": 4.46, "start_unix_s": 0},
	]
	var five_minutes: Dictionary = AnalysisTab._effort(efforts, 300)
	_check(AnalysisTab._value_text(five_minutes, false) == "312 W", "watts")
	_check(AnalysisTab._value_text(five_minutes, true) == "4.5 W/kg", "per kilogram")
	_check(AnalysisTab._value_text(AnalysisTab._effort(efforts, 60), false) == "--", "no effort")
	# The FTP the rides show (R65): with the model, or from the best 20 minutes.
	analysis.call(
		"_show_estimate",
		{"ftp_w": 262.0, "method": "critical_power", "w_prime_kj": 18.4, "max_power_w": 900.0}
	)
	var estimate: Label = analysis.get("_estimate_text")
	var use: Button = analysis.get("_estimate_button")
	_check(estimate.text.contains("262 W") and estimate.text.contains("18.4 kJ"), estimate.text)
	_check(use.text == "Use 262 W", "a button to take it: %s" % use.text)
	analysis.call("_show_estimate", {"ftp_w": 240.0, "method": "twenty_minutes"})
	_check(estimate.text.contains("20 minutes"), estimate.text)
	analysis.call("_show_estimate", {})
	var row: Control = analysis.get("_estimate_row")
	_check(not row.visible, "nothing to offer without 20 minutes")
	var history: HistoryScreen = main.get_node("HistoryScreen")
	var ride: Dictionary = {
		"power_records": PackedFloat64Array([300.0]),
		"power_curve": PackedVector2Array([Vector2(5, 700), Vector2(300, 312.4)]),
	}
	var records: PowerRecordBadges = history.get("_power_records")
	records.show_ride(ride)
	var badges: Array[Node] = records.get_children()
	var box: HBoxContainer = null
	if badges.size() == 1:
		box = badges[0] as HBoxContainer
	_check(
		(
			box != null
			and (box.get_child(0) as Label).text == "★"
			and (box.get_child(1) as Label).text == "Best 5 min: 312 W"
		),
		"a ★ per power record"
	)
	main.free()


func _expect(actual: PackedStringArray, expected: Array, what: String) -> void:
	_check(actual == PackedStringArray(expected), "%s: %s" % [what, actual])


func _check(condition: bool, what: String) -> void:
	if not condition:
		push_error("ANALYSIS SMOKE TEST FAILED: " + what)
		_failed = true
