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
## the ride - keeping before losing - and then the trainer's room and the devices. The way back to
## the ride is not in this column: the dialog's footer carries it, and it is checked on its own.
const WAYS: Array[String] = [
	"Finish ride",
	"Save",
	"Quit without saving",
	"Ride settings",
	"Connection",
	"Quit the application",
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
	var corner_row: Control = dock.get("_corner")
	_check(not dock.awake and not corner_row.visible, "the corner sleeps while the pointer rests")
	await _wake()
	_check(dock.awake and corner_row.visible, "the pointer's motion wakes the corner")
	var button: Button = dock.get("_menu")
	_check(button.text == tr("Menu"), "it says what it opens: %s" % button.text)
	var steps: RideEffortSteps = dock.get("_steps")
	# The word of the effort read from the ride's own dock; the row's steps are asked below,
	# where the ride's number is counted.
	var ride_level: Label = steps.get("_level")
	_check(
		ride_level.text.ends_with(" %"), "the effort stands between its steps: %s" % ride_level.text
	)
	_check(not orqwa.is_paused(), "the ride goes on before the menu is asked for")
	button.pressed.emit()
	await create_timer(0.4).timeout
	var menu: RidePauseMenu = ride.get("_menu")
	_check(orqwa.is_paused() and menu.visible, "the corner's button pauses and opens its menu")
	var words: PackedStringArray = _ways(menu)
	# The way back: the footer's Cancel is the menu's "Resume" (R346, and the keys - Esc, Enter,
	# Space - go through it, so the word is asked where it stands, not in the column's order.
	var back: Button = menu.get_cancel_button()
	_check(back.text == tr("Resume"), "the footer says how to go back: %s" % back.text)
	for wanted: String in WAYS:
		_check(wanted in words, "the menu holds the way %s: %s" % [wanted, [words]])
	_check(not "Main menu" in words, "the saving button says Save (R346)")
	# The order the rider asked for is the whole list, not two pairs: the way back to the ride
	# first, then the ways that end it - keeping before losing - and the ways of the trainer's
	# room and the devices after them (R346).
	_check(_in_order(words, WAYS), "the menu's ways, one after the other: %s" % [words])
	# The effort's two steps. This ride goes on a plan that asks the power straight (ERG), where
	# the grade on the trainer has no part to play: the corner moves the plan's power and says
	# which of the two efforts it moves, so the rider is never left guessing (22.12, п. 7).
	# The corner's parts are read into words of their own type: the project names "unsafe_call_
	# argument" and "unsafe_property_access" errors, and a Variant touched in place answers as a
	# parse error that takes the whole suite down (22.12, запись 22:18).
	var caption: Label = hotspot.get("_caption")
	var level: Label = hotspot.get("_level")
	var minus: Button = hotspot.get("_easier")
	var plus: Button = hotspot.get("_harder")
	_check(
		caption.text == tr("Power of the plan"),
		"the corner names the effort its steps move: %s" % caption.text
	)
	var at_first: float = _plan_power(orqwa)
	_check(at_first > 0.0, "a plan's power is being ridden: %s" % at_first)
	var grade_at_first: float = _grade_of(ride)
	hotspot.difficulty_stepped.emit(-1)
	await process_frame
	var easier: float = _plan_power(orqwa)
	_check(easier < at_first, "the minus asks the plan for less: %s of %s" % [easier, at_first])
	_check(level.text == "%d %%" % roundi(easier), "and the row counts it: %s" % level.text)
	_check(not minus.disabled and not plus.disabled, "a plan's own steps keep both buttons open")
	hotspot.difficulty_stepped.emit(1)
	await process_frame
	var asked_back: float = _plan_power(orqwa)
	_check(asked_back == at_first, "the plus asks the plan back: %s of %s" % [asked_back, at_first])
	_check(
		_grade_of(ride) == grade_at_first,
		"and the grade on the trainer stands where the plan left it (ERG)"
	)
	# The view turns to its next camera, as the keyboard's C does.
	var world: RideWorld = ride.get("_world")
	var mode: int = world.camera()
	hotspot.camera_requested.emit()
	await process_frame
	_check(world.camera() != mode, "the view turned: %s of %s" % [world.camera(), mode])
	# The devices, in the settings' own window, with the workouts left out (R345, R346).
	var pair: Button = menu.get("_connection")
	pair.pressed.emit()
	await create_timer(0.4).timeout
	var window: SettingsWindow = ride.get("_connection_window")
	_check(window != null and window.visible, "the devices open over the ride")
	var tabs: TabContainer = window.get("_tabs")
	_check(
		tabs.current_tab == SettingsWindow.Sheet.CONNECTION,
		"on the devices' sheet: %s" % tabs.current_tab
	)
	var sheet: Control = tabs.get_tab_control(SettingsWindow.Sheet.WORKOUTS)
	_check(not sheet.visible, "and no workouts sheet here")
	window.release()
	window.hide()
	# The ride's own settings, which the bar's cog has always opened.
	var cog: Button = menu.get("_settings")
	cog.pressed.emit()
	await create_timer(0.4).timeout
	var settings: RideSettingsDialog = ride.get("_settings_dialog")
	_check(settings.visible and orqwa.is_paused(), "the ride's settings open, paused")
	settings._back.pressed.emit()
	await create_timer(0.4).timeout
	_check(not settings.visible, "and the way back to the ride closes them")
	_check(orqwa.is_paused(), "the ride stays paused, as from the bar's cog (R342)")
	# The compact overlay leaves no controls on screen.
	ride.set_overlay(true)
	await process_frame
	_check(not hotspot.visible, "the overlay keeps the corner away")
	_check(hotspot.frozen, "and freezes it: no motion wakes it there")
	ride.set_overlay(false)
	await process_frame
	_check(not dock.awake, "and the corner wakes by the pointer, not by the overlay")
	_check(not dock.frozen, "and lets it wake again when the ride is whole")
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
