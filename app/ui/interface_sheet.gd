class_name InterfaceSheet
extends VBoxContainer
## The interface of the app (MENYU.md, этап 2; ZADANIE.md, раздел Д): the language, which applies
## as it is chosen, the units, the numbers the ride's screen shows, and the wind rose's
## indicator. One column of rows, no cards.
##
## What the rider asked to keep out of this window stays in the code: the avatar, the map's style,
## the elevation colours (R344, R345).

## The HUD layouts were saved: a ride shows the new figures at once.
signal hud_saved
## The wind rose's switch was changed: a ride keeps the new answer in memory.
signal wind_rose_changed(shown: bool)

var _language: OptionButton = OptionButton.new()
var _units: Segments = Segments.new()
var _hud_button: Button = Button.new()
var _wind_rose: Segments = Segments.new()
## The dialog that edits the ride's and the workout's HUD (R51, R207), built once.
var _hud: AcceptDialog
var _hud_editor: HudEditor = HudEditor.new()
var _hud_choice: OptionButton = OptionButton.new()
var _hud_layouts: Array[PackedStringArray] = []
var _hud_index: int = 0
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	# Language names stay in their own language; only "System language" is translated.
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for language: Array in ProfileForm.LANGUAGES:
		var code: String = language[0]
		var name: String = language[1]
		_language.add_item(tr(name) if code.is_empty() else name)
	_language.item_selected.connect(_apply_language)
	_language.tooltip_text = tr("The language of the app's own words; it changes as you choose it")
	column.add_child(UiTheme.row(tr("Language"), _language, tr("Applies at once")))
	_units.setup(
		PackedStringArray([tr("Metric"), tr("Imperial")]),
		tr("How distances, weights and speeds are shown")
	)
	_units.chosen.connect(_apply_units)
	column.add_child(UiTheme.row(tr("Units"), _units))
	_hud_button.text = tr("The numbers to show…")
	_hud_button.tooltip_text = tr("The figures on the ride's screen, and where they stand")
	_hud_button.pressed.connect(_open_hud)
	column.add_child(UiTheme.row(tr("Ride screen"), _hud_button, tr("The HUD's numbers")))
	# The wind rose is the rider's to hide, and hiding takes only the indicator away: the wind
	# still bears on the effort and the speed (VETER-I-SINHRONIZACIYA.md, 24.12).
	var note: String = tr(
		"Hides only the indicator: the wind still bears on the effort and the speed"
	)
	_wind_rose.setup(PackedStringArray([tr("Show"), tr("Hide")]), note)
	_wind_rose.chosen.connect(_apply_wind_rose)
	column.add_child(UiTheme.row(tr("Wind rose"), _wind_rose, note))
	add_child(UiTheme.sheet_body(column))


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	refresh()


## Shows the settings as this computer and this rider have them.
func refresh() -> void:
	if _orqwa == null:
		return
	var language: String = _orqwa.profile().get("language", "")
	_select_language(language)
	_units.select(maxi(ProfileForm.UNITS.find(_units_key()), 0))
	var rose_shown: bool = (
		not _orqwa.has_method("wind_rose_shown") or _orqwa.call("wind_rose_shown")
	)
	_wind_rose.select(0 if rose_shown else 1)


func _units_key() -> String:
	return _orqwa.profile().get("units", "metric")


func _select_language(code: String) -> void:
	for index: int in range(ProfileForm.LANGUAGES.size()):
		if ProfileForm.LANGUAGES[index][0] == code:
			_language.select(index)
			return
	_language.select(0)


func _apply_language(index: int) -> void:
	var code: String = ProfileForm.LANGUAGES[index][0]
	_save_profile({"language": code})
	# The words change as the rider chooses them: no restart, and no rider left on a language
	# they did not ask for.
	ProfileTab.apply_language(code)


func _apply_units(index: int) -> void:
	_save_profile({"units": ProfileForm.UNITS[index]})


## The wind rose's row: «Show» is 0, «Hide» is 1. Only the indicator hides; the wind stays.
func _apply_wind_rose(index: int) -> void:
	if _orqwa == null or not _orqwa.has_method("set_wind_rose_shown"):
		return
	_orqwa.call("set_wind_rose_shown", index == 0)
	wind_rose_changed.emit(index == 0)


## The editor of the numbers the ride's screen shows (R51, R207), in a window of its own, dark
## like the ride it is meant for.
func _open_hud() -> void:
	if _hud == null:
		_build_hud()
	_hud_layouts = [_orqwa.hud_layout(false), _orqwa.hud_layout(true)]
	_hud_index = 0
	_hud_choice.select(0)
	_hud_editor.edit(_hud_layouts[0], _imperial())
	# The window keeps its size: the editor's lists scroll inside it (MENYU.md, этап 1, п. 3).
	WindowBounds.attach(_hud).fit_contents = false
	UiScale.popup(_hud, Vector2i(900, 640))


func _build_hud() -> void:
	_hud = AcceptDialog.new()
	_hud.theme = UiTheme.build()
	_hud.title = tr("The numbers to show")
	_hud.ok_button_text = tr("Done")
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", UiTheme.NEAR)
	_hud_choice.add_item(tr("Ride HUD"))
	_hud_choice.add_item(tr("Workout HUD"))
	_hud_choice.item_selected.connect(_on_hud_choice)
	rows.add_child(_hud_choice)
	rows.add_child(_hud_editor)
	_hud.add_child(rows)
	_hud.confirmed.connect(_save_hud)
	add_child(_hud)


func _on_hud_choice(index: int) -> void:
	_hud_layouts[_hud_index] = _hud_editor.layout()
	_hud_index = index
	_hud_editor.edit(_hud_layouts[index], _imperial())


func _save_hud() -> void:
	_hud_layouts[_hud_index] = _hud_editor.layout()
	_orqwa.set_hud_layout(_hud_layouts[0], false)
	_orqwa.set_hud_layout(_hud_layouts[1], true)
	hud_saved.emit()


## Writes only the fields the sheet shows; the rest of the profile, kept out of this window,
## goes back as it was.
func _save_profile(fields: Dictionary) -> void:
	var profile: Dictionary = _orqwa.profile()
	for key: String in fields:
		profile[key] = fields[key]
	var id: String = profile.get("id", "")
	_orqwa.save_profile(id, profile)


## Miles and feet, as the profile's own word says; the HUD's numbers follow it (R51).
func _imperial() -> bool:
	var units: String = _orqwa.profile().get("units", "metric")
	return units == "imperial"
