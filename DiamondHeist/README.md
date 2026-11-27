# Diamond Heist — Midnight Run: Alpha

DJGames • Godot 4 • Windows PC

Import `project.godot` into Godot 4 and press **F5**. The Alpha opens on Title.

| Screen | Controls |
| --- | --- |
| Title | Enter, Space, R, or left-click anywhere starts a new game |
| Won / Lost | Enter, Space, R, or left-click anywhere restarts |
| Playing | WASD / arrows move; hold Shift to sprint; E acquires/delivers; R restarts |

Each start or restart selects one of eight fixed street positions. Repeats are
allowed. The city, buildings, northern bank and southern hideout remain fixed.

Navigate to the bank and press E near the diamond. Acquisition starts the
150-second countdown. Reach the hideout and press E to deliver and win.
Timeout loses. Extraction displays Inactive, Active, Complete or Failed.
Victory preserves the remaining time; starting another session resets it to
02:30 and restores the diamond. Lives stay at three.

Enter, Space and clicks do not restart during gameplay; use R. Title and end
screens freeze gameplay until a start/restart input is pressed.

Police, lasers, damage, checkpoints, respawning, audio and pause remain deferred.
Their original implementation is preserved in `game.gd` / `full_game.tscn`.

Run automated Alpha checks from this directory:

```text
godot --headless --path . --script res://alpha_tests.gd
```

Render Title and gameplay/result captures:

```text
godot --path . --script res://alpha_preview.gd
```

See [ALPHA_REPORT.md](ALPHA_REPORT.md) for verification details and manual checks.
