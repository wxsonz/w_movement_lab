# w_movement_lab

Anime characters that run, jump and climb by code alone, no animation clips.

![Claude v2 on the Sky Course](docs/sky_course.jpg)

This is an older version of my work, and the base my next project grows from.

## Play
Open the folder in [Godot 4.8](https://godotengine.org) and press F5.

| Key | |
|---|---|
| WASD, mouse | run, look |
| Shift | sprint |
| Space | jump; at a ledge she climbs it, along a wall she runs on it, and jumps off it again |
| C / E | slide / dash |
| 0 to 5 | her mood: herself, happy, sad, angry, confident, sneaky |
| F2 | Claude v2 or Claude |
| R / Tab | start again / menu with sliders |

A gamepad works too.

## Where things are
- `scripts/runner.gd`: where she goes. `scripts/body.gd`: how her body moves. `scripts/springs.gd`: hair and skirt.
- `scripts/moods.gd`, `scripts/people.gd`: add a mood or a character here.
- `scripts/world/`: the Sky Course.

> Fan-made. Not by, or connected with, Anthropic.
