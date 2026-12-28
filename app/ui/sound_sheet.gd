class_name SoundSheet
extends VBoxContainer
## The sound of the app (MENYU.md, этап 2; ZADANIE.md, раздел Д): the volumes every ride starts
## with, the video's sound, and the chime of the ride's moments. One column of rows, no cards.
##
## What the rider asked to keep out of this window stays in the code: the voice the ride's
## moments are told in (R344, R345).

## The volumes were changed: a running ride applies them at once (Claude 16:30, п. 3).
signal volumes_changed(wind: float, bike: float, voices: float)
## The video's sound was changed: a running ride applies it at once.
signal video_sound_changed(on: bool)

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
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	_video_sound.text = ""
	_video_sound.tooltip_text = tr("The sound of a video course, when it has one")
	_video_sound.toggled.connect(
		func(on: bool) -> void:
			if _orqwa != null:
				_orqwa.set_video_sound_default(on)
				video_sound_changed.emit(on)
	)
	column.add_child(
		UiTheme.row(tr("Video"), _video_sound, tr("Every video ride starts with this"))
	)
	_volume(
		column, tr("Wind and rain"), _wind, _wind_value, tr("Wind and rain volume; 0 mutes them")
	)
	_volume(
		column,
		tr("Bicycle"),
		_bike,
		_bike_value,
		tr("Chain, freewheel and gear shift volume; 0 mutes them")
	)
	_volume(column, tr("Friends' voices"), _voices, _voices_value, tr("Voices in a group ride"))
	_chime.text = ""
	_chime.tooltip_text = tr("A short chime as a card tells of a climb topped, a record, a mile")
	_chime.toggled.connect(
		func(on: bool) -> void:
			if _orqwa != null:
				_orqwa.set_sounds(on)
	)
	(
		column
		. add_child(
			(
				UiTheme
				. row(
					tr("Chime with the ride's moments"),
					_chime,
					tr("A short chime as a card tells of a climb topped, a record, a mile"),
				)
			)
		)
	)
	_chime_preview.text = tr("Play the chime")
	_chime_preview.pressed.connect(_chime_sound.play)
	column.add_child(UiTheme.row(tr("Chime sound"), _chime_preview))
	add_child(UiTheme.sheet_body(column))
	add_child(_chime_sound)


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	refresh()


## Shows the settings as this computer has them.
func refresh() -> void:
	if _orqwa == null:
		return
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
		volumes_changed.emit(_wind.value, _bike.value, _voices.value)


func _show_volumes() -> void:
	_wind_value.text = "%d %%" % roundi(_wind.value)
	_bike_value.text = "%d %%" % roundi(_bike.value)
	_voices_value.text = "%d %%" % roundi(_voices.value)
