# Guide

## How it works
There are no animation clips. Every frame her whole pose is worked out from what she is doing.

```
keys ─> Steer ─> Runner ──────> Body ─────────> Springs
                 where she is   her pose        hair and skirt
                 her state      steps, hands
```

1. **`Runner`** (`scripts/runner.gd`) moves her through the world. She is always in one state: ground, air, wall, climb, slide, dash, roll, turn or vault. `Steer` makes her speed and facing follow the keys, `Ways` looks for the bar, ledge or wall in front of her.
2. **`Body`** (`scripts/body.gd`) reads the runner and sets her bones: the trunk first, then the legs so that the feet stay where they stepped, then the arms and head.
   - Running comes from `Gaits`: twenty numbers each for a walk, a jog and a sprint, mixed by her speed.
   - Everything else comes from `Moves`: a few shapes on a clock from 0 to 1, with a smooth curve through them.
   - `Blend` takes her from one into the next.
3. **`Springs`** (`scripts/springs.gd`) lets her hair and skirt swing, and keeps them off her head, shoulders and legs.

`Runner` never asks `Body` how she looks, so the pose can change without changing how she plays.

## Where things are

| | |
|---|---|
| `scripts/runner.gd`, `steer.gd`, `ways.gd` | where she goes |
| `scripts/body.gd`, `gaits.gd`, `moves.gd`, `blend.gd`, `moods.gd`, `face.gd` | how her body moves |
| `scripts/springs.gd`, `hair.gd`, `skirt.gd` | what swings |
| `scripts/menu.gd`, `tuned.gd`, `data_view.gd`, `bones_view.gd` | the menu, what was changed in it, live data, bones |
| `scripts/follow_camera.gd` | the camera; what hides her opens up |
| `scripts/world/`, `studio/sky_course/` | the Sky Course: code that builds it, and the list of its pieces |
| `shaders/` | her look, and the look of the world |
| `tests/` | the tests |

## Change her numbers
Tab, then Movement. What you change is kept in `user://tuned.json`. **Back to hers** forgets it, **Copy all numbers** puts everything on the clipboard. To make it hers for good, write it into `scripts/gaits.gd`.

## Add a move
1. Give it a few shapes in `Moves.ALL`. The top of `scripts/moves.gd` says what each number is. What you leave out is as when she stands.
2. A vault: add its name to `Moves.VAULTS` with the least speed for it, and she picks it by herself.
3. Anything else: give it a state in `Runner`, and a key in `scripts/keys.gd`.

## Add a mood
One row in `scripts/moods.gd`. It shows up in the menu.

## Add a character
A model with a skeleton named `GeneralSkeleton` and the bone names of Godot's humanoid profile, one row in `scripts/people.gd`, and her walk, jog and sprint in `scripts/gaits.gd`. The tests take her in by themselves.

## Tests
`tests/run.gd` runs every `tests/test_*.gd`. For some of them only, add their names: `-- moves body`.

| | |
|---|---|
| `test_scripts` | every script compiles |
| `test_tables` | the numbers are complete and mix without a jump; changed ones are kept |
| `test_moves` | each move begins by its key and ends on her feet |
| `test_body` | random keys never break her pose; standing, she stands still and on the ground |
| `test_course` | the course is built whole, and its bars can be vaulted |
