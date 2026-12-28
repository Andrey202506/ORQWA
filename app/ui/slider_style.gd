class_name SliderStyle
extends RefCounted
## The slider's own parts (MENYU.md, этап 0, п. 11: «ручка белая на белом, видна как разрыв
## полоски»). The engine draws a slider's handle from an icon, so the app paints one: an 18 px
## square of the app's blue inside a white ring, which reads on the white card and on the strip
## of the slider alike.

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
	image.fill(Color.WHITE)
	image.fill_rect(Rect2i(RING, RING, SIDE - 2 * RING, SIDE - 2 * RING), color)
	return ImageTexture.create_from_image(image)
