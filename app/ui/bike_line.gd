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
	_line.add_theme_font_size_override("font_size", 15)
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
	var bike: String = tr("Road bike")
	match String(profile.get("bike_type", "road")):
		"gravel":
			bike = tr("Gravel bike")
		"mtb":
			bike = tr("Mountain bike")
		"fat":
			bike = tr("Fat bike")
	var surface: String = tr("Asphalt")
	match String(profile.get("surface", "asphalt")):
		"gravel":
			surface = tr("Gravel")
		"dirt":
			surface = tr("Dirt")
	var position: String = tr("On the hoods")
	match String(profile.get("riding_position", "middle")):
		"low":
			position = tr("On the drops")
		"upright":
			position = tr("Sitting upright")
	var rider: float = float(profile.get("rider_mass_kg", 0.0))
	var wheels: float = float(profile.get("bike_mass_kg", 0.0))
	if wheels <= 0.0:
		var preset: Dictionary = OrqwaApp.bike_physics(
			String(profile.get("bike_type", "road")),
			String(profile.get("surface", "asphalt")),
			String(profile.get("riding_position", "middle"))
		)
		wheels = float(preset.get("mass_kg", 0.0))
	_line.text = tr("%s · %s · %s · %.0f + %.0f kg") % [bike, surface, position, rider, wheels]
