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
	var hotspot: RideMenuHotspot = ride.get("_hotspot")
	_check(not hotspot.awake and not hotspot.visible, "the corner sleeps while the pointer rests")
	await _wake()
	_check(hotspot.awake and hotspot.visible, "the pointer's motion wakes the corner")
	var button: Button = hotspot.get("_menu")
	_check(button.text == tr("Menu"), "it says what it opens: %s" % button.text)
	var level: Label = hotspot.get("_level")
	_check(level.text.ends_with(" %"), "the effort stands between its steps: %s" % level.text)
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
	# The effort's two steps: the trainer is asked for less, then back to where it stood.
	var options: Dictionary = ride.get("_options")
	var at_first: float = options.get("difficulty", 100.0)
	hotspot.difficulty_stepped.emit(-1)
	await process_frame
	options = ride.get("_options")
	var easier: float = options.get("difficulty", 100.0)
	_check(easier < at_first, "the minus asks for less: %s of %s" % [easier, at_first])
	var shown: Label = hotspot.get("_level")
	_check(shown.text == "%d %%" % roundi(easier), "and the row shows it: %s" % shown.text)
	hotspot.difficulty_stepped.emit(1)
	await process_frame
	options = ride.get("_options")
	var back: float = options.get("difficulty", 100.0)
	_check(back == at_first, "the plus asks it back: %s of %s" % [back, at_first])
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
	_check(not hotspot.awake, "and the corner wakes by the pointer, not by the overlay")
	_check(not hotspot.frozen, "and lets it wake again when the ride is whole")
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
