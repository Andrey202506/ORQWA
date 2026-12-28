class_name WindowChrome
extends RefCounted
## The chrome every window of the app shares (MENYU.md, этап 1): the title strip of 56 px with
## its word 28 px SemiBold in the middle and the cross of 24 px at its right. Painted in one
## place for all the windows: the theme takes the title, `polish` the rest.


## The theme's part of the chrome: the title's strip height, its word and the cross.
static func paint_theme(theme: Theme) -> void:
	theme.set_constant("title_height", "Window", 56)
	theme.set_font("title_font", "Window", UiTheme.font_semibold())
	theme.set_font_size("title_font_size", "Window", 28)
	for kind: String in ["close", "close_hover"]:
		theme.set_icon(kind, "Window", UiIcons.texture("cross", 24, UiTheme.TEXT))
	theme.set_icon(
		"close_pressed", "Window", UiIcons.texture("cross", 24, Color(UiTheme.TEXT, 0.6))
	)
	# The bottom row of a dialog's buttons (MENYU.md, этап 1, п. 2): each at least 160 wide and
	# 48 tall, 16 apart. The frame's bottom margin is the 24 px under the row.
	theme.set_constant("buttons_min_width", "AcceptDialog", 160)
	theme.set_constant("buttons_min_height", "AcceptDialog", UiTheme.BUTTON_HEIGHT)
	theme.set_constant("buttons_separation", "AcceptDialog", 16)
	# 24 px under the row: the dialog's own frame keeps the margin.
	var panel: StyleBox = theme.get_stylebox("panel", "AcceptDialog")
	if panel is StyleBoxFlat:
		(panel as StyleBoxFlat).content_margin_bottom = 24.0


## The window's own part of the chrome: an embedded window draws its word from the window's
## own cache, which does not pick the theme's title word up; the same 28 px SemiBold is put on
## the window itself. Called once for every window of the app by `DialogWindows`.
static func polish(window: Window) -> void:
	window.add_theme_font_override("title_font", UiTheme.font_semibold())
	window.add_theme_font_size_override("title_font_size", UiTheme.TITLE)
