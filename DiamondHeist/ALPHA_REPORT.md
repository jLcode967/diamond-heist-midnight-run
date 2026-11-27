# Diamond Heist — Midnight Run — Alpha Development Report

**Project Team:** DJGames  
**Milestone:** Alpha Demonstration (November 17, 2026)  
**Development Environment:** Godot 4 — Windows PC

This report summarizes the current Alpha demonstration build of Diamond Heist — Midnight Run, including implemented gameplay features, technical configuration, automated verification results, and remaining manual checks.

The Alpha focuses on the core diamond acquisition and extraction sequence described in the Alpha Narrative and Requirements Management Plan (AL-01 through AL-12).

## Alpha Project Structure

The Alpha demonstration uses a Godot 4 project with a fixed 22 × 22 isometric city environment, reusable building obstacles, and a controllable thief character.

The active Alpha scene is `main.tscn`, which uses `alpha.gd` for the current demonstration's gameplay behavior.

The project includes the following supporting files:

- `alpha_tests.gd` — Automated testing of Alpha gameplay requirements.
- `alpha_preview.gd` — Generation of graphical captures for visual inspection.
- `ALPHA_REPORT.md` — Alpha implementation and verification evidence.
- `README.md` — Instructions for running the Alpha and using its controls.

Additional development components are retained separately and are not part of the active Alpha demonstration.

## Changes and files

- `main.tscn` selects `alpha.gd`; its node hierarchy is unchanged.
- `alpha.gd` inherits original art/collision helpers and supplies a small active
  session loop, E interactions, eight spawn choices, countdown, HUD and overlays.
  The bank is at the northern tip (1.7, 1.7); hideout remains south at (20, 20).
  Bank ground graphics derive from that same pickup coordinate.
- `full_game.tscn` retains the original entry point and script.
- `tests.gd` and `preview.gd` only change their scene path to `full_game.tscn`.
- `alpha_tests.gd` checks Alpha behavior; its route BFS is test-only.
- `alpha_preview.gd` produces scripted start/acquired/won/lost captures.
- `Play.cmd` uses the engine folder found on this workstation and offers editor
  instructions when that installation is absent.
- `README.txt`, this report and workspace `prompt_log.md` document current work.
- Automated Alpha test results and graphical verification records are maintained in the project's `verification/` directory.

- The Alpha includes a fixed 22 × 22 isometric city grid with building obstacles, bounded player movement, a controllable thief, WASD/arrow-key movement, Shift sprinting, a diamond collectible, and recognizable bank and hideout locations.

- The bank and hideout are represented using labeled colored ground markers. Eight predefined street starting positions are available: (2, 6), (6, 6), (10, 6), (14, 6), (18, 6), (6, 10), (10, 14), and (14, 14).

One of these positions is selected randomly when a new session begins. Starting positions may repeat between sessions, while the city layout remains fixed.

Pickup requires E in range and starts 150 seconds of extraction. Delivery
requires possession and E at hideout. Victory or timeout stops extraction.
HUD shows Lives 3, Diamond Not Acquired/Acquired, Escape initially 02:30, and
Extraction Inactive/Active/Complete/Failed. Victory retains Acquired as the completed diamond status.
Complete preserves the remaining countdown time; Failed shows zero.
Restart clears possession, restores diamond visibility, resets time, elapsed
time, prompts, extraction, terminal state and lives, and chooses a street start.
The Alpha opens on Title. Enter, Space, R or left-click anywhere starts from
Title or restarts from Won/Lost. R also restarts during play; the other start
inputs preserve an active run. Title and terminal screens freeze gameplay.

Police/contact/shooting/projectiles, lasers/damage, sanctuary/checkpoints,
life loss, respawn/invulnerability, audio/toggles/preferences and pause are
disconnected from Alpha. Their implementations and assets remain available.
No additional levels, networking, leaderboards or persistent saves were added.

## Actual verification

Installed engine: `4.7.2.stable.official.ed1daf0bf`.

- Original baseline tests: zero failures.
- Alpha tests: zero failures, including 10 fresh scene starts and 20 restarts
  alternating victory/loss and Enter/R. Eight distinct spawn choices appeared
  in the latest run; all eight eligible locations were tested individually.
- All eight starts checked for building/boundary clearance, more than four grid
  units from both destinations and 0.4 units of initial cardinal clearance.
- Test-only BFS found routes from every spawn to bank and bank to hideout.
  These routes were traversed using production swept movement, checking actual
  clearance and arrival. This covers every eligible position, not only samples.
- Synthetic physical input verified WASD/arrows and held Shift speed. Sweeps
  verified every building face and boundary containment.
- E-only collection/delivery, no delivery without possession, no proximity-only
  collection/delivery, repeated pickup protection, elapsed-time countdown,
   frozen victory, timeout and rejected post-timeout delivery passed.
   Targeted follow-up checks cover all four extraction labels and reject pickup
   at the old eastern bank position. Every spawn's bank-to-hideout route is tested.
- Checks found no active police, bullets, audio children, checkpoint, pause or
  life changes in the Alpha session.
- Preserved full-game suite after scene separation: zero failures.
- Headless main-scene startup completed without critical errors.
- November 16 controls update: all 12 combinations of Title/Won/Lost and
  Enter/Space/R/left-click passed through viewport input dispatch. Each resets
  session state and selects a valid spawn. Releases, echo, right-click and E
  do not start/restart these screens. Active-play Enter/Space/click do not reset;
  active-play R still does. The complete Alpha suite reports zero failures.
- Title/Won/Lost control instructions were rendered and visually inspected.
- Graphical OpenGL execution generated four Alpha captures. Start, victory and
  loss captures were inspected; these are scripted captures, not human play.

**Known Technical Issue:** The earlier prototype's test suite reports an ObjectDB cleanup warning during shutdown. No corresponding warning was reported during the Alpha test suite.

Run from the workspace, replacing `godot` with your executable:

```text
godot --headless --path DiamondHeist --script res://alpha_tests.gd
godot --headless --path DiamondHeist --script res://tests.gd
godot --headless --path DiamondHeist --quit-after 5
godot --path DiamondHeist --script res://alpha_preview.gd
```

## Manual checks

1. F5: confirm Title, three lives, Not Acquired, 02:30, Inactive. Verify Enter,
   Space, R and left-click anywhere each start from Title (relaunch between
   checks) and restart from Won/Lost. Confirm each resets the session.
2. Move with WASD and arrows, compare held Shift speed, and push against
   building corners and map edges to assess visual alignment and game feel.
3. Reach BANK at the northern tip. Confirm visible diamond and E prompt. Wait
   without E: timer must stay 02:30. Press E: diamond disappears and timer runs.
4. Travel to southern HIDEOUT. Arrival alone must not win. E must show HEIST
   COMPLETE and freeze the remaining countdown with extraction Complete.
5. Restart with Enter/R at least ten times. Check valid street starts and reset
   HUD, diamond, timer and prompts. Repeated positions are allowed.
6. Collect the diamond on another attempt and wait 150 seconds. Confirm TIME
   EXPIRED, 00:00, extraction Failed, no later delivery, and a working restart.
7. Confirm no police, lasers, sound, pause, sanctuary activation or damage.

## Limits and later work

A complete human playthrough, human game feel and Windows double-click launch
remain unverified. Placeholder art is preliminary. Spawn route lengths have
not been formally balanced; all starts are separated from the zones and have
verified routes through the small fixed map. Balance approaches with testers.

After Alpha acceptance, reintroduce deferred systems individually, investigate
full-game shutdown leaks, improve destination art/feedback, and keep both test
suites. Shared art/collision can later be extracted deliberately from the
monolithic full-game script; inheritance currently avoids a broad rewrite.
