extends SceneTree
## Headless checks of the workout editor's columns and the ramp's dash (MENYU.md, этап 3, п. 7):
## every caption stands over its field, a non-ramp step shows "—" in place of the target field.
## Run: godot --headless --path app -s res://tests/workout_editor_smoke.gd

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en")
	root.size = Vector2i(1600, 900)
	var editor: WorkoutEditor = WorkoutEditor.new()
	root.add_child(editor)
	editor.edit({}, 250.0)
	await process_frame
	var rows: VBoxContainer = editor.get("_rows")
	var header: HBoxContainer = editor.get("_header")
	var names: Array[StringName] = [&"_kind", &"_time", &"_from", &"_to", &"_cadence", &"_message"]
	var first: Node = rows.get_child(0)
	for locale: String in ["en", "ru", "de"]:
		TranslationServer.set_locale(locale)
		await process_frame
		for index: int in range(names.size()):
			var field: Control = first.get(names[index])
			var caption: Control = header.get_child(index)
			_check(
				(
					absf(field.get_global_rect().position.x - caption.get_global_rect().position.x)
					<= 1.0
				),
				(
					"%s in %s stands over its field: %s vs %s"
					% [names[index], locale, field.get_global_rect(), caption.get_global_rect()]
				)
			)
	var steady: Node = rows.get_child(1)
	var to_spin: SpinBox = steady.get("_to")
	var to_empty: Label = steady.get("_to_empty")
	_check(
		not to_spin.visible and to_empty.visible and to_empty.text == "—",
		"a steady step shows a dash in place of the ramp's grey plate"
	)
	var ramp_row: Node = rows.get_child(0)
	var ramp_to: SpinBox = ramp_row.get("_to")
	var ramp_empty: Label = ramp_row.get("_to_empty")
	_check(ramp_to.visible and not ramp_empty.visible, "a ramp step keeps its target field")
	editor.free()
	if not _failed:
		print("WORKOUT EDITOR SMOKE TEST PASSED")
	quit(1 if _failed else 0)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("WORKOUT EDITOR SMOKE TEST FAILED: " + what)
