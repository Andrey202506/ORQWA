extends SceneTree
## Renders the boot splash PNG from the RideBack mark and wordmark SVGs, because Godot's boot
## splash only accepts PNG. Run via scripts/render-splash.sh after changing the logo.
##
## The mark sits above the wordmark, both in the upper half like ORQWA's splash: the mark's light
## greys and blue accent are kept (it is the upstream artwork, GPL-3.0), the wordmark is Inter.

const MARK: String = "res://assets/brand/orqwa-logo-dark.svg"
const WORDMARK: String = "res://assets/brand/rideback-wordmark-dark.svg"
const TARGET: String = "res://assets/brand/rideback-splash.png"
## 16:9 like the default window; large enough to stay sharp on Retina and 1440p screens.
const SIZE: Vector2i = Vector2i(2560, 1440)
## Where the mark's drawing lands, and the wordmark's baseline: the place ORQWA's splash used,
## so the two splashes match in a release-to-release comparison.
const MARK_RECT: Rect2 = Rect2(1058, 453, 434, 397)
const WORDMARK_BASELINE_Y: float = 980.0
## Cap height of the wordmark's letters in the splash; the SVG draws capitals 100 units tall,
## 120 units above its baseline (its viewBox starts at y = -120).
const WORDMARK_CAP: float = 60.0
const WORDMARK_TOP_UNITS: float = 120.0


func _initialize() -> void:
	quit(0 if _render() == OK else 1)


func _image(path: String, scale: float) -> Image:
	var svg: String = FileAccess.get_file_as_string(path)
	var image: Image = Image.new()
	if svg.is_empty() or image.load_svg_from_string(svg, scale) != OK:
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image


func _render() -> Error:
	var mark: Image = _image(MARK, MARK_RECT.size.y / 560.0)
	var wordmark: Image = _image(WORDMARK, WORDMARK_CAP / 100.0)
	if mark == null or wordmark == null:
		push_error("cannot read %s or %s" % [MARK, WORDMARK])
		return ERR_FILE_NOT_FOUND
	var splash: Image = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	splash.blit_rect(mark, Rect2i(Vector2i.ZERO, mark.get_size()), Vector2i(MARK_RECT.position))
	var at: Vector2i = Vector2i(
		(SIZE.x - wordmark.get_width()) / 2,
		roundi(WORDMARK_BASELINE_Y - WORDMARK_TOP_UNITS * WORDMARK_CAP / 100.0)
	)
	splash.blit_rect(wordmark, Rect2i(Vector2i.ZERO, wordmark.get_size()), at)
	var err: Error = splash.save_png(ProjectSettings.globalize_path(TARGET))
	if err == OK:
		print("saved %s (%dx%d)" % [TARGET, SIZE.x, SIZE.y])
	return err
