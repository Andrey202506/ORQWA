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
