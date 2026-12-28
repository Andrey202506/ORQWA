class_name ProgramSheet
extends VBoxContainer
## The settings of this computer and of the interface (R345), the first sheet of the settings
## window: the language, which applies as it is chosen, the units, the numbers the ride's HUD
## shows, the quality of the 3D world, the window's resolution and full screen, and the app's own
## sound — the chime of the ride's moments, the volumes every ride starts with and the video's
## sound, which came here out of a ride's own settings.
##
## What the rider asked to keep out of the window is not built here: the graphics benchmark, the
## details set apart from the preset, the frame rate and memory over rides, the voice the ride's
## moments are told in, the avatar, the map's style, the elevation colours, the kept worlds, the
## Geofabrik regions, the updates and the licences. All of it stays in the code and in the
## profile, as `SettingsDialog` (R83) still shows it.

## The window sizes the app offers, the presets a screen of that name is known for.
const RESOLUTIONS: Array[Array] = [
	[1280, 720],
	[1600, 900],
	[1920, 1080],
	[2560, 1440],
	[3840, 2160],
]
## The world's detail, in the core's names, as `GraphicsSettings` names them (R43).
const QUALITIES: Array[Array] = [
	["low", "Low"],
	["medium", "Medium"],
	["high", "High"],
	["ultra", "Ultra"],
]
## How often the full screen's box is checked against the window, whose mode the keyboard, the
## ride's bar and the system's own buttons change (R78).
const SYNC_SECONDS: float = 0.5

var _language: OptionButton = OptionButton.new()
var _units: Segments = Segments.new()
var _hud_button: Button = Button.new()
var _wind_rose: Segments = Segments.new()
var _quality: OptionButton = OptionButton.new()
var _quality_note: Label = Label.new()
var _resolution: OptionButton = OptionButton.new()
var _fullscreen: CheckBox = CheckBox.new()
var _video_sound: CheckBox = CheckBox.new()
var _chime: CheckBox = CheckBox.new()
var _chime_preview: Button = Button.new()
var _chime_sound: MomentChime = MomentChime.new()
var _wind: HSlider = HSlider.new()
var _bike: HSlider = HSlider.new()
var _voices: HSlider = HSlider.new()
var _wind_value: Label = Label.new()
var _bike_value: Label = Label.new()
var _voices_value: Label = Label.new()
## The dialog that edits the ride's and the workout's HUD (R51, R207), built once.
var _hud: AcceptDialog
var _hud_editor: HudEditor = HudEditor.new()
var _hud_choice: OptionButton = OptionButton.new()
var _hud_layouts: Array[PackedStringArray] = []
var _hud_index: int = 0
var _fullscreen_on: bool = false
var _since_sync: float = 0.0
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var columns: ReflowGrid = ReflowGrid.new()
	columns.max_columns = 2
	columns.add_theme_constant_override("h_separation", UiTheme.MIDDLE)
	columns.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	# Each section stands in a card of its own, as the mock draws the sheets, and the card names
	# the cell it needs: wide enough to read, and narrow enough - with the card's own margins -
	# for two of them in the smallest window the layouts are made for (R94). Were the floor set at
	# the section's width alone, the card's room would push the pair past that window and the
	# grid would fall to a single column, taller than the window is.
	var sections: Array[Control] = [_interface_section(), _screen_section(), _sound_section()]
	for cell: Control in sections:
		var box: PanelContainer = UiTheme.card(cell)
		box.custom_minimum_size = Vector2(300, 150)
		columns.add_child(box)
	# The body fills the sheet: a scroll that reserves its bar asks for no height of its own, and
	# a sheet of rows would hand it none, clipping the sheet away (R345).
	add_child(UiTheme.sheet_body(columns))
	add_child(_chime_sound)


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
	_select_quality(_orqwa.graphics_quality())
	_fill_resolutions()
	_video_sound.set_pressed_no_signal(_orqwa.video_sound_default())
	_chime.set_pressed_no_signal(_orqwa.sounds())
	var volumes: Dictionary = _orqwa.default_ride_volumes()
	# Read as typed values: the app's dictionary carries Variants, and this project builds with
	# warnings as errors, where `float(…)` on a Variant is an unsafe cast that breaks the parse.
	var wind: float = volumes.get("wind", 50.0)
	var bike: float = volumes.get("bike", 50.0)
	var voices: float = volumes.get("voices", 80.0)
	_wind.set_value_no_signal(wind)
	_bike.set_value_no_signal(bike)
	_voices.set_value_no_signal(voices)
	_show_volumes()
	_fullscreen_on = FullScreen.is_on(_app_window())
	_fullscreen.set_pressed_no_signal(_fullscreen_on)


func _process(delta: float) -> void:
	if _orqwa == null:
		return
	_since_sync += delta
	if _since_sync < SYNC_SECONDS:
		return
	_since_sync = 0.0
	# The ride's bar, the keyboard (F11) or the system can change the mode without a click here.
	var on: bool = FullScreen.is_on(_app_window())
	if on != _fullscreen_on:
		_fullscreen_on = on
		_fullscreen.set_pressed_no_signal(on)


func _interface_section() -> Control:
	var block: VBoxContainer = _block(tr("Interface"))
	# Language names stay in their own language; only "System language" is translated.
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for language: Array in ProfileForm.LANGUAGES:
		var code: String = language[0]
		var name: String = language[1]
		_language.add_item(tr(name) if code.is_empty() else name)
	_language.item_selected.connect(_apply_language)
	_language.tooltip_text = tr("The language of the app's own words; it changes as you choose it")
	block.add_child(UiTheme.row(tr("Language"), _language, tr("Applies at once")))
	_units.setup(
		PackedStringArray([tr("Metric (km, kg)"), tr("Imperial (mi, lb)")]),
		tr("How distances, weights and speeds are shown")
	)
	_units.chosen.connect(_apply_units)
	block.add_child(UiTheme.row(tr("Units"), _units))
	_hud_button.text = tr("The numbers to show…")
	_hud_button.tooltip_text = tr("The figures on the ride's screen, and where they stand")
	_hud_button.pressed.connect(_open_hud)
	block.add_child(UiTheme.row(tr("Ride screen"), _hud_button, tr("The HUD's numbers")))
	# The wind rose is the rider's to hide, and hiding takes only the indicator away: the wind
	# still bears on the effort and the speed (VETER-I-SINHRONIZACIYA.md, 24.12).
	var note: String = tr(
		"Hides only the indicator: the wind still bears on the effort and the speed"
	)
	_wind_rose.setup(PackedStringArray([tr("Show"), tr("Hide")]), note)
	_wind_rose.chosen.connect(_apply_wind_rose)
	block.add_child(UiTheme.row(tr("Wind rose"), _wind_rose, note))
	return block


func _screen_section() -> Control:
	var block: VBoxContainer = _block(tr("Video and graphics"))
	for preset: Array in QUALITIES:
		var key: String = preset[0]
		var label: String = preset[1]
		_quality.add_item(tr(label))
		_quality.set_item_metadata(_quality.item_count - 1, key)
	_quality.item_selected.connect(_apply_quality)
	_quality_note.add_theme_font_size_override("font_size", UiTheme.HINT)
	_quality_note.add_theme_color_override("font_color", UiTheme.MUTED)
	_quality_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	block.add_child(UiTheme.row(tr("Quality"), _quality, tr("From the next ride")))
	# The note of the preset is the row's own word: what the chosen quality asks of the computer,
	# and that it comes in from the next ride. It was made, kept up to date and never shown: a
	# control that is not put in the tree draws nothing (R345).
	block.add_child(_quality_note)
	# Long numbers and names read alike in every language: never translate them.
	_resolution.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_resolution.item_selected.connect(_apply_resolution)
	block.add_child(
		UiTheme.row(
			tr("Screen size"), _resolution, tr("The window's size; full screen fills the display")
		)
	)
	_fullscreen.text = tr("Full screen (F11)")
	_fullscreen.toggled.connect(
		func(on: bool) -> void:
			_fullscreen_on = on
			FullScreen.set_on(_app_window(), _orqwa, on)
	)
	block.add_child(UiTheme.row(tr("Full screen"), _fullscreen))
	return block


func _sound_section() -> Control:
	var block: VBoxContainer = _block(tr("Sound"))
	_video_sound.text = tr("Play the video's sound")
	_video_sound.tooltip_text = tr("The sound of a video course, when it has one")
	_video_sound.toggled.connect(
		func(on: bool) -> void:
			if _orqwa != null:
				_orqwa.set_video_sound_default(on)
	)
	block.add_child(UiTheme.row(tr("Video"), _video_sound, tr("Every video ride starts with this")))
	_volume(
		block, tr("Wind and rain"), _wind, _wind_value, tr("Wind and rain volume; 0 mutes them")
	)
	_volume(
		block,
		tr("Bicycle"),
		_bike,
		_bike_value,
		tr("Chain, freewheel and gear shift volume; 0 mutes them")
	)
	_volume(block, tr("Friends' voices"), _voices, _voices_value, tr("Voices in a group ride"))
	_chime.text = tr("Chime with the ride's moments")
	_chime.tooltip_text = tr("A short chime as a card tells of a climb topped, a record, a mile")
	_chime.toggled.connect(
		func(on: bool) -> void:
			if _orqwa != null:
				_orqwa.set_sounds(on)
	)
	block.add_child(_chime)
	_chime_preview.text = tr("Play the chime")
	_chime_preview.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chime_preview.pressed.connect(_chime_sound.play)
	block.add_child(_chime_preview)
	return block


func _units_key() -> String:
	return _orqwa.profile().get("units", "metric")


func _select_language(code: String) -> void:
	for index: int in range(ProfileForm.LANGUAGES.size()):
		if ProfileForm.LANGUAGES[index][0] == code:
			_language.select(index)
			return
	_language.select(0)


func _select_quality(key: String) -> void:
	for index: int in range(_quality.item_count):
		if _quality.get_item_metadata(index) == key:
			_quality.select(index)
			_show_quality_note()
			return


## The window sizes this screen can show, plus the one the app is running at now.
func _fill_resolutions() -> void:
	var current: Vector2i = Vector2i(_app_window().size)
	var chosen: Dictionary = _orqwa.window_size()
	var stored_width: int = chosen.get("width", 0)
	var stored_height: int = chosen.get("height", 0)
	var stored: Vector2i = Vector2i(stored_width, stored_height)
	_resolution.clear()
	for preset: Array in RESOLUTIONS:
		var preset_width: int = preset[0]
		var preset_height: int = preset[1]
		_resolution.add_item("%d × %d" % [preset_width, preset_height])
		_resolution.set_item_metadata(_resolution.item_count - 1, [preset_width, preset_height])
	var wanted: Vector2i = stored if stored.x > 0 else current
	if not _has_size(wanted):
		_resolution.add_item("%d × %d" % [wanted.x, wanted.y])
		_resolution.set_item_metadata(_resolution.item_count - 1, [wanted.x, wanted.y])
	for index: int in range(_resolution.item_count):
		var size: Array = _resolution.get_item_metadata(index)
		var listed_width: int = size[0]
		var listed_height: int = size[1]
		if listed_width == wanted.x and listed_height == wanted.y:
			_resolution.select(index)
			return
	_resolution.select(0)


func _has_size(size: Vector2i) -> bool:
	for index: int in range(_resolution.item_count):
		var preset: Array = _resolution.get_item_metadata(index)
		var preset_width: int = preset[0]
		var preset_height: int = preset[1]
		if preset_width == size.x and preset_height == size.y:
			return true
	return false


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


func _apply_quality(index: int) -> void:
	var key: String = _quality.get_item_metadata(index)
	_orqwa.set_graphics_quality(key)
	_show_quality_note()
	# The memory the world asks for follows the preset, as on the old Graphics tab (R101).
	_orqwa.set_world_upload_radius(
		RideWorld.upload_radius(_orqwa.graphics_quality(), _orqwa.graphics_options())
	)


func _apply_resolution(index: int) -> void:
	var size: Array = _resolution.get_item_metadata(index)
	var width: int = size[0]
	var height: int = size[1]
	if not _orqwa.set_window_size(width, height):
		return
	var window: Window = _app_window()
	if FullScreen.is_on(window):
		FullScreen.set_on(window, _orqwa, false)
	# The window's own size is in interface units, not in its pixels (R94).
	var scale: float = maxf(window.content_scale_factor, 1.0)
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(roundi(width / scale), roundi(height / scale))
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	if usable.has_area():
		window.position = usable.position + (usable.size - window.size) / 2


func _volume(
	block: Control, caption: String, slider: HSlider, value: Label, tooltip: String
) -> void:
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.tooltip_text = tooltip
	slider.value_changed.connect(_apply_volumes)
	value.custom_minimum_size.x = 48
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override("separation", UiTheme.NEAR)
	box.add_child(slider)
	box.add_child(value)
	block.add_child(UiTheme.row(caption, box))


func _apply_volumes(_value: float) -> void:
	_show_volumes()
	if _orqwa != null:
		_orqwa.set_default_ride_volumes(_wind.value, _bike.value, _voices.value)


func _show_volumes() -> void:
	_wind_value.text = "%d %%" % roundi(_wind.value)
	_bike_value.text = "%d %%" % roundi(_bike.value)
	_voices_value.text = "%d %%" % roundi(_voices.value)


func _show_quality_note() -> void:
	# i18n-begin
	var notes: Dictionary[String, String] = {
		"low": "For weaker computers: shorter view, simpler shadows, no grass.",
		"medium": "A balance of visual quality and performance.",
		"high": "For stronger GPUs: softer shadows, reflections on water, more grass and distance.",
		"ultra": "For powerful GPUs: the sharpest shadows, the most grass and the farthest view.",
	}
	# i18n-end
	var key: String = _orqwa.graphics_quality() if _orqwa != null else "medium"
	var note: String = notes.get(key, notes["medium"])
	_quality_note.text = (tr(note) + " " + tr("Applies from the next ride."))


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


## The app's own window, not this sheet's dialog (R78).
func _app_window() -> Window:
	return get_tree().root


func _block(caption: String) -> VBoxContainer:
	var block: VBoxContainer = VBoxContainer.new()
	block.add_theme_constant_override("separation", UiTheme.NEAR)
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_child(UiTheme.section(caption))
	return block
