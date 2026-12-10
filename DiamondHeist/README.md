# Diamond Heist — Midnight Run

DJGames • Godot 4 • Windows PC

This local delivery candidate includes CR #2 for review. The Thief's Handbook
and Exit Game were suggested during the December 1 Beta Demonstration and await
formal sponsor approval. The [Beta report](BETA_REPORT.md) records the
demonstration baseline.

## Windows launch

Extract the ZIP or clone the repository before running `Play.cmd` from the
`DiamondHeist/` folder. Use a compatible Godot 4 executable. The Beta
launcher was verified with Godot 4.7.2.

The launcher checks these locations in order.

1. `DIAMOND_HEIST_GODOT` if it points to an existing executable. A stale
   setting falls through to the remaining locations.
2. The project directory, up to three parent directories, and the repository's
   `tools/` folder. Each location can contain an extracted `Godot*` directory.
   For a portable setup, put your extracted Godot folder at the repository root.
3. `godot4.exe` or `godot.exe` on PATH.
4. Godot folders under Program Files and Local AppData, including
   `Programs\Godot`, plus the local WinGet links directory.

For an installation elsewhere, point the launcher at its full executable
path. In PowerShell, for example:

```powershell
$env:DIAMOND_HEIST_GODOT = 'C:\Tools\Godot 4 (Windows)\Godot.exe'
& 'C:\Projects\diamond-heist-midnight-run-main\DiamondHeist\Play.cmd'
```

On the first launch, the launcher imports the artwork and audio before starting the game.

The launcher uses the location of `Play.cmd` to find the game, so the current
directory can be anywhere. The standalone Windows x86-64 build includes Godot.
On the course workstation, extract the candidate ZIP from
`Diamond Heist-Final/CR2 Review Candidate` and double-click
`Diamond Heist - Midnight Run.exe`. The preceding approved build is in
`Diamond Heist-Final/Corrected Approved Build`.
To rebuild, copy [the export preset](deployment/export_presets.cfg) to
`export_presets.cfg` inside a clean archive of this Godot project. Import the
project in Godot 4.7.2 with the matching Windows release templates, then export
with the **Windows x86-64 Release** preset. If the engine is missing, the launcher explains
the setup options. For manual launch, open the Godot editor, import this
folder's `project.godot`, and press **F5**. The project starts `main.tscn`.
`full_game.tscn` is the retained historical prototype.

## Controls

| Screen | Controls |
| --- | --- |
| Title | Enter, Space, R, or Start Game begins a run. F1 or Thief's Handbook opens Help. Q or Exit Game closes the app. |
| Thief's Handbook | Return to Title or Esc returns to the Title screen. |
| Won / Lost | Enter, Space, R, or left-click restarts. Esc returns to Title. |
| Playing | WASD / arrows move, hold Shift to sprint, E acquires or delivers, R restarts, Esc pauses |
| Paused | Esc or Resume Game continues. Restart Game and Return to Title each ask for confirmation. Esc or Cancel closes the confirmation. |
| Title / Playing / Won / Lost | M toggles master mute, N toggles music, V toggles effects |

Each start or restart selects one of eight fixed street positions. Repeats are
allowed. The city, buildings, northern bank and southern hideout remain fixed.

Navigate to the bank and press E near the diamond. Acquisition starts the
150-second countdown. Reach the hideout and press E to deliver and win.
Three police officers stand at their street spawns until pickup, then chase
around buildings. Police carry no weapons. Contact costs one life. After a
nonfatal hit, retain the diamond and respawn at the northern bank or at the
activated sanctuary, with three seconds of protection.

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

The Thief's Handbook shows the objective, controls, and escape rules before a run
begins. BUSTED explains whether the police took the last life or time expired.

Four fixed security laser gates cycle once extraction begins. Dashed gates
are safe and red gates cost one life on contact. Each gate spends 2.5 seconds
in each phase. Gates have independent offsets, and police can pass through.

Music starts off and effects start on. The HUD shows master mute and the
individual music and effects preferences, which survive restarts. Seven
effects cover movement, acquisition, the continuous pursuit alarm, checkpoint,
damage, victory, and defeat. The alarm starts at pickup, continues through
sanctuary and respawns, and stops at a result or restart. M and V silence the
alarm and restore it during extraction when effects are audible again. N
controls the included synchronized music stems independently.

During extraction, the officer with the best route time applies direct
pressure. The other two can take separate reachable approaches to predicted
perimeter or repeat-route junctions when the timing works. They retain viable
routes across replans and fall back to direct closing when needed. Shared
streets are still possible.
Officers guard outside sanctuary and replan on exit or respawn.
Pause freezes movement, pursuit, laser cycling, and the countdown. The
continuous alarm pauses with gameplay and resumes with the same audio
preferences.
Weapons, shooting, warning phases, and difficulty escalation remain excluded. The separate `full_game.tscn` retains the
historical prototype.

Run tests from this directory (replace `godot` with your actual executable):

```text
godot --headless --path . --script res://alpha_tests.gd
godot --headless --path . --script res://functional_tests.gd
godot --headless --path . --script res://beta_tests.gd
godot --headless --path . --script res://tests.gd
```

The last command checks the retained prototype in isolation. The other three
suites exercise the active Beta entry point.

Render nine scripted Beta captures using a graphical renderer.
The default destination is `user://beta-preview`. Pass a new directory
after `--` to keep each run separate.

```text
godot --path . --script res://beta_preview.gd -- res://verification/local-beta-preview
```

## Milestone history

| Tag | Commit | Provenance |
| --- | --- | --- |
| `prototype-baseline` | `ad21b60` | Local prototype baseline recorded November 15, 2026 |
| `alpha-preserved` | `b25cc4b` | Received Alpha working tree retrospectively preserved November 27, 2026. There is no verified contemporaneous November 17 demonstration commit. |
| — | `1fab9ba` | Functional Demonstration implementation, FD-01–07 |
| `v0.2-functional` | `d296038` | November 27 Functional Demonstration implementation reference and recorded verification |

The original Functional Demo branch remains at `d296038`. Historical
demonstration builds and tags are preserved.

## Evidence and archives

- [Consolidation verification](verification/consolidation/README.md) records
  the clean import, launch checks, three regression suites, screen captures
  and actual warnings for this checkout.
- [Functional Demo report](FUNCTIONAL_DEMO_REPORT.md) and
  [Alpha report](ALPHA_REPORT.md) retain their original findings and dates.
  [Prompt log](../prompt_log.md) and [status record](../status.md) record
  development and consolidation.
- On the course workstation, the repository and local archive folder are under
  `COMP-214 ProjMgmt/Diamond-Heist/`. The sibling `Diamond-Heist-Archives`
  folder holds historical ZIPs, checksums, and restoration instructions.
  It is outside this Git repository and will not be available through GitHub.

See the final implementation report for final build verification and the
outstanding manual checks.

## Historical Development Notes

These notes describe earlier builds. Use the gameplay and controls above for
the active Beta build.

### Alpha groundwork

The preserved Alpha worktree opened on Title and focused on stealing the
diamond from the northern bank and delivering it to the southern hideout
within 150 seconds. It already had eight randomized street starts and the
core controls listed above. Lives stayed at three. Police, damage, lasers,
checkpoints, audio, and pause were inactive. The November 27 Functional
Demonstration added the pursuit, damage, sanctuary respawn, and audio cues
described above. See the [Alpha report](ALPHA_REPORT.md) and
[Functional Demonstration report](FUNCTIONAL_DEMO_REPORT.md) for the
milestones' validation records.

### November 5 prototype and repair baseline

The earlier prototype remains separately playable. In the Godot editor,
open [full_game.tscn](full_game.tscn) and press **F6**. Its title used the
**PLAY NOW** button or Enter. Prototype-only controls included **P** or
**Escape** to pause, **M** to toggle all audio, **N** to toggle music
(which started off), and **V** to toggle sound effects.

This build included armed pursuit, active laser gates, and a sanctuary that
blocked officers and bullets without pausing the escape timer. Contact,
bullets, and active lasers each cost a life. On a nonfatal hit the thief
kept the diamond and received three seconds of protection. The default
respawn was near the bank until the sanctuary checkpoint was activated.
The checkpoint applied only to the current run.

The [prototype scope reference](PROTOTYPE_SCOPE_REFERENCE.md) records the
21-building layout, repaired third officer spawn at `(20, 10)`, guarded
AStarGrid2D routing, swept collision and perimeter, pursuit speeds and
escalation, aim warning and firing timings, and phased laser timings.
It also records the prototype HUD, overlays, eight shared sound-effect
players, and two adaptive music players.

Godot generated the prototype's isometric art and seven sound effects.
The offline 120 BPM soundtrack combined synth bass, arpeggios, and
atmospheric chords. Drums and extra synths faded in during pursuit and
intensified on high alert. Music softened in sanctuary and paused with the game. The included looping WAVs can be regenerated with
[`audio/compose.py`](audio/compose.py). Python is only needed for
regeneration. The build required no downloads or third-party assets.

The [prototype repair results](verification/RESULTS.md) describe the
verification and screenshots. The [older verification log](verification.log)
predates that repair. The prototype regression command appears above.
To reproduce the six-image scripted renderer audit, run this from the
Godot project directory with graphical Godot:

```text
godot --path . --script res://preview.gd -- --audit
```

The audit writes to `verification/` within the project and leaves
`preview.png` alone. It simulates Shift and movement inputs. The historical
repair record leaves human assessment of game feel open.
