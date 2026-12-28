extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var d: ConfirmationDialog = ConfirmationDialog.new()
	root.add_child(d)
	await process_frame
	var ok: Button = d.get_ok_button()
	var cancel: Button = UiTheme.cancel_button(d)
	var bar: Node = ok.get_parent()
	print("ok=", ok.text, " idx=", ok.get_index(), " cancel=", cancel.text, " idx=", cancel.get_index(), " of ", bar.get_child_count())
	var label: Label = d.get_label()
	print("label align=", label.horizontal_alignment, " font=", label.get_theme_font_size("font_size"), " autowrap=", label.autowrap_mode)
	d.free()
	quit(0)
