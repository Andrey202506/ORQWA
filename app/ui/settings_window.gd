class_name SettingsWindow
extends AcceptDialog
## The settings in one window, as the riders know it from the market's leading app (R345): the
## sheets switched by the tabs along the top — **Rider**, **Bike**, **Devices**, **Ride**,
## **Interface**, **Video**, **Sound** and **More** (MENYU.md, этап 2; ZADANIE.md, раздел Д).
## The Workouts page lives in the start page's own top row, not here. Drawn by `UiTheme`: a dark
## frame, a light page, blue segments, an orange action.
##
## The cog at the top right of the start page opens it (R83), and so does a ride's menu. The
## settings the rider asked to keep out of the window are not built here at all: they stay in the
## code, in `SettingsDialog` and the profile, ready to be shown again (R344).

## The rider's figures changed: the start page refreshes its courses and the bike's line.
signal riders_changed
## The ride's options changed: a ride applies them at once, the start page keeps the defaults.
signal options_changed(options: Dictionary)
## The ride's workout was changed in the window: the ride applies it at once.
signal workout_changed(workout: Dictionary)
## The HUD layouts were saved: a ride shows the new figures at once.
signal hud_changed
## The Sound tab changed the volumes or the video's sound: a running ride applies them at once.
signal ride_volumes_changed(wind: float, bike: float, voices: float)
signal ride_video_sound_changed(on: bool)
## The wind rose's switch changed: a ride keeps the new answer in memory.
signal wind_rose_changed(shown: bool)

## The sheets, in the order their tabs stand.
enum Sheet { RIDER, BIKE, CONNECTION, RIDE, INTERFACE, VIDEO, SOUND, MORE }

var _tabs: TabContainer = TabContainer.new()
var _rider: RiderSheet = RiderSheet.new()
var _bike: BikeSheet = BikeSheet.new()
var _connection: ConnectionSheet = ConnectionSheet.new()
var _ride: RideSheet = RideSheet.new()
var _ride_options: Dictionary = {}
var _ride_world: bool = true
var _interface: InterfaceSheet = InterfaceSheet.new()
var _video: VideoSheet = VideoSheet.new()
var _sound: SoundSheet = SoundSheet.new()
var _more: ExtraSheet = ExtraSheet.new()
var _orqwa: OrqwaApp


func _ready() -> void:
	theme = UiTheme.build()
	title = tr("Settings")
	ok_button_text = tr("OK")
	min_size = Vector2i(760, 480)
	# i18n-begin
	for page: Array in [
		[_rider, "Rider"],
		[_bike, "Bike"],
		[_connection, "Devices"],
		[_interface, "Interface"],
		[_video, "Video"],
		[_sound, "Sound"],
		[_more, "More"],
	]:
		# i18n-end
		var sheet: Control = page[0]
		var title: String = page[1]
		sheet.name = title
		_tabs.add_child(sheet)
	# The ride's tab is named with its own context: "Заезд" is not the "Поехали" of the button.
	_ride.name = "Ride"
	_tabs.add_child(_ride)
	_tabs.move_child(_ride, Sheet.RIDE)
	add_child(_tabs)
	UiTheme.paint_primary(get_ok_button())
	_center_ok.call_deferred()
	# The sheets take their content when the rider turns to them, not only when the window is
	# opened on one (R345).
	_tabs.tab_changed.connect(_on_tab_changed)
	_translate_tabs()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_translate_tabs()


## The tab of the ride is "Заезд" in the rider's language, not the "Поехали" of the Ride
## button: the same word carries its own context (RideSettingsDialog did it the same way).
func _translate_tabs() -> void:
	if is_instance_valid(_ride) and _ride.get_parent() == _tabs:
		_tabs.set_tab_title(_ride.get_index(), tr("Ride", "ride_tab"))


## One big orange OK in the middle under the sheet (ZADANIE.md, раздел Д).
func _center_ok() -> void:
	var ok: Button = get_ok_button()
	var bar: Node = ok.get_parent()
	if bar is BoxContainer:
		(bar as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("buttons_min_width", 360)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBox = ok.get_theme_stylebox(state)
		if style is StyleBoxFlat:
			var tall: StyleBoxFlat = (style as StyleBoxFlat).duplicate()
			tall.content_margin_top = 18.0
			tall.content_margin_bottom = 18.0
			ok.add_theme_stylebox_override(state, tall)


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	_rider.bind(orqwa)
	_bike.bind(orqwa)
	_connection.bind(orqwa)
	_ride.bind(orqwa)
	_interface.bind(orqwa)
	_video.bind(orqwa)
	_sound.bind(orqwa)
	_more.bind(orqwa)
	_rider.changed.connect(func() -> void: riders_changed.emit())
	_bike.changed.connect(func() -> void: riders_changed.emit())
	_ride.changed.connect(func(options: Dictionary) -> void: options_changed.emit(options))
	_ride.workout_changed.connect(func(workout: Dictionary) -> void: workout_changed.emit(workout))
	_interface.hud_saved.connect(func() -> void: hud_changed.emit())
	_interface.wind_rose_changed.connect(func(shown: bool) -> void: wind_rose_changed.emit(shown))
	_sound.volumes_changed.connect(_on_sound_volumes)
	_sound.video_sound_changed.connect(_on_sound_video)


## Opens on `sheet`, showing everything as the app has it now. Each sheet is one screen: the
## window is the size the sheets are laid out for, and a smaller window reflows them (R94).
func open(sheet: int = Sheet.RIDER) -> void:
	_tabs.current_tab = clampi(sheet, 0, Sheet.size() - 1)
	_rider.refresh()
	_bike.refresh()
	_connection.refresh()
	if _ride.in_ride:
		_ride.edit(_ride_options, _ride_world)
	else:
		_ride.refresh()
	_interface.refresh()
	_video.refresh()
	_sound.refresh()
	# The window keeps its size whatever the sheet: only the middle scrolls (MENYU.md, этап 1,
	# п. 3). Without this the bounds grow the window to the sheet's content.
	WindowBounds.attach(self).fit_contents = false
	UiScale.popup(self, Vector2i(1040, 760))


## Opens the window on the ride's sheet for a ride at work (ZADANIE.md, раздел Д): the ride's
## own options, and the rider's figures and the HUD apply to the ride as they change.
func open_ride(options: Dictionary, world_options: bool = true) -> void:
	open_in_ride(Sheet.RIDE, options, world_options)


## Opens any sheet for a ride at work (Claude 28.12, 16:30, п. 1): the window keeps the ride's
## mode whatever sheet the rider turns to, and its Ride sheet shows the ride's live options,
## never the profile's defaults.
func open_in_ride(sheet: int, options: Dictionary, world_options: bool = true) -> void:
	_ride_options = options
	_ride_world = world_options
	_ride.in_ride = true
	_configure_ride_workout()
	var workout: Dictionary = options.get("workout", {})
	var shared: bool = false
	if _orqwa != null:
		shared = _orqwa.group_status().get("workout_shared", false)
	_ride.show_workout(not workout.is_empty() and not shared, workout)
	open(sheet)


## The ride's options were replaced by a change in the window: the stored ones follow, so the
## next opening or tab shows them.
func sync_ride_options(options: Dictionary, world_options: bool = true) -> void:
	_ride_options = options
	_ride_world = world_options


## Sets the rider's zones, FTP and library for the ride's workout form.
func configure_ride_workout(zones: PackedVector2Array, ftp_w: float, plans: Array) -> void:
	_ride.configure_workout(zones, ftp_w, plans)


func _configure_ride_workout() -> void:
	if _orqwa == null:
		return
	var ftp: float = _orqwa.profile().get("ftp_w", 200.0)
	_ride.configure_workout(_orqwa.heart_rate_zones(), ftp, _orqwa.workouts())


## Makes sure the devices the rider chose are connected (R41); false when the trainer is not.
func connect_selected() -> bool:
	return _connection.connect_selected()


## How a slot's device is doing, by the core's role name; "" when none is chosen.
func state_of(role: String) -> String:
	return _connection.state_of(role)


## Scans for every device, as the sheet's button does (R107).
func scan() -> void:
	_connection.scan()


## A sheet turned to by the bar's click: its children take their content once more.
func _on_tab_changed(index: int) -> void:
	if index == Sheet.RIDER:
		_rider.refresh()
	elif index == Sheet.BIKE:
		_bike.refresh()
	elif index == Sheet.CONNECTION:
		_connection.refresh()
	elif index == Sheet.RIDE:
		if _ride.in_ride:
			_ride.edit(_ride_options, _ride_world)
		else:
			_ride.refresh()
	elif index == Sheet.INTERFACE:
		_interface.refresh()
	elif index == Sheet.VIDEO:
		_video.refresh()
	elif index == Sheet.SOUND:
		_sound.refresh()


## The Sound tab's volumes: the ride at work takes them at once, and its options keep them so a
## later change there does not put the old volumes back (Claude 16:30, п. 3).
func _on_sound_volumes(wind: float, bike: float, voices: float) -> void:
	if not _ride.in_ride or _orqwa == null:
		return
	_ride_options["wind_volume"] = wind
	_ride_options["bike_volume"] = bike
	_orqwa.group_voice_volume(voices / 100.0)
	var weather: String = _ride_options.get("weather", "Clear")
	_orqwa.set_ambient_sound(wind, bike, weather)
	_ride.sync_sound_defaults()
	ride_volumes_changed.emit(wind, bike, voices)


## The video's sound box: the ride at work takes it at once, and its options keep it.
func _on_sound_video(on: bool) -> void:
	if not _ride.in_ride or _orqwa == null:
		return
	_ride_options["video_sound"] = on
	_orqwa.set_video_sound(on)
	_ride.sync_sound_defaults()
	ride_video_sound_changed.emit(on)
