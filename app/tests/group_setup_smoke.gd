extends SceneTree
## Headless checks of the group page's start cards (MENYU.md, этап 5, п. 5): "Start" and "Join"
## are two cards of one size, their buttons on one line, and the join card asks to join the
## friends rather than to "add" them.
## Run: godot --headless --path app -s res://tests/group_setup_smoke.gd

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var app: OrqwaApp = OrqwaApp.new()
	root.add_child(app)
	var tab: GroupRidesTab = GroupRidesTab.new()
	tab.bind(app)
	root.add_child(tab)
	tab.size = Vector2(1440.0, 500.0)
	for i: int in range(6):
		await process_frame
	var setup: BoxContainer = tab.get("_setup")
	_check(setup.visible and setup.get_child_count() == 2, "two cards sit in the group's setup")
	var first: Control = setup.get_child(0)
	var second: Control = setup.get_child(1)
	_check(
		absf(first.size.x - second.size.x) <= 0.5 and absf(first.size.y - second.size.y) <= 0.5,
		"the cards are the same size: %s and %s" % [first.size, second.size]
	)
	var buttons: Array[Button] = []
	for node: Node in setup.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.is_visible_in_tree() and button.text in ["Create a ride", "Join"]:
			buttons.append(button)
	_check(buttons.size() == 2, "a button in each card: %d" % buttons.size())
	if buttons.size() == 2:
		_check(
			(
				absf(
					(
						buttons[0].get_global_rect().position.y
						- buttons[1].get_global_rect().position.y
					)
				)
				<= 0.5
			),
			(
				"the two buttons stand on one line: %s, %s"
				% [buttons[0].get_global_rect(), buttons[1].get_global_rect()]
			)
		)
		_check(
			(
				absf(buttons[0].size.y - buttons[1].size.y) <= 0.5
				and absf(buttons[0].size.x - buttons[1].size.x) <= 0.5
			),
			"and are the same size: %s, %s" % [buttons[0].size, buttons[1].size]
		)
	var titles: Array[Label] = []
	for node: Node in setup.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.text in ["Start a group ride", "Join friends"]:
			titles.append(label)
	_check(titles.size() == 2, "each card is named: %d" % titles.size())
	if titles.size() == 2:
		_check(
			(
				titles[0].get_theme_font_size("font_size")
				== titles[1].get_theme_font_size("font_size")
			),
			"the two names are one size"
		)
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	await process_frame
	_check(
		TranslationServer.translate("Join friends") == "Присоединиться к друзьям",
		"the join card asks to join the friends: %s" % TranslationServer.translate("Join friends")
	)
	TranslationServer.set_locale(before)
	tab.free()
	app.free()
	if not _failed:
		print("GROUP SETUP SMOKE TEST PASSED")
	quit(1 if _failed else 0)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("GROUP SETUP SMOKE TEST FAILED: " + what)
