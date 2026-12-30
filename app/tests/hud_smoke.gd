extends SceneTree
## Headless checks of the ride HUD: its editor (R51, R54), the line under a large power
## figure, the zone bars beside the figures and the minimap.
## Run: godot --headless --path app -s res://tests/hud_smoke.gd

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_hud_editor()
	_power_detail()
	_zone_bars()
	_calories()
	_vam()
	_top_line()
	_top_line_duplicates()
	_wind_rose()
	_declensions()
	_ghost_card()
	_rider_layouts()
	await _session_layouts()
	await _rider_hud_scrolling()
	await _minimap()
	_profile_window()
	if not _failed:
		print("HUD SMOKE TEST PASSED")
	quit(1 if _failed else 0)


func _hud_editor() -> void:
	var editor: HudEditor = HudEditor.new()
	root.add_child(editor)
	var changes: Array[PackedStringArray] = []
	editor.layout_changed.connect(func(layout: PackedStringArray) -> void: changes.append(layout))
	editor.edit(PackedStringArray(["power", "speed", "cadence"]), false)

	editor.place("cadence", 0)
	_expect(editor.layout(), ["cadence", "power", "speed"], "move to the large figure")
	editor.place("heart_rate", 1)
	_expect(editor.layout(), ["cadence", "heart_rate", "power", "speed"], "add from available")
	editor.remove("power")
	_expect(editor.layout(), ["cadence", "heart_rate", "speed"], "remove")

	# Drag "cadence" out of the HUD onto an available figure: removed.
	_available_chips(editor)[0].call("_drop_data", Vector2.ZERO, {HudEditor.DRAG_KEY: "cadence"})
	_expect(editor.layout(), ["heart_rate", "speed"], "drop on the available list")
	editor.place("speed", 0)

	# Directly in the HUD (R54): drop "power" on the lower half of the large figure: right after it.
	var preview: HudPanel = editor.find_children("*", "HudPanel", true, false)[0]
	var large: Control = preview.get_child(0)
	large.size = Vector2(200, 80)
	var accepts: bool = large.call("_can_drop_data", Vector2(10, 70), {HudPanel.DRAG_KEY: "power"})
	_check(accepts, "the HUD accepts figures")
	large.call("_drop_data", Vector2(10, 70), {HudPanel.DRAG_KEY: "power"})
	_expect(editor.layout(), ["speed", "power", "heart_rate"], "drop into the HUD")
	# Grid cells split left/right: dropping "speed" on the right half of "heart_rate" (the last
	# figure) moves it to the end.
	preview = editor.find_children("*", "HudPanel", true, false)[0]
	var grid: Node = preview.get_child(preview.get_child_count() - 1)
	var last: Control = grid.get_child(grid.get_child_count() - 1)
	last.size = Vector2(100, 40)
	last.call("_drop_data", Vector2(90, 10), {HudPanel.DRAG_KEY: "speed"})
	_expect(editor.layout(), ["power", "heart_rate", "speed"], "move within the HUD")
	# Free space in the HUD appends.
	preview = editor.find_children("*", "HudPanel", true, false)[0]
	preview.call("_drop_data", Vector2.ZERO, {HudPanel.DRAG_KEY: "cadence"})
	_expect(editor.layout(), ["power", "heart_rate", "speed", "cadence"], "drop on free space")
	editor.remove("power")
	editor.remove("cadence")

	for id: String in ["speed", "heart_rate"]:
		editor.remove(id)
	_expect(editor.layout(), ["heart_rate"], "the last figure stays")
	for i: int in range(20):
		editor.place(str(OrqwaApp.hud_metrics()[i]["id"]), 99)
	_check(editor.layout().size() == OrqwaApp.hud_max_metrics(), "at most the maximum figures")
	_check(not changes.is_empty(), "changes are reported")
	editor.free()


## A large power figure has the rider's W/kg, % of FTP and zone under it; without an FTP, no
## percentage. The line keeps the widest width it has had, so the HUD does not jump in width.
## A large heart rate has its % of the maximum and zone under it. The word of the zone reads
## white on the ride's block, and the zone's colour lives in the bar the panel draws under the
## figures (24.12, запись Claude 17:35, п. 3: «красное „125 % FTP · Z6“ на сером не читается.
## Слово сделай белым, цвет зоны покажи полоской под мощностью»).
func _power_detail() -> void:
	var hud: HudPanel = HudPanel.new()
	root.add_child(hud)
	hud.show_layout(PackedStringArray(["heart_rate", "speed"]))
	var detail: Label = hud.get("_detail")
	var heart: Dictionary = {"heart_rate_percent_max": 80.0, "heart_rate_zone": 3.0}
	hud.show_values(heart, 3.3, 4)
	var moderate: Color = UiTheme.HEART_RATE_ZONES[2][1]
	_check(detail.visible and detail.text == "80 % max · Z3 Moderate", "heart line: " + detail.text)
	_check(
		detail.get_theme_color("font_color") == UiTheme.RIDE_TEXT,
		"the zone's word reads white on the block"
	)
	_check(_detail_bar(hud) == moderate, "the zone's colour is the stripe under it")
	hud.show_values({"heart_rate_percent_max": null, "heart_rate_zone": 3.0}, 3.3, 4)
	_check(detail.text.is_empty(), "no heart line without a maximum: " + detail.text)
	hud.show_layout(PackedStringArray(["power", "speed"]))
	hud.show_values({"power": 250.0, "power_percent_ftp": 104.2}, 3.3, 4)
	_check(detail.text == "3.3 W/kg · 104 % FTP · Z4 Threshold", "power line: " + detail.text)
	hud.show_values({"power": 250.0, "power_percent_ftp": null}, 3.3, 4)
	_check(detail.text == "3.3 W/kg · Z4 Threshold", "without an FTP: " + detail.text)
	hud.show_values({"power": 620.0, "power_percent_ftp": 258.0}, 8.3, 7)
	var sprint: float = detail.get_combined_minimum_size().x
	hud.show_values({"power": 250.0, "power_percent_ftp": 104.2}, 3.3, 4)
	_check(
		detail.get_combined_minimum_size().x >= sprint,
		"the line keeps its widest width: %s" % detail.get_combined_minimum_size()
	)
	hud.show_layout(PackedStringArray(["speed", "power"]))
	_check(not detail.visible, "no power line under another figure")
	hud.free()


## Each figure under the large one with a zone has a bar in that zone's colour (#432): power
## figures in the power zones' colours, heart-rate figures in the heart-rate zones'; none
## without a zone, e.g. for a rider without an FTP. The large figure has none: its power line
## is coloured already. The editor's example values show theirs.
func _zone_bars() -> void:
	var hud: HudPanel = HudPanel.new()
	root.add_child(hud)
	hud.show_layout(PackedStringArray(["speed", "power", "heart_rate", "cadence", "avg_power"]))
	hud.show_zones({"power": 5, "heart_rate": 2, "cadence": null, "avg_power": 3})
	var vo2max: Color = UiTheme.POWER_ZONES[4][1]
	var tempo: Color = UiTheme.POWER_ZONES[2][1]
	var light: Color = UiTheme.HEART_RATE_ZONES[1][1]
	_check(_zone_bar(hud, "power") == vo2max, "power in its zone's colour")
	_check(_zone_bar(hud, "avg_power") == tempo, "the average in its own")
	_check(_zone_bar(hud, "heart_rate") == light, "heart rate in its zones' colours")
	_check(_zone_bar(hud, "cadence").a == 0.0, "no bar beside a figure without zones")
	hud.show_zones({"power": null, "heart_rate": 2})
	_check(_zone_bar(hud, "power").a == 0.0, "no bar without a zone")
	hud.show_layout(PackedStringArray(["power", "heart_rate"]))
	hud.show_zones({"power": 5, "heart_rate": 2})
	_check(_zone_bar(hud, "power").a == 0.0, "none beside the large figure")
	_check(_zone_bar(hud, "heart_rate") == light, "but under it")
	hud.free()
	var editor: HudEditor = HudEditor.new()
	root.add_child(editor)
	editor.edit(PackedStringArray(["speed", "power", "heart_rate"]), false)
	var preview: HudPanel = editor.find_children("*", "HudPanel", true, false)[0]
	for id: String in ["power", "heart_rate"]:
		_check(_zone_bar(preview, id).a > 0.0, "an example bar for " + id)
	editor.free()


## Calories keeps its short caption and kcal, with unavailable values and method details.
func _calories() -> void:
	var hud: HudPanel = HudPanel.new()
	root.add_child(hud)
	for imperial: bool in [false, true]:
		hud.imperial = imperial
		hud.show_layout(PackedStringArray(["calories", "work"]))
		var metric: Dictionary = hud.catalogue["calories"]
		_check(
			str(metric["caption"]) == "Calories" and str(metric["unit"]) == "kcal",
			"short calorie title and unit"
		)
		hud.show_values({"calories": null}, null, null)
		var values: Dictionary = hud.get("_values")
		var figure: Label = values["calories"]
		_check(figure.text == "--", "no estimate without enough information")
		hud.show_values(
			{"calories": 717.02, "work": 720.0}, null, null, {"calories": "Based on power"}
		)
		_check(figure.text == "717", "calories do not follow distance units")
		var tile: Control = figure.get_parent().get_parent()
		_check(tile.tooltip_text == "Based on power", "method in tooltip, not the title")
		var work: Label = values["work"]
		_check(work.text == "720", "mechanical work remains separate")
	hud.free()
	var editor: HudEditor = HudEditor.new()
	root.add_child(editor)
	editor.edit(PackedStringArray(["power"]), false)
	editor.place("calories", 1)
	_expect(editor.layout(), ["power", "calories"], "calories are selectable per rider")
	editor.free()


## The colour of the stripe under the large figure, the zone's colour of the day's palette
## (24.12, запись Claude 17:35, п. 3).
func _detail_bar(hud: HudPanel) -> Color:
	var rule: Panel = hud.get("_detail_rule")
	if rule == null or not rule.visible:
		return Color.TRANSPARENT
	var box: StyleBoxFlat = rule.get_theme_stylebox("panel") as StyleBoxFlat
	if box == null:
		return Color.TRANSPARENT
	return box.bg_color


## The colour of the bar beside the figure `id`, transparent for none or the large figure.
func _zone_bar(hud: HudPanel, id: String) -> Color:
	var cells: Dictionary = hud.get("_cells")
	if not cells.has(id):
		return Color.TRANSPARENT
	var cell: Control = cells[id]
	var color: Color = cell.get("_zone")
	return color


## VAM is selectable and formats its elevation rate in full view and the overlay (R206).
func _vam() -> void:
	var editor: HudEditor = HudEditor.new()
	root.add_child(editor)
	editor.edit(PackedStringArray(["power"]), false)
	editor.place("vam", 0)
	_expect(editor.layout(), ["vam", "power"], "VAM can be the large figure")
	editor.free()
	for imperial: bool in [false, true]:
		var overlay: OverlayHud = OverlayHud.new()
		root.add_child(overlay)
		overlay.begin(PackedStringArray(["vam", "elevation_gain"]), imperial, {})
		var hud: HudPanel = overlay.get("_hud")
		var metric: Dictionary = hud.catalogue["vam"]
		_check(str(metric["caption"]) == "VAM", "VAM caption from core")
		_check(str(hud.call("_unit", metric)) == ("ft/h" if imperial else "m/h"), "VAM units")
		for value: Variant in [null, 0.0, 1200.0]:
			(
				overlay
				. show_state(
					{
						"metrics": {"vam": value},
						"metric_zones": {},
						"watts_per_kg": null,
						"power_zone": null,
						"heart_rate": null,
						"workout": null,
					}
				)
			)
			var figures: Dictionary = hud.get("_values")
			var figure: Label = figures["vam"]
			var expected: String = "--" if value == null else "0"
			if value == 1200.0:
				expected = "3937" if imperial else "1200"
			_check(figure.text == expected, "VAM preserves unavailable and converts ascent rate")
			var tiles: Dictionary = hud.get("_tiles")
			var tile: Control = tiles["vam"]
			_check(
				tile.tooltip_text == TranslationServer.translate(str(metric["description"])),
				"VAM explains averaging"
			)
		overlay.free()


func _available_chips(editor: HudEditor) -> Array[Node]:
	return editor.get_child(1).get_child(1).get_child(0).get_children()


## Switching layouts keeps both drafts, and Save returns both for the same rider (R207).
func _rider_layouts() -> void:
	var dialog: ProfileDialog = ProfileDialog.new()
	root.add_child(dialog)
	var saved: Array[PackedStringArray] = []
	dialog.profile_confirmed.connect(
		func(
			_id: String, _profile: Dictionary, ride: PackedStringArray, workout: PackedStringArray
		) -> void:
			saved.assign([ride, workout])
	)
	dialog.edit({}, PackedStringArray(["speed"]), PackedStringArray(["power"]))
	dialog._hud.place("distance", 1)
	dialog._hud_choice.select(1)
	dialog._hud_choice.item_selected.emit(1)
	_expect(dialog._hud.layout(), ["power"], "workout draft is independent")
	dialog._hud.place("cadence", 1)
	dialog._hud_choice.select(0)
	dialog._hud_choice.item_selected.emit(0)
	_expect(dialog._hud.layout(), ["speed", "distance"], "ride draft survives switching")
	dialog.confirmed.emit()
	_expect(saved[0], ["speed", "distance"], "Save includes ride HUD")
	_expect(saved[1], ["power", "cadence"], "Save includes workout HUD")
	dialog.hide()
	dialog.edit({}, PackedStringArray(["elapsed"]), PackedStringArray(["heart_rate"]))
	dialog._hud_choice.item_selected.emit(1)
	_expect(dialog._hud.layout(), ["heart_rate"], "reopening replaces both drafts")
	dialog.free()


## Solo sessions and both group-start paths select, edit and overlay the appropriate HUD.
func _session_layouts() -> void:
	var main: Control = MAIN_SCENE.instantiate()
	root.add_child(main)
	var app: OrqwaApp = main.get_node("Orqwa")
	var ride: RideScreen = main.get_node("RideScreen")
	var previous: String = app.profile()["id"]
	var rider: String = app.save_profile("", {"name": "Separate HUD check"})
	app.set_hud_layout(PackedStringArray(["speed", "distance"]), false)
	app.set_hud_layout(PackedStringArray(["power", "cadence"]), true)
	var panel: HudPanel = ride.get("_hud")
	for options: Dictionary in [
		{},
		{"workout": {"kind": "power", "power_w": 200.0}},
		{"workout": {"kind": "zone", "zone": 2}, "on_course": true},
		{"workout": {"kind": "ftp_test"}},
		{"workout": {"kind": "plan", "id": "builtin:sweet-spot-3x10"}},
	]:
		ride.begin(options)
		var workout: bool = options.has("workout")
		_expect(panel._layout, Array(app.hud_layout(workout)), "solo session HUD")
		var on_its_own: bool = workout and not options.get("on_course", false)
		_check(_workout_on_right(ride) == on_its_own, "solo workout placed: %s" % options)
	# Exercise the real group signal, including the transition back from a shared workout.
	for workout: bool in [false, true, false]:
		app.group_started.emit(true, workout)
		await process_frame
		await process_frame
		_expect(panel._layout, Array(app.hud_layout(workout)), "group course HUD")
		_check(not _workout_on_right(ride), "on a course, the workout follows the metrics")
		await _edit_session_hud(ride, app, workout)
	app.group_started.emit(false, true)
	await process_frame
	await process_frame
	_expect(panel._layout, Array(app.hud_layout(true)), "group workout without a course")
	_check(_workout_on_right(ride), "without a course, the workout leads the right column")
	await _edit_session_hud(ride, app, true)
	app.select_profile(previous)
	app.delete_profile(rider)
	main.free()
	await process_frame


## Whether the workout leads the right column (R236 refined); otherwise it must directly follow
## the metrics.
func _workout_on_right(ride: RideScreen) -> bool:
	var workout: Control = ride.get("_workout_panel")
	var metrics: Control = ride.get_node("HudColumn/MetricsPanel")
	if workout.get_parent() == ride.get_node("%RightColumn"):
		return workout.get_index() == 0
	_check(
		(
			workout.get_parent() == metrics.get_parent()
			and workout.get_index() == metrics.get_index() + 1
		),
		"the workout follows the metrics"
	)
	return false


func _edit_session_hud(ride: RideScreen, app: OrqwaApp, workout: bool) -> void:
	var other: PackedStringArray = app.hud_layout(not workout)
	ride.call("_open_settings")
	var window: SettingsWindow = ride.get("_settings_window")
	var sheet: InterfaceSheet = window.get("_interface")
	sheet.call("_open_hud")
	var dialog: AcceptDialog = sheet.get("_hud")
	var editor: HudEditor = sheet.get("_hud_editor")
	if workout:
		sheet.call("_on_hud_choice", 1)
	_expect(editor.layout(), Array(app.hud_layout(workout)), "settings edit the active HUD")
	editor.place("elapsed", 0)
	dialog.get_ok_button().pressed.emit()
	await process_frame
	_expect(app.hud_layout(workout), Array(editor.layout()), "edits are saved on OK")
	_expect(app.hud_layout(not workout), Array(other), "edits leave the other HUD alone")
	window.hide()
	ride.set_overlay(true)
	var overlay: OverlayHud = ride.get("_overlay_hud")
	var panel: HudPanel = overlay.get("_hud")
	_expect(panel._layout, Array(app.hud_layout(workout)), "overlay uses the active HUD")
	ride.set_overlay(false)
	await process_frame


## The rider's available figures scroll with the pointer over a figure or its + button.
func _rider_hud_scrolling() -> void:
	root.size = Vector2i(1024, 640)
	var main: Control = MAIN_SCENE.instantiate()
	root.add_child(main)
	var dialog: ProfileDialog = main.find_children("*", "ProfileDialog", true, false)[0]
	dialog.edit({"id": "r", "name": "Rider"}, PackedStringArray(["power"]))
	var tabs: TabContainer = dialog.find_children("*", "TabContainer", true, false)[0]
	var editor: HudEditor = dialog.get("_hud")
	tabs.current_tab = editor.get_parent().get_index()
	for frame: int in range(6):
		await process_frame
	var scroll: ScrollContainer = editor.get_child(1).get_child(1)
	var chip: Control = _available_chips(editor)[0]
	for control: Control in [chip, chip.get_child(0).get_child(1)]:
		scroll.scroll_vertical = 0
		await process_frame
		await process_frame
		var point: Vector2 = control.get_global_rect().get_center()
		_pointer_scroll(dialog, point, false)
		_check(
			scroll.scroll_vertical > 0,
			"wheel over an available HUD %s scrolls" % control.get_class()
		)
		scroll.scroll_vertical = 0
		_pointer_scroll(dialog, point, true)
		_check(
			scroll.scroll_vertical > 0,
			"trackpad gesture over an available HUD %s scrolls" % control.get_class()
		)
	var fixed_point: Vector2 = scroll.get_global_rect().position + Vector2(80, 60)
	for step: int in range(60):
		_pointer_scroll(dialog, fixed_point, false)
		await process_frame
	var last: Control = _available_chips(editor).back()
	_check(
		scroll.get_global_rect().encloses(last.get_global_rect()),
		"mouse wheel reaches the last available figure"
	)
	var add: Button = last.get_child(0).get_child(1)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = Vector2(dialog.position) + add.get_global_rect().get_center()
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.position = motion.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	click = click.duplicate()
	click.pressed = false
	click.button_mask = 0
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	_check(editor.layout().size() == 2, "a figure reached by scrolling can be added with +")
	main.free()


func _pointer_scroll(dialog: Window, point: Vector2, pan_gesture: bool) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	dialog.push_input(motion)
	if pan_gesture:
		var pan: InputEventPanGesture = InputEventPanGesture.new()
		pan.position = point
		pan.delta = Vector2(0, 3)
		dialog.push_input(pan)
	else:
		var wheel: InputEventMouseButton = InputEventMouseButton.new()
		wheel.position = point
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		dialog.push_input(wheel)
		wheel = wheel.duplicate()
		wheel.pressed = false
		dialog.push_input(wheel)


## The count of rides in the rider's language: «1 заезд, 2 заезда, 5 заездов», "1 ride, 2 rides"
## (MENYU.md, этап 1, п. 8).
func _declensions() -> void:
	_check(Units.rides(1) == "1 ride" and Units.rides(2) == "2 rides", "the count in English")
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(Units.rides(1) == "1 заезд", "one: %s" % Units.rides(1))
	_check(Units.rides(2) == "2 заезда", "two: %s" % Units.rides(2))
	_check(Units.rides(5) == "5 заездов", "five: %s" % Units.rides(5))
	_check(Units.rides(11) == "11 заездов" and Units.rides(21) == "21 заезд", "eleven, twenty-one")
	TranslationServer.set_locale(locale)


func _expect(actual: PackedStringArray, expected: Array, what: String) -> void:
	_check(actual == PackedStringArray(expected), "%s: %s" % [what, actual])


func _check(condition: bool, what: String) -> void:
	if not condition:
		push_error("HUD SMOKE TEST FAILED: " + what)
		_failed = true


## The minimap draws its map once and only moves and turns it as the rider goes: a city's
## thousands of lines drawn anew every frame held whole courses to ten frames a second. "+" and
## "−" zoom it (решение от 29.12): each step draws the map again at its own scale; every point of
## the map still lies where the view puts it, at the nearest view and over the whole route.
func _minimap() -> void:
	var map: Minimap = Minimap.new()
	map.size = Vector2(300, 300)
	root.add_child(map)
	var line: Dictionary = {
		"points": PackedVector2Array([Vector2(-200, 50), Vector2(300, 400)]),
		"width": 2.0,
		"color": Color.WHITE,
	}
	var no_area: Dictionary = {"vertices": PackedVector2Array(), "colors": PackedColorArray()}
	map.set_map({"background": Color.BLACK, "land": no_area, "lines": [line], "corridor": no_area})
	map.set_track(PackedVector2Array([Vector2.ZERO, Vector2(800, 600), Vector2(1500, -200)]))
	var layer: Node2D = map.get("_map")
	var drawn: Array[int] = [0]
	layer.draw.connect(func() -> void: drawn[0] += 1)
	await process_frame
	var first: int = drawn[0]
	_check(first > 0, "the map is drawn")
	for step: int in range(5):
		map.set_rider(Vector2(step * 40.0, step * 25.0), step * 0.4)
		await process_frame
	_check(drawn[0] == first, "riding moves and turns the map without drawing it again")
	_check(_map_where_viewed(map), "at the ride's zoom, the map lies where the view puts it")
	var zoom_in: Button = map.get("_zoom_in")
	var zoom_out: Button = map.get("_zoom_out")
	_check(zoom_in.icon != null and zoom_out.icon != null, "a + and a − on the map")
	_check(not zoom_out.disabled and not zoom_in.disabled, "both work from the ride's zoom")
	var steps: int = Minimap.ZOOMS.size() - Minimap.DEFAULT_ZOOM
	for i: int in range(steps):
		map.call("zoom_out")
		await process_frame
		_check(drawn[0] == first + i + 1, "zooming out draws the map again, at its new scale")
		_check(_map_where_viewed(map), "zoomed out, the map lies where the view puts it")
	_check(map.whole() and is_equal_approx(map.ahead_m(), -1.0), "at the end: the whole route")
	_check(zoom_out.disabled and not zoom_in.disabled, "the − stops at the whole route")
	_check(_map_where_viewed(map), "over the whole route, the map lies where the view puts it")
	map.call("zoom_out")
	await process_frame
	_check(drawn[0] == first + steps, "a − at the whole route draws nothing again")
	var closest: int = Minimap.ZOOMS.size() - 1
	for i: int in range(steps + closest):
		map.call("zoom_in")
		await process_frame
	_check(not map.whole() and is_equal_approx(map.ahead_m(), Minimap.ZOOMS[0]), "the nearest view")
	_check(zoom_in.disabled and not zoom_out.disabled, "the + stops at the nearest view")
	_check(_map_where_viewed(map), "at the nearest view, the map lies where the view puts it")
	map.free()


## The row at the top centre of the ride's screen (раздел В): its figures, their units in the
## rider's language and digits, and the strip of the way gone under them.
func _top_line() -> void:
	var line: RideTopLine = RideTopLine.new()
	root.add_child(line)
	var metrics: Dictionary = {
		"speed": 31.4,
		"distance": 12.4,
		"elevation_gain": 284.0,
		"elapsed": 1543.0,
		"remaining": 7.0,
		"time_remaining": 1351.0,
	}
	line.show_values(metrics, 12400.0, 7000.0)
	_check(
		line._figures["speed"].text == "31.4", "the row's speed: %s" % line._figures["speed"].text
	)
	_check(
		line._units["speed"].text == "km/h", "the row's speed unit: %s" % line._units["speed"].text
	)
	_check(
		line._figures["distance"].text == "12.4",
		"the row's distance: %s" % line._figures["distance"].text
	)
	_check(
		line._units["distance"].text == "km",
		"the row's distance unit: %s" % line._units["distance"].text
	)
	_check(
		line._figures["elevation_gain"].text == "284",
		"the row's climb: %s" % line._figures["elevation_gain"].text
	)
	_check(line._units["elevation_gain"].text == "m", "the row's climb unit")
	_check(
		line._figures["elapsed"].text == "25:43",
		"the row's time: %s" % line._figures["elapsed"].text
	)
	_check(
		absf(float(line._strip.value) - 12400.0 / 19400.0) < 0.002,
		"the strip of the way gone: %.3f" % line._strip.value
	)
	_check("7.0 km" in line._left.text, "what is left of the way: %s" % line._left.text)
	line.imperial = true
	_check(line._units["speed"].text == "mph", "the row in miles: %s" % line._units["speed"].text)
	_check(
		line._figures["distance"].text == "7.7",
		"the distance in miles: %s" % line._figures["distance"].text
	)
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	line.imperial = false
	_check(
		line._units["speed"].text == "км/ч", "the row in Russian: %s" % line._units["speed"].text
	)
	_check(
		line._figures["distance"].text == "12,4",
		"the Russian comma: %s" % line._figures["distance"].text
	)
	_check(line._units["distance"].text == "км", "the Russian distance unit")
	TranslationServer.set_locale(locale)
	line.free()


## The block at the left leaves out the figures the row at the top centre shows on a course, and
## draws them all again without a route; the saved layout is untouched (запись Claude 26.12,
## 19:10, п. 2: «цифры двоятся»).
func _top_line_duplicates() -> void:
	var nine: PackedStringArray = PackedStringArray(
		[
			"power",
			"speed",
			"grade",
			"heart_rate",
			"cadence",
			"distance",
			"elapsed",
			"calories",
			"heart_rate_zone",
		]
	)
	var hud: HudPanel = HudPanel.new()
	root.add_child(hud)
	hud.show_layout(nine, true)
	var on_course: Array = hud._tiles.keys()
	_check(
		on_course == ["power", "grade", "heart_rate", "cadence", "calories", "heart_rate_zone"],
		"on a course the block keeps the power and five figures: %s" % [on_course]
	)
	for id: String in RideTopLine.FIGURES:
		_check(not id in on_course, "the row shows %s, the block does not draw it" % id)
	hud.show_layout(nine, false)
	var all_nine: Array = hud._tiles.keys()
	_check(
		(
			all_nine
			== [
				"power",
				"speed",
				"grade",
				"heart_rate",
				"cadence",
				"distance",
				"elapsed",
				"calories",
				"heart_rate_zone",
			]
		),
		"without a route the block draws all nine: %s" % [all_nine]
	)
	# A layout that begins with one of the four gives the large place to the next figure.
	hud.show_layout(PackedStringArray(["speed", "power", "cadence"]), true)
	var next_main: Array = hud._tiles.keys()
	_check(
		next_main == ["power", "cadence"],
		(
			"the next figure becomes the large one, and the top row's is not drawn twice: %s"
			% [next_main]
		)
	)
	hud.free()


## The wind rose (VETER-I-SINHRONIZACIYA.md, 24.12): the arrow by the wind and the course, the
## word, the eight points and their 22.5° bounds; a calm, no forecast, the rider's «no wind».
func _wind_rose() -> void:
	var rose: WindRose = WindRose.new()
	root.add_child(rose)
	rose.show_state({"asked": true, "known": true, "speed_ms": 3.4, "from_deg": 0.0}, 0.0, 1.0)
	_check(rose.visible, "the rose shows with the rider's choice and a forecast")
	var face: Control = rose.get("_face")
	_check(
		face.size_flags_horizontal == Control.SIZE_SHRINK_CENTER,
		"the rose's face stands centred, not stretched by the column"
	)
	_check(
		(
			is_equal_approx(WindRose.radius_for(Vector2(300.0, 104.0)), 50.0)
			and is_equal_approx(WindRose.radius_for(Vector2(104.0, 104.0)), 50.0)
		),
		"the circle keeps to the shorter side of its box"
	)
	# A round dial of its own, not the ride's rectangular plate (решение от 29.12).
	var dial: StyleBoxFlat = rose.get_theme_stylebox("panel") as StyleBoxFlat
	_check(
		(
			rose.custom_minimum_size == Vector2(WindRose.DIAMETER, WindRose.DIAMETER)
			and rose.size_flags_horizontal == Control.SIZE_SHRINK_END
			and dial != null
			and dial.corner_radius_top_left >= int(WindRose.DIAMETER / 2.0)
			and dial.corner_radius_bottom_right >= int(WindRose.DIAMETER / 2.0)
		),
		"the wind is a round dial of its own, not the ride's rectangular plate"
	)
	_check(rose.arrow().is_equal_approx(Vector2(0, 1)), "north wind riding north: the arrow down")
	_check(rose.point_name(0.0) == "N", "the wind comes from the north: %s" % rose.point_name(0.0))
	_check(rose.kind_text() == tr("Headwind"), "a head wind: %s" % rose.kind_text())
	_check(rose.figures_text() == "3.4 m/s N", "the figures: %s" % rose.figures_text())
	_check(rose.wind_color() == WindRose.AGAINST, "a head wind's arrow is orange")
	rose.show_state({"asked": true, "known": true, "speed_ms": 3.4, "from_deg": 0.0}, PI / 2.0, 1.0)
	_check(
		rose.arrow().is_equal_approx(Vector2(1, 0)), "riding east, a north wind: the arrow right"
	)
	_check(rose.kind_text() == tr("Crosswind"), "a side wind: %s" % rose.kind_text())
	rose.show_state({"asked": true, "known": true, "speed_ms": 3.4, "from_deg": 180.0}, 0.0, 1.0)
	_check(rose.arrow().is_equal_approx(Vector2(0, -1)), "a south wind riding north: the arrow up")
	_check(rose.kind_text() == tr("Tailwind"), "a tail wind: %s" % rose.kind_text())
	_check(rose.wind_color() == WindRose.BEHIND, "a tail wind's arrow is green")
	_check(
		WindRose.point_index(22.4) == 0 and WindRose.point_index(22.5) == 1,
		"the north-east bound lies at 22.5°"
	)
	_check(
		WindRose.point_index(337.4) == 7 and WindRose.point_index(337.5) == 0,
		"the north bound lies at 337.5°"
	)
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(
		WindRose.point_name(315.0) == "СЗ", "the Russian letters: %s" % WindRose.point_name(315.0)
	)
	_check(rose.kind_text() == tr("Tailwind"), "the Russian word: %s" % rose.kind_text())
	TranslationServer.set_locale(locale)
	rose.show_state({"asked": true, "known": true, "speed_ms": 0.2, "from_deg": 90.0}, 0.0, 1.0)
	_check(rose.kind_text() == tr("Calm"), "a calm: %s" % rose.kind_text())
	_check(rose.figures_text() == "", "no figures in a calm")
	rose.show_state({"asked": true, "known": false, "failed": true}, 0.0, 1.0)
	_check(rose.kind_text() == tr("No forecast"), "no forecast: %s" % rose.kind_text())
	_check(rose.figures_text() == "", "no figures without a forecast")
	rose.show_state({"asked": false}, 0.0, 1.0)
	_check(not rose.visible, "the rider's «no wind»: no rose at all")
	rose.free()


## The card of the ghost a rider races (раздел В): a ride of their own is named by the day the
## app wrote into its file; a ride with no day is a rival, never the stem of a file.
func _ghost_card() -> void:
	var column: Control = Control.new()
	root.add_child(column)
	var card: RideGhost = RideGhost.new()
	card.build(column)
	var map: Minimap = Minimap.new()
	var profile: ElevationProfile = ElevationProfile.new()
	root.add_child(map)
	root.add_child(profile)
	_check(
		profile.outline_color() == ElevationProfile.OUTLINE_DARK,
		"on a light card the profile draws a dark outline"
	)
	profile.shows_progress = true
	_check(
		profile.outline_color() == ElevationProfile.OUTLINE,
		"on the ride's dark plate the outline stays white"
	)
	profile.shows_progress = false
	var base: Dictionary = {"x": 10.0, "y": 20.0, "distance_m": 1200.0, "gap_s": 42.0}
	var own: Dictionary = base.duplicate()
	own["name"] = "orqwa-20261224-143056"
	own["from_ride"] = true
	own["ride_day"] = "24.12.2026"
	card.show_ghost(own, map, profile)
	_check("24.12.2026" in card._name.text, "the past ride shows its day: %s" % card._name.text)
	var imported: Dictionary = base.duplicate()
	imported["name"] = "ACTIVITY_1234567890"
	imported["from_ride"] = true
	imported["ride_day"] = null
	card.show_ghost(imported, map, profile)
	_check(card._name.text == tr("Rival"), "a ride without a day is a rival: %s" % card._name.text)
	_check(not "1234567890" in card._name.text, "the stem of a file is not a word to show")
	var pacer: Dictionary = base.duplicate()
	pacer["name"] = "Pacer 250 W"
	pacer["from_ride"] = false
	pacer["ride_day"] = null
	card.show_ghost(pacer, map, profile)
	_check("PACER 250 W" in card._name.text, "a pacer keeps its name: %s" % card._name.text)
	card.hide_card()
	map.free()
	profile.free()
	column.free()


## During a ride the profile shows the road the map shows (решение от 29.12): as far ahead as the
## map's zoom reaches, a few seconds back, and cut at the route's own ends.
func _profile_window() -> void:
	var map: Minimap = Minimap.new()
	map.size = Vector2(270, 290)
	root.add_child(map)
	map.set_track(PackedVector2Array([Vector2.ZERO, Vector2(800, 600)]))
	var profile: ElevationProfile = ElevationProfile.new()
	profile.size = Vector2(240, 60)
	root.add_child(profile)
	profile.shows_progress = true
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(101):
		points.append(Vector2(float(i) * 10.0, 200.0 + sin(float(i) * 0.3) * 20.0))
	profile.set_profile(points)
	profile.set_ride_window(100.0, 20.0)
	profile.set_rider_distance(500.0)
	var from_m: float = profile.get("_view_from")
	var to_m: float = profile.get("_view_to")
	_check(
		is_equal_approx(from_m, 480.0) and is_equal_approx(to_m, 600.0),
		"a hundred metres ahead, twenty back: %s..%s" % [from_m, to_m]
	)
	var from_at: Vector2 = profile.call("_to_screen", Vector2(from_m, 0.0))
	var to_at: Vector2 = profile.call("_to_screen", Vector2(to_m, 0.0))
	_check(
		is_equal_approx(from_at.x, 0.0) and is_equal_approx(to_at.x, 240.0),
		"the shown stretch fills the graph: %s..%s" % [from_at.x, to_at.x]
	)
	var rider: Vector2 = profile.call("_to_screen", Vector2(500.0, 0.0))
	_check(is_equal_approx(rider.x, 40.0), "the rider stands a sixth in: %s" % rider.x)
	profile.set_ride_window(40.0, 10.0)
	profile.set_rider_distance(500.0)
	var near_from: float = profile.get("_view_from")
	var near_to: float = profile.get("_view_to")
	_check(
		is_equal_approx(near_from, 490.0) and is_equal_approx(near_to, 540.0),
		"a nearer zoom: forty metres ahead, ten back: %s..%s" % [near_from, near_to]
	)
	var high: float = profile.get("_max_elevation")
	var low: float = profile.get("_min_elevation")
	var narrow: float = high - low
	_check(
		narrow >= ElevationProfile.MIN_WINDOW_RANGE_M - 0.001,
		"a short stretch keeps a range of its own: %s" % narrow
	)
	profile.set_ride_window(100.0, 20.0)
	profile.set_rider_distance(0.0)
	var shown: Vector2 = _shown(profile)
	_check(
		is_equal_approx(shown.x, 0.0) and is_equal_approx(shown.y, 100.0),
		"at the start: ahead only"
	)
	profile.set_rider_distance(1000.0)
	shown = _shown(profile)
	_check(is_equal_approx(shown.y, 1000.0), "at the finish: the road's end")
	# The whole route: a map zoomed out to it, or a course's page, which shows no progress.
	profile.set_ride_window(-1.0, 0.0)
	profile.set_rider_distance(500.0)
	shown = _shown(profile)
	_check(is_equal_approx(shown.x, 0.0) and is_equal_approx(shown.y, 1000.0), "the whole route")
	profile.set_ride_window(100.0, 20.0)
	profile.shows_progress = false
	profile.set_rider_distance(500.0)
	shown = _shown(profile)
	_check(
		is_equal_approx(shown.x, 0.0) and is_equal_approx(shown.y, 1000.0),
		"a course's page shows the whole route"
	)
	# The profile follows the map's zoom: 400 m ahead from the ride's own zoom, the whole route
	# once the map is zoomed out to it.
	profile.shows_progress = true
	profile.follow_map(map)
	profile.set_rider_distance(500.0)
	var ahead_m: float = profile.get("_ahead_m")
	_check(is_equal_approx(ahead_m, 400.0), "the ride's zoom: four hundred metres ahead")
	map.call("zoom_out")
	profile.set_rider_distance(500.0)
	ahead_m = profile.get("_ahead_m")
	_check(is_equal_approx(ahead_m, 800.0), "a wider zoom: more road ahead")
	while not map.whole():
		map.call("zoom_out")
	profile.set_rider_distance(500.0)
	shown = _shown(profile)
	_check(
		is_equal_approx(shown.x, 0.0) and is_equal_approx(shown.y, 1000.0),
		"the whole route in the map: the whole route in the profile"
	)
	map.free()
	profile.free()


## The stretch of road the profile shows now: `_view_from`..`_view_to`.
func _shown(profile: ElevationProfile) -> Vector2:
	var from_m: float = profile.get("_view_from")
	var to_m: float = profile.get("_view_to")
	return Vector2(from_m, to_m)


## Whether the minimap's drawn map, placed by its layer, matches its view, and the layer only
## moves and turns it (so lines keep their widths in pixels).
func _map_where_viewed(map: Minimap) -> bool:
	var layer: Node2D = map.get("_map")
	var drawn_at: Transform2D = map.get("_map_scale")
	var view: Transform2D = map.call("_view")
	for point: Vector2 in [Vector2(-200, 50), Vector2(300, 400), Vector2(1500, -200)]:
		if (layer.transform * (drawn_at * point)).distance_to(view * point) > 0.01:
			return false
	return is_equal_approx(absf(layer.transform.determinant()), 1.0)
