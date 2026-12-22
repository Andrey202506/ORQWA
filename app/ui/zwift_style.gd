class_name ZwiftStyle
extends RefCounted
## The style of the settings window (R345): a dark frame with a light page, blue segments for
## a choice, orange for the one action of a screen, and Inter for every caption. The rest of the
## app keeps the dark theme of `UiTheme`: the settings are read like a form, and a form on paper
## is read that way, while a ride's HUD stays over the road.
##
## The palette is the one the riders know from the market's leading app: dark #262B31, its blue
## #099CF5 (the app's own accent) and its orange #F25C05 for the main action.

## The frame behind the window's title and tabs.
const INK: Color = Color(0.063, 0.075, 0.09)
## An unselected tab, and the window's own background.
const DARK: Color = Color(0.149, 0.169, 0.192)
## The page a sheet draws on: light, like paper.
const PAPER: Color = Color(0.949, 0.957, 0.969)
## Text on paper.
const TEXT: Color = Color(0.11, 0.133, 0.188)
## A note under a caption, on paper.
const MUTED: Color = Color(0.357, 0.396, 0.447)
## A group's caption on paper, the darkest blue of the palette.
const GROUP: Color = Color(0.043, 0.29, 0.459)
## A field's edge on paper.
const EDGE: Color = Color(0.773, 0.8, 0.839)
## A field, and a card, on paper.
const FIELD: Color = Color(1, 1, 1)
## The blue of a chosen segment and of a secondary action: the app's accent, #099CF5.
const BLUE: Color = Color(0.035, 0.612, 0.961)
## Orange of the one action of a screen: #F25C05.
const ORANGE: Color = Color(0.949, 0.361, 0.02)
## Light text on the dark frame and on the blue and orange buttons.
const ON_DARK: Color = Color(0.91, 0.925, 0.945)
const RADIUS: int = 9

## Inter, loaded from the app's own font files: its geometric bold reads as a heading at the
## small sizes the sheets use, and it carries Cyrillic, which the engine's stock font does not.
const REGULAR: String = "res://fonts/Inter-Regular.ttf"
const SEMIBOLD: String = "res://fonts/Inter-SemiBold.ttf"
const BOLD: String = "res://fonts/Inter-Bold.ttf"


## The window's theme: every control the sheets build, drawn for paper.
static func build() -> Theme:
	var theme: Theme = Theme.new()
	var regular: Font = font_file(REGULAR)
	theme.default_font = regular
	theme.default_font_size = 15
	var semibold: Font = font_file(SEMIBOLD)

	# The frame: the dialog's own panel, dark, with the tabs sitting on it.
	theme.set_stylebox("panel", "AcceptDialog", _box(Color(0.09, 0.1, 0.12), 0, 16, 14))
	theme.set_color("title_color", "Window", ON_DARK)

	# The sheets' tabs: the chosen one is the paper it opens onto, the rest stay dark.
	theme.set_stylebox("tab_selected", "TabBar", _box(PAPER, RADIUS, 16, 7))
	theme.set_stylebox("tab_unselected", "TabBar", _box(DARK, RADIUS, 16, 7))
	theme.set_stylebox("tab_hovered", "TabBar", _box(Color(0.22, 0.25, 0.28), RADIUS, 16, 7))
	theme.set_stylebox("tabbar_background", "TabBar", StyleBoxEmpty.new())
	theme.set_stylebox("panel", "TabContainer", _box(PAPER, 0, 18, 14))
	theme.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	for state: String in ["tab_selected", "tab_unselected", "tab_hovered"]:
		theme.set_stylebox(state, "TabContainer", theme.get_stylebox(state, "TabBar"))
	theme.set_font("tab_font", "TabBar", semibold)
	theme.set_font_size("font_size", "TabBar", 12)
	theme.set_color("font_selected_color", "TabBar", TEXT)
	theme.set_color("font_unselected_color", "TabBar", Color(0.81, 0.84, 0.87))
	theme.set_color("font_hovered_color", "TabBar", Color(0.81, 0.84, 0.87))
	theme.set_color("font_selected_color", "TabContainer", TEXT)
	theme.set_color("font_unselected_color", "TabContainer", Color(0.81, 0.84, 0.87))
	theme.set_color("font_hovered_color", "TabContainer", Color(0.81, 0.84, 0.87))

	theme.set_font("font", "Label", regular)
	theme.set_color("font_color", "Label", TEXT)

	# Fields: white with an edge, so they read as fields on paper.
	var field: StyleBoxFlat = _box(FIELD, RADIUS, 10, 6)
	field.border_color = EDGE
	field.set_border_width_all(1)
	var focused: StyleBoxFlat = field.duplicate()
	focused.border_color = BLUE
	focused.set_border_width_all(2)
	for type: String in ["LineEdit", "TextEdit", "SpinBox", "OptionButton"]:
		theme.set_stylebox("normal", type, field)
		theme.set_stylebox("focus", type, focused)
		theme.set_stylebox("read_only", "TextEdit", field)
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("font_color", "TextEdit", TEXT)
	theme.set_color("font_readonly_color", "TextEdit", MUTED)
	theme.set_color("font_color", "SpinBox", TEXT)

	# Buttons: plain on paper, the accent when pressed, so an ordinary button matches a field.
	for type: String in ["Button", "OptionButton", "LinkButton"]:
		theme.set_stylebox("normal", type, _box(FIELD, RADIUS, 14, 7))
		theme.set_stylebox("hover", type, _box(Color(0.92, 0.95, 0.99), RADIUS, 14, 7))
		theme.set_stylebox("pressed", type, _box(Color(BLUE, 0.18), RADIUS, 14, 7))
		theme.set_stylebox("disabled", type, _box(Color(0.93, 0.94, 0.95), RADIUS, 14, 7))
		theme.set_stylebox("focus", type, focus_ring())
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, TEXT)
		theme.set_color("font_pressed_color", type, TEXT)
		theme.set_color("font_focus_color", type, TEXT)
		theme.set_color("font_disabled_color", type, Color(MUTED, 0.5))
	theme.set_stylebox("normal", "CheckBox", StyleBoxEmpty.new())
	theme.set_stylebox("hover", "CheckBox", StyleBoxEmpty.new())
	theme.set_stylebox("pressed", "CheckBox", StyleBoxEmpty.new())
	theme.set_stylebox("hover_pressed", "CheckBox", StyleBoxEmpty.new())
	theme.set_stylebox("disabled", "CheckBox", StyleBoxEmpty.new())
	theme.set_color("font_color", "CheckBox", TEXT)
	theme.set_color("font_hover_color", "CheckBox", TEXT)
	theme.set_color("font_pressed_color", "CheckBox", TEXT)
	theme.set_color("font_focus_color", "CheckBox", TEXT)
	theme.set_color("font_disabled_color", "CheckBox", Color(MUTED, 0.5))
	theme.set_icon("unchecked", "CheckBox", _box_icon(false))
	theme.set_icon("checked", "CheckBox", _box_icon(true))
	theme.set_icon("unchecked_disabled", "CheckBox", _box_icon(false, 0.4))
	theme.set_icon("checked_disabled", "CheckBox", _box_icon(true, 0.4))
	theme.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	theme.set_color("font_color", "CheckButton", TEXT)

	# The list a dropdown opens: dark, as every popup of the app is, and readable over the frame.
	var popup: StyleBoxFlat = _box(Color(0.09, 0.1, 0.12, 0.98), 10, 6, 6)
	theme.set_stylebox("panel", "PopupMenu", popup)
	theme.set_stylebox("hover", "PopupMenu", _box(Color(BLUE, 0.35), 6, 8, 4))
	theme.set_color("font_color", "PopupMenu", ON_DARK)

	# Sliders and bars: the blue of a chosen segment.
	theme.set_stylebox("slider", "HSlider", _box(Color(TEXT, 0.14), 4, 0, 3))
	theme.set_stylebox("grabber_area", "HSlider", _box(BLUE, 4, 0, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _box(BLUE, 4, 0, 3))
	theme.set_stylebox("background", "ProgressBar", _box(Color(TEXT, 0.1), 6, 0, 4))
	theme.set_stylebox("fill", "ProgressBar", _box(BLUE, 6, 0, 4))

	# Scroll bars, for the one page that has content taller than a small window (R94).
	for bar: String in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", bar, _box(Color(0, 0, 0, 0), 3, 3, 3))
		theme.set_stylebox("grabber", bar, _box(Color(TEXT, 0.22), 3, 3, 3))
		theme.set_stylebox("grabber_highlight", bar, _box(Color(BLUE, 0.5), 3, 3, 3))
		theme.set_stylebox("grabber_pressed", bar, _box(BLUE, 3, 3, 3))
	return theme


## The font file at `path`, the engine's own when it is not there (a build that has not imported
## its assets yet), so a window still opens and says what it holds.
static func font_file(path: String) -> Font:
	if ResourceLoader.exists(path):
		var loaded: Font = ResourceLoader.load(path) as Font
		if loaded != null:
			return loaded
	# A build exported without importing its assets carries the raw file and not the imported
	# face: the engine reads such a font itself (`load_dynamic_font`), and only when that fails
	# as well does the window wear the engine's own face (R345).
	var raw: FontFile = FontFile.new()
	if raw.load_dynamic_font(path) == OK:
		return raw
	return ThemeDB.fallback_font


## A group's caption: small, bold, upper case, with a rule under it, as the mock's sections are.
static func section(caption: String) -> Control:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	var label: Label = Label.new()
	label.text = caption
	label.uppercase = true
	label.add_theme_font_override("font", font_file(SEMIBOLD))
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", GROUP)
	label.add_theme_constant_override("outline_size", 0)
	rows.add_child(label)
	var rule: Panel = Panel.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.add_theme_stylebox_override("panel", _box(Color(GROUP, 0.35), 1, 0, 0))
	rows.add_child(rule)
	return rows


## A row of a sheet: its caption, bold, `control` at the row's end, and `hint` under the caption
## where the row needs a word of explanation.
static func row(caption: String, control: Control, hint: String = "") -> Control:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label: Label = Label.new()
	label.text = caption
	label.add_theme_font_override("font", font_file(SEMIBOLD))
	label.add_theme_font_size_override("font_size", 13)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The caption wraps, so its words never set the floor under the window's width (R94): a long
	# German name of a setting takes a second line rather than asking for a wider window.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(label)
	if not hint.is_empty():
		var note: Label = hint_label(hint)
		titles.add_child(note)
	line.add_child(titles)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(control)
	return line


## A row that fills the page, for a card or a chart wider than the two columns.
static func full(child: Control) -> Control:
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return child


## A note in a row: small and muted, wrapping to the row's width.
static func hint_label(hint: String) -> Label:
	var note: Label = Label.new()
	note.text = hint
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_FILL
	return note


## The one action of a screen, in orange: OK, Save, Start.
static func primary(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	return paint_primary(button)


## A secondary action, in blue: a scan, a way in.
static func secondary(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	return paint_secondary(button)


## Paints an existing button as the one action of a screen, in orange: a dialog's OK, a ride's
## Start, which the screen built as a plain button.
static func paint_primary(button: Button) -> Button:
	return _paint_tinted(button, ORANGE)


## Paints an existing button as a secondary action, in blue.
static func paint_secondary(button: Button) -> Button:
	return _paint_tinted(button, BLUE)


## A card: a white panel with a soft edge, as Zwift's paired devices are.
static func card(content: Control) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = _box(FIELD, 12, 14, 12)
	box.border_color = Color(EDGE, 0.8)
	box.set_border_width_all(1)
	box.shadow_color = Color(0.1, 0.13, 0.18, 0.08)
	box.shadow_size = 8
	box.anti_aliasing = true
	panel.add_theme_stylebox_override("panel", box)
	panel.add_child(content)
	return panel


## A card for a slot of the connection sheet: its caption, the device it holds, and how that
## device is doing.
static func slot(caption: String, body: Control, state: Label) -> PanelContainer:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	var label: Label = Label.new()
	label.text = caption
	label.uppercase = true
	label.add_theme_font_override("font", font_file(SEMIBOLD))
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", MUTED)
	rows.add_child(label)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(body)
	state.add_theme_font_size_override("font_size", 11)
	state.add_theme_color_override("font_color", MUTED)
	rows.add_child(state)
	return card(rows)


## A sheet's body: its content in a scroll of its own, given the room the sheet has (R345, R94).
## The scroll is a `ScrollContainer` that reserves its bar, and such a container asks for no
## height of its own at all - the engine counts only the width, and the height stays for the
## room it is given. A sheet is a box of rows, so a scroll left to its own asking is handed
## none of that room: it draws its content, and clips it away at its own height of nothing.
## The window then shows its frame, its tabs and the paper behind them, while the sheet's own
## words are cut off - the empty sheets of the evening's build. The body takes the sheet's room.
static func sheet_body(content: Control) -> ScrollContainer:
	var scroll: ScrollContainer = UiTheme.scrolling(content)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return scroll


## The ring round a control that has the focus, for the keyboard and the remote (#228), in blue
## on paper.
static func focus_ring(radius: int = RADIUS, outside: int = 3) -> StyleBoxFlat:
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.border_color = BLUE
	ring.set_corner_radius_all(radius + outside)
	ring.set_expand_margin_all(outside)
	ring.anti_aliasing = true
	return ring


static func _paint_tinted(button: Button, color: Color) -> Button:
	button.add_theme_font_override("font", font_file(BOLD))
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(1, 1, 1))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	button.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	button.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	button.add_theme_stylebox_override("normal", _box(color, RADIUS, 22, 9))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.12), RADIUS, 22, 9))
	button.add_theme_stylebox_override("pressed", _box(color.darkened(0.15), RADIUS, 22, 9))
	button.add_theme_stylebox_override("disabled", _box(Color(color, 0.35), RADIUS, 22, 9))
	var ring: StyleBoxFlat = focus_ring()
	ring.border_color = color
	button.add_theme_stylebox_override("focus", ring)
	return button


static func _box(color: Color, radius: int, horizontal: int, vertical: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	box.anti_aliasing = true
	return box


## An 18 px check box for paper: a dark outline, or a blue square with a white tick.
static func _box_icon(checked: bool, alpha: float = 1.0) -> ImageTexture:
	const SIZE: int = 18
	var image: Image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var outline: Color = Color(TEXT, 0.6 * alpha)
	var fill: Color = Color(BLUE, alpha)
	for y: int in range(1, SIZE - 1):
		for x: int in range(1, SIZE - 1):
			var corner: bool = (x == 1 or x == SIZE - 2) and (y == 1 or y == SIZE - 2)
			if corner:
				continue
			var edge: bool = x <= 2 or y <= 2 or x >= SIZE - 3 or y >= SIZE - 3
			if checked:
				image.set_pixel(x, y, fill)
			elif edge:
				image.set_pixel(x, y, outline)
	if checked:
		var tick: Color = Color(1, 1, 1, alpha)
		for i: int in range(4):
			image.set_pixel(4 + i, 8 + i, tick)
			image.set_pixel(4 + i, 9 + i, tick)
		for i: int in range(7):
			image.set_pixel(7 + i, 11 - i, tick)
			image.set_pixel(7 + i, 10 - i, tick)
	return ImageTexture.create_from_image(image)
