class_name SliderStyle
extends RefCounted
## The slider's own parts (MENYU.md, этап 0, п. 11): the engine draws the handle from an icon, so
## the app paints one — an 18 px round of blue inside a white ring (Claude 16:30, п. 13).

## The handle's side, in pixels.
const SIDE: int = 18
## The white ring's width, in pixels.
const RING: int = 2


## Paints the sliders of a window's theme: the handle, and its centring on the strip.
static func paint(theme: Theme) -> void:
	for type: String in ["HSlider", "VSlider"]:
		for kind: String in ["grabber", "grabber_highlight"]:
			theme.set_icon(kind, type, grabber(UiTheme.INFO))
		theme.set_icon("grabber_disabled", type, grabber(Color(UiTheme.MUTED, 0.6)))
		theme.set_constant("center_grabber", type, 1)


## The handle: `color` inside a white ring two pixels wide.
static func grabber(color: Color) -> ImageTexture:
	var image: Image = Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var centre: float = (SIDE - 1) / 2.0
	var outer: float = SIDE / 2.0
	var inner: float = outer - RING
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			var distance: float = Vector2(x - centre, y - centre).length()
			if distance <= inner:
				image.set_pixel(x, y, color)
			elif distance <= outer:
				image.set_pixel(x, y, Color.WHITE)
			else:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(image)
