class_name BikeSheet
extends VBoxContainer
## The bike and the road (MENYU.md, этап 2; ZADANIE.md, раздел Д): the bike's type and weight,
## the surface, the riding position and the drivetrain, cassette by default. The teeth of a
## virtual drivetrain show only when they mean something (R9); the teeth of a cassette stay
## hidden and in the code (R345).
##
## Every change is applied and saved at once, so "OK" and Esc only close the window and nothing
## typed is lost (ZADANIE.md, раздел Д).

## The bike's figures changed: the start page refreshes the courses' figures.
signal changed

# i18n-begin
const SHIFTING_MECHANICAL: String = "Mechanical: the gears you shift with your own derailleurs."
const SHIFTING_VIRTUAL: String = "Virtual: a single cog, 24 gears the app shifts with ↑ and ↓."
# i18n-end

var _bike_type: OptionButton = OptionButton.new()
var _bike_mass: SpinBox = _spin(3.0, 40.0, 0.1, " " + Units.word("kg"))
var _position: OptionButton = OptionButton.new()
var _drivetrain: Segments = Segments.new()
var _chainring: SpinBox = _spin(20.0, 60.0, 1.0, " T")
var _cog: SpinBox = _spin(9.0, 36.0, 1.0, " T")
var _teeth: Array[Control] = []
var _surface: OptionButton = OptionButton.new()
## The fields as they were when last shown or saved, to know whether there is anything to write.
var _shown: Dictionary = {}
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	# i18n-begin
	_bike_type.add_item("Road bike")
	_bike_type.add_item("Gravel bike")
	_bike_type.add_item("Mountain bike")
	_bike_type.add_item("Fat bike")
	# i18n-end
	_bike_type.tooltip_text = tr(
		"The tyres and bars you ride: they set the rolling resistance and the air drag"
	)
	column.add_child(UiTheme.row(tr("Bike type"), _bike_type))
	column.add_child(UiTheme.row(tr("Bike weight"), _bike_mass))
	# i18n-begin
	_position.add_item("On the drops")
	_position.add_item("On the hoods")
	_position.add_item("Sitting upright")
	# i18n-end
	_position.tooltip_text = tr("How you sit: the frontal area you show to the wind")
	column.add_child(UiTheme.row(tr("Riding position"), _position))
	(
		_drivetrain
		. setup(
			PackedStringArray([tr("Cassette"), tr("Virtual")]),
			# Both halves are translated, so the sentence reads whole in every language.
			"%s %s" % [tr(SHIFTING_MECHANICAL), tr(SHIFTING_VIRTUAL)]
		)
	)
	_drivetrain.chosen.connect(
		func(_index: int) -> void:
			_show_teeth()
			_apply()
	)
	column.add_child(
		UiTheme.row(tr("Shifting"), _drivetrain, tr("How the gears you ride are shifted"))
	)
	_teeth = [UiTheme.row(tr("Chainring"), _chainring), UiTheme.row(tr("Cog"), _cog)]
	for tooth: Control in _teeth:
		column.add_child(tooth)
	# i18n-begin
	_surface.add_item("Asphalt")
	_surface.add_item("Gravel")
	_surface.add_item("Dirt")
	# i18n-end
	_surface.tooltip_text = tr(
		"The surface your rides roll on. A course can set its own for the ride."
	)
	column.add_child(UiTheme.row(tr("Surface"), _surface, tr("Rolling resistance follows it")))
	add_child(UiTheme.sheet_body(column))
	# Every change saves itself: the OK and the cross close the window alike (ZADANIE.md, Д).
	_bike_type.item_selected.connect(func(_index: int) -> void: _apply())
	_bike_mass.value_changed.connect(func(_value: float) -> void: _apply())
	_position.item_selected.connect(func(_index: int) -> void: _apply())
	_chainring.value_changed.connect(func(_value: float) -> void: _apply())
	_cog.value_changed.connect(func(_value: float) -> void: _apply())
	_surface.item_selected.connect(func(_index: int) -> void: _apply())


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	refresh()


## Shows the active rider's bike without writing anything.
func refresh() -> void:
	if _orqwa == null:
		return
	var profile: Dictionary = _orqwa.profile()
	_bike_mass.suffix = " " + Units.word("kg")
	_fill_spin(_bike_mass, profile.get("bike_mass_kg", 8.0))
	_fill_spin(_chainring, profile.get("chainring", 50.0))
	_fill_spin(_cog, profile.get("cog", 14.0))
	_bike_type.select(maxi(ProfileForm.BIKE_TYPES.find(profile.get("bike_type", "road")), 0))
	_position.select(
		maxi(ProfileForm.RIDING_POSITIONS.find(profile.get("riding_position", "middle")), 0)
	)
	_surface.select(maxi(ProfileForm.SURFACES.find(profile.get("surface", "asphalt")), 0))
	# Cassette is the default (ZADANIE.md, раздел Д): an empty profile shows the first option.
	_drivetrain.select(maxi(ProfileForm.DRIVETRAINS.find(profile.get("drivetrain", "")), 0))
	_show_teeth()
	_shown = _fields()


## Writes the changed fields over the profile the app has now, so the fields kept out of this
## window go back as they are, and tells the start page of the change.
func _apply() -> void:
	if _orqwa == null:
		return
	var fields: Dictionary = _fields()
	if fields == _shown:
		return
	var profile: Dictionary = _orqwa.profile()
	for key: String in fields:
		profile[key] = fields[key]
	var id: String = profile.get("id", "")
	if _orqwa.save_profile(id, profile).is_empty():
		return
	_shown = _fields()
	changed.emit()


func _fields() -> Dictionary:
	return {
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


static func _spin(low: float, high: float, step: float, suffix: String) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.suffix = suffix
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return spin
