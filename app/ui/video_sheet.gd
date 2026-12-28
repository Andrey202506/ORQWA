class_name VideoSheet
extends VBoxContainer
## The video and graphics of the app (MENYU.md, этап 2; ZADANIE.md, раздел Д): the quality of the
## 3D world, the window's resolution and full screen. One column of rows, no cards.
##
## What the rider asked to keep out of this window stays in the code: the graphics benchmark, the
## details set apart from the preset, the frame rate and memory over rides (R344, R345).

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

var _quality: OptionButton = OptionButton.new()
var _quality_note: Label = Label.new()
var _resolution: OptionButton = OptionButton.new()
var _fullscreen: CheckBox = CheckBox.new()
var _fullscreen_on: bool = false
var _since_sync: float = 0.0
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	for preset: Array in QUALITIES:
		var key: String = preset[0]
		var label: String = preset[1]
		_quality.add_item(tr(label))
		_quality.set_item_metadata(_quality.item_count - 1, key)
	_quality.item_selected.connect(_apply_quality)
	_quality_note.add_theme_font_size_override("font_size", UiTheme.HINT)
	_quality_note.add_theme_color_override("font_color", UiTheme.MUTED)
	_quality_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(UiTheme.row(tr("Quality"), _quality, tr("From the next ride")))
	# The note of the preset is the row's own word: what the chosen quality asks of the computer,
	# and that it comes in from the next ride.
	column.add_child(_quality_note)
	# Long numbers and names read alike in every language: never translate them.
	_resolution.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_resolution.item_selected.connect(_apply_resolution)
	column.add_child(
		UiTheme.row(
			tr("Screen size"), _resolution, tr("The window's size; full screen fills the display")
		)
	)
	_fullscreen.text = ""
	_fullscreen.toggled.connect(
		func(on: bool) -> void:
			_fullscreen_on = on
			FullScreen.set_on(_app_window(), _orqwa, on)
	)
	column.add_child(UiTheme.row(tr("Full screen"), _fullscreen))
	add_child(UiTheme.sheet_body(column))


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	refresh()


## Shows the settings as this computer has them.
func refresh() -> void:
	if _orqwa == null:
		return
	_select_quality(_orqwa.graphics_quality())
	_fill_resolutions()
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


## The app's own window, not this sheet's dialog (R78).
func _app_window() -> Window:
	return get_tree().root
