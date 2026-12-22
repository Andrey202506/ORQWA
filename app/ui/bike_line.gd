class_name BikeLine
extends HBoxContainer
## The bike the ride will run on, in one line above the button that starts it (R342): the type,
## the surface and the position the rider chose, and the two weights the physics rides with —
## the rider's and the bike's. The choice lives in the profile, where nobody looks for it before
## a ride, so the line names it and the button walks there.

## The rider wants to change the bike, the surface or the position.
signal profile_requested

var _line: Label = Label.new()
var _change: Button = Button.new()


func _init() -> void:
	add_theme_constant_override("separation", 10)
	_line.add_theme_font_size_override("font_size", UiTheme.BODY)
	_line.add_theme_color_override("font_color", UiTheme.MUTED)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_line)
	_change.text = tr("Change")
	UiTheme.navigation_button(_change)
	_change.pressed.connect(profile_requested.emit)
	add_child(_change)


## The rider's current choice, as the physics of the ride takes it. A bike with no weight of its
## own in the profile rides on the weight the preset suggests.
func show_profile(profile: Dictionary) -> void:
	var bike_key: String = profile.get("bike_type", "road")
	var surface_key: String = profile.get("surface", "asphalt")
	var position_key: String = profile.get("riding_position", "middle")
	var bike: String = tr("Road bike")
	match bike_key:
		"gravel":
			bike = tr("Gravel bike")
		"mtb":
			bike = tr("Mountain bike")
		"fat":
			bike = tr("Fat bike")
	var surface: String = tr("Asphalt")
	match surface_key:
		"gravel":
			surface = tr("Gravel")
		"dirt":
			surface = tr("Dirt")
	var position: String = tr("On the hoods")
	match position_key:
		"low":
			position = tr("On the drops")
		"upright":
			position = tr("Sitting upright")
	var rider: float = profile.get("rider_mass_kg", 0.0)
	var wheels: float = profile.get("bike_mass_kg", 0.0)
	if wheels <= 0.0:
		var preset: Dictionary = OrqwaApp.bike_physics(bike_key, surface_key, position_key)
		wheels = preset.get("mass_kg", 0.0)
	# Weighed the way the rider's own profile is weighed: pounds for a rider who rides miles.
	var imperial: bool = profile.get("units", "metric") == "imperial"
	var factor: float = 2.20462 if imperial else 1.0
	var unit: String = "lb" if imperial else "kg"
	var weights: String = "%.0f + %.0f %s" % [rider * factor, wheels * factor, unit]
	_line.text = tr("%s · %s · %s · %s") % [bike, surface, position, weights]
