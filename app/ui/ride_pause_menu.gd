class_name RidePauseMenu
extends AcceptDialog
## The menu of a paused ride, opened by Esc, P or the corner's word: pausing and the menu are one
## action, and the second press closes it and goes on (R342, R346).
##
## The ways stand one under the other in the order the rider asked for (22.12, раздел Г): the way
## back first - orange, the same word as the corner's - then the ride's settings, then the
## devices, then the way that ends and keeps the ride, and last the way that ends and loses it,
## red and asking first. Leaving the application is not a way of the ride: it stands below the
## column, a small line of its own.
##
## The ride is paused by the core, which already waits with the clock, the samples, the video and
## the road, and frees the trainer of its resistance: the menu asks for nothing of the bike. The
## ride behind the card goes dark (`RideDim`), and the pause line is the dialog's own label, a
## row by itself under the title: nothing of it lies over a button (24.12, запись Claude 13:42).
##
## One way ends the ride and keeps it: «Finish and save». Two buttons did that before, and they
## differed only in where the rider landed - the summary over the ride, or the start page with
## the summary (R113); the rider asked for one point, and the app has it: the ride is recorded,
## and its summary opens on the start page (the difference is written in `OTCHET.md`, 24.12).

## The rider wants the ride to go on, and the menu closed.
signal resumed
## The rider wants the ride finished and saved: its summary opens, and the start page receives it
## (R113). The single way of ending a ride on purpose.
signal main_menu_requested
## The rider wants to leave the ride with nothing saved, confirmed.
signal quit_without_saving
## The rider wants to leave the app: the root screen asks about the ride, as closing the
## window does - quit and save, quit without saving, or stay.
signal app_quit_requested
## The ride's own settings were asked for: camera, difficulty, weather, the screen's numbers
## (R346), the way the panel's cell has always opened them.
signal settings_requested
## The devices were asked for: the window opens on its Connection sheet, where the trainer and
## the sensors are paired (R346).
signal connection_requested

var _finish: Button = Button.new()
var _app_exit: Button = Button.new()
var _quit: Button = Button.new()
var _settings: Button = Button.new()
var _connection: Button = Button.new()
## The first button of the column, and the way the dialog's keys take: Esc, Enter, Space and a
## click all go back to the ride, as раздел Г asks («повторный Esc = Продолжить»).
var _resume: Button = Button.new()
## The pause's own line, a row above the column of ways. The dialog's built-in label stands on
## the window and is left empty: two rows of a window's floor would lie over the ways, as the
## screenshot of 24.12 showed («строка «Заезд на паузе…» напечатана поверх кнопки»).
var _pause_line: Label = Label.new()
## The dialog's cancel, kept out of sight: the engine answers Esc through it, and the column's
## «Resume» is the word the rider reads (R346, п. Н: one name for one action).
var _footer_back: Button = Button.new()
## Asks before the recording is lost, as the ride settings' confirmation does.
var _confirm_quit: ConfirmationDialog = ConfirmationDialog.new()
## The menu asked for the ride's settings: closing them brings the menu back over the paused
## ride (22.12, раздел Г: «после закрытия настроек возвращаться в это меню»). The panel's cell
## opens the settings over a running ride, and that way leaves the ride running (R342).
var _settings_asked: bool = false


func _ready() -> void:
	theme = UiTheme.build()
	title = tr("Ride paused")
	# The engine's label keeps no row: the pause line is the menu's own, in the same column.
	dialog_text = ""
	get_label().hide()
	get_ok_button().hide()
	_footer_back = add_cancel_button("")
	_footer_back.hide()
	canceled.connect(_resumed)
	confirmed.connect(_resumed)
	min_size = Vector2i(420, 340)
	_build_actions()
	_confirm_quit.theme = theme
	_confirm_quit.title = tr("Quit without saving?")
	_confirm_quit.dialog_text = tr("This ride will not be saved. Quit?")
	_confirm_quit.ok_button_text = tr("Quit without saving")
	UiTheme.danger_button(_confirm_quit.get_ok_button())
	_confirm_quit.confirmed.connect(_quit_confirmed)
	add_child(_confirm_quit)


## The ways of the ride, in the asked order, in the dialog's own content box: the pause line
## stands above them, and a column of ways as tall as Ride settings' own (R48, 22.12 раздел Г).
func _build_actions() -> void:
	_pause_line.text = tr("The ride is paused: the clock, the video and the trainer wait.")
	_pause_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_line.add_theme_color_override("font_color", UiTheme.MUTED)
	_resume.text = tr("Resume")
	_resume.tooltip_text = tr("The ride goes on, and this menu closes")
	UiTheme.primary_button(_resume)
	_resume.pressed.connect(_resumed)
	_settings.text = tr("Settings")
	_settings.tooltip_text = tr("Camera, difficulty, weather, HUD")
	UiTheme.navigation_button(_settings)
	_settings.pressed.connect(
		func() -> void:
			_settings_asked = true
			hide()
			settings_requested.emit()
	)
	_connection.text = tr("Devices")
	_connection.tooltip_text = tr("The trainer and the sensors: five slots and a scan")
	UiTheme.navigation_button(_connection)
	_connection.pressed.connect(
		func() -> void:
			hide()
			connection_requested.emit()
	)
	# The one way that ends a ride on purpose: recorded, and its summary opens (R113).
	_finish.text = tr("Finish and save")
	_finish.tooltip_text = tr("The ride is recorded, and its summary opens")
	UiTheme.success_button(_finish)
	_finish.pressed.connect(
		func() -> void:
			hide()
			main_menu_requested.emit()
	)
	_quit.text = tr("Quit without saving")
	_quit.tooltip_text = tr("The ride ends, and nothing is kept")
	UiTheme.danger_button(_quit)
	_quit.pressed.connect(_ask_quit)
	# The dialog is a window: its Control children get the floor of the window, so the pause
	# line, the ways and the application's way out stand in one column of their own, framed by
	# the theme's margins (24.12, запись Claude 13:42: ничего не должно накладываться).
	var frame: MarginContainer = MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_constant_override("margin_left", 16)
	frame.add_theme_constant_override("margin_right", 16)
	frame.add_theme_constant_override("margin_top", 14)
	frame.add_theme_constant_override("margin_bottom", 14)
	add_child(frame)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", UiTheme.NEAR)
	frame.add_child(content)
	content.add_child(_pause_line)
	var actions: VBoxContainer = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	content.add_child(actions)
	for button: Button in [_resume, _settings, _connection, _finish, _quit]:
		button.custom_minimum_size.y = 48.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
	# Leaving the application is not a way of the ride: a small line below the column, out of
	# the row of the ride's own ways (22.12, раздел Г: «убрать из колонки в самый низ мелкой
	# строкой»). It asks the app's own way out, which speaks about the ride first.
	_app_exit.text = tr("Quit the application")
	_app_exit.flat = true
	_app_exit.focus_mode = Control.FOCUS_ALL
	_app_exit.add_theme_font_size_override("font_size", 12)
	_app_exit.pressed.connect(
		func() -> void:
			hide()
			app_quit_requested.emit()
	)
	var exit_row: CenterContainer = CenterContainer.new()
	exit_row.add_child(_app_exit)
	content.add_child(exit_row)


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
	_settings_asked = false
	hide()


## True once, when the settings the menu asked for are closed: the ride's screen brings the menu
## back over the paused ride.
func takes_settings_back() -> bool:
	var asked: bool = _settings_asked
	_settings_asked = false
	return asked


## Opens the menu over the paused ride, with the way back to it focused.
func open() -> void:
	dismiss()
	UiScale.popup(self, Vector2i(420, 340))
	_resume.grab_focus()


func _resumed() -> void:
	hide()
	_settings_asked = false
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
