class_name UiTheme
extends RefCounted
## The app's one visual style (А, and the colors of 24.12, `TSVETA.md`): TWO surfaces — the
## windows, pages and dialogs LIGHT (#F4F4F4 field, #FFFFFF cards, #171723 words, #5A5C68 aside,
## #C8C9D0 rules, #535461 frames, the band of tabs #2C2C33 with white words) and what rides over
## the road DARK and translucent (#373D4C blocks, white figures, #C8C9D0 labels; the names carry
## `RIDE_`). One accent for the one main action: #FA6618 with white SemiBold; #0196D1 marks the
## chosen thing; #E72815 destroys, #00A848 worked. Inter carries every word; the layout, fonts
## and distances of (А) stand, its palette cancelled by the decision of 24.12 16:10.

## The field every window, page and dialog stands on: #F4F4F4.
const BACKGROUND: Color = Color("f4f4f4")
## A card, a field, a drop-down, a list of the windows: #FFFFFF.
const CARD: Color = Color("ffffff")
## The edge of a card, a field, a rule between rows: #C8C9D0.
const EDGE: Color = Color("c8c9d0")
## The frame of a field and of a switch, the chosen tab: #535461.
const FIELD_EDGE: Color = Color("535461")
## The band of a section's name: #E0E0E4.
const SECTION_BAR: Color = Color("e0e0e4")
## The band of tabs, words on it white: #2C2C33. The tab the rider stands on: #535461, underlined
## by the accent.
const TAB_BAR: Color = Color("2c2c33")
const TAB_ACTIVE: Color = Color("535461")
## The calm blue-grey field of the main screen and its deeper top band: #2A5069, #22455a.
const MAIN_BG: Color = Color("2a5069")
const MAIN_TOP: Color = Color("22455a")
## The one action of a screen and the chosen thing: #FA6618.
const ACCENT: Color = Color("fa6618")
## Words of the windows.
const TEXT: Color = Color("171723")
## A word said aside, a hint under a name: #5A5C68.
const MUTED: Color = Color("5a5c68")
## The dark of a ride's block over the road (#373D4C, translucent), the ride's bottom panel
## (0.90), a dark plate for a label inside a block (#2C2C33), the figures and words over the
## ride (white), the units and labels (#C8C9D0).
const RIDE_PANEL: Color = Color("373d4c", 0.72)
const RIDE_PANEL_DENSE: Color = Color("373d4c", 0.90)
const RIDE_STRIP: Color = Color("2c2c33")
const RIDE_TEXT: Color = Color("ffffff")
const RIDE_MUTED: Color = Color("c8c9d0")
## The words standing on the main screen's field outside a white card, and the words said aside
## there, as the day's answer of 17:35 (п. 7) names them.
const PAGE_TEXT: Color = Color("ffffff")
const PAGE_MUTED: Color = Color("d5dee5")
## The panel of a block over the road: the ride's dark, kept translucent. The windows take CARD.
const PANEL: Color = RIDE_PANEL
## A surface a control rests on: the card of the window.
const SURFACE: Color = CARD
## Actions that delete something, and devices not found or failed (R76): #E72815.
const DANGER: Color = Color("e72815")
## Something on its way, e.g. a device connecting (R76).
const WARNING: Color = Color("fabf4d")
## Something that worked, e.g. a device connected, a ride saved (R76): #00A848.
const SUCCESS: Color = Color("00a848")
## Words on the orange of a main action and on the blue of a chosen one: white, SemiBold.
const ON_ACCENT: Color = Color("ffffff")
## The corner of a panel: the card's 12 (А, п. 5).
const RADIUS: int = 12
## Corners: a card 12, a button 8 (А, п. 5).
const RADIUS_CARD: int = 12
const RADIUS_BUTTON: int = 8

## The sizes of words, the only ones the program knows (А, п. 3): a window's title, a section,
## a body and a button, a hint.
const TITLE: int = 28
const SECTION: int = 20
const BODY: int = 16
const HINT: int = 13
## The ride's figures: the power large, the rest small; tabular, so the digits do not jump.
const RIDE_MAIN: int = 40
const RIDE_SIDE: int = 24
## The room of a button and of a setting's row (А, п. 5).
const BUTTON_HEIGHT: int = 48
const ROW_HEIGHT: int = 56
## The only distances (А, п. 5).
const NEAR: int = 8
const MIDDLE: int = 16
const FAR: int = 24
const WIDE: int = 32
## Inter, the one face of the program (А, п. 2): Regular and SemiBold, nothing else.
const REGULAR: String = "res://fonts/Inter-Regular.ttf"
const SEMIBOLD: String = "res://fonts/Inter-SemiBold.ttf"
## Tabular figures for the ride's numbers (А, п. 3): a column of digits keeps its width as it
## counts, so the panel of the ride does not breathe with every watt.
const FIGURES_TAG: String = "tnum"
# i18n-begin: zone and climb names are shown translated.
## Power zones 1–7 (Coggan): name and fill, of the day's palette (24.12, `TSVETA.md`); yellow
## and grey are fills, never words on the light field.
const POWER_ZONES: Array[Array] = [
	["Recovery", Color("9a9ca5")],
	["Endurance", Color("0095d1")],
	["Tempo", Color("00bc4f")],
	["Threshold", Color("ffd333")],
	["VO2max", Color("fc5b16")],
	["Anaerobic", Color("e72815")],
	["Neuromuscular", Color(0.7, 0.4, 0.95)],
]
## Heart-rate zones 1–5: name and colour.
const HEART_RATE_ZONES: Array[Array] = [
	["Very light", Color("9a9ca5")],
	["Light", Color("0095d1")],
	["Moderate", Color("00bc4f")],
	["Hard", Color("ffd333")],
	["Maximum", Color("fc5b16")],
]
## Climb categories as labelled by RideBack, easiest first.
const CLIMB_COLORS: Dictionary[String, Color] = {
	"Climb": Color("9a9ca5"),
	"Cat 4": Color("00bc4f"),
	"Cat 3": Color("ffd333"),
	"Cat 2": Color("fc5b16"),
	"Cat 1": Color("e72815"),
	"HC": Color(0.7, 0.4, 0.95),
}
## Ghost riders and pacers (R20) on the road, the map and the profile.
const GHOST_COLOR: Color = Color("fc5b16")
## The rider's own segments (R304) on the profile, the maps and in the ride's panel: a light tint
## of the accent, of the palette but apart from the climb categories and the ghost. On the maps
## it sits over the accent-blue route, so it is drawn wider there, on a dark outline.
const SEGMENT_COLOR: Color = Color(0.6, 0.84, 0.99)
# i18n-end
const POWER_COLOR: Color = Color(0.04, 0.61, 0.96)
const HEART_RATE_COLOR: Color = Color(0.95, 0.33, 0.38)
const CADENCE_COLOR: Color = Color(0.36, 0.82, 0.56)
## The program's blue, the colour of what is shown and not of what is asked: the bars of a chart,
## the map and its arrow, the spinner of a wait, the ring of the focus. А, п. 4 leaves zones,
## charts and climb categories outside the palette, and the orange stays for the one action.
const INFO: Color = Color("0196d1")
## A link's words on the light cards: a blue dark enough to read on white (at least 4.5:1),
## darker under the pointer, focus and press; a link on a dark plate takes its own light colour.
const LINK: Color = Color("0072a6")
const LINK_HOVER: Color = Color("005a82")
const LINK_PRESSED: Color = Color("00405e")
## The app's face carrying those figures, made once and kept: a dynamic font caches its own
## glyphs, and the ride asks for its numbers on every frame (А, п. 3).
static var _figures: Font = null


static func build() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = font_regular()
	theme.default_font_size = BODY
	# The windows' panels are white cards; the dark plate of `panel()` belongs to the ride and is
	# asked for there by name (24.12, запись Claude 17:35, п. 6).
	theme.set_stylebox("panel", "PanelContainer", window_panel())
	theme.set_stylebox("panel", "Panel", window_panel())
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_disabled_color", "Label", MUTED)  # a greyed word stays a word (этап 0)
	for type: String in ["Button", "OptionButton", "CheckBox"]:
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, TEXT)
		theme.set_color("font_pressed_color", type, Color.WHITE)
		theme.set_color("font_disabled_color", type, Color(TEXT, 0.35))
		# A focused button keeps its dark words: the engine's focus ink is white (этап 0, п. 4).
		theme.set_color("font_focus_color", type, TEXT)
		theme.set_color("font_hover_pressed_color", type, TEXT)
	for type: String in ["Button", "OptionButton"]:
		# A button on a white card is a field of the card: a `FIELD_EDGE` frame like the input boxes.
		theme.set_stylebox("normal", type, button_box(SURFACE, true))
		theme.set_stylebox("hover", type, button_box(Color(TEXT, 0.07)))
		theme.set_stylebox("pressed", type, button_box(Color(INFO, 0.85)))
		theme.set_stylebox("disabled", type, button_box(Color(TEXT, 0.04)))
	# Links: the words of a way (a help page, the import page) in a blue that reads on the white
	# cards; the hover, the focus and the press are darker still.
	theme.set_color("font_color", "LinkButton", LINK)
	for state: String in ["font_hover_color", "font_focus_color"]:
		theme.set_color(state, "LinkButton", LINK_HOVER)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "LinkButton", LINK_PRESSED)
	# The focus a keyboard or the remote moves (#228); a click shows none (the project's
	# gui/common/show_focus_state_on_pointer_event).
	for type: String in ["Button", "OptionButton", "CheckBox", "CheckButton"]:
		theme.set_stylebox("focus", type, focus_ring())
	theme.set_stylebox("tab_focus", "TabBar", focus_ring())
	# Every state: one left to Godot's default has margins, so a ticked box shifted and cut its
	# text off when hovered.
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	# The default boxes are dark grey, invisible on dark panels.
	theme.set_icon("unchecked", "CheckBox", _check_icon(false))
	theme.set_icon("checked", "CheckBox", _check_icon(true))
	theme.set_icon("unchecked_disabled", "CheckBox", _check_icon(false, 0.35))
	theme.set_icon("checked_disabled", "CheckBox", _check_icon(true, 0.35))

	# A field of the light windows stands out of the white card it sits in: one pixel of
	# `FIELD_EDGE`, corners by eight (запись 17:35, п. 11).
	var field: StyleBoxFlat = box(SURFACE, 8, 12, 8)
	field.set_border_width_all(1)
	field.border_color = FIELD_EDGE
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", box(Color(INFO, 0.12), 10, 12, 8))
	# A field that only shows its value (a fixed address): the same rounded field, a shade greyer.
	var read_only: StyleBoxFlat = box(BACKGROUND, 8, 12, 8)
	read_only.set_border_width_all(1)
	read_only.border_color = FIELD_EDGE
	theme.set_stylebox("read_only", "LineEdit", read_only)
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("font_uneditable_color", "LineEdit", TEXT)
	# The word that says what to type is a word said aside, not a smudge (п. 8).
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	theme.set_color("font_placeholder_color", "TextEdit", MUTED)
	# The arrows of the lists and counters: dark, as the windows' marks (п. 11).
	theme.set_icon("arrow", "OptionButton", UiIcons.texture("down", 12, TEXT))
	# The counter's two arrows, each in its state, so both are seen and pressed (24.12, запись
	# Claude 19:30, п. 2: «видна одна стрелка вверх, потому что updown это один значок»).
	for side: String in ["up", "down"]:
		for look: String in ["", "_hover", "_pressed", "_disabled"]:
			var ink: Color = TEXT if look != "_disabled" else Color(TEXT, 0.35)
			theme.set_icon(side + look, "SpinBox", UiIcons.texture(side, 12, ink))
	# The switch of two choices: chosen an info plate, the rest the white card (24.12, 19:30, п. 2).
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "CheckButton", chip(false))
	for state: String in ["checked", "checked_hover", "checked_pressed", "checked_hover_pressed"]:
		theme.set_stylebox(state, "CheckButton", chip(true))
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(state, "CheckButton", TEXT)
	for state: String in [
		"font_checked_color",
		"font_checked_hover_color",
		"font_checked_pressed_color",
		"font_pressed_color",
		"font_hover_pressed_color"
	]:
		theme.set_color(state, "CheckButton", Color.WHITE)
	# Long texts to read, such as the licences, and lists to pick from beside them.
	theme.set_stylebox("normal", "TextEdit", field)
	theme.set_stylebox("read_only", "TextEdit", field)
	theme.set_stylebox("focus", "TextEdit", StyleBoxEmpty.new())
	theme.set_color("font_color", "TextEdit", TEXT)
	theme.set_color("font_readonly_color", "TextEdit", TEXT)
	theme.set_stylebox("panel", "ItemList", box(SURFACE, 10, 6, 6))
	theme.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	theme.set_stylebox("hovered", "ItemList", box(SURFACE, 8, 8, 4))
	for state: String in [
		"selected", "selected_focus", "hovered_selected", "hovered_selected_focus"
	]:
		theme.set_stylebox(state, "ItemList", box(Color(INFO, 0.18), 8, 8, 4))
	theme.set_color("font_color", "ItemList", MUTED)
	theme.set_color("font_hovered_color", "ItemList", TEXT)
	theme.set_color("font_selected_color", "ItemList", TEXT)
	theme.set_constant("v_separation", "ItemList", 6)
	theme.set_color("guide_color", "ItemList", Color(0, 0, 0, 0))
	theme.set_stylebox("background", "ProgressBar", box(Color(TEXT, 0.1), 6, 0, 4))
	theme.set_stylebox("fill", "ProgressBar", box(INFO, 6, 0, 4))
	theme.set_stylebox("slider", "HSlider", box(Color(TEXT, 0.14), 4, 0, 3))
	theme.set_stylebox("grabber_area", "HSlider", box(INFO, 4, 0, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", box(INFO, 4, 0, 3))
	SliderStyle.paint(theme)

	# Dialogs are separate windows: their theme needs their own frame. Square and not
	# anti-aliased: rounded, faded corners let the grey show through (#48).
	var dialog: StyleBoxFlat = box(BACKGROUND, 0, FAR, MIDDLE)
	dialog.anti_aliasing = false
	theme.set_stylebox("panel", "AcceptDialog", dialog)
	var frame: StyleBoxFlat = box(BACKGROUND, RADIUS, 0, 0)
	frame.expand_margin_top = 56
	frame.expand_margin_left = 6
	frame.expand_margin_right = 6
	frame.expand_margin_bottom = 6
	frame.border_color = Color(1, 1, 1, 0.08)
	frame.set_border_width_all(1)
	theme.set_stylebox("embedded_border", "Window", frame)
	theme.set_stylebox("embedded_unfocused_border", "Window", frame)
	theme.set_color("title_color", "Window", TEXT)
	WindowChrome.paint_theme(theme)

	# The sheets' tabs: a dark band with white words, the chosen tab a plate underlined by
	# three pixels of the orange (`TSVETA.md`).
	var tab: StyleBoxFlat = box(Color(0, 0, 0, 0), 0, 14, 8)
	var current_tab: StyleBoxFlat = box(TAB_ACTIVE, 0, 14, 8)
	current_tab.border_color = ACCENT
	current_tab.border_width_bottom = 3
	theme.set_stylebox("tab_selected", "TabContainer", current_tab)
	theme.set_stylebox("tab_unselected", "TabContainer", tab)
	theme.set_stylebox("tab_hovered", "TabContainer", tab)
	theme.set_color("font_selected_color", "TabContainer", RIDE_TEXT)
	theme.set_color("font_unselected_color", "TabContainer", Color(RIDE_TEXT, 0.72))
	theme.set_color("font_hovered_color", "TabContainer", RIDE_TEXT)
	# The main screen's page row: the chosen page a white plate with dark words, on the
	# screen's own calm band (`MAIN_TOP`, painted by the start page).
	theme.set_stylebox("tab_selected", "TabBar", box(CARD, 10, 14, 6))
	theme.set_stylebox("tab_unselected", "TabBar", box(Color(0, 0, 0, 0), 10, 14, 6))
	theme.set_stylebox("tab_hovered", "TabBar", box(Color(RIDE_TEXT, 0.14), 10, 14, 6))
	theme.set_constant("h_separation", "TabBar", 4)
	theme.set_color("font_selected_color", "TabBar", TEXT)
	theme.set_color("font_unselected_color", "TabBar", RIDE_MUTED)
	theme.set_color("font_hovered_color", "TabBar", RIDE_TEXT)
	theme.set_stylebox("tabbar_background", "TabContainer", box(TAB_BAR, 0, 0, 0))
	var tab_panel: StyleBoxFlat = box(Color(0, 0, 0, 0), 0, 0, 16)
	tab_panel.border_color = EDGE
	tab_panel.border_width_top = 1
	theme.set_stylebox("panel", "TabContainer", tab_panel)

	# Scroll bars: a slim light thumb, no track.
	for bar: String in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", bar, box(Color(0, 0, 0, 0), 3, 3, 3))
		theme.set_stylebox("grabber", bar, box(Color(TEXT, 0.22), 3, 3, 3))
		theme.set_stylebox("grabber_highlight", bar, box(Color(TEXT, 0.4), 3, 3, 3))
		theme.set_stylebox("grabber_pressed", bar, box(Color(INFO, 0.6), 3, 3, 3))

	var popup: StyleBoxFlat = box(Color(BACKGROUND, 0.98), RADIUS_BUTTON, NEAR, NEAR)
	theme.set_stylebox("panel", "PopupMenu", popup)
	theme.set_stylebox("hover", "PopupMenu", box(Color(INFO, 0.35), 6, 8, 4))
	theme.set_color("font_color", "PopupMenu", TEXT)
	# The hovered line keeps its dark words on the pale blue bar (этап 0, п. 5).
	theme.set_color("font_hover_color", "PopupMenu", TEXT)
	# A panel opening under a button, e.g. the gallery's filters (R85).
	var popover: StyleBoxFlat = box(Color(BACKGROUND, 0.98), RADIUS_CARD, MIDDLE, MIDDLE)
	popover.border_color = Color(1, 1, 1, 0.1)
	popover.set_border_width_all(1)
	theme.set_stylebox("panel", "PopupPanel", popover)
	return theme


## Stable group identities, shared by road avatars, map/profile marks and the gaps panel.
static func group_color(id: int) -> Color:
	var purple: Color = POWER_ZONES[6][1]
	var colors: Array[Color] = [INFO, GHOST_COLOR, SUCCESS, WARNING, DANGER, purple, TEXT, MUTED]
	return colors[posmod(id, colors.size())]


## The panel of the light windows: a white card edged by the rule colour, the theme's default
## for `PanelContainer`, so no page paints its panels in the ride's dark (запись 17:35, п. 6).
static func window_panel() -> StyleBoxFlat:
	var box: StyleBoxFlat = box(CARD, RADIUS, 16, 14)
	box.border_color = EDGE
	box.set_border_width_all(1)
	box.anti_aliasing = true
	return box


## The main action of a screen (e.g. Ride), in the accent colour.
static func accent_button() -> StyleBoxFlat:
	return box(ACCENT, 12, 18, 10)


## Marks `button` as destroying something: a white box, a red frame, red words (`TSVETA.md`).
static func danger_button(button: Button) -> void:
	_outlined_button(button, DANGER, DANGER)


## The ordinary way of the light windows: a white box, one pixel of #535461, dark words. No
## green button is left: SUCCESS tells of a status, not of a way to press (`TSVETA.md`).
static func success_button(button: Button) -> void:
	normal_button(button)


## The rider's main way: solid orange with white words (22.12, раздел Г: «Продолжить (оранжевая)»,
## 24.12, `TSVETA.md`: «Главная: сплошная оранжевая, белые слова»).
static func primary_button(button: Button) -> void:
	_solid_button(button, ACCENT)


## The ways between the ride's settings and the ride, and the panel's cells: solid #0196D1
## with white words (`TSVETA.md`).
static func navigation_button(button: Button) -> void:
	info_button(button)


## A solid block of the chosen blue with white words.
static func info_button(button: Button) -> void:
	_solid_button(button, INFO)


## The ordinary way of the light windows: a white box, a one-pixel frame, dark words.
static func normal_button(button: Button) -> void:
	_outlined_button(button, FIELD_EDGE, TEXT)


## Words on the orange of the screen's one action: white SemiBold, as on «ОК» (запись 17:35,
## п. 9).
static func accent_words(button: Button) -> void:
	button.add_theme_font_override("font", font_semibold())
	for state: String in [
		"font_color",
		"font_hover_color",
		"font_pressed_color",
		"font_focus_color",
		"font_hover_pressed_color"
	]:
		button.add_theme_color_override(state, ON_ACCENT)
	button.add_theme_color_override("font_disabled_color", Color(ON_ACCENT, 0.4))


## A flat mark of the main screen's header, white mark and word, on the tabs' baseline
## (MENYU.md, этап 4, п. 1): 6 px above and below the text as a tab's box keeps.
static func header_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), 10, 9, 6))
	button.add_theme_stylebox_override("hover", box(Color(PAGE_TEXT, 0.18), 10, 9, 6))
	button.add_theme_stylebox_override("pressed", box(Color(INFO, 0.55), 10, 9, 6))
	for state: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		button.add_theme_color_override(state, PAGE_TEXT)
	for state: String in [
		"icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"
	]:
		button.add_theme_color_override(state, PAGE_TEXT)


## Separates groups of actions without competing with the buttons.
static func vertical_divider() -> VSeparator:
	var divider: VSeparator = VSeparator.new()
	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = Color(TEXT, 0.16)
	line.vertical = true
	divider.add_theme_stylebox_override("separator", line)
	return divider


## A white box with a coloured frame and words: the ordinary way of a light window, and the
## destructive one in the colour of DANGER (`TSVETA.md`).
static func _outlined_button(button: Button, edge: Color, words: Color) -> void:
	var box: StyleBoxFlat = button_box(CARD)
	box.set_border_width_all(1)
	box.border_color = edge
	var hover: StyleBoxFlat = box.duplicate()
	hover.bg_color = Color(edge, 0.10)
	var pressed: StyleBoxFlat = box.duplicate()
	pressed.bg_color = Color(edge, 0.22)
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	var ring: StyleBoxFlat = focus_ring()
	ring.border_color = edge
	button.add_theme_stylebox_override("focus", ring)
	# Dialogs focus their main button, which then draws in the focus colours.
	for state: String in [
		"font_color", "font_focus_color", "font_hover_color", "font_pressed_color"
	]:
		button.add_theme_color_override(state, words)
	for state: String in [
		"icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"
	]:
		button.add_theme_color_override(state, words)


## A solid block of `color` with white words: the screen's main action and the chosen blue.
static func _solid_button(button: Button, color: Color) -> void:
	button.add_theme_stylebox_override("normal", button_box(color))
	button.add_theme_stylebox_override("hover", button_box(color.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", button_box(color.darkened(0.12)))
	var ring: StyleBoxFlat = focus_ring()
	# The focus on a solid block: a white line, not the block's own colour.
	ring.border_color = RIDE_TEXT
	button.add_theme_stylebox_override("focus", ring)
	for state: String in [
		"font_color",
		"font_focus_color",
		"font_hover_color",
		"font_pressed_color",
		"font_hover_pressed_color"
	]:
		button.add_theme_color_override(state, ON_ACCENT)
	for state: String in [
		"icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"
	]:
		button.add_theme_color_override(state, ON_ACCENT)


## An icon button's box: square around a 20 px icon and as tall as a text button beside it.
## Every state needs the same margins, or the icon shifts when the box changes on hover.
static func icon_button(color: Color) -> StyleBoxFlat:
	return box(color, 10, 9, 9)


## The ink of a whole subtree: a local theme of words for labels and buttons, laid over the
## chain of themes the app carries. The windows' two surfaces ask for it where a box stands on a
## field of another surface: the cards of the calm blue main screen keep dark words, the words of
## the pages outside a card read white (24.12, запись Claude 17:35, пп. 6-7). Godot reads the
## colour of a word by the type of the word, so an override of the box's own type reaches no
## label: a theme of types is what works.
static func ink_theme(ink: Color) -> Theme:
	var words: Theme = Theme.new()
	for kind: String in ["Label", "Button"]:
		words.set_color("font_color", kind, ink)
		words.set_color("font_hover_color", kind, ink)
		words.set_color("font_pressed_color", kind, ink)
		words.set_color("font_focus_color", kind, ink)
	words.set_color("font_disabled_color", "Label", Color(ink, 0.45))
	return words


## A list entry that can be dragged; the highlighted one marks the HUD's large figure. The
## chosen half of a switch and a marked entry: solid blue with white words; the plain one: a
## white box with the field's frame (запись 17:35, п. 12).
static func chip(highlighted: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = box(INFO if highlighted else CARD, 8, 12, 4)
	box.border_color = INFO if highlighted else FIELD_EDGE
	box.set_border_width_all(1)
	return box


## A chip that turns on and off, e.g. a filter (R67): highlighted while on. `text` is shown as
## given and translated by the button.
static func toggle_chip(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Its own height, not that of a taller neighbour in its row.
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 13)
	var hover: StyleBoxFlat = chip(false)
	hover.bg_color = Color(TEXT, 0.07)
	button.add_theme_stylebox_override("normal", chip(false))
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", chip(true))
	button.add_theme_stylebox_override("hover_pressed", chip(true))
	# The words of a chip: dark on white, white on the chosen blue.
	for state: String in ["font_color", "font_focus_color", "font_hover_color"]:
		button.add_theme_color_override(state, TEXT)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, ON_ACCENT)
	# The theme's own is larger: a chip disabled for a moment would grow and move its row.
	button.add_theme_stylebox_override("disabled", chip(false))
	return button


## A plain button as large as a `toggle_chip`, for an action in a row of chips: `text` in
## the accent colour, with `icon`.
static func chip_action(text: String, icon: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.icon = UiIcons.texture(icon, 16, INFO)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", INFO)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_pressed_color", TEXT)
	var plain: StyleBoxFlat = chip(false)
	plain.bg_color = Color(0, 0, 0, 0)
	plain.border_color = Color(0, 0, 0, 0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, plain)
	return button


## A highlighted chip as large as a button, for a mark in a row of buttons (the active rider).
static func button_chip() -> StyleBoxFlat:
	var box: StyleBoxFlat = button_box(Color(ACCENT, 0.22))
	box.border_color = Color(ACCENT, 0.6)
	box.set_border_width_all(1)
	return box


## A rider's initial in a round accent badge, standing in for a face (#191).
static func initial(rider_name: String, size: int = 40) -> PanelContainer:
	var badge: PanelContainer = PanelContainer.new()
	badge.custom_minimum_size = Vector2(size, size)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", box(INFO, size / 2, 0, 0))
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = rider_name.strip_edges().left(1).to_upper()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size / 2)
	badge.add_child(label)
	return badge


## The ink of a chart series' word on a white card: the series colour itself is too light to
## read there, so the word takes a darkened kin of it (24.12, запись Claude 19:30, п. 2:
## «Fitness/Fatigue/Form», «Last 6 weeks» на белой карточке).
static func series_ink(series: Color) -> Color:
	return series.darkened(0.5)


## A caption label: small, muted, upper case; `text` follows the interface language. Over the
## ride (`on_ride`) it is the light grey of the ride's blocks, not the ink of the windows
## (24.12, запись Claude 17:35, п. 1). Words said aside on the page's own field (`on_page`) take
## the light grey of the field (24.12, запись Claude 19:30, п. 2: «пояснения PAGE_MUTED»).
static func caption(text: String, on_ride: bool = false, on_page: bool = false) -> Label:
	var label: Label = Label.new()
	# Upper case only when drawn: the label looks up `text` itself (captions are built early).
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	label.uppercase = true
	label.text = text
	label.add_theme_font_size_override("font_size", 11)
	var ink: Color = MUTED
	if on_ride:
		ink = RIDE_MUTED
	elif on_page:
		ink = PAGE_MUTED
	label.add_theme_color_override("font_color", ink)
	return label


## A field's caption: 13 px, the window's ink, not in capitals (MENYU.md, этап 1, п. 6).
static func field_caption(text: String) -> Label:
	var label: Label = caption(text)
	label.uppercase = false
	label.add_theme_font_size_override("font_size", HINT)
	return label


## A value label in the given size: the ride's figures are tabular, so a column of digits keeps
## its width as it counts and the block of the ride does not breathe (А, п. 3). Over the ride
## (`on_ride`) the figures are white on the dark plate (24.12, запись Claude 17:35, п. 1).
static func value(size: int, on_ride: bool = false) -> Label:
	var label: Label = Label.new()
	label.text = "--"
	label.add_theme_font_override("font", font_figures())
	label.add_theme_font_size_override("font_size", size)
	if on_ride:
		label.add_theme_color_override("font_color", RIDE_TEXT)
	return label


## Lets `option` be narrower than its longest item, which it then cuts short, so the row it is
## in fits a small window (R94); the list still shows the items whole.
static func narrowable(option: OptionButton) -> void:
	option.fit_to_longest_item = false
	option.clip_text = true


## The Cancel button of a dialog Godot builds itself, as `ConfirmationDialog` does: AcceptDialog
## adds it beside OK and offers no way to read it back, and this project's GDScript is typed, so
## calling a method the class has not would break the script. The button is taken where it
## stands: the dialog's own row, right of `get_ok_button()` (R344).
static func cancel_button(dialog: AcceptDialog) -> Button:
	var ok: Button = dialog.get_ok_button()
	var cancel: Button = null
	for button: Node in dialog.find_children("*", "Button", true, false):
		if button != ok:
			cancel = button as Button
	return cancel if cancel != null else ok


## `content` scrolling up and down, never sideways, for a page or dialog taller than a small
## window (R94).
static func scrolling(content: Control) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll_down_only(scroll)
	scroll.add_theme_constant_override("scrollbar_h_separation", 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return scroll


## Lets `scroll` scroll up and down but never sideways, and keeps its bar's room whether the
## bar shows or not (R53). Content that reflows (R94) is taller when narrower: had the bar
## taken its room as it came, the narrower content could need it, the wider one not, and the
## layout would swap between the two without end until the app crashed.
static func scroll_down_only(scroll: ScrollContainer) -> void:
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	scroll.add_child(TouchScroll.new(), false, Node.INTERNAL_MODE_BACK)


## The font file at `path`, read as the build carries it: imported, then raw (a build that ships
## its fonts unimported), and only at the last the engine's own face, so a window opens and says
## what it holds (R345).
static func font_file(path: String) -> Font:
	if ResourceLoader.exists(path):
		var loaded: Font = ResourceLoader.load(path) as Font
		if loaded != null:
			return loaded
	var raw: FontFile = FontFile.new()
	if raw.load_dynamic_font(path) == OK:
		return raw
	return ThemeDB.fallback_font


## Inter Regular, the face of the words.
static func font_regular() -> Font:
	return font_file(REGULAR)


## Inter SemiBold, the face of names and actions.
static func font_semibold() -> Font:
	return font_file(SEMIBOLD)


## The face of the ride's figures: SemiBold with tabular digits; the plain face when the file
## cannot be read, so the numbers are never left without a font (А, п. 2-3).
static func font_figures() -> Font:
	if _figures != null:
		return _figures
	# The figures ride on a variation of the program's own face: an exported package answers its
	# font by -1 and logs an error (4.7, FontVariation).
	var variation: FontVariation = FontVariation.new()
	variation.base_font = font_semibold()
	# The features are keyed by the tag's number: a word becomes 0 and the digits jump (4.7).
	variation.opentype_features = {
		TextServerManager.get_primary_interface().name_to_tag(FIGURES_TAG): 1
	}
	_figures = variation
	return _figures


## A section's name: the word above a block of rows, with a rule under it (А, п. 3). Standing on
## the page's calm field (`on_page`) the name reads white with a light rule (24.12, запись
## Claude 19:30, п. 2: «заголовки PAGE_TEXT»; «Недели» в белой карточке остаётся тёмным).
static func section(caption: String, on_page: bool = false) -> Control:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", NEAR)
	var label: Label = Label.new()
	label.text = caption
	label.add_theme_font_override("font", font_semibold())
	label.add_theme_font_size_override("font_size", SECTION)
	label.add_theme_color_override("font_color", PAGE_TEXT if on_page else TEXT)
	rows.add_child(label)
	var rule: Panel = Panel.new()
	rule.custom_minimum_size = Vector2(0, 2)
	# On the page's field the rule is a light line of the field, not the dark edge of the windows.
	rule.add_theme_stylebox_override(
		"panel", box(Color(PAGE_TEXT, 0.35) if on_page else EDGE, 1, 0, 0)
	)
	rows.add_child(rule)
	return rows


## A row of a window: the name of the setting and the word under it, one control at the row's
## end; the row keeps the height the settings are laid out in (Д, А).
static func row(text: String, control: Control, hint: String = "", width: float = 320.0) -> Control:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", MIDDLE)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A row is 64 tall with its hint, 56 without (MENYU.md, этап 2, п. 1).
	line.custom_minimum_size.y = 56.0 if hint.is_empty() else 64.0
	var titles: VBoxContainer = VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The name of a setting keeps a width of its own, so its words never fall to one letter
	# a line: the screenshot showed «Единицы» printed in a column (запись 17:35, п. 13).
	titles.custom_minimum_size.x = 140
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", font_semibold())
	label.add_theme_font_size_override("font_size", BODY)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The name wraps, so its words never set the floor under the window's width (R94).
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(label)
	if not hint.is_empty():
		titles.add_child(hint_label(hint))
	line.add_child(titles)
	# The element stands at the right, the same 320 wide in every row (MENYU.md, этап 2, п. 2):
	# no branch puts it under the name any more.
	control.custom_minimum_size.x = width
	control.size_flags_horizontal = Control.SIZE_SHRINK_END
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(control)
	# The 1 px rule between rows and the 24 px at their sides (MENYU.md, этап 2, п. 1).
	var plate: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.border_color = EDGE
	box.border_width_bottom = 1
	box.content_margin_left = 24.0
	box.content_margin_right = 24.0
	plate.add_theme_stylebox_override("panel", box)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_child(line)
	return plate


## A row that fills the page, for a card or a chart wider than the rows.
static func full(child: Control) -> Control:
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return child


## A note in a row: the hint's size, muted, wrapping to the row's width.
static func hint_label(hint: String) -> Label:
	var note: Label = Label.new()
	note.text = hint
	note.add_theme_font_size_override("font_size", HINT)
	note.add_theme_color_override("font_color", MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_FILL
	return note


## A card: the window's surface, an edge, a soft shadow (А, п. 4-5). A control the theme draws;
## `content` is the box of rows it holds.
static func card(content: Control, panel: PanelContainer = null) -> PanelContainer:
	var box_panel: PanelContainer = panel if panel != null else PanelContainer.new()
	var box: StyleBoxFlat = box(CARD, RADIUS_CARD, MIDDLE, MIDDLE)
	# The card takes the width of the window it stands in, so a page of cards never leaves an
	# empty strip at the right (24.12, запись Claude 17:35, п. 14).
	box_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.border_color = EDGE
	box.set_border_width_all(1)
	box.shadow_color = Color(0, 0, 0, 0.22)
	box.shadow_size = 8
	box.anti_aliasing = true
	box_panel.add_theme_stylebox_override("panel", box)
	# The words of a card read on the white of the card, whatever the page's field is
	# (`TSVETA.md`; запись 17:35, п. 6-7). The ink is set for the types of words: an override
	# of the box's own type is read by no label.
	box_panel.theme = ink_theme(TEXT)
	box_panel.add_child(content)
	return box_panel


## A card of a device's slot: its name, the device it holds, and how that device is doing (R76).
static func slot(caption: String, body: Control, state: Label) -> PanelContainer:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", NEAR)
	var label: Label = Label.new()
	label.text = caption
	label.uppercase = true
	label.add_theme_font_override("font", font_semibold())
	label.add_theme_font_size_override("font_size", HINT)
	label.add_theme_color_override("font_color", MUTED)
	rows.add_child(label)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(body)
	state.add_theme_font_size_override("font_size", HINT)
	state.add_theme_color_override("font_color", MUTED)
	rows.add_child(state)
	return card(rows)


## The one action of a screen, in the accent: ОК, «Поехали», «Продолжить» (А, п. 4).
static func primary(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	return paint_primary(button)


## A plain action of the window's surface: the accent belongs to the one action of a screen, and
## to the chosen thing only (А, п. 4).
static func secondary(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	return paint_secondary(button)


## Paints an existing button as the one action of a screen: the accent under dark words.
static func paint_primary(button: Button) -> Button:
	button.add_theme_font_override("font", font_semibold())
	button.add_theme_font_size_override("font_size", BODY)
	for name: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		button.add_theme_color_override(name, ON_ACCENT)
	button.add_theme_color_override("font_disabled_color", Color(ON_ACCENT, 0.4))
	button.add_theme_stylebox_override("normal", box(ACCENT, RADIUS_BUTTON, MIDDLE, NEAR))
	button.add_theme_stylebox_override(
		"hover", box(ACCENT.lightened(0.12), RADIUS_BUTTON, MIDDLE, NEAR)
	)
	button.add_theme_stylebox_override(
		"pressed", box(ACCENT.darkened(0.15), RADIUS_BUTTON, MIDDLE, NEAR)
	)
	button.add_theme_stylebox_override(
		"disabled", box(Color(ACCENT, 0.35), RADIUS_BUTTON, MIDDLE, NEAR)
	)
	button.add_theme_stylebox_override("focus", focus_ring(RADIUS_BUTTON))
	button.custom_minimum_size.y = BUTTON_HEIGHT
	return button


## Paints an existing button as a plain action of the window's surface.
static func paint_secondary(button: Button) -> Button:
	button.add_theme_font_override("font", font_semibold())
	button.add_theme_font_size_override("font_size", BODY)
	# A frame like a field's, and a dark wash for hover: `lightened` from white shows nothing.
	button.add_theme_stylebox_override("normal", button_box(CARD, true))
	button.add_theme_stylebox_override("hover", button_box(Color(TEXT, 0.07).blend(CARD), true))
	button.add_theme_stylebox_override("pressed", button_box(Color(TEXT, 0.12).blend(CARD), true))
	button.add_theme_stylebox_override("focus", focus_ring(RADIUS_BUTTON))
	button.custom_minimum_size.y = BUTTON_HEIGHT
	return button


## A sheet's body: its content in a scroll of its own, given the room the sheet has (R345, R94).
## A scroll that reserves its bar names no height of its own at all, and a sheet of rows hands it
## none, so its content is drawn and clipped away at once: the body takes the sheet's room.
static func sheet_body(content: Control) -> ScrollContainer:
	var scroll: ScrollContainer = scrolling(content)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return scroll


static func box(color: Color, radius: int, horizontal: int, vertical: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	box.anti_aliasing = true
	return box


## The ring round what has the focus, for keyboard and remote navigation (#228): an accent
## line `outside` pixels outside a control's edge, rounded as its corners (`radius`) are.
static func focus_ring(radius: int = 10, outside: int = 3) -> StyleBoxFlat:
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.border_color = INFO
	ring.set_corner_radius_all(radius + outside)
	ring.set_expand_margin_all(outside)
	ring.anti_aliasing = true
	return ring


## The plate of a button: `framed` gives it the field's one-pixel edge, so a plain button on a
## white card is seen as a place to press (24.12, запись Claude 19:30, п. 2).
static func button_box(color: Color, framed: bool = false) -> StyleBoxFlat:
	var plate: StyleBoxFlat = box(color, RADIUS_BUTTON, MIDDLE, NEAR)
	if framed:
		plate.set_border_width_all(1)
		plate.border_color = FIELD_EDGE
	return plate


## A time as m:ss, or h:mm:ss from an hour.
static func duration(seconds: float) -> String:
	var total: int = roundi(seconds)
	if total >= 3600:
		return "%d:%02d:%02d" % [total / 3600, total / 60 % 60, total % 60]
	return "%d:%02d" % [total / 60, total % 60]


## A size on disk in the units riders know from their drives, e.g. "238 MB" or "1.3 GB":
## powers of 1000, not the 1024 of MiB and GiB.
static func bytes(size: int) -> String:
	var units: Array[String] = ["B", "kB", "MB", "GB", "TB"]
	var value: float = size
	var unit: int = 0
	# From 999.5 on, the value would round to 1000 of its unit: one of the next instead.
	while value >= 999.5 and unit < units.size() - 1:
		value /= 1000.0
		unit += 1
	if unit > 0 and value < 9.95:
		return "%.1f %s" % [value, units[unit]]
	return "%d %s" % [roundi(value), units[unit]]


## Local date and time of a Unix timestamp, e.g. "Sat 3 Oct 2026, 07:15"; the date alone is
## the part before the comma.
static func date(unix_s: int) -> String:
	var bias_minutes: int = Time.get_time_zone_from_system().get("bias", 0)
	var local: Dictionary = Time.get_datetime_dict_from_unix_time(unix_s + bias_minutes * 60)
	# i18n-begin
	var weekdays: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
	var months: Array[String] = [
		"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
	]
	# i18n-end
	var weekday: int = local["weekday"]
	var month: int = local["month"]
	return (
		"%s %d %s %d, %02d:%02d"
		% [
			TranslationServer.translate(weekdays[weekday]),
			local["day"],
			TranslationServer.translate(months[month - 1]),
			local["year"],
			local["hour"],
			local["minute"]
		]
	)


## An 18 px check box: a light outline, or an accent square with a white tick.
## A ticked box, e.g. for a finished step.
static func check_icon() -> ImageTexture:
	return _check_icon(true)


static func _check_icon(checked: bool, alpha: float = 1.0) -> ImageTexture:
	const SIZE: int = 18
	var image: Image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var outline: Color = Color(TEXT, 0.55 * alpha)
	var fill: Color = Color(ACCENT, alpha)
	for y: int in range(1, SIZE - 1):
		for x: int in range(1, SIZE - 1):
			# Corners left out for a slightly rounded look.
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
