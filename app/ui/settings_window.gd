class_name SettingsWindow
extends AcceptDialog
## The settings in one window, as the riders know it from the market's leading app (R345): the
## sheets switched by the tabs along the top — **Settings** (the interface, the video and
## graphics, the sound), **Rider** (the rider, then the bike, then the road) and **Connection**
## (the five device slots and a scan). The Workouts page lives in the start page's own top row
## (MENYU.md, этап 2, п. 5), not here. Drawn by `UiTheme`: a dark frame, a light page, blue
## segments, an orange action.
##
## The cog at the top right of the start page opens it (R83), and so does a ride's menu. The
## settings the rider asked to keep out of the window are not built here at all: they stay in the
## code, in `SettingsDialog` and the profile, ready to be shown again (R344).

## The rider's figures changed: the start page refreshes its courses and the bike's line.
signal riders_changed

## The sheets, in the order their tabs stand.
enum Sheet { PROGRAM, RIDER, CONNECTION }

var _tabs: TabContainer = TabContainer.new()
var _program: ProgramSheet = ProgramSheet.new()
var _rider: RiderSheet = RiderSheet.new()
var _connection: ConnectionSheet = ConnectionSheet.new()
var _orqwa: OrqwaApp


func _ready() -> void:
	theme = UiTheme.build()
	title = tr("Settings")
	ok_button_text = tr("OK")
	min_size = Vector2i(760, 480)
	# i18n-begin
	for page: Array in [
		[_program, "Settings"],
		[_rider, "Rider"],
		[_connection, "Connection"],
	]:
		# i18n-end
		var sheet: Control = page[0]
		var title: String = page[1]
		sheet.name = title
		_tabs.add_child(sheet)
	add_child(_tabs)
	UiTheme.paint_primary(get_ok_button())
	confirmed.connect(_save)
	# The sheets take their content when the rider turns to them, not only when the window is
	# opened on one (R345).
	_tabs.tab_changed.connect(_on_tab_changed)


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	_program.bind(orqwa)
	_rider.bind(orqwa)
	_connection.bind(orqwa)


## Opens on `sheet`, showing everything as the app has it now. Each sheet is one screen: the
## window is the size the sheets are laid out for, and a smaller window reflows them (R94).
func open(sheet: int = Sheet.PROGRAM) -> void:
	_tabs.current_tab = clampi(sheet, 0, Sheet.CONNECTION)
	_program.refresh()
	_rider.refresh()
	_connection.refresh()
	# The window keeps its size whatever the sheet: only the middle scrolls (MENYU.md, этап 1,
	# п. 3). Without this the bounds grow the window to the sheet's content.
	WindowBounds.attach(self).fit_contents = false
	UiScale.popup(self, Vector2i(1040, 760))


## Makes sure the devices the rider chose are connected (R41); false when the trainer is not.
func connect_selected() -> bool:
	return _connection.connect_selected()


## How a slot's device is doing, by the core's role name; "" when none is chosen.
func state_of(role: String) -> String:
	return _connection.state_of(role)


## Scans for every device, as the sheet's button does (R107).
func scan() -> void:
	_connection.scan()


func _save() -> void:
	if _rider.save():
		riders_changed.emit()


## A sheet turned to by the bar's click: its children take their content once more.
func _on_tab_changed(index: int) -> void:
	if index == Sheet.PROGRAM:
		_program.refresh()
	elif index == Sheet.RIDER:
		_rider.refresh()
	elif index == Sheet.CONNECTION:
		_connection.refresh()
