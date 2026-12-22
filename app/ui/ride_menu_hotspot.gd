class_name RideMenuHotspot
extends Control
## The way into a ride's menu, in the bottom left corner, out of the rider's way until the
## pointer moves (R346): the view stays whole, and the ride's saving, its effort and its camera
## are one click away whenever the hand comes to rest in the corner. The layer goes away again a
## few seconds after the pointer stops moving, as the ride's bar folds itself away (#189).

## The ride's menu was asked for: the pause and the menu are one action (R342).
signal menu_requested
## The trainer should be asked a step harder (1) or easier (−1) (#139).
signal difficulty_stepped(step: int)
## The view should turn to its next camera, as the keyboard's C does.
signal camera_requested

## The seconds the pointer may keep quiet before the layer goes away.
const HIDE_SECONDS: float = 5.0
## The rider's scale of the trainer's effort (22.12, п. 7): at its edges the step that has
## nowhere left to go is put away, so the rider does not press at a wall.
const SCALE_FLOOR: float = 50.0
## The hardest share of the effort the rider may ask for.
const SCALE_CEIL: float = 150.0

## The row is shown while the pointer has moved of late, and hidden when it has rested.
var awake: bool = false:
	set(value):
		awake = value
		visible = value
		if value:
			_quiet = 0.0

## The ride has ended, or the compact overlay took the screen: the corner keeps away, pointer
## or not (R346).
var frozen: bool = false

var _row: HBoxContainer = HBoxContainer.new()
var _menu: Button = Button.new()
var _caption: Label = Label.new()
var _easier: Button = Button.new()
var _level: Label = Label.new()
var _harder: Button = Button.new()
var _turn: Button = Button.new()
var _quiet: float = HIDE_SECONDS
var _hovered: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(430, 46)
	_row.add_theme_constant_override("separation", UiTheme.NEAR)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_menu.text = tr("Menu")
	_menu.focus_mode = Control.FOCUS_NONE
	_menu.add_theme_font_override("font", UiTheme.font_semibold())
	_menu.add_theme_font_size_override("font_size", UiTheme.BODY)
	_menu.add_theme_color_override("font_color", UiTheme.ON_ACCENT)
	_menu.add_theme_color_override("font_hover_color", UiTheme.ON_ACCENT)
	_menu.add_theme_color_override("font_pressed_color", UiTheme.ON_ACCENT)
	_menu.pressed.connect(menu_requested.emit)
	_row.add_child(_menu)
	# The word that says what the two steps reach for: on the trainer it is the road's grade
	# that the rider feels (22.12, п. 7), not the speed and not the power.
	_caption.text = tr("Trainer grade")
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", UiTheme.font_regular())
	_caption.add_theme_font_size_override("font_size", UiTheme.HINT)
	_caption.add_theme_color_override("font_color", UiTheme.MUTED)
	_row.add_child(_caption)
	_easier.text = "−"
	_easier.tooltip_text = tr("Easier: the trainer pushes less (E)")
	_easier.pressed.connect(func() -> void: difficulty_stepped.emit(-1))
	_row.add_child(_easier)
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level.custom_minimum_size.x = 46
	_level.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_row.add_child(_level)
	_harder.text = "+"
	_harder.tooltip_text = tr("Harder: the trainer pushes more (H)")
	_harder.pressed.connect(func() -> void: difficulty_stepped.emit(1))
	_row.add_child(_harder)
	_turn.icon = UiIcons.texture("camera", RideBar.ICON)
	_turn.tooltip_text = tr("Turn the view to the next camera (C)")
	_turn.pressed.connect(camera_requested.emit)
	_row.add_child(_turn)
	for button: Button in [_easier, _harder, _turn]:
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(34, 34)
		button.add_theme_stylebox_override("normal", UiTheme.icon_button(Color(0, 0, 0, 0.45)))
		button.add_theme_stylebox_override("hover", UiTheme.icon_button(Color(1, 1, 1, 0.16)))
		button.add_theme_stylebox_override(
			"pressed", UiTheme.icon_button(Color(UiTheme.ACCENT, 0.85))
		)
	# The two steps of the effort read as signs, not as menu words: bold, a size up, in a square
	# the mock's round steps have (R346).
	for step: Button in [_easier, _harder]:
		step.add_theme_font_override("font", UiTheme.font_semibold())
		step.add_theme_font_size_override("font_size", UiTheme.SECTION)
	_level.add_theme_font_override("font", UiTheme.font_semibold())
	_level.add_theme_font_size_override("font_size", UiTheme.BODY)
	_menu.add_theme_stylebox_override("normal", _corner_box())
	_menu.add_theme_stylebox_override("hover", _corner_box())
	_menu.add_theme_stylebox_override("pressed", _corner_box())
	awake = false


## The percent the corner counts now: the effort's share, between its two steps.
func show_level(percent: float) -> void:
	_level.text = "%d %%" % roundi(percent)


## The word the two steps reach for: the grade on the trainer, or the plan's power in a step
## where the power is asked for straight (ERG) - there the grade has no part to play, and the
## rider is told which of the two the buttons move (22.12, п. 7).
func show_effort(power: bool) -> void:
	_caption.text = tr("Power of the plan") if power else tr("Trainer grade")


## At the scale's edges the step that has nowhere left to go is put away, so the rider does not
## press at a wall (22.12, п. 7). Where the steps are not the scale's - a plan's power, whose
## steps are the plan's own - both stay open.
func show_edges(at_floor: bool, at_ceiling: bool) -> void:
	_easier.disabled = at_floor
	_harder.disabled = at_ceiling


func _input(event: InputEvent) -> void:
	# The pointer's motion wakes the layer; resting a while puts it away again.
	if frozen:
		return
	if event is InputEventMouseMotion:
		awake = true


func _process(delta: float) -> void:
	if not awake:
		return
	if _hovered:
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet >= HIDE_SECONDS:
		awake = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_hovered = true
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hovered = false


## The corner's own button: the market's orange, on the dark view it rides over (R345).
func _corner_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = UiTheme.ACCENT
	box.set_corner_radius_all(6)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box
