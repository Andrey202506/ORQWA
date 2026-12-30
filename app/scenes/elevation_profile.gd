class_name ElevationProfile
extends Control
## The route's elevation profile as a clean area chart with a crisp outline and the rider's
## position: ridden part in the accent colour and the rest light, or, if the rider opts in
## (R242), coloured by gradient (R241): green descents, yellow flats and red climbs, darker the
## steeper, with the ridden part solid and the rest translucent.

## A simulated ride's rider should jump to `distance_m` along the route (#53).
signal jump_requested(distance_m: float)
## A drag across the profile marks the stretch from `start_m` to `end_m` (R304), or moves an
## end or the whole of the one marked; sent as the drag goes, so whatever shows its ends follows
## the pointer.
signal stretch_picked(start_m: float, end_m: float)
## With [member hover_segments], the pointer moved onto segment `id`, or off them (`""`).
signal segment_hovered(id: String)

## What a press on a stretchable profile takes hold of: a new stretch, an end of the one
## marked, or all of it.
enum Grab { NEW, START, END, WHOLE }

## How far the pointer moves before a press counts as a drag rather than a click.
const DRAG_PX: float = 6.0
## How near an end of the marked stretch a press takes that end.
const HANDLE_PX: float = 8.0

const PADDING: float = 2.0
## The smallest elevation range drawn, so flat routes do not look mountainous.
const MIN_RANGE_M: float = 40.0
const OUTLINE: Color = Color(1, 1, 1, 0.75)
## On the light card of a route's page the white line vanished; dark ink stands there instead
## (Claude 16:30, п. 8).
const OUTLINE_DARK: Color = Color("171723bf")
const AHEAD: Color = Color(1, 1, 1, 0.13)
## The gradient, in percent either way, drawn in the darkest shade (R241); everything in between
## spreads over the scale, so 10% climbs already read clearly red and only walls go deep red.
const STEEPEST_PERCENT: float = 25.0
## Emerald, sunny yellow and rose read as green, yellow and red but sit better on the dark UI
## than pure primaries.
const STEEP_DESCENT: Color = Color("#065f46")
const DESCENT: Color = Color("#10b981")
const FLAT: Color = Color("#fde047")
const CLIMB: Color = Color("#f43f5e")
const STEEP_CLIMB: Color = Color("#9f1239")
const RIDDEN_ALPHA: float = 0.9
## During a ride the profile is small and over the 3D world: the colours stay strong there so
## they read at a glance, with the part still ahead lighter.
const OVERLAY_RIDDEN_ALPHA: float = 0.85
const AHEAD_ALPHA: float = 0.4
## The area fades towards the bottom to this share of its opacity at the curve, so the colour
## sits on the line and the chart stays light; less so in the ride's small panel.
const FILL_FADE: float = 0.12
const OVERLAY_FILL_FADE: float = 0.35
## The outline takes the gradient colour too, barely brighter, over a faint glow: enough to
## lift the line off the area without making the chart look shiny.
const LINE_LIGHTEN: float = 0.08
const LINE_WIDTH: float = 1.5
const GLOW_WIDTH: float = 4.0
const GLOW_ALPHA: float = 0.08
const AHEAD_LINE_ALPHA: float = 0.6
## Segment shading over the profile: saved segments light enough to keep the gradient colours
## readable through them, the stretch being marked stronger so it stands out among them.
const SEGMENT_FILL_ALPHA: float = 0.35
const DRAFT_FILL_ALPHA: float = 0.5
const STRETCH_FILL_FADE: float = 0.6
## How strongly the other segments show while one is highlighted.
const DIMMED: float = 0.4
## Gradients are averaged over this much road around each point, and over a 300th of a long
## course, so neighbouring points do not flicker between colours on a few metres of noise.
const SMOOTHING_M: float = 50.0
const SMOOTHING_SHARE: float = 1.0 / 300.0
## During a ride the profile shows the road around the rider, as the map's own zoom does
## (решение от 29.12): a minimum range and a little headroom, so a short stretch shows its rise.
const MIN_WINDOW_RANGE_M: float = 4.0
const WINDOW_HEADROOM: float = 0.2
## A few seconds of road behind the rider stay inside the graph during a ride (решение от 29.12).
const BEHIND_SECONDS: float = 4.0
const BEHIND_MIN_M: float = 4.0

## With gradient colours, during a ride the part still ahead is translucent; a course view shows
## all of it solid. The ride screen's scene turns it on.
@export var shows_progress: bool = false:
	set(value):
		shows_progress = value
		_update_view()
		queue_redraw()

## The rider's choice to colour the area by gradient (R242, the profile's `gradient_colours`).
var gradient_colours: bool = false:
	set(value):
		gradient_colours = value
		queue_redraw()

## Clicks jump the rider there (simulated rides).
var jumpable: bool = false:
	set(value):
		jumpable = value
		_press_x = -1.0
		_dragging = false
		_update_mouse_filter()
		tooltip_text = tr("Click: jump there") if value else ""
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if value else CURSOR_ARROW

## Hovering a segment names it and sends [signal segment_hovered], so the page can show the
## same segment elsewhere.
var hover_segments: bool = false:
	set(value):
		hover_segments = value
		_update_mouse_filter()

## With [member jumpable], a drag marks a stretch ([signal stretch_picked]) and a click goes
## out on release, as only then is it known not to be a drag. The stretch stays on the profile
## until this ends, its ends and its middle to be dragged on.
var stretchable: bool = false:
	set(value):
		stretchable = value
		_press_x = -1.0
		_dragging = false
		if not value:
			_draft.clear()
		queue_redraw()

## `(distance m, elevation m)` points.
var _profile: PackedVector2Array = PackedVector2Array()
## Where the left button went down while stretchable, negative when it is up.
var _press_x: float = -1.0
## The press has moved far enough to be a drag.
var _dragging: bool = false
var _grab: Grab = Grab.NEW
## The marked stretch as it was when the button went down.
var _grabbed: Array[float] = []
## The stretch being marked, `[start m, end m]`, empty when none.
var _draft: Array[float] = []
var _rider_distance: float = 0.0
var _ghost_distance: float = -1.0
var _peers: Array[Dictionary] = []
## `[start m, end m, colour]` per climb.
var _climbs: Array[Array] = []
## `[start m, end m, id, name]` per segment of the rider's (R304).
var _segments: Array[Array] = []
## The segment shown above the others, `""` for none.
var _highlight: String = ""
var _hovered: String = ""
var _min_elevation: float = 0.0
var _max_elevation: float = 0.0
## The gradient colour at each profile point; the area blends between them.
var _colors: PackedColorArray = PackedColorArray()
## During a ride: how much road ahead of the rider and back the profile shows, in metres; a
## negative `_ahead_m` shows the whole route. The ride screen sets it from the map's zoom.
var _ahead_m: float = -1.0
var _behind_m: float = 0.0
## The stretch of road drawn now, in metres from the route's start: the window around the
## rider, or the whole route.
var _view_from: float = 0.0
var _view_to: float = 0.0
## The map whose zoom the profile follows during a ride, and how fast the rider is going, for
## the few seconds of road behind them that keep them inside the graph.
var _map: Minimap
var _last_distance: float = -1.0
var _last_ms: int = 0
var _speed_mps: float = 0.0


func set_profile(profile: PackedVector2Array) -> void:
	_profile = profile
	_rider_distance = 0.0
	_colors.clear()
	if _profile.size() >= 2:
		var length: float = _profile[_profile.size() - 1].x - _profile[0].x
		var window: float = maxf(SMOOTHING_M, length * SMOOTHING_SHARE)
		for grade: float in point_grades(_profile, window):
			_colors.append(grade_color(grade))
	_update_view()
	queue_redraw()


## During a ride: the road the profile shows, `ahead_m` ahead of the rider and `behind_m` behind,
## as the map's own zoom shows it (решение от 29.12); a negative `ahead_m` shows the whole route.
func set_ride_window(ahead_m: float, behind_m: float) -> void:
	_ahead_m = ahead_m
	_behind_m = behind_m
	_update_view()
	queue_redraw()


## During a ride: the profile shows the road the `map` shows (решение от 29.12). The map's own zoom
## sets how far ahead the profile goes — its `ahead_m()`, negative for the whole route — and a
## few seconds of road behind the rider keep them inside the graph.
func follow_map(map: Minimap) -> void:
	_map = map
	_last_distance = -1.0
	_ahead_m = map.ahead_m() if map != null else -1.0
	_behind_m = 0.0
	_update_view()
	queue_redraw()


## Whether the profile shows the road around the rider instead of the whole route: during a ride
## with a window set.
func _windowed() -> bool:
	return shows_progress and _ahead_m >= 0.0


## Works out the stretch of road drawn and its elevation range: the whole route, or, during a
## ride with a window, the road around the rider.
func _update_view() -> void:
	if _profile.size() < 2:
		_view_from = 0.0
		_view_to = 0.0
		return
	var start: float = _profile[0].x
	var finish: float = _profile[_profile.size() - 1].x
	if not _windowed():
		_view_from = start
		_view_to = finish
		_min_elevation = _profile[0].y
		_max_elevation = _profile[0].y
		for point: Vector2 in _profile:
			_min_elevation = minf(_min_elevation, point.y)
			_max_elevation = maxf(_max_elevation, point.y)
		var missing: float = MIN_RANGE_M - (_max_elevation - _min_elevation)
		if missing > 0.0:
			_min_elevation -= missing / 2.0
			_max_elevation += missing / 2.0
		return
	_view_from = clampf(_rider_distance - _behind_m, start, finish)
	_view_to = clampf(_rider_distance + _ahead_m, start, finish)
	if _view_to - _view_from < 1.0:
		_view_to = minf(finish, _view_from + 1.0)
	var low: float = _elevation_at(_view_from)
	var high: float = low
	for point: Vector2 in _profile:
		if point.x > _view_from and point.x < _view_to:
			low = minf(low, point.y)
			high = maxf(high, point.y)
	var end: float = _elevation_at(_view_to)
	low = minf(low, end)
	high = maxf(high, end)
	var span: float = maxf(high - low, MIN_WINDOW_RANGE_M) * (1.0 + WINDOW_HEADROOM)
	var middle: float = (low + high) / 2.0
	_min_elevation = middle - span / 2.0
	_max_elevation = middle + span / 2.0


## Marks the route's climbs (`OrqwaApp.climbs()["climbs"]`) with a band in their category colour.
func set_climbs(climbs: Array) -> void:
	_climbs.clear()
	for climb: Dictionary in climbs:
		var category: String = climb["category"]
		_climbs.append(
			[climb["start_m"], climb["end_m"], UiTheme.CLIMB_COLORS.get(category, Color.GRAY)]
		)
	queue_redraw()


## Marks the rider's segments (`OrqwaApp.segments()`, R304) with a line along the profile and
## their ends with faint lines down from it, so they read apart from the climbs at the bottom.
func set_segments(segments: Array) -> void:
	_segments.clear()
	for segment: Dictionary in segments:
		_segments.append(
			[segment["start_m"], segment["end_m"], segment.get("id", ""), segment.get("name", "")]
		)
	queue_redraw()


## Shows segment `id` above the others, which dim; `""` shows them all alike.
func set_highlight(id: String) -> void:
	_highlight = id
	queue_redraw()


## The ghost's distance along the route, or a negative value to hide it.
func set_ghost_distance(distance_m: float) -> void:
	_ghost_distance = distance_m
	queue_redraw()


func set_rider_distance(distance_m: float) -> void:
	_rider_distance = distance_m
	if _map != null:
		var now: int = Time.get_ticks_msec()
		if _last_distance >= 0.0 and now > _last_ms:
			var moved: float = (distance_m - _last_distance) / (float(now - _last_ms) / 1000.0)
			_speed_mps = lerpf(_speed_mps, clampf(moved, 0.0, 30.0), 0.25)
		_last_distance = distance_m
		_last_ms = now
		_ahead_m = _map.ahead_m()
		_behind_m = 0.0
		if _ahead_m > 0.0:
			_behind_m = clampf(_speed_mps * BEHIND_SECONDS, BEHIND_MIN_M, _ahead_m)
	if _map != null or _windowed():
		_update_view()
	queue_redraw()


## The current group riders, in the same identity colours as the road and map.
func set_group_riders(peers: Array) -> void:
	_peers.assign(peers)
	queue_redraw()


func _draw() -> void:
	if _profile.size() < 2:
		return
	var bottom: float = size.y
	var points: PackedVector2Array = _stretch(_view_from, _view_to)
	if points.size() < 2:
		return
	var colours: PackedColorArray = _view_colours(points)
	var outline: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		outline.append(_to_screen(point))
	var ridden_color: Color = Color(UiTheme.INFO, 0.55)
	var solid: float = OVERLAY_RIDDEN_ALPHA if shows_progress else RIDDEN_ALPHA
	var fade: float = OVERLAY_FILL_FADE if shows_progress else FILL_FADE
	for i: int in range(points.size() - 1):
		var from: Vector2 = points[i]
		var to: Vector2 = points[i + 1]
		if not gradient_colours:
			var plain: Color = ridden_color if from.x < _rider_distance else AHEAD
			_fill(outline[i], outline[i + 1], bottom, plain, plain)
			continue
		# A segment the rider is on splits there, so the ridden part ends exactly at the rider.
		var ridden: float = _rider_distance if shows_progress else to.x
		var t: float = (clampf(ridden, from.x, to.x) - from.x) / maxf(to.x - from.x, 0.001)
		var at: Vector2 = _to_screen(from.lerp(to, t))
		var middle: Color = colours[i].lerp(colours[i + 1], t)
		_fill(outline[i], at, bottom, Color(colours[i], solid), Color(middle, solid), fade)
		_fill(
			at,
			outline[i + 1],
			bottom,
			Color(middle, AHEAD_ALPHA),
			Color(colours[i + 1], AHEAD_ALPHA),
			fade
		)
	if gradient_colours:
		_draw_gradient_line(outline, points, colours)
	else:
		draw_polyline(outline, outline_color(), 1.5, true)
	for climb: Array in _climbs:
		var climb_from: float = climb[0]
		var climb_to: float = climb[1]
		var start_m: float = clampf(climb_from, _view_from, _view_to)
		var end_m: float = clampf(climb_to, _view_from, _view_to)
		if end_m - start_m < 0.01:
			continue
		var color: Color = climb[2]
		var from: float = _to_screen(Vector2(start_m, 0.0)).x
		var to: float = _to_screen(Vector2(end_m, 0.0)).x
		draw_rect(Rect2(from, bottom - 3.0, to - from, 3.0), color)
	var ends: Color = Color(UiTheme.SEGMENT_COLOR, 0.35)
	for segment: Array in _segments:
		var start_m: float = segment[0]
		var end_m: float = segment[1]
		var id: String = segment[2]
		var fill: float = SEGMENT_FILL_ALPHA
		var strength: float = 1.0
		if id == _highlight and id != "":
			fill = DRAFT_FILL_ALPHA
		elif _highlight != "":
			strength = DIMMED
		var top: PackedVector2Array = _draw_stretch(
			start_m, end_m, bottom, fill * strength, strength
		)
		if top.size() < 2:
			continue
		for end: Vector2 in [top[0], top[top.size() - 1]]:
			draw_line(end, Vector2(end.x, bottom), Color(ends, ends.a * strength), 1.0)
	if not _draft.is_empty():
		_draw_draft(bottom)

	for peer: Dictionary in _peers:
		var id: int = peer["id"]
		var distance: float = peer["distance_m"]
		if distance < _view_from or distance > _view_to:
			continue
		var position: Vector2 = _to_screen(Vector2(distance, _elevation_at(distance)))
		draw_circle(position, 4.0, UiTheme.group_color(id))
	if _ghost_distance >= _view_from and _ghost_distance <= _view_to:
		var ghost: Vector2 = _to_screen(Vector2(_ghost_distance, _elevation_at(_ghost_distance)))
		draw_circle(ghost, 4.0, UiTheme.GHOST_COLOR)
	var rider: Vector2 = _to_screen(Vector2(_rider_distance, _elevation_at(_rider_distance)))
	var at_x: float = rider.x
	if _windowed():
		at_x = clampf(at_x, 5.0, maxf(size.x - 5.0, 5.0))
	draw_line(Vector2(at_x, 0), Vector2(at_x, bottom), Color(UiTheme.INFO, 0.9), 1.5)
	draw_circle(Vector2(at_x, rider.y), 5.0, Color.WHITE)
	draw_circle(Vector2(at_x, rider.y), 3.0, UiTheme.INFO)


## The area colour for a gradient in percent (R241): yellow on the flat, through green to dark
## green going down and through red to dark red going up, darkest from [constant STEEPEST_PERCENT].
static func grade_color(grade_percent: float) -> Color:
	var steepness: float = clampf(absf(grade_percent) / STEEPEST_PERCENT, 0.0, 1.0)
	var near: Color = CLIMB if grade_percent > 0.0 else DESCENT
	var far: Color = STEEP_CLIMB if grade_percent > 0.0 else STEEP_DESCENT
	if steepness < 0.5:
		return FLAT.lerp(near, steepness * 2.0)
	return near.lerp(far, (steepness - 0.5) * 2.0)


## The plain line's colour: white over the ride's dark plate, dark ink on a light card.
func outline_color() -> Color:
	return OUTLINE if shows_progress else OUTLINE_DARK


## The gradient in percent at each of `profile`'s `(distance m, elevation m)` points, over
## `window_m` of road centred on it (shortened at the ends).
static func point_grades(profile: PackedVector2Array, window_m: float) -> PackedFloat32Array:
	var grades: PackedFloat32Array = PackedFloat32Array()
	var last: int = profile.size() - 1
	var behind: int = 0
	var ahead: int = 0
	for point: Vector2 in profile:
		var from: float = maxf(point.x - window_m / 2.0, profile[0].x)
		var to: float = minf(point.x + window_m / 2.0, profile[last].x)
		while behind < last - 1 and profile[behind + 1].x < from:
			behind += 1
		while ahead < last - 1 and profile[ahead + 1].x < to:
			ahead += 1
		var rise: float = _height(profile, ahead, to) - _height(profile, behind, from)
		grades.append(rise / maxf(to - from, 0.001) * 100.0)
	return grades


## The elevation at `distance_m` on the segment from point `index` to the next.
static func _height(profile: PackedVector2Array, index: int, distance_m: float) -> float:
	var a: Vector2 = profile[index]
	var b: Vector2 = profile[index + 1]
	return lerpf(a.y, b.y, clampf((distance_m - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))


## Fills the area under `a`–`b`, blending from colour `left` to `right` and fading to `fade` of
## their opacity at the bottom.
func _fill(
	a: Vector2, b: Vector2, bottom: float, left: Color, right: Color, fade: float = 1.0
) -> void:
	if b.x - a.x < 0.01:
		return
	var left_bottom: Color = Color(left, left.a * fade)
	var right_bottom: Color = Color(right, right.a * fade)
	# Drawn as quads without triangulation, which fails on flat segments at the bottom.
	draw_primitive(
		PackedVector2Array([a, b, Vector2(b.x, bottom), Vector2(a.x, bottom)]),
		PackedColorArray([left, right, right_bottom, left_bottom]),
		PackedVector2Array()
	)


## The outline in each point's gradient colour over a faint glow; dimmer ahead.
func _draw_gradient_line(
	outline: PackedVector2Array, points: PackedVector2Array, colours: PackedColorArray
) -> void:
	var line: PackedColorArray = PackedColorArray()
	var glow: PackedColorArray = PackedColorArray()
	for i: int in range(points.size()):
		var ahead: bool = shows_progress and points[i].x > _rider_distance
		var color: Color = colours[i].lightened(LINE_LIGHTEN)
		var alpha: float = AHEAD_LINE_ALPHA if ahead else 1.0
		line.append(Color(color, alpha))
		glow.append(Color(color, GLOW_ALPHA * alpha))
	draw_polyline_colors(outline, glow, GLOW_WIDTH, true)
	draw_polyline_colors(outline, line, LINE_WIDTH, true)


## The profile's points from `from_m` to `to_m`, cut at those distances: the stretch drawn.
func _stretch(from_m: float, to_m: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if _profile.size() < 2:
		return points
	var a: float = maxf(from_m, _profile[0].x)
	var b: float = minf(to_m, _profile[_profile.size() - 1].x)
	if b < a:
		return points
	points.append(Vector2(a, _elevation_at(a)))
	for point: Vector2 in _profile:
		if point.x > a and point.x < b:
			points.append(point)
	points.append(Vector2(b, _elevation_at(b)))
	return points


## Each shown point's gradient colour, blended from its neighbours for the cut ends.
func _view_colours(points: PackedVector2Array) -> PackedColorArray:
	var colours: PackedColorArray = PackedColorArray()
	if _colors.size() != _profile.size():
		return colours
	var i: int = 0
	for point: Vector2 in points:
		while i < _profile.size() - 2 and _profile[i + 1].x < point.x:
			i += 1
		var a: Vector2 = _profile[i]
		var b: Vector2 = _profile[i + 1]
		var t: float = clampf((point.x - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0)
		colours.append(_colors[i].lerp(_colors[i + 1], t))
	return colours


func _elevation_at(distance_m: float) -> float:
	for i: int in range(_profile.size() - 1):
		var a: Vector2 = _profile[i]
		var b: Vector2 = _profile[i + 1]
		if distance_m <= b.x:
			var t: float = (distance_m - a.x) / maxf(b.x - a.x, 0.001)
			return lerpf(a.y, b.y, clampf(t, 0.0, 1.0))
	return _profile[_profile.size() - 1].y


## Shows the stretch being marked, from `start_m` to `end_m` either way (as typed in, say),
## until [member stretchable] ends.
func set_draft(start_m: float, end_m: float) -> void:
	_draft.assign([minf(start_m, end_m), maxf(start_m, end_m)])
	queue_redraw()


## The marked stretch, shaded under the profile and traced along it, with a grip at each end
## to drag.
func _draw_draft(bottom: float) -> void:
	var top: PackedVector2Array = _draw_stretch(_draft[0], _draft[1], bottom, DRAFT_FILL_ALPHA)
	if top.size() < 2:
		return
	for end: Vector2 in [top[0], top[top.size() - 1]]:
		draw_line(end, Vector2(end.x, bottom), UiTheme.SEGMENT_COLOR, 2.0)
		var grip: float = (end.y + bottom) / 2.0
		draw_rect(Rect2(end.x - 3.0, grip - 9.0, 6.0, 18.0), UiTheme.SEGMENT_COLOR)


## Shades the profile from `start_m` to `end_m` in the segment colour and traces it on a dark
## casing, which keeps the line apart from any gradient colour below, as on the maps. Returns
## the traced line.
func _draw_stretch(
	start_m: float, end_m: float, bottom: float, alpha: float, strength: float = 1.0
) -> PackedVector2Array:
	var top: PackedVector2Array = _outline_between(start_m, end_m)
	if top.size() < 2:
		return top
	var shade: Color = Color(UiTheme.SEGMENT_COLOR, alpha)
	for i: int in range(top.size() - 1):
		_fill(top[i], top[i + 1], bottom, shade, shade, STRETCH_FILL_FADE)
	draw_polyline(top, Color(0, 0, 0, 0.5 * strength), 6.0, true)
	draw_polyline(top, Color(UiTheme.SEGMENT_COLOR, strength), 3.0, true)
	return top


## The profile on screen from `start_m` to `end_m`, cut at exactly those distances.
func _outline_between(start_m: float, end_m: float) -> PackedVector2Array:
	var outline: PackedVector2Array = PackedVector2Array()
	var a: float = maxf(start_m, _view_from)
	var b: float = minf(end_m, _view_to)
	if b - a < 0.01:
		return outline
	for point: Vector2 in _stretch(a, b):
		outline.append(_to_screen(point))
	return outline


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover("")


func _get_tooltip(at_position: Vector2) -> String:
	var segment: Array = _segment_at(at_position.x)
	if segment.is_empty() or stretchable:
		return tooltip_text
	return segment[3]


func _update_mouse_filter() -> void:
	mouse_filter = MOUSE_FILTER_STOP if jumpable else MOUSE_FILTER_IGNORE
	if hover_segments and not jumpable:
		mouse_filter = MOUSE_FILTER_PASS


## The segment under `x`, the shortest where they overlap; empty for none.
func _segment_at(x: float) -> Array:
	if _profile.size() < 2:
		return []
	var at: float = _distance_at(x)
	var found: Array = []
	var shortest: float = INF
	for segment: Array in _segments:
		var start_m: float = segment[0]
		var end_m: float = segment[1]
		if at >= start_m and at <= end_m and end_m - start_m < shortest:
			shortest = end_m - start_m
			found = segment
	return found


func _hover(id: String) -> void:
	if id == _hovered:
		return
	_hovered = id
	segment_hovered.emit(id)


func _gui_input(event: InputEvent) -> void:
	var moved: InputEventMouseMotion = event as InputEventMouseMotion
	if hover_segments and moved != null:
		var under: Array = [] if stretchable else _segment_at(moved.position.x)
		var id: String = ""
		if not under.is_empty():
			id = under[2]
		_hover(id)
	if not jumpable or _profile.size() < 2:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if _press_x < 0.0:
			if stretchable:
				mouse_default_cursor_shape = _cursor(_grab_at(motion.position.x))
			return
		if not _dragging and absf(motion.position.x - _press_x) < DRAG_PX:
			return
		_dragging = true
		_drag_to(motion.position.x)
		accept_event()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if not stretchable:
		if click.pressed:
			jump_requested.emit(_distance_at(click.position.x))
			accept_event()
		return
	if click.pressed:
		_press_x = click.position.x
		_dragging = false
		_grab = _grab_at(_press_x)
		_grabbed = _draft.duplicate()
	elif _press_x >= 0.0:
		if _dragging:
			_drag_to(click.position.x)
		else:
			jump_requested.emit(_distance_at(_press_x))
		_press_x = -1.0
		_dragging = false
	accept_event()


## What a press at `x` takes hold of; on a short stretch the nearer end.
func _grab_at(x: float) -> Grab:
	if _draft.is_empty():
		return Grab.NEW
	var from: float = _to_screen(Vector2(_draft[0], 0.0)).x
	var to: float = _to_screen(Vector2(_draft[1], 0.0)).x
	if absf(x - from) <= HANDLE_PX and absf(x - from) <= absf(x - to):
		return Grab.START
	if absf(x - to) <= HANDLE_PX:
		return Grab.END
	if x > from and x < to:
		return Grab.WHOLE
	return Grab.NEW


func _cursor(grab: Grab) -> CursorShape:
	match grab:
		Grab.START, Grab.END:
			return CURSOR_HSIZE
		Grab.WHOLE:
			return CURSOR_MOVE
	return CURSOR_POINTING_HAND


## The drag from where the button went down to `x`: a new stretch either way, an end of the
## marked one moved (past the other, they swap), or all of it moved within the course.
func _drag_to(x: float) -> void:
	var at: float = _distance_at(x)
	var start: float = _distance_at(_press_x)
	var end: float = at
	match _grab:
		Grab.START:
			start = at
			end = _grabbed[1]
		Grab.END:
			start = _grabbed[0]
		Grab.WHOLE:
			var length: float = _profile[_profile.size() - 1].x
			var shift: float = clampf(at - start, -_grabbed[0], length - _grabbed[1])
			start = _grabbed[0] + shift
			end = _grabbed[1] + shift
	set_draft(start, end)
	stretch_picked.emit(_draft[0], _draft[1])


func _distance_at(x: float) -> float:
	return _view_from + clampf(x / maxf(size.x, 1.0), 0.0, 1.0) * (_view_to - _view_from)


func _to_screen(point: Vector2) -> Vector2:
	var length: float = maxf(_view_to - _view_from, 0.001)
	var height: float = size.y - PADDING * 2.0
	var x: float = (point.x - _view_from) / length * size.x
	var y: float = (
		PADDING + (1.0 - (point.y - _min_elevation) / (_max_elevation - _min_elevation)) * height
	)
	return Vector2(x, y)
