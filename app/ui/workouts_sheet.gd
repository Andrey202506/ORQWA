class_name WorkoutsSheet
extends VBoxContainer
## The workouts of the settings window (R21, R56, R58, R81, R345): the Workouts tab of the start
## page, hosted here so a rider sets up a workout where they also set everything else — the
## library of built-in and imported workouts (ZWO, ERG, FIT), the editor, today's plan, a workout
## ridden on a course or on its own with the HUD alone, ERG holding the watts, and Start.
##
## Under the tab, the steps of the plan the chart shows, opened by a click: a workout whose steps
## are folded is one line, and the chart's effort line and its tips (R345) say the rest. The tab
## is the start page's own: taken when the window opens and given back as it closes, so its
## course's world build and its plan stay driven by one page.

## The most steps the list shows before it says how many more there are.
const SHOWN_STEPS: int = 12

var _tab: WorkoutsTab
var _summary: Label = Label.new()
var _fold: Button = Button.new()
var _steps: VBoxContainer = VBoxContainer.new()
var _unfolded: bool = false
## The page the tab came from, to give it back (the window hosts it while it is open).
var _home: Node = null
var _home_index: int = -1


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	_summary.add_theme_font_size_override("font_size", UiTheme.HINT)
	_summary.add_theme_color_override("font_color", UiTheme.MUTED)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fold.add_theme_color_override("font_color", UiTheme.INFO)
	_fold.add_theme_color_override("font_hover_color", UiTheme.INFO)
	_fold.focus_mode = Control.FOCUS_NONE
	_fold.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_fold.pressed.connect(_toggle)
	_steps.add_theme_constant_override("separation", UiTheme.NEAR)
	var block: VBoxContainer = VBoxContainer.new()
	block.add_theme_constant_override("separation", UiTheme.NEAR)
	block.add_child(_fold)
	block.add_child(_summary)
	block.add_child(_steps)
	# The sheet's own scroll: the plan's steps unfold to a line each, and a long plan would ask
	# the window for more room than the layouts are made for (R94). `scrolling` builds the
	# container and takes the content into it - the page is a plain page above it.
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", UiTheme.NEAR)
	body.add_child(_title())
	body.add_child(block)
	# The body fills the sheet above the tab it hosts: a scroll that reserves its bar asks for no
	# height of its own, and a sheet of rows would hand it none, clipping the plan's steps away
	# (R94, R345). Both fill, so the taller tab keeps its own room and the steps take what is left.
	var scroll: ScrollContainer = UiTheme.sheet_body(body)
	# The fold and its line keep a strip of their own: the sheet's two parts both ask for the
	# room, and a scroll that names no floor of its own is given none in the smallest window.
	scroll.custom_minimum_size.y = 80.0
	add_child(scroll)


func _title() -> Control:
	var caption: Label = Label.new()
	caption.text = tr("Workouts")
	caption.add_theme_font_override("font", UiTheme.font_semibold())
	caption.add_theme_font_size_override("font_size", UiTheme.HINT)
	caption.add_theme_color_override("font_color", UiTheme.MUTED)
	caption.uppercase = true
	return caption


## The tab this sheet hosts, connected once to its plan.
func host(tab: WorkoutsTab) -> void:
	if _tab == tab:
		return
	_tab = tab
	_tab.plan_changed.connect(refresh)
	refresh()


## The app the hosted tab already talks to; the sheet needs nothing of its own.
func bind(_orqwa: OrqwaApp) -> void:
	refresh()


## Shows the steps of the plan the tab's chart shows.
func refresh() -> void:
	for child: Node in _steps.get_children():
		_steps.remove_child(child)
		child.queue_free()
	if _tab == null:
		_fold.visible = false
		_summary.visible = false
		return
	var plan: Dictionary = _tab.workout().get("plan", {})
	var steps: Array = plan.get("steps", [])
	_fold.visible = not steps.is_empty()
	_summary.visible = not steps.is_empty()
	if steps.is_empty():
		return
	_fold.text = tr("Steps (%d)") % steps.size()
	var seconds: float = 0.0
	for entry: Dictionary in steps:
		# The plan's steps come from the core as a dictionary of Variants: read each figure as a
		# typed value, as casting a Variant is unsafe for this project's typed-strict build.
		var step_seconds: float = entry["duration_s"]
		seconds += step_seconds
	var plan_name: String = plan.get("name", "")
	_summary.text = (
		"%s · %s · %s"
		% [
			plan_name,
			UiTheme.duration(seconds),
			tr("%d steps") % steps.size(),
		]
	)
	_steps.visible = _unfolded
	if not _unfolded:
		return
	var shown: int = mini(steps.size(), SHOWN_STEPS)
	for index: int in range(shown):
		var step: Dictionary = steps[index]
		_steps.add_child(_step_row(index + 1, step))
	if steps.size() > shown:
		var more: Label = Label.new()
		more.text = tr("+ %d more steps") % (steps.size() - shown)
		more.add_theme_font_size_override("font_size", UiTheme.HINT)
		more.add_theme_color_override("font_color", UiTheme.MUTED)
		_steps.add_child(more)


## Takes the start page's tab into this sheet, as the window opening asks.
func attach() -> void:
	if _tab == null:
		return
	var parent: Node = _tab.get_parent()
	if parent == self:
		return
	if parent != null:
		_home = parent
		_home_index = _tab.get_index()
		parent.remove_child(_tab)
	add_child(_tab)
	# The page reads as a heading, the workouts themselves, then their steps.
	move_child(_tab, 1)
	_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab.show()
	# Borrowed into the light sheet, the page's top words go dark; on the start page's field
	# they are white (24.12, запись Claude 19:30, п. 2: «эта же страница стоит и листом в
	# настройках на светлом: там слова должны остаться тёмными»).
	_tab.set_on_page(false)
	refresh()


## Gives the tab back to the page it came from, at the place it stood, as the window closing asks.
func detach() -> void:
	if _tab == null or _home == null:
		return
	if _tab.get_parent() == self:
		remove_child(_tab)
	_home.add_child(_tab)
	_tab.set_on_page(true)
	if _home_index >= 0:
		_home.move_child(_tab, _home_index)
	_home = null
	_home_index = -1


## One step of the plan: its number, how long it lasts, and the watts it asks at the effort the
## rider set (R345).
func _step_row(number: int, step: Dictionary) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.NEAR)
	var where: Label = Label.new()
	where.text = "%d." % number
	where.add_theme_color_override("font_color", UiTheme.MUTED)
	where.custom_minimum_size.x = 26
	row.add_child(where)
	var name: Label = Label.new()
	# The step's own cue is the author's words, as the plan's description is.
	name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var message: String = step.get("message", "")
	name.text = message if not message.is_empty() else tr("Steady")
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name)
	var ask: Label = Label.new()
	ask.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ask.add_theme_font_override("font", UiTheme.font_semibold())
	var all_out: bool = step.get("all_out", false)
	if all_out:
		ask.text = tr("All out")
	else:
		var watts: Variant = step["from_w"]
		if watts == null:
			ask.text = tr("Free")
		else:
			var target: float = watts
			ask.text = "%d %s" % [roundi(target), Units.word("W")]
	row.add_child(ask)
	var length: Label = Label.new()
	length.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	length.add_theme_color_override("font_color", UiTheme.MUTED)
	length.custom_minimum_size.x = 64
	length.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var step_seconds: float = step["duration_s"]
	length.text = UiTheme.duration(step_seconds)
	row.add_child(length)
	return row


func _toggle() -> void:
	_unfolded = not _unfolded
	refresh()
