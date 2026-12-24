class_name RideEffortSteps
extends HBoxContainer
## The two steps of the trainer's effort with the word that says what they reach for: on the
## trainer the road's grade the rider feels (22.12, п. 7), in a plan's step where the power is
## asked for straight (ERG) the plan's power - there the grade has no part to play, and the rider
## is told which of the two the buttons move. At the scale's edges the step that has nowhere left
## to go is put away, so the rider does not press at a wall. Moved out of the corner's row whole
## (24.12, п. 10); the asks and the painting are the hotspot's own.

## The trainer should be asked a step harder (1) or easier (-1) (#139).
signal stepped(step: int)

## The rider's scale of the trainer's effort (22.12, п. 7): at its edges the step that has
## nowhere left to go is put away.
const SCALE_FLOOR: float = 50.0
## The hardest share of the effort the rider may ask for.
const SCALE_CEIL: float = 150.0

var _caption: Label = Label.new()
var _easier: Button = Button.new()
var _level: Label = Label.new()
var _harder: Button = Button.new()


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The word the two steps reach for: on the trainer it is the road's grade that the rider
	# feels (22.12, п. 7), not the speed and not the power.
	_caption.text = tr("Trainer grade")
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", UiTheme.font_regular())
	_caption.add_theme_font_size_override("font_size", UiTheme.HINT)
	_caption.add_theme_color_override("font_color", UiTheme.RIDE_TEXT)
	add_child(_caption)
	_easier.text = "-"
	_easier.tooltip_text = tr("Easier: the trainer pushes less (E)")
	_easier.pressed.connect(func() -> void: stepped.emit(-1))
	add_child(_easier)
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level.custom_minimum_size.x = 46
	_level.add_theme_color_override("font_color", UiTheme.RIDE_TEXT)
	add_child(_level)
	_harder.text = "+"
	_harder.tooltip_text = tr("Harder: the trainer pushes more (H)")
	_harder.pressed.connect(func() -> void: stepped.emit(1))
	add_child(_harder)
	for button: Button in [_easier, _harder]:
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(34, 34)
		# The steps' signs read as white marks on the panel's dark ground: no colored plate of
		# their own (24.12, `TSVETA.md`: the ride's words and marks are white).
		for state: String in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, UiTheme.icon_button(Color(0, 0, 0, 0)))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(state, UiTheme.RIDE_TEXT)
	# The two steps of the effort read as signs, not as menu words: bold, a size up, in a square
	# the market's round steps have (R346).
	for step: Button in [_easier, _harder]:
		step.add_theme_font_override("font", UiTheme.font_semibold())
		step.add_theme_font_size_override("font_size", UiTheme.SECTION)
	_level.add_theme_font_override("font", UiTheme.font_semibold())
	_level.add_theme_font_size_override("font_size", UiTheme.BODY)


## The percent the corner counts now: the effort's share, between its two steps.
func show_level(percent: float) -> void:
	_level.text = "%d %%" % roundi(percent)


## The word the two steps reach for: the grade on the trainer, or the plan's power in a step
## where the power is asked for straight (ERG) (22.12, п. 7).
func show_effort(power: bool) -> void:
	_caption.text = tr("Power of the plan") if power else tr("Trainer grade")


## At the scale's edges the step that has nowhere left to go is put away, so the rider does not
## press at a wall (22.12, п. 7). Where the steps are not the scale's - a plan's power, whose
## steps are the plan's own - both stay open.
func show_edges(at_floor: bool, at_ceiling: bool) -> void:
	_easier.disabled = at_floor
	_harder.disabled = at_ceiling


## The word beside the steps is put away: the panel's cell says the same word under the marks
## (22.12, п. 10).
func hide_caption() -> void:
	_caption.visible = false
