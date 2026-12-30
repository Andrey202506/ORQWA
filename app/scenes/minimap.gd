class_name Minimap
extends Control
## The map around the rider, heading up. "+" and "−" zoom it in and out: from the nearest view,
## a few tens of metres of road ahead, through wider ones, to the whole route, north up
## (решение от 29.12). The profile beside it shows the same stretch of road ahead.
##
## The map itself (land, rivers, roads and the route) is drawn once at the view's scale and then
## only moved and turned as the rider goes: drawing a city's thousands of lines anew every frame
## held whole courses to ten frames a second. The lines are one mesh: drawn each as a polyline,
## every one stayed a draw call of its own in every frame (a world's own map of 27,000 roads and
## streams, 9,800 calls a frame, a third of the frame on every preset alike). The rider, ghost
## and north mark are drawn over it every frame.

## A simulated ride's rider should jump to `position_m` (metres east/north of the start, #53).
signal jump_requested(position_m: Vector2)
## The view was zoomed: the profile beside the map shows the same stretch of road ahead.
signal view_changed

const PADDING: float = 24.0
## How far ahead of the rider the map shows, in metres, from the nearest view (±10 m, as decided
## on 29.12) to the widest; the step past the widest fits the whole route, north up (29.12).
const ZOOMS: Array[float] = [10.0, 25.0, 50.0, 100.0, 200.0, 400.0, 800.0, 1600.0, 3200.0]
## The zoom a ride starts with: 400 m of road ahead.
const DEFAULT_ZOOM: int = 5
const ZOOM_BUTTON: float = 30.0
const ZOOM_GAP: float = 6.0
const ZOOM_MARGIN: float = 8.0
const TRACK_COLOR: Color = Color(1.0, 0.56, 0.2)
const START_COLOR: Color = Color(0.3, 0.8, 0.45)
const FINISH_COLOR: Color = Color(0.92, 0.3, 0.3)

## Clicks jump the rider there (simulated rides).
var jumpable: bool = false:
	set(value):
		jumpable = value
		tooltip_text = tr("Click: jump there") if value else ""

## Metres east/north of the route start.
var _ghost: Vector2 = Vector2.ZERO
var _ghost_shown: bool = false
var _peers: Array[Dictionary] = []
var _track: PackedVector2Array = PackedVector2Array()
## The rider's segments' stretches of the track (R304), on its grid.
var _segments: Array[PackedVector2Array] = []
## The track's extent, for the whole-route view.
var _bounds: Rect2 = Rect2()
var _rider: Vector2 = Vector2.ZERO
## Direction of travel, radians clockwise from north.
var _heading: float = 0.0
## The land around the whole route, its rivers and roads over it, then the corridor in detail.
var _land: ArrayMesh
var _lines: Array[Dictionary] = []
## The lines as ribbons at `_map_scale`, one mesh (`_ribbons`).
var _line_mesh: ArrayMesh
var _corridor: ArrayMesh
var _background: Color = Color(0.15, 0.17, 0.16)
## The zoom shown: an index into [constant ZOOMS]; `_whole` fits the whole route instead.
var _zoom: int = DEFAULT_ZOOM
var _whole: bool = false
## The map, drawn in metres scaled by `_map_scale`: scaled when drawn rather than by the layer,
## so lines keep their widths in pixels. Each frame only moves and turns the layer.
var _map: Node2D = Node2D.new()
var _map_scale: Transform2D = Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
## The rider, ghost, north mark and caption over the map.
var _marks: Node2D = Node2D.new()
var _zoom_in: Button = Button.new()
var _zoom_out: Button = Button.new()


func set_track(track: PackedVector2Array) -> void:
	_track = track
	_bounds = Rect2(_track[0], Vector2.ZERO) if not _track.is_empty() else Rect2()
	for point: Vector2 in _track:
		_bounds = _bounds.expand(point)
	_redraw_map()


## Marks the rider's segments (`OrqwaApp.segments()`, R304) in their colour over the route.
func set_segments(segments: Array) -> void:
	_segments.clear()
	for segment: Dictionary in segments:
		var stretch: PackedVector2Array = segment.get("track", PackedVector2Array())
		if stretch.size() >= 2:
			_segments.append(stretch)
	_redraw_map()


## Takes the maps from `OrqwaApp.minimap_mesh()`.
func set_map(map: Dictionary) -> void:
	_land = null
	_lines.clear()
	_corridor = null
	if not map.is_empty():
		_background = map["background"]
		var land: Dictionary = map["land"]
		_land = _mesh(land)
		var lines: Array = map["lines"]
		_lines.assign(lines)
		var corridor: Dictionary = map["corridor"]
		_corridor = _mesh(corridor)
	queue_redraw()
	_redraw_map()


## The ghost's position in metres east/north of the start, or hides it with `visible` false.
func set_ghost(position_m: Vector2, visible_on_map: bool) -> void:
	_ghost = position_m
	_ghost_shown = visible_on_map
	_marks.queue_redraw()


func set_rider(position_m: Vector2, heading: float) -> void:
	_rider = position_m
	_heading = heading
	_place_map()


## Marks the current authenticated group riders without rebuilding the background map.
func set_group_riders(peers: Array) -> void:
	_peers.assign(peers)
	_marks.queue_redraw()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	jumpable = jumpable
	add_child(_map)
	add_child(_marks)
	_map.draw.connect(_draw_map)
	_marks.draw.connect(_draw_marks)
	resized.connect(_redraw_map)
	_build_zoom()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	# In a simulated ride a click jumps there.
	if jumpable:
		jump_requested.emit(_view().affine_inverse() * click.position)
	accept_event()


## The map's "+" and "−" (решение от 29.12): in its corner, white marks on the dark of the ride.
func _build_zoom() -> void:
	var size_px: float = ZOOM_BUTTON
	var out_left: float = -(ZOOM_MARGIN + size_px * 2.0 + ZOOM_GAP)
	_zoom_out = _zoom_button(
		"minus",
		tr("Zoom out"),
		Vector2(out_left, -(ZOOM_MARGIN + size_px)),
		Vector2(out_left + size_px, -ZOOM_MARGIN)
	)
	_zoom_out.pressed.connect(zoom_out)
	_zoom_in = _zoom_button(
		"plus",
		tr("Zoom in"),
		Vector2(-(ZOOM_MARGIN + size_px), -(ZOOM_MARGIN + size_px)),
		Vector2(-ZOOM_MARGIN, -ZOOM_MARGIN)
	)
	_zoom_in.pressed.connect(zoom_in)
	_refresh_zoom()


func _zoom_button(icon: String, tooltip: String, from: Vector2, to: Vector2) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tooltip
	button.icon = UiIcons.texture(icon, 16, UiTheme.RIDE_TEXT)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_color_override("icon_disabled_color", Color(UiTheme.RIDE_TEXT, 0.35))
	var plate: StyleBoxFlat = UiTheme.box(Color(UiTheme.PANEL, 0.85), 9, 0, 0)
	plate.set_border_width_all(1)
	plate.border_color = Color(1, 1, 1, 0.12)
	var hover: StyleBoxFlat = plate.duplicate()
	hover.bg_color = Color(UiTheme.PANEL.lightened(0.25), 0.9)
	var pressed: StyleBoxFlat = plate.duplicate()
	pressed.bg_color = Color(UiTheme.INFO, 0.85)
	var off: StyleBoxFlat = plate.duplicate()
	off.bg_color = Color(UiTheme.PANEL, 0.4)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBoxFlat = plate
		if state == "hover":
			style = hover
		elif state in ["pressed", "hover_pressed"]:
			style = pressed
		elif state == "disabled":
			style = off
		button.add_theme_stylebox_override(state, style)
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = from.x
	button.offset_top = from.y
	button.offset_right = to.x
	button.offset_bottom = to.y
	add_child(button)
	return button


## One step closer: from the whole route back to the widest view, then each nearer one.
func zoom_in() -> void:
	if _whole:
		_whole = false
	elif _zoom > 0:
		_zoom -= 1
	else:
		return
	_zoom_changed()


## One step wider: each zoom out to the widest, then the whole route.
func zoom_out() -> void:
	if _whole:
		return
	if _zoom < ZOOMS.size() - 1:
		_zoom += 1
	else:
		_whole = true
	_zoom_changed()


## The "+" stops at the nearest view, the "−" at the whole route.
func _refresh_zoom() -> void:
	_zoom_out.disabled = _whole
	_zoom_in.disabled = not _whole and _zoom == 0


func _zoom_changed() -> void:
	_refresh_zoom()
	_redraw_map()
	view_changed.emit()


## Whether the map shows the whole route, north up; false for the zooms that follow the rider.
func whole() -> bool:
	return _whole


## How much road ahead of the rider the map shows now, in metres; negative for the whole route.
func ahead_m() -> float:
	return -1.0 if _whole else ZOOMS[_zoom]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _background)


## Draws the map again at the view's current scale, after the map, the track, the view or the
## size changed.
func _redraw_map() -> void:
	_map_scale = Transform2D().scaled(_view().get_scale())
	_line_mesh = _ribbons(_lines, _map_scale)
	_map.queue_redraw()
	_place_map()


## The lines (`points` in metres, `width` in pixels, `color`) as one mesh of ribbons, scaled by
## `scale` into pixels: a quad a segment, each reaching half a width past its ends so the
## joins close; null without lines.
static func _ribbons(lines: Array[Dictionary], scale: Transform2D) -> ArrayMesh:
	if lines.is_empty() or is_zero_approx(scale.x.x):
		return null
	var vertices: PackedVector2Array = PackedVector2Array()
	var colours: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	for line: Dictionary in lines:
		var metres: PackedVector2Array = line["points"]
		var points: PackedVector2Array = scale * metres
		var width: float = line["width"]
		var half: float = width / 2.0
		var colour: Color = line["color"]
		for segment: int in points.size() - 1:
			var along: Vector2 = points[segment + 1] - points[segment]
			var length: float = along.length()
			if length < 0.01:
				continue
			along /= length
			var side: Vector2 = Vector2(-along.y, along.x) * half
			var from: Vector2 = points[segment] - along * half
			var to: Vector2 = points[segment + 1] + along * half
			var first: int = vertices.size()
			vertices.append_array(
				PackedVector2Array([from + side, to + side, to - side, from - side])
			)
			colours.append_array(PackedColorArray([colour, colour, colour, colour]))
			indices.append_array(
				PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3])
			)
	if vertices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Moves and turns the map drawn at `_map_scale` to where the view has it now: the view is that
## scale followed by a turn and a shift, which leave the lines as they were drawn.
func _place_map() -> void:
	_marks.queue_redraw()
	if is_zero_approx(_map_scale.x.x):
		return
	_map.transform = _view() * _map_scale.affine_inverse()


func _draw_map() -> void:
	if is_zero_approx(_map_scale.x.x):
		return
	if _land != null:
		_map.draw_mesh(_land, null, _map_scale)
	if _line_mesh != null:
		_map.draw_mesh(_line_mesh, null)
	if _corridor != null:
		_map.draw_mesh(_corridor, null, _map_scale)
	if _track.size() >= 2:
		var track: PackedVector2Array = _map_scale * _track
		_map.draw_polyline(track, Color(0, 0, 0, 0.35), 6.0, true)
		_map.draw_polyline(track, TRACK_COLOR, 3.5, true)
		for stretch: PackedVector2Array in _segments:
			_map.draw_polyline(_map_scale * stretch, Color(0, 0, 0, 0.5), 8.0, true)
			_map.draw_polyline(_map_scale * stretch, UiTheme.SEGMENT_COLOR, 4.5, true)
		_map.draw_circle(track[0], 5.0, START_COLOR)
		_map.draw_circle(track[track.size() - 1], 5.0, FINISH_COLOR)


func _draw_marks() -> void:
	var view: Transform2D = _view()
	for peer: Dictionary in _peers:
		if not peer.has("x"):
			continue
		var id: int = peer["id"]
		var east: float = peer["x"]
		var north: float = peer["y"]
		var position: Vector2 = view * Vector2(east, north)
		_marks.draw_circle(position, 6.0, Color(0, 0, 0, 0.35))
		_marks.draw_circle(position, 4.5, UiTheme.group_color(id))
	if _ghost_shown:
		_marks.draw_circle(view * _ghost, 6.0, Color(0, 0, 0, 0.35))
		_marks.draw_circle(view * _ghost, 4.5, UiTheme.GHOST_COLOR)
	_draw_rider(view * _rider, _heading if _whole else 0.0)
	if not _whole:
		_draw_north(view)


## Coloured triangles `{vertices, colors}` as a mesh; null without any.
static func _mesh(triangles: Dictionary) -> ArrayMesh:
	var vertices: PackedVector2Array = triangles["vertices"]
	if vertices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = triangles["colors"]
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## An arrow pointing in the direction of travel (`angle` clockwise from screen up).
func _draw_rider(center: Vector2, angle: float) -> void:
	var tip: Vector2 = Vector2(0, -11).rotated(angle)
	var left: Vector2 = Vector2(-7, 8).rotated(angle)
	var right: Vector2 = Vector2(7, 8).rotated(angle)
	var notch: Vector2 = Vector2(0, 4).rotated(angle)
	var arrow: PackedVector2Array = PackedVector2Array(
		[center + tip, center + right, center + notch, center + left]
	)
	_marks.draw_circle(center, 14.0, Color(0, 0, 0, 0.25))
	_marks.draw_colored_polygon(arrow, Color.WHITE)
	_marks.draw_polyline(arrow + PackedVector2Array([center + tip]), UiTheme.INFO, 1.5, true)


## A small "N" at the edge showing where north is in the rotated close view.
func _draw_north(view: Transform2D) -> void:
	var north: Vector2 = (view.basis_xform(Vector2(0, 1))).normalized()
	var center: Vector2 = size / 2.0
	var position: Vector2 = center + north * (minf(size.x, size.y) / 2.0 - 18.0)
	_marks.draw_circle(position, 10.0, Color(0, 0, 0, 0.45))
	var font: Font = get_theme_default_font()
	_marks.draw_string(
		font, position + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE
	)


## Map metres to control pixels: heading up around the rider with `ahead_m()` of road above them
## (the rider stands a little below the middle, so more of the road ahead shows), or the whole
## route north up.
func _view() -> Transform2D:
	if _whole and _track.size() >= 2:
		var extent: Vector2 = _bounds.size.max(Vector2(1, 1))
		var available: Vector2 = size - Vector2(PADDING, PADDING) * 2.0
		var fit: float = minf(available.x / extent.x, available.y / extent.y)
		return (
			Transform2D()
			. translated(-_bounds.get_center())
			. scaled(Vector2(fit, -fit))
			. translated(size / 2.0)
		)
	var ahead_px: float = size.y / 2.0 + size.y * 0.15
	var scale_px: float = ahead_px / maxf(ZOOMS[_zoom], 1.0)
	# Turning the map by the heading (counter-clockwise in map space) puts travel at the top.
	return (
		Transform2D()
		. translated(-_rider)
		. rotated(_heading)
		. scaled(Vector2(scale_px, -scale_px))
		. translated(size / 2.0 + Vector2(0, size.y * 0.15))
	)
