class_name HomeTab
extends VBoxContainer
## The start page's home (R347), in the settings window's face (R345): the week the rider is in,
## the rider's own figures, what is planned for today, the ride closed last, the group ride's
## state, and the courses kept. Every card leads to the page the rides come from, so the home is
## a way in, never a copy of those pages.

## A page was chosen by the name the start page knows: "courses", "workouts", "group",
## "history", "analysis".
signal page_chosen(page: StringName)
## A course was chosen by the name the rider sees.
signal course_chosen(name: String)

## The courses the home lists before the page of courses takes over.
const SHOWN_COURSES: int = 5
## The rides after the one the "for you" card names, before History takes over.
const SHOWN_RIDES: int = 4

var _goal: Label = Label.new()
var _figures: Label = Label.new()
var _bars: WeeklyBars = WeeklyBars.new()
var _me: Label = Label.new()
var _plan: Button = Button.new()
var _last: Button = Button.new()
var _group: Button = Button.new()
var _rides: VBoxContainer = VBoxContainer.new()
var _courses: VBoxContainer = VBoxContainer.new()
var _courses_caption: Label = Label.new()
var _orqwa: OrqwaApp = null
var _workouts: WorkoutsTab = null
var _imperial: bool = false


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.MIDDLE)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(UiTheme.section(tr("This week"), true))
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", UiTheme.NEAR)
	_goal.add_theme_font_override("font", UiTheme.font_semibold())
	_goal.add_theme_font_size_override("font_size", UiTheme.SECTION)
	rows.add_child(_goal)
	_figures.add_theme_color_override("font_color", UiTheme.MUTED)
	rows.add_child(_figures)
	add_child(UiTheme.card(rows))
	# The weeks behind this one, in the same panel the analysis page draws its weeks with (R64).
	var weeks: VBoxContainer = VBoxContainer.new()
	weeks.add_theme_constant_override("separation", UiTheme.NEAR)
	weeks.add_child(UiTheme.section(tr("Weeks")))
	_bars.custom_minimum_size = Vector2(0, 120)
	_bars.tooltip_text = tr("Hours ridden in each week")
	weeks.add_child(_bars)
	add_child(UiTheme.card(weeks))
	add_child(UiTheme.section(tr("You"), true))
	_me.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_me.add_theme_font_size_override("font_size", UiTheme.BODY)
	add_child(UiTheme.card(_me))
	add_child(UiTheme.section(tr("For you"), true))
	# The three ways of riding stand side by side on a wide window, and one under another when it
	# is narrow: the grid of cards the mock shows (R347).
	var ways: ReflowGrid = ReflowGrid.new()
	ways.max_columns = 3
	ways.add_theme_constant_override("h_separation", UiTheme.NEAR)
	ways.add_theme_constant_override("v_separation", UiTheme.NEAR)
	_plan.pressed.connect(func() -> void: page_chosen.emit(&"workouts"))
	_last.pressed.connect(func() -> void: page_chosen.emit(&"history"))
	_group.pressed.connect(func() -> void: page_chosen.emit(&"group"))
	for button: Button in [_plan, _last, _group]:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(260, 56)
		ways.add_child(button)
	add_child(ways)
	# The rides closed lately and the courses kept, side by side, each list under its own
	# section's rule (R347).
	var lists: ReflowGrid = ReflowGrid.new()
	lists.max_columns = 2
	lists.add_theme_constant_override("h_separation", UiTheme.MIDDLE)
	lists.add_theme_constant_override("v_separation", UiTheme.NEAR)
	_rides.add_theme_constant_override("separation", UiTheme.NEAR)
	var recent: VBoxContainer = VBoxContainer.new()
	recent.add_theme_constant_override("separation", UiTheme.NEAR)
	recent.add_child(UiTheme.section(tr("Recent rides"), true))
	recent.add_child(_rides)
	recent.custom_minimum_size = Vector2(320, 0)
	_courses_caption.text = tr("My courses")
	_courses.add_theme_constant_override("separation", UiTheme.NEAR)
	var kept: VBoxContainer = VBoxContainer.new()
	kept.add_theme_constant_override("separation", UiTheme.NEAR)
	kept.add_child(UiTheme.section(_courses_caption.text, true))
	kept.add_child(_courses)
	kept.custom_minimum_size = Vector2(320, 0)
	lists.add_child(recent)
	lists.add_child(kept)
	add_child(lists)


## The app whose figures the home shows; `workouts` gives the plan the rider is on.
func bind(orqwa: OrqwaApp, workouts: WorkoutsTab) -> void:
	_orqwa = orqwa
	_workouts = workouts


## The week, the rider, the plan, the last ride, the group and the courses, as they stand now.
func refresh() -> void:
	if _orqwa == null:
		return
	var profile: Dictionary = _orqwa.profile()
	_imperial = profile.get("units", "metric") == "imperial"
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	var weeks: Array = _orqwa.weekly(7, bias)
	var rides: int = 0
	var distance: float = 0.0
	var seconds: float = 0.0
	var climbing: float = 0.0
	if not weeks.is_empty():
		var week: Dictionary = weeks[weeks.size() - 1]
		rides = week.get("rides", 0)
		distance = week.get("distance_m", 0.0)
		seconds = week.get("time_s", 0.0)
		climbing = week.get("climbing_m", 0.0)
	var planned: int = profile.get("rides_per_week", 0)
	var moment: Dictionary = {"kind": "week_plan", "rides": rides, "planned": planned}
	var voice: String = profile.get("voice", "plain")
	_goal.text = MomentLines.line(moment, voice, _imperial)
	# A week with nothing planned and nothing ridden has no card of its own: say the plain fact.
	if _goal.text.is_empty() or (rides == 0 and planned == 0):
		_goal.text = tr("%s this week") % Units.rides(rides)
	_figures.text = _week_figures(distance, seconds, climbing)
	_fill_weeks(bias)
	_me.text = _me_line(profile)
	_plan.text = _plan_line()
	_last.text = _last_line()
	_group.text = _group_line()
	_fill_rides()
	_fill_courses()


## The week's load in the figures the ride's cards use.
func _week_figures(distance: float, seconds: float, climbing: float) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append(MomentLines.distance(distance, _imperial))
	parts.append(UiTheme.duration(seconds))
	parts.append(MomentLines.distance(climbing, _imperial) + " " + tr("climbing"))
	return " · ".join(parts)


## The last twelve weeks, one bar of ridden time each, as the analysis page draws them (R64).
func _fill_weeks(bias: int) -> void:
	var weeks: Array = _orqwa.weekly(84, bias)
	var starts: PackedInt64Array = PackedInt64Array()
	var stacks: Array[PackedFloat64Array] = []
	for week: Dictionary in weeks:
		var start: int = week.get("start_unix_s", 0)
		var time: float = week.get("time_s", 0.0)
		starts.append(start)
		stacks.append(PackedFloat64Array([time]))
	_bars.set_weeks(starts, stacks, [UiTheme.INFO], PackedStringArray(), _hours)


## The axis and the readout of the week's bars: hours and minutes in the rider's units.
func _hours(value: float) -> String:
	return UiTheme.duration(value)


## The rider's own figures, the ones every workout is built on.
func _me_line(profile: Dictionary) -> String:
	var ftp: int = profile.get("ftp_w", 0)
	var mass: float = profile.get("rider_mass_kg", 0.0)
	var height: int = profile.get("height_cm", 0)
	var parts: PackedStringArray = PackedStringArray()
	parts.append(tr("FTP %d W") % ftp)
	# The mass in the units the rider rides in, as the profile page has always shown it (R13).
	parts.append("%.1f lb" % (mass * 2.20462) if _imperial else "%.1f kg" % mass)
	if height > 0:
		parts.append("%d cm" % height)
	return " · ".join(parts)


## The workout planned for today, or the way to the workouts' page.
func _plan_line() -> String:
	if _workouts == null:
		return tr("Workouts")
	var workout: Dictionary = _workouts.workout()
	var plan: Dictionary = workout.get("plan", {})
	var name: String = plan.get("name", "")
	if not name.is_empty():
		var steps: Array = plan.get("steps", [])
		return "%s · %s" % [name, tr("%d steps") % steps.size()]
	return tr("No plan for today: choose a workout")


## The ride the rider closed last, and when it was.
func _last_line() -> String:
	var rides: Array = _orqwa.history()
	if rides.is_empty():
		return tr("No ride recorded yet")
	var last: Dictionary = rides[0]
	var name: String = last.get("name", "")
	var distance: float = last.get("distance_m", 0.0)
	var at: int = last.get("start_unix_s", 0)
	var title: String = name if not name.is_empty() else tr("A ride")
	return "%s · %s · %s" % [title, MomentLines.distance(distance, _imperial), UiTheme.date(at)]


## The group ride as it stands: in it, looking, or the way to it.
func _group_line() -> String:
	var status: Dictionary = _orqwa.group_status()
	var phase: String = status.get("phase", "")
	if phase == "connected" or phase == "lobby":
		return tr("Group ride: you are in it")
	if phase == "searching" or phase == "connecting":
		return tr("Group ride: looking for friends")
	return tr("Group rides: friends, one workout, voice")


## A note on the blue page: its own light grey, not the muted grey of the white cards
## (Claude 16:30, п. 10).
static func page_hint(text: String) -> Label:
	var hint: Label = UiTheme.hint_label(text)
	hint.add_theme_color_override("font_color", UiTheme.PAGE_MUTED)
	return hint


## The rides closed lately, under the one the card above names; the list opens History (R347).
func _fill_rides() -> void:
	for child: Node in _rides.get_children():
		_rides.remove_child(child)
		child.queue_free()
	var rides: Array = _orqwa.history()
	if rides.is_empty():
		_rides.add_child(page_hint(tr("No ride recorded yet")))
		return
	# The first ride counts: starting at 1 left the list empty when the rider had one
	# (MENYU.md, этап 0, п. 2).
	for index: int in range(0, mini(rides.size(), SHOWN_RIDES)):
		var ride: Dictionary = rides[index]
		var name: String = ride.get("name", "")
		var distance: float = ride.get("distance_m", 0.0)
		var at: int = ride.get("start_unix_s", 0)
		var title: String = name if not name.is_empty() else tr("A ride")
		var button: Button = Button.new()
		button.text = (
			"%s · %s · %s"
			% [
				title,
				MomentLines.distance(distance, _imperial),
				UiTheme.date(at),
			]
		)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 42
		button.pressed.connect(func() -> void: page_chosen.emit(&"history"))
		_rides.add_child(button)


## The courses the rider keeps, in the order the page of courses shows them.
func _fill_courses() -> void:
	for child: Node in _courses.get_children():
		_courses.remove_child(child)
		child.queue_free()
	var courses: Array = _orqwa.courses()
	_courses_caption.text = "%s (%d)" % [tr("My courses"), courses.size()]
	var shown: int = mini(courses.size(), SHOWN_COURSES)
	for index: int in range(shown):
		var course: Dictionary = courses[index]
		var name: String = course.get("name", "")
		if name.is_empty():
			var path: String = course.get("path", "")
			name = path.get_file().get_basename()
		var doing: bool = course.get("in_progress", false)
		var button: Button = Button.new()
		button.text = "%s · %s" % [name, tr("In progress")] if doing else name
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 42
		button.pressed.connect(course_chosen.emit.bind(name))
		_courses.add_child(button)
	if courses.size() > shown:
		var more: Button = Button.new()
		more.text = tr("All courses")
		more.focus_mode = Control.FOCUS_NONE
		more.pressed.connect(func() -> void: page_chosen.emit(&"courses"))
		_courses.add_child(more)
