class_name Gaits
## How she walks, jogs and sprints: one row of numbers each. Between two speeds they are mixed.
## Lengths are shares of her leg, angles are degrees.

const NAMES := ["Walk", "Jog", "Sprint"]

## What each number is: label, unit, lowest, highest.
const KNOBS := {
	"speed": ["Speed", "m/s", 0.3, 12.0],
	"steps": ["Steps a minute", "", 60.0, 400.0],
	"ground": ["Foot on the ground", "of a stride", 0.1, 0.7],
	"ahead": ["Lands ahead of her", "of the step", 0.2, 0.7],
	"trail": ["Foot trails behind", "legs", 0.0, 0.6],
	"front": ["Foot swings ahead", "legs", 0.0, 0.6],
	"lift": ["Foot lift", "legs", 0.0, 0.9],
	"drop": ["Foot low as it passes", "", 0.0, 0.9],
	"toe": ["Toes point down", "°", 0.0, 150.0],
	"lean": ["Lean", "°", -15.0, 45.0],
	"head": ["Head down", "°", -30.0, 30.0],
	"crouch": ["Hips lower", "legs", 0.0, 0.3],
	"bob": ["Up and down", "legs", -0.12, 0.12],
	"twist": ["Hips twist", "°", 0.0, 20.0],
	"chest": ["Chest twists back", "°", 0.0, 20.0],
	"arm_center": ["Arms ahead", "°", -45.0, 45.0],
	"arm_swing": ["Arm swing", "°", 0.0, 90.0],
	"arm_out": ["Arms out", "°", 0.0, 45.0],
	"elbow": ["Elbow bend", "°", 0.0, 130.0],
	"pump": ["Elbow pump", "°", 0.0, 100.0],
}

const TUNED := {
	"claude_v2": [
		{"speed": 1.0, "steps": 107.0, "ground": 0.6, "ahead": 0.42, "trail": 0.0, "front": 0.0, "lift": 0.05, "drop": 0.0, "toe": 32.0, "lean": -3.5, "head": 0.5,
			"crouch": 0.03, "bob": 0.03, "twist": 6.0, "chest": 2.8, "arm_center": -4.0, "arm_swing": 8.0, "arm_out": 14.0, "elbow": 20.0, "pump": 1.0},
		{"speed": 4.0, "steps": 198.0, "ground": 0.27, "ahead": 0.3, "trail": 0.45, "front": 0.0, "lift": 0.42, "drop": 0.7, "toe": 104.0, "lean": 7.2, "head": 5.7,
			"crouch": 0.08, "bob": -0.075, "twist": 6.0, "chest": 6.0, "arm_center": -2.0, "arm_swing": 16.0, "arm_out": 12.0, "elbow": 65.0, "pump": 16.0},
		{"speed": 8.0, "steps": 235.0, "ground": 0.19, "ahead": 0.47, "trail": 0.4, "front": 0.1, "lift": 0.75, "drop": 0.6, "toe": 149.0, "lean": 22.4, "head": 11.3,
			"crouch": 0.17, "bob": -0.06, "twist": 6.0, "chest": 2.9, "arm_center": -3.0, "arm_swing": 58.0, "arm_out": 10.0, "elbow": 33.0, "pump": 73.0},
	],
	"claude": [
		{"speed": 0.8, "steps": 134.0, "ground": 0.6, "ahead": 0.42, "trail": 0.0, "front": 0.0, "lift": 0.09, "drop": 0.0, "toe": 55.0, "lean": -1.0, "head": 0.0,
			"crouch": 0.03, "bob": 0.025, "twist": 6.0, "chest": 1.9, "arm_center": 0.0, "arm_swing": 18.0, "arm_out": 16.0, "elbow": 24.0, "pump": 4.0},
		{"speed": 2.0, "steps": 225.0, "ground": 0.3, "ahead": 0.35, "trail": 0.12, "front": 0.2, "lift": 0.33, "drop": 0.0, "toe": 100.0, "lean": 4.7, "head": 2.7,
			"crouch": 0.06, "bob": -0.045, "twist": 6.0, "chest": 2.0, "arm_center": 7.0, "arm_swing": 7.0, "arm_out": 18.0, "elbow": 28.0, "pump": 8.0},
		{"speed": 3.2, "steps": 290.0, "ground": 0.26, "ahead": 0.42, "trail": 0.15, "front": 0.25, "lift": 0.48, "drop": 0.0, "toe": 110.0, "lean": 12.4, "head": 4.9,
			"crouch": 0.11, "bob": -0.03, "twist": 6.0, "chest": 5.0, "arm_center": 6.0, "arm_swing": 14.0, "arm_out": 15.0, "elbow": 36.0, "pump": 12.0},
	],
}


## Her own copy, so the menu may change it.
static func of(who: String) -> Array:
	return (TUNED[who] as Array).duplicate(true)


## The numbers at this speed.
static func at(rows: Array, speed: float) -> Dictionary:
	var i := 0 if speed < rows[1].speed else 1
	var share := clampf(inverse_lerp(rows[i].speed, rows[i + 1].speed, speed), 0.0, 1.0)
	var out := {}
	for k: String in KNOBS:
		out[k] = lerpf(rows[i][k], rows[i + 1][k], share)
	return out


## How much of each gait there is at this speed.
static func shares(rows: Array, speed: float) -> Vector3:
	var run := clampf(inverse_lerp(rows[0].speed, rows[1].speed, speed), 0.0, 1.0)
	var fast := clampf(inverse_lerp(rows[1].speed, rows[2].speed, speed), 0.0, 1.0)
	return Vector3(1.0 - run, run - fast, fast)
