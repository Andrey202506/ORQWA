class_name PowerRecordBadges
extends HFlowContainer
## The ride's all-time power records (R62), shared by its quick summary and full details.


func _init() -> void:
	add_theme_constant_override("h_separation", 24)
	add_theme_constant_override("v_separation", 8)


## Shows only the record durations supplied by the core, with their power from the ride.
func show_ride(ride: Dictionary) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var records: PackedFloat64Array = ride.get("power_records", PackedFloat64Array())
	var curve: PackedVector2Array = ride.get("power_curve", PackedVector2Array())
	visible = not records.is_empty()
	for seconds: float in records:
		var watts: float = 0.0
		for point: Vector2 in curve:
			if is_equal_approx(point.x, seconds):
				watts = point.y
		var badge: HBoxContainer = HBoxContainer.new()
		badge.add_theme_constant_override("separation", 6)
		# Only the star keeps the record's yellow; the words are the window's ink, which on the
		# white card the yellow was not (MENYU.md, этап 0, п. 10).
		var star: Label = Label.new()
		star.text = "★"
		# The record's gold, in the readable kin of it: pure yellow on the white card was
		# invisible (MENYU.md, этап 0, п. 10).
		star.add_theme_color_override(
			"font_color", UiTheme.series_ink(UiTheme.CLIMB_COLORS["Cat 3"])
		)
		var words: Label = Label.new()
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.text = tr("Best %s: %d W") % [PowerCurveChart.duration_label(seconds), roundi(watts)]
		badge.add_child(star)
		badge.add_child(words)
		add_child(badge)
