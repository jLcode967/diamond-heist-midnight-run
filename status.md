# Diamond Heist — Midnight Run: implementation status

## December 11, 2026 · v1.0.0 handover

The user confirmed approval of Change Requests #1 and #2 and authorized
publication. Verified the feature-complete runtime at ea2b182 and
prepared Windows and source ZIPs with updated handover instructions.
The standalone executable was carried forward byte for byte. Earlier
records below document the approval and build status at the time.

## December 10, 2026 — local CR #2 candidate

`final-delivery-candidate` includes the Thief's Handbook and Exit Game
suggested by sponsors at the December 1 Beta Demonstration. Formal sponsor
approval remains pending. The Windows x86-64 candidate was exported from
`94cf46d` to `Diamond Heist-Final/CR2 Review Candidate`. The approved
`0f28630` build remains in `Diamond Heist-Final/Corrected Approved Build`.

The candidate passed 625 source and 399 embedded-package assertions, with
zero failures. Scripted graphics checks covered the Title, Handbook, Pause,
and both compact confirmation dialogs. The extracted executable passed
headless and graphical startup. The candidate remains local.

## December 11 final delivery

The active Godot source is `DiamondHeist/project.godot` on `final-delivery`.
It incorporates the demonstrated pause flow and continuous alarm. The approved
release adds confirmation before pause-menu restart, a new title presentation,
one visual design for the 21 existing buildings, and simpler sanctuary and
hideout labels. The current Windows launcher is retained.

The Windows x86-64 game was exported from source commit `2d00834` to
`Diamond Heist-Final`, beside the repository. The December 1 executable is
retained in `Diamond Heist-Beta`. The Handbook and Exit Game option are
prepared on a local review branch pending formal sponsor approval.

## November 27, 2026 — Functional Demonstration

Current playable milestone: Functional Demonstration. This is technical build
status, not a sponsor meeting record or change approval.

FD-01–07 implemented in the existing Alpha-derived entry point: redundant bank
text removed; three unarmed chase-only officers; contact/lives/respawn and
sanctuary checkpoint; preserved screen controls; movement, victory and defeat
audio only. The fixed city, eight starts, northern bank, real-time countdown,
hideout and extraction labels remain. Weapons, lasers, other audio, music,
timed difficulty and pause stay inactive; original prototype files are unchanged.

Development is isolated in the FunctionalDemo checkout on branch
functional-demo-2026-11-27. Received uncommitted Alpha work is preserved in
b25cc4b on top of original history ad21b60. The source Alpha working tree was
not edited. FD implementation/evidence is committed as 1fab9ba. See
DiamondHeist/FUNCTIONAL_DEMO_REPORT.md for provenance and Git resolution commands.

Validation: 132 Alpha regressions + 121 FD assertions passed (253 active-build
assertions), plus 226 retained-prototype assertions. Nine graphical captures
were generated and inspected. All commands exited 0. System certificate and
audio shutdown diagnostics are documented separately. Human play/listening,
Windows launch/export checks and team/sponsor acceptance remain unverified.

Documentation: current README.md/README.txt, FD verification report, prompt log
and this technical status updated; historical Alpha report retained. External
Scope/Design/WBS/schedule and formal PM records were not changed.

Upcoming supplied milestone: Beta December 4. Priorities are manual checks,
target-PC verification and diagnostic follow-up; future feature scheduling
requires the team's normal process. Earlier Alpha status follows unchanged.

## November 16, 2026 — start/restart controls

Implemented: Title, Won and Lost each accept Enter, Space, R, or a left-click
anywhere to start/restart. R still restarts during gameplay. Existing Alpha
gameplay and deferred full-game code/scenes were retained.

Traceability: this supporting game-flow change preserves AL-06 (randomized
starts), AL-07 (acquisition), AL-08–AL-10 (extraction/countdown/HUD), and
AL-11–AL-12 (delivery/victory). It does not expand the Alpha gameplay scope.

Validation: the Alpha regression suite passed with zero failures, including
all 12 screen/input combinations through Godot viewport dispatch. Resets,
ignored releases/repeats/right-click, and active-play input behavior are tested.
Title, Won and Lost instructions were rendered and inspected. Existing route,
movement, sprint, collision, acquisition, delivery and countdown tests passed.

Documentation: `DiamondHeist/README.md`, current `README.txt` controls,
`DiamondHeist/ALPHA_REPORT.md`, and `prompt_log.md` updated.

Pending: human keyboard/mouse testing on the demonstration computer and team
acceptance. No human playthrough or instructor approval is claimed.


## Canonical checkout ? November 29, 2026

The sibling DiamondHeist Canonical repository is the authoritative checkout.
Open DiamondHeist/project.godot on main. The active Functional Demonstration
includes the reviewed Title, Won and Lost refinements. The game still uses
the Functional chase, contact, recovery and audio implementation. The clean
import, startup, launcher checks, 132 Alpha tests, 123 Functional assertions
and 226 prototype tests passed. See DiamondHeist/verification/consolidation/
for new results and the ObjectDB warnings. Human play, audio listening,
team acceptance and Beta work are pending.


## Current workspace paths — November 29, 2026

The authoritative checkout is now Diamond-Heist-DJGames at commit 8c086bb.
The Godot project remains at DiamondHeist/project.godot within the repository.
Historical archives, checksums, and restoration instructions are in the
sibling Diamond-Heist-Archives directory. The project and both launcher paths
started headlessly after the rename, and the Alpha regression suite passed.


## Grouped workspace - November 29, 2026

The active Git root is Diamond-Heist/Diamond-Heist-DJGames, relative to the
COMP-214 course folder. The Godot entry point is DiamondHeist/project.godot
inside that checkout. Verified archives and verification logs are in the
adjacent Diamond-Heist-Archives directory under Diamond-Heist.


## Beta development - November 29, 2026

Local branch beta-development extends main at 170c2af. Bank and sanctuary
respawns, four laser cycles, seven effects, music and M/N/V controls are
implemented and tested. Role-based pursuit is deferred pending accessible
team research. Pause is deferred pending confirmed sponsor approval.
The December 1 demonstration requires human play and listening checks.
See [Beta verification](DiamondHeist/BETA_REPORT.md).


## BETA-01 follow-up

The user supplied the team pursuit proposal directly. BETA-01 is implemented
in 0cd0544. The three officers use direct, predictive and lateral targets and
retain their base speeds. The comparative probe and rerun tests passed.
Human escape and pursuit difficulty checks remain open. BETA-07 remains
deferred pending explicit sponsor approval.


## BETA-01 coordination refinement

Distance-first pursuit and bounded triangular approaches are implemented
locally. The [Beta report](DiamondHeist/BETA_REPORT.md) records comparative
routes, an 82-assertion Beta run, and one scripted escape with live hazards.
Human difficulty and escape balance still need review. Pause is deferred.


## BETA-01 pursuit effectiveness refinement

Dynamic direct pressure and timed junction cutoffs are implemented and
verified on the local Beta branch. Protected loop overlap declined, but
narrow-lane convergence and easy perimeter escapes remain manual playtest
items. Shipped speeds are unchanged after a separate speed trial. Alpha
132, Functional 127, Beta 89 and prototype 226 passed. See the
[Beta report](DiamondHeist/BETA_REPORT.md) for diagnostics and evidence.

## Persistent anti-tail-chasing refinement · November 30, 2026

Perimeter and repeat-route pursuit now commits supporting officers to reachable
posts while one officer applies direct pressure. At the existing speeds, the
scripted comparison reduced sustained single-file time overall and increased
observed opportunities and damaging contacts. Two sprint traces had longer
single-file bouts. A separate faster-roster trial remains probe-only.
All 93 Beta assertions passed, including the integrated escape through the
interior. [Beta report](DiamondHeist/BETA_REPORT.md)

Human review of repeated perimeter sprints and chase balance remains pending.
Pause is still deferred pending approval.

## Beta alarm and pursuit acceptance · November 30, 2026

The user manually evaluated pursuit at `9a7dfe6` and accepted its behavior
for the Beta demonstration. That decision records user review of pursuit.
Formal sponsor acceptance is still pending.

The pursuit effect now loops throughout extraction, with a single voice
and independent M/N/V behavior. All 132 Alpha, 127 Functional, 107 Beta
and 226 prototype checks passed. Manual listening remains open. Both sponsor
approval fields in the Pause Change Request were blank, so BETA-07 remains
deferred. [Beta report](DiamondHeist/BETA_REPORT.md)

## December 1 demonstration candidate · November 30, 2026

Verified the core Beta with accepted pursuit and the continuous alarm. Headless
startup and all 592 candidate assertions passed. The provisional pause commit
`0d1f177` remains on local `beta-development`, pending sponsor approval.
Manual target-PC and audio checks remain open, as does the official Beta tag.
[Beta report and logs](DiamondHeist/BETA_REPORT.md)

## Issue 08 Windows launcher portability · November 30, 2026

The launcher now discovers existing Godot installations through the override,
nearby folders, PATH and common Windows locations. Verified the repository and
clean archive from an unrelated directory, including paths with parentheses,
successful active scene startup and clear missing-engine guidance. All 592
regression assertions passed. [Windows setup and limitations](DiamondHeist/README.md#windows-launch)
