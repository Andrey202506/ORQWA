extends SceneTree
## Headless checks of the settings window of three sheets (R345): the language applies as it is
## chosen, the units and the screen follow the app, the rider's sheet writes its own fields over
## the profile and leaves the rest alone, the shifting's teeth appear only for virtual gears, and
## the connection sheet pairs what a scan lists and reports how each device is doing.
## Every sheet is asked to show what it holds: the page, its cards and its controls must each
## keep a room of their own on the screen, so a sheet that draws nothing fails here - the window
## paints its frame, its tabs and the paper of its panel by itself, and existed checks that only
## asked whether a node stands in the tree and what its text is stayed green over an empty screen.
## Run: godot --headless --path app -s res://tests/settings_window_smoke.gd

const MAIN_SCENE: String = "res://scenes/main.tscn"
## The smallest window the layouts are made for (R94), in interface units.
const SMALL: Vector2i = Vector2i(1024, 640)
## The fewest controls a sheet must draw in room, by the sheet's number, for it to read as the
## sheet it is: the program's fields, the rider's figures, the five slots and their scan.
const SHOWN_FLOOR: Array[int] = [12, 12, 8, 9, 12, 9, 12, 3]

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
	await _small(window)
	_restore(orqwa, before)
	window.hide()
	main.free()
	if not _failed:
		print("SETTINGS WINDOW SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## The header's three words at the right (MENYU.md, этап 4, п. 1): Devices, Settings, Exit.
func _header(start: StartPage, window: SettingsWindow) -> void:
	var header: HBoxContainer = start.get_node("%Header")
	var cog: Button = start.get("_settings_button")
	var connection: Button = start.get("_connection_button")
	var way_out: Button = start.get("_exit_button")
	_check(way_out.get_index() == header.get_child_count() - 1, "Exit ends the header's row")
	_check(
		connection.get_index() == cog.get_index() - 1,
		(
			"the devices stand before the settings: %d of %d"
			% [connection.get_index(), cog.get_index()]
		)
	)
	_check(connection.text == "Devices", "devices are named: %s" % connection.text)
	_check(cog.text == "Settings", "settings are named: %s" % cog.text)
	_check(way_out.text == "Exit", "the way out is named: %s" % way_out.text)
	connection.pressed.emit()
	await process_frame
	var tabs: TabContainer = window.get("_tabs")
	_check(tabs.current_tab == SettingsWindow.Sheet.CONNECTION, "it opens the devices' sheet")
	window.hide()
	await process_frame


## The settings apart from the rider and the devices: the language changes the interface at once,
## the units follow, the quality and the screen follow the app, and the sound keeps what the rider
## sets (MENYU.md, этап 2; ZADANIE.md, раздел Д).
func _program(window: SettingsWindow, orqwa: OrqwaApp) -> void:
	var probe: Control = UiTheme.row("Probe", Control.new(), "hint")
	var probe_line: HBoxContainer = probe.get_child(0) as HBoxContainer
	var probe_titles: VBoxContainer = probe_line.get_child(0) as VBoxContainer
	_check(
		probe_titles.size_flags_vertical == Control.SIZE_SHRINK_CENTER,
		"the name and its hint stand centred in the row"
	)
	probe.free()
	window.open(SettingsWindow.Sheet.INTERFACE)
	await _settle()
	_room(window, SettingsWindow.Sheet.INTERFACE)
	var interface_sheet: InterfaceSheet = window.get("_interface")
	var language: OptionButton = interface_sheet.get("_language")
	_check(language.get_item_text(0) == "System language", "the system's own language first")
	var units: Segments = interface_sheet.get("_units")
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
	var segments: Segments = interface_sheet.get("_units")
	segments.select(1)
	segments.chosen.emit(1)
	var kept_units: String = orqwa.profile().get("units", "")
	_check(kept_units == "imperial", "the units follow the segments")
	segments.select(0)
	segments.chosen.emit(0)
	window.open(SettingsWindow.Sheet.VIDEO)
	await _settle()
	_room(window, SettingsWindow.Sheet.VIDEO)
	var video_sheet: VideoSheet = window.get("_video")
	var quality: OptionButton = video_sheet.get("_quality")
	_check(quality.item_count == 4, "four presets: %d" % quality.item_count)
	quality.select(2)
	quality.item_selected.emit(2)
	_check(orqwa.graphics_quality() == "high", "the preset is kept for this computer")
	_check(
		not _shows(video_sheet, "Benchmark graphics") and not _shows(video_sheet, "Details"),
		"the benchmark and the details stay out of the window (R345)"
	)
	var resolution: OptionButton = video_sheet.get("_resolution")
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
	var fullscreen: CheckBox = video_sheet.get("_fullscreen")
	orqwa.set_fullscreen(false)
	fullscreen.button_pressed = true
	_check(orqwa.fullscreen(), "the box fills the screen, also next time")
	fullscreen.button_pressed = false
	_check(not orqwa.fullscreen(), "and puts the window back")
	window.open(SettingsWindow.Sheet.SOUND)
	await _settle()
	_room(window, SettingsWindow.Sheet.SOUND)
	var sound_sheet: SoundSheet = window.get("_sound")
	var video: CheckBox = sound_sheet.get("_video_sound")
	_check(
		video.button_pressed == orqwa.video_sound_default(), "the video's sound shows its setting"
	)
	video.button_pressed = not video.button_pressed
	_check(orqwa.video_sound_default() == video.button_pressed, "and keeps the change")
	orqwa.set_video_sound_default(true)
	var chime: CheckBox = sound_sheet.get("_chime")
	chime.button_pressed = false
	_check(not orqwa.sounds(), "the chime follows the box")
	chime.button_pressed = true
	_check(orqwa.sounds(), "and can come back")
	var wind: HSlider = sound_sheet.get("_wind")
	var bike: HSlider = sound_sheet.get("_bike")
	var voices: HSlider = sound_sheet.get("_voices")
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
	_check(_shows(sound_sheet, "Play the chime"), "the chime can be heard before it rides")
	sound_sheet.refresh()
	_check(wind.value == 40.0, "the sliders show what the app kept")
	window.open(SettingsWindow.Sheet.MORE)
	await _settle()
	_room(window, SettingsWindow.Sheet.MORE)
	var more: ExtraSheet = window.get("_more")
	var about: Button = more.get("_about_button")
	_check(about.text == "About RideBack", "the About row is back (ZADANIE.md, раздел Д)")
	about.pressed.emit()
	await process_frame
	var about_window: AcceptDialog = more.get("_about_window")
	_check(
		about_window != null and about_window.visible, "and opens the About page with the licences"
	)
	if about_window != null:
		_check(_shows(about_window, "Licences"), "the licence notices are shown")
		about_window.hide()
	window.open(SettingsWindow.Sheet.RIDE)
	await _settle()
	_room(window, SettingsWindow.Sheet.RIDE)
	var ride_sheet: RideSheet = window.get("_ride")
	var ride_options: RideOptions = ride_sheet.get("_options")
	var workout_form: WorkoutOptions = ride_sheet.get("_workout")
	_check(not workout_form.visible, "the workout form stays out of settings outside a ride")
	var difficulty: HSlider = ride_options.get("_difficulty")
	var before_difficulty: float = orqwa.profile().get("default_difficulty_pct", 100.0)
	difficulty.value = 120.0
	var kept_difficulty: int = orqwa.profile().get("default_difficulty_pct", 0)
	_check(kept_difficulty == 120, "the trainer's difficulty is kept as the rider's default")
	difficulty.value = before_difficulty


## The rider and the bike (ZADANIE.md, раздел Д): each change is written at once, so OK and Esc
## only close the window; the fields kept out go back unchanged; the teeth show only for virtual
## gears (R9, R345).
func _rider(window: SettingsWindow, orqwa: OrqwaApp, before: Dictionary) -> void:
	window.open(SettingsWindow.Sheet.RIDER)
	await _settle()
	_room(window, SettingsWindow.Sheet.RIDER)
	var sheet: RiderSheet = window.get("_rider")
	var name_edit: LineEdit = sheet.get("_name")
	var height: SpinBox = sheet.get("_height")
	var ftp: SpinBox = sheet.get("_ftp")
	var written: String = before.get("name", "")
	_check(name_edit.text == written, "the rider's name stands in the field")
	var height_cm: float = before.get("height_cm", 0.0)
	_check(height.value == height_cm, "the height shows in cm")
	# The rider's own fields are applied as they change: no OK has to be waited for.
	name_edit.text = "Test rider"
	name_edit.text_changed.emit("Test rider")
	height.value = 183.0
	ftp.value = 211.0
	var saved: Dictionary = orqwa.profile()
	var saved_name: String = saved.get("name", "")
	_check(saved_name == "Test rider", "the name is written at once")
	var kept_height: int = saved.get("height_cm", 0)
	_check(kept_height == 183, "the height is written at once")
	var kept_ftp: float = saved.get("ftp_w", 0.0)
	_check(absf(kept_ftp - 211.0) < 0.01, "FTP is written at once")
	var kept_avatar: String = saved.get("avatar", "")
	var kept_voice: String = saved.get("voice", "")
	var own_avatar: String = before.get("avatar", "")
	var own_voice: String = before.get("voice", "")
	var kept_difficulty: int = saved.get("default_difficulty_pct", 0)
	var own_difficulty: int = before.get("default_difficulty_pct", 0)
	_check(
		kept_avatar == own_avatar and kept_voice == own_voice,
		"the fields kept out of the window go back unchanged"
	)
	_check(
		kept_difficulty == own_difficulty,
		"the trainer difficulty is not the rider sheet's to change"
	)
	window.open(SettingsWindow.Sheet.BIKE)
	await _settle()
	_room(window, SettingsWindow.Sheet.BIKE)
	var bike: BikeSheet = window.get("_bike")
	var shifting: Segments = bike.get("_drivetrain")
	var chainring: SpinBox = bike.get("_chainring")
	var cog: SpinBox = bike.get("_cog")
	var teeth: Array = bike.get("_teeth")
	var captions: PackedStringArray = shifting.labels()
	_check(
		captions == PackedStringArray(["Cassette", "Virtual"]),
		"the shifting says which way is which: %s" % [captions]
	)
	var drivetrain: String = before.get("drivetrain", "")
	var original_index: int = maxi(ProfileForm.DRIVETRAINS.find(drivetrain), 0)
	shifting.select(1)
	shifting.chosen.emit(1)
	# The box of the teeth is a Control of its own word: `get_parent()` answers a `Node`, and
	# `visible` is asked of a Control, not of a `Node` (the project reads that as an error).
	var teeth_box: Control = _row_of(chainring, teeth)
	_check(
		teeth.has(teeth_box) and teeth_box.visible,
		"virtual gears ask for the teeth of the drivetrain (R9)"
	)
	shifting.select(0)
	shifting.chosen.emit(0)
	var cog_box: Control = _row_of(cog, teeth)
	_check(not cog_box.visible, "a cassette has no teeth for the rider to set")
	shifting.select(original_index)
	shifting.chosen.emit(original_index)
	# A bike's change is written at once too.
	var surface_field: OptionButton = bike.get("_surface")
	var own_surface: String = before.get("surface", "")
	var other: int = 1 if surface_field.selected == 0 else 0
	surface_field.select(other)
	surface_field.item_selected.emit(other)
	var written_surface: String = orqwa.profile().get("surface", "")
	_check(
		written_surface == ProfileForm.SURFACES[other],
		"a bike change is written at once: %s" % written_surface
	)
	surface_field.select(maxi(ProfileForm.SURFACES.find(own_surface), 0))
	surface_field.item_selected.emit(surface_field.selected)
	var saved_bike: Dictionary = orqwa.profile()
	var kept_surface: String = saved_bike.get("surface", "")
	_check(kept_surface == own_surface, "the surface comes back to where it was")
	var kept_drive: String = saved_bike.get("drivetrain", "")
	_check(kept_drive == ProfileForm.DRIVETRAINS[original_index], "and the drivetrain too")
	var locale_before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	window.open(SettingsWindow.Sheet.RIDER)
	await _settle()
	var height_ru: SpinBox = sheet.get("_height")
	var mass_ru: SpinBox = sheet.get("_mass")
	_check(height_ru.suffix.contains("см"), "the height's unit is Russian: %s" % height_ru.suffix)
	_check(mass_ru.suffix.contains("кг"), "the weight's unit is Russian: %s" % mass_ru.suffix)
	var bike_mass_ru: SpinBox = bike.get("_bike_mass")
	_check(
		bike_mass_ru.suffix.contains("кг"),
		"the bike's weight unit is Russian: %s" % bike_mass_ru.suffix
	)
	_check(TranslationServer.translate("Wind") == "Ветер", "the wind row is translated")
	TranslationServer.set_locale(locale_before)
	window.open(SettingsWindow.Sheet.RIDER)
	await _settle()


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
	var row_plate: PanelContainer = null
	var at: Node = options[ConnectionSheet.TRAINER]
	while at != null:
		if at is PanelContainer:
			row_plate = at as PanelContainer
			break
		at = at.get_parent()
	var row_box: StyleBoxFlat = row_plate.get_theme_stylebox("panel") as StyleBoxFlat
	_check(
		(
			row_box != null
			and row_box.content_margin_left == 24.0
			and row_box.border_width_bottom == 1
		),
		"a device row keeps the settings' 24 px sides and the 1 px rule"
	)
	var dots: Dictionary = sheet.get("_state_dots")
	var labels: Dictionary = sheet.get("_state_labels")
	var rows: Dictionary = sheet.get("_state_rows")
	for role: String in ConnectionSheet.ROLES:
		var dot: Control = dots[role]
		var state_label: Label = labels[role]
		var wanted_visible: bool = not state_label.text.is_empty()
		_check(dot.visible == wanted_visible, "a state point shows only with a word: %s" % role)
		# An empty state line takes no room: the name stands in the middle of its row.
		var state_row: HBoxContainer = rows[role]
		_check(
			state_row.visible == wanted_visible, "a state line shows only with a word: %s" % role
		)
		if not wanted_visible:
			var titles: VBoxContainer = state_row.get_parent()
			var name_label: Label = titles.get_child(0)
			var row: HBoxContainer = titles.get_parent()
			_check(
				(
					absf(
						(
							name_label.get_global_rect().get_center().y
							- row.get_global_rect().get_center().y
						)
					)
					<= 2.0
				),
				(
					"%s's name stands in the middle of the row: %s in %s"
					% [role, name_label.get_global_rect(), row.get_global_rect()]
				)
			)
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


## Each sheet fits the smallest window the layouts are made for, in both languages (R94).
func _small(window: SettingsWindow) -> void:
	for locale: String in ["en", "de"]:
		TranslationServer.set_locale(locale)
		await process_frame
		root.size = SMALL
		for sheet: int in range(SettingsWindow.Sheet.size()):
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
	var shown: int = 0
	var seen: int = 0
	var cards: int = 0
	for node: Node in page.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if not control.is_visible_in_tree():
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
