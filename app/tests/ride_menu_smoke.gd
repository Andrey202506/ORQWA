extends SceneTree
## Headless checks of the ride's corner layer and its menu (R346): the layer sleeps while the
## pointer rests and wakes with its motion; its button pauses the ride and opens its menu; the
## menu holds the ways on the rider asked for, the ride's settings and the devices among them;
## the effort's two steps move the trainer; the view turns to its next camera; the devices'
## window opened over a ride keeps the workouts out; and the compact overlay keeps the corner
## away.
## Run: godot --headless --path app -s res://tests/ride_menu_smoke.gd

const MAIN_SCENE: String = "res://scenes/main.tscn"
## The ways the rider asked the menu's column to hold, top to bottom (R346): the ways that end
## the ride - keeping before losing. The way back stands FIRST in the column, in the app's
## accent colour (22.12, раздел Г: «Продолжить (оранжевая), первой»), and leaving the application
## is not a way of the ride at all (MENYU.md, этап 3, п. 1).
const WAYS: Array[String] = [
	"Resume",
	"Settings",
	"Devices",
	"Finish and save",
	"Quit without saving",
]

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
	var ride: RideScreen = main.get_node("RideScreen")
	var workout: Dictionary = {"kind": "power", "power_w": 180.0}
	_check(orqwa.connect_fake_trainer(180.0, 90.0), "the trainer is asked for")
	_check(orqwa.start_workout(workout, false, false), "a workout starts")
	start.ride_started.emit({"workout": workout})
	await create_timer(5.0).timeout
	var dock: RideDock = ride.get("_dock")
	var menu_button: RideMenuButton = ride.get("_menu_button")
	_check(
		menu_button.visible and menu_button.is_visible_in_tree(),
		"the corner keeps its single orange word, always visible (п. 10)"
	)
	# The words are asked as the project's UI suites ask them: the CI's display runs in the plain
	# locale, and on a Russian desktop these comparisons print the Russian words (24.12).
	_check(menu_button.text == tr("Menu"), "it says what it opens: %s" % menu_button.text)
	_check(dock.folded, "the panel of the ride's actions rests away at the first (п. 10)")
	var steps: RideEffortSteps = dock.get("_steps")
	# The word of the effort read from the ride's own dock; the row's steps are asked below,
	# where the ride's number is counted.
	var ride_level: Label = steps.get("_level")
	_check(
		ride_level.text.ends_with(" %"), "the effort stands between its steps: %s" % ride_level.text
	)
	_check(not orqwa.is_paused(), "the ride goes on before the menu is asked for")
	# The key A calls the panel of actions up, and a first Esc puts it away without touching
	# the ride (22.12, п. 10).
	var wake: InputEventKey = InputEventKey.new()
	wake.keycode = KEY_A
	wake.pressed = true
	root.push_input(wake)
	await process_frame
	_check(not dock.folded, "the key A calls the panel of actions up (п. 10)")
	var away: InputEventKey = InputEventKey.new()
	away.keycode = KEY_ESCAPE
	away.pressed = true
	root.push_input(away)
	await process_frame
	_check(
		dock.folded and not orqwa.is_paused(),
		"Esc puts the panel away and leaves the ride going (п. 10)"
	)
	menu_button.pressed.emit()
	await create_timer(0.4).timeout
	var menu: RidePauseMenu = ride.get("_menu")
	_check(orqwa.is_paused() and menu.visible, "the corner's button pauses and opens its menu")
	# The panel of actions does not stay under the menu's card (24.12, запись Claude 15:15, п. 8).
	_check(dock.folded, "the panel is put away when the ride's menu stands")
	var words: PackedStringArray = _ways(menu)
	# The way back stands first in the column, in the app's accent colour, and the dialog's keys
	# (Esc, Enter, Space) go through it; the footer keeps no second copy of the word (22.12,
	# раздел Г; п. Н: one name for one action). The keys are asked at the footer's cancel, which
	# the dialog answers itself - an `AcceptDialog` of 4.7 has no `get_cancel_button` (13:32).
	var resume: Button = menu.get("_resume")
	var footer: Button = menu.get("_footer_back")
	var settings_way: Button = menu.get("_settings")
	var quit_way: Button = menu.get("_quit")
	_check(resume.text == tr("Resume"), "the column's first word is the way back: %s" % resume.text)
	_check(not footer.visible, "and the footer keeps no second copy of it")
	_check(
		resume.get_global_rect().position.y < settings_way.get_global_rect().position.y,
		(
			"the way back stands above the settings (раздел Г): %s, %s"
			% [resume.get_global_rect(), settings_way.get_global_rect()]
		)
	)
	for wanted: String in WAYS:
		_check(wanted in words, "the menu holds the way %s: %s" % [wanted, [words]])
	# One way ends the ride and keeps it. The two that did it before differed only in where the
	# rider landed - the summary over the ride, or the start page with the summary (R113) - and
	# the rider asked for one point (22.12, раздел Г; the difference is written in OTCHET.md).
	_check(
		not "Finish ride" in words and not "Save" in words,
		"the two saving ways are gone: %s" % [words]
	)
	_check(not "Main menu" in words, "no way is named for the page's own sake")
	# The order the rider asked for is the whole list: the way back first, then the ride's
	# settings, then the devices, then keeping the ride, then losing it (22.12, раздел Г).
	_check(_in_order(words, WAYS), "the menu's ways, one after the other: %s" % [words])
	# Leaving the application is no way of the ride at all: the app's own way out is the
	# window's cross (MENYU.md, этап 3, п. 1).
	_check(menu.get("_app_exit") == null, "no application exit line in the ride's menu")
	_check(not "Quit the application" in words, "and no such word among the ways: %s" % [words])
	var connection_way: Button = menu.get("_connection")
	var finish_way: Button = menu.get("_finish")
	var column: Array[Button] = [resume, settings_way, connection_way, finish_way, quit_way]
	for way: Button in column:
		_check(
			way.custom_minimum_size == Vector2(360, 56),
			"every way is 360 x 56: %s" % way.custom_minimum_size
		)
	for index: int in range(column.size() - 1):
		var gap: float = (
			column[index + 1].get_global_rect().position.y - column[index].get_global_rect().end.y
		)
		_check(absf(gap - 16.0) <= 1.0, "16 px between the ways: %s" % gap)
	# The ride goes dark under the menu, and the card of ways carries no extra line: the title of
	# the dialog says the ride is paused, and the line under it is taken out (24.12, запись
	# Claude 16:20 по TSVETA: «Строку «Заезд на паузе: таймер…» убрать»). Nothing lies over a
	# button, as the screenshot of 24.12 showed.
	var dim: ColorRect = dock.get("_dim")
	_check(dim.visible, "the ride is darkened under its menu")
	_check(
		menu.get_title() == tr("Ride paused"),
		"the title carries the pause's word: %s" % menu.get_title()
	)
	_check(menu.get("_pause_line") == null, "and the extra line under the title is gone")
	_check(
		not menu.get_label().visible and menu.dialog_text == "",
		(
			'the dialog\'s own label carries no word that could lie over the ways: "%s"'
			% menu.dialog_text
		)
	)
	# The effort's two steps. This ride goes on a plan that asks the power straight (ERG), where
	# the grade on the trainer has no part to play: the corner moves the plan's power and says
	# which of the two efforts it moves, so the rider is never left guessing (22.12, п. 7).
	# The corner's parts are read into words of their own type: the project names "unsafe_call_
	# argument" and "unsafe_property_access" errors, and a Variant touched in place answers as a
	# parse error that takes the whole suite down (22.12, запись 22:18).
	var caption: Label = steps.get("_caption")
	var row_level: Label = steps.get("_level")
	var minus: Button = steps.get("_easier")
	var plus: Button = steps.get("_harder")
	_check(
		caption.text == tr("Power of the plan"),
		"the corner names the effort its steps move: %s" % caption.text
	)
	var at_first: float = _plan_power(orqwa)
	_check(at_first > 0.0, "a plan's power is being ridden: %s" % at_first)
	var grade_at_first: float = _grade_of(ride)
	dock.difficulty_stepped.emit(-1)
	await process_frame
	var easier: float = _plan_power(orqwa)
	_check(easier < at_first, "the minus asks the plan for less: %s of %s" % [easier, at_first])
	_check(row_level.text == "%d %%" % roundi(easier), "and the row counts it: %s" % row_level.text)
	_check(not minus.disabled and not plus.disabled, "a plan's own steps keep both buttons open")
	dock.difficulty_stepped.emit(1)
	await process_frame
	var asked_back: float = _plan_power(orqwa)
	_check(asked_back == at_first, "the plus asks the plan back: %s of %s" % [asked_back, at_first])
	_check(
		_grade_of(ride) == grade_at_first,
		"and the grade on the trainer stands where the plan left it (ERG)"
	)
	# The turning of the view is asked in `camera_smoke`, where the ride has a world to look at:
	# the panel's camera row is a 3D thing, and this ride is a workout on its own (22.12, п. 10).
	# The devices, in the settings' own window (R345).
	var default_before: int = orqwa.profile().get("default_difficulty_pct", 0)
	ride._options["difficulty"] = 70.0
	var pair: Button = menu.get("_connection")
	pair.pressed.emit()
	await create_timer(0.4).timeout
	var window: SettingsWindow = ride.get("_settings_window")
	_check(window != null and window.visible, "the devices open over the ride")
	var tabs: TabContainer = window.get("_tabs")
	_check(
		tabs.current_tab == SettingsWindow.Sheet.CONNECTION,
		"on the devices' sheet: %s" % tabs.current_tab
	)
	# Claude 16:30, п. 1: the window opened by the ride keeps the ride's mode on every sheet.
	tabs.current_tab = SettingsWindow.Sheet.RIDE
	await create_timer(0.4).timeout
	var ride_sheet: RideSheet = window.get("_ride")
	var ride_options: RideOptions = ride_sheet.get("_options")
	var shown_difficulty: float = ride_options.options()["difficulty"]
	_check(
		is_equal_approx(shown_difficulty, 70.0),
		"the ride's sheet shows the ride's own difficulty: %s" % shown_difficulty
	)
	var workout_form: WorkoutOptions = ride_sheet.get("_workout")
	_check(workout_form.visible, "in a ride the sheet offers the workout")
	var power_field: SpinBox = workout_form.get("_power")
	_check(
		is_equal_approx(power_field.value, 180.0),
		"shows the ride's workout: %s" % power_field.value
	)
	power_field.value = 200.0
	await create_timer(0.2).timeout
	var changed_ride: Dictionary = ride.get("_workout")
	var changed_power: float = changed_ride.get("power_w", 0.0)
	_check(
		is_equal_approx(changed_power, 200.0),
		"a change applies to the running ride: %s" % changed_power
	)
	var weather: OptionButton = ride_options.get("_weather")
	var chosen_weather: int = weather.selected
	weather.select((chosen_weather + 1) % weather.item_count)
	weather.item_selected.emit(weather.selected)
	await create_timer(0.2).timeout
	var kept_difficulty: float = ride_options.options()["difficulty"]
	_check(
		is_equal_approx(kept_difficulty, 70.0),
		"changing the weather keeps the ride's difficulty: %s" % kept_difficulty
	)
	var default_after: int = orqwa.profile().get("default_difficulty_pct", 0)
	_check(
		default_after == default_before,
		"and leaves the profile's default alone: %s -> %s" % [default_before, default_after]
	)
	# Claude 16:30, п. 3: the Sound tab changes the running ride at once, and the ride's options
	# keep the new values.
	tabs.current_tab = SettingsWindow.Sheet.SOUND
	await create_timer(0.4).timeout
	var sound_sheet: SoundSheet = window.get("_sound")
	var wind_slider: HSlider = sound_sheet.get("_wind")
	var wind_before: float = orqwa.default_ride_volumes().get("wind", 50.0)
	wind_slider.value = 35.0
	await create_timer(0.2).timeout
	var ride_wind: float = ride._options.get("wind_volume", -1.0)
	_check(
		is_equal_approx(ride_wind, 35.0),
		"the Sound tab changes the running ride's volume: %s" % ride_wind
	)
	tabs.current_tab = SettingsWindow.Sheet.RIDE
	await create_timer(0.4).timeout
	var second_weather: OptionButton = ride_options.get("_weather")
	second_weather.select((second_weather.selected + 1) % second_weather.item_count)
	second_weather.item_selected.emit(second_weather.selected)
	await create_timer(0.2).timeout
	var kept_wind: float = ride._options.get("wind_volume", -1.0)
	_check(is_equal_approx(kept_wind, 35.0), "and a later option change keeps it: %s" % kept_wind)
	var video_toggle: CheckBox = sound_sheet.get("_video_sound")
	var video_before: bool = video_toggle.button_pressed
	var wanted_video: bool = not video_before
	video_toggle.button_pressed = wanted_video
	await create_timer(0.2).timeout
	var ride_video: bool = ride._options.get("video_sound", video_before)
	_check(ride_video == wanted_video, "the video's sound applies to the ride at once")
	video_toggle.button_pressed = video_before
	await create_timer(0.2).timeout
	wind_slider.value = wind_before
	await create_timer(0.2).timeout
	# Claude 16:30, п. 5: the wind rose's switch is kept in memory, not read from disk each frame.
	if orqwa.has_method("set_wind_rose_shown"):
		tabs.current_tab = SettingsWindow.Sheet.INTERFACE
		await create_timer(0.4).timeout
		var interface_sheet: InterfaceSheet = window.get("_interface")
		var rose_choice: Segments = interface_sheet.get("_wind_rose")
		rose_choice.select(1)
		rose_choice.chosen.emit(1)
		await create_timer(0.2).timeout
		_check(not ride._wind_rose.shown, "the wind rose's switch reaches the ride at once")
		rose_choice.select(0)
		rose_choice.chosen.emit(0)
		await create_timer(0.2).timeout
		_check(ride._wind_rose.shown, "and the ride keeps the cached answer")
	# The dock's steps change the ride's options too: opening the window again shows the new
	# value, not the profile's default.
	window.hide()
	ride._options["difficulty"] = 60.0
	ride.call("_open_settings")
	await create_timer(0.4).timeout
	var shown_after: float = ride_options.options()["difficulty"]
	_check(
		is_equal_approx(shown_after, 60.0),
		"the dock's change shows in the window: %s" % shown_after
	)
	window.hide()
	# The ride's own settings, in the same one window (ZADANIE.md, раздел Д).
	var cog: Button = menu.get("_settings")
	cog.pressed.emit()
	await create_timer(0.4).timeout
	var settings: SettingsWindow = ride.get("_settings_window")
	_check(settings.visible and orqwa.is_paused(), "the ride's settings open, paused")
	_check(
		tabs.current_tab == SettingsWindow.Sheet.RIDE,
		"on the ride's own sheet: %s" % tabs.current_tab
	)
	settings.hide()
	await create_timer(0.4).timeout
	_check(not settings.visible, "hiding the window closes the settings")
	_check(menu.visible, "and the paused ride's menu comes back")
	_check(orqwa.is_paused(), "the ride stays paused, as from the bar's cog (R342)")
	# The compact overlay leaves no controls on screen.
	ride.set_overlay(true)
	await process_frame
	_check(not dock.visible, "the overlay keeps the panel of actions away")
	_check(dock.frozen, "and freezes it: no motion wakes it there")
	_check(not menu_button.visible, "and the corner's word is kept away with it")
	ride.set_overlay(false)
	await process_frame
	_check(dock.visible and not dock.frozen, "the whole ride brings the panel back")
	_check(not menu_button.frozen, "and the corner's word wakes with it")
	_check(dock.folded, "the panel rests away again, as the rider left it (п. 10)")
	# The corner's own contract of the effort's two words and its edges (22.12, п. 7): the step
	# that has nowhere left to go is put away, and the word beside the steps says which effort
	# they move - the grade on the trainer, or the plan's power.
	var corner: RideEffortSteps = RideEffortSteps.new()
	root.add_child(corner)
	var corner_level: Label = corner.get("_level")
	var corner_caption: Label = corner.get("_caption")
	var corner_minus: Button = corner.get("_easier")
	var corner_plus: Button = corner.get("_harder")
	corner.show_level(50.0)
	_check(corner_level.text == "50 %", "the row counts the scale's floor: %s" % corner_level.text)
	corner.show_edges(true, false)
	_check(corner_minus.disabled and not corner_plus.disabled, "at the floor the minus is put away")
	corner.show_edges(false, true)
	_check(
		not corner_minus.disabled and corner_plus.disabled, "at the ceiling the plus is put away"
	)
	corner.show_effort(false)
	_check(
		corner_caption.text == tr("Trainer grade"),
		"the word says the grade on the trainer: %s" % corner_caption.text
	)
	corner.show_effort(true)
	_check(
		corner_caption.text == tr("Power of the plan"),
		"or the plan's power, as the ride chooses: %s" % corner_caption.text
	)
	corner.free()
	orqwa.finish_ride()
	main.free()
	if not _failed:
		print("RIDE MENU SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## The menu's buttons, top to bottom, by the words the rider reads.
func _ways(menu: RidePauseMenu) -> PackedStringArray:
	var words: PackedStringArray = PackedStringArray()
	for child: Button in menu.find_children("*", "Button", true, false):
		if not child.text.is_empty():
			words.append(child.text)
	return words


## The plan's power the ride is asked for now, read through words of their own type: the project
## names "unsafe_call_argument" an error, and a cast of a Variant in place is a parse error that
## takes the whole suite down with it (22.12, запись 22:18).
func _plan_power(orqwa: OrqwaApp) -> float:
	var state: Dictionary = orqwa.ride_state()
	var plan: Dictionary = state.get("workout", {})
	var intensity: float = plan.get("intensity_pct", 0.0)
	return intensity


## The grade on the trainer the ride carries, read the same plain way.
func _grade_of(ride: RideScreen) -> float:
	var options: Dictionary = ride.get("_options")
	var difficulty: float = options.get("difficulty", 100.0)
	return difficulty


## Each name comes after the one before it in the row of words, top to bottom.
func _in_order(words: PackedStringArray, wanted: Array[String]) -> bool:
	var at: int = 0
	for name: String in wanted:
		var found: int = words.find(name, at)
		if found < 0:
			return false
		at = found + 1
	return true


## A pointer moved into the ride: what wakes the corner's layer.
func _wake() -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.global_position = Vector2(70.0, 820.0)
	motion.position = motion.global_position
	root.push_input(motion)
	await process_frame
	await process_frame


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("FAILED: " + what)
