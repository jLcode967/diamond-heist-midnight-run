# Canonical checkout verification

Godot 4.7.2, Windows PC. The canonical project was copied without the
`.godot/` cache before running the clean import. Historical verification
folders were compared byte for byte with the verified backup after this run.

| Check | Result | Record |
| --- | --- | --- |
| Clean editor import | Exit 0 | [Import](clean-import.log) |
| Main-scene startup | Exit 0 | [Startup](startup.log) |
| Alpha suite | 132 passes, zero failures, exit 0 | [Alpha](alpha-regression.log) |
| Functional suite | 123 assertions, zero failures, exit 0 | [Functional](functional-regression.log) |
| Prototype suite | 226 passes, zero failures, exit 0 | [Prototype](prototype-regression.log) |
| Windows launcher | Default engine and explicit override both launched the project headlessly | [Default](launcher-default.log), [override](launcher-override.log) |
| Graphical run | Nine scripted captures, exit 0 | [Renderer](screen-captures.log), [captures](screens/) |

The Functional suite covers inactive Title simulation, start/restart inputs,
actual victory lives and MM:SS time, different causes of defeat, police
pursuit and contact, original-spawn and sanctuary respawns, checkpoint
protection, countdown and audio cue behavior. It also checks that the active
build excludes laser damage and police shooting. The separate prototype test
suite exercises the retained prototype on its own.

Visually inspected [Title](screens/title.png), [Won](screens/won.png),
[timeout loss](screens/lost-timeout.png), and [capture loss](screens/lost-lives.png).
These are scripted captures. The Won fixture displayed one remaining life
and 02:22. Timeout showed 00:00 and three lives, while police capture showed
zero lives and its separate defeat reason.

The Alpha suite emitted a six-instance ObjectDB shutdown leak warning.
The prototype suite emitted a 16-instance warning. Both match earlier
recorded diagnostics. The Functional suite and renderer emitted no such
warning in this run. Human keyboard/mouse play, subjective audio playback
and double-click launch on the demonstration computer remain to be checked.
