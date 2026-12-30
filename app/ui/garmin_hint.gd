class_name GarminHint
extends HFlowContainer
## Garmin Connect takes a ride through its website's import page: RideBack asks for no Garmin
## login and keeps no Garmin account. The hint stands by "Save file" on the ride's page and in
## the ride's summary, with the import page a click away.

## The page Garmin Connect takes an exported FIT file at.
const URL: String = "https://connect.garmin.com/modern/import-data"


func _init() -> void:
	add_theme_constant_override("h_separation", 4)
	add_theme_constant_override("v_separation", 0)
	var lead: Label = Label.new()
	lead.text = tr("For Garmin Connect, upload the saved FIT file at")
	lead.add_theme_color_override("font_color", UiTheme.MUTED)
	add_child(lead)
	var link: LinkButton = LinkButton.new()
	link.text = URL
	link.uri = URL
	# The address is the same in every language.
	link.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(link)
