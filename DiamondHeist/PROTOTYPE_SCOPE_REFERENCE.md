# Diamond Heist — Midnight Run: synchronized scope

> **Historical reference.** This November 5, 2026 document describes the
> earlier prototype baseline. Its armed pursuit, laser and pause provisions
> do not define the active Functional Demonstration or future Beta and release
> requirements. See the [technical README](README.md) for the current build.
> The original text follows, including its original dates and terminology.

Baseline: November 5, 2026. This repository copy reconciles the supplied scope
with the accepted single-level implementation and officer/perimeter repair.
External course submission documents have not been edited.

## 1. Project goal and constraints

Deliver a stable, offline, single-player isometric action-and-escape game in
Godot 4. The thief steals a diamond at the bank and delivers it to the hideout
while avoiding three armed police officers and timed security lasers.
Movement, route planning, sprinting, readable warnings and the sanctuary
checkpoint form the required gameplay experience.

The required submission contains **one level and no player-name field**.
Additional levels and name entry are optional enhancements, not commitments.
The supplied planning constraints are a two-person team and 82.8 net person-hours.
The AI verification milestone is November 20, 2026; the presentation deadline
is December 11, 2026. Completion of this repair does not establish that the
entire course project is ready for acceptance.

## 2. Learning and quality objectives

- Maintain Godot gameplay, input, interaction and state-flow systems.
- Implement three distinct police instances using **AStarGrid2D**, with aiming
  warnings, obstacle-aware pursuit and alert escalation. NavigationAgent2D and
  a navigation mesh are not part of this architecture.
- Track tasks, actual hours, changes and validation evidence using the team's
  version-control and project-board workflow.
- Verify every case in the finite acceptance matrix below, and perform human
  playtesting before final export. Do not claim coverage of every possible
  continuous position, input sequence or map route.

## 3. Required gameplay and assets

### 3.1 Environment and entities

| Item | Required quantity and behavior |
|---|---|
| City | One fixed 22 × 22 isometric grid with 21 solid building obstacles |
| Thief | One player; WASD/arrows; walk 2.8 units/s, Shift sprint 3.7 units/s |
| Diamond | One objective, carried after theft and retained on nonfatal damage |
| Police | Three; spawns (20, 2), (2, 20), (20, 10) |
| Bank | One, at (1.7, 1.7); E within 1.5 units steals the diamond |
| Hideout | One, at (20, 20); E within 1.5 units delivers the diamond |
| Sanctuary | One, centered at (11, 11), protective radius 1.8 units |
| Lasers | Four fixed segments with independently offset cycles |

Movement sweeps against buildings expanded by 0.23 units, leaves 0.001 units
of separation at collision, and slides along unobstructed axes. Actor centers
remain within 0.4–21.6 on both map axes. The thief's elevated artwork can extend
beyond its ground position; collision is evaluated in ground coordinates.

### 3.2 Objectives, lives, timer and checkpoint

Begin with three lives. Theft starts the 150-second escape countdown and
activates pursuit and laser damage. Win by delivering the diamond while alive
and before time expires. Lose when lives reach zero or the countdown expires.
Police contact, bullets and active lasers each remove one life. Nonfatal damage
clears bullets, retains the diamond, returns the thief to the start or activated
sanctuary checkpoint, and grants 3.0 seconds of temporary immunity.

Entering sanctuary activates an in-run respawn checkpoint, prevents damage and
blocks bullets. It does not restore time or lives and does not persist a save
to disk. The countdown and alarm continue while sheltering there. Police remain
outside their 2.15-unit exclusion radius and do not aim or fire at a sheltered
player. Their grid routes prefer going around that exclusion area.

### 3.3 Police and hazards

Normal police speeds are 2.65, 2.77 and 2.89 units/s. After 45 seconds of active
alarm simulation time, each gains **0.30 units/s**. Initial firing cooldowns are
1.0, 1.5 and 2.0 seconds; subsequent cooldowns change from 2.0 to **1.45 seconds**
on high alert. These are cooldowns, not the complete shot-to-shot intervals:
each shot also requires its aiming warning and a clear line of fire.

Officers lock a target position for a 0.55-second gold aim-line warning before
firing. Bullets travel at 9 units/s, last up to 1.8 seconds and are stopped by
buildings, map boundaries or sanctuary. Locked aim permits dodging. Police
contact within 0.65 units and bullets within 0.46 units cause damage when the
player is vulnerable. Officers with invalid or disconnected navigation queries
hold position and retry on the next update.

The four laser segments are (6,2)–(6,6), (2,6)–(6,6), (18,14)–(18,18) and
(14,18)–(18,18). Each uses a 5.0-second cycle: gray/off for 2.0 seconds,
gold/warning for 0.8 seconds, and red/active for 2.2 seconds. The gates have
1.1-second phase offsets, producing one or two active gates after theft.
They do not relocate. Entering within 0.3 units of an active segment causes
damage, subject to sanctuary and immunity protection.

### 3.4 UI and game states

Five states are required: title, playing, paused, won and lost. The four
non-playing states use overlays; gameplay simulation stops outside playing.
Title and end screens support Enter, Space or the shared clickable button to
start/replay. P/Escape pauses/resumes, the pause button resumes, R restarts,
and E performs bank/hideout interactions while playing.

The HUD displays lives, escape time, diamond status, objective hints,
normal/high-alert status, M/N/V audio indicators and control legends.
Context messages cover theft, sanctuary/checkpoint, damage and delivery.
Victory shows remaining lives/time; loss shows its cause. World feedback
includes location labels, diamond/ALARM graphics, sanctuary rings, the player
marker, immunity flashing, police aiming lines, muzzle flashes and bullet trails.
The canvas is 1200 × 840 with a 1000 × 700 window override and canvas scaling.
UI and world art are drawn procedurally; these are not separate UI scene nodes.
Buildings, the thief and police share a per-frame draw list sorted by screen Y
at ground level: building footprint centers and actor feet. Equal depths use a
fixed ordering with buildings before actors, keeping front-wall actors visible.

### 3.5 Audio

Seven generated effects—step, siren, diamond, safe, hit, win and gunshot—share
eight pooled AudioStreamPlayers. Two additional players run the synchronized
theme and pursuit stems: 16-second, 120 BPM, mono 16-bit/22,050 Hz WAV loops.
Music intensifies outside sanctuary during pursuit, increases on high alert,
softens in sanctuary/end screens, and pauses with the game.

M toggles master mute, N toggles music, and V toggles effects. Music defaults
off and effects on. Individual choices survive a restart within the session;
master unmute respects them. There are no separate countdown, laser, menu-click
or loss sounds; the current scope does not require these additional effects.

## 4. Exclusions and optional enhancements

Required scope excludes multiplayer, networking, additional required levels,
player-name entry, persistent saves, player weapons, upgrades, a stealth
detection system, controller/touch input, and commercial/post-course support.
Optional work includes extra layouts, name entry, additional AI behaviors,
difficulty choices, visuals, audio variations and accessibility improvements.
Optional features require remaining capacity and team agreement.

## 5. Change management

Evaluate each change for effort, test cost, gameplay impact, stability, available
hours and milestone risk. Both team members must agree on significant changes;
seek instructor/sponsor approval where the course requires it. Protect the
heist loop and final export before adding optional content. Record the decision,
implementation and evidence; update all submitted scope copies consistently.

## 6. Acceptance matrix

| ID | Defined coverage | Evidence |
|---|---|---|
| AI-1 | Three clear, distinct spawns and matching combat arrays across three resets | Automated |
| AI-2 | Each officer travels from its actual spawn to bank, (18,6), and hideout without building penetration | Automated, nine routes |
| AI-3 | Invalid source/target, disconnected route, and recovery when a route is restored | Automated |
| AI-4 | Every officer: normal/high-alert speed, full telegraph, discharge, dodge, hit, building obstruction and sanctuary cancellation | Automated |
| COL-1 | Four edges/four corners; walk/sprint; straight/diagonal; repeated and large movement | Automated |
| COL-2 | All 21 buildings, four faces each: swept collision, sliding and retreat; diagonal corner entry | Automated |
| COL-3 | Full perimeter circuit through physical Shift + movement input and the gameplay update | Automated |
| FLOW-1 | Theft, checkpoint, immunity, delivery, timeout, fatal damage, title, pause/resume and restart | Automated |
| AUDIO-1 | Seven valid effects, eight effect players, looping stems, state mixes and M/N/V behavior | Automated |
| VIS-1 | Three visible startup officers, movement after theft, four perimeter-corner captures | Rendered audit and image review |
| PLAY-1 | Human assessment of wall sliding, visibility, responsiveness, chase balance and sound on the target machine | Human playtest before submission |

The original suite also covers the start→bank→sanctuary→hideout route chain,
laser warning/damage, and bullet obstruction. It does not exhaustively sample
every laser phase boundary or every input/mouse/window configuration.

## 7. Remaining audit findings (separate from these repairs)

- Countdown, immunity and alarm use a delta capped at 0.05; sustained rendering
  below 20 FPS can lengthen their wall-clock durations. This repair retains
  current timing and balance; decide separately whether to change the timebase.
- Pausing suspends music and gameplay, but does not explicitly pause effects
  already playing. Full audio suspension is a separate behavior decision.
- Headless verification can emit a root-certificate-store error and a shutdown
  ObjectDB leak warning. Track these separately from failed assertions.
- The scene has unexplained trailing text tolerated by the tested engine.
  Clean it up separately; it was not the missing-officer cause.
- The supplied Windows launcher depends on an external engine location and is
  not a portable final export. Validate the launch/export package on the target
  computer before the December 11 presentation.
- Rendered review found the thief's elevated sprite overlaps the BANK label at
  the extreme top corner. Ground collision remains inside the map; consider a
  cosmetic label/marker adjustment separately.
- The external course documents still need this baseline applied, including
  the corrected section numbering, one-level commitment, exact hazard values,
  AStarGrid2D terminology and finite test coverage language.

Technical reference for the sanctuary route weights:
[Godot AStarGrid2D](https://docs.godotengine.org/en/latest/classes/class_astargrid2d.html).

Repair verification evidence: [verification/RESULTS.md](verification/RESULTS.md).
