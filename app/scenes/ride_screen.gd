class_name RideScreen
extends Control
## Ride metrics, course map/profile and controls (R48), with workout targets (R56).
## Workouts without a course show power and heart-rate charts over their own backdrop (R58).

signal closed
## The ride was saved to `path`; show its summary (R42).
signal summary_requested(path: String)
## The rider wants the overlay (R55), or the whole screen back.
signal overlay_requested(on: bool)
## The rider wants to switch between full screen and a window (#376).
signal fullscreen_requested
## The rider wants the overlay `steps` sizes larger, or smaller if negative (#124).
signal overlay_zoom_requested(steps: int)
## The paused menu's "Quit the application": the root screen closes the app, asking about the
## ride the way the window's close button does.
signal app_quit_requested

## Keys during the ride: C camera; M play/pause music, "." next and "," previous track.
# i18n-begin
const MUSIC_KEYS: Dictionary[Key, Array] = {
	KEY_M: ["play_pause", "Music: play / pause"],
	KEY_PERIOD: ["next", "Music: next track"],
	KEY_COMMA: ["previous", "Music: previous track"],
}
# i18n-end
const TOAST_SECONDS: float = 4.0
const METERS_PER_FOOT: float = 0.3048

var _orqwa: OrqwaApp
var _world: RideWorld
var _settings_dialog: RideSettingsDialog = RideSettingsDialog.new()
var _continuation_dialog: ContinuationDialog = ContinuationDialog.new()
## The ride options in effect (`RideOptions.options()`).
var _options: Dictionary = {}
var _sound: RideSound = RideSound.new()
var _imperial: bool = false
var _climb_panel: ClimbPanel = ClimbPanel.new()
var _segment_panel: SegmentPanel = SegmentPanel.new()
## The row of the ride's figures at the top centre, with the strip of the way gone (раздел В).
var _top_line: RideTopLine = RideTopLine.new()
## The grade of the road, in the corner of the map (раздел В).
var _map_grade: Label = Label.new()
## The wind rose under the block of power (VETER-I-SINHRONIZACIYA.md, 24.12).
var _wind_rose: WindRose = WindRose.new()
var _group_riders: GroupRidersPanel = GroupRidersPanel.new()
var _assistance: GroupAssistance = GroupAssistance.new()
var _finished: bool = false
## How far along the route the rider is, as of this frame.
var _position_m: float = 0.0
var _saved: bool = false
var _toast_left: float = 0.0
## The moments of the ride (R124).
var _moment_card: MomentCard = MomentCard.new()
## The panel of the ride's actions at the bottom center: the cells, the camera's row, the
## effort's steps (#53, #189, R276, R346; 22.12, п. 10).
var _dock: RideDock = RideDock.new()
## The single orange word in the bottom left corner, the ride's way into its menu: the pause and
## the menu are one action (R342, R346). The panel holds everything else (22.12, п. 10).
var _menu_button: RideMenuButton = RideMenuButton.new()
## The ghost's card and its marks on the map and profile, and the pace with the frame-time
## budget: self-contained blocks, moved out of this file on 24.12 (section В) so the screen
## keeps room for its new layout.
var _ghost: RideGhost = RideGhost.new()
var _pace: RidePace = RidePace.new()
## The devices, opened from the ride's menu in the settings' own window (R346).
var _connection_window: SettingsWindow = null
var _cameras: RideCameraControls = RideCameraControls.new()
## The group ride's window, its offer, the listening card and the chime (R180, R194, #424).
var _cards: RideGroupCards = RideGroupCards.new()
var _simulating: bool = false
var _jumps: RideJumps = RideJumps.new()
## The workout being ridden (`WorkoutsTab.workout()`), empty on a plain ride.
var _workout: Dictionary = {}
var _workout_panel: WorkoutPanel = WorkoutPanel.new()
## The chart of a workout on its own: the backdrop, panel, series, legend keys and plan (R58).
var _charts: RideCharts = RideCharts.new()
## The overlay (R55): only the HUD and the workout, the rest of the screen hidden meanwhile.
var _overlay_hud: OverlayHud = OverlayHud.new()
var _hidden_by_overlay: Array[Control] = []
## The menu of a paused ride (Esc, P or the bar's button), where the ways on are.
var _menu: RidePauseMenu = RidePauseMenu.new()
## "Main menu" was asked for: go to the start page once the ride is over, and only once.
var _leaving: bool = false
## The frame rate and memory (R323), only while this computer shows them.
var _performance: PerformanceMeter = null
## The virtual gear shown last (R9), to tell the rider of a shift; 0 before the first.
var _gear: int = 0
var _layout_pending: bool = false

@onready var _hud: HudPanel = %Metrics
@onready var _minimap: Minimap = %Minimap
@onready var _profile: ElevationProfile = %Profile
@onready var _profile_info: Label = %ProfileInfo
@onready var _pause_banner: Control = %PauseBanner
@onready var _toast: PanelContainer = %Toast
@onready var _toast_label: Label = %ToastLabel


func bind(orqwa: OrqwaApp, world: RideWorld) -> void:
	_orqwa = orqwa
	_world = world
	_jumps.bind(orqwa, world)
	_cameras.bind(world)
	_orqwa.device_connected.connect(_on_device_connected)
	_orqwa.device_disconnected.connect(_on_device_disconnected)
	_orqwa.remembered_missing.connect(_on_remembered_missing)
	_settings_dialog.bind(_orqwa)
	# Deferred: the handler calls back into ORQWA, which is still busy emitting the signal.
	_orqwa.ride_finished.connect(_on_ride_finished, CONNECT_DEFERRED)
	_orqwa.ride_saved.connect(_on_ride_saved)
	_orqwa.moment.connect(_on_moment)
	_orqwa.group_connection.connect(func(n: Dictionary) -> void: _tell.callv(GroupNotices.card(n)))
	_orqwa.failed.connect(_on_failed)
	_orqwa.control_requested.connect(_on_control_requested)
	_cards.bind(orqwa)
	_pace.bind(orqwa, _dock)


## Prepares the screen for a new ride on the loaded route with `options` in effect.
func begin(options: Dictionary) -> void:
	_options = options
	($RightColumnScroll as ScrollContainer).scroll_vertical = 0
	_apply_sound_options(options)
	_finished = false
	_saved = false
	_jumps.cancel()
	_gear = 0
	_moment_card.clear()
	_assistance.show_feedback({})
	_dock.show_settings(true)
	_dock.show_back(false)
	_dock.show_pause(true)
	# A new ride gives the corner and the panel back (R346; the effort's word comes below).
	_dock.frozen = false
	_menu_button.frozen = false
	_show_paused(false)
	_menu.dismiss()
	_leaving = false
	_dock.folded = _orqwa.ride_bar_folded()
	_workout = options.get("workout", {})
	var on_its_own: bool = not _workout.is_empty() and not options.get("on_course", false)
	_charts.begin(on_its_own)
	_cameras.begin(not on_its_own and not _orqwa.riding_along_video())
	# Heart-rate zones span half the maximum to the maximum: the chart shows all of them.
	var max_heart_rate: float = _orqwa.profile().get("max_heart_rate_bpm", 185.0)
	_charts.chart.heart_rate_range = Vector2(max_heart_rate * 0.5, max_heart_rate)
	AuthoredWorld.show_credits(get_node("Attribution") as Label, _orqwa, not on_its_own)
	AuthoredWorld.place_credits(get_node("Attribution") as Label)
	for panel: Control in [%Minimap.get_parent(), %Profile.get_parent().get_parent()]:
		panel.visible = not on_its_own
	_place_workout_panel(on_its_own)
	_workout_panel.visible = not _workout.is_empty()
	_workout_panel.show_workout(_workout)
	# The corner says which effort its two steps move on this ride (22.12, п. 7).
	_sync_effort()
	var rider: Dictionary = _orqwa.profile()
	var ftp: float = rider.get("ftp_w", 200.0)
	_settings_dialog.configure_workout(_orqwa.heart_rate_zones(), ftp, _orqwa.workouts())
	_charts.show_plan(_workout, ftp)
	_minimap.set_track(_orqwa.track(2000))
	_minimap.set_map(_orqwa.minimap_mesh())
	_profile.gradient_colours = rider.get("gradient_colours", false)
	_profile.set_profile(_orqwa.elevation_profile(600))
	var climb_info: Dictionary = _orqwa.climbs()
	var climbs: Array = climb_info.get("climbs", [])
	_profile.set_climbs(climbs)
	var segments: Array = SegmentList.drawn(_orqwa.segments())
	_profile.set_segments(segments)
	_minimap.set_segments(segments)
	_climb_panel.hide()
	_segment_panel.hide()
	_ghost.hide_card()
	var units: String = rider.get("units", "metric")
	_set_imperial(units == "imperial")
	_apply_hud_layout()
	if not _orqwa.trainer_connected():
		_show_toast(tr("Waiting for the trainer…"))
	# Workouts are not sped up: a simulated heart beats in real time.
	var simulating: bool = _orqwa.simulating() and _workout.is_empty()
	_simulating = simulating
	# The panel is laid for the kind of ride (22.12, п. 10).
	_dock.set_mode(_orqwa.riding_along_video(), not _workout.is_empty(), simulating)
	_minimap.jumpable = simulating
	_profile.jumpable = simulating
	_pace.reset()
	_performance = PerformanceMeter.shown(self, _performance, _orqwa.shows_performance())
	_request_navigation_layout()


func _ready() -> void:
	# The ride's blocks are dark plates over the road and their words white: one small theme on
	# the screen's root gives every plain panel (the metrics, the profile, the workout, the
	# toast) the ride's plate and the ride's ink. Windows and the ride's menu keep their own
	# theme (`UiTheme.build`), the start page is not under this node (24.12, запись Claude
	# 19:30, п. 2: «блок мощности белый с белыми цифрами, профиль высот белый»).
	var ride_theme: Theme = Theme.new()
	ride_theme.set_stylebox("panel", "PanelContainer", RideStyle.panel())
	ride_theme.set_stylebox("panel", "Panel", RideStyle.panel())
	ride_theme.set_color("font_color", "Label", UiTheme.RIDE_TEXT)
	# The ride's own buttons (the chart's keys, the plate's marks) read white on the dark plates
	# too; the windows under the ride keep their own themes (запись Claude 19:30, п. 2).
	for kind: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		ride_theme.set_color(kind, "Button", UiTheme.RIDE_TEXT)
	ride_theme.set_color("font_disabled_color", "Button", Color(UiTheme.RIDE_TEXT, 0.45))
	# The hint over the road is dark too: its plate comes from the ride's strip, so the white
	# words of the theme above read on it (запись Claude 20:20, п. 1).
	ride_theme.set_stylebox("panel", "TooltipPanel", RideStyle.strip())
	theme = ride_theme
	_pause_banner.add_theme_stylebox_override("panel", RideStyle.pause_banner())
	(%PauseStatus as Label).add_theme_color_override("font_color", UiTheme.WARNING)
	add_child(_sound)
	# The map panel clips the map to its rounded shape; it must be opaque, as the clip mask
	# also takes its transparency.
	var map_panel: Panel = _minimap.get_parent() as Panel
	var opaque: StyleBoxFlat = RideStyle.panel()
	opaque.bg_color = Color(0.1, 0.11, 0.12)
	map_panel.add_theme_stylebox_override("panel", opaque)
	# The grade of the road in the corner of the map (раздел В: «карта, в её углу уклон»). The
	# word rides on its own dark plate: on the route's line it was unreadable (запись Claude
	# 26.12, 19:10, п. 3).
	_map_grade.add_theme_font_size_override("font_size", UiTheme.HINT)
	_map_grade.add_theme_color_override("font_color", UiTheme.RIDE_TEXT)
	_map_grade.add_theme_stylebox_override("normal", RideStyle.strip())
	_map_grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	map_panel.add_child(_map_grade)
	_map_grade.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_map_grade.offset_left = -96.0
	_map_grade.offset_top = 8.0
	_map_grade.offset_right = -8.0
	_map_grade.offset_bottom = 26.0
	_charts.build(self)
	_workout_panel.hide()
	($HudColumn as VBoxContainer).add_child(_workout_panel)
	# The wind rose sits under the block of power in the left column (VETER-I-SINHRONIZACIYA.md,
	# 24.12: «слева под блоком мощности, 8 px ниже»); the column's separation is 8 px.
	($HudColumn as VBoxContainer).add_child(_wind_rose)
	# The row of figures rides at the top centre, over the road (раздел В).
	add_child(_top_line)
	_top_line.hide()
	(%RightColumn as VBoxContainer).add_child(_climb_panel)
	(%RightColumn as VBoxContainer).add_child(_segment_panel)
	(%RightColumn as VBoxContainer).add_child(_group_riders)
	_ghost.build(%RightColumn as VBoxContainer)
	resized.connect(_request_navigation_layout)
	(%RightColumn as VBoxContainer).minimum_size_changed.connect(_request_navigation_layout)
	($HudColumn as VBoxContainer).minimum_size_changed.connect(_request_navigation_layout)
	_request_navigation_layout()
	_jumps.listen(_minimap, _profile, _show_toast)
	add_child(_settings_dialog)
	_settings_dialog.options_changed.connect(_on_options_changed)
	_settings_dialog.workout_changed.connect(_on_workout_changed)
	_settings_dialog.hud_changed.connect(_on_hud_changed)
	_settings_dialog.profile_changed.connect(_on_profile_changed)
	_settings_dialog.finish_requested.connect(_on_finish_requested)
	_settings_dialog.discard_requested.connect(_on_abort_requested)
	_settings_dialog.visibility_changed.connect(_on_settings_closed)
	_continuation_dialog.confirmed.connect(func() -> void: _finish_ride(true))
	_continuation_dialog.canceled.connect(_finish_ride)
	add_child(_continuation_dialog)
	_dock.settings_requested.connect(_open_settings)
	_dock.overlay_requested.connect(func() -> void: overlay_requested.emit(true))
	_dock.fullscreen_requested.connect(fullscreen_requested.emit)
	_dock.back_requested.connect(closed.emit)
	_dock.speed_chosen.connect(_pace.set_scale)
	_dock.folded_changed.connect(func(folded: bool) -> void: _orqwa.set_ride_bar_folded(folded))
	_dock.difficulty_stepped.connect(_step_difficulty)
	_dock.pause_requested.connect(_pause_menu)
	_dock.spread_over(self)
	_menu_button.place_in_corner()
	_menu_button.menu_requested.connect(_pause_menu)
	add_child(_menu_button)
	_cameras.attach(_dock, _show_toast)
	($HudColumn as VBoxContainer).add_child(_assistance)
	_cards.build(self, _dock, is_overlay)
	_overlay_hud.hide()
	_overlay_hud.leave_requested.connect(func() -> void: overlay_requested.emit(false))
	_overlay_hud.zoom_requested.connect(overlay_zoom_requested.emit)
	_overlay_hud.pause_requested.connect(_toggle_pause)
	add_child(_menu)
	_menu.resumed.connect(_on_menu_resumed)
	_menu.main_menu_requested.connect(_on_menu_main_menu)
	_menu.quit_without_saving.connect(_on_abort_requested)
	_menu.app_quit_requested.connect(app_quit_requested.emit)
	_menu.settings_requested.connect(_open_settings)
	_menu.connection_requested.connect(_open_connection)
	add_child(_moment_card)
	_moment_card.shown.connect(func(_text: String) -> void: _cards.play_chime())
	add_child(_overlay_hud)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not visible or key == null or not key.pressed or key.echo:
		return
	if is_overlay():
		# The overlay is too small for dialogs; it only goes back or changes its size.
		if key.keycode in [KEY_O, KEY_ESCAPE]:
			overlay_requested.emit(false)
		elif key.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			overlay_zoom_requested.emit(1)
		elif key.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			overlay_zoom_requested.emit(-1)
		elif key.keycode in [KEY_P, KEY_SPACE]:
			_toggle_pause()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if RideCameraControls.is_key(key):
		_cameras.press(key)
	elif key.keycode == KEY_A and not _finished:
		# The key A calls the panel of the ride's actions up, and puts it away (22.12, п. 10).
		_dock.toggle()
	elif not _dock.folded and key.keycode == KEY_ESCAPE:
		# Esc puts the panel away first; the pause and its menu come with the next Esc, as the
		# rider expects them (22.12, п. 10).
		_dock.close()
	elif key.keycode in [KEY_UP, KEY_DOWN] and not _world.is_free_camera():
		# Virtual gears (R9); with a cassette the rider shifts on the bike.
		_orqwa.shift(1 if key.keycode == KEY_UP else -1)
	elif key.keycode == KEY_O and not _finished:
		overlay_requested.emit(true)
	elif key.keycode in [KEY_P, KEY_SPACE] and not _finished:
		_pause_menu()
	elif key.keycode == KEY_ESCAPE and not _finished:
		# Esc in a ride opens the menu of the pause, in full screen as well (22.12, раздел Г).
		# The size of the screen is F11's business, not the first Esc's.
		_pause_menu()
	elif key.keycode == KEY_S and not _finished:
		_open_settings()
	elif key.keycode in [KEY_H, KEY_E]:
		_step_difficulty(1 if key.keycode == KEY_H else -1)
	elif key.keycode in [KEY_I, KEY_L]:
		_step_intensity(1 if key.keycode == KEY_I else -1)
	elif key.keycode == KEY_N:
		_skip_step()
	elif _simulating and key.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
		_pace.step(1, _show_toast)
	elif _simulating and key.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
		_pace.step(-1, _show_toast)
	elif MUSIC_KEYS.has(key.keycode):
		_control_music(MUSIC_KEYS[key.keycode])
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _orqwa != null:
		_cards.show_group(_orqwa.group_status())
		_sound.update(_orqwa, visible and not _finished)
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.hide()
	if not visible or _finished:
		_assistance.hide()
		return
	_jumps.update()
	# The frame budget watches the road behind the panels: the video and the workout's
	# backdrop stand for the same, as the moved-out block asks.
	(
		_pace
		. watch(
			delta,
			_simulating,
			_orqwa.riding_along_video() or _charts.backdrop.visible,
			_show_toast,
		)
	)
	var state: Dictionary = _orqwa.ride_state()
	_show_assistance(state)
	if state.is_empty():
		return
	_position_m = state.get("position_m", _position_m)
	var peers: Array = state.get("peers", [])
	_group_riders.show_riders(peers, _imperial)
	_minimap.set_group_riders(peers)
	_profile.set_group_riders(peers)
	if is_overlay():
		_overlay_hud.show_state(state)
	_show_gear(state["gear"])
	var metrics: Dictionary = state["metrics"]
	var details: Dictionary = state.get("metric_details", {})
	_hud.show_values(metrics, state["watts_per_kg"], state["power_zone"], details)
	var zones: Dictionary = state["metric_zones"]
	_hud.show_zones(zones)
	# The top row shows on a course, where the way gone and the way left are known (раздел В).
	# Coming and going, it changes what the left block draws: the four figures are not shown
	# twice (запись Claude 26.12, 19:10, п. 2).
	var on_course: bool = state.has("x")
	if _top_line.visible != on_course:
		_top_line.visible = on_course
		_apply_hud_layout()
	if _top_line.visible:
		var remaining_m: float = state.get("remaining_m", 0.0)
		_top_line.show_values(metrics, _position_m, remaining_m)
	_charts.chart.heart_rate_target = _workout_panel.show_state(
		state["workout"], state["heart_rate"]
	)
	if _charts.tick(delta):
		_charts.plan_chart.progress_s = RideCharts.elapsed_of(state)
		var chart: Dictionary = _orqwa.ride_chart(600)
		var power: PackedVector2Array = chart["power"]
		var heart_rate: PackedVector2Array = chart["heart_rate"]
		var cadence: PackedVector2Array = chart["cadence"]
		_charts.chart.set_series(PackedVector2Array(), power, heart_rate, cadence)
		_charts.show_legend(heart_rate, cadence)
	if not state.has("x"):
		return
	var grade: float = state["grade"]
	var elevation: float = state["elevation_m"]
	var distance_m: float = state["position_m"]
	var x_m: float = state["x"]
	var y_m: float = state["y"]
	var heading: float = state["heading"]
	var high: float = elevation / (METERS_PER_FOOT if _imperial else 1.0)
	var signed: String = ("+%s" if grade >= 0.0 else "-%s") % RideUnits.number(absf(grade), 1)
	_profile_info.text = "%d %s  ·  %s %%" % [roundi(high), RideUnits.elevation(_imperial), signed]
	_map_grade.text = "%s %%" % signed
	_minimap.set_rider(Vector2(x_m, y_m), heading)
	_show_wind(state, heading, delta)
	_climb_panel.show_climb(state["climb"])
	_segment_panel.show_segment(state["segment"])
	_ghost.show_ghost(state["ghost"], _minimap, _profile)
	_profile.set_rider_distance(distance_m)


## The wind rose under the block of power, and the word of a forecast that never came
## (VETER-I-SINHRONIZACIYA.md, 24.12): shown with the rider's «Show» and the switch «по
## прогнозу»; the route's heading turns the rose, as it turns the map.
## The wind rose of this frame: the state's wind turns it, the rider's «Show» keeps it, and a
## forecast that failed is told once (VETER-I-SINHRONIZACIYA.md, 24.12).
func _show_wind(state: Dictionary, heading: float, dt: float) -> void:
	if _wind_rose.follow(state, heading, dt, WindRose.allowed(_orqwa)):
		_show_toast(tr("Forecast not received, riding without wind"))


## Active assistance follows the metrics HUD in the main 3D course view (R210).
func _show_assistance(state: Dictionary) -> void:
	var show_effects: bool = (
		visible
		and not _finished
		and not is_overlay()
		and not state.get("paused", false)
		and state.has("x")
		and not _orqwa.riding_along_video()
	)
	var feedback: Dictionary = state.get("assistance", {}) if show_effects else {}
	_assistance.show_feedback(feedback)
	# Narrow windows leave little room between the HUD and the requests over the ride.
	var effects: Rect2 = _assistance.get_global_rect()
	for card: Control in _cards.cards():
		if not card.visible:
			continue
		var left: float = (size.x - card.size.x) * 0.5
		var bounds: Rect2 = card.get_global_rect()
		bounds.position.x = global_position.x + left
		if _assistance.visible and bounds.intersects(effects):
			left = effects.end.x - global_position.x + 12.0
		card.position.x = minf(left, size.x - card.size.x - 24.0)


func is_overlay() -> bool:
	return _overlay_hud.visible


func set_overlay(on: bool) -> void:
	if on == is_overlay():
		return
	if on:
		_moment_card.clear()
		# The overlay is too small for dialogs; the menu is a window of its own, so it is asked
		# to step aside. The ride keeps the state it was paused in.
		_menu.dismiss()
		_overlay_hud.begin(_orqwa.hud_layout(not _workout.is_empty()), _imperial, _workout)
		_hidden_by_overlay.clear()
		for child: Node in get_children():
			var control: Control = child as Control
			if control != null and control != _overlay_hud and control.visible:
				control.hide()
				_hidden_by_overlay.append(control)
		_overlay_hud.show()
	else:
		_overlay_hud.hide()
		for control: Control in _hidden_by_overlay:
			control.show()
		_hidden_by_overlay.clear()
	_dock.frozen = on
	_menu_button.frozen = on
	_show_assistance(_orqwa.ride_state())


## The size the overlay's content needs, in interface units.
func overlay_content_size() -> Vector2:
	return _overlay_hud.content_size()


## The outline of the overlay's content in window pixels.
func overlay_outline() -> PackedVector2Array:
	return _overlay_hud.clickable_outline()


func _show_gear(gear: Variant) -> void:
	if gear == null:
		return
	var info: Dictionary = gear
	var number: int = info["number"]
	var of: int = info["of"]
	if _gear != 0 and number != _gear:
		_show_toast(tr("Gear %d of %d") % [number, of])
	_gear = number


func _open_settings() -> void:
	_options["camera"] = _world.camera()
	_options["camera_angle"] = _world.camera_angle()
	var world: bool = not _orqwa.riding_along_video()
	_settings_dialog.edit(_options, _orqwa.hud_layout(not _workout.is_empty()), _imperial, world)


## The settings the ride's menu asked for are closed: the menu comes back over the paused ride
## (22.12, раздел Г: «после закрытия настроек возвращаться в это меню»). The panel's cell opens
## them over a running ride, and that way leaves the ride running (R342).
func _on_settings_closed() -> void:
	if not _settings_dialog.visible and _menu.takes_settings_back() and not _finished:
		_dock.show_dim(true)
		_menu.open()


## The devices, in the settings' own window: the ride's menu asks, and the rider's trainer and
## sensors are paired without leaving the ride (R346). The workouts are the start page's, so
## that sheet stays out of the window here.
func _open_connection() -> void:
	if _connection_window == null:
		_connection_window = SettingsWindow.new()
		add_child(_connection_window)
		_connection_window.bind(_orqwa)
		_connection_window.show_workouts(false)
	_connection_window.open(SettingsWindow.Sheet.CONNECTION)


func _on_options_changed(options: Dictionary) -> void:
	for key: String in ["workout", "on_course"]:
		if _options.has(key):
			options[key] = _options[key]
	_options = options
	_world.apply_options(options)
	# The wind's switch can also be flipped in the ride's settings: it takes effect at once
	# (VETER-I-SINHRONIZACIYA.md, 1).
	var wind_forecast: bool = options.get("wind_forecast", true)
	if _orqwa.has_method("set_wind_choice"):
		_orqwa.call("set_wind_choice", wind_forecast)
	var difficulty: float = options["difficulty"]
	var flat_descents: bool = options["flat_descents"]
	_orqwa.adjust_ride(difficulty, flat_descents)
	# The corner's word and its number: which of the two efforts its steps move (22.12, п. 7).
	_sync_effort()
	var video_sound: bool = options.get("video_sound", true)
	_orqwa.set_video_sound(video_sound)
	_apply_sound_options(options)


func _apply_sound_options(options: Dictionary) -> void:
	var wind: float = options.get("wind_volume", 50.0)
	var bike: float = options.get("bike_volume", 50.0)
	var weather: String = options.get("weather", "Clear")
	_orqwa.set_ambient_sound(wind, bike, weather)


## A changed workout reaches the trainer at once; the ride keeps the name it started with.
func _on_workout_changed(workout: Dictionary) -> void:
	if _orqwa.group_status().get("workout_shared", false):
		return
	workout["name"] = _workout.get("name", "")
	_workout = workout
	_options["workout"] = workout
	_orqwa.change_workout(workout)
	_workout_panel.show_workout(workout)
	# A plan turned on, off, or to another shape: the corner says again which effort it moves.
	_sync_effort()
	var ftp: float = _orqwa.profile().get("ftp_w", 200.0)
	_charts.show_plan(_workout, ftp)


func _on_hud_changed(layout: PackedStringArray) -> void:
	var saved: PackedStringArray = _orqwa.set_hud_layout(layout, not _workout.is_empty())
	if not saved.is_empty():
		_apply_hud_layout()


## The rider changed their profile in the ride settings (R98): it is saved, the core's ride
## follows the weight, drivetrain and FTP, and the screen the rest. A heart-rate zone held
## follows the new zones; a structured workout's chart, the new FTP.
func _on_profile_changed(profile: Dictionary) -> void:
	var before: Dictionary = _orqwa.profile()
	var id: String = before.get("id", "")
	if _orqwa.save_profile(id, profile).is_empty():
		return
	var language: String = profile.get("language", "")
	ProfileTab.apply_language(language)
	var units: String = profile.get("units", "metric")
	_set_imperial(units == "imperial")
	_apply_hud_layout()
	if profile.get("map_style") != before.get("map_style"):
		_minimap.set_map(_orqwa.minimap_mesh())
	_profile.gradient_colours = profile.get("gradient_colours", false)
	var max_heart_rate: float = profile.get("max_heart_rate_bpm", 185.0)
	_charts.chart.heart_rate_range = Vector2(max_heart_rate * 0.5, max_heart_rate)
	var ftp: float = profile.get("ftp_w", 200.0)
	var plans: Array = _orqwa.workouts()
	_settings_dialog.configure_workout(_orqwa.heart_rate_zones(), ftp, plans)
	if _workout.get("kind", "") == "zone":
		_orqwa.change_workout(_workout)
	elif _orqwa.group_status().get("workout_shared", false):
		_workout["plan"] = _orqwa.group_workout()
	elif _workout.get("kind", "") == "plan":
		for plan: Dictionary in plans:
			if plan["id"] == _workout.get("id", ""):
				_workout["plan"] = plan
	_charts.show_plan(_workout, ftp)


func _on_finish_requested() -> void:
	if _finished or _continuation_dialog.visible:
		return
	_settings_dialog.dismiss()
	_menu.dismiss()
	_orqwa.set_paused(true)
	if _orqwa.can_save_continuation():
		overlay_requested.emit(false)
		_show_paused(true)
		UiScale.popup(_continuation_dialog, Vector2i(600, 150))
		return
	_finish_ride()


func _on_abort_requested() -> void:
	# The ride is dropped, not saved: "Main menu" asked to go home, and going home is what this
	# does too, so the flag goes with the ride.
	_leaving = false
	_orqwa.set_paused(true)
	_orqwa.abort_ride()
	stop_presentation()
	closed.emit()


## On a course the right column holds the map, profile, climb and riders: the workout follows
## the metrics (R236). Without a course it leads that column, leaving the metrics room (R253).
func _place_workout_panel(on_its_own: bool) -> void:
	var column: VBoxContainer = %RightColumn if on_its_own else $HudColumn
	if _workout_panel.get_parent() != column:
		_workout_panel.reparent(column, false)
	column.move_child(_workout_panel, 0 if on_its_own else 1)


## Metric or imperial figures everywhere on the ride's screen.
func _set_imperial(imperial: bool) -> void:
	_imperial = imperial
	_hud.imperial = imperial
	_climb_panel.imperial = imperial
	_segment_panel.imperial = imperial
	_top_line.imperial = imperial


## The left block for the layout the rider chose, without the figures the row at the top centre
## shows on a course (запись Claude 26.12, 19:10, п. 2: «когда верхняя строка видна, левый блок
## не рисует скорость, дистанцию, набор и время»; сохранённый набор в профиле не менять).
func _apply_hud_layout() -> void:
	_hud.show_layout(_orqwa.hud_layout(not _workout.is_empty()), _top_line.visible)


func _request_navigation_layout() -> void:
	if _layout_pending:
		return
	_layout_pending = true
	_fit_navigation.call_deferred()


func _fit_navigation() -> void:
	_layout_pending = false
	var hud_column: VBoxContainer = $HudColumn
	var hud_reserved: float = (
		hud_column.get_combined_minimum_size().y - _hud.get_combined_minimum_size().y
	)
	_hud.fit_height(maxf(size.y - 110.0 - hud_reserved, 160.0))
	hud_column.size.x = maxf(260.0, hud_column.get_combined_minimum_size().x)
	# The row of figures sits at the top centre, clear of the blocks at the edges, and the
	# chart's panel begins under it (раздел В: «сверху по центру в одну строку», «центр свободен»).
	var top: Vector2 = _top_line.get_combined_minimum_size()
	_top_line.size = Vector2(minf(top.x, size.x - 24.0), top.y)
	_top_line.position = Vector2((size.x - _top_line.size.x) / 2.0, 16.0)
	_charts.panel.offset_top = (
		24.0 if not _top_line.visible else _top_line.position.y + top.y + 12.0
	)
	_charts.panel.offset_left = hud_column.position.x + hud_column.size.x + 24.0
	_charts.panel.offset_right = -($RightColumnScroll as Control).size.x - 48.0
	var column: VBoxContainer = %RightColumn
	var map: Control = _minimap.get_parent()
	var profile_height: float = 58.0 if size.y >= 720.0 else 36.0
	_profile.custom_minimum_size.y = profile_height
	var reserved: float = 0.0
	var count: int = 0
	for panel: Control in column.get_children():
		if not panel.visible:
			continue
		count += 1
		if panel != map:
			reserved += panel.get_combined_minimum_size().y
	reserved += maxf(count - 1, 0) * 8.0
	# Clear of the credits, and of the frame rate and memory (R323) above them.
	var column_bottom: float = maxf(48.0, PerformanceMeter.reach(_performance))
	($RightColumnScroll as Control).offset_bottom = -column_bottom
	var available: float = size.y - 24.0 - column_bottom - reserved
	# Only visible panels need room below the map, so solo rides keep the larger view.
	map.custom_minimum_size.y = clampf(available, 64.0, 300.0)


## Tells of a moment of the ride (R124) in the rider's voice; not at all with the voice off.
func _on_moment(moment: Dictionary) -> void:
	var voice: String = _orqwa.profile().get("voice", "casual")
	if moment.get("kind", "") == "segment_ahead":
		_tell_segment_ahead(moment, voice)
		return
	var line: String = "" if voice == "off" else MomentLines.line(moment, voice, _imperial)
	_tell(MomentLines.figure(moment, _imperial), line)


## A heads-up of a segment in its colour, with the chime but nothing to celebrate yet (R305):
## its distance counts down while the card shows, and the card goes once the rider is there.
func _tell_segment_ahead(moment: Dictionary, voice: String) -> void:
	if voice == "off":
		return
	var told: float = moment["distance_m"]
	# Where the rider is now: the frame's position may still be the last ride's.
	var at: float = _orqwa.ride_state().get("position_m", _position_m)
	var start_m: float = at + told
	_position_m = at
	var left: Callable = func() -> float: return start_m - _position_m
	var live: Callable = MomentLines.countdown(moment, voice, _imperial, left)
	var first: PackedStringArray = live.call()
	if first.size() == 2:
		_tell(first[0], first[1], UiTheme.SEGMENT_COLOR, "", true, live)


## On a card in `accent`, or as `bar` (else `line`) in the overlay's: a moment, connection
## (R249) or `heads_up` of what is coming, counting down by `live` (see `MomentCard.tell`).
func _tell(
	figure: String,
	line: String,
	accent := UiTheme.ACCENT,
	bar := "",
	heads_up := false,
	live := Callable()
) -> void:
	if visible and not _finished and not line.is_empty() and is_overlay():
		_overlay_hud.tell(line if bar.is_empty() else bar)
		_cards.play_chime()
	elif visible and not _finished:
		_moment_card.tell(figure, line, accent, heads_up, live)


func _on_control_requested(control: String) -> void:
	if not visible:
		return
	if not is_overlay() and _cameras.handle_control(control):
		return
	if control == "overlay":
		if not _finished:
			overlay_requested.emit(not is_overlay())
	elif control == "pause":
		# The remote's pause waits with the ride where it is: the pad rides over the overlay,
		# which has no room for the menu.
		_toggle_pause()
	elif control in ["difficulty_up", "difficulty_down"]:
		_step_difficulty(1 if control == "difficulty_up" else -1)
	elif control in ["intensity_up", "intensity_down"]:
		_step_intensity(1 if control == "intensity_up" else -1)
	elif control == "skip_step":
		_skip_step()
	elif control == "finish_ride":
		# As the ride settings' Finish & save: saved, then the summary.
		if not _finished:
			_on_finish_requested()
	else:
		for music: Array in MUSIC_KEYS.values():
			if music[0] == control:
				_control_music(music)


## Makes the trainer difficulty a step harder or easier (#139, H / E), as the ride settings
## would.
func _step_difficulty(step: int) -> void:
	if _finished:
		return
	# In a step of the plan that asks the power straight (ERG), the grade on the trainer has no
	# part to play: the corner's steps reach for the plan's power there, as the keyboard's I and
	# L have always done, and the corner's word says which of the two it moves (22.12, п. 7).
	if _plan_asks_power():
		_step_intensity(step)
		return
	var difficulty: float = _orqwa.step_difficulty(step)
	if difficulty < 0.0:
		return
	_options["difficulty"] = difficulty
	_dock.show_level(difficulty)
	_dock.show_edges(
		difficulty <= RideEffortSteps.SCALE_FLOOR, difficulty >= RideEffortSteps.SCALE_CEIL
	)
	_show_toast(tr("Trainer difficulty: %d %%") % roundi(difficulty))


## Makes the workout's powers a step harder or easier (#139, I / L); other rides keep theirs.
func _step_intensity(step: int) -> void:
	if _finished:
		return
	var intensity: float = _orqwa.step_intensity(step)
	if intensity >= 0.0:
		if _plan_asks_power():
			_dock.show_level(intensity)
		_show_toast(tr("Workout intensity: %d %%") % roundi(intensity))


## Whether the plan asks the power straight (ERG): the core steps its powers, and answers with
## nothing for a plan whose powers stand as they are (a heart-rate hold, an FTP test) - there the
## grade on the trainer is what the rider rides on, and the corner's steps keep it (22.12, п. 7).
func _plan_asks_power() -> bool:
	return not _workout.is_empty() and _orqwa.step_intensity(0) >= 0.0


## The corner says, in its word and its number, which effort its two steps move - the grade on
## the trainer, or the plan's power (22.12, п. 7). The readings go through words of their own
## type: the project names a Variant touched in place an error, and that answer takes the load.
func _sync_effort() -> void:
	var power: bool = _plan_asks_power()
	_dock.show_effort(power)
	if power:
		var state: Dictionary = _orqwa.ride_state()
		var plan: Dictionary = state.get("workout", {})
		var intensity: float = plan.get("intensity_pct", 100.0)
		_dock.show_edges(false, false)
		_dock.show_level(intensity)
		return
	var difficulty: float = _options.get("difficulty", 100.0)
	_dock.show_level(difficulty)
	_dock.show_edges(
		difficulty <= RideEffortSteps.SCALE_FLOOR, difficulty >= RideEffortSteps.SCALE_CEIL
	)


## On with the next step of a structured workout (#139, N).
func _skip_step() -> void:
	if _orqwa.skip_step():
		_show_toast(tr("Workout: next step"))


## Plays, pauses or skips the music: `music` is a command and its message, as in MUSIC_KEYS.
func _control_music(music: Array) -> void:
	var command: String = music[0]
	var message: String = music[1]
	_orqwa.control_music(command)
	_show_toast(tr(message))


func _toggle_pause() -> void:
	if _finished or _continuation_dialog.visible:
		return
	_show_paused(_jumps.take_pause() or _orqwa.set_paused(not _orqwa.is_paused()))


## Esc, P, Space or the bar's button: the pause and the menu are one action. The ride is paused
## by the core, which waits with the clock, the samples, the video and the road and frees the
## trainer of its resistance, so nothing of the bike is set here; the menu then holds the ways
## on, and the same key or button closes it and goes on with the ride.
func _pause_menu() -> void:
	if _finished or _continuation_dialog.visible:
		return
	if _menu.visible:
		_on_menu_resumed()
		return
	# The panel of actions keeps out of the menu: nothing of it stands under the card (24.12,
	# запись Claude 15:15, п. 8).
	_dock.close()
	overlay_requested.emit(false)
	_toggle_pause()
	if not _finished and _orqwa.is_paused():
		_dock.show_dim(true)
		_menu.open()


## The menu is closed, by its "Resume", by Esc, P, Enter, Space, or by the bar's button: the
## ride goes on. A dialog can report closing twice (Enter presses what has the focus, which the
## dialog also answers itself), so this follows the ride's state, not the menu's: a ride that is
## no longer paused is left alone.
func _on_menu_resumed() -> void:
	_dock.show_dim(false)
	_menu.dismiss()
	if not _finished and _orqwa.is_paused():
		_toggle_pause()


## "Main menu": the ride is finished and saved, as "Finish ride" does, and the start page comes
## back with the summary over it (R113). A rider leaving for the menu means a ride that is over
## and belongs in History, so this path saves; losing the ride is the separate, confirmed
## "Quit without saving", and a ride that recorded nothing goes home all the same.
func _on_menu_main_menu() -> void:
	_leaving = true
	_on_finish_requested()


## Takes the rider to the start page once the ride is over, when "Main menu" asked for it: the
## core emits `ride_saved` as it saves, so this runs from `_on_ride_saved`, and from
## `_finish_ride` when there was nothing to save.
func _go_home() -> void:
	if not _leaving:
		return
	_leaving = false
	closed.emit()


func _show_paused(paused: bool) -> void:
	_pause_banner.visible = paused
	_dock.show_paused(paused)
	_overlay_hud.show_paused(paused)


func _show_toast(message: String) -> void:
	_toast_label.text = message
	if not is_overlay():
		_toast.show()
	_toast_left = TOAST_SECONDS


## Devices are called by their own names; the phone remote by the core's, translated.
func _on_device_connected(device_name: String) -> void:
	_show_toast(tr("%s connected") % tr(device_name))


func _on_device_disconnected(device_name: String) -> void:
	_show_toast(tr("%s disconnected. Reconnecting…") % tr(device_name))


func _on_remembered_missing(names: PackedStringArray) -> void:
	if visible:
		_show_toast(tr("%s not found") % ", ".join(names))


func _on_ride_finished() -> void:
	overlay_requested.emit(false)
	_finish_ride()


## Close activity controls when finishing or returning the saved group to its lobby.
func stop_presentation() -> void:
	_finished = true
	_pause_banner.hide()
	_dock.show_dim(false)
	_menu.dismiss()
	_settings_dialog.dismiss()
	_continuation_dialog.hide()
	_cards.window.hide()
	_assistance.show_feedback({})
	_moment_card.clear()
	_dock.show_pause(false)
	_dock.show_settings(false)


func _finish_ride(remember: bool = false) -> void:
	stop_presentation()
	# The ride is over: the corner's effort and camera have nothing left to ask (R346).
	_dock.frozen = true
	_menu_button.frozen = true
	if remember:
		_orqwa.finish_ride_remembering()
	else:
		_orqwa.finish_ride()
	if not _saved:
		# Nothing to save (e.g. the trainer never connected): offer the way back.
		_show_toast(tr("Nothing recorded."))
		_dock.show_back(true)
	_go_home()


func _on_ride_saved(path: String) -> void:
	stop_presentation()
	_saved = true
	summary_requested.emit(path)
	_go_home()


func _on_failed(message: String) -> void:
	if visible:
		if not _finished and _orqwa.world_blocks_resume():
			_show_paused(true)
		_show_toast(message)
