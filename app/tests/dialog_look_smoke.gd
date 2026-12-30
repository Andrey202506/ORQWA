extends SceneTree
## Headless checks of the small windows of MENYU.md, stage 3, п. 4: "Name the course", "Edit
## course", "Connect <platform>" and "Update available" keep the shared look of stage 1 — the
## title strip of 56 px, the bottom row of buttons 48 tall, at least 160 wide, 16 apart — and
## their main action is the one orange button at the right. Also the follow-up "Course name in
## use" of the same import, whose Replace is the main action.
## Run: godot --headless --path app -s res://tests/dialog_look_smoke.gd

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1024, 640)
	var main: Control = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	await _settle()
	var orqwa: OrqwaApp = main.get_node("Orqwa")
	var start: StartPage = main.get_node("StartPage")
	var courses: CoursesTab = start.get("_courses")
	var name_dialog: ConfirmationDialog = courses.get("_name_dialog")
	courses.call("_ask_name")
	await _settle()
	_look("Name the course", name_dialog, "Import", true)
	name_dialog.hide()
	var replace_dialog: ConfirmationDialog = courses.get("_replace_dialog")
	replace_dialog.dialog_text = "A course named “Gurten” exists already. Replace it, or keep both?"
	replace_dialog.popup_centered()
	await _settle()
	_look("Course name in use", replace_dialog, "Replace", false)
	replace_dialog.hide()
	var edit: CourseEditDialog = CourseEditDialog.new()
	main.add_child(edit)
	# A course with a video: the pencil's dialog shows the video it aligns or takes off.
	var shown_video: Dictionary = {
		"path": "/videos/gurten.mp4",
		"duration_s": 60.0,
		"aligned_by_hand": true,
		"located": true,
		"marks": PackedVector2Array([Vector2(0.0, 0.0), Vector2(2000.0, 60.0)]),
	}
	edit.edit(orqwa, "Gurten", shown_video, true)
	await _settle()
	_look("Edit course", edit, "Save", true)
	var video_section: VBoxContainer = edit.get("_video_section")
	var video_caption: Label = video_section.get_child(1) as Label
	_check(
		(
			not video_caption.uppercase
			and video_caption.get_theme_font_size("font_size") == UiTheme.HINT
		),
		"Edit course: the caption over the video is an ordinary 13 px word, not upper case"
	)
	edit.hide()
	var account: AccountDialog = AccountDialog.new()
	main.add_child(account)
	(
		account
		. open(
			"rider",
			{
				"platform": "strava",
				"name": "Strava",
				"fields":
				[
					{"key": "client", "label": "Client ID", "secret": false},
					{"key": "secret", "label": "Client Secret", "secret": true},
				],
				"help": "Needs a Strava subscription. Create an API application on Strava.",
			}
		)
	)
	await _settle()
	_look("Connect Strava", account, "Connect", true)
	account.hide()
	(
		account
		. open(
			"rider",
			{
				"platform": "intervals",
				"name": "intervals.icu",
				"fields": [{"key": "key", "label": "API key", "secret": true}],
				"help": "Find your API key on intervals.icu under Settings, Developer Settings.",
				"help_url": "https://intervals.icu/settings",
			}
		)
	)
	await _settle()
	_look("Connect intervals.icu", account, "Connect", true)
	account.hide()
	(
		account
		. open(
			"rider",
			{
				"platform": "wahoo",
				"name": "Wahoo",
				"fields": [{"key": "client_id", "label": "Client ID", "secret": false}],
				"help":
				(
					"Create an application at developers.wahooligan.com with Confidential: No, "
					+ "add the redirect URI shown below to it, then copy its Client ID here."
				),
				"help_url": "https://developers.wahooligan.com",
				"redirect_uri": "http://127.0.0.1:47821/orqwa",
			}
		)
	)
	await _settle()
	_look("Connect Wahoo", account, "Connect", true)
	var redirect_edit: LineEdit = account.get("_redirect_edit")
	var redirect_copy: Button = account.get("_redirect_copy")
	var help_link: LinkButton = account.get("_link")
	var read_only_box: StyleBoxFlat = redirect_edit.get_theme_stylebox("read_only") as StyleBoxFlat
	_check(
		(
			redirect_edit != null
			and redirect_edit.text == "http://127.0.0.1:47821/orqwa"
			and not redirect_edit.editable
			and redirect_copy != null
			and redirect_copy.text == "Copy"
		),
		"Connect Wahoo: the redirect URI is shown to copy, and the dialog keeps its look"
	)
	_check(
		(
			read_only_box != null
			and read_only_box.corner_radius_top_left == 8
			and read_only_box.bg_color.is_equal_approx(UiTheme.BACKGROUND)
			and read_only_box.border_width_top == 1
			and not redirect_edit.has_theme_color_override("font_uneditable_color")
			and redirect_edit.get_theme_color("font_uneditable_color").is_equal_approx(UiTheme.TEXT)
		),
		"the read-only address is a rounded grey field with dark words"
	)
	# A link is the theme's dark blue: it reads on the white card in every state, at least 4.5:1.
	_check(
		not help_link.has_theme_color_override("font_color"),
		"the help link takes its colour from the theme"
	)
	for state: String in [
		"font_color",
		"font_hover_color",
		"font_focus_color",
		"font_pressed_color",
		"font_hover_pressed_color"
	]:
		var ink: Color = help_link.get_theme_color(state)
		_check(
			_contrast(ink, UiTheme.CARD) >= 4.5,
			(
				"the link's %s reads on white: %s, %.1f:1"
				% [state, ink.to_html(false), _contrast(ink, UiTheme.CARD)]
			)
		)
	account.hide()
	var update: UpdateDialog = UpdateDialog.new()
	main.add_child(update)
	update.bind(orqwa)
	update.offer("99.0.0", "https://example.org/v99.0.0", false)
	await _settle()
	_look("Update available, the release page", update, "Open the release page", false)
	update.hide()
	update.offer("99.0.0", "https://example.org/v99.0.0", true)
	await _settle()
	_look("Update available, installable", update, "Update now", false)
	update.hide()
	if not _failed:
		print("DIALOG LOOK SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## The shared look of stage 1 and the orange main button; `fixed` dialogs are the 480 px ones
## ("a small question", MENYU.md stage 1, п. 3), the others are as wide as their buttons ask.
func _look(what: String, dialog: ConfirmationDialog, main_action: String, fixed: bool) -> void:
	_check(dialog.visible, what + ": open")
	_check(dialog.title != "", what + ": has its title")
	var title_height: int = dialog.get_theme_constant("title_height")
	_check(title_height == 56, "%s: the title strip is 56 px, not %d" % [what, title_height])
	# What the engine draws: WindowChrome.polish puts the word on the window itself, because an
	# embedded window's cache does not take the theme's title word up.
	_check(
		dialog.get_theme_font_size("title_font_size") == UiTheme.TITLE,
		(
			"%s: the drawn title is 28 px, not %d"
			% [what, dialog.get_theme_font_size("title_font_size")]
		)
	)
	var title_font: Font = dialog.get_theme_font("title_font")
	_check(
		title_font != null and title_font.resource_path == UiTheme.SEMIBOLD,
		"%s: the drawn title is SemiBold" % what
	)
	_check(
		dialog.get_theme_constant("buttons_min_width") == 160,
		"%s: the buttons are at least 160 wide" % what
	)
	_check(
		dialog.get_theme_constant("buttons_min_height") == UiTheme.BUTTON_HEIGHT,
		"%s: the buttons are 48 tall (stage 1, п. 2)" % what
	)
	_check(
		dialog.get_theme_constant("buttons_separation") == 16,
		"%s: the buttons stand 16 apart" % what
	)
	var ok: Button = dialog.get_ok_button()
	var cancel: Button = dialog.get_cancel_button()
	var ok_box: StyleBoxFlat = ok.get_theme_stylebox("normal") as StyleBoxFlat
	var cancel_box: StyleBoxFlat = cancel.get_theme_stylebox("normal") as StyleBoxFlat
	_check(
		ok.text == main_action, "%s: the main button says %s, not %s" % [what, main_action, ok.text]
	)
	_check(ok.visible and cancel.visible, "%s: both ways out are shown" % what)
	_check(
		ok_box != null and ok_box.bg_color.is_equal_approx(UiTheme.ACCENT),
		"%s: the main button is orange, not %s" % [what, ok.get_theme_stylebox("normal")]
	)
	_check(
		ok.get_theme_color("font_color").is_equal_approx(UiTheme.ON_ACCENT),
		"%s: the main button's words are light" % what
	)
	_check(
		cancel_box != null and not cancel_box.bg_color.is_equal_approx(UiTheme.ACCENT),
		"%s: the Cancel stays white" % what
	)
	_check(
		cancel.position.x + cancel.size.x < ok.position.x,
		"%s: Cancel stands to the left of the main button" % what
	)
	var oranges: int = 0
	var at_right: bool = true
	for child: Node in ok.get_parent().get_children():
		var button: Button = child as Button
		if button == null or not button.visible:
			continue
		_check(
			button.size.y >= UiTheme.BUTTON_HEIGHT - 0.5,
			"%s: %s is 48 tall, not %s" % [what, button.text, button.size]
		)
		_check(
			button.size.x >= 160.0 - 0.5,
			"%s: %s is at least 160 wide, not %s" % [what, button.text, button.size]
		)
		var button_box: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
		var orange: bool = (
			button_box != null and button_box.bg_color.is_equal_approx(UiTheme.ACCENT)
		)
		if orange:
			oranges += 1
		if button.position.x > ok.position.x + 0.5:
			at_right = false
	_check(oranges == 1, "%s: one orange button in the window, not %d" % [what, oranges])
	_check(at_right, "%s: the main button is the rightmost" % what)
	if fixed:
		_check(
			dialog.size.x == 480, "%s: 480 wide as a small question, not %d" % [what, dialog.size.x]
		)
	var bounds: int = ceili(dialog.get_contents_minimum_size().y) + title_height + 26
	_check(
		dialog.size.y <= bounds,
		(
			"%s: no empty height: %d vs %d"
			% [what, dialog.size.y, dialog.get_contents_minimum_size().y]
		)
	)


func _settle() -> void:
	for i: int in range(6):
		await process_frame


## The WCAG relative luminance of `color` (sRGB, as the theme writes it).
static func _luminance(color: Color) -> float:
	var linear: Array[float] = []
	for channel: float in [color.r, color.g, color.b]:
		linear.append(
			channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055) / 1.055, 2.4)
		)
	return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


## The WCAG contrast of two colours: 1 for the same, 21 for black on white.
static func _contrast(one: Color, other: Color) -> float:
	var first: float = _luminance(one)
	var second: float = _luminance(other)
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("DIALOG LOOK SMOKE TEST FAILED: " + what)
