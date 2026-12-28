class_name RideGhost
extends RefCounted
## The ghost's card over the right column, and the ghost on the map and the elevation profile
## (R48). Moved out of the ride's screen on 24.12 (section В): the screen had reached its line
## limit, and this block is self-contained. The nodes live in the screen's tree.

## The card itself, owned by the tree once `build` places it.
var panel: PanelContainer = PanelContainer.new()
var _name: Label = UiTheme.caption("")
var _gap: Label = UiTheme.value(20)


## Places the card under the other panels of the ride's `column`.
func build(column: Control) -> void:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_name.add_theme_color_override("font_color", UiTheme.GHOST_COLOR)
	rows.add_child(_name)
	rows.add_child(_gap)
	panel.add_child(rows)
	panel.hide()
	column.add_child(panel)


func hide_card() -> void:
	panel.hide()


## The ghost (`ride_state()["ghost"]`) on the map and profile, and the time gap to it.
func show_ghost(ghost: Variant, minimap: Minimap, profile: ElevationProfile) -> void:
	if ghost == null:
		panel.hide()
		minimap.set_ghost(Vector2.ZERO, false)
		profile.set_ghost_distance(-1.0)
		return
	var info: Dictionary = ghost
	var x_m: float = info["x"]
	var y_m: float = info["y"]
	var distance_m: float = info["distance_m"]
	var ghost_name: String = info["name"]
	minimap.set_ghost(Vector2(x_m, y_m), true)
	profile.set_ghost_distance(distance_m)
	# The card's word: a ghost that replays one of the rider's own rides is their past ride, with
	# the day its file carries. Without a day it is a rival, and never the stem of a file
	# ("ACTIVITY_1234567890" is not a word a rider reads); a pacer keeps its own name (раздел В).
	var recorded: bool = info.get("from_ride", false)
	if recorded:
		var day: String = _day_of(info)
		_name.text = tr("Rival") if day.is_empty() else "%s · %s" % [tr("Last ride"), day]
	else:
		_name.text = ghost_name.to_upper()
	if info["gap_s"] == null:
		_gap.text = tr("Finished")
		_gap.remove_theme_color_override("font_color")
	else:
		var gap: float = info["gap_s"]
		var behind: bool = gap > 0.0
		_gap.text = ((tr("%s behind") if behind else tr("%s ahead")) % UiTheme.duration(absf(gap)))
		_gap.add_theme_color_override(
			"font_color", UiTheme.HEART_RATE_COLOR if behind else UiTheme.CLIMB_COLORS["Cat 4"]
		)
	panel.show()


## The day of the ride a ghost replays, as the core read it from the file's name; empty when the
## name carries none (раздел В).
static func _day_of(info: Dictionary) -> String:
	var value: Variant = info.get("ride_day")
	if value == null:
		return ""
	var day: String = value
	return day
