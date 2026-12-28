class_name StartPage
extends Control
## The start page (R38): tabs for Courses, Workouts (R58), Group Rides, History and Analysis (R61),
## and the cog at the top right, which opens the settings window of four sheets (R83, R345). The
## rider's page and the devices' page are that window's Rider and Connection sheets now: one place
## sets a rider up and pairs a trainer, before a ride and during it. The ride view is separate;
## riding starts from a course's detail page or the Workouts tab.

## A ride has started with `options` (`RideOptions.options()`); a workout's also carry
## `workout` (`WorkoutsTab.workout()`) and `on_course`.
signal ride_started(options: Dictionary)
## The rider wants to leave the app from the header: the root screen shuts it down, cancelling
## any world build that is on its way.
signal quit_requested

enum Tab { HOME, COURSES, WORKOUTS, GROUP_RIDES, HISTORY, ANALYSIS, PROFILE, DEVICES }
# The home opens the page list (R347): the week, the rider, what is planned, the courses kept.
# The last two values name pages that stopped being tabs (R345); the numbers of the rest are the
# ones the header's tabs have always had, one place along.

## Where the wordmark's letters sit in its drawing (its viewBox): their baseline is this share
## of its height above the bottom, the middle of their capitals this share above the baseline.
const WORDMARK_DESCENT: float = 21.0 / 141.0
const WORDMARK_CAP_MIDDLE: float = 50.0 / 141.0
## The widest a page's content is, with equal margins at both sides (MENYU.md, этап 4, п. 3).
const MAX_CONTENT_WIDTH: float = 1440.0

var _orqwa: OrqwaApp
var _world: RideWorld
var _preparation_revision: int = 0
## The darkening over the page while a window stands on it (MENYU.md, этап 1, п. 4).
var _dim: ColorRect = ColorRect.new()
var _tabs: TabContainer = TabContainer.new()
## The tabs' captions, in the header beside the logo so the two share one row.
var _tab_bar: TabBar = TabBar.new()
## The pages' own room: no wider than MAX_CONTENT_WIDTH and centered (MENYU.md, этап 4, п. 3).
var _pages: MarginContainer = MarginContainer.new()
## The home: the week's figures, the rider's, the plan, the courses (R347).
var _home_page: Control = Control.new()
var _home: HomeTab = HomeTab.new()
var _courses_page: Control = Control.new()
var _courses: CoursesTab = CoursesTab.new()
var _world_detail: WorldDetail = WorldDetail.new()
var _detail: CourseDetail = CourseDetail.new()
var _in_world: bool = false
var _workouts: WorkoutsTab = WorkoutsTab.new()
var _history: HistoryScreen = (
	(preload("res://scenes/history_screen.tscn") as PackedScene).instantiate() as HistoryScreen
)
var _analysis: AnalysisTab = AnalysisTab.new()
var _profile: ProfileTab = ProfileTab.new()
var _devices: DevicesTab = DevicesTab.new()
var _group: GroupRidesTab = GroupRidesTab.new()
var _group_page: ScrollContainer = ScrollContainer.new()
## The settings in their four sheets (R345), behind [member _settings_button].
var _settings: SettingsWindow = SettingsWindow.new()
var _settings_button: Button = Button.new()
## The header's way to the devices' sheet (R345): a trainer has to be paired before the first
## ride, so it stands beside the settings, not buried in them.
var _connection_button: Button = Button.new()
## The cross in the header, left of the cog: quits the app from any tab (R344).
var _exit_button: Button = Button.new()
## The options and ghost of the ride waiting for its world.
var _pending_ride: Array = []
## The workout waiting for its course's world, and whether it has one.
var _pending_workout: Dictionary = {}
var _workout_on_course: bool = false


func bind(orqwa: OrqwaApp, world: RideWorld) -> void:
	_orqwa = orqwa
	_world = world
	_courses.bind(orqwa)
	_detail.bind(orqwa)
	_world_detail.bind(orqwa)
	_workouts.bind(orqwa)
	# The workouts page stands on the start page's field: its top words go white.
	# The settings' sheet of the same page keeps them dark (24.12, п. 2).
	_workouts.set_on_page(true)
	_home.bind(orqwa)
	_history.bind(orqwa)
	_analysis.bind(orqwa)
	_profile.bind(orqwa)
	_group.bind(orqwa)
	_orqwa.group_started.connect(_group_started, CONNECT_DEFERRED)
	# The devices' point in the header follows what is connected (MENYU.md, этап 4, п. 1).
	_orqwa.device_connected.connect(func(_device_name: String) -> void: _show_devices_dot())
	_orqwa.device_disconnected.connect(func(_device_name: String) -> void: _show_devices_dot())
	_orqwa.device_failed.connect(
		func(_device_name: String, _reason: String) -> void: _show_devices_dot()
	)
	_orqwa.failed.connect(func(_message: String) -> void: _cancel_preparation())
	_settings.bind(orqwa)
	_settings.riders_changed.connect(_refresh_courses)
	# The Home page fills its cards from the app's own records, and nothing asked it to before
	# a ride: the app opened with an empty Home (MENYU.md, этап 0, п. 1).
	_home.refresh()


## Back from a ride: records, history, courses and the rider's profile (R98) may have changed.
func refresh() -> void:
	_show_devices_dot()
	_home.refresh()
	_refresh_courses()
	_workouts.refresh()
	_detail.refresh_records()
	if _tabs.current_tab == Tab.HISTORY:
		_history.open()
	elif _tabs.current_tab == Tab.ANALYSIS:
		_analysis.refresh()


## A page the home's card asks for, by the name it gives (R347).
func _show_page(page: StringName) -> void:
	if page == &"courses":
		_tabs.current_tab = Tab.COURSES
	elif page == &"workouts":
		_tabs.current_tab = Tab.WORKOUTS
	elif page == &"group":
		_tabs.current_tab = Tab.GROUP_RIDES
	elif page == &"history":
		_tabs.current_tab = Tab.HISTORY
	elif page == &"analysis":
		_tabs.current_tab = Tab.ANALYSIS


## A route's card on the home opens the route's page, or the world's for a world's card
## (R347; ZADANIE.md, раздел Н, п. 5): the card opens what it draws.
func _open_home_card(card: Dictionary) -> void:
	if card.has("routes"):
		var path: String = card["path"]
		_open_world(card, _orqwa.world_preview(path))
	else:
		_open_course(card)


## The big card's Ride: the route opens and the ride starts by itself as soon as it is loaded.
## Without a trainer the devices' window stands over the home, and the rider comes back to it
## (ZADANIE.md, раздел Н: «Поехали» → сразу заезд).
func _ride_from_home(course: Dictionary) -> void:
	if not _pending_ride.is_empty() or not _pending_workout.is_empty():
		return
	if _group_active():
		_tabs.current_tab = Tab.GROUP_RIDES
		return
	if not _settings.connect_selected():
		_settings.open(SettingsWindow.Sheet.CONNECTION)
		return
	_open_course(course)
	var in_progress: bool = course.get("in_progress", false)
	_detail.ride_at_once(in_progress)


## The point before "Devices": green while a device is connected, grey for none (MENYU.md,
## этап 4, п. 1).
func _show_devices_dot() -> void:
	var connected: bool = false
	if _orqwa != null:
		for device: Dictionary in _orqwa.devices():
			if device.get("state", "") == "connected":
				connected = true
				break
	var ink: Color = UiTheme.SUCCESS if connected else UiTheme.PAGE_MUTED
	_connection_button.icon = UiIcons.texture("dot", 10, ink)


## Open the connected group again after an activity ends.
func show_group_lobby() -> void:
	_tabs.current_tab = Tab.GROUP_RIDES
	_group.refresh()


## The ride options of the course being ridden, e.g. to show them in the ride.
func ride_options() -> Dictionary:
	return _detail.ride_options()


func _ready() -> void:
	_pages.name = "Pages"
	_pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(%Rows as VBoxContainer).add_child(_pages)
	_pages.add_child(_tabs)
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tabs_visible = false
	# The rows are laid out after the page's own resize: the margins follow on the next pass.
	resized.connect(func() -> void: _fit_pages.call_deferred())
	_fit_pages.call_deferred()
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	(%Header as HBoxContainer).add_child(gap)
	_tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_bar.size_flags_vertical = Control.SIZE_SHRINK_END
	# The bar clips its tabs: a page added to the row - the home's name (R347) - must not ask the
	# header for more width than the window has. An unclipped bar demands the whole sum of its
	# tabs, and in a narrow window the header, the bar and the pages fall out of step with each
	# other: the same page measures a different room for the two riders of a group ride (R342).
	_tab_bar.clip_tabs = true
	(%Header as HBoxContainer).add_child(_tab_bar)
	# The header's three words at the right: Devices with its point, Settings, Exit
	# (MENYU.md, этап 4, п. 1).
	_connection_button.text = tr("Devices")
	_connection_button.tooltip_text = tr(
		"The trainer, the heart-rate strap, the sensors: pair them here"
	)
	_connection_button.focus_mode = Control.FOCUS_NONE
	_connection_button.size_flags_vertical = Control.SIZE_SHRINK_END
	# The header stands on the deeper band of the main screen: its word and mark are white
	# (24.12, запись Claude 17:35, п. 7).
	UiTheme.header_button(_connection_button)
	_connection_button.pressed.connect(
		func() -> void: _settings.open(SettingsWindow.Sheet.CONNECTION)
	)
	(%Header as HBoxContainer).add_child(_connection_button)
	_settings_button.text = tr("Settings")
	_settings_button.tooltip_text = tr("Settings")
	_settings_button.focus_mode = Control.FOCUS_NONE
	_settings_button.size_flags_vertical = Control.SIZE_SHRINK_END
	UiTheme.header_button(_settings_button)
	_settings_button.pressed.connect(_settings.open)
	(%Header as HBoxContainer).add_child(_settings_button)
	_exit_button.text = tr("Exit")
	_exit_button.tooltip_text = tr("Quit the application")
	_exit_button.focus_mode = Control.FOCUS_NONE
	_exit_button.size_flags_vertical = Control.SIZE_SHRINK_END
	UiTheme.header_button(_exit_button)
	_exit_button.pressed.connect(func() -> void: quit_requested.emit())
	(%Header as HBoxContainer).add_child(_exit_button)
	_show_devices_dot()
	add_child(_settings)
	# The home opens the pages (R347): a scrollable page of its own, in the window's face.
	_home_page.name = "Home"
	# The page is a plain page like the others; its own content scrolls, the way the app's pages
	# are made - `scrolling` builds the container and puts the content inside it.
	var home_scroll: ScrollContainer = UiTheme.scrolling(_home)
	home_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_home_page.add_child(home_scroll)
	_home.page_chosen.connect(_show_page)
	_home.course_chosen.connect(_open_home_card)
	_home.ride_requested.connect(_ride_from_home)
	# i18n-begin
	for page: Array in [
		[_home_page, "Home"],
		[_courses_page, "Courses"],
		[_workouts, "Workouts"],
		[_group_page, "Group Rides"],
		[_history, "History"],
		[_analysis, "Analysis"],
	]:
		# i18n-end
		var node: Control = page[0]
		var title: String = page[1]
		node.name = title
		_tabs.add_child(node)
		_tab_bar.add_tab(tr(title))
	# The main screen's field is the calm blue-grey of the day's palette (24.12, `TSVETA.md`).
	# The words standing on the field itself - the pages' headings - are white, and each page
	# asks that ink for its own captions (запись Claude 17:35, п. 7: PAGE_TEXT). The ink is not
	# laid on the pages' container: a theme there reaches into every card of the page, and the
	# cards are white with dark words (п. 6).
	# The riders' page and the devices' page are the window's sheets now (R345): kept as they
	# were, not shown; the devices' page is left unbound so one owner asks the core for a device.
	# In the tree and hidden, so the app's own checks and the screenshot tool reach them.
	_profile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_profile.hide()
	add_child(_profile)
	_devices.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_devices.hide()
	add_child(_devices)
	_courses.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_courses_page.add_child(_courses)
	_world_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_detail.hide()
	_courses_page.add_child(_world_detail)
	_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail.hide()
	_courses_page.add_child(_detail)
	_history.embedded = true
	_courses.course_opened.connect(_open_course)
	_courses.world_opened.connect(_open_world)
	_world_detail.route_opened.connect(_open_course.bind(true))
	_world_detail.back_requested.connect(_show_gallery)
	_world_detail.delete_requested.connect(_delete_world)
	_world_detail.key_changed.connect(_on_world_key_changed)
	_courses.world_imported.connect(_world_detail.ask_for_key)
	_detail.back_requested.connect(_back_from_course)
	_detail.ride_requested.connect(_on_ride_requested)
	_detail.profile_change_requested.connect(_open_profile)
	_detail.ready_to_ride.connect(_start_ride)
	_detail.course_changed.connect(_courses.refresh)
	_workouts.start_requested.connect(_on_workout_requested)
	_workouts.profile_change_requested.connect(_open_profile)
	_workouts.ready_to_start.connect(_start_workout)
	_group.devices_requested.connect(
		func() -> void: _settings.open(SettingsWindow.Sheet.CONNECTION)
	)
	_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.scroll_down_only(_group_page)
	_group_page.add_child(_group)
	_profile.profile_changed.connect(_refresh_courses)
	_tabs.tab_changed.connect(_on_tab_changed)
	_tab_bar.tab_changed.connect(func(tab: int) -> void: _tabs.current_tab = tab)
	# The course page sits over the gallery in its tab: a click on the Courses tab, already
	# the current one, brings the gallery back like the page's own button does (#188).
	_tab_bar.tab_clicked.connect(_on_tab_clicked)
	# Half the light behind a window that stands on the page (MENYU.md, этап 1, п. 4).
	_dim.color = Color(0, 0, 0, 0.5)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.z_index = 100
	_dim.visible = false
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The dim is shown while any window of the app stands over the page: the settings, a question,
## the course's dialog (MENYU.md, этап 1, п. 4).
func _process(_delta: float) -> void:
	var covered: bool = false
	for window: Window in get_tree().root.find_children("*", "Window", true, false):
		if window != get_window() and window.visible:
			covered = true
			break
	_dim.visible = covered


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_align_brand()


## The pages stay no wider than [constant MAX_CONTENT_WIDTH] and stand in the middle of the
## window, the margins at both sides equal; the header above keeps the whole width (MENYU.md,
## этап 4, п. 3).
func _fit_pages() -> void:
	var rows: Control = _pages.get_parent() as Control
	var inner: int = maxi(0, roundi((rows.size.x - MAX_CONTENT_WIDTH) / 2.0))
	_pages.add_theme_constant_override("margin_left", inner)
	_pages.add_theme_constant_override("margin_right", inner)


## The wordmark stands on the tabs' baseline and the mark centres on its capitals, so logo and
## tabs read as one line. Derived from the tab font, which only the app's theme sets.
func _align_brand() -> void:
	var font: Font = _tab_bar.get_theme_font("font")
	var baseline: float = (
		_tab_bar.get_theme_stylebox("tab_selected").get_margin(SIDE_BOTTOM)
		+ font.get_descent(_tab_bar.get_theme_font_size("font_size"))
	)
	var wordmark: TextureRect = %Wordmark
	var letters: float = wordmark.custom_minimum_size.x / wordmark.texture.get_width()
	letters *= wordmark.texture.get_height()
	# Drawn at the top of a taller rect (keep aspect), so the space below lifts the letters.
	wordmark.custom_minimum_size.y = letters + maxf(0, baseline - WORDMARK_DESCENT * letters)
	var logo: TextureRect = %Logo
	var mark: float = logo.custom_minimum_size.x / logo.texture.get_width()
	mark *= logo.texture.get_height()
	var cap_middle: float = baseline + WORDMARK_CAP_MIDDLE * letters
	logo.custom_minimum_size.y = mark + maxf(0, cap_middle - mark / 2)


func _on_tab_clicked(tab: int) -> void:
	# tab_changed runs before tab_clicked, so current_tab already names the clicked tab.
	if tab == Tab.COURSES and _tab_bar.get_previous_tab() == Tab.COURSES and not _courses.visible:
		_show_gallery()


func _open_course(course: Dictionary, from_world: bool = false) -> void:
	if _group_active():
		_tabs.current_tab = Tab.GROUP_RIDES
		return
	_cancel_preparation()
	_in_world = from_world
	# A course's page stands on the courses' page of the tabs (R347): turned to from the home, it
	# has to be brought out with its page, or it shows inside a hidden one - and a hidden control
	# lays nothing out, so its words keep the room they asked in when they were last seen.
	_tabs.current_tab = Tab.COURSES
	_courses.hide()
	_world_detail.hide()
	_detail.show()
	_detail.open(course)


## Back from a route or world, as its back button goes (the remote's Back, Escape);
## false where there is nothing to go back from.
func go_back() -> bool:
	if _detail.visible:
		_back_from_course()
		return true
	if _world_detail.visible:
		_show_gallery()
		return true
	return false


func _open_world(card: Dictionary, cover: PackedByteArray) -> void:
	if _group_active():
		_tabs.current_tab = Tab.GROUP_RIDES
		return
	_cancel_preparation()
	_in_world = true
	# The world's page stands on the same page of the tabs, and is brought out the same way.
	_tabs.current_tab = Tab.COURSES
	_courses.hide()
	_detail.hide()
	_world_detail.show()
	_show_world_card(card, cover)
	_world_detail.focus_route()


func _show_world_card(card: Dictionary, cover: PackedByteArray) -> void:
	var units: String = _orqwa.profile().get("units", "metric")
	_world_detail.open(card, cover, units == "imperial")


func _refresh_courses() -> void:
	_courses.refresh()
	if _world_detail.visible:
		_refresh_world()


## A key entered or changed: the world's page shows its routes anew too, or a route opened from
## it would still say the world is locked.
func _on_world_key_changed() -> void:
	_refresh_courses()
	_world_detail.focus_route()


func _refresh_world() -> void:
	var card: Dictionary = _courses.world_card(_world_detail.selected_path())
	if card.is_empty():
		_show_gallery()
	else:
		var path: String = card["path"]
		_show_world_card(card, _orqwa.world_preview(path))


func _back_from_course() -> void:
	if not _in_world:
		_show_gallery()
		return
	_cancel_preparation()
	_detail.hide()
	_world_detail.show()
	_refresh_world()
	_world_detail.focus_route()


func _delete_world(path: String) -> void:
	if _orqwa.delete_course(path):
		_courses.refresh()
		_show_gallery()


func _show_gallery() -> void:
	_cancel_preparation()
	_in_world = false
	_detail.hide()
	_world_detail.hide()
	_courses.show()
	# The gallery of routes lives on the routes' page: coming back to it from a course, from the
	# 3D world, or after a course is deleted, the page is brought out, as opening a course brings
	# it out (R347, Н п. 5). Left on another tab, the gallery is a hidden page, and Godot lays
	# nothing out there - the chips and the filters of the list keep no room at all.
	_tabs.current_tab = Tab.COURSES


func _on_tab_changed(tab: int) -> void:
	# Pages switched in code, e.g. to Devices for a missing trainer, move the caption too.
	if _tab_bar.current_tab != tab:
		_tab_bar.current_tab = tab
	if tab == Tab.HISTORY:
		_history.open()
	elif tab == Tab.ANALYSIS:
		_analysis.refresh()
	elif tab == Tab.WORKOUTS:
		# Courses and riders change on the other tabs.
		_workouts.refresh()
	elif tab == Tab.HOME:
		# Coming back to Home, its week and its rides are as they are now (этап 0, п. 1).
		_home.refresh()


## Riding needs a trainer: without one, the window's Connection sheet says what to do (R41).
func _on_ride_requested(options: Dictionary, ghost: Dictionary) -> void:
	if not _pending_ride.is_empty() or not _pending_workout.is_empty():
		return
	if _group_active():
		_tabs.current_tab = Tab.GROUP_RIDES
		return
	_detail.show_status("")
	if not _settings.connect_selected():
		_detail.show_status(tr("No trainer connected. Pair one in the Connection settings."))
		_settings.open(SettingsWindow.Sheet.CONNECTION)
		return
	_pending_ride = [options, ghost]
	_detail.build()


func _on_workout_requested(workout: Dictionary, course_path: String) -> void:
	if not _pending_ride.is_empty() or not _pending_workout.is_empty():
		return
	if _group_active():
		_tabs.current_tab = Tab.GROUP_RIDES
		return
	if not _settings.connect_selected():
		_workouts.show_status(tr("No trainer connected. Pair one in the Connection settings."))
		_settings.open(SettingsWindow.Sheet.CONNECTION)
		return
	_pending_workout = workout
	_workout_on_course = not course_path.is_empty()
	_workouts.prepare()


func _start_workout() -> void:
	if _pending_workout.is_empty():
		return
	var workout: Dictionary = _pending_workout
	var revision: int = _preparation_revision
	if not await _wait_for_stopped_builds(revision):
		return
	# On a course, its world looks as last chosen on the course page.
	var options: Dictionary = _detail.ride_options()
	if _workout_on_course:
		var prepared: bool = await WorldPreparation.prepare(
			_world,
			_orqwa,
			options,
			_workouts.show_scene_progress,
			func() -> bool: return revision == _preparation_revision
		)
		if revision != _preparation_revision:
			return
		if not prepared:
			_workouts.finish_preparation()
			_cancel_preparation()
			return
	_pending_workout = {}
	_workouts.finish_preparation()
	var flat_descents: bool = options["flat_descents"]
	if _orqwa.start_workout(workout, _workout_on_course, flat_descents):
		options["workout"] = workout
		options["on_course"] = _workout_on_course
		options["overlay"] = _workouts.start_as_overlay()
		ride_started.emit(options)


## The bike, surface and position are the profile's (R342), and the course page's line above
## Ride points at them: the rider lands on the window's Rider sheet, where those figures live.
func _open_profile() -> void:
	_settings.open(SettingsWindow.Sheet.RIDER)


func _start_ride() -> void:
	if _pending_ride.is_empty():
		return
	var options: Dictionary = _pending_ride[0]
	var ghost: Dictionary = _pending_ride[1]
	var revision: int = _preparation_revision
	if not await _wait_for_stopped_builds(revision):
		return
	# The core knows whether a ride plays the video only once it has started.
	if not _detail.rides_along_video():
		var prepared: bool = await WorldPreparation.prepare(
			_world,
			_orqwa,
			options,
			_detail.show_scene_progress,
			func() -> bool: return revision == _preparation_revision
		)
		if revision != _preparation_revision:
			return
		_detail.finish_preparation()
		if not prepared:
			_cancel_preparation()
			return
	_pending_ride = []
	var difficulty: float = options["difficulty"]
	var flat_descents: bool = options["flat_descents"]
	# The wind's switch before the ride (VETER-I-SINHRONIZACIYA.md, 1): by default «по прогнозу».
	var wind_forecast: bool = options.get("wind_forecast", true)
	if _orqwa.has_method("set_wind_choice"):
		_orqwa.call("set_wind_choice", wind_forecast)
	var started: bool = (
		_orqwa.continue_ride(difficulty, flat_descents, ghost)
		if options.get("continue_course", false)
		else _orqwa.start_ride(difficulty, flat_descents, ghost)
	)
	if started:
		ride_started.emit(options)


func _wait_for_stopped_builds(revision: int) -> bool:
	while revision == _preparation_revision:
		if _orqwa.prepare_ride():
			return true
		await get_tree().process_frame
	return false


func _cancel_preparation() -> void:
	_preparation_revision += 1
	_detail.cancel_preparation()
	_workouts.cancel_preparation()
	_pending_ride = []
	_pending_workout = {}


func _group_active() -> bool:
	return _orqwa.group_status().get("phase", "idle") != "idle"


func _group_started(on_course: bool, workout: bool) -> void:
	var options: Dictionary = _detail.ride_options()
	# Group startup takes this value from the profile, even if no course page was opened.
	var difficulty: float = _orqwa.profile()["default_difficulty_pct"]
	options["difficulty"] = difficulty
	# And the sounds chosen in the settings (#619).
	var volumes: Dictionary = _orqwa.default_ride_volumes()
	options["wind_volume"] = volumes["wind"]
	options["bike_volume"] = volumes["bike"]
	options["on_course"] = on_course
	if workout:
		# The group's own plan: a friend's is the organizer's, not in their library (#537).
		var plan: Dictionary = _orqwa.group_workout()
		options["workout"] = {
			"kind": "plan",
			"id": _orqwa.group_status()["workout_id"],
			"name": plan.get("name", ""),
			"plan": plan,
		}
	ride_started.emit(options)
