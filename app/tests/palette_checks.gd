class_name PaletteChecks
extends RefCounted
## The reading test of the day's two surfaces (24.12, `TSVETA.md`, п. 3), kept out of the suite
## that asks it: the arithmetic of colours, so the suite stays about the windows.
##
## Every word of a window is read against the ground it stands on - the field of the window, the
## plate of a card, the box of a button, painted one over another - and the ratio of the two must
## be what the market's reading test asks: 4,5 to 1 for the words of a label; a button carries a
## name, SemiBold of 14 px and up, and names keep 3 to 1. White on the orange of the screen's one
## action, and white on the blue of what is chosen, stands as the exception the day's file names.

## The field of a light window: the card's ground, #F4F4F4.
const LABEL_NEED: float = 4.5
## The names of buttons: SemiBold of 14 px and up, the WCAG's large words.
const NAME_NEED: float = 3.0


## Every label and button below `node` the rider can see.
static func words_of(node: Node) -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in node.get_children():
		var control: Control = child as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if child is Label or child is Button:
			found.append(child)
		found.append_array(words_of(child))
	return found


## The ink a word carries, of the two kinds the windows know.
static func ink_of(word: Node) -> Color:
	var label: Label = word as Label
	if label != null:
		return label.get_theme_color("font_color", "Label")
	var button: Button = word as Button
	if button != null:
		return button.get_theme_color("font_color", "Button")
	return Color.TRANSPARENT


## The ground a word stands on: the plates between the word and the window's field, painted one
## over another, the field last.
static func ground_of(word: Node, field: Color) -> Color:
	var plates: Array[Color] = []
	var here: Node = word
	while here != null:
		var control: Control = here as Control
		if control == null:
			break
		var plate: Color = _plate_of(control)
		if plate.a > 0.05:
			plates.append(plate)
			if plate.a >= 0.99:
				break
		here = control.get_parent()
	var ground: Color = field
	for index: int in range(plates.size() - 1, -1, -1):
		ground = over(plates[index], ground)
	return ground


## True when the pair is the standing exception: white on the orange of the one action, white on
## the blue of the chosen thing.
static func on_brand(ink: Color, ground: Color) -> bool:
	if ink != UiTheme.ON_ACCENT:
		return false
	return ground == UiTheme.ACCENT or ground == UiTheme.INFO


## The destructive mark of the day's palette: a white box with a red frame and red words, where
## the dark era had a solid red plate (24.12, `TSVETA.md`: «Опасная: белая с красной рамкой и
## красными словами»). Two suites ask it, so the rule lives here, in one place.
static func marks_destruction(button: Button) -> bool:
	var box: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
	if box == null:
		return false
	var ink: Color = button.get_theme_color("font_color", "Button")
	return (
		box.border_width_left >= 1
		and Color(box.border_color, 1.0).is_equal_approx(UiTheme.DANGER)
		and Color(ink, 1.0).is_equal_approx(UiTheme.DANGER)
	)


## The windows to read, one by one, and `check` called on each while it is open: every page of
## the main screen, every sheet of the settings, the real ride's screen with its blocks (24.12,
## запись Claude 17:35: «проверку проведи по всем страницам, листам настроек и экрану
## заезда»; запись 19:30, п. 1: «слова читаются потом, когда открыта только последняя» -
## теперь сразу; п. 4: «блоки заезда бери из настоящего RideScreen»). Each call is
## `(where, node, field)`: the name for the verdict, the control to walk, the colour of the
## ground behind its plates. The suite stands at the lint's thousand lines, so the walking
## of the windows lives here.
static func scan(main: Control, tree: SceneTree, check: Callable) -> void:
	var start: StartPage = main.get_node("StartPage")
	var field: Color = (start.get_node("Background") as ColorRect).color
	var tabs: TabBar = start.get("_tab_bar")
	for tab: int in range(tabs.get_tab_count()):
		tabs.current_tab = tab
		# The page settles: the cards of the courses and the week's figures come on timers.
		await tree.create_timer(0.4).timeout
		check.call(tabs.get_tab_title(tab), start, field)
	var sheets: SettingsWindow = start.get("_settings")
	for sheet: int in [
		SettingsWindow.Sheet.RIDER,
		SettingsWindow.Sheet.BIKE,
		SettingsWindow.Sheet.CONNECTION,
		SettingsWindow.Sheet.RIDE,
		SettingsWindow.Sheet.INTERFACE,
		SettingsWindow.Sheet.VIDEO,
		SettingsWindow.Sheet.SOUND,
		SettingsWindow.Sheet.MORE,
	]:
		sheets.open(sheet)
		await tree.create_timer(0.4).timeout
		check.call("sheet %d" % sheet, sheets, UiTheme.BACKGROUND)
	sheets.hide()
	# The ride's own screen, at work: the fake trainer, a plain power workout, the panel open.
	# The blocks of the metrics, the profile, the workout and the toast are the scene's nodes:
	# their plates and their inks are exactly what the rider sees (запись 19:30, п. 4).
	var orqwa: OrqwaApp = main.get_node("Orqwa")
	orqwa.connect_fake_trainer(250.0, 90.0)
	await tree.create_timer(0.5).timeout
	orqwa.start_workout({"kind": "power", "power_w": 180.0}, false, false)
	start.ride_started.emit({"workout": {"kind": "power", "power_w": 180.0}})
	await tree.create_timer(3.0).timeout
	var ride: Control = main.get_node("RideScreen")
	var dock: Object = ride.get("_dock")
	dock.call("open")
	for panel: String in [
		"HudColumn/MetricsPanel",
		"RightColumnScroll/RightColumn/ProfilePanel",
		"RideNotices/Toast",
	]:
		(ride.get_node(panel) as Control).show()
	(ride.get_node("RightColumnScroll") as Control).show()
	await tree.create_timer(0.3).timeout
	# The plate a word rests on is measured over the ride's dark taken opaque: the road itself
	# is a moving picture.
	check.call("the ride", ride, Color(UiTheme.RIDE_PANEL, 1.0))


## The WCAG ratio of two colours.
static func contrast(one: Color, other: Color) -> float:
	var first: float = _luminance(over(one, Color.WHITE))
	var second: float = _luminance(over(other, Color.WHITE))
	var high: float = maxf(first, second)
	var low: float = minf(first, second)
	return (high + 0.05) / (low + 0.05)


## `front` painted over `back`.
static func over(front: Color, back: Color) -> Color:
	var part: float = front.a
	return Color(
		front.r * part + back.r * (1.0 - part),
		front.g * part + back.g * (1.0 - part),
		front.b * part + back.b * (1.0 - part),
		1.0
	)


## The colour a control paints for the words it carries. Only the types that paint a ground
## answer - the panels, the tab strip, the button's box, a painted rectangle - and only when
## the stylebox really paints its centre: an ordinary box or label answers Godot's spare
## rose `#FF5D5D`, and words were measured against that (24.12, запись Claude 19:30, п. 1.3).
static func _plate_of(control: Control) -> Color:
	var rect: ColorRect = control as ColorRect
	if rect != null:
		return rect.color
	var name: String = ""
	if control is PanelContainer or control is Panel or control is TabContainer:
		name = "panel"
	elif control is Button:
		name = "normal"
	if name.is_empty():
		return Color.TRANSPARENT
	var box: StyleBoxFlat = control.get_theme_stylebox(name) as StyleBoxFlat
	if box == null or not box.draw_center:
		return Color.TRANSPARENT
	return box.bg_color


## The light a colour carries (WCAG's relative luminance).
static func _luminance(color: Color) -> float:
	return 0.2126 * _channel(color.r) + 0.7152 * _channel(color.g) + 0.0722 * _channel(color.b)


static func _channel(part: float) -> float:
	if part <= 0.03928:
		return part / 12.92
	return pow((part + 0.055) / 1.055, 2.4)
