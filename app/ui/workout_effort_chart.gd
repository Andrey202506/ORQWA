class_name WorkoutEffortChart
extends WorkoutChart
## A structured workout's steps with an effort the rider sets by hand (R345): the same blocks as
## `WorkoutChart`, drawn at the chosen effort, a tip of watts and time wherever the pointer
## rests on a step, and an orange line at the rider's FTP that drags up and down. The line is the
## effort of the whole workout, as the market's leading app draws it: at 100 % the steps ask what
## the plan says; higher asks more of every step, and the watts the steps ask are shown as they
## will be held.
##
## The FTP of the profile is not touched here: it is the rider's own figure, on the Rider sheet.
## A ride that finds a better one offers it when it ends (R345).

## The effort changed by a drag; the steps' targets follow it.
signal effort_changed(effort: float)

## The effort the whole workout is ridden at: 1.0 as the plan says.
const MIN_EFFORT: float = 0.4
const MAX_EFFORT: float = 1.6
## The share of FTP the line stands at, and the handle's room to be grabbed.
const HANDLE_RADIUS: float = 7.0
const GRAB_ROOM: float = 12.0
var _effort: float = 1.0
var _dragging: bool = false
var _tip: Label = Label.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_VSIZE
	_tip.add_theme_font_override("font", UiTheme.font_semibold())
	_tip.add_theme_font_size_override("font_size", UiTheme.HINT)
	_tip.add_theme_color_override("font_color", UiTheme.TEXT)
	_tip.add_theme_stylebox_override(
		"normal",
		_stylebox(Color(UiTheme.CARD, 0.98), UiTheme.RADIUS_CARD, UiTheme.NEAR, UiTheme.NEAR)
	)
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	add_child(_tip)


## Draws the steps at this effort.
func watts_scale() -> float:
	return _effort


## The effort as a share of the plan: 1.0 asks exactly what the plan says.
func effort() -> float:
	return _effort


## Sets the effort without a drag, e.g. when the sheet opens.
func set_effort(effort: float) -> void:
	var chosen: float = clampf(effort, MIN_EFFORT, MAX_EFFORT)
	if absf(chosen - _effort) < 0.005:
		return
	_effort = chosen
	queue_redraw()


func _draw() -> void:
	super._draw()
	if _steps.is_empty():
		return
	var top: float = top_w()
	var y: float = size.y - _ftp_w * _effort / top * size.y
	var line: Color = UiTheme.INFO
	draw_dashed_line(Vector2(0.0, y), Vector2(size.x, y), Color(line, 0.9), 2.0, 8.0, true)
	draw_circle(Vector2(size.x - HANDLE_RADIUS - 2.0, y), HANDLE_RADIUS, Color(1, 1, 1))
	draw_circle(Vector2(size.x - HANDLE_RADIUS - 2.0, y), HANDLE_RADIUS - 2.0, Color(line, 0.95))
	var font: Font = UiTheme.font_semibold()
	var text: String = (
		"%s %d %s · %d%%" % [tr("FTP"), roundi(_ftp_w), Units.word("W"), roundi(_effort * 100.0)]
	)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(
		font,
		Vector2(maxf(size.x - width - 26.0, 0.0), y - 6.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		line
	)


func _gui_input(event: InputEvent) -> void:
	if _steps.is_empty():
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if _dragging:
			_drag(motion.position.y)
			accept_event()
			return
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
			return
		_show_tip(motion.position)
	elif event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		if click.pressed and _near_line(click.position):
			_dragging = true
			_drag(click.position.y)
			accept_event()
		elif _dragging:
			_dragging = false
			accept_event()


## The line, and its handle at the right, can be taken by a pointer that comes near them.
func _near_line(at: Vector2) -> bool:
	var y: float = _line_y()
	return (
		absf(at.y - y) <= GRAB_ROOM
		or (at.x > size.x - 2.0 * HANDLE_RADIUS - 14.0 and absf(at.y - y) <= HANDLE_RADIUS + 6.0)
	)


func _line_y() -> float:
	return size.y - _ftp_w * _effort / maxf(top_w(), 1.0) * size.y


func _drag(at_y: float) -> void:
	var top: float = maxf(top_w(), 1.0)
	var watts: float = (size.y - at_y) / size.y * top
	set_effort(watts / _ftp_w)
	effort_changed.emit(_effort)
	queue_redraw()


## A tip over the step the pointer rests on: what it asks, at this effort, and for how long.
func _show_tip(at: Vector2) -> void:
	var index: int = _step_at(at.x)
	if index < 0:
		_tip.visible = false
		return
	var step: Dictionary = _steps[index]
	var watts: Variant = step["from_w"]
	# The step's figures arrive as Variants from the core: read them as typed values, as a cast of
	# a Variant is unsafe for this project's typed-strict build.
	var all_out: bool = step.get("all_out", false)
	var asked: String = tr("All out")
	if not all_out:
		if watts == null:
			asked = tr("Free")
		else:
			var target: float = watts
			asked = tr("%d W") % roundi(target * _effort)
	var seconds: float = step["duration_s"]
	var name: String = step.get("message", "")
	if name.is_empty():
		name = tr("Step %d") % (index + 1)
	_tip.text = "%s · %s · %s" % [asked, UiTheme.duration(seconds), name]
	_tip.reset_size()
	var left: float = clampf(at.x - _tip.size.x / 2.0, 0.0, maxf(size.x - _tip.size.x, 0.0))
	_tip.position = Vector2(left, maxf(_tip.size.y * -1.0 - 4.0, 0.0))
	_tip.visible = true


## The index of the step drawn at `x`, or −1 outside the chart.
func _step_at(x: float) -> int:
	var total: float = 0.0
	for step: Dictionary in _steps:
		var step_seconds: float = step["duration_s"]
		total += step_seconds
	if total <= 0.0:
		return -1
	var start: float = 0.0
	for index: int in range(_steps.size()):
		var step_seconds: float = _steps[index]["duration_s"]
		var width: float = step_seconds / total * size.x
		if x >= start and x < start + width:
			return index
		start += width
	return -1


func _stylebox(color: Color, radius: int, horizontal: int, vertical: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	box.anti_aliasing = true
	return box
