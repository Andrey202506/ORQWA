class_name DeleteConfirm
extends RefCounted
## The question of a deletion (MENYU.md, этап 3, п. 2): a 16 px line at the left, the explanation
## under it, and the buttons "Cancel" and the red "Delete" below. Asked each time it opens, so the
## words follow the interface language.


static func ask(dialog: ConfirmationDialog, question: String, detail: String) -> void:
	dialog.title = ""
	dialog.dialog_text = question if detail.is_empty() else question + "\n" + detail
	dialog.ok_button_text = TranslationServer.translate("Delete")
	UiTheme.cancel_button(dialog).text = TranslationServer.translate("Cancel")
	var label: Label = dialog.get_label()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 360.0
	label.add_theme_font_size_override("font_size", UiTheme.BODY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
