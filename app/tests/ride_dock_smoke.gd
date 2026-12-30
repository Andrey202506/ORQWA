extends SceneTree
## Headless checks of the ride's panel of actions (22.12, п. 10): the panel at the bottom center
## that hides itself behind an arrow, the single orange word left in the corner, the cells with
## their words under the marks, and the standing of the ride's blocks - a panel, an arrow, the
## metrics, the map, the profile and the group's cards must not lie over one another in the
## windows the layouts are made for (1176×660, 1920×1080, 3840×2160), with the panel up and away,
## in a plain ride, in a workout and in a group.
## Run: godot --headless --path app -s res://tests/ride_dock_smoke.gd

const MAIN_SCENE: String = "res://scenes/main.tscn"
## The windows the layouts are made for (22.12, п. 10).
const WINDOWS: Array[Vector2i] = [Vector2i(1176, 660), Vector2i(1920, 1080), Vector2i(3840, 2160)]

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# The words the checks ask for are the sources the widgets store; the CI's display runs in
	# the plain locale, so the suite fixes it and stays the same on a Russian desktop. Where the
	# suite asks the Russian speech, it sets `ru` there and puts the fixed one back.
	TranslationServer.set_locale("en")
	await _panel_and_arrow()
	await _cells_of_the_panel()
	await _rides_and_windows()
	if not _failed:
		print("RIDE DOCK SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## A screen of the window's size with a dock of the ride's own in it.
func _screen(size: Vector2i) -> Control:
	var screen: Control = Control.new()
	screen.size = Vector2(size.x, size.y)
	screen.theme = UiTheme.build()
	root.add_child(screen)
	await process_frame
	return screen


## The panel is away at the first, the arrow shows, and the arrow, the strip and the key of the
## ride all open and shut it (п. 10).
func _panel_and_arrow() -> void:
	var screen: Control = await _screen(Vector2i(1176, 660))
	var dock: RideDock = RideDock.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dock)
	await process_frame
	await process_frame
	_check(dock.folded, "the panel rests away at the first (п. 10)")
	var panel: Control = dock.get("_panel")
	var arrow: Button = dock.get("_arrow")
	_check(not panel.visible, "its panel is out of sight")
	_check(arrow.visible and arrow.icon != null, "the arrow is what shows the panel can be called")
	_check(not dock.arrow_rect().intersects(dock.panel_rect()), "the arrow keeps its room")
	dock.toggle()
	await process_frame
	_check(not dock.folded and panel.visible, "the arrow calls the panel up")
	_check(panel.get_rect().end.y <= screen.size.y, "the panel stands on the screen's floor")
	var strip: Control = dock.get("_strip")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.pressed = true
	dock._strip_input(click)
	await process_frame
	_check(dock.folded, "a click on the strip puts the panel away again")
	dock._strip_input(click)
	await process_frame
	_check(not dock.folded, "and a click on the strip calls it up")
	# The panel puts itself away five seconds after the pointer stopped moving (п. 10).
	await create_timer(RideDock.HIDE_SECONDS + 0.7).timeout
	_check(dock.folded, "the panel goes away after five quiet seconds")
	# The camera's row belongs to a world to look at, and opens from its own cell.
	var camera_cell: Control = dock.get("_camera_cell")
	var row: Control = dock.get("_camera")
	dock.set_mode(true, false, false)
	_check(not camera_cell.visible, "on a video course the camera cell has no part (п. 10)")
	dock.set_mode(false, false, false)
	_check(camera_cell.visible, "in the 3D world it has")
	var camera: Button = dock.get("_camera_button")
	camera.pressed.emit()
	await process_frame
	_check(row.visible, "the cell opens the row of turning and distance")
	camera.pressed.emit()
	await process_frame
	_check(not row.visible, "and closes it")
	screen.free()


## The cells: the mark with the word under it, and the words the kinds of ride ask for (п. 10).
func _cells_of_the_panel() -> void:
	var screen: Control = await _screen(Vector2i(1176, 660))
	var dock: RideDock = RideDock.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dock)
	dock.toggle()
	await process_frame
	await process_frame
	var words: PackedStringArray = PackedStringArray()
	var cells: HBoxContainer = dock.get("_cells")
	for cell: Node in cells.get_children():
		var box: VBoxContainer = cell as VBoxContainer
		if box == null or box.get_child_count() < 2:
			continue
		# A cell the ride does not offer now (the group's, the microphone's, the back's) stands
		# aside: its room is the collapsed one, and the ask is about the cells the rider sees.
		if not box.is_visible_in_tree():
			continue
		var mark: Button = box.get_child(0) as Button
		var word: Label = box.get_child(1) as Label
		if word == null:
			continue
		if mark != null:
			# The load cell's first part is the row of steps, not a single mark (22.12, п. 10).
			_check(mark.icon != null, "the cell of %s has its mark" % word.text)
			_check(
				word.get_global_rect().position.y > mark.get_global_rect().position.y,
				(
					"the word %s stands under the mark: %s of %s"
					% [
						word.text,
						word.get_global_rect().position.y,
						mark.get_global_rect().position.y
					]
				)
			)
		# The mark stands in the middle of its cell, over its word (24.12, запись Claude 15:15,
		# п. 6), and the load cell keeps its word on the same line as the others.
		var cell_rect: Rect2 = box.get_global_rect()
		if mark != null:
			_check(
				absf(mark.get_global_rect().get_center().x - cell_rect.get_center().x) <= 2.0,
				(
					"the mark of %s is centred in its cell: %s of %s"
					% [word.text, mark.get_global_rect().get_center().x, cell_rect.get_center().x]
				)
			)
		_check(
			absf(word.get_global_rect().get_center().x - cell_rect.get_center().x) <= 2.0,
			(
				"the word %s is centred in its cell: %s of %s"
				% [word.text, word.get_global_rect().get_center().x, cell_rect.get_center().x]
			)
		)
		_check(not word.text.is_empty(), "and its word")
		words.append(word.text)
	for asked: String in ["Pause", "Settings", "Camera", "Over windows", "Full screen", "Load"]:
		_check(asked in words, "the panel offers %s: %s" % [asked, words])
	# The kinds of ride change which cells stand, and what the two steps reach for.
	dock.set_mode(false, true, false)
	var effort_word: Label = dock.get("_effort_word")
	_check(effort_word.text == tr("Plan power"), "in a workout the steps ask the plan's power")
	dock.set_mode(false, false, false)
	_check(effort_word.text == tr("Load"), "on a ride the steps ask the load (п. 10)")
	var group_cell: Control = dock.get("_group_cell")
	var microphone_cell: Control = dock.get("_microphone_cell")
	_check(not group_cell.visible, "no group cell outside a group ride")
	dock.show_group(true)
	_check(group_cell.visible, "a group ride brings its riders")
	dock.show_microphone(true, false)
	_check(microphone_cell.visible, "and the microphone, struck while it is off")
	dock.show_group(false)
	_check(not group_cell.visible, "and both go when the ride is alone")
	# The row of the simulated ride's speeds stands above the panel, in its own row (24.12,
	# запись Claude 13:42, п. 3).
	dock.set_mode(false, false, true)
	await process_frame
	var sim_panel: Control = dock.get("_sim_panel")
	_check(sim_panel.visible, "a ride with a fake trainer shows its speeds")
	var speeds: Control = dock.get("_simulation")
	_check(
		speeds.is_visible_in_tree(),
		"the row of the speeds 1x...20x stands in its box (24.12, запись Claude 15:15, п. 3)"
	)
	var marks: int = 0
	for node: Node in speeds.get_children():
		var speed_button: Button = node as Button
		if speed_button != null and speed_button.visible:
			marks += 1
	_check(marks >= 2, "the box carries the speeds' buttons, not an empty dot: %d" % marks)
	_check(
		dock.sim_rect().end.y <= dock.panel_rect().position.y + 1.0,
		(
			"the speeds stand above the panel, not under it: %s, %s"
			% [dock.sim_rect(), dock.panel_rect()]
		)
	)
	dock.set_mode(false, false, false)
	_check(not sim_panel.visible, "and are away without one")
	# The camera's row opens upward: the cells of the first row keep their place (п. 2).
	dock.set_mode(false, false, false)
	var cells_before: Rect2 = cells.get_global_rect()
	var camera_open: Button = dock.get("_camera_button")
	camera_open.pressed.emit()
	await process_frame
	var camera_row: Control = dock.get("_camera")
	_check(camera_row.visible, "the cell opened the row of turning and distance")
	_check(
		cells.get_global_rect().is_equal_approx(cells_before),
		(
			"the cells did not jump when the row opened: %s, expected %s"
			% [cells.get_global_rect(), cells_before]
		)
	)
	_check(
		camera_row.get_global_rect().end.y <= cells.get_global_rect().position.y + 1.0,
		(
			"the camera's row opens above the cells (п. 2): %s, %s"
			% [camera_row.get_global_rect(), cells.get_global_rect()]
		)
	)
	# The row of turning and distance: the marks are big enough to be seen, the press area not
	# smaller than a thumb, and the row centred in the panel (24.12, запись Claude 15:15, п. 7).
	for cnode: Node in camera_row.get_children():
		var mark_button: Button = cnode as Button
		if mark_button == null:
			continue
		var press: Rect2 = mark_button.get_global_rect()
		_check(
			press.size.x >= 40.0 and press.size.y >= 40.0,
			"the camera row's mark has a thumb's press area: %s" % press.size
		)
	_check(
		absf(camera_row.get_global_rect().get_center().x - dock.panel_rect().get_center().x) <= 2.0,
		(
			"the camera's row stands in the middle of the panel: %s of %s"
			% [camera_row.get_global_rect().get_center().x, dock.panel_rect().get_center().x]
		)
	)
	camera_open.pressed.emit()
	await process_frame
	# The words of the cells must fit in Russian whole, without cutting and without ellipsis
	# (24.12, запись Claude 13:42, п. 4): a panel built in the Russian speech is measured.
	await _russian_fit()
	screen.free()


## The panel built while the Russian speech is on: every word of every cell fits its cell, and
## the words the rider asked for in Russian are there (22.12, п. 10; 24.12 Claude 13:42, п. 4).
func _russian_fit() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	var screen: Control = Control.new()
	screen.size = Vector2(1176, 660)
	screen.theme = UiTheme.build()
	root.add_child(screen)
	var dock: RideDock = RideDock.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dock)
	dock.toggle()
	for frame: int in range(3):
		await process_frame
	var russian: PackedStringArray = PackedStringArray()
	var cells: HBoxContainer = dock.get("_cells")
	for rnode: Node in cells.get_children():
		var rbox: VBoxContainer = rnode as VBoxContainer
		if rbox == null or rbox.get_child_count() < 2:
			continue
		if not rbox.is_visible_in_tree():
			continue
		var rword: Label = rbox.get_child(1) as Label
		if rword == null or not rword.visible:
			continue
		russian.append(rword.text)
		_check(
			rword.get_global_rect().size.x <= rbox.get_global_rect().size.x + 0.5,
			(
				"the Russian word «%s» fits its cell: %s of %s"
				% [rword.text, rword.get_global_rect().size.x, rbox.get_global_rect().size.x]
			)
		)
	for named: String in ["Нагрузка", "Поверх окон", "Весь экран", "Пауза", "Настройки"]:
		_check(named in russian, "the panel says %s in Russian: %s" % [named, [russian]])
	_check(
		dock.get_global_rect().size.x >= 1176.0 - 1.0,
		"the panel's screen is the smallest one: %s" % dock.get_global_rect().size
	)
	screen.free()
	TranslationServer.set_locale(before)


## The ride's blocks, in the windows the layouts are made for, with the panel up and away: no
## two of them lie over one another (22.12, п. 10).
func _rides_and_windows() -> void:
	for size: Vector2i in WINDOWS:
		for workout: bool in [false, true]:
			var main: Control = (load(MAIN_SCENE) as PackedScene).instantiate()
			root.add_child(main)
			root.size = size
			await process_frame
			await process_frame
			var orqwa: OrqwaApp = main.get_node("Orqwa")
			var start: StartPage = main.get_node("StartPage")
			_check(orqwa.connect_fake_trainer(180.0, 90.0), "the trainer is asked for")
			for frame: int in range(3):
				await process_frame
			# A plain ride comes to the screen with the options the ride's own panel hands over
			# (`RideOptions.options()`); a workout ride carries its plan (24.12, the local Godot
			# caught the empty dictionary asking the app for a key it never got).
			var options: Dictionary = {
				"camera": 0,
				"camera_angle": 0,
				"difficulty": 100.0,
				"flat_descents": false,
				"time": "Day",
				"weather": "Clear",
				"season": "Summer",
				"video_sound": false,
				"wind_volume": 0.0,
				"bike_volume": 75.0,
			}
			if workout:
				var plan: Dictionary = {"kind": "power", "power_w": 180.0}
				_check(orqwa.start_workout(plan, false, false), "a workout starts")
				options = {"workout": plan}
			start.ride_started.emit(options)
			await create_timer(4.0).timeout
			var ride: RideScreen = main.get_node("RideScreen")
			var dock: RideDock = ride.get("_dock")
			dock.show_group(true)
			for opened: bool in [true, false]:
				if opened:
					dock.open()
				else:
					dock.close()
				await process_frame
				await process_frame
				_stand_clear(ride, dock, size, workout, opened)
			main.free()
			await process_frame


## Every visible block of the ride, with the panel in the state asked for: the pairs are asked
## not to overlap. The panel, its arrow and the strip of the bottom are one place of the screen
## and lean on one another by design (the arrow stands in the strip, the strip runs under the
## panel and the panel takes the clicks first), so a pair of them is not asked; every part of
## the panel is asked against every block of the ride (22.12, п. 10).
func _stand_clear(
	ride: RideScreen, dock: RideDock, size: Vector2i, workout: bool, opened: bool
) -> void:
	var room: Array[Rect2] = []
	var names: Array[String] = []
	var panel: Control = dock.get("_panel")
	var words: String = (
		"%dx%d %s %s"
		% [size.x, size.y, "workout" if workout else "3D", "open" if opened else "away"]
	)
	if panel.visible:
		room.append(dock.panel_rect())
		names.append("panel")
	room.append(dock.arrow_rect())
	names.append("arrow")
	# The strip along the bottom is a live click zone: the ride's blocks keep out of it, for a
	# click there opens the panel (22.12, п. 10).
	var strip: Control = dock.get("_strip")
	room.append(strip.get_global_rect())
	names.append("strip")
	var sim: Control = dock.get("_sim_panel")
	if sim.visible:
		room.append(dock.sim_rect())
		names.append("sim")
	# The map's credits ride at the right edge and may not be covered: the license asks the line
	# to stay readable (24.12, запись Claude 15:15, п. 9).
	var credits: Label = ride.get_node("Attribution") as Label
	if credits.is_visible_in_tree():
		room.append(credits.get_global_rect())
		names.append("credits")
		# The license asks the whole line to be readable: nothing clipped, and every wrapped
		# line of it has room in the band (24.12, запись Claude 16:20, п. 1).
		_check(not credits.clip_text, "the credits are not cut off")
		var lines_need: float = credits.get_combined_minimum_size().y
		_check(
			credits.get_global_rect().size.y + 1.0 >= lines_need,
			(
				"the credits show all their lines: %s of %s"
				% [credits.get_global_rect().size.y, lines_need]
			)
		)
	var corner: Control = ride.get("_menu_button")
	room.append(corner.get_global_rect())
	names.append("menu")
	for block: Array in [["$HudColumn", "metrics"], ["%Minimap", "map"], ["%Profile", "profile"]]:
		var node: Node = ride.get_node_or_null(str(block[0]))
		var control: Control = node as Control
		if control == null:
			continue
		var panel_of_block: Node = control.get_parent()
		var box: Control = panel_of_block as Control
		if box == null or not control.is_visible_in_tree():
			continue
		room.append(box.get_global_rect())
		names.append(str(block[1]))
	# The wind dial stands at the right, under the map and the profile (решение от 29.12): it keeps
	# out of the dock and the menu too (VETER-I-SINHRONIZACIYA.md, 24.12: «в окне 1176×660 не
	# заходит на кнопку „Меню“»).
	var rose: Control = ride.get("_wind_rose")
	if rose != null and rose.is_visible_in_tree():
		room.append(rose.get_global_rect())
		names.append("wind rose")
		_check(
			rose.get_parent() == ride.get_node("%RightColumn"),
			"the wind dial stands at the right, under the map and the profile"
		)
	# The group's cards stand in a dialog window of their own (`AcceptDialog`, a window, not a
	# block laid out on the ride screen), and a dialog is meant to cover the ride: its room is
	# asked in the group's suites, not here (24.12, запись Claude 14:50).
	for i: int in range(room.size()):
		for j: int in range(i + 1, room.size()):
			var parts: Array[String] = ["panel", "arrow", "strip", "sim"]
			if names[i] in parts and names[j] in parts:
				continue
			_check(
				not room[i].intersects(room[j]),
				(
					"%s: the %s lies over the %s: %s, %s"
					% [words, names[i], names[j], room[i], room[j]]
				)
			)


func _check(condition: bool, what: String) -> void:
	if not condition:
		push_error("RIDE DOCK SMOKE TEST FAILED: " + what)
		_failed = true
