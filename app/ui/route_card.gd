class_name RouteCard
extends PanelContainer
## A route's card on the home (MENYU.md, этап 4, п. 2): the big one of the route the rider
## continues or rode last — the picture, the name, distance, climbing and the orange Ride — or a
## card of the "My routes" row: the picture on top, the name and the line of time, distance and
## climbing under it. Click or OK opens the route's page; the big card's button starts the ride.

signal pressed
signal ride_pressed

## The width of a card in the "My routes" row: the gallery's card width.
const WIDTH: float = 300.0
## The picture's height to its width: the 16:9 frame of the route cards (MENYU.md, этап 5,
## п. 2).
const MAP_ASPECT: float = 9.0 / 16.0

var _picture: PathCard = PathCard.new()
var _press_attempt: bool = false


func _init(
	course: Dictionary, map_png: PackedByteArray, figures: String, hero: bool = false
) -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.cover = true
	var track: PackedVector2Array = course.get("track", PackedVector2Array())
	_picture.set_track(track)
	_picture.set_map(map_png)
	_picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content: BoxContainer = HBoxContainer.new() if hero else VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", UiTheme.MIDDLE if hero else UiTheme.NEAR)
	if hero:
		# The picture of the big card keeps the map's own shape at the width it is given.
		_picture.size_flags_stretch_ratio = 1.2
		_picture.resized.connect(_fit_picture)
		content.add_child(_picture)
		var column: VBoxContainer = VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", UiTheme.NEAR)
		column.add_child(_title_label(course, UiTheme.SECTION, true))
		column.add_child(_figures_label(figures, UiTheme.BODY))
		var fill: Control = Control.new()
		fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(fill)
		var ride: Button = Button.new()
		ride.text = tr("Ride", "ride_action")
		ride.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		ride.focus_mode = Control.FOCUS_NONE
		ride.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ride.custom_minimum_size = Vector2(0, 56)
		ride.add_theme_font_size_override("font_size", UiTheme.SECTION)
		ride.add_theme_stylebox_override("normal", UiTheme.accent_button())
		UiTheme.accent_words(ride)
		ride.pressed.connect(func() -> void: ride_pressed.emit())
		column.add_child(ride)
		content.add_child(column)
	else:
		custom_minimum_size = Vector2(WIDTH, 0)
		var inner: float = WIDTH - 2.0 * UiTheme.MIDDLE
		_picture.custom_minimum_size = Vector2(inner, roundf(inner * MAP_ASPECT))
		content.add_child(_picture)
		content.add_child(_title_label(course, UiTheme.BODY, true))
		content.add_child(_figures_label(figures, UiTheme.HINT))
	UiTheme.card(content, self)
	if not hero:
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


## The route's name, dark on the card; `semibold` for the headings of the two shapes.
func _title_label(course: Dictionary, size: int, semibold: bool) -> Label:
	var title: Label = Label.new()
	title.text = course.get("name", "")
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if semibold:
		title.add_theme_font_override("font", UiTheme.font_semibold())
	title.add_theme_font_size_override("font_size", size)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = title.text
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return title


## The line of figures under the name: already in the rider's units.
func _figures_label(text: String, size: int) -> Label:
	var figures: Label = Label.new()
	figures.text = text
	figures.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	figures.add_theme_font_size_override("font_size", size)
	figures.add_theme_color_override("font_color", UiTheme.MUTED)
	figures.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	figures.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return figures


## The big card's picture follows its width so the map is never stretched or banded.
func _fit_picture() -> void:
	_picture.custom_minimum_size.y = roundf(_picture.size.x * MAP_ASPECT)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_press_attempt = true
		else:
			var activate: bool = (
				_press_attempt and Rect2(Vector2.ZERO, size).has_point(click.position)
			)
			_press_attempt = false
			if activate and not click.canceled:
				pressed.emit()
	elif event.is_action_pressed(&"ui_accept"):
		accept_event()
		pressed.emit()


func _notification(what: int) -> void:
	if (
		what
		in [
			NOTIFICATION_SCROLL_BEGIN,
			NOTIFICATION_DRAG_BEGIN,
			NOTIFICATION_FOCUS_EXIT,
			NOTIFICATION_EXIT_TREE
		]
	):
		_press_attempt = false


## On the card's own edge: the gallery's scrolling would cut a ring outside it.
func _draw() -> void:
	if has_focus():
		draw_style_box(UiTheme.focus_ring(UiTheme.RADIUS, 0), Rect2(Vector2.ZERO, size))
