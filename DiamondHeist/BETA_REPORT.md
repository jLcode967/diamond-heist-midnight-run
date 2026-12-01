# Diamond Heist - Midnight Run Beta verification

DJGames (Jiahui Liu and Dev Pawar), COMP-214. Godot 4.7.2 on Windows PC.
Planned demonstration December 1, 2026 and final delivery December 11, 2026.

## Baseline and source review

Local `beta-development` branches from verified `main` at `170c2af`.
The three milestone tags and original prototype entry point remain intact.
The local Scope Statement, Design Document, Requirements Management Plan,
Issue Log, and Pause Change Request were inspected read-only. The available
Issue Log contained generic/example entries and did not substantiate the
November 27 chase issue. The issue descriptions and bank correction in the
Beta brief govern this work. The local scope text still names initial spawn
as the fallback, so the explicit bank correction should be reconciled in the
managed Scope Statement. The historical prototype file is useful for
technical reuse. Its armed police, warning phase, and pause are excluded here.

At the first Beta pass, the two IDE attachment paths were unavailable. The
BETA-01 follow-up supplied the team proposal directly and authorized pursuit
implementation. Confirmed sponsor approval for pause remains unavailable. The Change Request shows the proposed
options and approval fields, but no approval was verified. No extra research,
sponsor sign-off, acceptance result, or development hours were inferred.

## Requirement traceability

| Requirement | Result | Implementation and evidence |
| --- | --- | --- |
| BETA-01 | Accepted by user for Beta demonstration | The user manually evaluated the pursuit at `9a7dfe6` and considers it acceptable for Beta. Pursuit architecture, tuning and speeds are preserved. Sponsor acceptance is a separate milestone decision. |
| BETA-02 | Implemented | Police and lasers share damage handling. Before activation, recovery is at the northern bank. After activation, recovery is at sanctuary. Nonfatal hits retain the objective and time and give three seconds of protection. Final-life loss does not respawn. |
| BETA-03 | Implemented | Retained the four fixed prototype segments as two barriers, for placement only. Extraction uses two equal 2.5-second phases and offsets of 0, 1.25, 2.5 and 3.75 seconds. Dashed is safe, solid red damages. Swept contact follows the collision-limited X/Y movement, and police ignore the barriers. Timeout wins priority on the expiry frame. A perimeter bypass was exercised in both complementary phase configurations. |
| BETA-04 | Implemented with continuous alarm | Seven effects include a looping pursuit alarm throughout extraction. Rejected hits and repeated interaction do not replay event cues. See the alarm verification below. |
| BETA-05 | Implemented | Existing 16-second WAV stems loop and fade by chase, sanctuary, and outcome state. Beta uses its bounded audio component and existing WAV assets. The prototype soundtrack and composition script were inspected and retained for reference. |
| BETA-06 | Implemented | M/N/V and HUD show master mute and individual preferences. Master unmute restores preferences, and restart preserves them in memory. No newer default was found in the reviewed scope, so existing documented music-off and effects-on defaults were retained. |
| BETA-07 | Deferred | Sponsor approval for the Pause Change Request was not verified. P/Esc remain inactive. |

### Pursuit design comparison

The team observed similar routes and repetitive single-file pursuit during the
Functional Demonstration. The user's proposal varied navigation targets with
position, velocity and direction to create interception and side approaches.
The prior code supplied every officer with the same target and recalculated the
same kind of shortest-path query each frame, so routes tended to merge where
streets converged. Sanctuary was the only pre-existing target split.

The follow-up supplied the design directly. The comparison here is AI-assisted
reasoning about the team's options. Weighted routing can discourage shared
streets, but can add detours without distinct objectives. Separation treats
local crowding and can fight grid navigation near walls. Cooperative planning
can coordinate passage timing, but requires reservations and timing logic.
Role-specific targets fit the existing three officers and grid at lower
implementation and regression cost. No extra path weights, steering, or
reservations were added.

### Original BETA-01 implementation and tuning (0cd0544)

- **Direct:** track the current position. **Interceptor:** lead by 1.1 seconds
  of actual, collision-limited displacement velocity. **Flanker:** try a
  2.5-cell lateral target and 0.5-cell forward offset. Prefer an early branch,
  retain the chosen side while valid, and limit the detour to five extra
  waypoints when there is a direct path.
- Cache paths for 0.35 seconds of pursuit updates. A start, stop, or heading
  change (dot product below 0.6) can replan after a 0.12-second minimum.
  Ignore velocity below 0.1 units per second. Sanctuary transitions replan
  immediately. A nonfatal respawn clears velocity and routes before replanning.
- The police grid uses the same city geometry and AStarGrid2D with solid
  expanded building cells and a 0.36-unit planning margin around the 2.15-unit
  sanctuary exclusion. Movement still uses the shared swept collision code.
  Both resolved movement legs are checked against the sanctuary radius.
- Invalid predictive targets fall back to the reachable player approach.
  Occupying the exclusion area directs officers to exterior guard targets
  3.2 units from the center. Officers hold safely if no route exists.
  Speeds remain 2.65, 2.77 and 2.89 units/second. Shared narrow streets remain
  possible. No guaranteed surrounding behavior is claimed.

## Commits and files

- `8e6d9f9` changes the damage fallback in `alpha.gd` and updates the
  checkpoint assertions in `functional_tests.gd`.
- `92a22bc` adds the laser cycle, render and swept contacts in `alpha.gd`
  and the dedicated `beta_tests.gd` suite.
- `be92031` extends `functional_audio.gd`, connects cues and M/N/V in
  `alpha.gd`, and adjusts superseded audio assertions in the Alpha and
  Functional suites. Unarmed pursuit and outcome tests remain in place.
- The initial Beta verification commit (`1989ddf`) adds integrated evidence and `beta_preview.gd`,
  validates a perimeter gate bypass, and updates the two READMEs, prompt log,
  and status record. The original scenes, artwork, tracks, prototype scripts,
  and historical reports are preserved.
- `0cd0544` implements BETA-01 in `pursuit.gd` and wires it into `alpha.gd`.
  It updates the disconnected-route fixture to use the police grid and adds
  targeted coverage to `beta_tests.gd`.
- The pursuit verification commit adds `pursuit_probe.gd` and fresh logs and
  captures under `verification/beta/pursuit/`. Initial artifacts remain intact.

## Initial Beta automated and visual verification

Runs completed with exit code 0. All gameplay assertion failure counts were
zero. Full output is in [verification/beta](verification/beta/).

| Run | Checks | Result |
| --- | ---: | --- |
| [Baseline Alpha](verification/beta/baseline-alpha.log) | 132 | 0 failures |
| [Baseline Functional](verification/beta/baseline-functional.log) | 123 | 0 failures |
| [Editor import](verification/beta/editor-import.log) and [startup](verification/beta/startup.log) | | Exit 0 each |
| [Integrated Alpha](verification/beta/alpha.log) | 132 | 0 failures |
| [Integrated Functional](verification/beta/functional.log) | 127 | 0 failures |
| [Beta](verification/beta/beta.log) | 56 | 0 failures |
| [Separate prototype](verification/beta/prototype.log) | 226 | 0 failures |
| [Scripted renderer](verification/beta/render.log) | 9 captures | Exit 0, all nine inspected |

The screenshots show [Title](verification/beta/screens/title.png),
[inactive dashed gates](verification/beta/screens/playing-inactive.png),
[pursuit and mixed gate phases](verification/beta/screens/pursuit-mixed-phases.png),
[bank recovery](verification/beta/screens/bank-respawn.png),
[checkpoint activation](verification/beta/screens/checkpoint.png),
[sanctuary recovery](verification/beta/screens/sanctuary-respawn.png),
[victory](verification/beta/screens/won.png),
[laser defeat](verification/beta/screens/lost-laser.png) and
[timeout defeat](verification/beta/screens/lost-timeout.png). Scripted
fixtures reposition the player directly and mute effects. The HUD therefore
shows effects off in captures. Existing pursuit is illustrated, not a
before/after role comparison.

### Runtime diagnostics

The ObjectDB shutdown warning predates Beta. In the recorded runs the
baseline Alpha logged 6 objects, integrated Alpha 14, Functional 45,
Beta 55, and the prototype 16. The separate
[verbose Beta run](verification/beta/beta-audio-diagnostic.log) passed all
56 assertions and identified 42 retained WAV stream/playback objects.
Counts varied across runs. A short mixer-drain delay did not consistently
clear the warning and was removed. The warning remains visible. The test
suite checks that session restarts reuse the same eight playback nodes.
No certificate-store diagnostic occurred in the listed runs. Earlier
historical logs remain intact.

## Original BETA-01 verification (48c5774)

| Run | Assertions or checks | Failures | Exit code | Shutdown warning |
| --- | ---: | ---: | ---: | --- |
| [Alpha](verification/beta/pursuit/alpha.log) | 132 | 0 | 0 | 14 ObjectDB instances |
| [Functional](verification/beta/pursuit/functional.log) | 127 | 0 | 0 | 6 ObjectDB instances |
| [Beta](verification/beta/pursuit/beta.log) | 76 | 0 | 0 | 38 ObjectDB instances |
| [Prototype](verification/beta/pursuit/prototype.log) | 226 | 0 | 0 | 16 ObjectDB instances |

[Editor import](verification/beta/pursuit/editor-import.log),
[startup](verification/beta/pursuit/startup.log), and the
[route renderer](verification/beta/pursuit/render.log) exited 0.
No certificate-store diagnostic appeared. The existing intermittent ObjectDB
shutdown diagnostic remains separate from assertion failures. The new Beta
checks cover role assignment, acquisition activation, physical displacement,
lead and flank targets, early reversal, blocked/out-of-bounds predictions,
shared narrow routes, sanctuary exclusion, and both respawn paths.

The same three-second input sequence was run at [baseline 1989ddf](verification/beta/pursuit/before-1989ddf.log)
and [after BETA-01](verification/beta/pursuit/after.log). Three officers start
in the same corridor. After one second their lateral spread is **0.0085 vs
0.6131 grid units**. Both builds diverge later near sanctuary. This controlled
sample uses invulnerability and cannot establish escape difficulty or a
universal improvement. Route overlays were inspected after
[one second](verification/beta/pursuit/routes-060.png),
[two seconds](verification/beta/pursuit/routes-120.png), and
[the reversal](verification/beta/pursuit/routes-180.png). These overlays only
appear in the scripted probe.

```text
godot --path DiamondHeist --headless --script res://pursuit_probe.gd
godot --path DiamondHeist --script res://pursuit_probe.gd -- res://verification/beta/pursuit
```

## Coordinated triangular pursuit refinement

The user reported that prior officers sometimes separated but often stayed
far away or converged, and the thief escaped easily. These observations are
from their playtesting of the prior build. The refinement closes distance
first, then uses flexible triangular approaches and compression.

- Officers keep their base speeds and close along direct AStarGrid2D routes
  while distant. On clear rows or columns, they follow the lane without
  drifting to cell centers.
- Coordination starts when at least two officers have routes of 6.5 units or
  less. The exit threshold is 7.25 units. The three sectors are 120 degrees
  apart, with alternatives at plus or minus 30 degrees when obstructed.
  Moving orientation follows actual heading with a 36-degree cap per plan,
  and the center uses a 0.9-second lead capped at 35% of radius. Stationary
  orientation is seeded from interceptor position.
- Six permutations are scored for route cost, modest role preferences,
  short-prefix overlap, and assignment stability. Each slot must lead into
  pursuit and add at most two units over direct closing. An unavailable slot
  leaves the direct route intact.
- Radius compresses from 2.6 to 1.5 units over 1.6 seconds. Officers reaching
  a post or within 1.6 route units press toward the thief. The post route
  includes onward pursuit, so it does not stop at an old interception point.
  Plans refresh at 0.35 seconds, with a 0.12-second minimum for early heading
  refresh. Sanctuary transitions refresh immediately, and respawn clears
  assignments and velocity.

### Measured comparison

The same three fixtures were run at [48c5774](verification/beta/coordination/before-48c5774.log)
and [after refinement](verification/beta/coordination/after.log). Distances
are grid units. The comparison grants immunity to prevent contact resets.

| Scenario | Measurement | Prior | Refined |
| --- | --- | ---: | ---: |
| Far moving corridor | Mean gap at 3 s | 8.278 | 8.090 |
| Far moving corridor | Nearest gap at 3 s | 6.918 | 6.730 |
| Close intersection | Mean gap at 1 s | 1.322 | 1.073 |
| Close intersection | Minimum bearing gap at 1 s | 90.1 degrees | 90.0 degrees |
| Constrained edge street | Mean gap at 3 s | 4.358 | 4.325 |
| Constrained edge street | Nearest gap at 3 s | 3.349 | 3.363 |
| Constrained edge street | Minimum bearing gap at 3 s | 0.3 degrees | 1.4 degrees |

The distant mean gap still grows because two officers are slower than the
walking thief. Shared narrow streets remain mostly convergent. A separate
three-street fixture verifies reachable assignments precisely 120 degrees
apart. Inspected [initial slots](verification/beta/coordination/approach-001.png),
[transition to pressure](verification/beta/coordination/approach-031.png), and
[continued closing](verification/beta/coordination/approach-076.png).
The colored overlays are probe-only.

```text
godot --path DiamondHeist --headless --script res://coordination_probe.gd
godot --path DiamondHeist --script res://coordination_probe.gd -- res://verification/local-coordination
```

Create the fresh capture directory before running the graphical command.
A separate sprint fixture used actual movement inputs, standard vulnerability,
live police and lasers. It delivered at the hideout with **two lives and
136.22 seconds left**. This establishes a viable route in that fixture.

### Integrated verification of the refinement

| Suite | Passing checks | Failures | Exit code | Shutdown warning |
| --- | ---: | ---: | ---: | --- |
| [Alpha](verification/beta/coordination/alpha.log) | 132 | 0 | 0 | 14 ObjectDB instances |
| [Functional](verification/beta/coordination/functional.log) | 127 | 0 | 0 | 56 ObjectDB instances |
| [Beta](verification/beta/coordination/beta.log) | 82 | 0 | 0 | None in this run |
| [Prototype](verification/beta/coordination/prototype.log) | 226 | 0 | 0 | 16 ObjectDB instances |

[Editor import](verification/beta/coordination/editor-import.log),
[startup](verification/beta/coordination/startup.log), and
[renderer](verification/beta/coordination/render.log) exited 0. No certificate
store warning appeared. Prior evidence and intermittent shutdown diagnostics
remain recorded. The refinement commit changes `pursuit.gd` and
`beta_tests.gd` plus current documentation, the probe and verification evidence.
Completed Beta mechanics and the deferred pause state remain intact.

## Pursuit effectiveness follow-up

The user reported that the prior implementation still gave easy escapes,
single-file chases, and repeatable building loops. The prior planner sent all
distant officers toward the same position. Nearby assignments limited detours,
but did not compare officer and thief arrival times. Fixed role preferences
could also give a nearby officer an approach assignment while another officer
had farther to travel. The shipped officer speeds (2.65, 2.77, 2.89 units/s)
leave only the fastest officer quicker than walking (2.8). Sprinting (3.7)
outruns all three on a clean straight.

### Decisions and tuning

- Select direct pressure by AStarGrid2D route ETA. Hand off only when a
  different officer gains more than 0.30 seconds, or the current route is
  unavailable. While the thief moves, keep that officer on direct pressure.
- Predict through collision-limited movement at 0.15-second steps, up to
  2.4 seconds. Consider cells with three or more available exits. Keep at
  most seven candidates; up to three can come from recent route history.
  A matching return to a cell after at least two seconds, with five distinct
  visited cells and a compatible heading, can suggest a later turn. The
  trail expires after ten seconds and clears at sanctuary transitions and
  respawn. This is a route recurrence heuristic, not a building-loop classifier.
- Assign at most one cutoff, to an officer other than direct pressure.
  Require a reachable target at least 1.25 units ahead in travel distance
  from the thief's current position. Reject late arrivals using route length
  and current officer speed, with a conservative 0.35-unit contact allowance.
  Each accepted plan includes a route toward the thief, so the officer does
  not wait at its old post. Keep a small preference for a nearby previously
  accepted cutoff unless the heading changes.
- Prefer low overlap across the first four route units without blocking
  shared lanes. Keep triangular slots as fallback under the existing
  two-unit detour cap. The 0.35-second regular replan and 0.12-second
  minimum for early heading updates remain in use.

### Matched scenarios and speed trial

The same final [probe](effectiveness_probe.gd) ran on an isolated archive of
[3aa8e16](verification/beta/effectiveness/before-3aa8e16.log) and the
[refined planner](verification/beta/effectiveness/after.log). Both use the
shipped speed roster. Overlap is the mean pairwise Jaccard fraction of
sampled route cells over the next four units, averaged every six ticks.
Distances use grid units. A mean distance on a hit fixture covers only
the observed period, and final distance can jump after respawn. Protected
fixtures hold immunity for comparison. Their cutoff counts are accepted
plans, not damage events.

| Fixture | Comparison |
| --- | --- |
| Three protected building laps, sprint | Mean nearest gap 2.511 to 2.315. Overlap 0.432 to 0.340. Eight accepted cutoff plans, three from prior laps. |
| Vulnerable loop walk / sprint | One contact in each run on both versions. First contact was unchanged at 2.27 s walking and 1.95 s sprinting. |
| Protected turns and reversals | Mean nearest gap 1.429 to 1.270. Overlap 0.643 to 0.363. Twelve cutoff plans, seven from recurring routes. |
| Side-street junction | Both record one hit. First contact 1.28 to 1.40 s. Overlap 0.045 to 0.036. The refined trace found four timely cutoff plans. |
| Narrow edge street, sprint | Mean nearest gap 4.400 to 4.012. Overlap rose from 0.282 to 0.395. Neither hit. |
| Long straight, walk | Mean nearest gap stayed at 6.861, overlap at 0.494, and there were no hits. |
| Sanctuary entry and exit | Both finished with three lives and the same 1.023-unit nearest gap. Every sampled officer stayed clear of buildings and sanctuary. |
| Vulnerable bank-to-hideout sprint | Both versions won with two lives and 136.22 seconds left. |

The [probe-only 3.20 / 3.30 / 3.40 trial](verification/beta/effectiveness/speed-trial.log)
closed the straight gap sooner (mean 6.070 vs 6.861) and tightened the
protected loop (1.741 vs 2.315). The junction hit occurred at 1.32 vs
1.40 seconds, but contact in the vulnerable reversal fixture came later
(1.83 vs 1.33 seconds). The fast roster still won the scripted escape with
two lives, and reduced its mean nearest gap from 5.635 to 4.388. That is
evidence of additional pressure in selected fixtures, not a balance verdict.
Retain 2.65 / 2.77 / 2.89 until the team can compare human walks, sprints,
repeated runs and varied routes. No timed speed changes are active.

The refinement improves pressure in some loops. It does not consistently
produce earlier hits, solve route convergence on narrow streets, or make
the tested perimeter escape meaningfully harder. Two inspected debug
captures show the estimated [junction cutoff](verification/beta/effectiveness/junction-cutoff.png)
and [prior-route cutoff](verification/beta/effectiveness/loop-repeat-protected.png).
Their overlays are not part of gameplay.

### Regression and evidence

| Suite | Passing checks | Failures | Exit | ObjectDB warning |
| --- | ---: | ---: | ---: | --- |
| [Alpha](verification/beta/effectiveness/alpha.log) | 132 | 0 | 0 | None observed |
| [Functional](verification/beta/effectiveness/functional.log) | 127 | 0 | 0 | 6 instances |
| [Beta](verification/beta/effectiveness/beta.log) | 89 | 0 | 0 | 45 instances |
| [Prototype](verification/beta/effectiveness/prototype.log) | 226 | 0 | 0 | 16 instances |

[Editor import](verification/beta/effectiveness/editor-import.log),
[startup](verification/beta/effectiveness/startup.log), and
[rendering](verification/beta/effectiveness/render.log) also exited 0. The
intermittent ObjectDB diagnostics remain separate from assertions. No
certificate-store diagnostic occurred in these recorded runs.
Existing laser, audio, recovery, screen-state, and sanctuary checks passed.
The separate effectiveness commit changes `pursuit.gd`, adds targeted
`beta_tests.gd` cases, the probe, new evidence, and documentation.

## Persistent anti-tail-chasing refinement · November 30, 2026

The immediate baseline was `2b614a8` on `beta-development`. It rebuilt all
three routes as direct pursuit before selecting at most one cutoff. Heading
changes cleared its continuity preference. A 2.4-second forecast stopped at
walls, the ten-second trail could not cover a perimeter lap, and the two-unit
triangle detour limit ruled out many interior approaches.

The refinement tracks sustained shared paths or three officers trailing in
one lane. On perimeter streets, confirmed repeat routes, or after one second
of convergence, the planner evaluates separate reachable posts for the two
supporting officers while assigning direct pressure by route ETA. It tests
interior paths to downstream edge intersections, including a possible corner
turn. A 34-second trail covers the tested full perimeter laps. The repeat and
perimeter forecasts look up to 7.2 seconds ahead. The straight prediction keeps
its shorter horizon.

Arrival at the crossing replaces the two-unit detour cap in this planner.
Candidates may arrive up to 0.25 seconds late or 2.6 seconds early. The planner
penalizes overlapping routes and reserves spatially distinct targets. It
preserves the remaining route across replans, gives short forecast changes
up to 0.8 seconds of grace, and releases posts on reversal, approach by the
thief, loss of feasibility, or expiration. Officers can wait briefly at a
reachable post. Direct pursuit remains available and gets reassessed on the
next plan when there is no useful cutoff. Sanctuary and reset clear the plans.

### Matched loop results at the shipped speeds

The same [probe](anti_tail_probe.gd) ran on an isolated archive of `2b614a8`
and the refinement. Each configuration completed three laps on each of three
perimeter traces, and ten laps on each of two building traces, at both walk
and sprint speeds. All tested positions respected building, perimeter and
sanctuary limits. Continuous runs enabled immunity to prevent respawn from
changing the route. Separate vulnerable runs used the real police contact
and damage logic and ended at first damage or the lap limit. Both probe modes
isolated pursuit from the escape timer and lasers. The integrated escape
below exercised the complete game loop.

Samples were taken at 10 Hz. Single-file time counts bouts of at least one
second with all three officers behind the thief within 1.1 units of the travel
line. Overlap is the mean pairwise Jaccard fraction of cells in the next four
route units, including empty prefixes while an officer waits. Opportunities
count entries into an observed close forward approach within 1.5 units in a
clear lane, with the officer crossing, opposing, or moving appreciably slower
along the thief's line. Contact entries count entries into the 0.65-unit contact
radius during continuous runs. Reentries can count again. These measures
use observed positions and movement. Assigned targets are not counted.

| Metric | Original 2.65 / 2.77 / 2.89 | Refined at those speeds | Refined trial at 3.20 / 3.30 / 3.40 |
| --- | ---: | ---: | ---: |
| Sustained single-file time, pooled (s) | 197.7 | 40.6 | 14.1 |
| Longest single-file bout (s) | 6.4 | 4.3 | 2.6 |
| Mean overlap across trace means | 0.391 | 0.056 | 0.046 |
| Mean nearest-officer gap across trace means (grid units) | 2.94 | 2.15 | 1.29 |
| Observed forward/crossing opportunities | 94 | 281 | 505 |
| Contact-radius entries in continuous runs | 152 | 288 | 464 |
| Vulnerable traces with an actual life deduction | 8 of 10 | 10 of 10 | 10 of 10 |

Walking perimeter bouts fell from 164.6 to 30.3 seconds, and building-loop
bouts fell from 31.7 to zero seconds at the shipped speeds. Perimeter sprints
were mixed. Two traces acquired longer bouts, and the three-trace total rose
from 1.4 to 10.3 seconds, even though overlap and nearest gap decreased in
all three. Two perimeter sprints that originally ran the full three laps
without a hit recorded first hits at 6.2 and 4.0 seconds. The east-building walk
produced fewer contact entries (82 to 59). The south-building sprint's first
hit came later (4.7 to 5.2 seconds). Full per-trace values, including the
separate speed trial, are in [the probe output](verification/beta/anti-tail/loop-comparison.log).

The faster roster tightened the mean gap further but did not increase the
number of vulnerable traces with a hit. The game retains 2.65 / 2.77 / 2.89
units per second. The faster roster only runs with the probe's speed flag.

### Integrated regression and replay

The old west/south scripted route won with two lives at the baseline and,
with the refined police, incurred two hits and missed extraction. The updated
regression uses a central-street sprint and arrives at the hideout from the
south. It won with **three lives and 139.32 seconds** remaining with normal
vulnerability, active police, and live laser phases. This verifies that an
escape is possible in the integrated build. The interior route and pressure on
repeated perimeter sprints still need human testing.

| Suite | Passed | Failures | Exit |
| --- | ---: | ---: | ---: |
| [Alpha](verification/beta/anti-tail/alpha.log) | 132 | 0 | 0 |
| [Functional](verification/beta/anti-tail/functional.log) | 127 | 0 | 0 |
| [Beta](verification/beta/anti-tail/beta.log) | 93 | 0 | 0 |
| [Separate prototype](verification/beta/anti-tail/prototype.log) | 226 | 0 | 0 |

The first integrated run exposed a GDScript typed-array error when the thief
was stationary. Using a typed empty forecast restored the stationary and
sanctuary regressions. Additional checks verify a viable post for each
supporting officer, commitment through replanning, reassessment after reversal
and clearing on sanctuary entry. The Windows certificate-store diagnostic and
the intermittent ObjectDB shutdown diagnostics remain in the logs.
Pause remains deferred. Earlier logs and prototype behavior are preserved.

```text
godot --headless --path DiamondHeist --script res://anti_tail_probe.gd
godot --headless --path DiamondHeist --script res://anti_tail_probe.gd -- --speed-trial
godot --headless --path DiamondHeist --script res://alpha_tests.gd
godot --headless --path DiamondHeist --script res://functional_tests.gd
godot --headless --path DiamondHeist --script res://beta_tests.gd
godot --headless --path DiamondHeist --script res://tests.gd
```

For the historical comparison, copy the probe into a scratch archive of
`2b614a8` and run the first command against that project.

## Continuous extraction alarm · November 30, 2026

The existing pursuit effect now uses a phase-continuous, one-second PCM loop
on one dedicated voice. It starts at pickup and continues through sanctuary
and respawns. Victory, both defeat paths and restart stop it. M and V suspend
an already-running loop and restore it at the same position when effects are
audible again. If acquisition occurs while effects are off, the alarm starts
when effects are restored during extraction. N controls the music independently.
The alarm starts at a fixed mix level of −24 dB, below the −12 dB one-shots.
There are still seven effect categories and eight total audio voices.

The Pause Change Request was rechecked. Both sponsor approval fields were
blank. BETA-07, its screenshot and pause-state checks, and any new Esc
transitions remain deferred. The current Title and result controls still apply.

| Regression suite | Passed | Failures | Exit |
| --- | ---: | ---: | ---: |
| [Alpha](verification/beta/continuous-alarm/alpha.log) | 132 | 0 | 0 |
| [Functional](verification/beta/continuous-alarm/functional.log) | 127 | 0 | 0 |
| [Beta](verification/beta/continuous-alarm/beta.log) | 107 | 0 | 0 |
| [Retained prototype](verification/beta/continuous-alarm/prototype.log) | 226 | 0 | 0 |

The Beta suite waited longer than one loop and checked that the same
playback object was still active. It also checked sanctuary and damage,
M/N/V combinations, outcome and restart cleanup, and the bounded voice
count. The first Functional run failed the historical expectation that
every effect was one-shot. The assertion now expects the pursuit loop alone,
and the complete retest passed. The Windows certificate-store diagnostic
and intermittent ObjectDB shutdown warnings remain in the logs.

To verify sound on the demonstration PC, start with music off and effects on.
Listen before pickup, then wait through several sweeps after pickup. Listen
for clicks, gaps, or a second siren. Enter sanctuary, take one nonfatal hit
after leaving, and check that the alarm continues across respawn. Try M and V
in both orders, including pickup with effects off. Toggle N during extraction
and check that music, footsteps and event cues remain distinct at a normal
listening level. Verify silence after victory, timeout, the last life and R
restart. Audible mix balance remains a manual check.

## December 1 demonstration candidate verification

On November 30, 2026, the candidate was verified from `10b484c`, which includes
the accepted pursuit at `9a7dfe6` and the continuous alarm. The authorization
for pause covers provisional local testing. The tested pause commit `0d1f177`
stays on `beta-development` pending formal sponsor approval. The candidate
uses the existing start and restart controls.

The same Godot 4.7.2 commands ran against clean archives of both snapshots.
Editor import and headless startup exited 0 on both. Counts below are passing
assertions, with zero failures across every suite.

| Check | Demonstration candidate | Provisional branch |
| --- | ---: | ---: |
| [Alpha](verification/beta/publication/alpha.log) | 132 | 132 |
| [Functional](verification/beta/publication/functional.log) | 127 | 127 |
| [Beta](verification/beta/publication/beta.log) | 107 | 123 |
| [Retained prototype](verification/beta/publication/prototype.log) | 226 | 226 |

[Import](verification/beta/publication/import.log) reported that the sandbox
could not save global editor settings. The project imported and [started](verification/beta/publication/startup.log)
successfully. The Windows certificate-store diagnostic and intermittent
ObjectDB shutdown warnings remain. Target-PC startup and listening checks,
including alarm balance, still require manual verification. The official Beta
tag is reserved for the team's confirmation of the demonstration version.

## Issue 08 · Windows launcher portability

The freshly downloaded ZIP could run through the editor because
`project.godot` already points to `main.tscn`. Its original `Play.cmd`
used an exact Godot 4.7.2 filename three directories above the launcher,
matching the course workstation layout. An invalid `DIAMOND_HEIST_GODOT`
override also blocked fallback. A ZIP or clone elsewhere usually has
neither that neighboring engine folder nor an override.

The launcher now checks a valid override, nearby executables and versioned
folders, PATH aliases, and common Windows locations. It quotes the engine
and project paths and starts with the project directory as the working
directory. Missing-engine instructions retain editor import and F5.
The active and historical scenes, engine configuration, and gameplay
files are unchanged.

| Windows launcher check | Result |
| --- | --- |
| Repository checkout with the existing neighboring course installation | Loaded active `main.tscn` from an unrelated current directory |
| Clean ZIP-style extraction with spaces and parentheses in its path | Loaded the active scene using a quoted override, PATH after a stale override, a common per-user directory, and a nearby versioned folder |
| Clean extraction with no discoverable engine, with and without a stale override | Launcher exited 1, printed setup and editor import guidance, and started no engine |

Godot 4.7.2 logs confirmed the active scene and audio loaded in every
successful launcher case. Separate clean-extraction regression runs passed
132 Alpha, 127 Functional, 107 Beta and 226 retained-prototype checks, all
with exit 0. Headless regressions still reported the certificate-store
diagnostic and intermittent ObjectDB shutdown warnings. Launcher detection
checks filenames and locations. Installations with custom names, or older
Godot versions on PATH, should use an explicit compatible Godot 4 executable.

## Manual demonstration checklist

- Start several runs with keyboard and mouse. Check walking, sprinting,
  corners and map boundaries, and the diamond and timer transition.
- Run a full bank-to-hideout route. Check whether the existing pursuit feels
  escapable and whether red and dashed gates read clearly while moving.
  Try a wide intersection, a narrow street and a sharp reversal. Look for the
  interceptor moving ahead and the flanker taking a side street when available.
  Time how long officers take to close a visible gap. Repeat the same route
  walking and sprinting, then try a shorter route through laser gates.
  Record time, remaining lives, and whether a shared lane felt fair. In
  repeated building loops, note which officer reaches the next corner first
  and whether the cutoff leaves a readable way out. Compare the known
  perimeter route with at least one cross-city route before judging speed.
  Enter and leave sanctuary and watch for wall stalling or rapid target flips.
- Take one hit before sanctuary, then activate it and take another afterward.
  Confirm the two recovery points, retained diamond, timer, and immunity.
- Listen on the demonstration PC for all seven cues and looping stems. Try
  M/N/V in Title, gameplay, and result screens. Restart with mixed settings.
- Verify victory and both defeat causes. Record reproduction steps for any
  issue. Do not treat these scripted captures as a live-play sign-off.

## Project management follow-up

- **Scope Statement and Design Document:** reconcile bank recovery wording,
  hazard cycles, and audio defaults. Record pause only if approved and
  the supplied role-based pursuit correction with team review.
- **WBS, Estimating Worksheet, and Gantt Chart:** revise the pending pursuit,
  approval-gated pause, and manual verification work against the December
  milestones using team-recorded effort and dependencies.
- **Issue Log, Change Log, and Kanban Board:** attach the bank correction
  and pursuit correction evidence. Keep live pursuit validation pending and
  retain pause as awaiting a recorded sponsor decision.
- **Risk Registry, Prompt Log, and Test Log:** record the WAV shutdown
  diagnostic and playtesting/approval risks. Reference the actual prompts,
  commits, logs, and screenshots with automated and manual results distinguished.

The authorized core build is suitable for a scripted technical walkthrough.
BETA-01 through BETA-06 have automated verification. The user manually accepted
the current pursuit for the Beta demonstration. Manual alarm listening and
formal sponsor acceptance remain unverified. Pause awaits approval.
