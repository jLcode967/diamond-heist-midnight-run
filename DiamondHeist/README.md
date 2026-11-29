# Diamond Heist — Midnight Run: Functional Demonstration

DJGames • Godot 4 • Windows PC

**Authoritative checkout.** Develop on the local `main` branch of the
`DiamondHeist Canonical` repository. Open
[`DiamondHeist/project.godot`](project.godot) from this checkout. The active
build is the Functional Demonstration with the reviewed Title and result
screen refinements. Beta development and a standalone Windows release are
pending.

Import `project.godot` into Godot 4 and press **F5**, or double-click
`Play.cmd` on Windows. The launcher checks the adjacent course engine
installation. For another installation, set `DIAMOND_HEIST_GODOT` to the full
path of the Godot executable, without surrounding quotes. Godot 4.7.2 was
used for consolidation verification.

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
The victory screen shows remaining lives and unused escape time in MM:SS.
Starting another session resets the timer to
02:30, restores three lives and the diamond, resets police, clears the checkpoint
and protection, and selects another valid starting position.

Enter, Space and clicks do not restart during gameplay; use R. Title and end
screens freeze gameplay until a start/restart input is pressed.

The Title screen shows the objective, controls, and escape rules before a run
begins. BUSTED explains whether the police took the last life or time expired.

Only three sound types run: generated footsteps, victory and defeat. One movement
voice and one outcome voice are reused. Footsteps require actual movement and
stop on idle, respawn, restart or an end screen; result cues play once per run.

Deferred and inactive: police shooting/aiming/projectiles, weapons, lasers,
the other four SFX, music, M/N/V preferences, timed pursuit escalation and pause.
The original sources/assets remain in `game.gd` / `full_game.tscn`. That scene is
a separately retained historical prototype, not the FD demonstration entry point.

Run tests from this directory (replace `godot` with your actual executable):

```text
godot --headless --path . --script res://alpha_tests.gd
godot --headless --path . --script res://functional_tests.gd
godot --headless --path . --script res://tests.gd
```

The third command checks the retained prototype in isolation. It is not the
acceptance suite for the active FD entry point.

Render nine scripted Functional Demo captures using a graphical renderer.
The default destination is `user://functional-preview`. Pass a new directory
after `--` to keep each run separate.

```text
godot --path . --script res://functional_preview.gd -- res://verification/local-preview
```

## Milestone history

| Tag | Commit | Provenance |
| --- | --- | --- |
| `prototype-baseline` | `ad21b60` | Local prototype baseline recorded November 15, 2026 |
| `alpha-preserved` | `b25cc4b` | Received Alpha working tree retrospectively preserved November 27, 2026. There is no verified contemporaneous November 17 demonstration commit. |
| ? | `1fab9ba` | Functional Demonstration implementation, FD-01?07 |
| `v0.2-functional` | `d296038` | November 27 Functional Demonstration implementation reference and recorded verification |

The original Functional Demo branch remains at `d296038`. No Beta or release
tag is assigned. The canonical checkout has no configured publishing remote.

## Evidence and archives

- [Consolidation verification](verification/consolidation/README.md) records
  the clean import, launch checks, three regression suites, screen captures
  and actual warnings for this checkout.
- [Functional Demo report](FUNCTIONAL_DEMO_REPORT.md) and
  [Alpha report](ALPHA_REPORT.md) retain their original findings and dates.
  [Prompt log](../prompt_log.md) and [status record](../status.md) record
  development and consolidation. The local scope file describes an earlier
  prototype baseline.
- The sibling `DiamondHeist Preservation 2026-11-29` directory holds complete
  backups under `repositories/DiamondHeist (Alpha)` and
  `repositories/FunctionalDemo`, per-file SHA-256 manifests, and nearby
  milestone evidence under `adjacent-evidence`.
- That backup's `archives/` directory contains `DiamondHeist.zip`,
  `DiamondHeist (Alpha).zip` and `SHA256SUMS.txt`. The first ZIP is a
  distinct prototype snapshot with no matching Git commit established.
  The second contains a Git repository at `ad21b60` and Alpha working files
  that differ from the later preservation commit. The originals are in the
  course folder alongside this checkout.

Human playtesting, listening on the target Windows device, team acceptance,
and a standalone Windows export are pending. The Alpha and prototype suites
passed with pre-existing ObjectDB shutdown warnings. See the consolidation
verification record for counts and test details.
