class_name CourseVideoAdd
extends Node
## The course page's own "Add video…" (решение от 29.12): the button beside the pencil, the video
## picked for the course, and its route placed in the video. The page adds the video on
## [signal added]; the pencil's CourseEditDialog only renames, aligns or removes it.

## The route was placed in `video` by `marks` (see `VideoAlignDialog.aligned`).
signal added(video: String, marks: PackedVector2Array)

## The button for the page's title line; the page puts it beside the pencil.
var button: Button = Button.new()
var _orqwa: OrqwaApp
var _file_dialog: FileDialog = FileDialog.new()
var _align_dialog: VideoAlignDialog = VideoAlignDialog.new()
## The video chosen, until its place on the route is confirmed.
var _adding: String = ""


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa


## Whether the button shows: a course of the rider's own, loaded the way it was made, without a
## video yet.
func show_for(can_add: bool) -> void:
	button.visible = can_add


func _init() -> void:
	button.text = tr("Add video…")
	button.tooltip_text = tr("Ride this course along a video of it")
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_choose)
	# The dialogs stand in the page's tree, so they open over it.
	_file_dialog.title = tr("Choose a video of this course")
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	var types: PackedStringArray = PackedStringArray()
	for extension: String in OrqwaApp.video_extensions():
		if not extension in ["xml", "rlv"]:
			types.append("*." + extension)
	_file_dialog.filters = PackedStringArray([", ".join(types) + " ; " + tr("Videos")])
	_file_dialog.use_native_dialog = true
	_file_dialog.file_selected.connect(_on_chosen)
	add_child(_file_dialog)
	_align_dialog.aligned.connect(_on_aligned)
	add_child(_align_dialog)


## The video is chosen for the course; its place on the route follows.
func _choose() -> void:
	_file_dialog.popup_centered_ratio(0.7)


func _on_chosen(picked: String) -> void:
	var path: String = PickedFile.local_path(picked)
	var probe: Dictionary = _orqwa.video_probe(path)
	if probe.is_empty():
		return
	_adding = path
	var duration_s: float = probe["duration_s"]
	var profile: PackedVector2Array = _orqwa.elevation_profile(600)
	var length_m: float = profile[profile.size() - 1].x if not profile.is_empty() else 0.0
	var imperial: bool = _orqwa.profile().get("units", "metric") == "imperial"
	_align_dialog.edit(_orqwa, path, duration_s, length_m, profile, PackedVector2Array(), imperial)


func _on_aligned(marks: PackedVector2Array) -> void:
	if _adding.is_empty():
		return
	var video: String = _adding
	_adding = ""
	added.emit(video, marks)
