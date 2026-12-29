class_name GroupJoinCard
extends VBoxContainer
# gdlint: disable=max-line-length
## Joining friends (R195): the invitation pasted straight in, maybe with the message it came
## in; pasting the reply or something else instead says so in one line.

## A pasted invitation is ready to join.
signal invitation_entered(invitation: String)

var _field: LineEdit = LineEdit.new()
var _join: Button = Button.new()
var _error: Label = Label.new()


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var title: Label = Label.new()
	title.text = tr("Join friends")
	title.add_theme_font_size_override("font_size", UiTheme.SECTION)
	add_child(title)
	_field.placeholder_text = tr("Paste the invitation you received")
	_field.max_length = 2048
	_field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.custom_minimum_size.y = 48
	_field.text_changed.connect(
		func(text: String) -> void:
			_join.disabled = text.strip_edges().is_empty()
			_error.hide()
	)
	_field.text_submitted.connect(func(_text: String) -> void: _submit())
	add_child(_field)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.add_theme_color_override("font_color", UiTheme.DANGER)
	_error.hide()
	add_child(_error)
	# The Join of the card's bottom: on one line with the other card's button (MENYU.md,
	# этап 5, п. 5).
	var fill: Control = Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(fill)
	_join.text = tr("Join")
	_join.custom_minimum_size = Vector2(0, 48)
	_join.disabled = true
	_join.pressed.connect(_submit)
	add_child(_join)


## Empties the field once joining has started.
func clear() -> void:
	_field.clear()
	_join.disabled = true
	_error.hide()


func _submit() -> void:
	var text: String = _field.text.strip_edges()
	if text.is_empty():
		return
	match OrqwaApp.group_code_kind(text):
		"reply":
			show_error(tr("That's a reply. Paste the invitation the organizer sent you."))
		"":
			show_error(
				tr("That's not an invitation. Paste the whole invitation the organizer sent you.")
			)
		_:
			invitation_entered.emit(text)


## Says why the invitation joined nobody: from another RideBack `version`, "newer" or "older",
## who must update, as everyone in a group needs the same version (#536).
func show_refused(version: String) -> void:
	var problems: Dictionary[String, String] = {
		"newer": tr("This invitation is from a newer RideBack version. Update RideBack to join."),
		"older":
		tr(
			"This invitation is from an older RideBack version. Ask the organizer to update RideBack and send a new invitation."
		),
	}
	var message: String = (
		problems
		. get(
			version,
			tr(
				"RideBack could not join with this invitation. See Technical details for more information."
			)
		)
	)
	show_error(message)


## Says in one line below the field why joining did not start; editing the field clears it.
func show_error(message: String) -> void:
	_error.text = message
	_error.show()
