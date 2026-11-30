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

The IDE attachment paths for two pasted texts were unavailable. The supplied
material did not include an accessible team research/proposal document or
confirmed sponsor approval for pause. The Change Request shows the proposed
options and approval fields, but no approval was verified. No extra research,
sponsor sign-off, acceptance result, or development hours were inferred.

## Requirement traceability

| Requirement | Result | Implementation and evidence |
| --- | --- | --- |
| BETA-01 | Deferred | The team selected AStarGrid2D direct pursuer, interceptor using actual displacement, and flanker. The required research was unavailable. The Functional chase remains in place. |
| BETA-02 | Implemented | Police and lasers share damage handling. Before activation, recovery is at the northern bank. After activation, recovery is at sanctuary. Nonfatal hits retain the objective and time and give three seconds of protection. Final-life loss does not respawn. |
| BETA-03 | Implemented | Retained the four fixed prototype segments as two barriers, for placement only. Extraction uses two equal 2.5-second phases and offsets of 0, 1.25, 2.5 and 3.75 seconds. Dashed is safe, solid red damages. Swept contact follows the collision-limited X/Y movement, and police ignore the barriers. Timeout wins priority on the expiry frame. A perimeter bypass was exercised in both complementary phase configurations. |
| BETA-04 | Implemented | Retained original movement, victory, and defeat PCM. Adapted diamond, pursuit, checkpoint, and damage PCM from the historical generator. Pursuit sounds once on extraction activation; rejected hits and repeated interaction do not replay event cues. |
| BETA-05 | Implemented | Existing 16-second WAV stems loop and fade by chase, sanctuary, and outcome state. Beta uses its bounded audio component and existing WAV assets. The prototype soundtrack and composition script were inspected and retained for reference. |
| BETA-06 | Implemented | M/N/V and HUD show master mute and individual preferences. Master unmute restores preferences, and restart preserves them in memory. No newer default was found in the reviewed scope, so existing documented music-off and effects-on defaults were retained. |
| BETA-07 | Deferred | Sponsor approval for the Pause Change Request was not verified. P/Esc remain inactive. |

### Pursuit design comparison

This is a design comparison based on the supplied brief. No pursuit
experiment, route-diversity result, or final tuning is claimed. Role-based
targets fit the existing AStarGrid2D architecture and distinguish intent.
They need valid target and route fallbacks and refresh limits. Weighted
pathfinding can discourage shared corridors, but the cost tuning can
create long detours and does not give officers separate objectives.
Separation steering can reduce local crowding, but can fight the grid path
at corners or in narrow streets. Cooperative pathfinding can coordinate
passage timing, but reservation and timing logic increases complexity.
Role targeting is the team's stated preference after its research is
available. The suggested horizons and offsets were not implemented.

## Commits and files

- `8e6d9f9` changes the damage fallback in `alpha.gd` and updates the
  checkpoint assertions in `functional_tests.gd`.
- `92a22bc` adds the laser cycle, render and swept contacts in `alpha.gd`
  and the dedicated `beta_tests.gd` suite.
- `be92031` extends `functional_audio.gd`, connects cues and M/N/V in
  `alpha.gd`, and adjusts superseded audio assertions in the Alpha and
  Functional suites. Unarmed pursuit and outcome tests remain in place.
- This report's commit adds integrated evidence and `beta_preview.gd`,
  validates a perimeter gate bypass, and updates the two READMEs, prompt log,
  and status record. The original scenes, artwork, tracks, prototype scripts,
  and historical reports are preserved.

## Automated and visual verification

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

## Manual demonstration checklist

- Start several runs with keyboard and mouse. Check walking, sprinting,
  corners and map boundaries, and the diamond and timer transition.
- Run a full bank-to-hideout route. Check whether the existing pursuit feels
  escapable and whether red and dashed gates read clearly while moving.
- Take one hit before sanctuary, then activate it and take another afterward.
  Confirm the two recovery points, retained diamond, timer, and immunity.
- Listen on the demonstration PC for all seven cues and looping stems. Try
  M/N/V in Title, gameplay, and result screens. Restart with mixed settings.
- Verify victory and both defeat causes. Record reproduction steps for any
  issue. Do not treat these scripted captures as a live-play sign-off.

## Project management follow-up

- **Scope Statement and Design Document:** reconcile bank recovery wording,
  hazard cycles, and audio defaults. Record pause only if approved and
  role-based pursuit only when the team evidence is supplied and reviewed.
- **WBS, Estimating Worksheet, and Gantt Chart:** revise the pending pursuit,
  approval-gated pause, and manual verification work against the December
  milestones using team-recorded effort and dependencies.
- **Issue Log, Change Log, and Kanban Board:** attach the bank correction
  evidence, leave the pursuit issue open, and retain pause as awaiting a
  recorded sponsor decision.
- **Risk Registry, Prompt Log, and Test Log:** record the WAV shutdown
  diagnostic and playtesting/approval risks. Reference the actual prompts,
  commits, logs, and screenshots with automated and manual results distinguished.

The authorized core build is suitable for a scripted technical walkthrough.
The full Beta remains incomplete while pursuit research and pause approval
are outstanding. Human playtesting, listening, and sponsor acceptance
remain unverified.
