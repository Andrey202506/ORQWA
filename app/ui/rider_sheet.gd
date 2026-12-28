class_name RiderSheet
extends VBoxContainer
## The rider, their bike and the road they ride on (R13, R342, R345), the second sheet of the
## settings window, in three sections in a rider's own order: the **rider** — name, height,
## weight, FTP, maximum heart rate, age and sex, each its own row; the **bike** — its type, its
## weight, how the rider sits on it and how it shifts; and the **road** — the surface the wheels
## roll on.
##
## FTP and the maximum heart rate are the rider's own figures, typed in; a ride may offer better
## ones when it ends (R345). The zones, the calories' effort, the rides planned for a week, the
## suggested bike weight, the road model's numbers and the drivetrain's teeth for a cassette are
## kept out of this window, as the rider asked: they stay in the profile and in `ProfileForm`.
##
## Saving is the window's OK: the sheet keeps what it shows and writes those fields over the
## profile it read, so the fields kept out of the window go back unchanged.

# i18n-begin
const AGE_HINT: String = "Your age in years; it grows by one each New Year. 0 means not set."
# i18n-end
## What the two ways of shifting mean, in the rider's own words (R9, R13, R345). Joined at run
## time into one tooltip, so it is named in `translations/extra-msgids.txt` for the template.
const SHIFTING_MECHANICAL: String = "Mechanical: the gears you shift with your own derailleurs."
const SHIFTING_VIRTUAL: String = "Virtual: a single cog, 24 gears the app shifts with ↑ and ↓."

var _name: LineEdit = LineEdit.new()
var _height: SpinBox = _spin(0.0, 250.0, 1.0, " cm")
var _mass: SpinBox = _spin(30.0, 200.0, 0.5, " kg")
var _ftp: SpinBox = _spin(50.0, 600.0, 1.0, " " + Units.word("W"))
var _max_heart_rate: SpinBox = _spin(100.0, 230.0, 1.0, " " + Units.word("bpm"))
var _age: SpinBox = _spin(0.0, 100.0, 1.0, "")
var _sex: OptionButton = OptionButton.new()
var _bike_type: OptionButton = OptionButton.new()
var _bike_mass: SpinBox = _spin(3.0, 40.0, 0.1, " kg")
var _position: OptionButton = OptionButton.new()
var _drivetrain: Segments = Segments.new()
var _chainring: SpinBox = _spin(20.0, 60.0, 1.0, " T")
var _cog: SpinBox = _spin(9.0, 36.0, 1.0, " T")
var _teeth: Array[Control] = []
var _surface: OptionButton = OptionButton.new()
## The fields as they were when last shown or saved, to know whether OK has anything to write.
var _shown: Dictionary = {}
## The year the profile counted the age from, kept while the age does not change.
var _age_year: int = 0
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var columns: ReflowGrid = ReflowGrid.new()
	columns.max_columns = 2
	columns.add_theme_constant_override("h_separation", UiTheme.MIDDLE)
	columns.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	# The same framing and the same floor as the program sheet: the card's own room is counted
	# into the cell, so two of them stand in the smallest window the layouts are made for (R94).
	var sections: Array[Control] = [_rider_section(), _bike_section(), _road_section()]
	for cell: Control in sections:
		var box: PanelContainer = UiTheme.card(cell)
		box.custom_minimum_size = Vector2(300, 150)
		columns.add_child(box)
	# The body fills the sheet, as the program sheet's does (R345).
	add_child(UiTheme.sheet_body(columns))


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	refresh()


## Shows the active rider's profile without marking the sheet as changed.
func refresh() -> void:
	if _orqwa == null:
		return
	var profile: Dictionary = _orqwa.profile()
	_name.text = profile.get("name", "")
	_fill_spin(_height, profile.get("height_cm", 0.0))
	_fill_spin(_mass, profile.get("rider_mass_kg", 75.0))
	_fill_spin(_ftp, profile.get("ftp_w", 200.0))
	_fill_spin(_max_heart_rate, profile.get("max_heart_rate_bpm", 185.0))
	# The app's dictionary carries Variants: read them as typed values, as `float(…)` on a
	# Variant is an unsafe cast the project's typed-strict build turns into a parse error.
	var age: float = profile.get("calorie_age", 0.0)
	_age.max_value = maxf(100.0, age)
	_fill_spin(_age, age)
	_age_year = profile.get("calorie_age_year", 0)
	_fill_spin(_bike_mass, profile.get("bike_mass_kg", 8.0))
	_fill_spin(_chainring, profile.get("chainring", 50.0))
	_fill_spin(_cog, profile.get("cog", 14.0))
	_sex.select(maxi(ProfileForm.CALORIE_SEXES.find(profile.get("calorie_sex", "")), 0))
	_bike_type.select(maxi(ProfileForm.BIKE_TYPES.find(profile.get("bike_type", "road")), 0))
	_position.select(
		maxi(ProfileForm.RIDING_POSITIONS.find(profile.get("riding_position", "middle")), 0)
	)
	_surface.select(maxi(ProfileForm.SURFACES.find(profile.get("surface", "asphalt")), 0))
	_drivetrain.select(maxi(ProfileForm.DRIVETRAINS.find(profile.get("drivetrain", "")), 0))
	_show_teeth()
	_shown = _fields()


## Writes the sheet's fields over the profile the app has now, so the fields kept out of this
## window go back as they are; true when the profile changed.
func save() -> bool:
	if _orqwa == null or _fields() == _shown:
		return false
	var profile: Dictionary = _orqwa.profile()
	var fields: Dictionary = _fields()
	for key: String in fields:
		profile[key] = fields[key]
	# The age is kept as a birth year by the core: the year it was written in says which New
	# Years have already been counted, so an age typed now ages from now on.
	var age_now: int = fields["calorie_age"]
	var age_shown: int = _shown.get("calorie_age", 0)
	profile["calorie_age_year"] = (_age_year if age_now == age_shown else OrqwaApp.calendar_year())
	var written: String = profile.get("name", "")
	var name: String = written.strip_edges()
	profile["name"] = name if not name.is_empty() else tr("Rider")
	var id: String = profile.get("id", "")
	if _orqwa.save_profile(id, profile).is_empty():
		return false
	_shown = _fields()
	return true


func _rider_section() -> Control:
	var block: VBoxContainer = _block(tr("The rider"))
	_name.placeholder_text = tr("Name")
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_child(UiTheme.row(tr("Rider's name"), _name))
	_height.tooltip_text = tr("Your height; 0 means not set")
	block.add_child(UiTheme.row(tr("Height"), _height, tr("Centimetres; 0 is not set")))
	block.add_child(UiTheme.row(tr("Weight"), _mass))
	_ftp.tooltip_text = tr(
		"The power you can hold for an hour; a ride offers a better figure when it finds one"
	)
	block.add_child(UiTheme.row(tr("FTP"), _ftp, tr("Watts; a ride may offer to update it")))
	_max_heart_rate.tooltip_text = tr(
		"The fastest your heart goes; a ride offers a higher figure when it sees one"
	)
	block.add_child(
		UiTheme.row(
			tr("Maximum heart rate"),
			_max_heart_rate,
			tr("Beats a minute; a ride may offer to update it")
		)
	)
	_age.tooltip_text = tr(AGE_HINT)
	block.add_child(UiTheme.row(tr("Age"), _age, tr("In years; 0 means not set")))
	# i18n-begin
	_sex.add_item("Not set")
	_sex.add_item("Female")
	_sex.add_item("Male")
	# i18n-end
	_sex.tooltip_text = tr(
		"Optional, for calories from heart rate. Separate from the rider on the bike."
	)
	block.add_child(UiTheme.row(tr("Sex"), _sex))
	return block


func _bike_section() -> Control:
	var block: VBoxContainer = _block(tr("The bike"))
	# i18n-begin
	_bike_type.add_item("Road bike")
	_bike_type.add_item("Gravel bike")
	_bike_type.add_item("Mountain bike")
	_bike_type.add_item("Fat bike")
	# i18n-end
	_bike_type.tooltip_text = tr(
		"The tyres and bars you ride: they set the rolling resistance and the air drag"
	)
	block.add_child(UiTheme.row(tr("Bike type"), _bike_type))
	block.add_child(UiTheme.row(tr("Bike weight"), _bike_mass))
	# i18n-begin
	_position.add_item("On the drops")
	_position.add_item("On the hoods")
	_position.add_item("Sitting upright")
	# i18n-end
	_position.tooltip_text = tr("How you sit: the frontal area you show to the wind")
	block.add_child(UiTheme.row(tr("Riding position"), _position))
	(
		_drivetrain
		. setup(
			PackedStringArray([tr("Mechanical (cassette)"), tr("Virtual (Zwift)")]),
			# Both halves are translated, so the sentence reads whole in every language.
			"%s %s" % [tr(SHIFTING_MECHANICAL), tr(SHIFTING_VIRTUAL)]
		)
	)
	_drivetrain.chosen.connect(func(_index: int) -> void: _show_teeth())
	block.add_child(
		UiTheme.row(tr("Shifting"), _drivetrain, tr("How the gears you ride are shifted"))
	)
	_teeth = [UiTheme.row(tr("Chainring"), _chainring), UiTheme.row(tr("Cog"), _cog)]
	for tooth: Control in _teeth:
		block.add_child(tooth)
	return block


func _road_section() -> Control:
	var block: VBoxContainer = _block(tr("The road"))
	# i18n-begin
	_surface.add_item("Asphalt")
	_surface.add_item("Gravel")
	_surface.add_item("Dirt")
	# i18n-end
	_surface.tooltip_text = tr(
		"The surface your rides roll on. A course can set its own for the ride."
	)
	block.add_child(UiTheme.row(tr("Surface"), _surface, tr("Rolling resistance follows it")))
	return block


func _fields() -> Dictionary:
	return {
		"name": _name.text.strip_edges(),
		"height_cm": roundi(_height.value),
		"rider_mass_kg": _mass.value,
		"ftp_w": _ftp.value,
		"max_heart_rate_bpm": _max_heart_rate.value,
		"calorie_age": roundi(_age.value),
		"calorie_sex": ProfileForm.CALORIE_SEXES[_sex.selected] if _sex.selected >= 0 else "",
		"bike_type":
		ProfileForm.BIKE_TYPES[_bike_type.selected] if _bike_type.selected >= 0 else "road",
		"bike_mass_kg": _bike_mass.value,
		"riding_position":
		ProfileForm.RIDING_POSITIONS[_position.selected] if _position.selected >= 0 else "middle",
		"drivetrain": ProfileForm.DRIVETRAINS[_drivetrain.selected()],
		"chainring": roundi(_chainring.value),
		"cog": roundi(_cog.value),
		"surface": ProfileForm.SURFACES[_surface.selected] if _surface.selected >= 0 else "asphalt",
	}


## Shows the teeth of the drivetrain only where they mean something: on a single cog, the virtual
## gears are built from them (R9).
func _show_teeth() -> void:
	var virtual: bool = ProfileForm.DRIVETRAINS[_drivetrain.selected()] == "single_cog"
	for tooth: Control in _teeth:
		tooth.visible = virtual


## A figure of the profile in its box. Not named `_set`: the engine keeps that name for its own
## property hook `_set(StringName, Variant) -> bool`, and a helper of the same name with another
## signature breaks the parse (R345).
func _fill_spin(spin: SpinBox, value: Variant) -> void:
	# The profile's dictionary carries Variants: read the number as a typed value, as `float(…)`
	# on a Variant is an unsafe cast the project's typed-strict build turns into a parse error.
	var number: float = value
	spin.set_value_no_signal(number)


func _block(caption: String) -> VBoxContainer:
	var block: VBoxContainer = VBoxContainer.new()
	block.add_theme_constant_override("separation", UiTheme.NEAR)
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_child(UiTheme.section(caption))
	return block


static func _spin(low: float, high: float, step: float, suffix: String) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.suffix = suffix
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return spin
