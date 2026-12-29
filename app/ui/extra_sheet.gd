class_name ExtraSheet
extends VBoxContainer
## The "More" tab of the settings window (MENYU.md, этап 2; ZADANIE.md, раздел Д): the rare and
## technical settings that are visible now and the About page with the licences, returned as the
## program is under the GPL. Everything the rider asked to hide stays hidden and in the code
## (`GraphicsSettings`, `CourseSettings`, `SettingsDialog`; R344, R345).

var _about_button: Button = Button.new()
var _about: AboutPage = AboutPage.new()
var _about_window: AcceptDialog
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	_about_button.text = tr("About RideBack")
	_about_button.tooltip_text = tr("The version, the licence and the licence notices of its parts")
	_about_button.pressed.connect(_open_about)
	(
		column
		. add_child(
			(
				UiTheme
				. row(
					tr("About"),
					_about_button,
					tr("The version, the licence and the licence notices of its parts"),
				)
			)
		)
	)
	add_child(UiTheme.sheet_body(column))


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa


## The About page with the licence notices, in a window of its own: it scrolls, so it keeps its
## size while the notices are long.
func _open_about() -> void:
	if _about_window == null:
		_build_about()
	WindowBounds.attach(_about_window).fit_contents = false
	UiScale.popup(_about_window, Vector2i(900, 640))


func _build_about() -> void:
	_about_window = AcceptDialog.new()
	_about_window.theme = UiTheme.build()
	_about_window.title = tr("About RideBack")
	_about_window.ok_button_text = tr("OK")
	UiTheme.paint_primary(_about_window.get_ok_button())
	if _orqwa != null:
		_about.bind(_orqwa)
	_about_window.add_child(UiTheme.sheet_body(_about))
	add_child(_about_window)
