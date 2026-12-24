class_name RideGroupCards
extends Node
## The group ride's cards over the ride screen (R180): the window with the riders, the voice
## controls, the shared workout and the way out, the request to organize the ride (#424), the
## card asking how the rider listens (R194) and the chime (R125). The ride screen owns them:
## `bind` hands over the app, `build` the screen and the control bar, and `is_overlay` reports
## when the overlay leaves no room for a card (R55).

## How far above the window's bottom the request to organize the ride sits: over the controls.
const OFFER_BOTTOM: float = 96.0

## The group ride's riders, voice, shared workout and leaving (R180), at least as large as the
## ride's settings, in two columns (R196).
var window: AcceptDialog = AcceptDialog.new()
var offer: GroupOfferCard = GroupOfferCard.new()
## Asks how the rider listens once voice moved to another output by itself (R194).
var listen: GroupListenCard = GroupListenCard.new()
var controls: GroupRidesTab = GroupRidesTab.new()
## The chime of a moment, unless the app's sounds are off (R125).
var chime: MomentChime = MomentChime.new()
## Asked to organize the group ride and not yet answered (#424).
var _offer_pending: bool = false
var _offered: bool = false
var _orqwa: OrqwaApp
var _dock: RideDock
var _in_overlay: Callable = Callable()


func bind(orqwa: OrqwaApp) -> void:
	_orqwa = orqwa
	controls.bind(orqwa)


## Builds the window and the cards over `host` and wires the dock's group and microphone
## buttons; `is_overlay` is the ride screen's: the overlay is too small for all of these.
func build(host: Control, dock: RideDock, is_overlay: Callable) -> void:
	_dock = dock
	_in_overlay = is_overlay
	controls.compact = true
	window.theme = UiTheme.build()
	window.title = tr("Group ride")
	window.ok_button_text = tr("Done")
	window.min_size = Vector2i(860, 480)
	var leave: Button = window.add_button(tr("Leave group"), false, "leave")
	UiTheme.danger_button(leave)
	window.custom_action.connect(
		func(_action: StringName) -> void:
			window.hide()
			_orqwa.group_leave()
	)
	window.add_child(UiTheme.scrolling(controls))
	host.add_child(window)
	# Delayed connection warnings and live status must not move the window under the rider.
	WindowBounds.attach(window).fit_contents = false
	dock.group_requested.connect(func() -> void: UiScale.popup(window, Vector2i(980, 600)))
	dock.microphone_requested.connect(controls.toggle_microphone)
	# Above the control bar, where it covers neither the HUD, the moments nor the map.
	offer.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	offer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	offer.offset_top = -OFFER_BOTTOM
	offer.offset_bottom = -OFFER_BOTTOM
	offer.answered.connect(_answer_offer)
	host.add_child(offer)
	listen.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	listen.grow_horizontal = Control.GROW_DIRECTION_BOTH
	listen.grow_vertical = Control.GROW_DIRECTION_BEGIN
	listen.answered.connect(
		func(speakers: bool) -> void: _orqwa.group_voice_echo_prevention(speakers)
	)
	host.add_child(listen)
	host.add_child(chime)


## The group's button while in a group (#431), and a request to organize the ride (#424) until
## answered or withdrawn; the overlay is too small for it.
func show_group(status: Dictionary) -> void:
	var phase: String = status.get("phase", "idle")
	_dock.show_group(phase != "idle")
	var voice: bool = status.get("voice", false)
	var microphone: bool = status.get("microphone", false)
	_dock.show_microphone(voice, microphone)
	_show_listen(status)
	var consent: String = status.get("fallback_consent", "")
	var standby: bool = status.get("standby_offer", false) and consent.is_empty()
	var offered: bool = status.get("handover_offer", false) or standby
	if offered != _offered:
		_offered = offered
		_offer_pending = offered
		if offered:
			var reach: String = status.get("reachability", "")
			offer.show_offer(
				GroupNotices.organizer(status), controls.reach_warning(reach, false), standby
			)
			play_chime()
	offer.visible = _offer_pending and not _in_overlay.call()


## Over the ride while the group's panel is closed, above an offer to organize if one shows.
func _show_listen(status: Dictionary) -> void:
	var ask: bool = status.get("ask_listening", false) and not window.visible
	if ask and not listen.visible and not _in_overlay.call():
		var output: String = status.get("output_name", "")
		listen.ask(output)
	if not ask or _in_overlay.call():
		listen.hide()
	var bottom: float = OFFER_BOTTOM + (offer.size.y + 12.0 if offer.visible else 0.0)
	listen.offset_top = -bottom
	listen.offset_bottom = -bottom


func _answer_offer(accept: bool) -> void:
	_offer_pending = false
	_orqwa.group_handover_answer(accept)


## The cards that lie over the ride: the ride screen centers them and moves them clear of
## the assistance (R210).
func cards() -> Array[Control]:
	return [offer, listen]


## The chime of a moment, unless the app's sounds are off (R125).
func play_chime() -> void:
	if _orqwa.sounds():
		chime.play()
