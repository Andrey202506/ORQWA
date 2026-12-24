class_name RideDock
extends VBoxContainer
## The ride's controls in the bottom left corner, laid one over the other by this container
## (24.12, п. 10): the corner's row with «МЕНЮ» and the two steps of the effort, the camera's
## row of the 3D view, and the tools' row that was the ride bar, with the simulation's speeds.
## Before these three stood on their own anchors and leaned on each other's tops, so on the 3D
## track the camera's row lay over the corner's steps; now the container stacks them and nothing
## sits on anything. The words, the asks and the keys are the ones the rider has always had.

# ---------------------------------------------------------------- the tools' asks (the bar's)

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
## The tools were folded away, or unfolded.
signal folded_changed(folded: bool)

# ---------------------------------------------------------------- the corner's asks

## The ride's menu was asked for: the pause and the menu are one action (R342).
signal menu_requested
## The trainer should be asked a step harder (1) or easier (-1) (#139).
signal difficulty_stepped(step: int)
## The view should turn to its next camera, as the keyboard's C does.
signal turn_requested

# ---------------------------------------------------------------- the camera row's asks

## The next camera was asked for (C).
signal camera_requested
## The camera should go `step` sides round the rider, positive towards their right
## (Shift + left / right).
signal orbit_requested(step: int)
## The camera should come `step` distances nearer (negative) or go further (Shift + up / down).
signal distance_requested(step: int)

## The tools' icons, drawn at this size.
const ICON: int = 20
## The simulation's speeds the tools offer.
const TIME_SCALES: Array[float] = [1.0, 2.0, 5.0, 10.0, 20.0]
## The seconds the pointer may keep quiet before the corner's row goes away.
const HIDE_SECONDS: float = 5.0

## Folded away to its corner: only the chevron of the tools shows.
var folded: bool = false:
	set(value):
		folded = value
		_tools.visible = not folded
		_fold.icon = UiIcons.texture("unfold" if folded else "fold", ICON)
		_fold.tooltip_text = tr("Show the controls") if folded else tr("Fold the controls away")

## The corner's row is shown while the pointer has moved of late, and hidden when it has rested
## (R346).
var awake: bool = false:
	set(value):
		awake = value
		_corner.visible = value
		if value:
			_quiet = 0.0

## The ride has ended, or the compact overlay took the screen: the corner keeps away, pointer
## or not (R346).
var frozen: bool = false

var _corner: HBoxContainer = HBoxContainer.new()
var _menu: RideMenuButton = RideMenuButton.new()
var _steps: RideEffortSteps = RideEffortSteps.new()
var _turn: Button = Button.new()
var _camera_panel: PanelContainer = PanelContainer.new()
var _camera: HBoxContainer = HBoxContainer.new()
var _tools_panel: PanelContainer = PanelContainer.new()
var _row: HBoxContainer = HBoxContainer.new()
var _fold: Button = Button.new()
var _tools: HBoxContainer = HBoxContainer.new()
var _settings: Button = Button.new()
var _group: Button = Button.new()
var _microphone: Button = Button.new()
var _overlay: Button = Button.new()
var _fullscreen: Button = Button.new()
var _fullscreen_on: bool = false
var _pause: Button = Button.new()
var _back: Button = Button.new()
var _simulation: HBoxContainer = HBoxContainer.new()
var _speed_buttons: Array[Button] = []
var _quiet: float = HIDE_SECONDS
var _hovered: bool = false


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The corner's row: the orange word, the two steps of the effort, the turn of the view. It
	# lets the pointer through, so the map under it stays clickable (R346).
	_corner.add_theme_constant_override("separation", UiTheme.NEAR)
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corner)
	_menu.menu_requested.connect(menu_requested.emit)
	_corner.add_child(_menu)
	_steps.stepped.connect(difficulty_stepped.emit)
	_corner.add_child(_steps)
	UiTheme.tool_button(_turn, "camera", tr("Turn the view to the next camera (C)"))
	_turn.pressed.connect(turn_requested.emit)
	_corner.add_child(_turn)
	# The camera's row, for riders with a mouse or a touch screen rather than a keyboard at
	# hand (R276): the next camera, round the rider to their left or right, nearer and further.
	_camera_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_camera_panel.add_theme_stylebox_override("panel", UiTheme.bar())
	add_child(_camera_panel)
	_camera.add_theme_constant_override("separation", 2)
	_camera_panel.add_child(_camera)
	_camera_button("camera", tr("Next camera (C)"), camera_requested.emit)
	_camera_button(
		"orbit_left",
		tr("Camera round to the left (Shift + ←); in first person, look right"),
		orbit_requested.emit.bind(-1)
	)
	_camera_button(
		"orbit_right",
		tr("Camera round to the right (Shift + →); in first person, look left"),
		orbit_requested.emit.bind(1)
	)
	_camera_button(
		"nearer", tr("Camera nearer, or look up (Shift + ↑)"), distance_requested.emit.bind(-1)
	)
	_camera_button(
		"further",
		tr("Camera further away, or look down (Shift + ↓)"),
		distance_requested.emit.bind(1)
	)
	# The tools' row: the settings, the group ride (#431) and its microphone (R194), the
	# overlay, full screen and the menu of the paused ride, and the simulation's speeds when the
	# ride is simulated (#189).
	_tools_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_tools_panel.add_theme_stylebox_override("panel", UiTheme.bar())
	add_child(_tools_panel)
	_row.add_theme_constant_override("separation", 4)
	_tools_panel.add_child(_row)
	UiTheme.tool_button(_fold, "fold", "")
	_fold.pressed.connect(_toggle_fold)
	_row.add_child(_fold)
	_tools.add_theme_constant_override("separation", 4)
	_row.add_child(_tools)
	UiTheme.tool_button(
		_settings, "cog", tr("Camera, difficulty, weather, HUD; finish or abort (keyboard: S)")
	)
	_settings.pressed.connect(settings_requested.emit)
	_tools.add_child(_settings)
	UiTheme.tool_button(
		_group, "group", tr("Group Rides: riders, voice chat, shared workout, leaving")
	)
	_group.pressed.connect(group_requested.emit)
	_group.hide()
	_tools.add_child(_group)
	UiTheme.tool_button(_microphone, "microphone", tr("Turn your microphone off"))
	_microphone.pressed.connect(microphone_requested.emit)
	_microphone.hide()
	_tools.add_child(_microphone)
	UiTheme.tool_button(
		_overlay, "overlay", tr("Only the HUD, on top of other windows, e.g. over a video (O)")
	)
	_overlay.pressed.connect(overlay_requested.emit)
	_tools.add_child(_overlay)
	UiTheme.tool_button(_fullscreen, "fullscreen", tr("Full screen (F11)"))
	_fullscreen.pressed.connect(fullscreen_requested.emit)
	_tools.add_child(_fullscreen)
	UiTheme.tool_button(
		_pause,
		"pause",
		tr("Pause the ride and open its menu: resume, finish, save or quit (Esc or P)")
	)
	_pause.pressed.connect(pause_requested.emit)
	_tools.add_child(_pause)
	UiTheme.tool_button(_back, "back", tr("Back"))
	_back.pressed.connect(back_requested.emit)
	_back.hide()
	_tools.add_child(_back)
	_simulation.add_theme_constant_override("separation", 4)
	_simulation.add_child(VSeparator.new())
	var caption: Label = UiTheme.caption(tr("Simulation"))
	caption.mouse_filter = Control.MOUSE_FILTER_STOP
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.tooltip_text = tr(
		"Click the map or profile to jump · + / − speed · C: free camera, Shift + arrows or mouse to look"
	)
	_simulation.add_child(caption)
	var group: ButtonGroup = ButtonGroup.new()
	for scale: float in TIME_SCALES:
		var button: Button = Button.new()
		button.text = "%d×" % roundi(scale)
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.tooltip_text = tr("Simulation speed")
		button.pressed.connect(speed_chosen.emit.bind(scale))
		_simulation.add_child(button)
		_speed_buttons.append(button)
	_simulation.hide()
	_tools.add_child(_simulation)
	# No parent container shrinks this corner-anchored panel when controls disappear.
	minimum_size_changed.connect(_fit_controls)
	folded = false
	awake = false


func _ready() -> void:
	_show_fullscreen()


func _process(delta: float) -> void:
	# A mode change need not resize the window, e.g. when it already fills the screen.
	if FullScreen.is_on(get_window()) != _fullscreen_on:
		_show_fullscreen()
	# Resting a while puts the corner's row away (R346); a hover keeps it.
	if awake and not _hovered:
		_quiet += delta
		if _quiet >= HIDE_SECONDS:
			awake = false


func _input(event: InputEvent) -> void:
	# The pointer's motion wakes the corner's row.
	if not frozen and event is InputEventMouseMotion:
		awake = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_fullscreen()
	elif what == NOTIFICATION_MOUSE_ENTER:
		_hovered = true
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hovered = false


## The corner's row wakes with the pointer; the ride's own buttons are always where they were.
func _show_fullscreen() -> void:
	var on: bool = FullScreen.is_on(get_window())
	_fullscreen_on = on
	_fullscreen.icon = UiIcons.texture("windowed" if on else "fullscreen", ICON)
	_fullscreen.tooltip_text = (
		tr("Exit full screen (Esc or F11)") if on else tr("Full screen (F11)")
	)


func _toggle_fold() -> void:
	folded = not folded
	folded_changed.emit(folded)


func _fit_controls() -> void:
	var bottom: float = position.y + size.y
	reset_size()
	position.y = bottom - size.y


# ------------------------------------------------------------------ what the ride tells the dock


## The camera's row is shown for a ride with a world to look at, and away on video (R276).
func show_camera(shown: bool) -> void:
	_camera_panel.visible = shown


## Shows the simulation's speeds, or hides them.
func set_simulating(simulating: bool) -> void:
	_simulation.visible = simulating


## Marks the speed in effect.
func show_speed(scale: float) -> void:
	for i: int in range(_speed_buttons.size()):
		_speed_buttons[i].set_pressed_no_signal(is_equal_approx(TIME_SCALES[i], scale))


## Shows the pause button while a ride is under way, or hides it.
func show_pause(shown: bool) -> void:
	_pause.visible = shown


## Shows the ride as paused (play to go on) or as going (pause).
func show_paused(paused: bool) -> void:
	_pause.icon = UiIcons.texture("play" if paused else "pause", ICON)
	_pause.tooltip_text = (
		tr("Resume the ride and close its menu (Esc or P)")
		if paused
		else tr("Pause the ride and open its menu: resume, finish, save or quit (Esc or P)")
	)


## Shows the group ride's button while riding in a group, or hides it.
func show_group(shown: bool) -> void:
	_group.visible = shown


## Shows the microphone button while in group voice, struck through while the microphone is
## off (R194); hidden otherwise.
func show_microphone(shown: bool, on: bool) -> void:
	_microphone.visible = shown
	_microphone.icon = (
		UiIcons.texture("microphone", ICON)
		if on
		else UiIcons.texture("microphone_off", ICON, UiTheme.DANGER)
	)
	_microphone.tooltip_text = (
		tr("Turn your microphone off") if on else tr("Turn your microphone on")
	)


## Shows the settings button, or hides it (once the ride is over).
func show_settings(shown: bool) -> void:
	_settings.visible = shown


## Shows the way back when a ride recorded nothing and has no summary.
func show_back(shown: bool) -> void:
	_back.visible = shown


## The percent the corner counts now: the effort's share, between its two steps.
func show_level(percent: float) -> void:
	_steps.show_level(percent)


## The word the two steps reach for: the grade on the trainer, or the plan's power (ERG).
func show_effort(power: bool) -> void:
	_steps.show_effort(power)


## At the scale's edges the step that has nowhere left to go is put away (22.12, п. 7).
func show_edges(at_floor: bool, at_ceiling: bool) -> void:
	_steps.show_edges(at_floor, at_ceiling)


func _camera_button(icon: String, tooltip: String, action: Callable) -> void:
	var button: Button = Button.new()
	# Tighter than the tools' buttons, so the row stays small.
	UiTheme.tool_button(button, icon, tooltip, 16)
	for state: String in ["normal", "hover", "pressed"]:
		(button.get_theme_stylebox(state) as StyleBoxFlat).set_content_margin_all(5.0)
	button.pressed.connect(action)
	_camera.add_child(button)
