class_name ConnectionSheet
extends VBoxContainer
## The devices a ride needs, as Zwift's paired devices are (R5, R41, R71, R72, R75, R76, R345):
## five slots — the trainer that makes the resistance, the power meter that measures it, the
## cadence, the heart rate, and the control in the rider's hands — each a card saying what it
## holds and how that device is doing, and one card for a scan that looks for every device at
## once. A device is connected the moment it is chosen, and the devices used last connect by
## themselves (R41).
##
## The phone remote, the shifter's buttons and what each press does, the fake trainer in the
## list and the batteries and figures a device reports are kept out of this window, as the rider
## asked: they stay in the code, on `DevicesTab` (R228, #139, R80, R97), which the app's own
## checks keep honest.

## The device roles, by the core's name for each kind (R82).
const TRAINER: String = "trainer"
const POWER_METER: String = "power_meter"
const CADENCE: String = "cadence"
const HEART_RATE: String = "heart_rate"
const CONTROLLER: String = "controller"
const ROLES: Array[String] = [TRAINER, POWER_METER, CADENCE, HEART_RATE, CONTROLLER]
## The cadence choices that are no sensor, by the core's name (R72).
const CADENCE_SOURCES: Dictionary[int, String] = {
	-1: "automatic",
	-2: "trainer",
	-3: "power_meter",
}
const NONE: int = -1
## A device used last that the scan has not shown yet: shown by name, and choosing it looks
## again (R69).
const REMEMBERED: int = -9
const SCAN_SECONDS: float = 5.0
# i18n-begin
## Each slot's caption, in the slots' order.
const CAPTIONS: Dictionary[String, String] = {
	TRAINER: "Trainer · resistance",
	POWER_METER: "Power meter",
	CADENCE: "Cadence",
	HEART_RATE: "Heart rate",
	CONTROLLER: "Control",
}
# i18n-end
## How a slot's device is doing, as `UiTheme` colours it (R76).
# i18n-begin
const STATE_LABELS: Dictionary[String, String] = {
	"searching": "Searching…",
	"connecting": "Connecting…",
	"connected": "Connected",
	"reconnecting": "Reconnecting…",
	"missing": "Not found",
	"failed": "Failed",
}
# i18n-end
## The core's kind of device each slot's devices are (R80).
const KINDS: Dictionary[String, String] = {
	TRAINER: "trainer",
	POWER_METER: "power_meter",
	CADENCE: "cadence_sensor",
	HEART_RATE: "heart_rate",
	CONTROLLER: "controller",
}
## The command each slot connects a scanned device with, and the one that lets it go.
const CONNECT: Dictionary[String, String] = {
	POWER_METER: "connect_power_meter",
	CADENCE: "connect_cadence_sensor",
	HEART_RATE: "connect_heart_rate",
	CONTROLLER: "connect_controller",
}
const DISCONNECT: Dictionary[String, String] = {
	POWER_METER: "disconnect_power_meter",
	CADENCE: "disconnect_cadence_sensor",
	HEART_RATE: "disconnect_heart_rate",
	CONTROLLER: "disconnect_controller",
}

var _scan_button: Button = Button.new()
var _scan_note: Label = Label.new()
var _options: Dictionary[String, OptionButton] = {}
var _states: Dictionary[String, String] = {}
var _state_labels: Dictionary[String, Label] = {}
## Each slot's line with the point and the state: hidden while it has no word, so an empty line
## does not push the name above the middle of the row.
var _state_rows: Dictionary[String, HBoxContainer] = {}
var _state_dots: Dictionary[String, Panel] = {}
var _expected: Dictionary[String, String] = {}
var _names: Dictionary[int, String] = {}
var _searching: String = ""
var _rider: String = ""
var _orqwa: OrqwaApp


func _init() -> void:
	add_theme_constant_override("separation", UiTheme.NEAR)
	# The devices are rows of one column (MENYU.md, этап 2, п. 7): a row each, the scan below.
	var slots: VBoxContainer = VBoxContainer.new()
	slots.add_theme_constant_override("v_separation", UiTheme.NEAR)
	for role: String in ROLES:
		slots.add_child(_slot(role))
	slots.add_child(_scan_slot())
	# The body fills the sheet, as the other sheets' do (R345).
	add_child(UiTheme.sheet_body(slots))
	_reset()


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	_orqwa.devices_found.connect(_on_devices_found)
	_orqwa.device_connected.connect(_on_device_connected)
	_orqwa.device_disconnected.connect(_on_device_disconnected)
	_orqwa.device_failed.connect(_on_device_failed)
	_orqwa.remembered_missing.connect(_on_remembered_missing)
	_orqwa.profile_changed.connect(_on_profile_changed)
	_rider = _orqwa.profile().get("id", "")
	_reconnect_remembered()


## Shows what the app's devices are doing now: the devices used last reconnect by themselves,
## and each slot keeps the device the rider has.
func refresh() -> void:
	if _orqwa == null:
		return


## Makes sure the chosen trainer and the rest are connected, as choosing them already did;
## false when the trainer cannot be (R41).
func connect_selected() -> bool:
	var connected: bool = true
	for role: String in ROLES:
		connected = _choose(role) and connected
	return connected


## How a slot's device is doing: "" for none chosen, else one of `STATE_LABELS`' keys (R76).
func state_of(role: String) -> String:
	return _states.get(role, "")


## Looks for every device at once (R107).
func scan() -> void:
	if _orqwa == null:
		return
	_set_searching(true)
	_show_scan(tr("Scanning…"))
	_orqwa.scan(SCAN_SECONDS)


## A slot: its caption, the device it holds with a search of its own, and how that device is
## doing (R76).
func _slot(role: String) -> Control:
	# The row of a device (MENYU.md, этап 2, п. 7): its name and state with the point at the left,
	# the device's choice of 320 and its Search at the right.
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.MIDDLE)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = 64.0
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.custom_minimum_size.x = 140.0
	titles.add_theme_constant_override("separation", 2)
	var label: Label = Label.new()
	label.text = tr(CAPTIONS[role])
	label.add_theme_font_override("font", UiTheme.font_semibold())
	label.add_theme_font_size_override("font_size", UiTheme.BODY)
	label.add_theme_color_override("font_color", UiTheme.TEXT)
	titles.add_child(label)
	var state: Label = Label.new()
	state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	state.add_theme_font_size_override("font_size", UiTheme.HINT)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state_labels[role] = state
	_states[role] = ""
	# The state's colour lives in the point at the left of its words; the words stay the window's
	# ink (MENYU.md, этап 0, п. 10: «Connected» was green on white).
	state.add_theme_color_override("font_color", UiTheme.TEXT)
	state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var point: Panel = WindowNotes.dot(UiTheme.MUTED)
	_state_dots[role] = point
	var seen: HBoxContainer = HBoxContainer.new()
	seen.add_theme_constant_override("separation", 8)
	seen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seen.add_child(point)
	seen.add_child(state)
	_state_rows[role] = seen
	titles.add_child(seen)
	row.add_child(titles)
	var option: OptionButton = OptionButton.new()
	# Device names the riders know from their own sensors are never translated.
	option.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	option.custom_minimum_size = Vector2(320.0, 48.0)
	option.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.narrowable(option)
	option.item_selected.connect(func(_index: int) -> void: _choose(role))
	_options[role] = option
	var search: Button = Button.new()
	search.text = tr("Search")
	search.custom_minimum_size.y = 48.0
	search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	search.focus_mode = Control.FOCUS_NONE
	search.pressed.connect(func() -> void: _on_search(role))
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", UiTheme.NEAR)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(option)
	line.add_child(search)
	row.add_child(line)
	# The same frame as the settings' other rows: 24 px at the sides and the 1 px rule below
	# (Claude 16:30, п. 12).
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.border_color = UiTheme.EDGE
	box.border_width_bottom = 1
	box.content_margin_left = 24.0
	box.content_margin_right = 24.0
	var plate: PanelContainer = PanelContainer.new()
	plate.add_theme_stylebox_override("panel", box)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_child(row)
	return plate


func _scan_slot() -> Control:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", UiTheme.NEAR)
	var label: Label = Label.new()
	label.text = tr("Every device")
	label.uppercase = true
	label.add_theme_font_override("font", UiTheme.font_semibold())
	label.add_theme_font_size_override("font_size", UiTheme.HINT)
	label.add_theme_color_override("font_color", UiTheme.MUTED)
	rows.add_child(label)
	_scan_button.text = tr("Scan for all devices")
	_scan_button.custom_minimum_size = Vector2(0, 40)
	_scan_button.pressed.connect(scan)
	UiTheme.paint_secondary(_scan_button)
	rows.add_child(_scan_button)
	_scan_note.text = tr("Wake the devices first.")
	_scan_note.add_theme_font_size_override("font_size", UiTheme.HINT)
	_scan_note.add_theme_color_override("font_color", UiTheme.MUTED)
	_scan_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_scan_note)
	return UiTheme.card(rows)


## The fixed entries of a slot: what it means to have no device of that kind, and, for the
## cadence, the sources that are no sensor (R72).
func _reset() -> void:
	# i18n-begin
	var none: Dictionary[String, String] = {
		TRAINER: "No trainer",
		POWER_METER: "None",
		CADENCE: "Automatic",
		HEART_RATE: "None",
		CONTROLLER: "None",
	}
	# The lists are as wide as the field: the choice is a short word, and what it means rides in
	# the tooltip (MENYU.md, этап 0: «выбор обрезан в списке»).
	var hint: Dictionary[String, String] = {
		POWER_METER: "None (the trainer measures)",
		CONTROLLER: "None (keyboard: ↑ / ↓)",
	}
	# i18n-end
	for role: String in ROLES:
		var option: OptionButton = _options[role]
		option.clear()
		option.add_item(tr(none[role]))
		if hint.has(role):
			option.set_item_tooltip(0, tr(hint[role]))
		option.set_item_metadata(0, NONE)
		if role == CADENCE:
			for source: int in [-2, -3]:
				option.add_item(tr("Trainer") if source == -2 else tr("Power meter"))
				option.set_item_metadata(option.item_count - 1, source)
		option.select(0)
	_names.clear()
	_show_state(TRAINER, "")
	for role: String in ROLES:
		var state: String = _states.get(role, "")
		_show_state(role, state)
	_select_cadence_source()


func _on_devices_found(devices: Array) -> void:
	_set_searching(false)
	var remembered: Array[int] = []
	_reset()
	for device: Dictionary in devices:
		var index: int = device["index"]
		if device["remembered"]:
			remembered.append(index)
		_names[index] = device["name"]
		var label: String = device["name"]
		if device["rssi"] != null:
			label += "  (%d dBm)" % device["rssi"]
		var kind: String = device["kind"]
		var role: String = _role_of(kind)
		if role.is_empty():
			continue
		var option: OptionButton = _options[role]
		option.add_item(label)
		option.set_item_metadata(option.item_count - 1, index)
	_show_scan(tr("Found %d device(s)") % devices.size())
	# The devices used last win; a slot's own search takes the nearest of its kind (R76).
	var searched: String = _searching
	_searching = ""
	for role: String in ROLES:
		_pick(role, remembered, searched)
	for role: String in ROLES:
		_choose(role)


## The role a scanned device's kind belongs to.
func _role_of(kind: String) -> String:
	for role: String in KINDS:
		if KINDS[role] == kind:
			return role
	return ""


## Chooses what the scan listed for `role`: a device used last, the nearest of a slot's own
## search, else the first of its kind.
func _pick(role: String, remembered: Array[int], searched: String) -> void:
	var option: OptionButton = _options[role]
	var kept: String = _expected.get(role, "")
	if not kept.is_empty():
		for index: int in range(option.item_count):
			if _names.get(option.get_item_metadata(index), "") == kept:
				option.select(index)
				return
	for index: int in range(option.item_count):
		if remembered.has(option.get_item_metadata(index)):
			option.select(index)
			return
	if role == searched:
		var scanned: int = _first_scanned(option)
		if scanned >= 0:
			option.select(scanned)
			return
		_show_state(role, "missing")


func _first_scanned(option: OptionButton) -> int:
	for index: int in range(option.item_count):
		var metadata: int = option.get_item_metadata(index)
		if metadata >= 0:
			return index
	return -1


func _on_search(role: String) -> void:
	_searching = role
	_show_state(role, "searching")
	_set_searching(true)
	scan()


func _set_searching(on: bool) -> void:
	_scan_button.disabled = on


## Connects the slot's choice at once (R76); false only for a trainer the ride cannot have.
func _choose(role: String) -> bool:
	if _orqwa == null:
		return false
	if role == TRAINER:
		return _choose_trainer()
	_choose_device(role)
	return true


## The trainer the slot holds: a device used last is looked for again, a scanned one is
## connected, and no trainer in the slot is a ride that cannot start (R41) — the fake trainer of
## the tests stays out of this window (R345).
func _choose_trainer() -> bool:
	var index: int = _chosen(TRAINER)
	if index == REMEMBERED:
		return _look_again(TRAINER)
	if index == NONE:
		# The slot holds nothing - and the core may still have a trainer: a ride of the group's
		# preparation, a device the app paired on its own, the simulated one of the checks. Then
		# the ride can go, and the trainer standing there is not touched (22.12, п. 1 порядка
		# Claude). R41 keeps its rule: no trainer in the slot and none at the core is a ride that
		# cannot start, and the sheet says what to do.
		if _orqwa.trainer_connected():
			return true
		_expected.erase(TRAINER)
		_show_state(TRAINER, "")
		return false
	return _connect(TRAINER, index)


## The slot's own device: a cadence that is no sensor (R72), the absence of a device — which lets
## the slot's own go — or a scanned one, connected at once (R76).
func _choose_device(role: String) -> void:
	var index: int = _chosen(role)
	if index == REMEMBERED:
		_look_again(role)
	elif role == CADENCE and CADENCE_SOURCES.has(index):
		_orqwa.set_cadence_source(CADENCE_SOURCES[index])
		_expected.erase(role)
		_show_state(role, "")
	elif index == NONE:
		if DISCONNECT.has(role) and _expected.has(role):
			_orqwa.call(DISCONNECT[role])
		_expected.erase(role)
		_show_state(role, "")
	else:
		_connect(role, index)


## The slot's choice: a scan index, a fixed source, [constant REMEMBERED], or none.
func _chosen(role: String) -> int:
	var selected: Variant = _options[role].get_selected_metadata()
	if selected == null:
		return NONE
	# A Variant read as a typed value: casting it is unsafe for the project's typed-strict build.
	var chosen: int = selected
	return chosen


## Connects the scanned device the slot holds and says how it is doing (R76).
func _connect(role: String, index: int) -> bool:
	var expected: String = _names.get(index, "")
	if _keeps(role, expected):
		return true
	_expected[role] = expected
	var connecting: bool = (
		_orqwa.connect_trainer(index) if role == TRAINER else _orqwa.call(CONNECT[role], index)
	)
	_show_state(role, "connecting" if connecting else "failed")
	return connecting


## The slot already has `expected` on its way or connected: nothing to do (R76).
func _keeps(role: String, expected: String) -> bool:
	return (
		_expected.get(role, "") == expected
		and _states.get(role, "") in ["connected", "connecting", "reconnecting"]
	)


## The rider chose a device used last that the scan did not show: look for it again (R69).
func _look_again(role: String) -> bool:
	_show_state(role, "connecting")
	_set_searching(true)
	_show_scan(tr("Reconnecting your devices…"))
	return _orqwa.reconnect_devices()


func _reconnect_remembered() -> void:
	if _orqwa.reconnect_remembered():
		_set_searching(true)
		_show_scan(tr("Reconnecting your devices…"))
	_show_remembered()


## The devices the app has, by name, before any scan has filled the slots (R41).
func _show_remembered() -> void:
	for device: Dictionary in _orqwa.devices():
		var kind: String = device["kind"]
		var role: String = _role_of(kind)
		if role.is_empty():
			continue
		var device_name: String = device["name"]
		_expected[role] = device_name
		_show_placeholder(role, device_name)
		_show_state(role, "connected" if device["state"] == "connected" else "connecting")


func _show_placeholder(role: String, device_name: String) -> void:
	var option: OptionButton = _options[role]
	for index: int in range(option.item_count):
		if option.get_item_metadata(index) == REMEMBERED:
			option.remove_item(index)
			break
	option.add_item(device_name)
	option.set_item_metadata(option.item_count - 1, REMEMBERED)
	option.select(option.item_count - 1)


func _on_device_connected(device_name: String) -> void:
	for role: String in ROLES:
		if _expected.get(role, "") == device_name:
			_show_state(role, "connected")
		elif _selected_name(role) == device_name:
			_expected[role] = device_name
			_show_state(role, "connected")


func _on_device_disconnected(device_name: String) -> void:
	for role: String in ROLES:
		if _expected.get(role, "") == device_name:
			_show_state(role, "reconnecting")


func _on_device_failed(device_name: String, reason: String) -> void:
	for role: String in ROLES:
		if _expected.get(role, "") == device_name:
			_show_state(role, "failed", reason)


func _on_remembered_missing(names: PackedStringArray) -> void:
	for role: String in ROLES:
		var kept: String = _expected.get(role, "")
		if names.has(kept):
			_show_state(role, "missing")
	_show_scan(tr("Not found: %s. Wake the devices, then scan again.") % ", ".join(names))


## Another rider rides: their own devices, and the slots start afresh (R82).
func _on_profile_changed() -> void:
	var rider: String = _orqwa.profile().get("id", "")
	if rider == _rider:
		return
	_rider = rider
	_searching = ""
	_expected.clear()
	for role: String in ROLES:
		_states[role] = ""
		_show_state(role, "")
	_reset()
	_reconnect_remembered()


func _selected_name(role: String) -> String:
	var option: OptionButton = _options[role]
	var chosen: Variant = option.get_selected_metadata()
	if chosen == null:
		return ""
	return _names.get(chosen, option.get_item_text(option.selected))


func _show_scan(text: String) -> void:
	_scan_note.text = text


func _show_state(role: String, state: String, reason: String = "") -> void:
	_states[role] = state
	var label: Label = _state_labels[role]
	var text: String = tr(STATE_LABELS[state]) if STATE_LABELS.has(state) else ""
	if not reason.is_empty():
		text += ": " + tr(reason)
	label.text = text
	if _state_rows.has(role):
		_state_rows[role].visible = not text.is_empty()
	if _state_dots.has(role):
		WindowNotes.recolour(_state_dots[role], _state_color(state))
		# A point without a word under the name says nothing: hide it (Claude 16:30, п. 12).
		_state_dots[role].visible = not text.is_empty()


## Green when it worked, amber on its way, red when the device is not there (R76).
func _state_color(state: String) -> Color:
	if state == "connected":
		return Color(0.11, 0.55, 0.33)
	if state in ["searching", "connecting", "reconnecting"]:
		return Color(0.7, 0.45, 0.05)
	if state in ["missing", "failed"]:
		return Color(0.75, 0.22, 0.25)
	return UiTheme.MUTED


## Shows the cadence source the rider chose before (R72).
func _select_cadence_source() -> void:
	if _orqwa == null:
		return
	var source: String = _orqwa.cadence_source()
	var option: OptionButton = _options[CADENCE]
	for index: int in range(option.item_count):
		var metadata: Variant = option.get_item_metadata(index)
		if CADENCE_SOURCES.get(metadata, "") == source:
			option.select(index)
			return
