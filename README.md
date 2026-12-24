# w_movement_lab

Anime characters that run, jump and climb by code alone, no animation clips.

![Claude v2 on the Sky Course](docs/sky_course.jpg)

This is an older version of my work, and the base my next project grows from.

![Live data and the numbers of her movement](docs/live_data.jpg)

## Play
Open the folder in [Godot 4.8](https://godotengine.org) and press F5.

| Key | |
|---|---|
| WASD, mouse | run, look |
| Shift / Caps Lock | sprint / walk |
| Space | jump, steered in the air; at a ledge she climbs it, along a wall she runs on it, at a tall one she kicks off it |
| Space at a bar | vaults it: over one hand, both hands, a cartwheel or a handstand, whichever she feels like at that speed |
| C, held | slide; the keys steer it, Space hops out of it, held as she lands she slides on |
| E or Q | dash, once more in the air |
| F, or tap Shift | roll; pressed just before she lands, it takes the fall |
| let go / turn back | she brakes through her own steps / digs in, turns round low and drives off |
| 0 to 5 | her mood: herself, happy, sad, angry, confident, sneaky |
| F2 | Claude v2 or Claude |
| R | start again |
| Tab | menu: every number of her walk, jog and sprint, to change while she runs |
| F3 / F4 | live data (steps, feet, joints, graphs) / her bones |

A gamepad works too.

## Where things are
- `scripts/runner.gd`: where she goes. `scripts/body.gd`: how her body moves. `scripts/springs.gd`: what swings: `hair.gd` and `skirt.gd`.
- `scripts/steer.gd`: how her speed and facing follow the keys. `scripts/blend.gd`: from one move into the next.
- `scripts/moves.gd`: her dash, roll, turn, slide, climb and vaults, a few shapes each. Add a move or change one here.
- `scripts/ways.gd`: finds the bar, ledge or wall in front of her.
- `scripts/gaits.gd`: the walk, jog and sprint of each character, tuned by hand.
- `scripts/moods.gd`, `scripts/people.gd`: add a mood or a character here.
- `scripts/world/`: the Sky Course.

> Fan-made. Not by, or connected with, Anthropic.
