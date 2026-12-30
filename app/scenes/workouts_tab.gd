class_name WorkoutsTab
extends ReflowGrid
## The Workouts tab (R58): a constant power or a heart rate to hold (R56), or a structured
## workout from the library (R21) with its steps shown, ridden on its own (the HUD only) or on
## a course in its 3D world → Start. A course's world is built once Start is pressed, as on the
## course page. Workout files are imported into the library here. With an account on a
## platform that holds the rider's plan, today's planned workouts are listed to choose (R81).

## Start was pressed for `workout` (`WorkoutOptions.workout()` with its `name`), on the course
## at `course_path` or on its own if empty.
signal start_requested(workout: Dictionary, course_path: String)
## The course data asked for with `prepare()` is ready; its scene must be prepared next.
signal ready_to_start
## The rider asked, from the line above Start, to change the bike, the surface or the position.
signal profile_change_requested
## The plan shown changed: its steps, its length, or the effort the rider set on its chart
## (R345). The settings window's Workouts sheet lists the steps, so it asks for this.
signal plan_changed

var _orqwa: OrqwaApp
var _options: WorkoutOptions = WorkoutOptions.new(true)
## The structured workout chosen: what it is about and its steps.
var _about: Label = Label.new()
var _plan_chart: WorkoutEffortChart = WorkoutEffortChart.new()
## The effort the rider dragged the plan's FTP line to: 1.0 asks what the plan says (R345).
var _effort: float = 1.0
var _import_dialog: FileDialog = FileDialog.new()
var _editor: WorkoutEditor = WorkoutEditor.new()
var _plan_buttons: HBoxContainer = HBoxContainer.new()
var _edit_button: Button = Button.new()
var _where: OptionButton = OptionButton.new()
## The course of each entry of `_where` after the first ("on its own").
var _course_paths: PackedStringArray = PackedStringArray()
var _overlay: CheckBox = CheckBox.new()
var _start_button: Button = Button.new()
## The bike, surface and position the workout will use, above Start (R343).
var _bike_line: BikeLine = BikeLine.new()
var _loading_bar: ProgressBar = ProgressBar.new()
var _log: PreparationLog = PreparationLog.new()
var _status: Label = Label.new()
## Waiting for the chosen course's route, or for its world.
var _loading_route: bool = false
var _building: bool = false
var _preparing_scene: bool = false
## Today's workouts from the platform holding the rider's plan (R81): a row per workout with
## a button that chooses it; shown only with such an account connected.
var _planned_panel: PanelContainer = PanelContainer.new()
## The card of "Where" and Start on the right (or under the form on a narrow window).
var _panel: PanelContainer = PanelContainer.new()
var _planned_rows: VBoxContainer = VBoxContainer.new()
var _planned_note: Label = Label.new()
## The top words of the page, inked by `set_on_page`.
var _page_heading: Label = null
var _page_intro: Label = null


## Inks the page's own words for the field they stand on: the start page's field is the calm
## blue-grey and wants white names, the settings' sheet is light and wants dark ones (24.12,
## запись Claude 19:30, п. 2). The host calls this once, before adding the page.
func set_on_page(on: bool) -> void:
	if _page_heading == null:
		return
	_page_heading.add_theme_color_override("font_color", UiTheme.PAGE_TEXT if on else UiTheme.TEXT)
	_page_intro.add_theme_color_override("font_color", UiTheme.PAGE_MUTED if on else UiTheme.MUTED)


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	_bike_line.show_profile(orqwa.profile())
	_orqwa.route_loaded.connect(_on_route_loaded)
	_orqwa.loading_progress.connect(_on_loading_progress)
	_orqwa.world_ready.connect(_on_world_ready)
	_orqwa.failed.connect(_on_failed)
	_orqwa.planned_workouts.connect(_on_planned_workouts)
	_orqwa.planned_workouts_failed.connect(_on_planned_workouts_failed)
	_editor.bind(orqwa)
	refresh()


## Brings the rider's zones and the course list up to date, e.g. after another rider was chosen.
func refresh() -> void:
	if _orqwa != null:
		_bike_line.show_profile(_orqwa.profile())
	# First: asking lets go of what is no longer the rider's plan for today.
	_fetch_planned()
	var ftp: float = _orqwa.profile().get("ftp_w", 200.0)
	_options.configure(_orqwa.heart_rate_zones(), ftp)
	_options.set_plans(_orqwa.workouts())
	_show_plan()
	var chosen: String = course_path()
	_where.clear()
	_course_paths.clear()
	_where.add_item(tr("On its own (HUD only)"))
	for course: Dictionary in _orqwa.courses():
		var located: bool = course.get("located", true)
		if not located:
			continue
		var course_name: String = course["name"]
		_where.add_item(course_name)
		var path: String = course["path"]
		_course_paths.append(path)
	var index: int = _course_paths.find(chosen)
	_where.select(index + 1 if index >= 0 else 0)
	_update_where_tooltip()


## The chosen course's file, or "" to ride on its own.
func course_path() -> String:
	return _course_paths[_where.selected - 1] if _where.selected > 0 else ""


## Whether the workout starts as the overlay (R57), only the HUD over other windows.
func start_as_overlay() -> bool:
	return _overlay.button_pressed


## The workout chosen here, as `start_requested` hands it out: `WorkoutOptions.workout()` with
## its `name` (for the history and on screen) and, for a structured workout, its `plan`
## (`OrqwaApp.workouts()` entry).
func workout() -> Dictionary:
	var chosen: Dictionary = _options.workout()
	chosen["name"] = _options.title()
	chosen["plan"] = _scaled(_plan())
	return chosen


## The plan as it stands, before the effort the rider set (the chart draws this).
func _plan() -> Dictionary:
	return _options.plan() if _options.workout()["kind"] != "ftp_test" else _ftp_test_plan()


## The plan's steps at the effort the rider set on its chart (R345): the shares of FTP are what
## the core rides, so they carry the effort, and the watts shown beside them follow.
func _scaled(plan: Dictionary) -> Dictionary:
	if absf(_effort - 1.0) < 0.005:
		return plan
	for step: Dictionary in plan.get("steps", []):
		for key: String in ["from_pct", "to_pct", "from_w", "to_w"]:
			if step.get(key) != null:
				# The step's figures are Variants: read one as a typed value, as casting a Variant
				# is unsafe for this project's typed-strict build (R345).
				var value: float = step[key]
				step[key] = value * _effort
	return plan


## Gets the chosen course's route and world ready; `ready_to_start` follows, at once without
## a course or with its world built already.
func prepare() -> void:
	var path: String = course_path()
	if path.is_empty():
		ready_to_start.emit()
		return
	_start_button.disabled = true
	_log.clear()
	_status.text = tr("Loading the course") + " …"
	_loading_route = true
	if _orqwa.loaded_course() != path:
		_orqwa.open_course(path)
	elif _orqwa.has_route():
		_build()


## Shows why the workout cannot start (e.g. no trainer); empty clears it.
func show_status(message: String) -> void:
	_status.text = message


## A course workout waits for the visible world as well as its generated data (R220).
func show_scene_progress(done: int, total: int) -> void:
	_preparing_scene = true
	_start_button.disabled = true
	PreparationLog.fill(_loading_bar, done, total)
	_status.text = tr("Preparing the 3D scene") + " …"
	_log.step("Preparing the 3D scene", "chunks", done, total)


## The scene is ready, or its pending start was abandoned.
func finish_preparation() -> void:
	_preparing_scene = false
	_loading_bar.hide()
	if _log.visible:
		_log.finish()
	_status.text = ""
	_start_button.disabled = false


## Opening another course must release this workout's loading controls as well.
func cancel_preparation() -> void:
	if _loading_route or _building or _preparing_scene:
		_loading_route = false
		_building = false
		finish_preparation()


func _init() -> void:
	# The two cards stand side by side on a wide window and one under the other on a narrow one.
	add_theme_constant_override("h_separation", 24)
	add_theme_constant_override("v_separation", 24)
	var left: VBoxContainer = VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	var heading: Label = Label.new()
	heading.text = tr("Workout")
	heading.add_theme_font_size_override("font_size", UiTheme.TITLE)
	left.add_child(heading)
	var intro: Label = Label.new()
	intro.text = tr("Hold a power or a heart rate, or ride a structured workout step by step.")
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", UiTheme.MUTED)
	left.add_child(intro)
	# The words of the page's top, kept so `set_on_page` can ink them for the field the page
	# stands on (24.12, запись Claude 19:30, п. 2: on the dark field white, in the light sheet
	# of the settings dark).
	_page_heading = heading
	_page_intro = intro
	var options_panel: PanelContainer = PanelContainer.new()
	var options_rows: VBoxContainer = VBoxContainer.new()
	options_rows.add_theme_constant_override("separation", 12)
	options_rows.add_child(_options)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.add_theme_color_override("font_color", UiTheme.MUTED)
	# Descriptions are the authors' own.
	_about.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	options_rows.add_child(_about)
	_plan_chart.custom_minimum_size = Vector2(0, 140)
	options_rows.add_child(_plan_chart)
	_plan_chart.effort_changed.connect(_on_effort)
	_plan_buttons.add_theme_constant_override("separation", 8)
	_edit_button.pressed.connect(func() -> void: _editor.edit(_options.plan(), _ftp()))
	_plan_buttons.add_child(_edit_button)
	var new_button: Button = Button.new()
	new_button.text = tr("New workout…")
	new_button.pressed.connect(func() -> void: _editor.edit({}, _ftp()))
	_plan_buttons.add_child(new_button)
	options_rows.add_child(_plan_buttons)
	_editor.saved.connect(_on_saved)
	_editor.deleted.connect(func() -> void: refresh())
	add_child(_editor)
	options_panel.add_child(options_rows)
	left.add_child(options_panel)
	var planned_rows: VBoxContainer = VBoxContainer.new()
	planned_rows.add_theme_constant_override("separation", 10)
	planned_rows.add_child(UiTheme.caption(tr("Planned for today")))
	_planned_rows.add_theme_constant_override("separation", 8)
	planned_rows.add_child(_planned_rows)
	_planned_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_planned_note.add_theme_color_override("font_color", UiTheme.MUTED)
	planned_rows.add_child(_planned_note)
	_planned_panel.add_child(planned_rows)
	_planned_panel.hide()
	left.add_child(_planned_panel)
	var left_scroll: ScrollContainer = UiTheme.scrolling(left)
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(left_scroll)
	_options.changed.connect(_show_plan)
	_options.import_requested.connect(func() -> void: _import_dialog.popup_centered_ratio(0.7))
	_import_dialog.title = tr("Choose a workout file")
	_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	var patterns: PackedStringArray = PackedStringArray()
	for extension: String in OrqwaApp.workout_extensions():
		patterns.append("*." + extension)
	_import_dialog.filters = PickedFile.open_filters(
		PackedStringArray([", ".join(patterns) + " ; " + tr("Workouts")])
	)
	_import_dialog.use_native_dialog = true
	_import_dialog.file_selected.connect(_import)
	add_child(_import_dialog)

	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The card is as tall as its content, not the whole page (MENYU.md, этап 5, п. 4).
	_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var right: VBoxContainer = VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	# Course names are never translated.
	_where.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	UiTheme.narrowable(_where)
	# The choice exists before a refresh fills it, so the field has its height from the start.
	_where.add_item(tr("On its own (HUD only)"))
	_update_where_tooltip()
	_where.item_selected.connect(_on_where_selected)
	# Both cards' fields are the settings' rows: 320 wide, as tall as each other (MENYU.md,
	# этап 5, п. 4).
	right.add_child(UiTheme.row(tr("Where"), _where))
	_overlay.text = ""
	_overlay.tooltip_text = tr("Only the HUD, on top of other windows, e.g. over a video")
	right.add_child(UiTheme.row(tr("Start as overlay"), _overlay))
	_loading_bar.max_value = 1.0
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(0, 8)
	_loading_bar.hide()
	right.add_child(_log)
	right.add_child(_loading_bar)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", UiTheme.MUTED)
	right.add_child(_status)
	_start_button.text = tr("Start")
	_start_button.add_to_group(RemoteNavigation.FIRST)
	_start_button.custom_minimum_size = Vector2(0, 56)
	_start_button.add_theme_font_size_override("font_size", UiTheme.SECTION)
	_start_button.add_theme_color_override("font_color", UiTheme.PAGE_TEXT)
	_start_button.add_theme_stylebox_override("normal", UiTheme.accent_button())
	# The word of the screen's one action is white SemiBold on the orange (24.12, запись Claude
	# 17:35, п. 9).
	UiTheme.accent_words(_start_button)
	_start_button.pressed.connect(_on_start_pressed)
	# The bike the workout runs on, above Start as on the course page (R343): the same choice,
	# the same place to change it.
	_bike_line.profile_requested.connect(profile_change_requested.emit)
	right.add_child(_bike_line)
	right.add_child(_start_button)
	_panel.add_child(right)
	add_child(_panel)


## The chosen FTP test's steps, to show it before and behind it while riding; for the ramp
## test as far as most riders get, as it goes on until the rider gives way.
func _ftp_test_plan() -> Dictionary:
	var test: String = _options.workout()["test"]
	var steps: Array = _orqwa.ftp_test_steps(test)
	var duration: float = 0.0
	for step: Dictionary in steps:
		var seconds: float = step["duration_s"]
		duration += seconds
	var description: String = tr(
		"Power rises each minute until you give way. FTP: 75 % of your best minute."
	)
	if test == "twenty_minutes":
		description = tr(
			"Warm-up and activation, then 20 minutes all out. FTP: 95 % of their average."
		)
	elif test == "two_by_eight":
		description = tr("Twice 8 minutes all out, 10 easy between. FTP: 90 % of their average.")
	return {
		"name": _options.title(),
		"description": description,
		"steps": steps,
		"duration_s": duration,
	}


## The chosen structured workout's (or FTP test's) description and steps; nothing for the
## other kinds.
func _show_plan() -> void:
	var plan: Dictionary = _plan()
	_effort = 1.0
	_plan_chart.set_effort(1.0)
	_about.visible = not plan.is_empty()
	_plan_chart.visible = not plan.is_empty()
	var kind: String = _options.workout()["kind"]
	_plan_buttons.visible = kind == "plan"
	var copy: bool = WorkoutEditor.edited_as_copy(plan)
	_edit_button.text = tr("Edit a copy…") if copy else tr("Edit…")
	_edit_button.visible = not plan.is_empty()
	if plan.is_empty():
		return
	var description: String = plan["description"]
	_about.text = description
	var steps: Array = plan["steps"]
	_plan_chart.set_steps(steps, _ftp())
	plan_changed.emit()


## The rider moved the plan's effort: every step asks more or less of the same FTP.
func _on_effort(effort: float) -> void:
	_effort = effort
	plan_changed.emit()


func _ftp() -> float:
	if _orqwa == null:
		return 200.0
	var ftp: float = _orqwa.profile().get("ftp_w", 200.0)
	return ftp


## Asks the platforms holding the rider's plan for today's workouts (R81), by this computer's
## date, listing what is still known meanwhile; the section shows only with such an account.
func _fetch_planned() -> void:
	if not _orqwa.fetch_planned_workouts(Time.get_date_string_from_system()):
		_planned_panel.hide()
		return
	_show_planned(_orqwa.workouts())
	_planned_note.text = tr("Looking up today's plan…")
	_planned_note.add_theme_color_override("font_color", UiTheme.MUTED)
	_planned_note.show()


func _on_planned_workouts(_platform: String, _day: String) -> void:
	var plans: Array = _orqwa.workouts()
	_options.set_plans(plans)
	_show_planned(plans)


func _on_planned_workouts_failed(_platform: String, message: String) -> void:
	_planned_note.text = message
	_planned_note.add_theme_color_override("font_color", UiTheme.DANGER)
	_planned_note.show()


## Lists the planned workouts among `plans` (`OrqwaApp.workouts()` entries), each with a
## button that chooses it as the structured workout to ride.
func _show_planned(plans: Array) -> void:
	for child: Node in _planned_rows.get_children():
		_planned_rows.remove_child(child)
		child.queue_free()
	var listed: int = 0
	for plan: Dictionary in plans:
		var platform: String = plan.get("planned", "")
		if platform.is_empty():
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var choose: Button = Button.new()
		choose.text = tr("Choose")
		var id: String = plan["id"]
		choose.pressed.connect(func() -> void: _choose_planned(id))
		row.add_child(choose)
		var label: Label = Label.new()
		# Workout and platform names are never translated.
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var seconds: float = plan["duration_s"]
		label.text = "%s  ·  %s  ·  %s" % [plan["name"], UiTheme.duration(seconds), platform]
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		_planned_rows.add_child(row)
		listed += 1
	_planned_note.text = tr("Nothing planned for today.")
	_planned_note.add_theme_color_override("font_color", UiTheme.MUTED)
	_planned_note.visible = listed == 0
	_planned_panel.show()


## A planned workout becomes the structured workout to ride; Start rides it as any other.
func _choose_planned(id: String) -> void:
	_options.set_workout({"kind": "plan", "id": id})
	_show_plan()
	_status.text = ""


func _on_saved(id: String) -> void:
	_options.set_plans(_orqwa.workouts(), id)
	_show_plan()
	_status.text = tr("Saved to your workouts.")


func _import(picked: String) -> void:
	var refusal: String = PickedFile.refusal(picked, OrqwaApp.workout_extensions())
	if not refusal.is_empty():
		_status.text = refusal
		return
	var id: String = _orqwa.import_workout(PickedFile.local_path(picked))
	if id.is_empty():
		return
	_options.set_plans(_orqwa.workouts(), id)
	_show_plan()
	_status.text = tr("Added to your workouts.")


## The log of an earlier course's world is not this course's; one being built stays.
## The full choice in the tooltip: a course's name can be longer than the 320 px field.
func _update_where_tooltip() -> void:
	if _where.selected < 0:
		return
	_where.tooltip_text = (
		"%s\n%s"
		% [
			_where.get_item_text(_where.selected),
			tr(
				"On a course, the trainer holds the workout's power while you ride through its 3D world"
			),
		]
	)


func _on_where_selected(_index: int) -> void:
	_update_where_tooltip()
	if not _loading_route and not _building and not _preparing_scene:
		_log.clear()


func _on_start_pressed() -> void:
	_status.text = ""
	start_requested.emit(workout(), course_path())


func _on_route_loaded(_route: Dictionary) -> void:
	if _loading_route and _orqwa.loaded_course() == course_path():
		_build()


## The course's route is there: its world next, ridden in 3D even if it has a video (R58).
func _build() -> void:
	_loading_route = false
	_orqwa.ride_along_video(false)
	var radius: float = RideWorld.upload_radius(
		_orqwa.graphics_quality(), _orqwa.graphics_options()
	)
	if _orqwa.build_world(false, radius):
		_done()
		return
	_building = true
	PreparationLog.fill(_loading_bar, 0, 1)
	_log.start()
	_status.text = tr("Building 3D world") + " …"


func _on_loading_progress(step: String, unit: String, done: int, total: int) -> void:
	if not _building:
		return
	PreparationLog.fill(_loading_bar, done, total)
	_log.step(step, unit, done, total)
	_status.text = tr(step) + " …"


func _on_world_ready(_info: Dictionary) -> void:
	if _building:
		_done()


func _done() -> void:
	_building = false
	ready_to_start.emit()


func _on_failed(message: String) -> void:
	if _loading_route or _building or _preparing_scene:
		_loading_route = false
		_building = false
		_preparing_scene = false
		_loading_bar.hide()
		_start_button.disabled = false
		_status.text = message
