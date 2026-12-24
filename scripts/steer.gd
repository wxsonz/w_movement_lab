class_name Steer
extends RefCounted
## How her speed and the way she faces follow the keys. Runner asks it every tick.

const AHEAD := 0.7            ## 0 she faces the way she goes .. 1 the way the keys say
const TURN := 20.0            ## 1/s
const FASTEST_TURN := 11.0    ## rad/s
const GLIDE := 2.5            ## m/s² she loses in the air with the keys let go
const BURST := 2.5            ## 1/s, how fast speed over her sprint fades
const SLOWER := 9.0           ## 1/s, from a sprint back to a jog
const QUICK_TAP := 0.5        ## s between two presses that count as tapping
const GAP := 0.3              ## s without a key that tapping bridges

var _aim := Vector3.ZERO      # the speed she is on her way to
var _extra := 0.0             # m/s she still has over what the keys want
var _side := 0.0              # the side she turns round over
var _taps := 0
var _since := 9.0             # s since a key was pressed
var _off := 9.0               # s since they were let go
var _share := 0.0             # how much of the time they are down
var _way := Vector3.ZERO


## On the ground: her speed eases to what the keys want, softly in and softly out.
func run(flat: Vector3, goal: Vector3, top: float, quick: float, brake: float, dt: float) -> Vector3:
	if goal.length() < 0.1:
		_extra = 0.0
		_aim = flat.move_toward(Vector3.ZERO, brake * dt)
		return _aim
	var fast := flat.length()
	if goal.dot(flat) < 0.5 * goal.length() * fast:
		_extra = 0.0
	else:
		_extra = minf(_extra, fast - goal.length()) if _extra > 0.0 else fast - goal.length()
		_extra = maxf(_extra, 0.0) * exp(-(BURST if fast > top else SLOWER) * dt)
	goal += goal.normalized() * _extra
	var share := 1.0 - exp(-quick * dt)
	_aim = _aim.lerp(goal, share)
	return flat.lerp(_aim, share)


## In the air: steered, but never slowed by steering.
func fly(flat: Vector3, goal: Vector3, grip: float, dt: float) -> Vector3:
	if goal.length() < 0.1:
		flat = flat.move_toward(Vector3.ZERO, GLIDE * dt)
	else:
		flat = flat.move_toward(goal.normalized() * maxf(goal.length(), flat.length()), grip * dt)
	_aim = flat
	return flat


## Anything else moved her: go on from there.
func now_at(flat: Vector3) -> void:
	_aim = flat


## The way she faces next.
func face(facing: Vector3, flat: Vector3, goal: Vector3, dt: float) -> Vector3:
	var to := flat.lerp(goal, AHEAD)
	if to.length() < 0.3:
		return facing
	var off := facing.signed_angle_to(to.normalized(), Vector3.UP)
	if absf(off) > 2.6:                     # nearly behind her: one side, and no changing her mind
		if _side == 0.0:
			_side = 1.0 if off >= 0.0 else -1.0
		if signf(off) != _side:
			off += TAU * _side
	elif absf(off) < 2.0:
		_side = 0.0
	return facing.rotated(Vector3.UP, clampf(off * (1.0 - exp(-TURN * dt)), -FASTEST_TURN * dt, FASTEST_TURN * dt)).normalized()


## A key tapped again and again is one steady run.
func steady(want: Vector3, dt: float) -> Vector3:
	var down := want.length() > 0.1
	if down and _off > 0.0:
		_taps = _taps + 1 if _since < QUICK_TAP else 1
		_since = 0.0
	_since += dt
	_off = 0.0 if down else _off + dt
	_share = lerpf(_share, 1.0 if down else 0.0, 1.0 - exp(-4.0 * dt))
	if down:
		if want.normalized().dot(_way) < 0.3:
			_taps = mini(_taps, 1)
		_way = want.normalized()
	if _taps >= 3 and _since < QUICK_TAP and _off < GAP:
		return _way * clampf(_share, 0.4, 1.0)
	return want
