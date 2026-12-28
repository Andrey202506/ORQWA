class_name RideSheet
extends VBoxContainer
## The ride's options (MENYU.md, этап 2; ZADANIE.md, раздел Д): the trainer's difficulty, the
## descents, the camera and its angle, the time of day, the weather and the season. One column of
## rows, built on `RideOptions` in its rows style, so the course page and this sheet share the same
## fields. The sounds live on the Sound tab (ZADANIE.md, Д) and the direction of the course on the
## course page, so both stay hidden here.

## The ride's options changed; read them with `options()`.
signal changed(options: Dictionary)

## True while opened from a ride: the options belong to this ride, not to the rider's defaults.
var in_ride: bool = false

var _options: RideOptions = RideOptions.new(true)
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	_options.show_direction(false)
	_options.show_option_groups(true, false)
	_options.show_voice(false, 60.0)
	_options.show_sound(false)
	add_child(UiTheme.sheet_body(_options))
	_options.changed.connect(_on_changed)


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	_options.bind(orqwa)
	refresh()


## Shows the rider's defaults: the trainer's difficulty from the profile, the season and the
## sounds chosen in the Sound tab.
func refresh() -> void:
	if _orqwa == null:
		return
	var difficulty: float = _orqwa.profile().get("default_difficulty_pct", 100.0)
	_options.set_difficulty(difficulty)
	_options.set_default_volumes()
	_options.set_season(_orqwa.season())


## Shows a ride's own `options` (as `RideOptions.options()` returns them), for a ride's settings.
func edit(options: Dictionary, world_options: bool = true) -> void:
	_options.set_options(options)
	_options.show_option_groups(world_options, not world_options)
	_options.show_direction(false)
	_options.show_voice(false, 60.0)
	_options.show_sound(false)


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
