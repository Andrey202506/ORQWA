class_name CourseEditDialog
extends ConfirmationDialog
## A course's name and video (R17, R40), opened by the pencil on its page: rename it, align
## its video again, or take it off. A video is added by the page's own "Add video…" button,
## not from here (решение от 29.12). Nothing changes until Save; applying the changes is left to
## the caller, in the order the signals come.

## The course is to be called `course_name`; never blank.
signal course_renamed(course_name: String)
## The course's video is to go: the course is ridden in 3D from then on.
signal video_removed
## The course's video, placed on the route by hand, is to follow `marks` instead.
signal video_aligned(marks: PackedVector2Array)

var _orqwa: OrqwaApp
var _course_name: String = ""
## The course's video as `OrqwaApp.video()` gives it, and as it is to be on Save; empty for
## none.
var _video: Dictionary = {}
var _edited: Dictionary = {}
var _name_edit: LineEdit = LineEdit.new()
var _video_section: VBoxContainer = VBoxContainer.new()
var _video_name: Label = Label.new()
var _align_button: Button = Button.new()
var _remove_button: Button = Button.new()
var _align_dialog: VideoAlignDialog = VideoAlignDialog.new()


## Opens the dialog for the course `course_name` with its `video` (`OrqwaApp.video()`, of the
## loaded course); `with_video` false leaves the video out, e.g. while the route still loads.
func edit(orqwa: OrqwaApp, course_name: String, video: Dictionary, with_video: bool = true) -> void:
	_orqwa = orqwa
	_course_name = course_name
	_name_edit.text = course_name
	_video = video.duplicate(true)
	_edited = _video.duplicate(true)
	# With no video there is nothing here to align or take off: "Add video…" is on the page.
	_video_section.visible = with_video and not _video.is_empty()
	_show_video()
	UiScale.popup(self, Vector2i(480, 125))
	_name_edit.grab_focus()
	_name_edit.select_all()


func _init() -> void:
	title = tr("Edit course")
	ok_button_text = tr("Save")
	UiTheme.paint_primary(get_ok_button())
	min_size = Vector2i(480, 0)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	rows.add_child(UiTheme.field_caption(tr("Name")))
	_name_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name_edit.add_theme_font_size_override("font_size", UiTheme.SECTION)
	rows.add_child(_name_edit)
	register_text_enter(_name_edit)

	_video_section.add_theme_constant_override("separation", 8)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	_video_section.add_child(gap)
	# The caption over a field is an ordinary 13 px MUTED word, not upper case (MENYU.md,
	# этап 1, п. 6).
	_video_section.add_child(UiTheme.field_caption(tr("Video")))
	var card: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_video_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_video_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_video_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_video_name.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_video_name)
	_align_button.text = tr("Align video…")
	_align_button.pressed.connect(_align)
	_remove_button.text = tr("Remove video")
	_remove_button.pressed.connect(_remove)
	for button: Button in [_align_button, _remove_button]:
		row.add_child(button)
	card.add_child(row)
	_video_section.add_child(card)
	rows.add_child(_video_section)
	add_child(rows)
	confirmed.connect(_on_confirmed)

	# Inside this dialog, so it opens over it.
	_align_dialog.aligned.connect(_on_aligned)
	add_child(_align_dialog)


func _ready() -> void:
	theme = UiTheme.build()


func _show_video() -> void:
	var path: String = _edited.get("path", "")
	_video_name.text = tr("None: ridden in the 3D world") if path.is_empty() else path.get_file()
	_video_name.tooltip_text = path
	var color: Color = UiTheme.MUTED if path.is_empty() else UiTheme.TEXT
	_video_name.add_theme_color_override("font_color", color)
	_align_button.visible = _edited.get("aligned_by_hand", false)
	# A course known only along its video (Tacx RLV) keeps it.
	_remove_button.visible = not _edited.is_empty() and _edited.get("located", true)


func _align() -> void:
	var path: String = _edited["path"]
	var duration_s: float = _edited["duration_s"]
	var marks: PackedVector2Array = _edited["marks"]
	var profile: PackedVector2Array = _orqwa.elevation_profile(600)
	var length_m: float = profile[profile.size() - 1].x if not profile.is_empty() else 0.0
	var imperial: bool = _orqwa.profile().get("units", "metric") == "imperial"
	_align_dialog.edit(_orqwa, path, duration_s, length_m, profile, marks, imperial)


func _on_aligned(marks: PackedVector2Array) -> void:
	_edited["marks"] = marks


func _remove() -> void:
	_edited = {}
	_show_video()


func _on_confirmed() -> void:
	var new_name: String = _name_edit.text.strip_edges()
	if not new_name.is_empty() and new_name != _course_name:
		course_renamed.emit(new_name)
	if not _video_section.visible:
		return
	if not _video.is_empty() and _edited.is_empty():
		video_removed.emit()
	elif not _edited.is_empty() and _edited.get("marks") != _video.get("marks"):
		var new_marks: PackedVector2Array = _edited["marks"]
		video_aligned.emit(new_marks)
