extends SceneTree
## Headless checks of the start page's home (R347; MENYU.md, этап 4, п. 2): the route the rider
## continues or rode last in a big card taking two thirds of the row with its picture and the
## orange Ride, the week in the card beside it and the row of the rider's route cards with
## pictures — and no chart, "You" or "For you". A card opens what it draws; Ride without a
## trainer opens the devices' window over the home, with one the ride starts by itself.
## Run: godot --headless --path app -s res://tests/home_smoke.gd

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en")
	root.size = Vector2i(1600, 900)
	var main: Control = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var orqwa: OrqwaApp = main.get_node("Orqwa")
	var start: StartPage = main.get_node("StartPage")
	var tabs: TabContainer = start.get("_tabs")
	_check(tabs.get_tab_count() == 6, "the pages, home first: %d" % tabs.get_tab_count())
	_check(tabs.get_tab_control(StartPage.Tab.HOME).name == "Home", "the home is a page of its own")
	_check(
		tabs.current_tab == StartPage.Tab.HOME, "the app lands on its home: %s" % [tabs.current_tab]
	)
	var home: HomeTab = start.get("_home")
	var empty_note: Label = HomeTab.page_hint("No ride recorded yet")
	root.add_child(empty_note)
	_check(
		empty_note.get_theme_color("font_color") == UiTheme.PAGE_MUTED,
		"the empty home note uses the page's muted grey"
	)
	_check(
		PaletteChecks.contrast(UiTheme.PAGE_MUTED, UiTheme.MAIN_BG) >= PaletteChecks.LABEL_NEED,
		"the page's muted grey reads on the blue"
	)
	empty_note.free()
	# The header's three words at the right (MENYU.md, этап 4, п. 1): Devices with its point,
	# Settings, Exit, on one baseline with the tabs.
	var header: HBoxContainer = start.get_node("%Header")
	var entry: Button = start.get("_settings_button")
	var devices: Button = start.get("_connection_button")
	var way_out: Button = start.get("_exit_button")
	_check(entry.text == tr("Settings"), "the settings are a word: %s" % entry.text)
	_check(devices.text == tr("Devices"), "the devices are a word: %s" % devices.text)
	_check(way_out.text == tr("Exit"), "the way out is a word: %s" % way_out.text)
	_check(entry.icon == null, "no circle with a letter, no cog")
	_check(way_out.icon == null, "no cross in place of the way out")
	_check(
		devices.icon == UiIcons.texture("dot", 10, UiTheme.PAGE_MUTED),
		"the devices carry a grey point while nothing is connected"
	)
	_check(
		(
			devices.get_index() + 1 == entry.get_index()
			and entry.get_index() + 1 == way_out.get_index()
			and way_out.get_index() == header.get_child_count() - 1
		),
		"the three words stand in order at the right end"
	)
	var tab_bar: TabBar = start.get("_tab_bar")
	var tab_font: Font = tab_bar.get_theme_font("font")
	var tab_baseline: float = (
		tab_bar.position.y
		+ tab_bar.get_tab_rect(tab_bar.current_tab).position.y
		+ tab_bar.get_theme_stylebox("tab_selected").get_margin(SIDE_TOP)
		+ tab_font.get_ascent(tab_bar.get_theme_font_size("font_size"))
	)
	for button: Button in [devices, entry, way_out]:
		var font: Font = button.get_theme_font("font")
		var baseline: float = (
			button.position.y
			+ button.get_theme_stylebox("normal").get_margin(SIDE_TOP)
			+ font.get_ascent(button.get_theme_font_size("font_size"))
		)
		_check(
			absf(baseline - tab_baseline) <= 1.0,
			"%s sits on the tabs' baseline: %.1f vs %.1f" % [button.text, baseline, tab_baseline]
		)
	# Content of every page is no wider than 1440 and centered (MENYU.md, этап 4, п. 3).
	root.size = Vector2i(2200, 900)
	await _settle()
	for tab: int in range(tabs.get_tab_count()):
		tabs.current_tab = tab
		await _settle()
		var page: Control = tabs.get_tab_control(tab)
		var rect: Rect2 = page.get_global_rect()
		var room: float = root.get_visible_rect().size.x
		_check(
			rect.size.x <= 1440.0 + 0.5, "%s: no wider than 1440: %.1f" % [page.name, rect.size.x]
		)
		_check(
			absf(rect.position.x - (room - rect.end.x)) <= 1.0,
			"%s: centered, margins %.1f and %.1f" % [page.name, rect.position.x, room - rect.end.x]
		)
	root.size = Vector2i(1600, 900)
	await _settle()
	tabs.current_tab = StartPage.Tab.HOME
	await _settle()
	home.refresh()
	await _settle()
	var goal: Label = home.get("_goal")
	var figures: Label = home.get("_figures")
	_check(not goal.text.is_empty(), "the week is told: %s" % goal.text)
	_check(figures.text.contains(" · "), "its load in figures: %s" % figures.text)
	var top: HBoxContainer = home.get("_top")
	_check(top.get_child_count() == 2, "a row of two cards: the big route and the week")
	var week: Control = top.get_child(1)
	_check(
		week.is_ancestor_of(goal) and week.is_ancestor_of(figures),
		"the week's words stand in the card at the right"
	)
	var hero: RouteCard = home.get("_hero")
	_check(hero != null, "the big card of a route")
	var cards: Array = _cards(orqwa)
	var total: float = hero.size.x + week.size.x + float(top.get_theme_constant("separation"))
	_check(
		absf(hero.size.x / total - 2.0 / 3.0) <= 0.02,
		"the big card takes two thirds of the row: %.1f of %.1f" % [hero.size.x, total]
	)
	var picture: PathCard = hero.find_children("*", "PathCard", true, false)[0]
	_check(
		picture != null and picture.size.x > 100.0 and picture.size.y > 100.0,
		"the big card has a picture: %s" % [picture.size if picture != null else Vector2.ZERO]
	)
	var hero_ride: Button = hero.find_children("*", "Button", true, false)[0]
	_check(hero_ride.text == tr("Ride", "ride_action"), "its button says Ride: %s" % hero_ride.text)
	var ride_box: StyleBoxFlat = hero_ride.get_theme_stylebox("normal") as StyleBoxFlat
	_check(
		ride_box != null and ride_box.bg_color.is_equal_approx(UiTheme.ACCENT),
		"the Ride is the orange main button"
	)
	_check(hero_ride.size.y >= 56.0 - 0.5, "the Ride is the big button: %s" % hero_ride.size)
	var wanted: String = _spotlight_name(orqwa)
	var written: Array = []
	for label: Node in hero.find_children("*", "Label", true, false):
		written.append((label as Label).text)
	_check(
		written.has(wanted),
		"the big card shows the route continued or ridden last: %s of %s" % [wanted, written]
	)
	_check(
		(
			hero.find_children("*", "WeeklyBars", true, false).is_empty()
			and _labels(home).find("You") < 0
			and _labels(home).find("For you") < 0
			and _labels(home).find("Weeks") < 0
		),
		"no chart, no You, no For you on the home"
	)
	_check(_labels(home).has("My courses"), "the row of routes is named: %s" % [_labels(home)])
	var row: HBoxContainer = home.get("_row")
	var scroll: ScrollContainer = home.get("_scroll")
	_check(
		scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO,
		"the row of routes scrolls sideways"
	)
	_check(
		row.get_child_count() == cards.size(),
		"every kept route has its card: %d of %d" % [row.get_child_count(), cards.size()]
	)
	var first_size: Vector2 = Vector2.ZERO
	var equal: bool = true
	for index: int in range(row.get_child_count()):
		var tile: RouteCard = row.get_child(index) as RouteCard
		_check(tile != null, "a route card of the row")
		if index == 0:
			first_size = tile.size
		if not tile.size.is_equal_approx(first_size):
			equal = false
		var texts: Array[String] = []
		for label: Node in tile.find_children("*", "Label", true, false):
			texts.append((label as Label).text)
		var card: Dictionary = cards[index]
		_check(texts.has(card.get("name", "")), "the card names its route: %s" % [texts])
		var parts: int = 1
		if card.get("estimated_s", null) != null:
			parts += 1
		if card.get("elevation_gain_m", null) != null:
			parts += 1
		_check(
			texts.size() >= 2 and texts[1].split(" · ").size() == parts,
			"time, distance, climbing in a line: %s (want %d parts)" % [texts, parts]
		)
		var tile_picture: PathCard = tile.find_children("*", "PathCard", true, false)[0]
		_check(tile_picture != null, "the small card has its picture")
		var name_label: Label = null
		for label: Node in tile.find_children("*", "Label", true, false):
			if (label as Label).text == card.get("name", ""):
				name_label = label as Label
				break
		if tile_picture != null and name_label != null:
			_check(
				(
					tile_picture.get_global_rect().end.y
					<= name_label.get_global_rect().position.y + 1.0
				),
				"the picture stands above the name on the card"
			)
	_check(equal, "the route cards are equal: %s" % first_size)
	# The cards open what they draw: a route's page; Back returns to the gallery.
	var detail: CourseDetail = start.get("_detail")
	var first_tile: RouteCard = row.get_child(0) as RouteCard
	first_tile.pressed.emit()
	await _settle()
	_check(
		tabs.current_tab == StartPage.Tab.COURSES and detail.visible,
		"a route card opens the route's page"
	)
	start.go_back()
	await _settle()
	_check(not detail.visible, "Back leaves the route's page")
	tabs.current_tab = StartPage.Tab.HOME
	await _settle()
	home = start.get("_home")
	hero = home.get("_hero")
	hero.pressed.emit()
	await _settle()
	_check(
		tabs.current_tab == StartPage.Tab.COURSES and detail.visible,
		"the big card opens its route's page"
	)
	start.go_back()
	await _settle()
	tabs.current_tab = StartPage.Tab.HOME
	await _settle()
	# Ride without a trainer: the devices' window over the home, nothing else moves.
	home = start.get("_home")
	hero = home.get("_hero")
	var settings: SettingsWindow = start.get("_settings")
	var ride: Button = hero.find_children("*", "Button", true, false)[0]
	_check(not orqwa.trainer_connected(), "no trainer yet")
	ride.pressed.emit()
	await _settle()
	var sheets: TabContainer = settings.get("_tabs")
	_check(
		settings.visible and sheets.current_tab == SettingsWindow.Sheet.CONNECTION,
		"without a trainer the devices' window opens"
	)
	_check(tabs.current_tab == StartPage.Tab.HOME and not detail.visible, "the home stays under it")
	settings.hide()
	await _settle()
	# A connected trainer: the ride starts without another press.
	_check(orqwa.connect_fake_trainer(150.0, 85.0), "the fake trainer connects")
	var until: int = Time.get_ticks_msec() + 5000
	while not orqwa.trainer_connected() and Time.get_ticks_msec() < until:
		await process_frame
	_check(orqwa.trainer_connected(), "the trainer says it is connected")
	_check(
		devices.icon == UiIcons.texture("dot", 10, UiTheme.SUCCESS),
		"a connected device turns the devices' point green"
	)
	home = start.get("_home")
	hero = home.get("_hero")
	ride = hero.find_children("*", "Button", true, false)[0]
	var began: int = Time.get_ticks_msec()
	ride.pressed.emit()
	await _settle()
	_check(
		detail.visible and tabs.current_tab == StartPage.Tab.COURSES,
		"Ride opens its route and asks to ride"
	)
	var screen: Control = main.get_node("RideScreen")
	until = Time.get_ticks_msec() + 90000
	while not screen.visible and Time.get_ticks_msec() < until:
		await process_frame
	_check(
		screen.visible, "the ride starts by itself: waited %d ms" % (Time.get_ticks_msec() - began)
	)
	if screen.visible:
		orqwa.finish_ride()
	main.free()
	if not _failed:
		print("HOME SMOKE TEST PASSED")
	quit(1 if _failed else 0)


func _cards(orqwa: OrqwaApp) -> Array:
	var library: Dictionary = orqwa.course_library({})
	var cards: Array = []
	var groups: Array = library.get("groups", [])
	for group: Dictionary in groups:
		var listed: Array = group.get("courses", [])
		for card: Dictionary in listed:
			cards.append(card)
	return cards


## The route the home's big card should hold: continued first, else ridden last, else the first.
func _spotlight_name(orqwa: OrqwaApp) -> String:
	var best: String = ""
	var best_rank: float = -2.0
	for card: Dictionary in _cards(orqwa):
		var routes: Array = card.get("routes", [])
		var pool: Array = routes if not routes.is_empty() else [card]
		for course: Dictionary in pool:
			var ridden: Variant = course.get("last_ridden_unix_s", null)
			var stamp: float = -1.0
			if ridden != null:
				var when: float = ridden
				stamp = when
			var rank: float = stamp
			if course.get("in_progress", false):
				rank = 1.0e12 + stamp
			if rank > best_rank:
				best_rank = rank
				best = course.get("name", "")
	return best


func _labels(node: Node) -> Array[String]:
	var texts: Array[String] = []
	for label: Node in node.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	return texts


func _settle() -> void:
	for i: int in range(8):
		await process_frame


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("HOME SMOKE TEST FAILED: " + what)
