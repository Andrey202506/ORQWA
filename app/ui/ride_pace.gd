class_name RidePace
extends RefCounted
## The simulation's pace and the frame-time budget of the ride (R122, R43), moved out of the
## ride's screen on 24.12 (section В): the screen had reached its line limit. The core answers
## with the scale the trainer really runs at, and the panel's corner shows it.

## The frame-time budget of every preset (R43): 60 fps, with some slack; held below it this
## long, a lower preset is suggested once per ride.
const FRAME_BUDGET_S: float = 1.0 / 60.0 * PerformanceMeter.SLACK
const SLOW_FOR_S: float = 10.0

var _orqwa: OrqwaApp
var _dock: RideDock
var _scale: float = 1.0
var _frame_time: float = 0.0
var _slow_for: float = 0.0
var _noted: bool = false


func bind(orqwa: OrqwaApp, dock: RideDock) -> void:
	_orqwa = orqwa
	_dock = dock


## The pace the simulation runs at now.
func scale_value() -> float:
	return _scale


func set_scale(scale: float) -> void:
	_scale = _orqwa.set_time_scale(scale) if _orqwa != null else 1.0
	_dock.show_speed(_scale)


func step(step: int, say: Callable) -> void:
	var index: int = RideDock.TIME_SCALES.find(_scale)
	set_scale(RideDock.TIME_SCALES[clampi(index + step, 0, RideDock.TIME_SCALES.size() - 1)])
	say.call(tr("Simulation: %d×") % roundi(_scale))


## A new ride: the pace is real time and the frame time starts fresh.
func reset() -> void:
	set_scale(1.0)
	_frame_time = 0.0
	_slow_for = 0.0
	_noted = false


## Suggests a lower graphics preset when the ride stays below 60 fps (R43). Simulated rides
## are left alone: they are for trying courses out.
func watch(delta: float, simulating: bool, video: bool, say: Callable) -> void:
	if _noted or simulating or video:
		return
	_frame_time = lerpf(_frame_time if _frame_time > 0.0 else delta, delta, 0.05)
	_slow_for = _slow_for + delta if _frame_time > FRAME_BUDGET_S else 0.0
	if _slow_for > SLOW_FOR_S and _orqwa.graphics_quality() != "low":
		_noted = true
		say.call(tr("Below 60 fps: a lower graphics quality (Settings → Graphics) runs smoother."))
