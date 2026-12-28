class_name RideSheet
extends VBoxContainer
## The ride's options (MENYU.md, этап 2; ZADANIE.md, раздел Д): the trainer's difficulty, the
## descents, the camera and its angle, the time of day, the weather and the season. One column of
## rows, built on `RideOptions` in its rows style, so the course page and this sheet share the same
## fields. The sounds live on the Sound tab (ZADANIE.md, Д) and the direction of the course on the
## course page, so both stay hidden here.
##
## In a ride that is not a group ride with a shared workout the sheet also carries the workout
## itself as rows of `WorkoutOptions` (Claude 28.12, 16:30, п. 2): the kind, its figures, the plan
## and the FTP test the rider chose. Outside a ride, or in a shared group, it stays hidden.

## The ride's options changed; read them with `options()`.
signal changed(options: Dictionary)
## The workout was changed in the ride; `workout` as `WorkoutOptions.workout()` gives it, with its
## plan.
signal workout_changed(workout: Dictionary)

## True while opened from a ride: the options belong to this ride, not to the rider's defaults.
var in_ride: bool = false

var _options: RideOptions = RideOptions.new(true)
var _workout: WorkoutOptions = WorkoutOptions.new(true)
var _content: VBoxContainer = VBoxContainer.new()
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	_options.show_direction(false)
	_options.show_option_groups(true, false)
	_options.show_voice(false, 60.0)
	_options.show_sound(false)
	_workout.visible = false
	_workout.allow_import(false)
	_content.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	_content.add_child(_options)
	_content.add_child(_workout)
	add_child(UiTheme.sheet_body(_content))
	_options.changed.connect(_on_changed)
	_workout.changed.connect(_on_workout_changed)


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	_options.bind(orqwa)
	refresh()


## Shows the rider's defaults: the trainer's difficulty from the profile, the season and the
## sounds chosen in the Sound tab, and no workout outside a ride.
func refresh() -> void:
	if _orqwa == null:
		return
	var difficulty: float = _orqwa.profile().get("default_difficulty_pct", 100.0)
	_options.set_difficulty(difficulty)
	_options.set_default_volumes()
	_options.set_season(_orqwa.season())
	_workout.visible = false


## Shows a ride's own `options` (as `RideOptions.options()` returns them), for a ride's settings.
func edit(options: Dictionary, world_options: bool = true) -> void:
	_options.set_options(options)
	_options.show_option_groups(world_options, not world_options)
	_options.show_direction(false)
	_options.show_voice(false, 60.0)
	_options.show_sound(false)


## Shows the workout section of a ride, or hides it: only a ride with a workout, and never a group
## ride with a shared workout, lets the rider change it (Claude 16:30, п. 2).
func show_workout(shown: bool, workout: Dictionary) -> void:
	_workout.visible = shown
	if shown and not workout.is_empty():
		_workout.set_workout(workout)


## Sets the rider's zones, FTP and library for the workout form, keeping the shown workout.
func configure_workout(zones: PackedVector2Array, ftp_w: float, plans: Array) -> void:
	var shown: Dictionary = _workout.workout()
	_workout.configure(zones, ftp_w)
	_workout.set_plans(plans)
	_workout.allow_import(false)
	if _workout.visible:
		_workout.set_workout(shown)


## Takes the volumes and the video's sound from the Sound tab, so a later change of the options
## keeps them (Claude 16:30, п. 3).
func sync_sound_defaults() -> void:
	_options.set_default_volumes()


## The options as the ride knows them; `RideOptions.options()`.
func options() -> Dictionary:
	return _options.options()


func _on_changed() -> void:
	var options: Dictionary = _options.options()
	# Outside a ride the trainer's difficulty is the rider's default (п. 115, R345).
	if _orqwa != null and not in_ride:
		var profile: Dictionary = _orqwa.profile()
		var difficulty: float = options.get("difficulty", 100.0)
		profile["default_difficulty_pct"] = roundi(difficulty)
		var id: String = profile.get("id", "")
		_orqwa.save_profile(id, profile)
	changed.emit(options)


func _on_workout_changed() -> void:
	var workout: Dictionary = _workout.workout()
	workout["plan"] = _workout.plan()
	workout_changed.emit(workout)
