# Diamond Heist — Midnight Run: Functional Demonstration

DJGames • Godot 4 • Windows PC

Current milestone: **Functional Demonstration — November 27, 2026**.
Previous: Alpha — November 17. Upcoming: Beta — December 4.

Import this directory's `project.godot` into Godot 4 and press **F5**. The game
opens on Title. Tested with installed Godot 4.7.2 on Windows; no dependencies
or additional software were installed. `Play.cmd` supports the two neighboring
engine-folder locations used on this workstation, otherwise it explains how to
import the project into your installed editor.

This checkout was made from the actual sibling `DiamondHeist (Alpha)` repository
and its uncommitted Alpha work, preserving the original files and Git history.
The original folder remains unchanged. Use **this** checkout for FD development.

| Screen | Controls |
| --- | --- |
| Title | Enter, Space, R, or left-click anywhere starts a new game |
| Won / Lost | Enter, Space, R, or left-click anywhere restarts |
| Playing | WASD / arrows move; hold Shift to sprint; E acquires/delivers; R restarts |

Each start or restart selects one of eight fixed street positions. Repeats are
allowed. The city, buildings, northern bank and southern hideout remain fixed.

Navigate to the bank and press E near the diamond. Acquisition starts the
150-second countdown. Reach the hideout and press E to deliver and win.
Three police officers stand at their street spawns until pickup, then chase
around buildings. Police carry no weapons. Contact costs one life. After a
nonfatal hit, retain the diamond and respawn at this run's initial randomized
position or the activated sanctuary, with three seconds of protection.

Enter the green sanctuary at (11,11) to save the checkpoint. It blocks police
contact, does not heal, and does not stop the countdown. Police remain outside
their exclusion boundary. The last life or timeout loses.

Extraction displays Inactive, Active, Complete or Failed.
Victory preserves the remaining time; starting another session resets it to
02:30, restores three lives and the diamond, resets police, clears the checkpoint
and protection, and selects another valid starting position.

Enter, Space and clicks do not restart during gameplay; use R. Title and end
screens freeze gameplay until a start/restart input is pressed.

The duplicate red acquisition text at BANK has been removed. HUD acquisition
status and extraction hints remain. Existing Title/Won/Lost controls and styling
are retained; life-based defeat now displays BUSTED with the correct reason.

Only three sound types run: generated footsteps, victory and defeat. One movement
voice and one outcome voice are reused. Footsteps require actual movement and
stop on idle, respawn, restart or an end screen; result cues play once per run.

Deferred and inactive: police shooting/aiming/projectiles, weapons, lasers,
the other four SFX, music, M/N/V preferences, timed pursuit escalation and pause.
The original sources/assets remain in `game.gd` / `full_game.tscn`. That scene is
a separately retained historical prototype, not the FD demonstration entry point.
No levels, network features, saves, leaderboards or optional win statistics added.

Run tests from this directory (replace `godot` with your actual executable):

```text
godot --headless --path . --script res://alpha_tests.gd
godot --headless --path . --script res://functional_tests.gd
godot --headless --path . --script res://tests.gd
```

The third command checks the retained prototype in isolation. It is not the
acceptance suite for the active FD entry point.

Render the nine FD captures using a graphical renderer:

```text
godot --path . --script res://functional_preview.gd
```

Results and the human gameplay/audio checklist:
[FUNCTIONAL_DEMO_REPORT.md](FUNCTIONAL_DEMO_REPORT.md).
The historical [ALPHA_REPORT.md](ALPHA_REPORT.md), original tests, assets and
earlier prompt entries are preserved. The local scope file describes an earlier
prototype baseline; the current milestone's permitted features are listed above
and traced to FD-01–07 in the technical report. External PM documents are unchanged.

Known limits: human listening, human play feel and sponsor acceptance are pending.
Headless runs can report certificate-store and audio-resource shutdown warnings;
see the report for exact observations. All art remains procedural. The launcher
is workstation-dependent and a standalone Windows export has not been produced.
