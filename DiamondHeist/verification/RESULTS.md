# Officer and perimeter repair — verification results

Date: November 5, 2026. Engine: Godot 4.7.2 stable, Windows.

## Automated result

**226 passing assertions, zero failures, native Godot exit code 0.**
Full output: [headless.log](headless.log).
The initial expanded regression suite reproduced 33 failures before repair.
The final suite includes additional physical-key movement coverage.

Verified:

- Three valid, distinct officer spawns across repeated restarts, with synchronized
  cooldown, aim and muzzle-flash arrays.
- Nine pursuit routes: each actual officer spawn to bank, (18,6), and hideout.
  This includes the sanctuary-crossing route that previously stalled officer two.
- Invalid/solid navigation endpoints and disconnected routes hold position;
  route restoration permits pursuit to resume.
- All officers' exact normal/high-alert speeds and cooldowns, 0.55-second aiming,
  delayed discharge, dodge behavior, damage, building obstruction and sanctuary.
- All four perimeter edges and corners, straight/diagonal movement, walking,
  sprinting, repeated outward input and large synthetic movement vectors.
- All four faces of each of 21 buildings: swept stopping, sliding and retreat,
  plus diagonal corner entry and a complete perimeter circuit.
- Physical Shift + movement events through the actual game update complete each
  perimeter leg and preserve the expected walking/sprinting speeds.
- Existing objective, checkpoint, immunity, laser, bullet and soundtrack tests;
  added title/start, pause/resume, terminal-state, replay and M/N/V input checks.

The final headless run reports a root-certificate-store error and 16 shutdown
ObjectDB leaks involving AudioStreamWAV/AudioStreamPlaybackWAV resources. These
diagnostics existed before the repair and remain separate follow-up work; zero
test failures does not mean all engine diagnostics are resolved.

## Rendered inspection

**Six images generated and inspected; graphical audit exit code 0.**
The render log contains no reported errors or warnings: [render.log](render.log).
The graphics device was Intel Arc A530M using OpenGL Compatibility.

| Capture | Observation |
|---|---|
| [Spawn positions](spawns.png) | Three blue officers visible; third officer is on the street at (20,10). |
| [Pursuit](pursuit.png) | Officers have left their spawn positions after two simulated seconds; the capture script asserts movement for each officer. |
| [Right corner](perimeter_1.png) | Thief reaches (21.6,0.4), remains on the ground perimeter. |
| [Bottom corner](perimeter_2.png) | Thief reaches (21.6,21.6), remains inside the map. |
| [Left corner](perimeter_3.png) | Thief reaches (0.4,21.6), remains on the ground perimeter. |
| [Top corner](perimeter_4.png) | Thief reaches (0.4,0.4); elevated sprite overlaps the BANK label, a cosmetic issue rather than ground collision escape. |

The graphical audit mutes audio and grants temporary protection for its pursuit
capture to isolate movement. Combat and audio logic are tested separately in
the headless suite. Screenshots demonstrate rendered states, not sound quality.

This is automated input simulation plus image inspection, **not a human hands-on
playtest**. Human assessment of controls, sound, sliding feel and chase balance on
the target computer remains required before the course submission.

## Reproduction

From the workspace root, substitute the installed Godot executable path:

```text
Godot_v4.7.2-stable_win64_console.exe --verbose --headless --path DiamondHeist --script res://tests.gd
Godot_v4.7.2-stable_win64_console.exe --path DiamondHeist --script res://preview.gd -- --audit
```

The second command requires a graphical renderer and overwrites only the six
named audit screenshots in this directory. The original preview.png is preserved.
The local synchronized scope and acceptance matrix are in
[SCOPE_STATEMENT.md, now the prototype scope reference](../PROTOTYPE_SCOPE_REFERENCE.md); external course documents are unchanged.

## Building depth-sorting repair

The unified world draw list now sorts by projected ground screen Y, using each
building's footprint center instead of its bottommost corner and each actor's
feet. Equal depths use fixed insertion order, with buildings before actors.
Roof height and actor bobbing do not change depth ordering.

The graphical fixture places the thief and all three officers just outside both
front faces of the building at (7,7), then moves them to its rear faces.

- [Before: front faces](depth_before_front.png): building covers the adjacent
  thief and part of a police officer.
- [After: front faces](depth_after_front.png): actors render above the building
  faces at their ground positions.
- [After: rear faces](depth_after_back.png): normal occlusion behind the building
  is preserved.

Both graphical runs exited with code 0. The existing headless suite passed all
226 assertions again; output is in [depth-tests.log](depth-tests.log), with the
same certificate-store and audio shutdown diagnostics noted above.

Reproduce these captures with:

```text
Godot_v4.7.2-stable_win64_console.exe --path DiamondHeist --script res://preview.gd -- --depth-audit
```
