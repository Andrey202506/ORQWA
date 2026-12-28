extends SceneTree
## Headless checks of the start page's home (R347): it opens the pages the app lands on, tells
## the week in figures and the rider in their own numbers, leads by its cards to the plan, the
## history and the group, lists the courses kept, and the header's entry into the settings is a
## round avatar with the rider's letter - still the last of the row, still named "Settings" (R83).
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
	var start: StartPage = main.get_node("StartPage")
	var orqwa: OrqwaApp = main.get_node("Orqwa")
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
	home.refresh()
	var goal: Label = home.get("_goal")
	_check(not goal.text.is_empty(), "the week is told: %s" % goal.text)
	var figures: Label = home.get("_figures")
	_check(figures.text.contains(" · "), "its load in figures: %s" % figures.text)
	var me: Label = home.get("_me")
	_check(me.text.contains("FTP"), "the rider's own figures: %s" % me.text)
	_check(
		me.text.contains("kg") or me.text.contains("lb"),
		"a mass in the units the rider rides in: %s" % me.text
	)
	var plan: Button = home.get("_plan")
	_check(not plan.text.is_empty(), "the plan for today: %s" % plan.text)
	var last: Button = home.get("_last")
	# A smoke job shares its data dir: an earlier smoke may have left a ride of its own.
	_check(not last.text.is_empty(), "the last ride is told: %s" % last.text)
	var rides: VBoxContainer = home.get("_rides")
	_check(
		rides.get_child_count() >= 1,
		"the list of rides says something: %d" % rides.get_child_count()
	)
	var group: Button = home.get("_group")
	_check(not group.text.is_empty(), "the group's state: %s" % group.text)
	plan.pressed.emit()
	await process_frame
	_check(tabs.current_tab == StartPage.Tab.WORKOUTS, "the plan's card leads to the workouts")
	group.pressed.emit()
	await process_frame
	_check(tabs.current_tab == StartPage.Tab.GROUP_RIDES, "the group's card leads to the group")
	last.pressed.emit()
	await process_frame
	_check(tabs.current_tab == StartPage.Tab.HISTORY, "the last ride's card leads to History")
	var caption: Label = home.get("_courses_caption")
	_check(caption.text.begins_with("My courses"), "the courses kept: %s" % caption.text)
	var listed: VBoxContainer = home.get("_courses")
	var kept: int = mini(orqwa.courses().size(), HomeTab.SHOWN_COURSES)
	# The list names the courses it shows, and adds the way to the rest when more are kept.
	_check(
		listed.get_child_count() == kept + (1 if orqwa.courses().size() > kept else 0),
		"so many courses listed, and the way to the rest: %d" % listed.get_child_count()
	)
	# The header's entry into the settings: round, named for what it opens, last in the row.
	var header: HBoxContainer = start.get_node("%Header")
	var entry: Button = start.get("_settings_button")
	_check(entry.get_index() == header.get_child_count() - 1, "the entry ends the header's row")
	_check(entry.tooltip_text == tr("Settings"), "it says Settings: %s" % entry.tooltip_text)
	_check(
		entry.text.length() == 1 and entry.text.to_upper() == entry.text,
		"the rider's own letter shows: %s" % entry.text
	)
	_check(entry.icon == null, "no plain cog left in the header")
	entry.pressed.emit()
	await process_frame
	var window: SettingsWindow = start.get("_settings")
	_check(window.visible, "and it opens the window of sheets")
	window.hide()
	await process_frame
	_check(not window.visible, "and closes again")
	main.free()
	if not _failed:
		print("HOME SMOKE TEST PASSED")
	quit(1 if _failed else 0)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("FAILED: " + what)
