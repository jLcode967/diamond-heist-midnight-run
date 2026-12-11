# Diamond Heist prompt and workflow log

## AI Prompt Log entry #30 · December 11, 2026

The user confirmed approval of Change Requests #1 and #2 and authorized
publication. Verified the feature-complete runtime at ea2b182 and
prepared Windows and source ZIPs with updated handover instructions.
The standalone executable was carried forward byte for byte. Earlier
records below document the approval and build status at the time.

## December 10, 2026 · integrate CR #2 into the local review candidate

At the user's direction, based the local delivery candidate on the existing
`cr2-handbook-pending` implementation at `4f2250f`. Retained the compact
confirmations and gameplay HUD from the approved `0f28630` build. Updated
the Handbook's Return to Title label and instructions for lasers and
confirmation cancellation. Verified that opening the Handbook or exiting
from Title never starts a run.

Archived `94cf46d` for the Windows export. Passed 625 source and 399
embedded-package assertions and verified extracted startup, graphical
captures, and both exit paths. Preserved the prior approved package.
CR #2 still awaits formal sponsor approval.

## December 10, 2026 · final implementation and verification

The user requested the scope-authorized final build for December 11. Compared
the canonical and duplicate Godot projects, the recorded launcher and alarm
commits, and the December 1 executable. The executable matched the existing
export of pause commit `0d1f177` byte for byte. Integrated its gameplay and
tests on top of the corrected launcher at `cb899d3`, extended the pause dialog
to confirm restart, and kept the Handbook and Exit Game request local.

Updated the title artwork, shared building rendering, and location labels.
Preserved city geometry and benchmarked the result through 612 source and 386
embedded-pack assertions with zero failures. The separate Windows release
was exported from `2d00834`; the deployment evidence accompanies the final
package. Formal management documents remain with the team.

## November 4–5, 2026: inventory and planning

- User requested an inventory of game elements, hazards, audio and UI for the
  official scope statement. Inspected scenes, scripts, generated assets and tests.
- User supplied the full scope and requested a professional gap analysis and a
  third officer. Inspection established that three officer records already existed
  and that officer three spawned inside a building at (20, 11).
- Clarification narrowed implementation to the third-officer spawn and outer-wall
  clipping, retaining AStarGrid2D, current hazard balance, one level and no name field.
- Generated an implementation plan for a clear third spawn, guarded path queries,
  swept actor collision, regression coverage and synchronized documentation.

## November 5, 2026: authorized implementation

User instruction: "PLEASE IMPLEMENT THIS PLAN: Diamond Heist — Officer Spawn and
Perimeter Repair." The accepted plan specifies (20, 10) for the third spawn,
0.4 perimeter inset, 0.23 actor clearance, 0.001 collision separation, independent
tests for all officers and a documentation/acceptance-matrix update.

Workflow:

1. Re-read existing implementation and parent AGENTS.md; preserve data-driven
   architecture and log this work locally within the authorized workspace.
2. Add regression tests. Before repair, the expanded suite reported 33 failures,
   including invalid spawn, disconnected routes and swept-building collisions.
3. Repair spawn, array initialization, navigation guards and swept movement.
4. Investigate the additional sanctuary-crossing route failure exposed by tests.
   Assign high traversal cost to sanctuary exclusion cells, retaining physical
   exclusion and current pursuit/combat values; explicitly rebuild solid flags.
5. Exercise actual physical-key input for walking, sprinting and all four perimeter
   legs, plus state/audio controls. Run the full headless suite.
6. Synchronize README and a local scope statement; provide repeatable graphical
   audit capture through preview.gd --audit. Record final verification evidence
   separately in the project verification directory.

Outcome: 226 automated assertions passed with Godot exit code 0. A separately
authorized hidden graphical run generated six screenshots, all inspected, and
exited cleanly. Headless certificate/audio shutdown diagnostics, human playtest,
and a cosmetic BANK-label overlap remain documented follow-ups.

No sub-agents were used. External course documents, launcher installation,
game balance and the known timebase/audio-pause findings are outside these repairs.

## November 5, 2026: building/actor depth sorting

User requested proper per-frame Y-sorting of buildings, thief and police in the
custom game.gd draw loop so front-wall actors are not covered by building height.

The existing draw list already combined these objects, but used the building's
bottom tip as its sort anchor. Replaced that anchor with projected footprint-center
Y and used projected actor-foot Y, with deterministic tie ordering. Retained normal
occlusion on rear faces. Added preview.gd --depth-audit to capture front/rear actor
placement and inspected before/after graphical renders. Both graphical runs exited
successfully; the headless suite passed all 226 assertions. Evidence is recorded
in verification/RESULTS.md and depth-tests.log. Synchronized the scope's rendering
description. No sub-agents were used.


## Alpha simplification - November 15, 2026

User requested inspection, Git recovery, and an isolated playable Alpha for
DJGames: random street spawn -> bank -> E pickup -> 150-second timer -> hideout
-> E delivery -> victory; expiry loses. Preserve deferred sources/assets and
three lives. Inspected implementation and ran original tests. Saved baseline
ad21b60 before editing. Added alpha.gd and retained full_game.tscn; redirected
original tests/preview to full game. Added Alpha tests and rendered captures.
Actual results and manual checklist: DiamondHeist/ALPHA_REPORT.md. No sub-agents
used and no human playthrough claimed.

## Targeted Alpha follow-up — northern bank and extraction labels

User requested restoration of the northern bank and Inactive/Active/Complete/
Failed extraction labels, preserving all other working Alpha behavior. Reviewed
the uncommitted Alpha files without replacing existing work. Restored bank center
to (1.7, 1.7), derived its ground marker from the same coordinate used for pickup,
and derived terminal labels from existing won/lost state without changing timer
or movement logic. Added targeted tests for marker alignment, rejecting the old
pickup location, all eight spawn-to-bank-to-hideout routes, status labels and
preserved victory time. Godot Alpha tests passed with zero failures and graphical
captures were regenerated and inspected. Human game feel remains unverified.


## November 16, 2026 — Alpha start/restart controls

User requested Enter, Space, R and left-click from Title/Won/Lost, updated
screen instructions and README.md, and Alpha regression verification without
new gameplay or deferred-system changes. Existing Alpha edits remained
uncommitted and were preserved. Added the minimal Title state/overlay, enabled
all four inputs on all three screens, retained gameplay R, and documented the
controls in DiamondHeist/README.md and README.txt. Updated Alpha report and
local status.md. Relevant requirements: AL-06 through AL-12 session reset and
heist-flow preservation; movement/collision AL-03 through AL-05 unchanged.
Godot Alpha suite: zero failures, including all 12 screen/input combinations
through viewport dispatch, negative input cases, reset state, and existing
heist regressions. Rendered Title/Won/Lost instructions inspected. No human
playthrough or instructor acceptance claimed. Deferred code/scenes untouched.

## November 27, 2026 — Functional Demonstration work package FD-01–FD-07

User supplied the complete Functional Demonstration work package: extend the
current Alpha, preserve its eight starts/controls/city/heist flow, remove duplicate
bank text, add three chase-only police, sanctuary/contact/respawn, preserve
screens, integrate only movement/win/defeat audio, verify, document and commit
locally. No deferred combat/lasers/other sounds, scope expansion, external PM
edits, invented hours or sponsor acceptance were authorized.

Inspection found that this workspace was the old prototype. The actual Alpha
was in sibling DiamondHeist (Alpha), on master at ad21b60 with legitimate
uncommitted work. Read parent AGENTS.md, scripts/scenes/tests/docs and current
external Scope/Design read-only. Created an isolated FunctionalDemo clone with
the original history, overlaid the received Alpha files, ran 132 baseline
assertions successfully, and preserved that state in b25cc4b on today's actual
date. The source Alpha folder and existing prototype workspace were not edited.

Before gameplay edits, mapped FD-01 to bank feedback; FD-02/03 to adapted
chase/contact/checkpoint; FD-04 to existing controls/reset regressions; FD-05–07
to three isolated cues, followed by integrated checks and documentation/commit.

Outcomes/provenance:

- FD-01: removed only the redundant bank-side draw label; HUD/marker/interaction
  and extraction behavior retained.
- FD-02: adapted existing AStarGrid2D paths, three valid spawns and base speeds;
  reused collision/zone weights; adapted artwork without weapons. Gun/siren
  calls and timed escalation are not part of the active loop.
- FD-03: adapted original sanctuary graphics/protection and respawn rules to the
  Alpha's actual randomized initial spawn, preserving diamond/countdown and
  adding three-second immunity and final-life defeat. HUD now uses actual lives.
- FD-04: retained existing Title/Won/Lost input logic and reset new state/audio.
  Lost displays BUSTED with the timeout or police cause. No optional win stats.
- FD-05/06: adapted original generated step/win PCM; added bounded movement and
  outcome voices, movement-state stopping and one-shot outcome lifecycle.
- FD-07: no dedicated defeat cue existed; implemented a new descending PCM cue
  and used it for timeout and last-life defeat, once per event.
- Added FD tests and nine-stage graphical fixture. Original prototype, original
  scope file, historic reports/assets and previous log entries remain intact.

Verification: 132 Alpha regressions and 121 FD assertions pass; 226 independent
retained-prototype assertions also pass, all exit 0. Nine graphical captures
generated and inspected. No failing gameplay assertions observed. Audio fixture
shutdown emitted a six-resource warning in Alpha regressions; queued teardown
and a short wait did not eliminate it, and the ineffective wait was removed.
The unchanged prototype still emits its 16-resource warning; FD tests/graphical
run did not report leaks. Certificate-store diagnostics remain in headless runs.

Learning points/limits: adapt movement separately from prototype update_cops,
which starts guns/siren; do not invoke the prototype's seven-effect initialization
for a three-cue milestone; store the randomized initial position for respawn;
test lifecycle as well as playback. Playback logic/PCM are verified, but human
hearing, game feel, actual demonstration-PC launch/export and formal acceptance
remain pending. Manual checklist and detailed traceability are in
DiamondHeist/FUNCTIONAL_DEMO_REPORT.md. No external dependencies installed, no
sub-agents used, no push performed, no formal PM documents modified.

Git outcome: received Alpha preservation b25cc4b; verified Functional
Demonstration implementation/evidence 1fab9ba7b01d0b0713dff5fad110dbbcb69f014b.
The final documentation-only reference update preserves both commits and adds
no gameplay changes. Branch: functional-demo-2026-11-27 in this isolated checkout.


## Canonical repository consolidation — November 29, 2026

The team requested full backups, a canonical checkout from the nested
Functional Demo repository, review of the separate screen patches, verified
milestone tags, regression checks and a local consolidation commit. Both
repositories and archives were copied and hash-verified before changes.
The Functional Demo screen patch supplied the applicable Alpha improvements
while preserving actual chase, checkpoint, respawn and audio behavior. The
canonical launcher and preview output paths were updated. The Alpha,
Functional and separate prototype suites passed. New evidence is under
DiamondHeist/verification/consolidation/. Earlier evidence was preserved.


## Final workspace organization — November 29, 2026

Renamed the canonical repository to Diamond-Heist-DJGames and organized four
verified historical ZIPs in the sibling Diamond-Heist-Archives directory.
Tested archive extraction, byte-for-byte recovery, Git integrity, and the
renamed launch paths. The originals remain in place pending removal approval.

The user subsequently approved removal of the four redundant originals. All
archive ZIPs were reverified, including fresh restore and Git checks for both
repository snapshots. The live Alpha source and Git history matched the backup;
only three generated Godot editor caches differed. See the archive README for
the cleanup outcome.


## Grouped workspace relocation - November 29, 2026

Moved the active repository and verified archives into the new Diamond-Heist
parent. Confirmed archive hashes, performed restore tests, and compared the
old Alpha source and Git metadata against the preserved copy. The Windows
launcher now resolves the course Godot executable from the added folder level.
Headless startup, both launcher paths, and the Alpha and Functional suites
passed. No gameplay changes were made. See the archive README for cleanup.


## Documentation cleanup - November 29, 2026

Added a repository landing README and clarified which archive references are
local. Compared both existing READMEs and kept the TXT copy as historical
evidence because its contents differ. Renamed the November 5 prototype scope
reference and updated the active links. Reviewed tracked files for local
paths, generated caches, temporary files and common credential signatures.
Retained historical logs and flagged local paths and Git author metadata
for review before publication. Gameplay files were unchanged.


## Consolidate historical README notes

Moved the distinct Alpha and prototype notes from the former project text
README into the Markdown README. Linked the detailed prototype scope and
repair evidence for numeric settings and test records already documented
there. Removed the redundant text README after consolidating its contents.
Earlier references in dated milestone records describe the files present
at those milestones.


## GitHub publication - November 29, 2026

The user reported completing the GitHub publication. At Beta intake, local
main and the local origin/main tracking ref both pointed at 170c2af. This
entry records the user-performed publication. No network verification,
Beta push, merge, or tag was performed for this work.

## Beta implementation - November 29, 2026

The user requested baseline tests, issue corrections, approved laser/audio
packages, gated pursuit and pause, and reproducible validation. Reviewed
the available scope, design, requirements plan, Issue Log and pause request.
Two IDE attachment paths were unavailable. No supplied pursuit research
or verifiable pause approval was found, so BETA-01 and BETA-07 were deferred.
Created beta-development from 170c2af after checking the clean main and
recorded passing Alpha and Functional baselines. Implemented bank respawn
with sanctuary fallback after activation, four timed laser segments using
shared damage, seven cues, looping stems and in-session M/N/V preferences.
Integrated Alpha, Functional, Beta and prototype suites passed 132, 127,
56 and 226 checks respectively. Inspected nine scripted captures. Verbose
Godot isolated the intermittent shutdown diagnostic to WAV playback
resources. The Beta report records commands, commits, and pending manual
checks. External project-management documents were not edited.


## BETA-01 follow-up

The user supplied the team's original observation, proposed dynamic
position/velocity/direction targeting, and selected three AStarGrid2D roles
after AI-assisted comparison. Implemented those roles in 0cd0544 with
reachable-route fallback, capped refresh frequency, sanctuary exclusion and
respawn invalidation. The before/after shared-corridor probe recorded earlier
divergence in that fixture. Alpha, Functional, Beta and prototype suites
passed 132, 127, 76 and 226 assertions respectively. Inspected three scripted
route captures. No human play or sponsor approval is claimed.


## BETA-01 coordinated pursuit refinement

The user reported that prior officers still converged, stayed too far away,
and were easy to escape. Added route-distance activation, bounded triangular
assignment, lane closing, and compression into contact pressure. Compared
three fixtures against 48c5774. Inspected three probe captures and reran
132 Alpha, 127 Functional, 82 Beta and 226 prototype checks successfully.
The scripted vulnerable sprint delivered with two lives and 136.22 seconds.
Human verification of the refinement remains open.


## BETA-01 pursuit effectiveness follow-up

The user reported easy escapes, convergence and ineffective building-loop
interception after 3aa8e16. Traced the common direct target and geometry-only
approaches, then added dynamic pressure handoff, route-ETA cutoffs and
repeat-route prediction with bounded overlap preference. Compared ten scripted
scenarios at the old and refined commits. Some loop and reversal gaps improved,
while contact timing and the full escape did not consistently improve. The
probe-only 3.20 / 3.30 / 3.40 trial tightened some gaps. Kept the shipped speeds
pending human playtests. Recorded actual checks, scenario metrics, and two
debug captures in the Beta report. Pause remains deferred.

## BETA-01 persistent anti-tail-chasing refinement · November 30, 2026

The user reported continued single-file pursuit on the perimeter and around
buildings after `2b614a8`. They requested bounded, distinct approaches with
one direct pursuer, an unchanged navigation architecture, matched comparisons
at the existing speeds, a separate faster-roster trial, and a local commit.

Diagnosed direct-route replacement on every replan, turn-triggered loss of
cutoff continuity, a short prediction window, and a tight formation detour
limit. Added convergence tracking and time-bounded approaches on the same
AStarGrid2D. The supporting officers can take independent routes to observed
repeat-loop or forecast perimeter junctions. Arrival-time and reachability
checks keep these plans tied to a plausible crossing. A reversal, invalid
approach, expiration, respawn, or sanctuary transition clears stale plans.

Compared 18 complete perimeter laps and 40 building laps per configuration,
plus ten vulnerable traces. At unchanged speeds, sustained single-file time
fell from 197.7 to 40.6 seconds and vulnerable runs with an actual hit rose
from eight to ten. Two sprint traces had more single-file time despite lower
overlap. The separate faster-roster trial tightened gaps further and remains
probe-only. Fixed a stationary forecast type error and replaced the old
scripted escape, which now misses extraction after two hits, with an interior
route verified under live police and hazards. All 132 Alpha, 127 Functional,
93 Beta and 226 prototype checks passed after correction. See the Beta report
for full measurements, diagnostics, and the pending human balance check.
Pause remains deferred.

## Beta continuous alarm and approval check · November 30, 2026

The user accepted the manually evaluated `9a7dfe6` pursuit for the Beta
demonstration and requested that its architecture, tuning and speeds be
preserved. They authorized continuous extraction audio and conditioned pause
on confirmed sponsor approval. Both approval fields were blank in the local
Change Request, so the pause package stayed deferred.

Adapted the existing pursuit generator into a phase-continuous loop using
one voice. Acquisition starts it and the same playback survives sanctuary,
nonfatal recovery and mute preference changes. Results and restart stop the
alarm. Music remains independent. An initial Functional assertion expected
all cues to be one-shot. The retest checks the pursuit loop and retains the
one-shot assertion for the other six effects. All 132 Alpha, 127 Functional,
107 Beta and 226 prototype checks passed. The report records diagnostics and
the listening checklist. User acceptance covers pursuit for the milestone.
Sponsor acceptance and alarm mix balance remain unverified.

## Beta candidate consolidation · November 30, 2026

The user authorized verification and publication to the existing private GitHub
origin. Audited history, both origin URLs, milestone tags and tracked files.
Selected the tested core at `10b484c`, including the accepted pursuit and alarm.
The provisional pause and its evidence remain on `beta-development` at
`0d1f177` while sponsor approval is pending. Preserved Godot paths, historical
commits, reports, and tags. Included the existing Godot UID for the tracked
anti-tail probe. No gameplay changes were needed.

Imported and launched both snapshots headlessly. The candidate passed 132 Alpha,
127 Functional, 107 Beta and 226 prototype checks. The provisional branch passed
132, 127, 123 and 226 respectively. Recorded the candidate logs, editor settings
and shutdown diagnostics, and outstanding manual checks in the Beta report.
The official Beta tag remains reserved for the team's demonstration confirmation.

## Issue 08 Windows launcher portability · November 30, 2026

The user reported that a downloaded Beta ZIP launched by importing
`project.godot`, but `Play.cmd` failed to find Godot. Confirmed that the
active scene is `main.tscn` and that `full_game.tscn` is the historical
prototype. The old launcher depended on the workstation's exact Godot
filename and directory layout. A stale explicit override prevented fallback.

Added detection for an explicit path, nearby versioned engine folders, PATH
aliases and common Windows locations. Kept the engine and project arguments
quoted, set the project working directory, and retained the editor import
fallback. The first quoted-path test revealed that a trailing `\.` matched
a file as well as a directory in CMD. Changing that check to a trailing
backslash let valid executable paths through.

The repository and clean archive both loaded the active scene from an
unrelated directory. The archive checks exercised the quoted override,
stale-override PATH fallback, per-user install, nearby versioned folder and
both missing-engine cases. All 592 regression assertions passed. Recorded
launch instructions, results and remaining headless diagnostics in the READMEs
and Beta report. Gameplay, approved scope, and milestone tags were preserved.
