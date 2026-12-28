class_name Segments
extends PanelContainer
## A choice drawn as a row of segments, the chosen one filled in blue (R345): the shape riders
## know from the market's leading app, for the few settings with two or three answers — units,
## full screen, the shifting. Each segment is a button, so the keyboard and the remote reach it
## as they reach any other control (#228).

## The chosen segment, its index in the options `setup` was given.
signal chosen(index: int)

var _row: HBoxContainer = HBoxContainer.new()
var _buttons: Array[Button] = []
var _selected: int = 0


## Builds one segment per name in `options`; `tooltip` says what the whole choice is for.
func setup(options: PackedStringArray, tooltip: String = "") -> void:
	tooltip_text = tooltip
	for index: int in range(options.size()):
		var button: Button = Button.new()
		button.text = options[index]
		button.toggle_mode = true
		button.add_theme_font_override("font", UiTheme.font_semibold())
		button.add_theme_font_size_override("font_size", UiTheme.HINT)
		button.add_theme_stylebox_override("normal", _segment(false))
		button.add_theme_stylebox_override("hover", _segment(true))
		# Godot's Button has no `toggled` stylebox and no `font_toggled_color`: a toggle button
		# that is on shows `pressed` and `hover_pressed`. Those are where the accent goes
		# (запись Claude 20:20, п. 2: «выбранный отрезок серый»).
		button.add_theme_stylebox_override("pressed", _chosen_box())
		button.add_theme_stylebox_override("hover_pressed", _chosen_box())
		button.add_theme_stylebox_override("focus", UiTheme.focus_ring(UiTheme.RADIUS_BUTTON, 2))
		for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
			button.add_theme_color_override(state, UiTheme.TEXT)
		# The chosen segment carries the accent of the row, and the window's own dark words on it,
		# as the main action of a screen does (А, п. 4).
		button.add_theme_color_override("font_pressed_color", UiTheme.ON_ACCENT)
		button.add_theme_color_override("font_hover_pressed_color", UiTheme.ON_ACCENT)
		button.pressed.connect(_on_pressed.bind(index))
		_row.add_child(button)
		_buttons.append(button)
	# The first is the app's default for every choice built here.
	_paint()


func _init() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = UiTheme.CARD
	box.set_corner_radius_all(UiTheme.RADIUS_CARD)
	box.border_color = UiTheme.EDGE
	box.set_border_width_all(1)
	box.content_margin_left = UiTheme.NEAR
	box.content_margin_right = UiTheme.NEAR
	box.content_margin_top = UiTheme.NEAR
	box.content_margin_bottom = UiTheme.NEAR
	box.anti_aliasing = true
	add_theme_stylebox_override("panel", box)
	_row.add_theme_constant_override("separation", UiTheme.NEAR)
	add_child(_row)


## Shows segment `index` chosen without announcing a choice.
func select(index: int) -> void:
	_selected = clampi(index, 0, maxi(_buttons.size() - 1, 0))
	_paint()


## The chosen segment's index.
func selected() -> int:
	return _selected


## The segments' captions, in the order `setup` laid them out.
func labels() -> PackedStringArray:
	var captions: PackedStringArray = PackedStringArray()
	for button: Button in _buttons:
		captions.append(button.text)
	return captions


func _on_pressed(index: int) -> void:
	_selected = index
	_paint()
	chosen.emit(index)


func _paint() -> void:
	for index: int in range(_buttons.size()):
		_buttons[index].set_pressed_no_signal(index == _selected)


static func _segment(hovered: bool) -> StyleBoxFlat:
	return _segment_box(Color(UiTheme.TEXT, 0.07) if hovered else Color(0, 0, 0, 0))


static func _chosen_box() -> StyleBoxFlat:
	# The chosen segment is the blue of a chosen thing, not the orange of the screen's main
	# action (запись Claude 26.12, 18:30, п. 3).
	return _segment_box(UiTheme.INFO)


static func _segment_box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(UiTheme.RADIUS_BUTTON)
	box.content_margin_left = UiTheme.NEAR
	box.content_margin_right = UiTheme.NEAR
	box.content_margin_top = UiTheme.NEAR
	box.content_margin_bottom = UiTheme.NEAR
	box.anti_aliasing = true
	return box
