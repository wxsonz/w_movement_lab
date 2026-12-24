class_name Moves
## Her moves: a few shapes each, on a clock from 0 to 1. Between two shapes she is blended, so every move is still worked out
## each frame. Side a is the leg that swings ahead as the move begins, b the other one: a move works on both sides.
##
## hips   [up, ahead]                   legs
## trunk  [lean, curl, turn, tilt]      ° ahead, chest over hips, toward side b, toward side a
## head   nod, over what the chest does °
## a, b   foot [out, up, ahead, toes down]      legs and °
## arm_a, arm_b   [ahead, out, elbow]   °
## hold   [a, b]   how much that hand is on what she holds
## spin   ° head over heels     side   ° her whole body turned side-on
## lift   [bars, legs]   how far she is off the ground, in heights of the bar and in legs

const STAND := {"hips": [0.0, 0.0], "trunk": [0.0, 0.0, 0.0, 0.0], "head": 0.0, "a": [0.0, 0.0, 0.0, 0.0], "b": [0.0, 0.0, 0.0, 0.0],
	"arm_a": [0.0, 16.0, 14.0], "arm_b": [0.0, 16.0, 14.0], "hold": [0.0, 0.0], "spin": 0.0, "side": 0.0, "lift": [0.0, 0.0]}

## The vaults she picks from, and the least speed for it, in shares of her sprint.
const VAULTS := {&"vault": 0.0, &"kong": 0.4, &"cartwheel": 0.7, &"handstand": 0.7}
## Where on the clock of a vault she is at the bar.
const AT_BAR := 0.42
## Moves that lie on the ground: whatever is lowest touches it.
const ON_GROUND: Array[StringName] = [&"roll"]

const ALL := {
	&"dash": [
		{"at": 0.0, "hips": [-0.1, 0.05], "trunk": [32, 10, 6, 0], "head": -20, "a": [0, 0.35, 0.2, 25], "b": [0, 0.04, -0.62, 50],
			"arm_a": [-50, 16, 25], "arm_b": [60, 12, 80]},
		{"at": 0.5, "hips": [-0.18, 0.1], "trunk": [48, 10, 10, 0], "head": -32, "a": [0, 0.26, 0.5, 8], "b": [0, 0.32, -0.8, 75],
			"arm_a": [-62, 24, 15], "arm_b": [55, 16, 100]},
		{"at": 1.0, "hips": [-0.18, 0.0], "trunk": [28, 10, 0, 0], "head": -18, "a": [0, 0.05, 0.48, -10], "b": [0, 0.4, -0.45, 60],
			"arm_a": [-35, 16, 40], "arm_b": [30, 16, 90]},
	],
	&"turn": [
		{"at": 0.0, "hips": [-0.08, -0.08], "trunk": [-6, 0, 0, 0], "a": [0.05, 0, 0.5, -15], "b": [0.05, 0.1, -0.1, 20],
			"arm_a": [-20, 25, 50], "arm_b": [45, 25, 60]},
		{"at": 0.4, "hips": [-0.4, -0.12], "trunk": [14, 14, -20, 0], "head": -8, "a": [0.1, 0, 0.6, -4], "b": [0.12, 0, -0.15, 25],
			"arm_a": [10, 42, 40], "arm_b": [-20, 46, 40]},
		{"at": 0.75, "hips": [-0.4, 0.0], "trunk": [26, 14, -10, 0], "head": -14, "a": [0.1, 0, 0.18, 0], "b": [0.1, 0.02, -0.35, 32],
			"arm_a": [25, 32, 60], "arm_b": [-35, 32, 45]},
		{"at": 1.0, "hips": [-0.16, 0.08], "trunk": [32, 8, 0, 0], "head": -18, "a": [0, 0.3, 0.2, 20], "b": [0, 0.03, -0.55, 45],
			"arm_a": [-45, 18, 45], "arm_b": [50, 14, 85]},
	],
	&"slide": [
		{"at": 0.0, "hips": [-0.3, -0.05], "trunk": [-8, 10, 0, 0], "a": [0, 0.12, 0.6, -10], "b": [0.05, 0.0, 0.0, 10],
			"arm_a": [-25, 30, 40], "arm_b": [30, 30, 40]},
		{"at": 0.25, "hips": [-0.74, -0.05], "trunk": [-42, 24, -8, 6], "head": 6, "a": [0, 0.1, 0.95, -20], "b": [0.1, 0.0, 0.42, -10],
			"arm_a": [-45, 34, 12], "arm_b": [35, 38, 45]},
		{"at": 1.0, "hips": [-0.72, -0.02], "trunk": [-36, 26, -4, 4], "head": 4, "a": [0, 0.08, 0.92, -18], "b": [0.1, 0.0, 0.4, -8],
			"arm_a": [-40, 38, 16], "arm_b": [42, 34, 50]},
	],
	&"roll": [
		{"at": 0.0, "hips": [-0.22, 0.05], "trunk": [34, 22, 8, 0], "head": 5, "a": [0, 0, 0.35, 0], "b": [0, 0.1, -0.45, 45],
			"arm_a": [70, 20, 50], "arm_b": [45, 25, 60]},
		{"at": 0.2, "hips": [-0.34, 0.1], "trunk": [48, 42, 12, 8], "head": 32, "a": [0, 0.22, -0.1, 40], "b": [0, 0.35, -0.42, 50],
			"arm_a": [92, 18, 55], "arm_b": [80, 22, 60], "spin": 62},
		{"at": 0.42, "hips": [-0.42, 0.0], "trunk": [28, 62, 8, 8], "head": 34, "a": [0.05, 0.5, 0.16, 30], "b": [0.05, 0.46, 0.1, 30],
			"arm_a": [62, 20, 80], "arm_b": [58, 20, 80], "spin": 195},
		{"at": 0.64, "hips": [-0.42, 0.0], "trunk": [28, 46, 0, 0], "head": 12, "a": [0.05, 0.26, 0.3, 0], "b": [0.05, 0.34, 0.12, 20],
			"arm_a": [60, 22, 60], "arm_b": [55, 22, 60], "spin": 315},
		{"at": 0.82, "hips": [-0.4, 0.05], "trunk": [36, 18, 0, 0], "head": -14, "a": [0.03, 0, 0.2, 0], "b": [0.03, 0.08, -0.25, 40],
			"arm_a": [-20, 26, 40], "arm_b": [45, 22, 70], "spin": 360},
		{"at": 1.0, "hips": [-0.12, 0.05], "trunk": [18, 6, 0, 0], "head": -10, "a": [0, 0, -0.2, 18], "b": [0, 0.32, 0.05, 25],
			"arm_a": [25, 16, 70], "arm_b": [-25, 16, 45], "spin": 360},
	],
	&"land": [
		{"at": 0.0, "hips": [-0.12, 0], "trunk": [8, 5, 0, 0], "a": [0.08, 0, 0.18, 0], "b": [0.08, 0, -0.12, 10],
			"arm_a": [10, 60, 25], "arm_b": [-15, 60, 25]},
		{"at": 0.25, "hips": [-0.48, -0.02], "trunk": [44, 18, 6, 6], "head": -24, "a": [0.16, 0, 0.3, 0], "b": [0.12, 0.05, -0.28, 35],
			"arm_a": [38, 14, 8], "arm_b": [-55, 42, 10]},
		{"at": 0.55, "hips": [-0.44, -0.02], "trunk": [38, 16, 5, 5], "head": -26, "a": [0.16, 0, 0.3, 0], "b": [0.12, 0.05, -0.28, 32],
			"arm_a": [34, 16, 10], "arm_b": [-48, 40, 12]},
		{"at": 1.0, "hips": [-0.04, 0], "trunk": [6, 4, 0, 0], "a": [0.05, 0, 0.1, 0], "b": [0.05, 0, -0.08, 6],
			"arm_a": [5, 20, 18], "arm_b": [-5, 20, 18]},
	],
	&"twirl": [
		{"at": 0.0, "trunk": [6, 6, 0, 0], "a": [0, 0.4, 0.25, 30], "b": [0, 0.1, -0.35, 60],
			"arm_a": [30, 30, 90], "arm_b": [-20, 40, 60]},
		{"at": 0.35, "trunk": [8, 12, 0, 8], "head": -4, "a": [0.03, 0.5, 0.22, 35], "b": [0, 0.24, -0.12, 60],
			"arm_a": [45, 12, 120], "arm_b": [40, 12, 115], "side": 150},
		{"at": 0.7, "trunk": [4, 4, 0, 6], "a": [0.04, 0.36, 0.2, 25], "b": [0.04, 0.2, -0.2, 50],
			"arm_a": [25, 70, 30], "arm_b": [10, 78, 25], "side": 300},
		{"at": 1.0, "trunk": [4, 2, 0, 0], "a": [0.03, 0.14, 0.2, 5], "b": [0.03, 0.16, -0.2, 35],
			"arm_a": [20, 60, 30], "arm_b": [-10, 65, 30], "side": 360},
	],
	&"climb": [
		{"at": 0.0, "hips": [0, -0.1], "trunk": [0, -6, 0, 0], "head": -24, "a": [0, 0.35, 0.12, 30], "b": [0, 0.1, 0.02, 32],
			"arm_a": [150, 10, 30], "arm_b": [150, 10, 30], "hold": [1, 1]},
		{"at": 0.32, "hips": [-0.1, -0.1], "trunk": [34, 16, 0, 0], "head": -28, "a": [0.05, 0.5, 0.2, 14], "b": [0, 0.06, -0.05, 45],
			"arm_a": [90, 12, 40], "arm_b": [90, 12, 40], "hold": [1, 1]},
		{"at": 0.58, "hips": [-0.34, 0.0], "trunk": [54, 26, 0, 0], "head": -20, "a": [0.1, 0.36, 0.34, 0], "b": [0.05, 0.28, -0.22, 50],
			"arm_a": [10, 14, 20], "arm_b": [25, 14, 25], "hold": [0.4, 0.4]},
		{"at": 0.85, "hips": [-0.34, 0.05], "trunk": [38, 16, 0, 0], "head": -16, "a": [0.05, 0, 0.2, 0], "b": [0, 0.24, -0.32, 50],
			"arm_a": [-15, 22, 40], "arm_b": [35, 20, 60]},
		{"at": 1.0, "hips": [-0.12, 0.05], "trunk": [18, 6, 0, 0], "head": -10, "a": [0, 0, -0.1, 12], "b": [0, 0.3, 0.02, 28],
			"arm_a": [15, 16, 60], "arm_b": [-15, 16, 45]},
	],
	&"vault": [
		{"at": 0.0, "hips": [-0.1, 0.05], "trunk": [18, 10, 0, 0], "head": -6, "a": [0, 0.28, 0.22, 20], "b": [0, 0.0, -0.4, 40],
			"arm_a": [62, 14, 25], "arm_b": [-25, 26, 55]},
		{"at": 0.22, "hips": [0, 0.05], "trunk": [40, 14, 0, 16], "head": -22, "a": [0, 0.42, 0.18, 25], "b": [0.1, 0.24, -0.45, 55],
			"arm_a": [80, 12, 10], "arm_b": [0, 70, 25], "hold": [1, 0], "lift": [0.6, -0.36]},
		{"at": 0.42, "hips": [0, 0.0], "trunk": [46, 16, 0, 30], "head": -28, "a": [-0.12, 0.8, 0.3, 20], "b": [0.3, 0.78, 0.08, 28],
			"arm_a": [50, 12, 8], "arm_b": [15, 112, 12], "hold": [1, 0], "lift": [1.0, -0.8]},
		{"at": 0.6, "hips": [0, 0.0], "trunk": [32, 12, 0, 18], "head": -20, "a": [-0.05, 0.64, 0.46, 8], "b": [0.14, 0.66, 0.24, 18],
			"arm_a": [5, 18, 8], "arm_b": [15, 86, 20], "hold": [0.7, 0], "lift": [0.9, -0.64]},
		{"at": 0.8, "hips": [-0.04, 0.0], "trunk": [18, 8, 0, 4], "head": -10, "a": [0, 0.12, 0.3, -6], "b": [0, 0.36, -0.1, 24],
			"arm_a": [-28, 28, 30], "arm_b": [30, 40, 50], "lift": [0.25, -0.06]},
		{"at": 1.0, "hips": [-0.2, 0.0], "trunk": [24, 8, 0, 0], "head": -12, "a": [0, 0, 0.12, 0], "b": [0, 0.34, -0.25, 42],
			"arm_a": [-20, 18, 45], "arm_b": [35, 16, 75]},
	],
	&"kong": [
		{"at": 0.0, "hips": [-0.12, 0.06], "trunk": [26, 8, 0, 0], "head": -10, "a": [0, 0.12, -0.15, 30], "b": [0, 0.0, -0.45, 45],
			"arm_a": [95, 8, 12], "arm_b": [95, 8, 12]},
		{"at": 0.24, "hips": [0, 0.08], "trunk": [66, 4, 0, 0], "head": -38, "a": [0, 0.3, -0.62, 62], "b": [0, 0.24, -0.72, 66],
			"arm_a": [96, 8, 8], "arm_b": [96, 8, 8], "hold": [1, 1], "lift": [0.55, -0.12]},
		{"at": 0.42, "hips": [0, 0.0], "trunk": [58, 28, 0, 0], "head": -36, "a": [0.1, 0.74, -0.05, 34], "b": [0.1, 0.7, -0.14, 38],
			"arm_a": [55, 8, 8], "arm_b": [55, 8, 8], "hold": [1, 1], "lift": [1.0, -0.68]},
		{"at": 0.6, "hips": [0, 0.0], "trunk": [30, 20, 0, 0], "head": -20, "a": [0.08, 0.72, 0.42, 8], "b": [0.08, 0.7, 0.32, 12],
			"arm_a": [-45, 26, 10], "arm_b": [-45, 26, 10], "lift": [0.95, -0.62]},
		{"at": 0.8, "hips": [-0.02, 0.0], "trunk": [14, 10, 0, 0], "head": -10, "a": [0, 0.12, 0.34, -8], "b": [0.03, 0.32, 0.08, 10],
			"arm_a": [-38, 38, 20], "arm_b": [-20, 40, 25], "lift": [0.3, -0.06]},
		{"at": 1.0, "hips": [-0.24, 0.0], "trunk": [28, 8, 0, 0], "head": -14, "a": [0, 0, 0.12, 0], "b": [0, 0.28, -0.28, 42],
			"arm_a": [-25, 20, 45], "arm_b": [35, 18, 70]},
	],
	&"cartwheel": [
		{"at": 0.0, "hips": [-0.1, 0.05], "trunk": [20, 0, 0, 0], "a": [0, 0.3, 0.25, 15], "b": [0, 0.0, -0.4, 40],
			"arm_a": [140, 14, 12], "arm_b": [110, 20, 20]},
		{"at": 0.22, "trunk": [8, -4, 0, 0], "head": -18, "a": [0.1, 0.05, 0.3, 30], "b": [0.42, 0.1, -0.2, 60],
			"arm_a": [172, 14, 5], "arm_b": [160, 40, 8], "hold": [1, 0], "spin": 88, "side": 45, "lift": [0.75, -0.16]},
		{"at": 0.42, "trunk": [0, -4, 0, 0], "head": -20, "a": [0.6, 0.18, 0.05, 60], "b": [0.6, 0.18, -0.05, 60],
			"arm_a": [175, 16, 4], "arm_b": [170, 30, 6], "hold": [1, 0.6], "spin": 180, "side": 85, "lift": [1.0, -0.2]},
		{"at": 0.62, "trunk": [4, 0, 0, 0], "head": -8, "a": [0.5, 0.16, 0.05, 50], "b": [0.36, 0.14, 0.1, 35],
			"arm_a": [160, 34, 8], "arm_b": [165, 22, 6], "hold": [0, 0.6], "spin": 280, "side": 60, "lift": [0.85, -0.1]},
		{"at": 0.82, "hips": [-0.08, 0], "trunk": [14, 6, 0, 0], "a": [0.05, 0.08, 0.3, 0], "b": [0.12, 0.26, -0.2, 25],
			"arm_a": [50, 62, 20], "arm_b": [30, 70, 20], "spin": 350, "side": 15, "lift": [0.14, 0.02]},
		{"at": 1.0, "hips": [-0.2, 0.0], "trunk": [24, 8, 0, 0], "head": -12, "a": [0, 0, 0.1, 0], "b": [0, 0.32, -0.25, 42],
			"arm_a": [-20, 22, 45], "arm_b": [35, 20, 70], "spin": 360},
	],
	&"handstand": [
		{"at": 0.0, "hips": [-0.12, 0.05], "trunk": [24, 4, 0, 0], "a": [0, 0.28, 0.2, 18], "b": [0, 0.0, -0.42, 40],
			"arm_a": [130, 8, 14], "arm_b": [130, 8, 14]},
		{"at": 0.22, "trunk": [14, 0, 0, 0], "head": -22, "a": [0, 0.12, -0.12, 55], "b": [0, 0.08, -0.55, 65],
			"arm_a": [165, 8, 6], "arm_b": [165, 8, 6], "hold": [1, 1], "spin": 82, "lift": [0.75, -0.16]},
		{"at": 0.42, "trunk": [0, -6, 0, 0], "head": -24, "a": [0.02, 0.06, 0.02, 68], "b": [0.02, 0.12, -0.16, 68],
			"arm_a": [178, 8, 4], "arm_b": [178, 8, 4], "hold": [1, 1], "spin": 176, "lift": [1.0, -0.16]},
		{"at": 0.6, "trunk": [-10, -8, 0, 0], "head": -16, "a": [0.02, 0.06, -0.06, 55], "b": [0.02, 0.1, 0.12, 50],
			"arm_a": [175, 10, 6], "arm_b": [175, 10, 6], "hold": [0.8, 0.8], "spin": 255, "lift": [0.95, -0.06]},
		{"at": 0.82, "hips": [-0.06, 0], "trunk": [2, 4, 0, 0], "head": 6, "a": [0.02, 0.05, 0.3, -5], "b": [0.04, 0.16, 0.12, 5],
			"arm_a": [70, 44, 25], "arm_b": [60, 50, 25], "spin": 345, "lift": [0.2, 0.03]},
		{"at": 1.0, "hips": [-0.24, 0.0], "trunk": [26, 8, 0, 0], "head": -12, "a": [0, 0, 0.1, 0], "b": [0, 0.26, -0.28, 42],
			"arm_a": [-20, 22, 45], "arm_b": [35, 20, 70], "spin": 360},
	],
}


## Her shape on this move's clock, going smoothly through all of them.
static func at(move: StringName, clock: float) -> Dictionary:
	var row: Array = ALL[move]
	var i := 0
	while i < row.size() - 2 and clock > (row[i + 1].at as float):
		i += 1
	var t := [row[maxi(i - 1, 0)], row[i], row[i + 1], row[mini(i + 2, row.size() - 1)]]
	var share := clampf(inverse_lerp(t[1].at, t[2].at, clock), 0.0, 1.0)
	var out := {}
	for k: String in STAND:
		var v: Array = t.map(func(s: Dictionary) -> Variant: return s.get(k, STAND[k]))
		if STAND[k] is Array:
			out[k] = range((STAND[k] as Array).size()).map(func(n: int) -> float: return _through(v[0][n], v[1][n], v[2][n], v[3][n], share))
		else:
			out[k] = _through(v[0], v[1], v[2], v[3], share)
	return out


## From one shape toward another.
static func mix(from: Dictionary, to: Dictionary, share: float) -> Dictionary:
	var out := {}
	for k: String in from:
		if from[k] is Array:
			out[k] = range((from[k] as Array).size()).map(func(n: int) -> float: return lerpf(from[k][n], to[k][n], share))
		else:
			out[k] = lerpf(from[k], to[k], share)
	return out


## A vault for this speed (a share of her sprint), another one than the last.
static func pick_vault(speed: float, last: StringName) -> StringName:
	var may := VAULTS.keys().filter(func(v: StringName) -> bool: return speed >= VAULTS[v] and v != last)
	return may.pick_random() if not may.is_empty() else &"vault"


## A curve through b and c that never goes past them.
static func _through(a: float, b: float, c: float, d: float, share: float) -> float:
	var into := 0.0 if (b - a) * (c - b) <= 0.0 else (c - a) * 0.5
	var out := 0.0 if (c - b) * (d - c) <= 0.0 else (d - b) * 0.5
	var most := 3.0 * absf(c - b)
	into = clampf(into, -most, most)
	out = clampf(out, -most, most)
	var s2 := share * share
	var s3 := s2 * share
	return b * (2.0 * s3 - 3.0 * s2 + 1.0) + c * (3.0 * s2 - 2.0 * s3) + into * (s3 - 2.0 * s2 + share) + out * (s3 - s2)
