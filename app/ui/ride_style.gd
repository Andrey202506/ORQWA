class_name RideStyle
extends RefCounted
## The styles of the blocks that ride over the road (24.12: the theme grew the day's two
## surfaces, and the ride's own plate, bar, cell and mark moved out of `UiTheme` here, so the
## theme stays under the lint's limit. The colours stay in `UiTheme`, under the prefix `RIDE_`,
## and are read from there.


## The translucent card used for HUD and setup panels; opaque with `alpha` 1, for a panel
## over other windows rather than the 3D scene.
## The translucent card of a block over the road; opaque with `alpha` 1, for a panel over other
## windows rather than the 3D scene. The windows' panels take `window_panel()`.
static func panel(alpha: float = UiTheme.PANEL.a) -> StyleBoxFlat:
	var box: StyleBoxFlat = UiTheme.box(Color(UiTheme.PANEL, alpha), UiTheme.RADIUS, 16, 14)
	box.border_color = Color(1, 1, 1, 0.07)
	box.set_border_width_all(1)
	box.shadow_color = Color(0, 0, 0, 0.22)
	box.shadow_size = 12
	box.anti_aliasing = true
	return box


## The slim bar of icon buttons over the 3D scene (#189).
static func bar() -> StyleBoxFlat:
	return UiTheme.box(UiTheme.PANEL, 12, 6, 4)


## The box of a panel that rides over the ride's picture: the same box, denser, so the ride's
## numbers do not shine through the words under it (24.12, запись Claude 15:15, п. 10).
static func bar_dense() -> StyleBoxFlat:
	var box: StyleBoxFlat = UiTheme.box(UiTheme.PANEL, 12, 6, 4)
	# The flat box keeps its fill in `bg_color`; the alpha is what the panel needs denser.
	box.bg_color = Color(UiTheme.PANEL.r, UiTheme.PANEL.g, UiTheme.PANEL.b, 0.85)
	return box


## The dark plate a row and its label stand on inside a block over the road: #2C2C33 (п. 2;
## запись 17:35, п. 5).
static func strip() -> StyleBoxFlat:
	return UiTheme.box(UiTheme.RIDE_STRIP, UiTheme.RADIUS_BUTTON, 10, 6)


## A button background for use over the 3D scene, as dark as the HUD panels.
static func hud_button() -> StyleBoxFlat:
	return UiTheme.button_box(UiTheme.PANEL)


## Persistent ride status over the course, with enough contrast in bright scenes.
static func pause_banner() -> StyleBoxFlat:
	var box: StyleBoxFlat = panel(0.97)
	box.border_color = Color(UiTheme.WARNING, 0.7)
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


## A speed of a ride simulated without a trainer, on the dark plate above the panel: white
## words, the chosen one a solid blue block (запись 17:35, п. 5).
static func ride_chip(button: Button) -> void:
	var box: StyleBoxFlat = UiTheme.box(Color(UiTheme.RIDE_TEXT, 0.1), UiTheme.RADIUS_BUTTON, 10, 4)
	box.set_border_width_all(1)
	box.border_color = Color(UiTheme.RIDE_TEXT, 0.35)
	var hover: StyleBoxFlat = box.duplicate()
	hover.bg_color = Color(UiTheme.RIDE_TEXT, 0.2)
	var chosen: StyleBoxFlat = UiTheme.box(UiTheme.INFO, UiTheme.RADIUS_BUTTON, 10, 4)
	chosen.set_border_width_all(1)
	chosen.border_color = UiTheme.INFO
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("hover_pressed", chosen)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(state, UiTheme.RIDE_TEXT)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, UiTheme.ON_ACCENT)


## A cell of the ride's panel of actions: solid #0196D1 rounded by eight, the white mark in
## its middle, a white word under it, a white focus frame two pixels wide (`TSVETA.md`).
static func cell_button(button: Button) -> void:
	var box: StyleBoxFlat = UiTheme.box(UiTheme.INFO, UiTheme.RADIUS_BUTTON, 6, 4)
	var hover: StyleBoxFlat = UiTheme.box(UiTheme.INFO.lightened(0.12), UiTheme.RADIUS_BUTTON, 6, 4)
	var pressed: StyleBoxFlat = UiTheme.box(
		UiTheme.INFO.darkened(0.12), UiTheme.RADIUS_BUTTON, 6, 4
	)
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", hover)
	# The mark stands in the middle of the cell, the word under it (24.12, запись Claude
	# 19:30, п. 2: «значок „Пауза“ и другие прижаты в клетке влево»).
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state: String in [
		"icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"
	]:
		button.add_theme_color_override(state, UiTheme.ON_ACCENT)
	var ring: StyleBoxFlat = UiTheme.focus_ring()
	ring.set_border_width_all(2)
	ring.border_color = UiTheme.RIDE_TEXT
	button.add_theme_stylebox_override("focus", ring)


## Makes `button` one of the ride's icon buttons: the mark drawn at `size` pixels in the colour
## of what rides over the road (white), a tooltip, no focus of its own, and the flat states the
## bar's buttons have (#189, R276, 24.12 п. 10; 24.12 `TSVETA.md`, п. 2: the marks over the ride
## are white, the marks of the windows dark).
static func tool_button(
	button: Button, icon: String, tooltip: String, size: int = 20, mark: Color = UiTheme.RIDE_TEXT
) -> void:
	button.icon = UiIcons.texture(icon, size, mark)
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	for state: String in [
		"icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"
	]:
		button.add_theme_color_override(state, mark)
	button.add_theme_stylebox_override("normal", UiTheme.icon_button(Color.TRANSPARENT))
	button.add_theme_stylebox_override("hover", UiTheme.icon_button(Color(1, 1, 1, 0.13)))
	button.add_theme_stylebox_override("pressed", UiTheme.icon_button(Color(UiTheme.INFO, 0.85)))
