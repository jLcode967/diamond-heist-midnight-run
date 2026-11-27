# Functional Demonstration technical verification report

**DJGames · Godot 4 · Windows PC · execution date: November 27, 2026**

Milestones supplied by the team: Alpha November 17; Functional Demonstration
November 27; Beta December 4. This is technical evidence, not sponsor acceptance,
a meeting record, or approval of external project-management documents.

## Baseline, history and execution plan

The original workspace `DiamondHeist` contained the preliminary full-game
prototype, not the current Alpha. The actual Alpha was found in the sibling
`DiamondHeist (Alpha)` repository on `master`, with one existing commit,
`ad21b60`, and legitimate uncommitted Alpha work. Six tracked files were modified
(launcher, text README, main scene, original preview/tests scene selection, prompt
log); Alpha scripts, report, README, scene and supporting evidence were untracked.

An isolated local clone was created at `DiamondHeist/FunctionalDemo` on branch
`functional-demo-2026-11-27`. The received tracked and untracked working files
were copied into it without caches. The received Alpha regression passed **132
assertions, zero failures, exit 0 before gameplay changes**. Preservation commit
**`b25cc4bb54b4bbb1811b62518c5151c5f8f054b6`** records those Alpha changes on their
actual receipt date. It does not pretend they were committed on earlier dates.
The source repository, branch, working tree and prototype workspace were not edited.
No history was rewritten, no attribution invented, and nothing was pushed.

The current main scene still references `alpha.gd`, which extends `game.gd` for
existing helpers. `full_game.tscn` remains the separately selectable preliminary
prototype. The Alpha was extended in place; it was not replaced by the prototype.

The requirement-to-task mapping prepared before gameplay edits was: FD-01 remove
the bank duplicate; FD-02/03 adapt chase/contact/checkpoint into the Alpha loop;
FD-04 preserve existing controls and test reset coverage; FD-05–07 isolate three
audio cues; then integrated tests, graphics, documentation, diff review and commit.

## Requirements and verification status

All FD requirements are implemented. Automated and graphical checks below passed.
Human-operated play, subjective listening and sponsor acceptance remain unverified.

| Requirement | Received baseline | Implementation | Actual evidence and remaining check |
|---|---|---|---|
| FD-01 | Duplicate red bank label present | Remove only bank-side acquisition text; retain marker, HUD, prompt and extraction | Automated pickup/delivery/timer checks; acquired image inspected. Human check pending. |
| FD-02 | Police absent from active Alpha; prototype had three | Three unarmed officers at (20,2), (2,20), (20,10); activate after pickup; guarded AStarGrid2D chase and swept movement | Three valid spawns, 30 officer/target routes, exact speeds, activation, contact and scope checks pass; playing/pursuit images inspected. Human chase assessment pending. |
| FD-03 | Sanctuary inactive | Center (11,11), safe radius 1.8, police exclusion 2.15; checkpoint, current-run initial spawn fallback, diamond retention, three-second immunity | Accessibility from eight starts, checkpoint/protection/countdown, all officers' contact and both respawn paths pass; sanctuary/respawn images inspected. Human recovery sequence pending. |
| FD-04 | Title/Won/Lost and inputs already working | Retain Enter/Space/R/left-click; reset added state/audio; display BUSTED and cause for both defeats | Existing Alpha input negatives and all 12 viewport screen/input combinations pass; additional reset checks pass; Title/Won/two Lost captures inspected. Human keyboard/mouse check pending. |
| FD-05 | No active audio | Adapt generated step cue; actual movement only; walk/sprint cadence; one bounded voice; stop on idle, blockage, respawn, result or restart | PCM validity, actual physical movement, sprint cadence, blocked/idle silence and ten movement/restart cycles pass. Listening/device check pending. |
| FD-06 | Win state without audio | Adapt generated win cue; play once on delivery; reset latch each run | Two victories tested; stopping the cue then repeating input/frames cannot replay it. Listening/device check pending. |
| FD-07 | No defeat cue in prototype | New descending defeat cue on timeout or final life; same one-shot/reset guard | Both defeat causes, repeat suppression and rearming pass. Listening/device check pending. |

Optional win statistics were not added. The existing HUD naturally retains its
life and remaining-time fields after a result, as it did in Alpha.

## Reuse and implementation details

| Component | Provenance |
|---|---|
| Eight player starts, E interactions, countdown, extraction labels, Title/Won/Lost controls, city and HUD layout | Preserved Alpha behavior, with only required FD integration |
| Fixed building footprints, isometric projection, swept collision, perimeter, guarded grid queries and sanctuary traversal weights | Directly reused prototype helpers through existing inheritance |
| Police chase | Adapted prototype movement into Alpha's update; removed gun/siren calls; retained base speeds 2.65/2.77/2.89 units/s and contact range 0.65 |
| Police artwork | Adapted same procedural character/bobbing/shadow/badge/light; no weapon, aim ray or muzzle flash |
| Sanctuary artwork and protection | Adapted rings/labels and safety rules at the existing approved coordinates |
| Contact/respawn | Adapted to the Alpha's randomized **current-session** starting location; no fixed prototype START fallback; dynamic life HUD |
| Step/win PCM | Adapted existing synthesis frequencies, envelope and durations (0.07/1.2 seconds); no exported step/win files existed to load directly |
| Defeat PCM | Newly implemented 0.75-second descending phrase; no existing dedicated defeat cue was found |
| FD audio lifecycle | New small node with exactly three effect types and two reusable players: movement and outcome. No eight-player prototype pool, music, or remaining four effects |
| FD tests and graphics | New targeted suite and nine-stage capture script; existing Alpha regressions retained |

The Alpha's real elapsed-time escape countdown remains unchanged, including
during sanctuary occupancy and protection. Movement keeps its existing capped
step and 2.8/3.7 walk/sprint speeds. Immunity uses elapsed seconds. Nonfatal contact
keeps the diamond and time; the last life ends extraction without resetting the
earned remaining time. Timeout wins priority over pursuit on its expiry update.

Current Scope Statement and Design Document were inspected read-only. They call
for chase-only police and recovery, with no numeric timed escalation requirement.
The normal prototype officer speeds are retained; its 45-second difficulty
escalation stays inactive because this package prohibits additional difficulty
changes. M/N/V and other overall-scope audio features remain deferred because
they were inactive in Alpha and are not among FD-01–07. These choices are explicit
milestone interpretations, not new sponsor decisions.

## Files changed or added

Modified: `alpha.gd`, `alpha_tests.gd`, `Play.cmd`, `README.md`, `README.txt`,
workspace `status.md` and `prompt_log.md`.

Added: root `.gitignore`, `functional_audio.gd`, `functional_tests.gd`,
`functional_preview.gd`, this report, FD verification logs and nine PNG captures
under `verification/functional/`. New generated import metadata/caches are ignored.

The received Alpha preservation commit separately records the previously
uncommitted Alpha implementation. Historical `ALPHA_REPORT.md` and earlier log
entries were preserved. Hash comparison confirmed that `game.gd`,
`full_game.tscn`, `soundtrack.gd`, the music WAVs, `main.tscn`, `project.godot`
and the local `SCOPE_STATEMENT.md` match the received Alpha copy.

## Automated results and exact commands

Installed engine: `Godot_v4.7.2-stable_win64_console.exe`,
`4.7.2.stable.official.ed1daf0bf`. Commands below run from this checkout's game
directory; use the actual executable path if it is not on PATH.

```text
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://alpha_tests.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://functional_tests.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests.gd
Godot_v4.7.2-stable_win64_console.exe --path . --script res://functional_preview.gd
```

| Run | Result | Evidence |
|---|---|---|
| Received Alpha, before edits | 132 passed; 0 failures; exit 0 | [Baseline](verification/fd-alpha-baseline.log) |
| Alpha regressions after integration | 132 passed; 0 failures; exit 0 | [Alpha regression](verification/fd-alpha-regression.log) |
| Targeted/integrated FD suite | 121 passed; 0 failures; exit 0 | [FD suite](verification/fd-functional-tests.log) |
| Separately retained full-game suite | 226 passed; 0 failures; exit 0 | [Prototype regression](verification/fd-prototype-regression.log) |
| Graphical fixture | Nine captures; exit 0 | [Renderer](verification/fd-render.log) |

That is **253 assertions against the active demonstration**, plus 226 against the
separate retained prototype. Tests do not claim exhaustive coverage of continuous
positions or every possible route/input sequence. The Alpha suite's one
"no deferred systems" assertion was updated only for intentionally enabled FD
systems; route, movement, interaction, time and screen-control regressions remain.

No failing gameplay assertion was observed during this FD integration. Fast
Alpha fixture teardown emitted six WAV/playback resource leaks; queued teardown
and a short audio-thread wait did not eliminate that warning, so the wait was
removed and the diagnostic is recorded rather than hidden. The targeted FD suite
and graphical run completed without that leak warning. The unchanged full-game
suite can still report its pre-existing 16-resource shutdown warning. Headless
runs report a system certificate-store error. These are diagnostic limitations,
not failed gameplay assertions, and were not suppressed.

## Graphical inspection

Generated and inspected on Intel Arc A530M using OpenGL Compatibility. Captures
use scripted setup/input, and audio is muted for this visual inspection.

| Capture | Observed |
|---|---|
| [Title](verification/functional/title.png) | Start instructions, consistent styling, HUD |
| [Playing](verification/functional/playing.png) | Fixed city, three visible unarmed officers, marked sanctuary |
| [Acquired](verification/functional/acquired.png) | Northern bank remains; no red bank duplicate; HUD Acquired/Active |
| [Pursuit](verification/functional/pursuit.png) | Officers move; contact reduces lives with retained diamond/time |
| [Sanctuary](verification/functional/sanctuary.png) | Player shelters in center, officers outside, countdown continues |
| [Checkpoint respawn](verification/functional/checkpoint-respawn.png) | Lower life count and player returned to sanctuary |
| [Won](verification/functional/won.png) | Complete extraction and retained restart controls |
| [Timeout Lost](verification/functional/lost-timeout.png) | BUSTED, timeout reason, 00:00/Failed |
| [Lives Lost](verification/functional/lost-lives.png) | BUSTED, police/no-lives reason, 0 lives/Failed |

Ground-depth sorting and existing procedural art are retained. Character sprites
can overlap location labels as they pass; no visual redesign was added. The
capture script deliberately positions the player for each scenario; these images
are not evidence of a complete human-operated route or subjective audio quality.

## Scope exclusion audit

The active Alpha-derived loop never calls prototype gun, bullet, laser-update,
music or seven-effect-pool setup. Weapon arrays remain empty, laser activity
explicitly returns false, and a 60-second sanctuary chase test confirms no
projectiles or life loss there. Only step/win/defeat streams and two audio players
exist in the FD audio node. Unarmed police rendering never accesses gun arrays.

Inactive: shooting, aiming/projectiles, weapons, security lasers, acquisition/
pursuit/checkpoint/damage SFX, soundtrack, M/N/V preferences, timed difficulty
escalation, pause, extra levels/officers, multiplayer, leaderboards, controller/
touch support and saves. Deferred source and assets remain available separately.

## Manual verification for DJGames — not yet performed

- [ ] Import this checkout and test Windows double-click/editor launch on the
  demonstration PC. Confirm that the FD entry point, not full_game.tscn, runs.
- [ ] Use all Title/Won/Lost controls (Enter, Space, R, left-click); use R during
  play; verify clean session state across repeated starts.
- [ ] Move with WASD/arrows, hold Shift, slide along buildings and all outer
  edges, and assess responsiveness and actor layering at normal window sizes.
- [ ] Play from several random starts, pick up at the northern bank, verify no
  redundant red text, and deliver at the southern hideout before timeout.
- [ ] Observe three officers stationary before theft and chasing afterward;
  assess navigation and base pursuit balance around buildings and sanctuary.
- [ ] Lose a life before checkpoint, verify return to the same run's start and
  diamond/time retention. Repeat after sanctuary; test three-second protection,
  final-life defeat and timeout while sheltered.
- [ ] Listen for footsteps only during real movement and at walking/sprint
  cadence; check idle/blocked silence, result stopping and restart cleanup.
- [ ] Listen to one victory and both types of defeat. Wait/input on each screen
  to confirm no replay; restart and verify cues work in the next session.
- [ ] Confirm no gunfire, projectiles, weapons, lasers, extra sounds, music or
  pause features in the demonstration. Record hearing levels and device output.
- [ ] Review evidence with both team members and record formal acceptance only
  through the team's normal process.

## Git record and Beta follow-up

Historical prototype: `ad21b60`. Received Alpha preservation: `b25cc4b`.
Development branch: `functional-demo-2026-11-27`.
**FD implementation and evidence commit:
`1fab9ba7b01d0b0713dff5fad110dbbcb69f014b`** —
`Implement FD-01 through FD-07 on preserved Alpha baseline`.
A subsequent documentation-only commit records this exact reference without
rewriting the implementation commit. Resolve the implementation and tree state with:

```text
git log -1 --format="%H %s" -- DiamondHeist/alpha.gd
git status --short
```

Only authorized code, technical documentation and verification evidence are
staged. No push, publication, remote permission change, or external PM document
edit is part of this work. The standalone Windows export and human checklist
remain open. A successful automated run does not constitute sponsor acceptance.

Before Beta on December 4, prioritize the listed human checks, target-PC audio
and launch verification, and investigation of observed shutdown diagnostics.
Keep the FD regressions. The team can schedule already-approved overall-scope
items (such as security lasers and the remaining four effects) for Beta through
its own milestone/change process; this work package does not activate or promise
them. Shooting remains a separately authorized stretch proposal, not required FD
or automatically approved Beta work. No hours or sponsor decisions are invented.
