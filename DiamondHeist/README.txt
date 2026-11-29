HISTORICAL README - Alpha, Functional Demonstration and prototype notes
The dated instructions below are preserved for reference. For the active
build, controls and launch instructions, use README.md in this directory.

CURRENT ALPHA - November 15, 2026

Import project.godot in Godot 4 and press F5. main.tscn opens the Alpha Title.
WASD / arrows: move; hold Shift: sprint; E: acquire/deliver; R: restart.
On Title, Won and Lost: Enter, Space, R or left-click anywhere starts/restarts.
During play: R restarts; Enter, Space and mouse clicks preserve the current run.
See README.md for the current Alpha controls.
Find the northern BANK, press E near the diamond, then reach the southern
HIDEOUT and press E within 150 seconds. Lives remain at three. Each session
chooses one of eight fixed street starts; the city remains fixed.
Police, lasers, damage, checkpoint, audio and pause are disconnected from Alpha.
See ALPHA_REPORT.md for actual validation, manual checks and known limits.
Run Alpha tests: godot --headless --path . --script res://alpha_tests.gd
Original full game: open full_game.tscn and press F6.

HISTORICAL FULL-GAME README (does not describe active Alpha):
----------------------------------------------------------
DIAMOND HEIST - MIDNIGHT RUN
CURRENT PLAYABLE MILESTONE: Functional Demonstration, November 27, 2026
Team: DJGames. Engine: Godot 4. Target: Windows PC.

Use README.md for current setup, controls, FD features and deferred systems.
Use FUNCTIONAL_DEMO_REPORT.md for requirement/test evidence and manual checks.

Enter/Space/R/left-click anywhere: start from Title or restart from Won/Lost.
WASD/arrows: move. Shift: sprint. E: acquire/deliver. R: restart during play.

FD includes three unarmed chase-only police, contact/life loss, sanctuary and
checkpoint respawn with three-second protection, and movement/win/defeat cues.
No police shooting, lasers, other SFX, music, audio toggles or pause are active.
The Alpha's eight randomized street starts, northern bank, 150-second real-time
countdown, southern hideout and four extraction-status labels are retained.

Import this folder's project.godot and press F5, or use Play.cmd if its neighboring
engine installation exists. Test commands are documented in README.md.
Manual play/audio assessment and final standalone Windows export remain pending.

HISTORICAL PROTOTYPE NOTES BELOW (NOT THE ACTIVE FD CONTROLS/FEATURES)
The following earlier documentation is retained for development provenance.
It describes full_game.tscn and earlier milestones; it is not the FD feature list.

Double-click Play.cmd to play using the Godot engine in the parent folder.
To edit: import project.godot in Godot 4, then press F5.

Click PLAY NOW or press Enter: start / play again
WASD or arrows: move in screen directions
Shift: run
E: steal the diamond at the bank / deliver it at the hideout
P or Escape: pause
R: restart
M: mute / unmute all audio
N: toggle soundtrack only (off by default)
V: toggle sound effects only

Steal the diamond from the bank at the top of the city. Three cops will
chase you. Cross the central green sanctuary to save your checkpoint.
Police cannot enter it or damage you there. Carry the diamond to the
hideout at the bottom and press E to win. You have three lives and 150
seconds after stealing the diamond. The timer keeps running in sanctuary.
After a capture, you keep the diamond and respawn with three seconds
of protection. Before visiting sanctuary, you respawn near the bank.

ARMED PURSUIT CHALLENGES
Cops now run at 2.65-2.89 cells/second. Hold Shift to outrun them.
After 45 seconds of the alarm, each cop gains 0.30 cells/second and the
firing cooldown decreases from 2.0 to 1.45 seconds (plus aiming time).
Cops aim with a gold line for 0.55 seconds before firing: move aside!
Each bullet hit costs one life. Buildings block shots. Sanctuary blocks
bullets and police, and respawn protection prevents repeated hits.
Four fixed security laser gates cycle: gray = off for 2.0 seconds,
gold = warning for 0.8 seconds, red = dangerous for 2.2 seconds.
Gate cycles are offset by 1.1 seconds; gates do not move.
Cross a red laser and you lose one life. Wait for a gap or go around.

All isometric art and seven sound effects are generated locally in Godot.
The original 120 BPM Midnight Run soundtrack includes a synth bass,
arpeggios, and atmospheric chords. Drums and extra synths fade in during
the chase and intensify on high alert. Sanctuary softens the music.
Music pauses with the game. Tracks loop seamlessly and play offline.
The included WAV files were composed with audio/compose.py; Python
is only needed if you want to regenerate the music, not to play.
No downloads or third-party assets are required.

SCOPE AND REPAIR BASELINE (November 5, 2026)
One level, 21 buildings, one thief, one diamond, three AStarGrid2D police,
one bank, one hideout and one sanctuary. See PROTOTYPE_SCOPE_REFERENCE.md for the
synchronized scope, acceptance matrix, milestones and remaining findings.
There are title, pause, victory and loss overlays; the HUD includes lives,
timer, diamond status, alert status, contextual hints and M/N/V indicators.
Seven effects (step, siren, diamond, safe, hit, win, gunshot) share eight
SFX players. Two additional players provide the adaptive music stems.

The third officer starts on a clear street at (20, 10). All officers use
guarded grid queries and prefer routes around the sanctuary barrier.
Player and police movement sweep against expanded building rectangles,
slide along walls, and stay inside the 0.4-21.6 map perimeter.
Police contact, bullets and active lasers each cost one life. Sanctuary
saves an in-run respawn position; it does not save progress to disk.

Verification:
Current repair results and screenshots: verification/RESULTS.md.
The top-level verification.log is an older, pre-repair test run.
Godot_v4.7.2-stable_win64_console.exe --headless --path DiamondHeist --script res://tests.gd
Use the actual installed engine path; the command above is a placeholder
executable name. The existing Play.cmd path is installation-dependent.
Rendered audit (requires a graphical renderer):
Godot_v4.7.2-stable_win64_console.exe --path DiamondHeist --script res://preview.gd -- --audit
The audit writes six screenshots to DiamondHeist/verification/ without
replacing the original preview.png. It simulates Shift + movement inputs;
it is not a substitute for a human assessment of game feel.
