extends SceneTree
## Headless checks of the slider's handle (Claude 16:30, п. 13): a round blue heart inside a
## white ring, with the corners left transparent.
## Run: godot --headless --path app -s res://tests/slider_style_smoke.gd

var _failed: bool = false


func _initialize() -> void:
	var image: Image = SliderStyle.grabber(UiTheme.INFO).get_image()
	var side: int = SliderStyle.SIDE
	var middle: int = floori(side / 2.0)
	_check(
		image.get_width() == side and image.get_height() == side,
		"the handle keeps its %d px box: %s" % [side, image.get_size()]
	)
	_check(image.get_pixel(0, 0).a == 0.0, "the corner of the box stays empty: a circle")
	_check(
		image.get_pixel(0, middle).is_equal_approx(Color.WHITE),
		"the ring is white at the side's middle"
	)
	_check(
		image.get_pixel(middle, middle).is_equal_approx(UiTheme.INFO),
		"the heart is the app's blue: %s" % image.get_pixel(middle, middle)
	)
	if not _failed:
		print("SLIDER STYLE SMOKE TEST PASSED")
	quit(1 if _failed else 0)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("SLIDER STYLE SMOKE TEST FAILED: " + what)
