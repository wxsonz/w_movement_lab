# w_movement_lab

[![check](https://github.com/wxsonz/w_movement_lab/actions/workflows/check.yml/badge.svg)](https://github.com/wxsonz/w_movement_lab/actions/workflows/check.yml)

Anime characters that run, jump and climb by code alone, no animation clips.

![Running, rolling, jumping, dashing, sliding and turning back, every pose worked out by code](docs/moves.webp)

This is an older version of my work, and the base my next project grows from. This is where it is going:

![My next game: she runs, jumps, turns, rolls and slides under the moon, still without a single clip](docs/next.webp)

That one is still being made and is not in this repository.

![Claude v2 on the Sky Course](docs/sky_course.jpg)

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

## Tune
Tab opens every number of her movement. A change shows at once and is still there next time.

![Live data and the numbers of her movement](docs/live_data.jpg)

## Test
```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/run.gd
```
Both characters go through every move by the keys, then through random ones. GitHub does the same on every push.

How it works, and how to add a move, a mood or a character: [docs/GUIDE.md](docs/GUIDE.md).

## Licence
MIT ([LICENSE](LICENSE)), except the film of my next game, `docs/next.webp`: all rights reserved. One small function is by someone else: [docs/CREDITS.md](docs/CREDITS.md).

> Fan-made. Not by, or connected with, Anthropic, whose name Claude and mascot are not mine to give away.
