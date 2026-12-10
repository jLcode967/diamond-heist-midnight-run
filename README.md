# Diamond Heist — Midnight Run

A single-player isometric heist game by **DJGames**, built in Godot 4 for
Windows. Steal the diamond, evade police, and reach the hideout before the
150-second escape timer expires.

The December 11 delivery includes the approved Esc pause menu and the
continuous extraction alarm from the December 1 demonstration. The final
Windows x86-64 ZIP is in the sibling `Diamond Heist-Final` directory on the
DJGames workstation. Extract it and double-click `Diamond Heist - Midnight Run.exe`.

## Play

Extract the downloaded ZIP or clone the repository. On Windows, double-click
[DiamondHeist/Play.cmd](DiamondHeist/Play.cmd) with a compatible Godot 4
installation available. The launcher works from any current directory. It
checks `DIAMOND_HEIST_GODOT`, nearby Godot folders, `godot4.exe` or
`godot.exe` on PATH, and common Windows install locations.

If your engine is elsewhere, set `DIAMOND_HEIST_GODOT` to the full path
of its executable. You can also import
[DiamondHeist/project.godot](DiamondHeist/project.godot) in the Godot editor and
press **F5**. The repository does not bundle or install the engine.
[Detailed Windows setup](DiamondHeist/README.md#windows-launch)

| Control | Action |
| --- | --- |
| WASD or arrow keys | Move |
| Hold Shift | Sprint |
| E | Acquire the diamond or deliver it |
| R | Restart during play |
| Esc | Pause, resume, or cancel a pause confirmation. Returns to Title from Won/Lost. |
| M, N, V | Master mute, music, and sound effects toggles |
| Enter, Space, R, or left-click | Start from Title or restart from Won/Lost |

## Documentation

The repository root contains the project overview, status, and prompt log.
`DiamondHeist/` is the Godot project. It contains the active `main.tscn`,
game scripts and audio, regression suites, historical `full_game.tscn` prototype,
milestone reports, and verification evidence.

- [Beta report](DiamondHeist/BETA_REPORT.md) covers scope, verification, and outstanding checks.

- [Technical README](DiamondHeist/README.md) covers gameplay, test commands, and milestone tags.
- [Functional Demonstration report](DiamondHeist/FUNCTIONAL_DEMO_REPORT.md) and [verified results](DiamondHeist/verification/consolidation/README.md) record implementation and testing.
- [Alpha report](DiamondHeist/ALPHA_REPORT.md) and [prototype scope reference](DiamondHeist/PROTOTYPE_SCOPE_REFERENCE.md) document past builds.
- [Development status](status.md) and [prompt log](prompt_log.md) record project history.

On the DJGames workstation, historical ZIPs and backup records are in the
local sibling folder `Diamond-Heist-Archives`. That folder is outside this
Git repository. The links above point to files within the repository.
