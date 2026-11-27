# Diamond Heist — Midnight Run: Alpha implementation status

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
