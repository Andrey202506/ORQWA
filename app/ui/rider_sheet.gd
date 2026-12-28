class_name RiderSheet
extends VBoxContainer
## The rider (MENYU.md, этап 2; ZADANIE.md, раздел Д): name, height, weight, FTP, maximum heart
## rate, age and sex, each its own row in one column.
##
## Every change is applied and saved at once, so "OK" and Esc only close the window and nothing
## typed is lost (ZADANIE.md, раздел Д). The fields the rider asked to keep out stay in the
## profile: the zones, the calories' effort, the rides planned for a week (R344, R345).

## The rider's figures changed: the start page refreshes its courses and the bike's line.
signal changed

# i18n-begin
const AGE_HINT: String = "Your age in years; it grows by one each New Year. 0 means not set."
# i18n-end

var _name: LineEdit = LineEdit.new()
var _height: SpinBox = _spin(0.0, 250.0, 1.0, " " + Units.word("cm"))
var _mass: SpinBox = _spin(30.0, 200.0, 0.5, " " + Units.word("kg"))
var _ftp: SpinBox = _spin(50.0, 600.0, 1.0, " " + Units.word("W"))
var _max_heart_rate: SpinBox = _spin(100.0, 230.0, 1.0, " " + Units.word("bpm"))
var _age: SpinBox = _spin(0.0, 100.0, 1.0, "")
var _sex: OptionButton = OptionButton.new()
## The fields as they were when last shown or saved, to know whether there is anything to write.
var _shown: Dictionary = {}
## The year the profile counted the age from, kept while the age does not change.
var _age_year: int = 0
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	_name.placeholder_text = tr("Name")
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(UiTheme.row(tr("Rider's name"), _name))
	_height.tooltip_text = tr("Your height; 0 means not set")
	column.add_child(UiTheme.row(tr("Height"), _height, tr("Centimetres; 0 is not set")))
	column.add_child(UiTheme.row(tr("Weight"), _mass))
	_ftp.tooltip_text = tr(
		"The power you can hold for an hour; a ride offers a better figure when it finds one"
	)
	column.add_child(UiTheme.row(tr("FTP"), _ftp, tr("Watts; a ride may offer to update it")))
	_max_heart_rate.tooltip_text = tr(
		"The fastest your heart goes; a ride offers a higher figure when it sees one"
	)
	column.add_child(
		UiTheme.row(
			tr("Maximum heart rate"),
			_max_heart_rate,
			tr("Beats a minute; a ride may offer to update it")
		)
	)
	_age.tooltip_text = tr(AGE_HINT)
	column.add_child(UiTheme.row(tr("Age"), _age, tr("In years; 0 means not set")))
	# i18n-begin
	_sex.add_item("Not set")
	_sex.add_item("Female")
	_sex.add_item("Male")
	# i18n-end
	_sex.tooltip_text = tr(
		"Optional, for calories from heart rate. Separate from the rider on the bike."
	)
	column.add_child(UiTheme.row(tr("Sex"), _sex))
	add_child(UiTheme.sheet_body(column))
	# Every change saves itself: the OK and the cross close the window alike (ZADANIE.md, Д).
	_name.text_changed.connect(func(_text: String) -> void: _apply())
	_height.value_changed.connect(func(_value: float) -> void: _apply())
	_mass.value_changed.connect(func(_value: float) -> void: _apply())
	_ftp.value_changed.connect(func(_value: float) -> void: _apply())
	_max_heart_rate.value_changed.connect(func(_value: float) -> void: _apply())
	_age.value_changed.connect(func(_value: float) -> void: _apply())
	_sex.item_selected.connect(func(_index: int) -> void: _apply())


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	refresh()


## Shows the active rider's profile without writing anything.
func refresh() -> void:
	if _orqwa == null:
		return
	var profile: Dictionary = _orqwa.profile()
	_height.suffix = " " + Units.word("cm")
	_mass.suffix = " " + Units.word("kg")
	_ftp.suffix = " " + Units.word("W")
	_max_heart_rate.suffix = " " + Units.word("bpm")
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
	_sex.select(maxi(ProfileForm.CALORIE_SEXES.find(profile.get("calorie_sex", "")), 0))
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
		return
	_shown = _fields()
	changed.emit()


func _fields() -> Dictionary:
	return {
		"name": _name.text.strip_edges(),
		"height_cm": roundi(_height.value),
		"rider_mass_kg": _mass.value,
		"ftp_w": _ftp.value,
		"max_heart_rate_bpm": _max_heart_rate.value,
		"calorie_age": roundi(_age.value),
		"calorie_sex": ProfileForm.CALORIE_SEXES[_sex.selected] if _sex.selected >= 0 else "",
	}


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
