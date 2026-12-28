class_name ClimbPanel
extends PanelContainer
## Progress on the climb the rider is on during a ride: its category in its colour, which of the
## route's climbs it is, and the ascent, distance and gradient still to go. Hidden between climbs.

const KM_PER_MILE: float = 1.609344
const METERS_PER_FOOT: float = 0.3048

var imperial: bool = false
var _title: Label = UiTheme.caption("", true)
var _left: Label = UiTheme.value(14, true)
## The climb's category lives in this small square, not in the coloured word: green on the
## ride's dark plate read badly (запись Claude 20:20, п. 5).
var _mark: Panel = Panel.new()


func _init() -> void:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", UiTheme.NEAR)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	rows.add_child(_title)
	rows.add_child(_left)
	_mark.custom_minimum_size = Vector2(8, 8)
	_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_mark)
	line.add_child(rows)
	var style: StyleBoxFlat = RideStyle.panel()
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)
	add_child(line)
	hide()


## Shows `climb` (`ride_state()["climb"]`); null hides the panel.
func show_climb(climb: Variant) -> void:
	if climb == null:
		hide()
		return
	var info: Dictionary = climb
	var index: int = info["index"]
	var count: int = info["count"]
	var category: String = info["category"]
	var left_m: float = info["length_m"] - info["ridden_m"]
	var grade: float = info["grade"]
	var ascent_m: float = info["remaining_ascent_m"]
	_title.text = (tr("%s  ·  climb %d of %d") % [tr(category).to_upper(), index + 1, count])
	var color: Color = UiTheme.CLIMB_COLORS.get(category, UiTheme.RIDE_MUTED)
	# The words stay the ride's muted ink; the colour of the category is the square (п. 5).
	_title.add_theme_color_override("font_color", UiTheme.RIDE_MUTED)
	_left.add_theme_color_override("font_color", UiTheme.RIDE_MUTED)
	var mark: StyleBoxFlat = StyleBoxFlat.new()
	mark.bg_color = color
	mark.anti_aliasing = false
	_mark.add_theme_stylebox_override("panel", mark)
	# What is left of the climb in one honest line: the ascent, the distance, the grade, in the
	# rider's units, digits and words (раздел В: «осталось 124 м · 2,0 км · 7,0 %»).
	var left_ascent: String = (
		"%d %s"
		% [
			roundi(ascent_m / (METERS_PER_FOOT if imperial else 1.0)),
			RideUnits.elevation(imperial),
		]
	)
	var left_grade: String = "%s %%" % RideUnits.number(grade, 1)
	_left.text = (
		tr("To go: %s · %s · %s")
		% [
			left_ascent,
			short_distance(left_m, imperial),
			left_grade,
		]
	)
	show()


## A distance left on the road as the panels show it: "1.2 km", "350 m", "0.75 mi", in the
## rider's language and with its digits (раздел В: «2,0 км»).
static func short_distance(meters: float, in_miles: bool) -> String:
	if in_miles:
		return "%s %s" % [RideUnits.number(meters / 1000.0 / KM_PER_MILE, 2), RideUnits.word("mi")]
	if meters >= 1000.0:
		return "%s %s" % [RideUnits.number(meters / 1000.0, 1), RideUnits.word("km")]
	return "%d %s" % [roundi(meters), RideUnits.word("m")]
