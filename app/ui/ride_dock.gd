class_name RideDock
extends Control
## The ride's actions in one panel at the bottom center, the same look on a video course, in the
## 3D world and in a workout (22.12, п. 10; the plan of 24.12). At rest the panel is away and
## only a small arrow shows that it can be called. A click on the strip along the bottom center,
## or on the arrow, brings the panel up; a second click, Esc, or five seconds without the
## pointer's motion puts it away. The corner of the screen keeps a single orange «Menu» button,
## which the ride screen owns: nothing else stands in that corner.
##
## The asks are the ride's own, taken from the ride bar (#189), the camera's row (R276) and the
## corner's row of the effort and the turn (R346, 22.12 п. 7): nothing new rides here, and every
## key a rider used keeps working. The cells are big marks with the word under them, as a hand
## on a touch screen needs.

# ---------------------------------------------------- the asks, as the screen hears them

## The settings were asked for (S).
signal settings_requested
## The group ride's riders, voice and shared controls were asked for (#431).
signal group_requested
## The rider's microphone in group voice should switch on or off (R194).
signal microphone_requested
## The overlay was asked for (O).
signal overlay_requested
## Full screen or a window was asked for (F11, #376).
signal fullscreen_requested
## The ride should pause and its menu open, or go on with it and close the menu (Esc or P): the
## pause and the menu are one action.
signal pause_requested
## The way back was asked for after a ride recorded nothing.
signal back_requested
## A simulation speed was chosen.
signal speed_chosen(scale: float)
## The trainer should be asked a step harder (1) or easier (-1) (#139).
signal difficulty_stepped(step: int)
## The next camera was asked for (C).
signal camera_requested
## The camera should go `step` sides round the rider, positive towards their right
## (Shift + left / right).
signal orbit_requested(step: int)
## The camera should come `step` distances nearer (negative) or go further (Shift + up / down).
signal distance_requested(step: int)
## The panel came up, or was put away; `folded` is the word the ride keeps in its profile
## (`ride_bar_folded`, #189).
signal folded_changed(folded: bool)

## The panel's marks, drawn big: a hand on a touch screen hits them (п. 10).
const ICON: int = 28
## The camera row's marks, kept small as the row of R276 was.
const CAMERA_ICON: int = 30
## The simulation's speeds the panel offers.
const TIME_SCALES: Array[float] = [1.0, 2.0, 5.0, 10.0, 20.0]
## The seconds without the pointer's motion after which the panel puts itself away (п. 10).
const HIDE_SECONDS: float = 5.0
## The height of the strip along the bottom center that opens the panel by a click.
const STRIP_HEIGHT: float = 72.0
## The strip's width, as wide as the widest panel the cells make.
const STRIP_WIDTH: float = 560.0

## The panel is put away: only the arrow shows. The ride's saved word `ride_bar_folded` is this
## state of the controls the rider left behind (#189).
var folded: bool = true:
	set(value):
		folded = value
		_panel.visible = not value
		# The arrow points up to call the panel out, and down to put it away (24.12, запись
		# Claude 15:15, п. 5).
		_arrow.icon = UiIcons.texture("up" if value else "down", 22, UiTheme.RIDE_TEXT)
		_arrow.tooltip_text = (
			tr("Open the ride's controls") if value else tr("Hide the ride's controls")
		)

## The ride has ended, or the compact overlay took the screen: the panel and its arrow keep
## away, pointer or not (R346).
var frozen: bool = false:
	set(value):
		frozen = value
		if value:
			folded = true
		visible = not value

var _strip: Control = Control.new()
var _stack: VBoxContainer = VBoxContainer.new()
var _arrow: Button = Button.new()
var _panel: PanelContainer = PanelContainer.new()
## The darkening the ride's menu stands on, kept with the panel: the panel knows the ride's
## pause (22.12, раздел Г: «фон затемнён»).
var _dim: RideDim = RideDim.new()
## The row of the simulated ride's speeds, standing above the panel (#53, 24.12 Claude 13:42).
var _sim_panel: PanelContainer = PanelContainer.new()
var _cells: HBoxContainer = HBoxContainer.new()
var _camera: HBoxContainer = HBoxContainer.new()
var _simulation: HBoxContainer = HBoxContainer.new()
var _speed_buttons: Array[Button] = []
var _pause: Button = Button.new()
var _pause_cell: VBoxContainer = VBoxContainer.new()
var _settings: Button = Button.new()
var _settings_cell: VBoxContainer = VBoxContainer.new()
var _camera_button: Button = Button.new()
var _camera_cell: VBoxContainer = VBoxContainer.new()
var _overlay: Button = Button.new()
var _overlay_cell: VBoxContainer = VBoxContainer.new()
var _fullscreen: Button = Button.new()
var _fullscreen_cell: VBoxContainer = VBoxContainer.new()
var _group: Button = Button.new()
var _group_cell: VBoxContainer = VBoxContainer.new()
var _microphone: Button = Button.new()
var _microphone_cell: VBoxContainer = VBoxContainer.new()
var _back: Button = Button.new()
var _back_cell: VBoxContainer = VBoxContainer.new()
var _steps: RideEffortSteps = RideEffortSteps.new()
var _effort_cell: VBoxContainer = VBoxContainer.new()
var _effort_word: Label = Label.new()
var _fullscreen_on: bool = false
var _quiet: float = HIDE_SECONDS
var _hovered: bool = false
var _camera_row: bool = false
## Whether there is a world to look at: on a video course the «Camera» cell has no part to play
## (R276, п. 10).
var _camera_available: bool = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	# The strip along the bottom center: a click there brings the panel up (п. 10). It is the
	# first child, so the panel over it takes clicks first.
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	# The strip is a band in the middle of the floor, not a line across the screen: the corner
	# with the ride's word keeps its room to the last pixel (22.12, п. 10; the local Godot
	# caught the wide band lying over the corner, 24.12).
	_strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_strip.offset_left = -STRIP_WIDTH / 2.0
	_strip.offset_right = STRIP_WIDTH / 2.0
	_strip.offset_top = -STRIP_HEIGHT
	_strip.offset_bottom = 0.0
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.gui_input.connect(_strip_input)
	add_child(_strip)
	# The panel and its arrow stand one over the other, centered on the strip.
	_stack.add_theme_constant_override("separation", 6)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_stack)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", RideStyle.bar_dense())
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# The speeds of a ride simulated without a trainer stand in their own row above the panel,
	# and only with a fake trainer (#53, #189; 24.12, запись Claude 13:42, п. 3).
	_sim_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	# The row of speeds stands on a dark plate of its own, as the day's palette lays the plate
	# out (24.12, запись Claude 17:35, п. 5).
	_sim_panel.add_theme_stylebox_override("panel", RideStyle.strip())
	_sim_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sim_panel.visible = false
	_stack.add_child(_sim_panel)
	_stack.add_child(_panel)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	_panel.add_child(rows)
	# The camera's row opens ABOVE the cells, and the cells do not jump: the panel stands on the
	# arrow, and a new row pushes its top up (24.12, запись Claude 13:42, п. 2).
	_camera.add_theme_constant_override("separation", 2)
	_camera.alignment = BoxContainer.ALIGNMENT_CENTER
	_camera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camera.visible = false
	rows.add_child(_camera)
	_cells.add_theme_constant_override("separation", UiTheme.NEAR)
	_cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(_cells)
	_pause_cell = _cell(
		_pause,
		"pause",
		tr("Pause"),
		tr("Pause the ride and open its menu: resume, finish, save or quit (Esc or P)"),
		pause_requested.emit
	)
	_settings_cell = _cell(
		_settings,
		"cog",
		tr("Settings"),
		tr("Camera, difficulty, weather, HUD; finish or abort (keyboard: S)"),
		settings_requested.emit
	)
	_camera_cell = _cell(
		_camera_button,
		"camera",
		tr("Camera"),
		tr("Camera: the next view (C), and the row of turning and distance - only in the 3D world"),
		_camera_row_toggled
	)
	_camera_button.toggle_mode = true
	_overlay_cell = _cell(
		_overlay,
		"overlay",
		tr("Over windows"),
		tr("Only the HUD, on top of other windows, e.g. over a video (O)"),
		overlay_requested.emit
	)
	_fullscreen_cell = _cell(
		_fullscreen,
		"fullscreen",
		tr("Full screen"),
		tr("Full screen (F11)"),
		fullscreen_requested.emit
	)
	_group_cell = _cell(
		_group,
		"group",
		tr("Group"),
		tr("Group Rides: riders, voice chat, shared workout, leaving"),
		group_requested.emit
	)
	_microphone_cell = _cell(
		_microphone,
		"microphone",
		tr("Microphone"),
		tr("Turn your microphone off"),
		microphone_requested.emit
	)
	_back_cell = _cell(_back, "back", tr("Back"), tr("Back"), back_requested.emit)
	_back_cell.hide()
	_group_cell.hide()
	_microphone_cell.hide()
	# The two steps of the effort stand in the panel with the word they reach for (22.12, п. 7):
	# the grade on the trainer, the plan's power in a step that asks watts straight.
	_effort_word.text = tr("Load")
	# The two steps of the load stand as tall as the cells' marks, so the word under them keeps
	# the same line as the other words (24.12, запись Claude 15:15, п. 6).
	_steps.custom_minimum_size = Vector2(0, 48)
	_effort_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_effort_word.add_theme_font_override("font", UiTheme.font_regular())
	_effort_word.add_theme_font_size_override("font_size", UiTheme.HINT)
	_effort_word.add_theme_color_override("font_color", UiTheme.RIDE_TEXT)
	_steps.mouse_filter = Control.MOUSE_FILTER_STOP
	_steps.hide_caption()
	_effort_cell.add_theme_constant_override("separation", 2)
	_effort_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_effort_cell.add_child(_steps)
	_effort_cell.add_child(_effort_word)
	_cells.add_child(_effort_cell)
	_steps.stepped.connect(difficulty_stepped.emit)
	_camera_mark("camera", tr("Next camera (C)"), camera_requested.emit)
	_camera_mark(
		"orbit_left",
		tr("Camera round to the left (Shift + ←); in first person, look right"),
		orbit_requested.emit.bind(-1)
	)
	_camera_mark(
		"orbit_right",
		tr("Camera round to the right (Shift + →); in first person, look left"),
		orbit_requested.emit.bind(1)
	)
	_camera_mark(
		"nearer", tr("Camera nearer, or look up (Shift + ↑)"), distance_requested.emit.bind(-1)
	)
	_camera_mark(
		"further",
		tr("Camera further away, or look down (Shift + ↓)"),
		distance_requested.emit.bind(1)
	)
	# The simulation's speeds, when a ride is simulated without a trainer (#53, #189).
	_simulation.add_theme_constant_override("separation", 4)
	_simulation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sim_panel.add_child(_simulation)
	var speeds: Label = UiTheme.caption(tr("Simulation"), true)
	speeds.mouse_filter = Control.MOUSE_FILTER_STOP
	speeds.tooltip_text = tr(
		"Click the map or profile to jump · + / − speed · C: free camera, Shift + arrows or mouse to look"
	)
	_simulation.add_child(speeds)
	var chosen: ButtonGroup = ButtonGroup.new()
	for scale: float in TIME_SCALES:
		var button: Button = Button.new()
		button.text = "%d×" % roundi(scale)
		button.toggle_mode = true
		button.button_group = chosen
		button.focus_mode = Control.FOCUS_NONE
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.tooltip_text = tr("Simulation speed")
		button.pressed.connect(speed_chosen.emit.bind(scale))
		RideStyle.ride_chip(button)
		_simulation.add_child(button)
		_speed_buttons.append(button)
	# The arrow that calls the panel up, and puts it away again.
	_arrow.mouse_filter = Control.MOUSE_FILTER_STOP
	_arrow.focus_mode = Control.FOCUS_NONE
	_arrow.custom_minimum_size = Vector2(48, 48)
	_arrow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_arrow.add_theme_stylebox_override("normal", UiTheme.icon_button(Color(0, 0, 0, 0.45)))
	_arrow.add_theme_stylebox_override("hover", UiTheme.icon_button(Color(1, 1, 1, 0.16)))
	_arrow.add_theme_stylebox_override("pressed", UiTheme.icon_button(Color(UiTheme.ACCENT, 0.85)))
	_arrow.pressed.connect(toggle)
	_stack.add_child(_arrow)
	# The panel starts away: the rider calls it (п. 10). The ride screen reads the saved word
	# `ride_bar_folded` and folds the panel as the rider left the bar (#189).
	folded = true


func _ready() -> void:
	_show_fullscreen()


func _process(delta: float) -> void:
	# A mode change need not resize the window, e.g. when it already fills the screen.
	if FullScreen.is_on(get_window()) != _fullscreen_on:
		_show_fullscreen()
	if folded:
		return
	# The panel puts itself away five seconds after the pointer stopped moving; a hand resting
	# on it keeps it (п. 10).
	if _hovered:
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet >= HIDE_SECONDS:
		close()


func _input(event: InputEvent) -> void:
	if frozen or folded:
		return
	if event is InputEventMouseMotion:
		# The pointer's motion keeps the panel awake (п. 10).
		_quiet = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_fullscreen()
	elif what == NOTIFICATION_MOUSE_ENTER:
		_hovered = true
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hovered = false


# ------------------------------------------------------------------ opening and putting away


## The panel came up.
func open() -> void:
	if folded:
		folded = false
		_quiet = 0.0
		folded_changed.emit(false)


## The panel went away: the camera's row goes with it.
func close() -> void:
	if not folded:
		_camera_row = false
		_camera.visible = false
		_camera_button.set_pressed_no_signal(false)
		folded = true
		folded_changed.emit(true)


## The panel comes up, or puts itself away: the arrow, the strip along the bottom center and
## the key A all take this (22.12, п. 10).
func toggle() -> void:
	if folded:
		open()
	else:
		close()


## Fills the ride's screen and is added to it: the panel spreads over the whole view and lets
## the pointer through, so the map under it stays clickable (22.12, п. 10).
func spread_over(screen: Control) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(self)


func _strip_input(event: InputEvent) -> void:
	# `pressed` belongs to a mouse button, not to any input event (4.7 reads the typed
	# parameter strictly): the event is taken as a button first (24.12, Claude 14:50).
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		toggle()


func _camera_row_toggled() -> void:
	if not _camera_available:
		return
	_camera_row = not _camera_row
	_camera.visible = _camera_row


# ------------------------------------------------------------------ what the ride tells the panel


## The panel is laid for the kind of ride: a video course has no camera cell (п. 10), a workout
## on its own asks the plan's power, a group ride adds its riders and the microphone (#431,
## R194), a ride simulated without a trainer - the speeds (#53).
func set_mode(video: bool, workout: bool, simulating: bool) -> void:
	set_camera_available(not video)
	_sim_panel.visible = simulating
	_effort_word.text = tr("Plan power") if workout else tr("Load")
	_steps.show_effort(workout)


## The camera's cell and its row belong to a ride with a world to look at (R276, п. 10).
func set_camera_available(shown: bool) -> void:
	_camera_available = shown
	_camera_cell.visible = shown
	if not shown:
		_camera_row = false
		_camera.visible = false
		_camera_button.set_pressed_no_signal(false)


## The group ride's cell shows while riding in a group (#431).
func show_group(shown: bool) -> void:
	_group_cell.visible = shown


## The room the panel takes on the screen, in the screen's own coordinates: the ride's blocks
## are asked not to lie under it (22.12, п. 10). The dock spreads over the whole view, so its
## own rect says nothing.
func panel_rect() -> Rect2:
	return _panel.get_global_rect()


## The arrow's room, for the same asking.
func arrow_rect() -> Rect2:
	return _arrow.get_global_rect()


## The row of the simulated ride's speeds, for the same asking (24.12, Claude 13:42, п. 3).
func sim_rect() -> Rect2:
	return _sim_panel.get_global_rect()


## The microphone shows in group voice, struck through while it is off (R194).
func show_microphone(shown: bool, on: bool) -> void:
	_microphone_cell.visible = shown
	_microphone.icon = (
		UiIcons.texture("microphone", ICON)
		if on
		else UiIcons.texture("microphone_off", ICON, UiTheme.RIDE_TEXT)
	)
	_microphone.tooltip_text = (
		tr("Turn your microphone off") if on else tr("Turn your microphone on")
	)


## Shows the settings cell, or hides it (once the ride is over).
func show_settings(shown: bool) -> void:
	_settings_cell.visible = shown


## Shows the way back when a ride recorded nothing and has no summary.
func show_back(shown: bool) -> void:
	_back_cell.visible = shown


## Shows the pause cell while a ride is under way, or hides it.
func show_pause(shown: bool) -> void:
	_pause_cell.visible = shown


## Shows the ride as paused (play to go on) or as going (pause).
func show_paused(paused: bool) -> void:
	_pause.icon = UiIcons.texture("play" if paused else "pause", ICON, UiTheme.RIDE_TEXT)
	_pause.tooltip_text = (
		tr("Resume the ride and close its menu (Esc or P)")
		if paused
		else tr("Pause the ride and open its menu: resume, finish, save or quit (Esc or P)")
	)
	(_pause_cell.get_child(1) as Label).text = tr("Resume") if paused else tr("Pause")


## The ride's menu stands over the darkened ride (22.12, раздел Г: «фон затемнён»); a pause the
## remote took leaves the view bright, so the ride's screen asks for the darkening itself.
func show_dim(on: bool) -> void:
	_dim.visible = on


## Marks the speed in effect.
func show_speed(scale: float) -> void:
	for i: int in range(_speed_buttons.size()):
		_speed_buttons[i].set_pressed_no_signal(is_equal_approx(TIME_SCALES[i], scale))


## The percent the panel counts now: the effort's share, between its two steps.
func show_level(percent: float) -> void:
	_steps.show_level(percent)


## The word the two steps reach for: the grade on the trainer, or the plan's power (ERG).
func show_effort(power: bool) -> void:
	_effort_word.text = tr("Plan power") if power else tr("Load")


## At the scale's edges the step that has nowhere left to go is put away (22.12, п. 7).
func show_edges(at_floor: bool, at_ceiling: bool) -> void:
	_steps.show_edges(at_floor, at_ceiling)


func _show_fullscreen() -> void:
	var on: bool = FullScreen.is_on(get_window())
	_fullscreen_on = on
	_fullscreen.icon = UiIcons.texture("windowed" if on else "fullscreen", ICON, UiTheme.RIDE_TEXT)
	_fullscreen.tooltip_text = (
		tr("Exit full screen (Esc or F11)") if on else tr("Full screen (F11)")
	)


## A cell of the panel: the mark big enough for a hand, and the word under it (п. 10). The cell
## hides as one, so a word never stands without its mark.
func _cell(
	button: Button, icon: String, word_text: String, tip: String, action: Callable
) -> VBoxContainer:
	RideStyle.tool_button(button, icon, tip, ICON)
	# The cells of the ride's panel stand as blue blocks with white marks (24.12, TSVETA.md).
	RideStyle.cell_button(button)
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(64, 48)
	# The mark stands in the middle of its cell, over its word (24.12, запись Claude 15:15, п. 6).
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The box of the mark is shrunk to its own width and centred in the cell, so a wide word
	# under it cannot pull the mark aside (24.12, запись Claude 16:20, п. 3).
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	var word: Label = Label.new()
	word.text = word_text
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.add_theme_font_override("font", UiTheme.font_regular())
	word.add_theme_font_size_override("font_size", UiTheme.HINT)
	word.add_theme_color_override("font_color", UiTheme.RIDE_TEXT)
	var cell: VBoxContainer = VBoxContainer.new()
	cell.add_theme_constant_override("separation", 2)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(button)
	cell.add_child(word)
	_cells.add_child(cell)
	return cell


func _camera_mark(icon: String, tooltip: String, action: Callable) -> void:
	var button: Button = Button.new()
	RideStyle.tool_button(button, icon, tooltip, CAMERA_ICON)
	# The marks of turning and distance are struck on the move: the press area is not smaller
	# than a thumb (24.12, запись Claude 15:15, п. 7).
	button.custom_minimum_size = Vector2(44, 44)
	for state: String in ["normal", "hover", "pressed"]:
		(button.get_theme_stylebox(state) as StyleBoxFlat).set_content_margin_all(5.0)
	button.pressed.connect(action)
	_camera.add_child(button)
