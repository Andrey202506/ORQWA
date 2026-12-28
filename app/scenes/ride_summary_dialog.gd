class_name RideSummaryDialog
extends AcceptDialog
## A quick summary over the finished ride (R113), with a line on its place in the rider's week
## (R124) and its times on the rider's segments (R304), which a card at the finish may not have
## had time to tell; charts and uploads stay in its details. A ride that found a better FTP or a
## higher maximum heart rate than the rider's profile knows says so here and keeps it only when
## the rider agrees (R345).

signal closed
signal details_requested(path: String)

const KM_PER_MILE: float = 1.609344
const METERS_PER_FOOT: float = 0.3048

var _orqwa: OrqwaApp
var _path: String = ""
var _name: String = ""
var _title: EditableTitle = EditableTitle.new(tr("Rename the ride"))
var _stats: ReflowGrid = ReflowGrid.new()
var _power_records: PowerRecordBadges = PowerRecordBadges.new()
var _assisted: Label = Label.new()
var _segments: VBoxContainer = VBoxContainer.new()
var _recap: RideRecap = RideRecap.new()
var _confirm_discard: ConfirmationDialog = ConfirmationDialog.new()
## A figure the ride found, offered to the rider: the panel, its words and the button that keeps
## it (R345).
var _offer: PanelContainer = PanelContainer.new()
var _offer_text: Label = Label.new()
var _offer_apply: Button = Button.new()
var _estimates: Dictionary = {}


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa


func _ready() -> void:
	theme = UiTheme.build()
	title = tr("Ride summary")
	# The word the rider asked for on this screen: pressing it keeps the ride recorded, the red
	# button beside it throws the recording away (R346, §1 of the menu plan).
	ok_button_text = tr("Save")
	# And the market's shape of it: the saving button is the orange primary of the screen, the
	# throwing-away stays the red one (R346).
	UiTheme.paint_primary(get_ok_button())
	min_size = Vector2i(560, 300)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", UiTheme.MIDDLE)
	rows.add_child(_title)
	rows.add_child(_offer)
	_assisted.text = tr("Assisted group ride · speed records excluded")
	_assisted.add_theme_color_override("font_color", UiTheme.MUTED)
	_assisted.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_assisted.custom_minimum_size.x = 480
	rows.add_child(_assisted)
	_title.edit_finished.connect(_rename)
	rows.add_child(_recap)
	_stats.max_columns = 3
	_stats.add_theme_constant_override("h_separation", UiTheme.MIDDLE)
	_stats.add_theme_constant_override("v_separation", UiTheme.MIDDLE)
	rows.add_child(_stats)
	_segments.add_theme_constant_override("separation", UiTheme.NEAR)
	rows.add_child(_segments)
	rows.add_child(_power_records)
	add_child(rows)
	var discard: Button = add_button(tr("Discard ride"), true, "discard")
	UiTheme.danger_button(discard)
	# The way of parting with a ride is drawn as the app draws deleting everywhere else: the
	# plugin's bin, beside the word (R346).
	discard.icon = UiIcons.texture("bin")
	# The way of parting with a ride, drawn as the app draws deleting everywhere else: the
	# plugin's bin (R346).
	discard.icon = UiIcons.texture("bin")
	# The way of parting with a ride the market's screen shows as a bin, and the app's own
	# deleting has always carried the plugin's bin icon (R346).
	discard.icon = UiIcons.texture("bin")
	add_button(tr("View details"), false, "details")
	custom_action.connect(_on_action)
	confirmed.connect(_keep)
	canceled.connect(_cancel)
	_confirm_discard.theme = theme
	_confirm_discard.title = tr("Discard ride?")
	_confirm_discard.dialog_text = tr("The ride and its FIT file are deleted.")
	_confirm_discard.ok_button_text = tr("Discard ride")
	UiTheme.danger_button(_confirm_discard.get_ok_button())
	_confirm_discard.confirmed.connect(_discard)
	add_child(_confirm_discard)
	_build_offer()


## Opens the saved ride in the rider's units, omitting sensor figures it did not record.
func open(path: String) -> void:
	_path = path
	for ride: Dictionary in _orqwa.history():
		if ride["path"] != path:
			continue
		_show_ride(ride)
		return


func _show_ride(ride: Dictionary) -> void:
	var ride_name: String = ride["name"]
	_name = ride_name
	_title.text = ride_name
	var start: int = ride["start_unix_s"]
	_title.placeholder_text = (
		"%s · %s" % [ride["route"], UiTheme.date(start).get_slice(",", 0).rsplit(" ", true, 1)[0]]
	)
	_recap.show_ride(_orqwa, _path)
	_fill_stats(ride)
	_power_records.show_ride(ride)
	var assisted: bool = ride.get("assisted", false)
	var simulated: bool = ride.get("simulated", false)
	_assisted.text = (
		tr("Simulated ride · no records")
		if simulated
		else tr("Assisted group ride · speed records excluded")
	)
	_assisted.visible = assisted or simulated
	var segments: Array = ride.get("segments", [])
	_fill_segments(segments)
	_fill_offer()
	var height: int = 420 if _power_records.visible else 340
	height += (40 if _recap.visible else 0) + (40 if _assisted.visible else 0)
	if _offer.visible:
		height += 60
	if not segments.is_empty():
		height += 40 + 28 * segments.size()
	UiScale.popup(self, Vector2i(640, height))
	get_ok_button().grab_focus()


## The panel offering a figure the ride found (R345): a trophy, the words, and the button that
## keeps them. Refused, the rider's own figures stand.
func _build_offer() -> void:
	# A light plate with dark words: the offer is news of the rider, not the ride's dark screen
	# (Claude 16:30, п. 9: the dark-on-dark contrast was 1.8).
	var box: StyleBoxFlat = UiTheme.box(
		UiTheme.CARD, UiTheme.RADIUS_CARD, UiTheme.MIDDLE, UiTheme.MIDDLE
	)
	box.border_color = Color(UiTheme.GHOST_COLOR, 0.8)
	box.set_border_width_all(2)
	_offer.add_theme_stylebox_override("panel", box)
	_offer.hide()
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", UiTheme.NEAR)
	var mark: TextureRect = TextureRect.new()
	mark.texture = UiIcons.texture("trophy", 22, UiTheme.GHOST_COLOR)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(mark)
	_offer_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_offer_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offer_text.add_theme_font_size_override("font_size", UiTheme.BODY)
	_offer_text.add_theme_color_override("font_color", UiTheme.TEXT)
	line.add_child(_offer_text)
	_offer_apply.text = tr("Apply")
	_offer_apply.focus_mode = Control.FOCUS_NONE
	_offer_apply.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.success_button(_offer_apply)
	_offer_apply.pressed.connect(_apply_estimates)
	line.add_child(_offer_apply)
	_offer.add_child(line)


## What the ride found out about the rider: an FTP and a maximum heart rate worth keeping, offered
## only where they are better than the profile's own figures (R345).
func _fill_offer() -> void:
	_estimates = _orqwa.ride_estimates(_path)
	var parts: PackedStringArray = PackedStringArray()
	var ftp: Variant = _estimates.get("ftp_w")
	var max_hr: Variant = _estimates.get("max_heart_rate_bpm")
	if ftp != null:
		# The bridge's estimates come as Variants: read them as typed values, as casting a Variant
		# is unsafe for this project's typed-strict build (R345).
		var ftp_watts: float = ftp
		parts.append(tr("A ride's FTP: %d W") % roundi(ftp_watts))
	if max_hr != null:
		var peak_bpm: float = max_hr
		parts.append(tr("A ride's maximum heart rate: %d bpm") % roundi(peak_bpm))
	_offer.visible = not parts.is_empty()
	if parts.is_empty():
		return
	_offer_text.text = " · ".join(parts) + " · " + tr("Apply to your profile?")


## Keeps the figures the ride found: the zones, the workouts and the watts the trainer is asked
## for follow them from then on (R345).
func _apply_estimates() -> void:
	var ftp: Variant = _estimates.get("ftp_w")
	var max_hr: Variant = _estimates.get("max_heart_rate_bpm")
	if ftp != null:
		var ftp_watts: float = ftp
		_orqwa.use_ftp(ftp_watts)
	if max_hr != null:
		var peak_bpm: float = max_hr
		_orqwa.use_max_heart_rate(peak_bpm)
	_estimates = {}
	_offer.hide()


## The ride's time and average power on each segment it rode, a ★ where it is the rider's best.
func _fill_segments(segments: Array) -> void:
	for child: Node in _segments.get_children():
		_segments.remove_child(child)
		child.queue_free()
	_segments.visible = not segments.is_empty()
	if segments.is_empty():
		return
	_segments.add_child(UiTheme.caption(tr("Segments")))
	for segment: Dictionary in segments:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", UiTheme.MIDDLE)
		var name_label: Label = Label.new()
		# The rider's own name for it, never translated.
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_label.text = segment["name"]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(name_label)
		var time: Label = Label.new()
		time.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var time_s: float = segment["time_s"]
		var record: bool = segment["record"]
		time.text = UiTheme.duration(time_s)
		if segment["avg_power"] != null:
			var power: float = segment["avg_power"]
			time.text += " · %d %s" % [roundi(power), Units.word("W")]
		time.text += "  ★" if record else ""
		if record:
			time.add_theme_color_override("font_color", UiTheme.SEGMENT_COLOR)
		row.add_child(time)
		_segments.add_child(row)


func _fill_stats(ride: Dictionary) -> void:
	for child: Node in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	var imperial: bool = _orqwa.profile().get("units", "metric") == "imperial"
	var distance_km: float = ride["distance_m"] / 1000.0
	var gain_m: float = ride["elevation_gain_m"]
	var elapsed_s: float = ride["elapsed_s"]
	_stat(tr("Time"), UiTheme.duration(elapsed_s))
	_stat(
		tr("Distance"),
		(
			"%s %s"
			% [
				Units.number(distance_km / KM_PER_MILE if imperial else distance_km, 1),
				Units.distance(imperial)
			]
		)
	)
	_stat(
		tr("Climbing"),
		(
			"%d %s"
			% [roundi(gain_m / METERS_PER_FOOT if imperial else gain_m), Units.elevation(imperial)]
		)
	)
	if ride["avg_power"] != null:
		var watts: float = ride["avg_power"]
		_stat(tr("Avg power"), "%d %s" % [roundi(watts), Units.word("W")])
	if ride["avg_heart_rate"] != null:
		var bpm: float = ride["avg_heart_rate"]
		_stat(tr("Avg heart rate"), "%d %s" % [roundi(bpm), Units.word("bpm")])
	if ride["avg_cadence"] != null:
		var rpm: float = ride["avg_cadence"]
		_stat(tr("Avg cadence"), "%d %s" % [roundi(rpm), Units.word("rpm")])


func _stat(caption: String, text: String) -> void:
	var cell: VBoxContainer = VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_child(UiTheme.caption(caption))
	var value: Label = UiTheme.value(28)
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value.text = text
	cell.add_child(value)
	_stats.add_child(cell)


func _rename() -> void:
	var new_name: String = _title.text.strip_edges()
	if new_name != _name and _orqwa.rename_ride(_path, new_name):
		_name = new_name


func _on_action(action: StringName) -> void:
	if action == &"discard":
		_confirm_discard.popup_centered()
	elif action == &"details":
		_rename()
		_orqwa.accept_continuation(_path)
		hide()
		details_requested.emit(_path)


func _keep() -> void:
	_rename()
	var shown: String = _name if not _name.is_empty() else _title.placeholder_text
	_orqwa.keep_ride(_path, shown)
	_close()


func _discard() -> void:
	if _orqwa.delete_ride(_path):
		_close()


func _close() -> void:
	_orqwa.accept_continuation(_path)
	hide()
	closed.emit()


func _cancel() -> void:
	_rename()
	_close()
