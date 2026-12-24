extends SceneTree
## Headless checks of the ride's dock: the tools that were the ride bar (#189), the camera's row
## of the 3D view (R276) and the corner's row of the menu and the effort's steps (R346), laid one
## over the other by one container (24.12, п. 10). The questions are the bar's own: the icons with
## their tooltips, the simulation's speeds, the chevron that folds the tools away and back, and
## now the standing of the rows - a row must not lie over a row.
## Run: godot --headless --path app -s res://tests/ride_dock_smoke.gd

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _fold_and_speeds()
	await _rows_stacked()
	if not _failed:
		print("RIDE DOCK SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## The ride view's controls (#189): icons with tooltips, the simulation's speeds when
## simulating, and a chevron that folds the tools away and back. Moved out of `ui_smoke` whole
## when the ride bar became the ride's dock (24.12, п. 10); the asks are the same.
func _fold_and_speeds() -> void:
	var screen: Control = Control.new()
	screen.size = Vector2(1024, 640)
	screen.theme = UiTheme.build()
	root.add_child(screen)
	var dock: RideDock = RideDock.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	dock.grow_horizontal = Control.GROW_DIRECTION_END
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	screen.add_child(dock)
	var tools: Control = dock.get("_tools")
	# The tools sit in their own panel inside the dock: folding shrinks that panel to the
	# chevron, while the corner's row of the menu stays where it is (24.12, п. 10).
	var tools_panel: PanelContainer = dock.get("_tools_panel")
	for button: Button in [
		dock.get("_settings"), dock.get("_overlay"), dock.get("_fullscreen"), dock.get("_fold")
	]:
		_check(
			button.icon != null and not button.tooltip_text.is_empty(),
			"an icon with a tooltip: %s" % button.tooltip_text
		)
		# The button is laid out with its normal box; another inset on hover pushed the icon
		# onto its neighbour.
		var inset: Vector2 = button.get_theme_stylebox("normal").get_minimum_size()
		_check(
			(
				button.get_theme_stylebox("hover").get_minimum_size() == inset
				and button.get_theme_stylebox("pressed").get_minimum_size() == inset
			),
			"the icon stays in place on hover and press: %s" % button.tooltip_text
		)
	_check(UiIcons.texture("cog").get_width() == RideDock.ICON, "icons drawn at their size")
	var folds: Array[bool] = []
	dock.folded_changed.connect(func(folded: bool) -> void: folds.append(folded))
	var fold: Button = dock.get("_fold")
	for simulating: bool in [false, true]:
		dock.set_simulating(simulating)
		await process_frame
		await process_frame
		var expanded: Vector2 = tools_panel.size
		var corner: Vector2 = tools_panel.position + Vector2(0, tools_panel.size.y)
		folds.clear()
		fold.pressed.emit()
		await process_frame
		await process_frame
		_check(dock.folded and not tools.visible and folds == [true], "folded away: %s" % [folds])
		var inset: Vector2 = tools_panel.get_theme_stylebox("panel").get_minimum_size()
		_check(
			tools_panel.size.is_equal_approx(fold.size + inset), "folded: only room for the chevron"
		)
		_check(
			(tools_panel.position + Vector2(0, tools_panel.size.y)).is_equal_approx(corner),
			(
				"folding keeps the bottom-left corner: %s, expected %s"
				% [tools_panel.position + Vector2(0, tools_panel.size.y), corner]
			)
		)
		fold.pressed.emit()
		await process_frame
		await process_frame
		_check(not dock.folded and tools.visible and folds == [true, false], "unfolded again")
		_check(
			tools_panel.size.is_equal_approx(expanded), "unfolding restores room for every control"
		)
	dock.set_simulating(false)
	var speeds: Control = dock.get("_simulation")
	_check(not speeds.visible, "no speeds unless simulating")
	dock.set_simulating(true)
	var chosen: Array[float] = []
	dock.speed_chosen.connect(func(scale: float) -> void: chosen.append(scale))
	var buttons: Array[Button] = dock.get("_speed_buttons")
	buttons[2].pressed.emit()
	_check(speeds.visible and chosen == [5.0], "a speed chosen: %s" % [chosen])
	dock.show_speed(10.0)
	_check(
		buttons[3].button_pressed and not buttons[2].button_pressed, "the speed in effect is marked"
	)
	dock.show_back(true)
	var back: Button = dock.get("_back")
	_check(back.visible and back.tooltip_text == "Back", "the way back shows")
	var pause: Button = dock.get("_pause")
	var pausing: Texture2D = pause.icon
	dock.show_paused(true)
	_check(pause.icon != pausing and pause.tooltip_text != "", "paused: play to go on")
	screen.free()


## The rows of the dock stand one over the other in the smallest window the layouts are made
## for, and nothing lies on anything (22.12, п. 10 - on the 3D track the camera's row used to
## lean over the corner's steps, and the corner was pushed up by hand).
func _rows_stacked() -> void:
	var screen: Control = Control.new()
	screen.size = Vector2(1176, 660)
	screen.theme = UiTheme.build()
	root.add_child(screen)
	var dock: RideDock = RideDock.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	dock.grow_horizontal = Control.GROW_DIRECTION_END
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	screen.add_child(dock)
	dock.show_camera(true)
	dock.awake = true
	dock.set_simulating(true)
	for frame: int in range(3):
		await process_frame
	var corner_row: Control = dock.get("_corner")
	var camera_panel: PanelContainer = dock.get("_camera_panel")
	var tools_panel: PanelContainer = dock.get("_tools_panel")
	for pair: Array in [[corner_row, camera_panel], [camera_panel, tools_panel]]:
		var above: Control = pair[0]
		var below: Control = pair[1]
		_check(
			not above.get_rect().intersects(below.get_rect()),
			(
				"the %s row and the %s row do not overlap: %s, %s"
				% [above.get_class(), below.get_class(), above.get_rect(), below.get_rect()]
			)
		)
		_check(
			above.get_rect().end.y <= below.get_rect().position.y + 1.0,
			(
				"the %s row stands above the %s row: %s, %s"
				% [above.get_class(), below.get_class(), above.get_rect(), below.get_rect()]
			)
		)
	_check(
		tools_panel.get_rect().end.y <= screen.size.y,
		(
			"the dock keeps to the window's floor: %s of %s"
			% [tools_panel.get_rect().end.y, screen.size.y]
		)
	)
	_check(
		corner_row.get_rect().position.x >= 0.0,
		"the corner's row is in the window: %s" % corner_row.get_rect()
	)
	screen.free()


func _check(condition: bool, what: String) -> void:
	if not condition:
		push_error("RIDE DOCK SMOKE TEST FAILED: " + what)
		_failed = true
