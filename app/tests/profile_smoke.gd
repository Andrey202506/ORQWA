extends SceneTree
## Headless checks of the rider's profile (R9, R98): the drivetrain in the rider settings, the
## ride settings' Profile tab that changes the profile during a ride.
## Run: godot --headless --path app -s res://tests/profile_smoke.gd

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rider_drivetrain()
	_calorie_profile()
	_calorie_age_years()
	_bike_and_surface()
	_ride_profile()
	_sheet_numbers()
	if not _failed:
		print("PROFILE SMOKE TEST PASSED")
	quit(1 if _failed else 0)


## Bike, surface and position (R342): the form keeps the choice, it survives Rust and storage,
## and the preset's figures come from the physics the ride runs on.
func _bike_and_surface() -> void:
	var form: ProfileForm = ProfileForm.new()
	root.add_child(form)
	form.edit({})
	var fresh: Dictionary = form.profile()
	_check(
		(
			str(fresh["bike_type"]) == "road"
			and str(fresh["surface"]) == "asphalt"
			and str(fresh["riding_position"]) == "middle"
		),
		"a new rider rides a road bike on tarmac in the hoods (R342)"
	)
	form.edit({"bike_type": "fat", "surface": "gravel", "riding_position": "upright"})
	var chosen: Dictionary = form.profile()
	_check(
		(
			str(chosen["bike_type"]) == "fat"
			and str(chosen["surface"]) == "gravel"
			and str(chosen["riding_position"]) == "upright"
		),
		"the form keeps the choice: %s" % chosen
	)
	var app: OrqwaApp = OrqwaApp.new()
	root.add_child(app)
	var previous_id: String = app.profile()["id"]
	chosen["name"] = "Bike and surface check"
	var id: String = app.save_profile("", chosen)
	var saved: Dictionary = app.profile()
	_check(
		(
			str(saved["bike_type"]) == "fat"
			and str(saved["surface"]) == "gravel"
			and str(saved["riding_position"]) == "upright"
		),
		"through the Rust bridge and storage: %s" % saved
	)
	# The fat bike on gravel, ridden upright: the figures of the 2022-10-04 ride (R342).
	var preset: Dictionary = OrqwaApp.bike_physics("fat", "gravel", "upright")
	var crr: float = preset.get("crr", 0.0)
	var cda: float = preset.get("cda_m2", 0.0)
	var mass: float = preset.get("mass_kg", 0.0)
	_check(
		absf(crr - 0.013) < 0.0005 and cda > 0.45 and cda < 0.50 and mass == 16.0,
		"the preset figures: Crr %.4f, CdA %.2f m², %.1f kg" % [crr, cda, mass]
	)
	var road: Dictionary = OrqwaApp.bike_physics("road", "asphalt", "middle")
	var road_crr: float = road.get("crr", 0.0)
	var road_cda: float = road.get("cda_m2", 0.0)
	_check(
		absf(road_crr - 0.004) < 0.0001 and absf(road_cda - 0.32) < 0.0001,
		"road on tarmac in the hoods stays the model R13 always had: %s" % road
	)
	# The figures reach the labels: a leftover `%` means the template was not filled in.
	form.edit({"bike_type": "fat", "surface": "gravel", "riding_position": "upright"})
	var hint: Label = form.get("_bike_physics_hint")
	var use: Button = form.get("_use_suggested_mass")
	_check(
		not hint.text.contains("%") and hint.text.contains("0.0130") and hint.text.contains("0.47"),
		"the road model line fills in its numbers: %s" % hint.text
	)
	_check(
		not use.text.contains("%") and use.text.contains("16"),
		"the suggested weight button fills in its number: %s" % use.text
	)
	app.select_profile(previous_id)
	app.delete_profile(id)
	app.free()
	form.free()


## The rider's drivetrain (R9, R98): chainring and cog only for a single cog, the default.
func _rider_drivetrain() -> void:
	var dialog: ProfileDialog = ProfileDialog.new()
	root.add_child(dialog)
	var confirmed: Array[Dictionary] = []
	dialog.profile_confirmed.connect(
		func(
			_id: String,
			profile: Dictionary,
			_ride_hud: PackedStringArray,
			_workout_hud: PackedStringArray
		) -> void:
			confirmed.append(profile)
	)
	dialog.edit(
		{"id": "r", "name": "R", "drivetrain": "single_cog", "chainring": 46, "cog": 14},
		PackedStringArray(["power"])
	)
	# The cog is the last of the teeth fields; the zones tab has spin boxes of its own.
	var teeth: Array[Node] = dialog.find_children("*", "SpinBox", true, false).filter(
		func(node: Node) -> bool: return (node as SpinBox).suffix == " T"
	)
	var cog: SpinBox = teeth[teeth.size() - 1]
	_check(cog.visible, "chainring and cog for a single cog")
	dialog.confirmed.emit()
	var saved: Dictionary = confirmed[0]
	var drivetrain: String = saved["drivetrain"]
	var chainring: float = saved["chainring"]
	_check(drivetrain == "single_cog" and chainring == 46.0, "saved: %s" % saved)
	var voice: String = saved["voice"]
	_check(voice == "casual", "a rider hears the casual voice first (R124)")
	dialog.edit({"id": "r", "name": "R", "voice": "off"}, PackedStringArray(["power"]))
	dialog.confirmed.emit()
	voice = confirmed[1]["voice"]
	_check(voice == "off", "the voice is kept: %s" % confirmed[1])
	dialog.edit({"id": "r", "name": "R", "drivetrain": "cassette"}, PackedStringArray(["power"]))
	_check(not cog.visible, "a cassette needs no teeth")
	dialog.edit({}, PackedStringArray(["power"]))
	_check(cog.visible, "a new rider starts on virtual gears (R98)")
	dialog.free()


## Optional calorie inputs round-trip through the form, Rust boundary and profile storage.
func _calorie_profile() -> void:
	var form: ProfileForm = ProfileForm.new()
	root.add_child(form)
	form.edit({})
	var initial: Dictionary = form.profile()
	var initial_age: int = initial["calorie_age"]
	_check(
		initial_age == 0 and str(initial["calorie_sex"]) == "", "optional demographics start unset"
	)
	_check(str(initial["calorie_effort"]) == "", "no assumed calories by default")
	form.edit(
		{"avatar": "male", "calorie_age": 40, "calorie_sex": "female", "calorie_effort": "hard"}
	)
	var edited: Dictionary = form.profile()
	var edited_age: int = edited["calorie_age"]
	_check(
		str(edited["calorie_sex"]) == "female" and str(edited["avatar"]) == "male",
		"sex independent of avatar"
	)
	_check(
		edited_age == 40 and str(edited["calorie_effort"]) == "hard",
		"calorie choices kept by the form"
	)
	var app: OrqwaApp = OrqwaApp.new()
	root.add_child(app)
	edited["name"] = "Calorie profile check"
	var previous: Dictionary = app.profile()
	var previous_id: String = previous["id"]
	var id: String = app.save_profile("", edited)
	var saved: Dictionary = app.profile()
	var saved_age: int = saved["calorie_age"]
	_check(not id.is_empty() and saved_age == 40, "age through Rust and storage")
	_check(
		str(saved["calorie_sex"]) == "female" and str(saved["calorie_effort"]) == "hard",
		"fallbacks through Rust and storage"
	)
	app.select_profile(previous_id)
	app.delete_profile(id)
	app.free()
	form.free()


## A form opened in an earlier year preserves its age until explicitly edited or cleared.
func _calorie_age_years() -> void:
	var year: int = OrqwaApp.calendar_year()
	var form: ProfileForm = ProfileForm.new()
	root.add_child(form)
	form.edit({"calorie_age": 40, "calorie_age_year": year - 1, "calorie_sex": "female"})
	var app: OrqwaApp = OrqwaApp.new()
	root.add_child(app)
	var previous_id: String = app.profile()["id"]
	var fields: Dictionary = form.profile()
	fields["name"] = "Annual age check"
	var id: String = app.save_profile("", fields)
	var age_now: int = app.profile()["calorie_age"]
	_check(age_now == 41, "an old age reference advances at New Year")
	var ftp: SpinBox = form.get("_ftp")
	ftp.value = 260.0
	app.save_profile(id, form.profile())
	age_now = app.profile()["calorie_age"]
	_check(age_now == 41, "an unrelated edit does not rebase the birth year")
	var age: SpinBox = form.get("_calorie_age")
	age.value = 39.0
	app.save_profile(id, form.profile())
	age_now = app.profile()["calorie_age"]
	_check(age_now == 39, "an explicit age edit is dated this year")
	var reopened: OrqwaApp = OrqwaApp.new()
	root.add_child(reopened)
	var age_reopened: int = reopened.profile()["calorie_age"]
	_check(age_reopened == 39, "the inferred birth year survives restart")
	reopened.free()
	form.edit({"calorie_age": 100, "calorie_age_year": year - 1})
	app.save_profile(id, form.profile())
	form.edit(app.profile())
	app.save_profile(id, form.profile())
	age_now = app.profile()["calorie_age"]
	_check(age_now == 101, "age stays visible beyond the heart-rate model's supported range")
	age.value = 0.0
	app.save_profile(id, form.profile())
	age_now = app.profile()["calorie_age"]
	_check(age_now == 0, "zero clears the birth year")
	app.select_profile(previous_id)
	app.delete_profile(id)
	app.free()
	form.free()


## The ride settings' Profile tab (R98) forwards the whole profile and its zones.
func _ride_profile() -> void:
	var dialog: RideSettingsDialog = RideSettingsDialog.new()
	root.add_child(dialog)
	var changes: Array[Dictionary] = []
	dialog.profile_changed.connect(func(profile: Dictionary) -> void: changes.append(profile))
	var tab: RideProfile = dialog.find_children("*", "RideProfile", true, false)[0]
	var rider: Dictionary = {
		"id": "r",
		"name": "R",
		"ftp_w": 250.0,
		"drivetrain": "cassette",
		"default_difficulty_pct": 30.0,
	}
	tab.edit(rider)
	var form: ProfileForm = tab.get("_form")
	var difficulty: SpinBox = form.get("_difficulty")
	var cog: SpinBox = form.get("_cog")
	_check(not difficulty.visible, "the ride's own difficulty is on the Ride tab")
	_check(not cog.visible and changes.is_empty(), "a cassette, nothing changed yet")
	var drivetrain: OptionButton = form.get("_drivetrain")
	drivetrain.select(1)
	drivetrain.item_selected.emit(1)
	_check(cog.visible, "a single cog's teeth")
	var zones: ZonesEditor = tab.get("_zones")
	var first_bound: SpinBox = zones.find_children("*", "SpinBox", true, false)[0]
	first_bound.value = 60.0
	_check(changes.size() == 2, "each change reaches the ride: %s" % [changes])
	var last: Dictionary = changes[changes.size() - 1] if not changes.is_empty() else {}
	var power: PackedFloat64Array = last.get("power_zones_pct", PackedFloat64Array())
	var single_cog: String = last.get("drivetrain", "")
	var rider_name: String = last.get("name", "")
	var start_difficulty: float = last.get("default_difficulty_pct", 0.0)
	_check(
		single_cog == "single_cog" and rider_name == "R" and start_difficulty == 30.0,
		"the whole profile: %s" % last
	)
	_check(power.size() == 6 and power[0] == 60.0, "with its zones: %s" % power)
	dialog.free()


## The rider sheet hands the core whole numbers: it rounds the height and the teeth of virtual
## gears on its own (`rider_sheet.gd::_fields`). The core read a panel's numbers strictly, so an
## int answered as nothing at all, and the rider lost the height and the teeth in silence: 183 cm
## came back as «not said», 46 and 12 as the defaults 50 and 14 (22.12, п. 6). A height under the
## storage's floor of 50 cm is read back as nothing said - the field says so, it does not keep a
## quiet zero.
func _sheet_numbers() -> void:
	var app: OrqwaApp = OrqwaApp.new()
	root.add_child(app)
	var previous_id: String = app.profile()["id"]
	var fields: Dictionary = {
		"name": "Whole numbers",
		"height_cm": 183,
		"drivetrain": "single_cog",
		"chainring": 46,
		"cog": 12,
	}
	var id: String = app.save_profile("", fields)
	_check(not id.is_empty(), "the sheet's rider is saved: %s" % id)
	app.select_profile(id)
	var kept: Dictionary = app.profile()
	# The figures are read into words of their own type: the project asks the calls to be plain
	# (`unsafe_call_argument = 2`), and a cast of a `Variant` in place answers as a parse error,
	# which takes the whole suite down with it - as `settings` fell today over `_sheets()`.
	var kept_height: int = kept.get("height_cm", 0)
	var kept_chainring: int = kept.get("chainring", 0)
	var kept_cog: int = kept.get("cog", 0)
	_check(
		kept_height == 183 and kept_chainring == 46 and kept_cog == 12,
		"the sheet's whole numbers are kept: %s" % kept
	)
	fields["height_cm"] = 30
	app.save_profile(id, fields)
	var short: Dictionary = app.profile()
	var short_height: int = short.get("height_cm", 0)
	_check(
		short_height == 0,
		"a height the storage will not keep reads back as nothing said: %s" % short_height
	)
	app.select_profile(previous_id)
	app.delete_profile(id)
	app.free()


func _check(condition: bool, what: String) -> void:
	if not condition:
		push_error("PROFILE SMOKE TEST FAILED: " + what)
		_failed = true
