class_name WindRose
extends PanelContainer
## The wind rose of the ride's screen (VETER-I-SINHRONIZACIYA.md, 24.12): a circle whose top is
## the course, the points of the compass turned with it, an arrow showing where the wind blows,
## and the figures under it: «3,4 м/с СЗ», with the word «встречный», «попутный» или «боковой».
## It is a round dial of its own, the compass and the words inside it, at the right of the ride
## (решение от 29.12). Nothing here is a picture: `_Face._draw` paints the circle, the letters and
## the arrow.

## The dial's diameter, in pixels: the rounds of the compass and the words under it fit inside.
const DIAMETER: float = 190.0
## The circle's diameter, in pixels.
const FACE: float = 104.0
## The colours of the wind's face: against the rider, behind them, sideways.
const AGAINST: Color = Color("fa6618")
const BEHIND: Color = Color("00bc4f")
const SIDEWAYS: Color = Color("ffffff")
## Below this the air stands still, in m/s.
const CALM: float = 0.3
## Over how many seconds the rose turns to a new course.
const TURN_SECONDS: float = 0.35
## The compass's letters in the rider's language, from north clockwise: С, СВ, В, ЮВ, Ю, ЮЗ, З, СЗ.
const POINTS: Dictionary = {
	"ru": ["С", "СВ", "В", "ЮВ", "Ю", "ЮЗ", "З", "СЗ"],
	"de": ["N", "NO", "O", "SO", "S", "SW", "W", "NW"],
	"en": ["N", "NE", "E", "SE", "S", "SW", "W", "NW"],
}

## What the rose shows now: the wind's speed (m/s) and where it comes from (degrees from north),
## the course the circle's top points along (degrees, kept unwrapped), and whether a forecast
## came at all.
var speed_ms: float = 0.0
var from_deg: float = 0.0
var heading_deg: float = 0.0
var known: bool = false
var failed: bool = false
## Whether the rider keeps the rose shown, held in memory: read once at the ride's start and after
## a change in the settings, never per frame (Claude 16:30, п. 5).
var shown: bool = false

var _face: _Face = _Face.new()
var _figures: Label = Label.new()
var _kind: Label = Label.new()
## Whether the missing forecast was told already (the screen tells it once).
var _told: bool = false


func _init() -> void:
	# The round dial, not the ride's rectangular plate (решение от 29.12).
	var disc: StyleBoxFlat = UiTheme.box(UiTheme.PANEL, int(DIAMETER / 2.0), 0, 0)
	disc.border_color = Color(1, 1, 1, 0.07)
	disc.set_border_width_all(1)
	disc.shadow_color = Color(0, 0, 0, 0.22)
	disc.shadow_size = 12
	disc.anti_aliasing = true
	add_theme_stylebox_override("panel", disc)
	custom_minimum_size = Vector2(DIAMETER, DIAMETER)
	size_flags_horizontal = Control.SIZE_SHRINK_END
	var rows: VBoxContainer = VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", 4)
	_face.custom_minimum_size = Vector2(FACE, FACE)
	_face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_face.rose = self
	rows.add_child(_face)
	_figures.add_theme_font_size_override("font_size", UiTheme.BODY)
	_figures.add_theme_color_override("font_color", UiTheme.RIDE_TEXT)
	_figures.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_figures)
	_kind.add_theme_font_size_override("font_size", UiTheme.HINT)
	_kind.add_theme_color_override("font_color", UiTheme.RIDE_TEXT)
	_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_kind)
	add_child(rows)
	hide()


## One frame: `wind` is `ride_state()["wind"]` (`asked`, `known`, `failed`, `speed_ms`,
## `from_deg`), `heading` the route's heading in radians clockwise from north, `dt` the frame's
## seconds. Without the rider's choice (`asked` false) the rose is hidden altogether.
func show_state(wind: Dictionary, heading: float, dt: float) -> void:
	var asked: bool = wind.get("asked", false)
	visible = asked
	if not asked:
		return
	known = wind.get("known", false)
	failed = wind.get("failed", false)
	if known:
		speed_ms = wind.get("speed_ms", 0.0)
		from_deg = wind.get("from_deg", 0.0)
	else:
		speed_ms = 0.0
	# The circle turns to the new course over a moment, and through north by the shortest way:
	# 359° → 0° is a step of one degree, not a full turn.
	var target: float = rad_to_deg(heading)
	var delta: float = wrapf(target - heading_deg, -180.0, 180.0)
	heading_deg = wrapf(heading_deg + delta * minf(1.0, dt / TURN_SECONDS), -180.0, 180.0)
	_show_words()
	_face.queue_redraw()


## Reads the rider's choice from the core once: at the ride's start. The extension is built apart
## from the scripts: an older one simply has no wind.
static func read_allowed(orqwa: OrqwaApp) -> bool:
	if not orqwa.has_method("wind_rose_shown"):
		return false
	var shown: bool = orqwa.call("wind_rose_shown")
	return shown


## Keeps the choice in memory after it was changed in the settings.
func set_shown(on: bool) -> void:
	shown = on


## One frame from the ride's state: hides the rose without the rider's «Show» (`allowed`) or
## without a wind in the state; returns true the first time a failed forecast is seen, so the
## screen tells it once: «Прогноз не получен, едем без ветра».
func follow(state: Dictionary, heading: float, dt: float, allowed: bool) -> bool:
	var wind: Variant = state.get("wind")
	if not allowed or wind == null:
		hide()
		return false
	var report: Dictionary = wind
	show_state(report, heading, dt)
	if not visible:
		return false
	var known_now: bool = report.get("known", false)
	var missed: bool = not known_now and report.get("failed", false)
	var news: bool = missed and not _told
	if missed:
		_told = true
	elif known_now:
		_told = false
	return news


## The word under the circle: «встречный» within 45° of the course, «попутный» beyond 135°,
## «боковой» in between; «штиль» in a calm; «нет прогноза» without one.
func kind_text() -> String:
	if not known:
		return tr("No forecast")
	if speed_ms < CALM:
		return tr("Calm")
	match kind_at(from_deg, heading_deg):
		"Headwind":
			return tr("Headwind")
		"Tailwind":
			return tr("Tailwind")
		_:
			return tr("Crosswind")


## The figures under the circle: «3,4 м/с СЗ» (the letters are where the wind comes FROM);
## empty in a calm and without a forecast, where the word below says it.
func figures_text() -> String:
	if not known or speed_ms < CALM:
		return ""
	return "%s %s %s" % [Units.number(speed_ms, 1), tr("m/s"), point_name(from_deg)]


func _show_words() -> void:
	_figures.text = figures_text()
	_kind.text = kind_text()


## The wind's word by the angle between where it comes from and the course.
static func kind_at(from: float, heading: float) -> String:
	var off: float = absf(wrapf(from - heading, -180.0, 180.0))
	if off <= 45.0:
		return "Headwind"
	if off >= 135.0:
		return "Tailwind"
	return "Crosswind"


## The point of the compass the wind comes from: eight points, 22.5° either side of each.
static func point_index(deg: float) -> int:
	return int(wrapf(deg + 22.5, 0.0, 360.0) / 45.0) % 8


## The letters of the point the wind comes from, in the rider's language.
static func point_name(deg: float) -> String:
	var names: Array = POINTS[language()]
	var name_text: String = names[point_index(deg)]
	return name_text


## The language of the compass's letters: Russian, German, or the international letters.
static func language() -> String:
	var code: String = TranslationServer.get_locale().get_slice("-", 0)
	return code if POINTS.has(code) else "en"


## The colour of the wind's arrow: orange against the rider, green behind them, white sideways.
func wind_color() -> Color:
	match kind_at(from_deg, heading_deg):
		"Headwind":
			return AGAINST
		"Tailwind":
			return BEHIND
		_:
			return SIDEWAYS


## The circle's radius in a box of `size`: the shorter side never lets it leave the plate
## (Claude 16:30, п. 6).
static func radius_for(size: Vector2) -> float:
	return minf(size.x, size.y) / 2.0 - 2.0


## The unit vector of the arrow on the screen: the wind from the north, riding north, points
## down (0, 1) — into the rider's face; the wind from the south points up (0, -1).
func arrow() -> Vector2:
	var rel: float = deg_to_rad(from_deg + 180.0 - heading_deg)
	return Vector2(sin(rel), -cos(rel))


## Paints the circle: its rim, the ticks between the letters, the four letters turned with the
## course, and the arrow when the wind blows.
class _Face:
	extends Control

	const ARROW: float = 30.0
	var rose: WindRose

	func _draw() -> void:
		var centre: Vector2 = size / 2.0
		var radius: float = WindRose.radius_for(size)
		var ink: Color = UiTheme.RIDE_TEXT
		draw_arc(centre, radius, 0.0, TAU, 60, Color(ink, 0.35), 1.5, true)
		for i: int in range(8):
			var at: float = deg_to_rad(float(i) * 45.0 + 22.5 - rose.heading_deg)
			var spell: Vector2 = Vector2(sin(at), -cos(at))
			draw_line(
				centre + spell * (radius - 5.0),
				centre + spell * (radius - 1.0),
				Color(ink, 0.45),
				1.0,
				true,
			)
		var font: Font = UiTheme.font_semibold()
		for j: int in range(4):
			var direction: float = float(j) * 90.0
			var text: String = rose.POINTS[rose.language()][j * 2]
			var ang: float = deg_to_rad(direction - rose.heading_deg)
			var spell: Vector2 = Vector2(sin(ang), -cos(ang))
			var ts: Vector2 = font.get_string_size(
				text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.HINT
			)
			var at: Vector2 = centre + spell * (radius - 15.0)
			draw_string(
				font,
				at + Vector2(-ts.x / 2.0, ts.y / 3.0),
				text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				UiTheme.HINT,
				ink
			)
		if not rose.known or rose.speed_ms < WindRose.CALM:
			return
		var dir: Vector2 = rose.arrow()
		var tip: Vector2 = centre + dir * ARROW
		var tail: Vector2 = centre - dir * 8.0
		var colour: Color = rose.wind_color()
		draw_line(tail, tip, colour, 3.0, true)
		var side: Vector2 = Vector2(-dir.y, dir.x)
		draw_line(tip, tip - dir * 10.0 + side * 6.0, colour, 3.0, true)
		draw_line(tip, tip - dir * 10.0 - side * 6.0, colour, 3.0, true)
