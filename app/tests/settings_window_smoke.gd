extends SceneTree
## Headless checks of the settings window of four sheets (R345): the language applies as it is
## chosen, the units and the screen follow the app, the rider's sheet writes its own fields over
## the profile and leaves the rest alone, the shifting's teeth appear only for virtual gears, the
## connection sheet pairs what a scan lists and reports how each device is doing, the workouts
## sheet hosts the start page's tab and gives it back, and the effort line of a plan's chart
## moves the watts of every step.
## Every sheet is asked to show what it holds: the page, its cards and its controls must each
## keep a room of their own on the screen, so a sheet that draws nothing fails here - the window
## paints its frame, its tabs and the paper of its panel by itself, and existed checks that only
## asked whether a node stands in the tree and what its text is stayed green over an empty screen.
## Run: godot --headless --path app -s res://tests/settings_window_smoke.gd

const MAIN_SCENE: String = "res://scenes/main.tscn"
## The smallest window the layouts are made for (R94), in interface units.
const SMALL: Vector2i = Vector2i(1024, 640)
## The fewest controls a sheet must draw in room, by the sheet's number, for it to read as the
## sheet it is: the program's fields, the rider's figures, the five slots and their scan, the
## workouts the window borrows from the page.
const SHOWN_FLOOR: Array[int] = [12, 12, 8, 3]

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en")
	root.size = Vector2i(1600, 900)
	var main: Control = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var start: StartPage = main.get_node("StartPage")
	var orqwa: OrqwaApp = main.get_node("Orqwa")
	var before: Dictionary = orqwa.profile()
	var window: SettingsWindow = start.get("_settings")
	await _header(start, window)
	await _program(window, orqwa)
	await _rider(window, orqwa, before)
	await _connection(window)
	await _workouts(window, start)
	await _small(window)
	_restore(orqwa, before)
	window.hide()
	main.free()
	if not _failed:
		print("SETTINGS WINDOW SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## The header keeps the cog last (R83) and adds the way to the devices (R345).
func _header(start: StartPage, window: SettingsWindow) -> void:
	var header: HBoxContainer = start.get_node("%Header")
	var cog: Button = start.get("_settings_button")
	var connection: Button = start.get("_connection_button")
	_check(cog.get_index() == header.get_child_count() - 1, "the cog ends the header's row")
	_check(
		connection.get_index() == cog.get_index() - 2,
		(
			"the connection button sits before the way out: %d of %d"
			% [connection.get_index(), cog.get_index()]
		)
	)
	_check(connection.text == "Connection", "it is named for what it opens: %s" % connection.text)
	connection.pressed.emit()
	await process_frame
	var tabs: TabContainer = window.get("_tabs")
	_check(tabs.current_tab == SettingsWindow.Sheet.CONNECTION, "it opens the devices' sheet")
	window.hide()
	await process_frame


## The program sheet: the language changes the interface at once, the units and the screen follow
## the app, and the sound keeps what the rider sets.
func _program(window: SettingsWindow, orqwa: OrqwaApp) -> void:
	window.open()
	await _settle()
	_room(window, SettingsWindow.Sheet.PROGRAM)
	var sheet: ProgramSheet = window.get("_program")
	var language: OptionButton = sheet.get("_language")
	_check(language.get_item_text(0) == "System language", "the system's own language first")
	var units: Segments = sheet.get("_units")
	_check(units.selected() == 0, "metric by default")
	language.select(2)
	language.item_selected.emit(2)
	await process_frame
	_check(TranslationServer.get_locale() == "de", "German applies without a restart")
	# The profile's words are read into typed words: `get()` hands over a `Variant`, and a
	# comparison with a `Variant` is no answer for `_check()`.
	var kept_language: String = orqwa.profile().get("language", "")
	_check(kept_language == "de", "and is kept for the rider")
	language.select(1)
	language.item_selected.emit(1)
	await process_frame
	_check(TranslationServer.get_locale() == "en", "and back to English")
	var segments: Segments = sheet.get("_units")
	segments.select(1)
	segments.chosen.emit(1)
	var kept_units: String = orqwa.profile().get("units", "")
	_check(kept_units == "imperial", "the units follow the segments")
	segments.select(0)
	segments.chosen.emit(0)
	var quality: OptionButton = sheet.get("_quality")
	_check(quality.item_count == 4, "four presets: %d" % quality.item_count)
	quality.select(2)
	quality.item_selected.emit(2)
	_check(orqwa.graphics_quality() == "high", "the preset is kept for this computer")
	_check(
		not _shows(sheet, "Benchmark graphics") and not _shows(sheet, "Details"),
		"the benchmark and the details stay out of the window (R345)"
	)
	var resolution: OptionButton = sheet.get("_resolution")
	_check(resolution.item_count > 0, "the window sizes to offer: %d" % resolution.item_count)
	resolution.select(2)
	resolution.item_selected.emit(2)
	var wanted: Dictionary = orqwa.window_size()
	var width: int = wanted.get("width", 0)
	var height: int = wanted.get("height", 0)
	_check(
		width == 1920 and height == 1080, "the screen size is kept for this computer: %s" % [wanted]
	)
	orqwa.set_window_size(0.0, 0.0)
	var cleared: Dictionary = orqwa.window_size()
	var cleared_width: int = cleared.get("width", 0)
	_check(cleared_width == 0, "and can be given back to the system: %s" % [cleared])
	var fullscreen: CheckBox = sheet.get("_fullscreen")
	orqwa.set_fullscreen(false)
	fullscreen.button_pressed = true
	_check(orqwa.fullscreen(), "the box fills the screen, also next time")
	fullscreen.button_pressed = false
	_check(not orqwa.fullscreen(), "and puts the window back")
	var video: CheckBox = sheet.get("_video_sound")
	_check(
		video.button_pressed == orqwa.video_sound_default(), "the video's sound shows its setting"
	)
	video.button_pressed = not video.button_pressed
	_check(orqwa.video_sound_default() == video.button_pressed, "and keeps the change")
	orqwa.set_video_sound_default(true)
	var chime: CheckBox = sheet.get("_chime")
	chime.button_pressed = false
	_check(not orqwa.sounds(), "the chime follows the box")
	chime.button_pressed = true
	_check(orqwa.sounds(), "and can come back")
	var wind: HSlider = sheet.get("_wind")
	var bike: HSlider = sheet.get("_bike")
	var voices: HSlider = sheet.get("_voices")
	wind.value = 40.0
	bike.value = 30.0
	voices.value = 20.0
	var volumes: Dictionary = orqwa.default_ride_volumes()
	var kept_wind: float = volumes.get("wind", -1.0)
	var kept_bike: float = volumes.get("bike", -1.0)
	var kept_voices: float = volumes.get("voices", -1.0)
	_check(
		kept_wind == 40.0 and kept_bike == 30.0 and kept_voices == 20.0,
		"the three volumes are kept for every ride: %s" % [volumes]
	)
	_check(_shows(sheet, "Play the chime"), "the chime can be heard before it rides")
	sheet.refresh()
	_check(wind.value == 40.0, "the sliders show what the app kept")


## The rider's sheet: its fields, and the profile it writes.
func _rider(window: SettingsWindow, orqwa: OrqwaApp, before: Dictionary) -> void:
	window.open(SettingsWindow.Sheet.RIDER)
	await _settle()
	_room(window, SettingsWindow.Sheet.RIDER)
	var sheet: RiderSheet = window.get("_rider")
	var name_edit: LineEdit = sheet.get("_name")
	var height: SpinBox = sheet.get("_height")
	var ftp: SpinBox = sheet.get("_ftp")
	var shifting: Segments = sheet.get("_drivetrain")
	var chainring: SpinBox = sheet.get("_chainring")
	var cog: SpinBox = sheet.get("_cog")
	var teeth: Array = sheet.get("_teeth")
	var written: String = before.get("name", "")
	_check(name_edit.text == written, "the rider's name stands in the field")
	var height_cm: float = before.get("height_cm", 0.0)
	_check(height.value == height_cm, "the height shows in cm")
	var captions: PackedStringArray = shifting.labels()
	_check(
		captions == PackedStringArray(["Cassette", "Virtual"]),
		"the shifting says which way is which: %s" % [captions]
	)
	_check(not sheet.save(), "nothing changed, so OK writes nothing")
	name_edit.text = "Test rider"
	height.value = 183.0
	ftp.value = 211.0
	var drivetrain: String = before.get("drivetrain", "")
	var cassette: bool = drivetrain == "cassette"
	shifting.select(1)
	shifting.chosen.emit(1)
	# The box of the teeth is a Control of its own word: `get_parent()` answers a `Node`, and
	# `visible` is asked of a Control, not of a `Node` (the project reads that as an error).
	var teeth_box: Control = _row_of(chainring, teeth)
	_check(
		teeth.has(teeth_box) and teeth_box.visible,
		"virtual gears ask for the teeth of the drivetrain (R9)"
	)
	shifting.select(0 if cassette else 1)
	shifting.chosen.emit(0 if cassette else 1)
	var cog_box: Control = _row_of(cog, teeth)
	_check(not cog_box.visible, "a cassette has no teeth for the rider to set")
	_check(sheet.save(), "OK writes what the sheet shows")
	var saved: Dictionary = orqwa.profile()
	var saved_name: String = saved.get("name", "")
	_check(saved_name == "Test rider", "the name is kept")
	var kept_height: int = saved.get("height_cm", 0)
	_check(kept_height == 183, "the height is kept (the new field)")
	var kept_ftp: float = saved.get("ftp_w", 0.0)
	_check(absf(kept_ftp - 211.0) < 0.01, "FTP is kept")
	var kept_surface: String = saved.get("surface", "")
	var kept_avatar: String = saved.get("avatar", "")
	var kept_voice: String = saved.get("voice", "")
	var own_surface: String = before.get("surface", "")
	var own_avatar: String = before.get("avatar", "")
	var own_voice: String = before.get("voice", "")
	_check(
		kept_surface == own_surface and kept_avatar == own_avatar and kept_voice == own_voice,
		"the fields kept out of the window go back unchanged"
	)
	var kept_difficulty: int = saved.get("default_difficulty_pct", 0)
	var own_difficulty: int = before.get("default_difficulty_pct", 0)
	_check(
		kept_difficulty == own_difficulty,
		"the trainer difficulty is not the rider sheet's to change"
	)
	_check(not sheet.save(), "and after a save the sheet has nothing to write")


## The connection sheet: five slots, and what a scan lists lands in the slot it belongs to.
func _connection(window: SettingsWindow) -> void:
	window.open(SettingsWindow.Sheet.CONNECTION)
	await _settle()
	_room(window, SettingsWindow.Sheet.CONNECTION)
	var sheet: ConnectionSheet = window.get("_connection")
	var options: Dictionary = sheet.get("_options")
	_check(options.size() == 5, "five device slots: %d" % options.size())
	for role: String in ConnectionSheet.ROLES:
		_check(options.has(role), "the slot %s" % role)
	_check(
		not _shows(sheet, "Fake trainer (200 W, for testing)"),
		"the fake trainer stays out of the window (R345)"
	)
	_check(not _shows(sheet, "Shift from a phone or tablet"), "the phone remote stays out of it")
	_check(sheet.state_of(ConnectionSheet.TRAINER) == "", "nothing chosen, so no state")
	var trainer: OptionButton = options[ConnectionSheet.TRAINER]
	_check(trainer.get_item_text(0) == "No trainer", "the slot starts with no trainer")
	# What a scan finds (R107) arrives by the core's signal, as it does when a rider pairs.
	(
		sheet
		. call(
			"_on_devices_found",
			[
				{
					"index": 3,
					"name": "KICKR CORE",
					"kind": "trainer",
					"rssi": -60,
					"remembered": true
				},
				{
					"index": 4,
					"name": "TICKR X",
					"kind": "heart_rate",
					"rssi": -70,
					"remembered": false
				},
			]
		)
	)
	await process_frame
	var note: Label = sheet.get("_scan_note")
	_check(note.text == "Found 2 device(s)", "the scan tells what it found: %s" % note.text)
	_check(_listed(trainer, "KICKR CORE"), "the trainer's slot lists what the scan found")
	_check(trainer.selected > 0, "a device used last is the slot's choice (R41)")
	var heart: OptionButton = options[ConnectionSheet.HEART_RATE]
	_check(_listed(heart, "TICKR X"), "and the strap in its own slot")
	_check(
		sheet.state_of(ConnectionSheet.TRAINER) in ["connecting", "connected", "failed"],
		"the slot says how the device is doing: %s" % sheet.state_of(ConnectionSheet.TRAINER)
	)
	# A trainer the app cannot reach (headless has no Bluetooth) is a ride that cannot start (R41).
	_check(not sheet.connect_selected(), "a trainer that cannot be connected refuses the ride")
	var slot: OptionButton = options[ConnectionSheet.TRAINER]
	slot.select(0)
	slot.item_selected.emit(0)
	_check(
		sheet.state_of(ConnectionSheet.TRAINER) == "",
		"and no trainer in the slot says nothing: %s" % sheet.state_of(ConnectionSheet.TRAINER)
	)


## The workouts sheet hosts the start page's tab and lists the plan's steps, folded by default.
func _workouts(window: SettingsWindow, start: StartPage) -> void:
	var workouts: WorkoutsTab = start.get("_workouts")
	# The window built alone in this check is left WITHOUT the start page's tab on purpose: the
	# app hands the tab over only where the start page builds the window (`start_page.gd:80`),
	# and the sheet's own list - the fold and the plan's steps - is what this suite measures
	# (R345, R346). Handing the tab over here turns the sheet into the borrowed page and the
	# fold's checks then measure a page that has no fold of its own; the borrowed state is asked
	# in `settings_smoke` and in the app's own wiring. The room of sheet 3 keeps the window's
	# client area for the same reason (24.12, запись Claude 13:32, п. 5).
	_check(
		workouts.get_parent() != _host_of(window, "_workouts"),
		"the tab is the page's own by default"
	)
	window.open(SettingsWindow.Sheet.WORKOUTS)
	await process_frame
	await _settle()
	_room(window, SettingsWindow.Sheet.WORKOUTS)
	_check(
		workouts.get_parent() == _host_of(window, "_workouts"),
		"the sheet hosts the workouts of the start page"
	)
	var sheet: WorkoutsSheet = window.get("_workouts")
	var fold: Button = sheet.get("_fold")
	var steps: VBoxContainer = sheet.get("_steps")
	_check(fold.text.begins_with("Steps ("), "the steps are counted in the fold: %s" % fold.text)
	_check(not steps.visible, "the steps are folded away until the rider asks (R345)")
	fold.pressed.emit()
	_check(steps.get_child_count() > 0, "the steps of the plan stand under the fold")
	var first: Control = steps.get_child(0)
	_check(first.get_child_count() == 4, "a step row names it, its watts and its length")
	# The effort line: every step's watts follow it (R345).
	var chart: WorkoutEffortChart = workouts.get("_plan_chart")
	_check(chart.effort() == 1.0, "the plan asks what the plan says at first")
	var plain: Dictionary = workouts.workout()["plan"]
	var plain_watts: Array = []
	for step: Dictionary in plain.get("steps", []):
		plain_watts.append(step["from_w"])
	chart.set_effort(1.2)
	chart.effort_changed.emit(1.2)
	var scaled: Dictionary = workouts.workout()["plan"]
	var raised: bool = true
	# The steps of the scaled plan are read into a word of their own: `size()` of a `Variant` is a
	# method of a Variant, and the project's settings name that a parse error (22.12).
	var scaled_steps: Array = scaled.get("steps", [])
	for index: int in range(scaled_steps.size()):
		var step: Dictionary = scaled["steps"][index]
		if step["from_w"] != null:
			var base: Variant = plain_watts[index]
			var shown_watts: float = step["from_w"]
			# The plan's own words are called `plain` above; this is one step's watts of it, and
			# the two names must not meet in one scope (4.7 answers «already declared» and the
			# whole check then fails to load).
			var plain_watt: float = base
			if base != null and absf(shown_watts - plain_watt * 1.2) > 0.51:
				raised = false
	_check(raised, "the effort moves every step's watts by the same share")
	# The script cannot hide the window's own way of giving the tab back: the page asks first.
	window.release()
	window.hide()
	await process_frame
	_check(
		workouts.get_parent() == _host_of(start, "_tabs"),
		"the sheet gives the tab back to the page: %s" % workouts.get_parent()
	)
	_check(workouts.get_index() == StartPage.Tab.WORKOUTS, "and at the place it stood")
	# The bar's click is the way a rider reaches this sheet, so turning to it must borrow the
	# page as opening the window on the sheet does, and give it back on the window's close (R345).
	window.open()
	await _settle()
	_check(
		workouts.get_parent() == _host_of(start, "_tabs"),
		(
			"the window opened on its first sheet leaves the workouts on the page: %s"
			% workouts.get_parent()
		)
	)
	var tabs: TabContainer = window.get("_tabs")
	tabs.get_tab_bar().set_current_tab(SettingsWindow.Sheet.WORKOUTS)
	await _settle()
	_check(
		workouts.get_parent() == _host_of(window, "_workouts"),
		"a click on the sheet's tab borrows the page: %s" % workouts.get_parent()
	)
	_room(window, SettingsWindow.Sheet.WORKOUTS)
	window.release()
	window.hide()
	await process_frame
	_check(
		workouts.get_parent() == _host_of(start, "_tabs"),
		"and the close gives it back: %s" % workouts.get_parent()
	)


## Each sheet fits the smallest window the layouts are made for, in both languages (R94).
func _small(window: SettingsWindow) -> void:
	for locale: String in ["en", "de"]:
		TranslationServer.set_locale(locale)
		await process_frame
		root.size = SMALL
		for sheet: int in range(SettingsWindow.Sheet.WORKOUTS + 1):
			window.open(sheet)
			await _settle()
			_room(window, sheet)
			var tabs: TabContainer = window.get("_tabs")
			var page: Control = tabs.get_tab_control(sheet)
			var need: Vector2 = page.get_combined_minimum_size()
			_check(
				need.x <= float(SMALL.x) and need.y <= float(SMALL.y),
				"%s sheet %d fits %s: needs %s" % [locale, sheet, SMALL, need]
			)
		window.release()
		window.hide()
		await process_frame
	root.size = Vector2i(1600, 900)
	TranslationServer.set_locale("en")
	await process_frame


## Lets the window's own passes finish: the popup sizes the window, the container lays its sheet
## out a frame later, and a sheet's boxes settle one frame after that.
func _settle() -> void:
	await process_frame
	await process_frame


## The room a sheet holds on the screen: its page is the one the window shows and is seen, the
## page and every card of the grid keep room of their own, and every control the sheet draws is
## laid out in the sheet's room, within the window's width and not above the sheet - a control of
## no width, of no height, one laid over the window's edge or pushed above the sheet's own top is
## a control the rider does not see (R345). A sheet whose story is longer than the window scrolls,
## so the room asked for the controls that stand in the window NOW is a separate floor: a sheet
## that draws nothing fails on it, whatever the scroll.
func _room(window: SettingsWindow, sheet: int) -> void:
	var tabs: TabContainer = window.get("_tabs")
	var page: Control = tabs.get_tab_control(sheet)
	_check(page != null, "sheet %d is a page of the window" % sheet)
	if page == null:
		return
	_check(
		tabs.current_tab == sheet,
		"sheet %d is the sheet the window shows: %d" % [sheet, tabs.current_tab]
	)
	_check(page.is_visible_in_tree(), "sheet %d stands on the screen" % sheet)
	var bounds: Rect2 = page.get_global_rect()
	_check(
		bounds.size.x > 0.0 and bounds.size.y > 0.0,
		"sheet %d has the window's room: %s" % [sheet, bounds.size]
	)
	# The window's room is measured by the sheet's own box: the sheets window is embedded, and
	# a `Window` is no `Control` - it has no global rect of its own, while the sheet fills the
	# window's client area and speaks in the same coordinates as the controls under it (24.12).
	var frame: Rect2 = bounds
	if sheet == SettingsWindow.Sheet.WORKOUTS:
		# The workouts sheet is the start page's tab, borrowed whole: the window hands the page
		# its client area (the tab bar gives way to it, R345), so the room its controls have to
		# keep is the window's own, not the sheet's box under a tab bar (24.12, запись Claude
		# 13:32 на вопрос «лист не разложен»: лист разложен - он заполняет окно).
		frame = Rect2(Vector2.ZERO, Vector2(window.size))
	var shown: int = 0
	var seen: int = 0
	var cards: int = 0
	for node: Node in page.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if not control.visible:
			continue
		var place: Rect2 = control.get_global_rect()
		if control.get_parent() is ReflowGrid:
			cards += 1
			_check(
				place.size.x >= 200.0 and place.size.y >= 60.0,
				"a card of sheet %d keeps its cell: %s" % [sheet, place.size]
			)
		if not _reads(control):
			continue
		if place.size.x <= 0.0 or place.size.y <= 0.0:
			_check(
				false,
				(
					"the %s of sheet %d is drawn in room: %s at %s"
					% [control.get_class(), sheet, place.size, place.position]
				)
			)
			continue
		if place.position.x < frame.position.x - 1.0 or place.end.x > frame.end.x + 1.0:
			_check(
				false,
				(
					"the %s of sheet %d keeps the window's width: %s in %s"
					% [control.get_class(), sheet, place, frame]
				)
			)
			continue
		if place.position.y < frame.position.y - 1.0:
			_check(
				false,
				(
					"the %s of sheet %d stands in its sheet, not above it: %s at %s"
					% [control.get_class(), sheet, place.size, place.position]
				)
			)
			continue
		shown += 1
		if place.end.y <= bounds.end.y + 1.0:
			seen += 1
	print(
		(
			"SHEET %d: page %s at %s, window %s, cards %d, controls %d, in sight %d"
			% [sheet, bounds.size, bounds.position, frame.size, cards, shown, seen]
		)
	)
	# The number asked of this sheet is read into a word of its own type: indexing a Dictionary
	# hands over a `Variant`, and `>=` of an `int` with a `Variant` is no answer for `_check()`.
	var asked: int = SHOWN_FLOOR[sheet]
	_check(
		shown >= asked, "sheet %d draws %d controls in room, %d asked for" % [sheet, shown, asked]
	)
	_check(
		seen >= 3, "sheet %d shows %d controls in the room it has now, 3 asked for" % [sheet, seen]
	)


## Whether `control` is a thing a rider reads and touches, so its room is the sheet's own.
func _reads(control: Control) -> bool:
	return (
		control is Label
		or control is Button
		or control is LineEdit
		or control is OptionButton
		or control is SpinBox
		or control is HSlider
		or control is Segments
	)


func _restore(orqwa: OrqwaApp, before: Dictionary) -> void:
	TranslationServer.set_locale("en")
	var profile: Dictionary = orqwa.profile()
	for key: String in before:
		profile[key] = before[key]
	var id: String = before.get("id", "")
	var language: String = before.get("language", "")
	orqwa.save_profile(id, profile)
	ProfileTab.apply_language(language)
	var volumes: Dictionary = orqwa.default_ride_volumes()
	var voices: float = volumes.get("voices", 80.0)
	orqwa.set_default_ride_volumes(50.0, 50.0, voices)


## Whether `option` lists `device_name` among its choices: a slot names a device with the signal
## it answers at (R107), so the name leads the line rather than standing alone in it.
func _listed(option: OptionButton, device_name: String) -> bool:
	for index: int in range(option.item_count):
		if option.get_item_text(index).begins_with(device_name):
			return true
	return false


## Whether a visible label, button or box under `node` shows `text`.
func _shows(node: Node, text: String) -> bool:
	for control: Node in node.find_children("*", "", true, false):
		if control is Label or control is Button or control is CheckBox:
			if control.get("text") == text and (control as Control).is_visible_in_tree():
				return true
	return false


## The host under an owner's name, read into a word of its own type: `get()` hands over a
## `Variant`, and a comparison of a `Node` with a `Variant` is no answer for `_check()` (24.12).
func _host_of(owner: Object, name: String) -> Node:
	var host: Node = owner.get(name)
	return host


## The row of a settings control: UiTheme.row wraps its line in a plate with the bottom rule
## (MENYU.md, этап 2, п. 1), so the control's parent is the line, not the row itself.
func _row_of(control: Control, rows: Array) -> Control:
	var at: Node = control.get_parent()
	while at != null and not rows.has(at):
		at = at.get_parent()
	return at as Control


func _check(condition: bool, what: String) -> void:
	if not condition:
		push_error("SETTINGS WINDOW SMOKE TEST FAILED: " + what)
		_failed = true
