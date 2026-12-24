class_name RideMenuButton
extends Button
## The ride's way into its menu: the orange word in the corner of the view (R342, R346). The
## pause and the menu are one action, the same the tools' button and the keys take, so the rider
## never stands paused with no ways on the screen. Moved out of the corner's row whole (24.12,
## п. 10): the words, the painting and the signal are the hotspot's own, nothing else.

## The ride's menu was asked for: the pause and the menu are one action (R342).
signal menu_requested

## The ride has ended, or the compact overlay took the screen: the corner's word keeps away with
## the panel, pointer or not (R346; 24.12, запись Claude 14:50).
var frozen: bool = false:
	set(value):
		frozen = value
		visible = not value


func _init() -> void:
	text = tr("Menu")
	focus_mode = Control.FOCUS_NONE
	add_theme_font_override("font", UiTheme.font_semibold())
	add_theme_font_size_override("font_size", UiTheme.BODY)
	add_theme_color_override("font_color", UiTheme.ON_ACCENT)
	add_theme_color_override("font_hover_color", UiTheme.ON_ACCENT)
	add_theme_color_override("font_pressed_color", UiTheme.ON_ACCENT)
	# The corner's own button: the market's orange, on the dark view it rides over (R345).
	for state: String in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, _corner_box())
	pressed.connect(menu_requested.emit)


func _corner_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = UiTheme.ACCENT
	box.set_corner_radius_all(6)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box


## The corner of the ride's view: 24 px in from the bottom left, growing up and right, and
## nothing else shares the corner (22.12, п. 10: the placement lives with the word it places).
func place_in_corner() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_BEGIN
