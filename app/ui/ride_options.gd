class_name RideOptions
extends GridContainer
## The options of a ride that can be set before and changed during it (R48): camera and the side
## it looks from (R276), trainer
## difficulty, descents, time of day, weather and season. Shared by the course page and
## the in-ride settings, so options are set the same way in both places. On video courses
## the video is the view, so camera, time, weather and season are hidden (R17) and the video's
## sound can be switched instead (R26). In group voice, its volume sits with the other sounds
## (R194). On the course page they start with the direction the course is ridden in (R316).

## The rider changed an option; read them with `options()`.
signal changed
## The rider changed group voice's volume, a percentage with zero to mute (R194).
signal voice_volume_changed(volume: float)
## The rider chose to ride the course from its finish to its start, or back the way it was made
## (R316). Only on the course page: a ride keeps its direction.
signal direction_changed(reversed: bool)

## Captions and the extra third column get these widths, so grids above each other line up.
const CAPTION_WIDTH: float = 170.0
const EXTRA_WIDTH: float = 120.0
## Fields are at least this wide: in a small window their text is cut or wraps (R94) rather
## than the fields being squeezed away.
const FIELD_WIDTH: float = 180.0

var _orqwa: OrqwaApp
## Side by side, or one under the other where a translation leaves no room in a small window
## (R94).
var _direction: HFlowContainer = HFlowContainer.new()
var _forward: Button = UiTheme.toggle_chip(tr("Forward"))
var _reverse: Button = UiTheme.toggle_chip(tr("Reverse"))
var _direction_row: Array[Control] = []
var _camera: OptionButton = OptionButton.new()
var _camera_angle: OptionButton = OptionButton.new()
var _difficulty: HSlider = HSlider.new()
## The wind of the forecast or none: the switch before the ride (VETER-I-SINHRONIZACIYA.md, 1).
var _wind_choice: Segments = Segments.new()
var _difficulty_label: Label = Label.new()
var _flat_descents: CheckBox = CheckBox.new()
var _time: OptionButton = OptionButton.new()
var _weather: OptionButton = OptionButton.new()
var _season: OptionButton = OptionButton.new()
var _video_sound: CheckBox = CheckBox.new()
var _wind_volume: HSlider = HSlider.new()
var _bike_volume: HSlider = HSlider.new()
var _wind_label: Label = Label.new()
var _bike_label: Label = Label.new()
var _voice_volume: HSlider = HSlider.new()
var _voice_label: Label = Label.new()
var _voice_row: Array[Control] = []
## The controls of the options that only change the 3D world, of those of video courses, and
## of trainer difficulty, which a workout's ERG power leaves no part in.
var _world_rows: Array[Control] = []
## Time of day, weather and season: not offered in a world file's world, whose light is its
## author's (R284).
var _condition_rows: Array[Control] = []
var _video_rows: Array[Control] = []
var _trainer_rows: Array[Control] = []
## The rows of the settings window (MENYU.md, этап 2): one column of UiTheme rows, the same
## fields and the same logic as the grid of the course page.
var _rows_style: bool = false
## The sound rows, kept for the Ride sheet: the sounds live on the Sound tab (ZADANIE.md, Д).
var _sound_rows: Array[Control] = []
## The width of the element at the row's end: 320 in the settings, 280 on the course page.
var _element_width: float = 320.0


func _init(rows_style: bool = false, element_width: float = 320.0) -> void:
	_rows_style = rows_style
	_element_width = element_width
	if _rows_style:
		columns = 1
		add_theme_constant_override("h_separation", 0)
		add_theme_constant_override("v_separation", 0)
	else:
		columns = 3
		add_theme_constant_override("h_separation", 24)
		add_theme_constant_override("v_separation", 8)
	for camera_name: String in RideWorld.camera_names():
		_camera.add_item(camera_name)
	for angle_name: String in RideCamera.ANGLES:
		_camera_angle.add_item(angle_name)
	# The rider's scale of the trainer's effort: from the half of the full effort to a half again
	# more, in steps of ten, with the mark standing at the full effort of 100 % (22.12, п. 7).
	_difficulty.min_value = 50.0
	_difficulty.max_value = 150.0
	_difficulty.step = 10.0
	_difficulty.value = 100.0
	# The scale's marks stand every ten percent, the whole effort of 100 % among them: the count
	# covers the whole span from edge to edge, so fifty to one hundred and fifty asks eleven marks
	# (a `tick_count` of ten would spread them over 11,1 % and leave no mark at the whole effort).
	# `tick_split` is a Godot 3 name - 4.7's Slider knows `tick_count`, `ticks_on_borders` and
	# `ticks_position`, and the project reads an unknown property of a typed control as a parse
	# error, which took the Linux export down (22.12, п. 7).
	_difficulty.tick_count = 11
	_difficulty.ticks_on_borders = true
	_difficulty.tooltip_text = tr(
		"Share of the gradient the trainer asks for: 100 % whole, 50 % half, 150 % climbs up to +20 %"
	)
	_flat_descents.text = "" if _rows_style else tr("Ride descents like flat roads")
	# Wrapped rather than widening the options past a small window (R94).
	_flat_descents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for time: String in RideWorld.TIMES.keys():
		_time.add_item(time)
	_time.select(1)
	for weather: String in RideWorld.WEATHERS:
		_weather.add_item(weather)
	for season: String in OrqwaApp.seasons():
		_season.add_item(season)
	var directions: ButtonGroup = ButtonGroup.new()
	_forward.tooltip_text = tr("Ride from its start to its finish")
	_reverse.tooltip_text = tr("Ride from its finish to its start")
	for chip: Button in [_forward, _reverse]:
		# Body size, as the other options; reachable from the keyboard and the remote.
		chip.remove_theme_font_size_override("font_size")
		chip.focus_mode = Control.FOCUS_ALL
		chip.button_group = directions
		_direction.add_child(chip)
	_forward.button_pressed = true
	_forward.pressed.connect(_choose_direction.bind(false))
	_reverse.pressed.connect(_choose_direction.bind(true))
	_direction.add_theme_constant_override("h_separation", 6)
	_direction.add_theme_constant_override("v_separation", 6)
	# i18n-begin
	_row("Direction", _direction, null)
	_row("Camera", _camera, null, true)
	_row("Camera angle", _camera_angle, null, true)
	_row("Trainer difficulty", _difficulty, _difficulty_label, false, false, true)
	_row("Descents", _flat_descents, null)
	_row("Time of day", _time, null, true)
	_row("Weather", _weather, null, true)
	_row("Season", _season, null, true)
	_condition_rows = _world_rows.slice(_world_rows.size() - (3 if _rows_style else 9))
	_row("Wind sound", _wind_volume, _wind_label, true)
	_row("Bicycle sound", _bike_volume, _bike_label, true)
	_row("Voice chat", _voice_volume, _voice_label)
	_row("Sound", _video_sound, null, false, true)
	# i18n-end
	_voice_row.assign(get_children().slice(-2, -1) if _rows_style else get_children().slice(-6, -3))
	_direction_row.assign(get_children().slice(0, 1) if _rows_style else get_children().slice(0, 3))
	if _rows_style:
		_sound_rows.assign(get_children().slice(-4))
	show_direction(false)
	# The wind of the forecast, or no wind at all: «по прогнозу» is the default (24.12, 1).
	(
		_wind_choice
		. setup(
			PackedStringArray([tr("From forecast"), tr("No wind")]),
			tr("The wind of the forecast for the middle of the course, or no wind at all"),
		)
	)
	_wind_choice.chosen.connect(func(_index: int) -> void: _changed())
	_row(tr("Wind"), _wind_choice, null)
	for slider: HSlider in [_wind_volume, _bike_volume]:
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 5.0
		slider.value = 50.0
		slider.value_changed.connect(func(_value: float) -> void: _changed())
	_voice_volume.min_value = 0.0
	_voice_volume.max_value = 100.0
	_voice_volume.step = 5.0
	_voice_volume.value = 60.0
	_voice_volume.tooltip_text = tr("Friends' voices; 0 mutes them")
	_voice_volume.value_changed.connect(
		func(value: float) -> void:
			_update_labels()
			voice_volume_changed.emit(value)
	)
	show_voice(false, 60.0)
	_wind_volume.tooltip_text = tr("Wind and rain volume; 0 mutes them")
	_bike_volume.tooltip_text = tr("Chain, freewheel and gear shift volume; 0 mutes them")
	for option: OptionButton in [_camera, _camera_angle, _time, _weather, _season]:
		option.item_selected.connect(func(_index: int) -> void: _changed())
	_difficulty.value_changed.connect(func(_value: float) -> void: _changed())
	_flat_descents.toggled.connect(func(_on: bool) -> void: _changed())
	_video_sound.text = "" if _rows_style else tr("Play the video's sound")
	_video_sound.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_video_sound.button_pressed = true
	_video_sound.toggled.connect(func(_on: bool) -> void: _changed())
	show_option_groups(true, false)
	_update_labels()


## The current options: `{camera, camera_angle, difficulty, flat_descents, time, weather, season,
## video_sound}`; `camera_angle` is an index of `RideCamera.ANGLES`;
## `time` and `weather` are names known to `RideWorld`; `wind_volume` and `bike_volume`
## are independent percentages, with zero to mute.
func options() -> Dictionary:
	return {
		"camera": _camera.selected,
		"camera_angle": _camera_angle.selected,
		"difficulty": _difficulty.value,
		"flat_descents": _flat_descents.button_pressed,
		"wind_forecast": _wind_choice.selected() == 0,
		"time": _time.get_item_text(_time.selected),
		"weather": _weather.get_item_text(_weather.selected),
		"season": _season.get_item_text(_season.selected),
		"video_sound": _video_sound.button_pressed,
		"wind_volume": _wind_volume.value,
		"bike_volume": _bike_volume.value,
	}


## Restores this computer's selection and remembers changes made in either options panel.
func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	set_season(_orqwa.season())
	set_default_volumes()


## Updates the season alone when returning from another options panel, without emitting changes.
func set_season(season: String) -> void:
	_season.select(0)
	_select_text(_season, season)


## Sets the trainer difficulty alone, without emitting `changed`: the rider's default when a
## course opens.
func set_difficulty(value: float) -> void:
	_difficulty.set_value_no_signal(clampf(value, _difficulty.min_value, _difficulty.max_value))
	_update_labels()


## Sets wind, bicycle sound and the friends' voices to the volumes every ride starts with
## (#619, R345), and the video's sound to what this computer chose for video rides, without
## emitting `changed`.
func set_default_volumes() -> void:
	if _orqwa == null:
		return
	var volumes: Dictionary = _orqwa.default_ride_volumes()
	var wind: float = volumes["wind"]
	var bike: float = volumes["bike"]
	var voices: float = volumes.get("voices", 60.0)
	_wind_volume.set_value_no_signal(wind)
	_bike_volume.set_value_no_signal(bike)
	# A group ride sets its own gain from its status, so this is only the starting point.
	_voice_volume.set_value_no_signal(voices)
	# A ride's own choice overrules this once the rider touches the box.
	_video_sound.set_pressed_no_signal(_orqwa.video_sound_default())
	_update_labels()


## Shows `options` (as `options()` returns them) without emitting `changed`.
func set_options(options: Dictionary) -> void:
	var camera_mode: int = options.get("camera", 0)
	var camera_angle: int = options.get("camera_angle", 0)
	var difficulty: float = options.get("difficulty", 100.0)
	var flat_descents: bool = options.get("flat_descents", false)
	var time: String = options.get("time", "Midday")
	var weather: String = options.get("weather", "Clear")
	var season: String = options.get("season", "Summer")
	var video_sound: bool = options.get("video_sound", true)
	var wind_volume: float = options.get("wind_volume", 50.0)
	var bike_volume: float = options.get("bike_volume", 50.0)
	var wind_forecast: bool = options.get("wind_forecast", true)
	_camera.select(camera_mode)
	_camera_angle.select(camera_angle)
	_difficulty.set_value_no_signal(difficulty)
	_flat_descents.set_pressed_no_signal(flat_descents)
	_select_text(_time, time)
	_select_text(_weather, weather)
	set_season(season)
	_video_sound.set_pressed_no_signal(video_sound)
	_wind_volume.set_value_no_signal(wind_volume)
	_bike_volume.set_value_no_signal(bike_volume)
	_wind_choice.select(0 if wind_forecast else 1)
	_update_labels()


## Shows the choice of the course's direction (R316), or hides it: in a ride and on a video
## course.
func show_direction(shown: bool) -> void:
	for control: Control in _direction_row:
		control.visible = shown


## Shows the course ridden from its finish to its start, or the way it was made, without
## emitting `direction_changed`.
func set_reversed(reversed: bool) -> void:
	_forward.set_pressed_no_signal(not reversed)
	_reverse.set_pressed_no_signal(reversed)
	_mark_disabled_direction()


## While a world is built for one direction, the other cannot be chosen.
func set_direction_disabled(disabled: bool) -> void:
	for chip: Button in [_forward, _reverse]:
		chip.disabled = disabled
	_mark_disabled_direction()


## A disabled chip has one look, pressed or not: the direction being built stays highlighted.
func _mark_disabled_direction() -> void:
	for chip: Button in [_forward, _reverse]:
		chip.add_theme_stylebox_override("disabled", UiTheme.chip(chip.button_pressed))


## Shows group voice's volume (`volume`, a percentage) beside the other sounds while the rider
## is in voice, without emitting `voice_volume_changed`; hidden otherwise.
func show_voice(shown: bool, volume: float) -> void:
	for control: Control in _voice_row:
		control.visible = shown
	_voice_volume.set_value_no_signal(volume)
	_update_labels()


## Shows the sound rows or hides them: on the Ride sheet of the settings window the sounds
## have their own tab (ZADANIE.md, Д: «Звук»).
func show_sound(shown: bool) -> void:
	for control: Control in _sound_rows:
		control.visible = shown


## Shows the options of the 3D world and those of a video course (sound), each or not, and
## trainer difficulty unless riding a workout.
func show_option_groups(world: bool, video: bool, trainer: bool = true) -> void:
	for control: Control in _world_rows:
		control.visible = world
	for control: Control in _video_rows:
		control.visible = video
	for control: Control in _trainer_rows:
		control.visible = trainer
	var authored: bool = _orqwa != null and _orqwa.is_authored_world()
	for control: Control in _condition_rows:
		control.visible = world and not authored


func _choose_direction(reversed: bool) -> void:
	direction_changed.emit(reversed)


func _changed() -> void:
	if _orqwa != null:
		var season: String = _season.get_item_text(_season.selected)
		if season != _orqwa.season():
			_orqwa.set_season(season)
	_update_labels()
	changed.emit()


## First person looks from the rider's eyes, on no side.
func _show_camera_angle() -> void:
	_camera_angle.disabled = _camera.selected == RideWorld.CameraMode.FIRST_PERSON


func _update_labels() -> void:
	_show_camera_angle()
	_difficulty_label.text = "%d %%" % roundi(_difficulty.value)
	_wind_label.text = "%d %%" % roundi(_wind_volume.value)
	_bike_label.text = "%d %%" % roundi(_bike_volume.value)
	_voice_label.text = "%d %%" % roundi(_voice_volume.value)


func _row(
	caption: String,
	field: Control,
	extra: Control,
	world: bool = false,
	video: bool = false,
	trainer: bool = false
) -> void:
	if _rows_style:
		var element: Control = field
		if extra != null:
			var box: HBoxContainer = HBoxContainer.new()
			box.add_theme_constant_override("separation", UiTheme.NEAR)
			field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_child(field)
			extra.custom_minimum_size.x = 48.0
			extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			box.add_child(extra)
			element = box
		var row: Control = UiTheme.row(caption, element, "", _element_width)
		add_child(row)
		if world:
			_world_rows.append(row)
		if video:
			_video_rows.append(row)
		if trainer:
			_trainer_rows.append(row)
		return
	var label: Label = Label.new()
	label.text = caption
	label.custom_minimum_size = Vector2(CAPTION_WIDTH, 0)
	add_child(label)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.x = maxf(field.custom_minimum_size.x, FIELD_WIDTH)
	if field is OptionButton:
		UiTheme.narrowable(field as OptionButton)
	add_child(field)
	var third: Control = extra if extra != null else Control.new()
	third.custom_minimum_size.x = EXTRA_WIDTH
	add_child(third)
	if world:
		_world_rows.append_array([label, field, third])
	if video:
		_video_rows.append_array([label, field, third])
	if trainer:
		_trainer_rows.append_array([label, field, third])


static func _select_text(option: OptionButton, text: String) -> void:
	for i: int in range(option.item_count):
		if option.get_item_text(i) == text:
			option.select(i)
