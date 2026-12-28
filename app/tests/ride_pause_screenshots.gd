class_name RidePauseScreenshots
extends RefCounted
## The pause and quit controls over a workout, and Ride settings on a course.


static func capture(main: Control, out: String, check: Callable) -> void:
	var tree: SceneTree = main.get_tree()
	var viewport: Viewport = main.get_viewport()
	var locale: String = OS.get_environment("SCREENSHOT_LOCALE")
	TranslationServer.set_locale("en" if locale.is_empty() else locale)
	Input.warp_mouse(Vector2(10, 10))
	var orqwa: OrqwaApp = main.get_node("Orqwa")
	var start: StartPage = main.get_node("StartPage")
	var ride: RideScreen = main.get_node("RideScreen")
	var workout: Dictionary = {"kind": "power", "power_w": 180.0}
	check.call(orqwa.connect_fake_trainer(180.0, 90.0), "fake trainer")
	check.call(orqwa.start_workout(workout, false, false), "workout started")
	start.ride_started.emit({"workout": workout})
	await tree.create_timer(5.0).timeout
	check.call(orqwa.has_unsaved_recording(), "workout recorded")
	ride._dock.pause_requested.emit()
	await tree.create_timer(0.4).timeout
	check.call(orqwa.is_paused() and ride._pause_banner.is_visible_in_tree(), "paused banner")
	# The pause and its menu are one action, so the menu is what the rider sees (R342).
	var menu: RidePauseMenu = ride.get("_menu")
	check.call(menu.visible, "pausing opens the ride's menu")
	check.call(
		RemoteNavigation.topmost_window(main.get_window()) != main.get_window(),
		"the menu is on top"
	)
	viewport.get_texture().get_image().save_png(out.path_join("ride-pause-menu.png"))
	# The menu's way back is its own "Resume", the footer's Cancel (R344).
	var resume: Button = menu.get("_resume")
	resume.pressed.emit()
	await tree.create_timer(0.4).timeout
	check.call(not orqwa.is_paused(), "the menu's Resume goes on with the ride")
	# The ride's panel of actions, called up: its cells, the effort standing between its two
	# steps, and the single orange word in the corner (R346, 22.12 п. 10).
	var dock: RideDock = ride.get("_dock")
	dock.open()
	await tree.create_timer(0.2).timeout
	viewport.get_texture().get_image().save_png(out.path_join("ride-corner.png"))
	dock.close()
	# The remote's pause waits without the menu: the banner alone, the controls under it.
	ride._toggle_pause()
	await tree.create_timer(0.4).timeout
	check.call(orqwa.is_paused() and ride._pause_banner.is_visible_in_tree(), "banner alone")
	check.call(RemoteNavigation.topmost_window(main.get_window()) == main.get_window(), "no menu")
	viewport.get_texture().get_image().save_png(out.path_join("ride-paused-banner.png"))
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await tree.create_timer(0.4).timeout
	var dialog: AcceptDialog = main.get("_quit_dialog")
	check.call(dialog != null and dialog.visible, "quit confirmation")
	if dialog == null:
		return
	viewport.get_texture().get_image().save_png(out.path_join("quit-ride.png"))
	dialog.get_ok_button().pressed.emit()
	ride._dock._settings.pressed.emit()
	var settings: SettingsWindow = ride.get("_settings_window")
	await tree.create_timer(0.4).timeout
	check.call(settings.visible and orqwa.is_paused(), "ride settings open during a paused workout")
	viewport.get_texture().get_image().save_png(out.path_join("ride-settings.png"))
	var tabs: TabContainer = settings.get("_tabs")
	tabs.current_tab = SettingsWindow.Sheet.INTERFACE
	var sheet: InterfaceSheet = settings.get("_interface")
	sheet.call("_open_hud")
	await tree.create_timer(0.4).timeout
	viewport.get_texture().get_image().save_jpg(out.path_join("hud-editor.jpg"), 0.9)
	print("saved pause, quit confirmation and ride settings")


static func capture_course_settings(ride: RideScreen, out: String) -> void:
	var tree: SceneTree = ride.get_tree()
	var viewport: Viewport = ride.get_viewport()
	ride._dock._settings.pressed.emit()
	await tree.create_timer(0.5).timeout
	var settings: SettingsWindow = ride.get("_settings_window")
	viewport.get_texture().get_image().save_jpg(out.path_join("ride-settings.jpg"), 0.9)
	var tabs: TabContainer = settings.get("_tabs")
	tabs.current_tab = SettingsWindow.Sheet.RIDER
	await tree.create_timer(0.5).timeout
	viewport.get_texture().get_image().save_png(out.path_join("ride-profile.png"))
	print("saved course ride settings and profile")
