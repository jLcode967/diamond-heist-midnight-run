# Diamond Heist prompt and workflow log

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


## November 16, 2026 ? Alpha start/restart controls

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
