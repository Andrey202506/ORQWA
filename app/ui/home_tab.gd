class_name HomeTab
extends VBoxContainer
## The start page's home (R347; MENYU.md, этап 4, п. 2): the route the rider continues or rode
## last in a big card with its picture and the orange Ride, the week in the card beside it and
## the rider's routes in a row of cards with pictures. The weeks' chart, "You" and "For you"
## live on the Analysis and Workouts pages, not here.

## A page was chosen by the name the start page knows: "courses", "workouts", "group",
## "history", "analysis".
signal page_chosen(page: StringName)
## A route's card is to open its page: the card as `OrqwaApp.course_library()` gives it.
signal course_chosen(course: Dictionary)
## The big card's Ride: the route is to be ridden at once.
signal ride_requested(course: Dictionary)

var _top: HBoxContainer = HBoxContainer.new()
var _hero: Control = null
var _goal: Label = Label.new()
var _figures: Label = Label.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _row: HBoxContainer = HBoxContainer.new()
var _orqwa: OrqwaApp = null
var _imperial: bool = false


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.MIDDLE)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_theme_constant_override("separation", UiTheme.MIDDLE)
	_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_top)
	# The week stands in the right third; the big card takes the rest (2/3, MENYU.md, этап 4).
	var week: VBoxContainer = VBoxContainer.new()
	week.add_theme_constant_override("separation", UiTheme.NEAR)
	week.add_child(UiTheme.section(tr("This week")))
	_goal.add_theme_font_override("font", UiTheme.font_semibold())
	_goal.add_theme_font_size_override("font_size", UiTheme.SECTION)
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	week.add_child(_goal)
	_figures.add_theme_color_override("font_color", UiTheme.MUTED)
	_figures.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	week.add_child(_figures)
	var week_card: PanelContainer = UiTheme.card(week)
	week_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	week_card.size_flags_stretch_ratio = 1.0
	week_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_top.add_child(week_card)
	add_child(UiTheme.section(tr("My courses"), true))
	# The row of the rider's routes: one line of equal cards, scrollable sideways (MENYU.md,
	# этап 4, п. 2; ZADANIE.md, раздел Б).
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_theme_constant_override("separation", UiTheme.MIDDLE)
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_row)
	add_child(_scroll)


## The app whose figures the home shows.
func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa


## The week, the big card and the row of the rider's routes, as they stand now.
func refresh() -> void:
	if _orqwa == null:
		return
	_imperial = _orqwa.profile().get("units", "metric") == "imperial"
	_refresh_week()
	var cards: Array = _cards()
	_fill_hero(cards)
	_fill_routes(cards)


## The week the rider is in, in the words of the moments and the ride's units.
func _refresh_week() -> void:
	var profile: Dictionary = _orqwa.profile()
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


## The week's load in the figures the ride's cards use.
func _week_figures(distance: float, seconds: float, climbing: float) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append(MomentLines.distance(distance, _imperial))
	parts.append(UiTheme.duration(seconds))
	parts.append(MomentLines.distance(climbing, _imperial) + " " + tr("climbing"))
	return " · ".join(parts)


## The routes kept, as the gallery's library lists them.
func _cards() -> Array:
	var library: Dictionary = _orqwa.course_library({})
	var cards: Array = []
	var groups: Array = library.get("groups", [])
	for group: Dictionary in groups:
		var listed: Array = group.get("courses", [])
		for card: Dictionary in listed:
			cards.append(card)
	return cards


## The big card: the route the rider continues or rode last, else the first route kept.
func _fill_hero(cards: Array) -> void:
	if _hero != null:
		_top.remove_child(_hero)
		_hero.queue_free()
		_hero = null
	var entry: Dictionary = _spotlight(cards)
	if entry.is_empty():
		_hero = _empty_hero()
	else:
		var course: Dictionary = entry["course"]
		var card: RouteCard = RouteCard.new(course, _map_of(entry), _line_of(course, false), true)
		card.pressed.connect(func() -> void: course_chosen.emit(course))
		card.ride_pressed.connect(func() -> void: ride_requested.emit(course))
		_hero = card
	_hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero.size_flags_stretch_ratio = 2.0
	_top.add_child(_hero)
	_top.move_child(_hero, 0)


## The route the rider continues first, else the one ridden last; never ridden yet, the first
## kept route. Empty when the rider keeps no route at all.
func _spotlight(cards: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_rank: float = -2.0
	for entry: Dictionary in _entries(cards):
		var course: Dictionary = entry["course"]
		var rank: float = _rank(course)
		if rank > best_rank:
			best_rank = rank
			best = entry
	return best


## How fit a route is for the big card: one being continued wins over one ridden last.
func _rank(course: Dictionary) -> float:
	var ridden: Variant = course.get("last_ridden_unix_s", null)
	var stamp: float = -1.0
	if ridden != null:
		var when: float = ridden
		stamp = when
	if course.get("in_progress", false):
		return 1.0e12 + stamp
	return stamp


## Every concrete route the cards hold; a world's routes stand as routes of their own, with the
## world's cover for a picture.
func _entries(cards: Array) -> Array:
	var entries: Array = []
	for card: Dictionary in cards:
		var routes: Array = card.get("routes", [])
		if routes.is_empty():
			entries.append({"course": card, "preview": card.get("path", ""), "world": false})
		else:
			var world_path: String = card.get("path", "")
			for route: Dictionary in routes:
				entries.append({"course": route, "preview": world_path, "world": true})
	return entries


## The picture of an entry: the route's map, or the world's cover.
func _map_of(entry: Dictionary) -> PackedByteArray:
	var path: String = entry.get("preview", "")
	if path.is_empty():
		return PackedByteArray()
	if entry.get("world", false):
		return _orqwa.world_preview(path)
	return _orqwa.course_preview(path)


## The row "My routes": equal cards with pictures, the world's routes as the gallery shows them.
func _fill_routes(cards: Array) -> void:
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	if cards.is_empty():
		_row.add_child(
			page_hint(
				tr("No courses yet. Import a GPX route or a video to prepare your first course.")
			)
		)
		return
	for card: Dictionary in cards:
		var routes: Array = card.get("routes", [])
		var entry: Dictionary = {
			"preview": card.get("path", ""),
			"world": not routes.is_empty(),
		}
		var tile: RouteCard = RouteCard.new(card, _map_of(entry), _line_of(card, true), false)
		tile.pressed.connect(func() -> void: course_chosen.emit(card))
		_row.add_child(tile)


## The line of figures under a route's name: time, distance, climbing in the rider's units and
## language; the big card leaves the time out (ZADANIE.md, раздел Б).
func _line_of(course: Dictionary, with_time: bool) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if with_time and course.get("estimated_s", null) != null:
		var seconds: float = course["estimated_s"]
		parts.append(CourseCard.estimate(seconds))
	var length: float = course.get("length_m", 0.0)
	parts.append(_distance(length))
	if course.get("elevation_gain_m", null) != null:
		var gain: float = course["elevation_gain_m"]
		parts.append(_climb(gain))
	return " · ".join(parts)


func _distance(length_m: float) -> String:
	var km: float = length_m / 1000.0
	var value: float = km / HudPanel.KM_PER_MILE if _imperial else km
	return "%s %s" % [Units.number(value, 1), Units.distance(_imperial)]


func _climb(gain_m: float) -> String:
	var value: float = gain_m / HudPanel.METERS_PER_FOOT if _imperial else gain_m
	return "%s %s" % [Units.number(value, 0), Units.elevation(_imperial)]


## No route kept yet: the big card says so and leads to the routes' page.
func _empty_hero() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", UiTheme.NEAR)
	var hint: Label = UiTheme.hint_label(
		tr("No courses yet. Import a GPX route or a video to prepare your first course.")
	)
	hint.add_theme_font_size_override("font_size", UiTheme.BODY)
	column.add_child(hint)
	var button: Button = Button.new()
	button.text = tr("Courses")
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(func() -> void: page_chosen.emit(&"courses"))
	column.add_child(button)
	var card: PanelContainer = UiTheme.card(column)
	card.custom_minimum_size = Vector2(0, 140)
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return card


## A note on the blue page: its own light grey, not the muted grey of the white cards
## (Claude 16:30, п. 10).
static func page_hint(text: String) -> Label:
	var hint: Label = UiTheme.hint_label(text)
	hint.add_theme_color_override("font_color", UiTheme.PAGE_MUTED)
	return hint
