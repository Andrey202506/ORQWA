extends SceneTree
## Headless checks of the history page (MENYU.md, этап 6, п. 1): the chosen ride stands on the
## blue of the choice with white words, the others are white with a rule under them; the
## figures are equal columns; the ride's buttons are words: Rename beside the title, Upload,
## Save file and Delete on their own line under it.
## Run: godot --headless --path app -s res://tests/history_tab_smoke.gd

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
	var tabs: TabContainer = start.get("_tabs")
	tabs.current_tab = StartPage.Tab.HISTORY
	for i: int in range(8):
		await process_frame
	var history: HistoryScreen = start.get("_history")
	var orqwa: OrqwaApp = main.get_node("Orqwa")
	var list: VBoxContainer = history.get("_list")
	_check(
		list.get_child_count() == orqwa.history().size(),
		"a row per ride: %d of %d" % [list.get_child_count(), orqwa.history().size()]
	)
	_check(list.get_theme_constant("separation") == 0, "the rows touch, a rule between them")
	if list.get_child_count() > 1:
		var chosen: Button = list.get_child(0) as Button
		var other: Button = list.get_child(1) as Button
		var chosen_box: StyleBoxFlat = chosen.get_theme_stylebox("pressed") as StyleBoxFlat
		var other_box: StyleBoxFlat = other.get_theme_stylebox("normal") as StyleBoxFlat
		_check(chosen.button_pressed and not other.button_pressed, "the first ride is chosen")
		_check(
			chosen_box != null and chosen_box.bg_color.is_equal_approx(UiTheme.INFO),
			(
				"the chosen ride is the blue of the choice: %s"
				% [chosen_box.bg_color if chosen_box != null else "none"]
			)
		)
		_check(
			(
				chosen.get_theme_color("font_pressed_color").is_equal_approx(Color.WHITE)
				and chosen.get_theme_color("font_hover_pressed_color").is_equal_approx(Color.WHITE)
			),
			"its words are white"
		)
		_check(
			(
				other_box != null
				and other_box.bg_color.is_equal_approx(UiTheme.CARD)
				and other_box.border_width_bottom == 1
			),
			"the other rides are white with a rule under each"
		)
		_check(
			chosen_box != null and chosen_box.border_width_bottom >= 1,
			"the chosen row keeps the rule too"
		)
	var stats: ReflowGrid = history.get("_stats")
	var cells: Array = stats.get_children()
	_check(
		cells.size() >= 6 and stats.columns == 6,
		"the figures stand in six columns: %d, %d" % [cells.size(), stats.columns]
	)
	var first: Control = cells[0]
	var equal: bool = true
	for node: Node in cells:
		var cell: Control = node as Control
		if absf(cell.size.x - first.size.x) > 1.0:
			equal = false
	_check(equal, "the columns are equal: %.1f" % first.size.x)
	var title: EditableTitle = history.get("_title")
	var pencil: Button = title.get("_button")
	_check(pencil.text == "Rename" and pencil.icon != null, "Rename stands beside the title")
	var upload: MenuButton = history.get("_upload_button")
	var export_button: Button = history.get("_export_button")
	var delete_button: Button = history.get("_delete_button")
	_check(upload.text == "Upload" and upload.icon != null, "Upload is a word: %s" % upload.text)
	_check(
		export_button.text == "Save file" and export_button.icon != null,
		"Save file is a word: %s" % export_button.text
	)
	_check(
		delete_button.text == "Delete" and delete_button.icon != null,
		"Delete is a word: %s" % delete_button.text
	)
	var buttons: Array[Button] = [upload, export_button, delete_button]
	for button: Button in buttons:
		_check(
			is_equal_approx(
				button.get_global_rect().position.y, buttons[0].get_global_rect().position.y
			),
			"%s stands on the ride's buttons line: %s" % [button.text, button.get_global_rect()]
		)
		_check(
			button.get_global_rect().position.y >= title.get_global_rect().end.y,
			"%s stands under the title: %s" % [button.text, button.get_global_rect()]
		)
	var garmin: GarminHint = history.get("_garmin")
	var garmin_link: LinkButton = null
	if garmin != null:
		for node: Node in garmin.find_children("*", "LinkButton", true, false):
			garmin_link = node
	_check(
		(
			garmin != null
			and garmin.is_visible_in_tree()
			and garmin_link != null
			and garmin_link.text == "https://connect.garmin.com/modern/import-data"
			and garmin_link.uri == "https://connect.garmin.com/modern/import-data"
			and not garmin_link.has_theme_color_override("font_color")
			and garmin_link.get_theme_color("font_color") == UiTheme.LINK
			and garmin.get_global_rect().position.y >= export_button.get_global_rect().end.y - 0.5
		),
		"a Garmin Connect hint stands under Save file, with the import page"
	)
	var back: Button = history.get("_back")
	var back_row: Control = history.get("_back_row")
	_check(
		not back.is_visible_in_tree() and not back_row.visible,
		"the History tab has no Back: its page is a tab of the start page"
	)
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	await process_frame
	_check(TranslationServer.translate("Rename") == "Переименовать", "Russian Rename")
	_check(TranslationServer.translate("Upload") == "Выгрузить", "Russian Upload")
	_check(TranslationServer.translate("Save file") == "Сохранить файл", "Russian Save file")
	_check(TranslationServer.translate("Delete") == "Удалить", "Russian Delete")
	TranslationServer.set_locale(before)
	main.free()
	if not _failed:
		print("HISTORY TAB SMOKE TEST PASSED")
	quit(1 if _failed else 0)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("HISTORY TAB SMOKE TEST FAILED: " + what)
