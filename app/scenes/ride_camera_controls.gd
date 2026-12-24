class_name RideCameraControls
extends RefCounted
## The ride's camera keys and their buttons: C the next camera, Shift + left and right round
## the rider, Shift + up and down nearer and further, or in first person looking round, up and
## down (R276); the same as the small row of buttons in the ride's dock, which goes away with a
## folded dock and on a video course, while the keys keep working.

var _world: RideWorld
var _dock: RideDock
var _tell: Callable
## Whether there is a world to look at: not on video courses nor in a workout on its own.
var _world_shown: bool = true


## Whether `key` is one of the camera's.
static func is_key(key: InputEventKey) -> bool:
	var arrow: bool = key.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
	return key.keycode == KEY_C or (key.shift_pressed and arrow)


## Puts the camera's asks on the ride's dock; what the camera does is told with `tell`.
func attach(dock: RideDock, tell: Callable) -> void:
	_dock = dock
	_tell = tell
	dock.camera_requested.connect(cycle)
	dock.orbit_requested.connect(_turn.bind(false))
	dock.distance_requested.connect(_turn.bind(true))
	# The row goes away with the panel (п. 10): `close` puts the toggle down, and a ride without
	# a world to look at has no row at all (R276).
	dock.folded_changed.connect(func(_folded: bool) -> void: _show())


func bind(world: RideWorld) -> void:
	_world = world


## A new ride starts, with a world to look at or not.
func begin(world_shown: bool) -> void:
	_world_shown = world_shown
	_show()


## Does what the camera key `key` asks for.
func press(key: InputEventKey) -> void:
	if key.keycode == KEY_C:
		cycle()
	elif _world.is_free_camera():
		# It looks around with Shift + arrows instead (#78).
		return
	elif key.keycode in [KEY_LEFT, KEY_RIGHT]:
		var step: int = 1 if key.keycode == KEY_RIGHT else -1
		# From the rider's eyes an arrow looks the way it points; the buttons swing the view as
		# round the rider.
		if _world.camera() == RideWorld.CameraMode.FIRST_PERSON:
			step = -step
		_turn(step, false)
	else:
		_turn(-1 if key.keycode == KEY_UP else 1, true)


## Handles an assigned ride control using the same directions as the camera bar.
func handle_control(control: String) -> bool:
	match control:
		"next_camera":
			cycle()
		"camera_left":
			_turn(-1, false)
		"camera_right":
			_turn(1, false)
		"camera_nearer":
			_turn(-1, true)
		"camera_further":
			_turn(1, true)
		_:
			return false
	return true


## The next camera (C, the camera bar, or an assigned button).
func cycle() -> void:
	if _world_shown:
		_tell.call(tr("Camera: %s") % tr(_world.cycle_camera()))


func _turn(step: int, further: bool) -> void:
	if not _world_shown:
		return
	var view: String = tr(_world.turn_camera(step, further))
	if _world.camera() == RideWorld.CameraMode.FIRST_PERSON:
		_tell.call(tr("Looking: %s") % view)
	else:
		_tell.call((tr("Camera distance: %s") if further else tr("Camera: %s")) % view)


func _show() -> void:
	_dock.set_camera_available(_world_shown)
