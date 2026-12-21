class_name RidePauseMenu
extends AcceptDialog
## The menu of a paused ride, opened by Esc, P or the bar's button: pausing and the menu are one
## action, and the second press closes it and goes on. It offers the ways on: back to the ride,
## finishing and saving it, leaving for the start page, and leaving with nothing saved.
##
## The ride is paused by the core, which already waits with the clock, the samples, the video and
## the road, and frees the trainer of its resistance: the menu asks for nothing of the bike.
##
## The style is Ride settings' column of ride actions (R48): those that end the ride above, the
## way back to it below; the destructive one asks first, as "Abort without saving" does there.

## The rider wants the ride to go on, and the menu closed.
signal resumed
## The rider wants the ride finished and saved, and its summary shown (R113).
signal finish_requested
## The rider wants the ride finished and saved, and to go to the start page.
signal main_menu_requested
## The rider wants to leave the ride with nothing saved, confirmed.
signal quit_without_saving
## The rider wants to leave the app: the root screen asks about the ride, as closing the
## window does — quit and save, quit without saving, or stay.
signal app_quit_requested
## The ride's own settings were asked for: camera, difficulty, weather, the screen's numbers
## (R346), the way the bar's cog has always opened them.
signal settings_requested
## The devices were asked for: the window opens on its Connection sheet, where the trainer and
## the sensors are paired (R346).
signal connection_requested

var _finish: Button = Button.new()
var _home: Button = Button.new()
var _app_exit: Button = Button.new()
var _quit: Button = Button.new()
var _settings: Button = Button.new()
var _connection: Button = Button.new()
## The footer's Cancel is the menu's "Resume": Esc, Enter, Space and a click all go back to
## the ride, and the dialog focuses it as it opens.
var _resume: Button = Button.new()
## Asks before the recording is lost, as the ride settings' confirmation does.
var _confirm_quit: ConfirmationDialog = ConfirmationDialog.new()


func _ready() -> void:
	theme = UiTheme.build()
	title = tr("Ride paused")
	dialog_text = tr("The ride is paused: the clock, the video and the trainer wait.")
	get_ok_button().hide()
	_resume = add_cancel_button(tr("Resume"))
	UiTheme.navigation_button(_resume)
	canceled.connect(_resumed)
	confirmed.connect(_resumed)
	min_size = Vector2i(420, 250)
	_build_actions()
	_confirm_quit.theme = theme
	_confirm_quit.title = tr("Quit without saving?")
	_confirm_quit.dialog_text = tr("This ride will not be saved. Quit?")
	_confirm_quit.ok_button_text = tr("Quit without saving")
	UiTheme.danger_button(_confirm_quit.get_ok_button())
	_confirm_quit.confirmed.connect(_quit_confirmed)
	add_child(_confirm_quit)


## The actions that end the ride, each as tall as Ride settings' own (R48).
func _build_actions() -> void:
	var actions: VBoxContainer = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	_finish.text = tr("Finish ride")
	UiTheme.success_button(_finish)
	_finish.pressed.connect(
		func() -> void:
			hide()
			finish_requested.emit()
	)
	# Leaving for the start page finishes the ride the same way and saves it: a rider walking
	# away from a ride means one that is over, and History is where they expect to find it.
	# The ride that records nothing still goes home (see `RideScreen._go_home`). The market's
	# menu names this SAVE, and the rider asked for the same word (R346).
	_home.text = tr("Save")
	_home.tooltip_text = tr("The ride is recorded, and the start page opens")
	UiTheme.navigation_button(_home)
	_home.pressed.connect(
		func() -> void:
			hide()
			main_menu_requested.emit()
	)
	# Leaving the app is the window close's own path: it asks how to part with the ride
	# (save first, or lose it), so this button adds no confirmation of its own.
	_app_exit.text = tr("Quit the application")
	UiTheme.navigation_button(_app_exit)
	_app_exit.pressed.connect(
		func() -> void:
			hide()
			app_quit_requested.emit()
	)
	_quit.text = tr("Quit without saving")
	UiTheme.danger_button(_quit)
	_quit.pressed.connect(_ask_quit)
	_settings.text = tr("Ride settings")
	_settings.tooltip_text = tr("Camera, difficulty, weather, HUD")
	UiTheme.navigation_button(_settings)
	_settings.pressed.connect(
		func() -> void:
			hide()
			settings_requested.emit()
	)
	_connection.text = tr("Connection")
	_connection.tooltip_text = tr("The trainer and the sensors: five slots and a scan")
	UiTheme.navigation_button(_connection)
	_connection.pressed.connect(
		func() -> void:
			hide()
			connection_requested.emit()
	)
	for button: Button in [_finish, _home, _quit, _settings, _connection, _app_exit]:
		button.custom_minimum_size.y = 48.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
	add_child(actions)


func _ask_quit() -> void:
	UiScale.popup(_confirm_quit, Vector2i(435, 125))
	# The ride is kept, not lost, until the rider says otherwise.
	UiTheme.cancel_button(_confirm_quit).grab_focus()


func _quit_confirmed() -> void:
	_confirm_quit.hide()
	hide()
	quit_without_saving.emit()


## Closes the menu and its confirmation without touching the ride: the ride goes on, paused, by
## whoever asked for the menu in the first place.
func dismiss() -> void:
	_confirm_quit.hide()
	hide()


## Opens the menu over the paused ride, with the way back to it focused.
func open() -> void:
	dismiss()
	UiScale.popup(self, Vector2i(420, 250))
	_resume.grab_focus()


func _resumed() -> void:
	hide()
	resumed.emit()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	# P goes on with the ride, as it paused it; Enter and Space do, through the focused "Resume".
	if key.keycode != KEY_P:
		return
	canceled.emit()
	get_viewport().set_input_as_handled()
