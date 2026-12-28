class_name SettingsWindow
extends AcceptDialog
## The settings in one window, as the riders know it from the market's leading app (R345): four
## sheets, each one screen with no scrolling inside it, switched by the tabs along the top —
## **Settings** (the interface, the video and graphics, the sound), **Rider** (the rider, then
## the bike, then the road), **Connection** (the five device slots and a scan) and **Workouts**
## (the library, the editor, the plan's steps and their chart). Drawn by `UiTheme`: a dark
## frame, a light page, blue segments, an orange action.
##
## The cog at the top right of the start page opens it (R83), and so does a ride's menu. The
## settings the rider asked to keep out of the window are not built here at all: they stay in the
## code, in `SettingsDialog` and the profile, ready to be shown again (R344).

## The rider's figures changed: the start page refreshes its courses and the bike's line.
signal riders_changed

## The sheets, in the order their tabs stand.
enum Sheet { PROGRAM, RIDER, CONNECTION, WORKOUTS }

var _tabs: TabContainer = TabContainer.new()
var _program: ProgramSheet = ProgramSheet.new()
var _rider: RiderSheet = RiderSheet.new()
var _connection: ConnectionSheet = ConnectionSheet.new()
var _workouts: WorkoutsSheet = WorkoutsSheet.new()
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
		[_workouts, "Workouts"],
	]:
		# i18n-end
		var sheet: Control = page[0]
		var title: String = page[1]
		sheet.name = title
		_tabs.add_child(sheet)
	add_child(_tabs)
	UiTheme.paint_primary(get_ok_button())
	confirmed.connect(_save)
	# AcceptDialog has no `popup_hide` to watch: that signal is a Popup's, as a dropdown's. The
	# dialog goes away through its two ways out, and it hides itself in both, so the workouts tab
	# returns to the page from each of them (R345).
	confirmed.connect(release)
	canceled.connect(release)
	# The sheets take their content when the rider turns to them, not only when the window is
	# opened on one (R345): the bar's click changes the tab, and the workouts sheet is the start
	# page's page, borrowed while the window is open. Nothing asked for the borrowing on a click,
	# so the sheet stood with its caption over an empty room.
	_tabs.tab_changed.connect(_on_tab_changed)


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	_program.bind(orqwa)
	_rider.bind(orqwa)
	_connection.bind(orqwa)
	_workouts.bind(orqwa)


## Opens on `sheet`, showing everything as the app has it now. Each sheet is one screen: the
## window is the size the sheets are laid out for, and a smaller window reflows them (R94).
func open(sheet: int = Sheet.PROGRAM) -> void:
	_tabs.current_tab = clampi(sheet, 0, Sheet.WORKOUTS)
	_program.refresh()
	_rider.refresh()
	_connection.refresh()
	_workouts.refresh()
	if sheet == Sheet.WORKOUTS:
		# The page's workouts live in this sheet while the window is open (R345).
		_workouts.attach()
	# The window keeps its size whatever the sheet: only the middle scrolls (MENYU.md, этап 1,
	# п. 3). Without this the bounds grow the window to the sheet's content.
	WindowBounds.attach(self).fit_contents = false
	UiScale.popup(self, Vector2i(1040, 760))


## The Workouts tab of the start page, shown in this window's sheet and taken back when the
## window closes: one tab, so its courses, its plan for today and its world build stay exactly
## where the start page drives them.
func host_workouts(tab: WorkoutsTab) -> void:
	_workouts.host(tab)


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


## A sheet turned to by the bar's click: the workouts borrow the start page's tab, as opening the
## window on that sheet does. The tab is given back when the window closes (`release`), and the
## borrowing asks twice is the same as once (`attach` knows where its tab stands).
func _on_tab_changed(index: int) -> void:
	if index == Sheet.WORKOUTS:
		_workouts.attach()


## Closing hands the Workouts tab back to the start page. The dialog's two ways out are watched
## in `_ready`; a page that hides the window in code calls this first, as a script cannot
## override the engine's own `hide()` (R345).
func release() -> void:
	_workouts.detach()


## The Workouts sheet is the start page's tab, borrowed while the window is open: a window
## opened from a ride has no tab to borrow, so the sheet is put out of the tabs (R346). The
## tabs are hidden by the name `set_tab_hidden`, which is what this Godot offers a container
## (its bar takes the visible form, as `RideSettingsDialog` shows).
func show_workouts(show: bool) -> void:
	_tabs.set_tab_hidden(Sheet.WORKOUTS, not show)


## Opens the window on its Workouts sheet, the way the header's button does.
func open_workouts() -> void:
	open(Sheet.WORKOUTS)
