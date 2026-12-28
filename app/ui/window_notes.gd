class_name WindowNotes
extends RefCounted
## The marks of a light window (MENYU.md, этап 0, п. 10): a warning's words stay the window's
## ink, and its colour lives in the sign at the left; «Connected» keeps its words dark with the
## status's dot in the colour of the state. Coloured words on a white card read badly, and the
## walk `obhod.gd` names them `LOW`.


## The words of `label` stay the window's ink; the colour of the state lives in the drawn sign at
## the left: `kind` is "warn" (a square with a dark !) or "dot" (a round point). The caller adds
## the returned row where the label stood.
static func mark(label: Label, kind: String, color: Color = UiTheme.WARNING) -> HBoxContainer:
	label.add_theme_color_override("font_color", UiTheme.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	# The row takes the room of the cell it stands in, and the word takes the row's: without
	# this an autowrapping label was squeezed to one letter a line.
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sign: Panel = Panel.new()
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sign.add_theme_stylebox_override("panel", _plate(color, 5 if kind == "dot" else 3))
	if kind == "dot":
		sign.custom_minimum_size = Vector2(10, 10)
	else:
		# A square of the warning's colour, with the mark in the window's ink: yellow words on
		# a white card are invisible, and the sign alone says nothing to a colour-blind rider.
		sign.custom_minimum_size = Vector2(16, 16)
		var bang: Label = Label.new()
		bang.text = "!"
		bang.add_theme_color_override("font_color", UiTheme.TEXT)
		bang.add_theme_font_override("font", UiTheme.font_semibold())
		bang.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bang.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bang.set_anchors_preset(Control.PRESET_FULL_RECT)
		sign.add_child(bang)
	row.add_child(sign)
	row.add_child(label)
	return row


## A warning: the square in the warning's colour.
static func warn(label: Label) -> HBoxContainer:
	return mark(label, "warn", UiTheme.WARNING)


## A ready, connected thing: the point in the colour of a good state.
static func good(label: Label) -> HBoxContainer:
	return mark(label, "dot", UiTheme.SUCCESS)


## The point of a state, in `color`, on its own: for a row the window builds itself.
static func dot(color: Color) -> Panel:
	var sign: Panel = Panel.new()
	sign.add_theme_stylebox_override("panel", _plate(color, 5))
	sign.custom_minimum_size = Vector2(10, 10)
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return sign


## Moves a point to another state.
static func recolour(sign: Panel, color: Color) -> void:
	var box: StyleBoxFlat = sign.get_theme_stylebox("panel") as StyleBoxFlat
	box.bg_color = color


## The plate of a sign: a filled square, `radius` at the corners.
static func _plate(color: Color, radius: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box
