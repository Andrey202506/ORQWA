class_name RideDim
extends ColorRect
## The darkening under the ride's menu (22.12, раздел Г: «фон затемнён»). The ride is paused and
## its menu stands over the view; the view behind the menu goes dark, so the card of ways is the
## one thing the rider reads, and nothing of the ride answers clicks while the menu is open.
##
## The panel of actions, the corner's word and the moments' cards hide away with it: the menu is
## the ride's only way while it stands, and its "Resume" is the way back.

## How dark the ride goes under the menu: the road is still readable, the card is the brightest.
const SHADE: Color = Color(0.0, 0.0, 0.0, 0.55)


func _init() -> void:
	color = SHADE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


## Darkens the ride: the menu is standing over it.
func show_dim() -> void:
	visible = true


## Lets the ride through again: the menu is closed.
func hide_dim() -> void:
	visible = false
