# Recall or Fall

A third-person color-memory game for Godot 4.7.2. Open `project.godot` and run the project to enter the main menu.

## Playing

Move with WASD or the arrow keys, look with the mouse, and hold Shift to sprint once you clear Level 2. Esc opens pause. Controls, mouse sensitivity, music, effects and graphics quality are adjustable in Settings. There is no jump action. R can continue after a successful round; failures retry automatically while lives remain.

Each level has three rounds worth 30, 30 and 40 points. You start with three shared lives. Finishing Level 2, 4 or 6 restores one life, up to three. When the countdown ends, you must be standing on the right tile. You earn points when you complete the whole round.

| Level | Rule |
| --- | --- |
| 1 | 3×3 board, three colors; 5 seconds to memorize and 5 to move. |
| 2 | 4×4 board, three colors; 2 seconds to memorize and 3 to move. |
| 3 | Four colors on a 4×4 board. All three rounds give you 3 seconds to memorize and 3 to reach the target. |
| 4 | Frozen Memory: look around during memorization; movement unlocks after the tiles turn gray. |
| 5 | Delayed Recall: memorize, wait 3 seconds without seeing a target, then move. |
| 6 | Close Shades: distinguish four similar warm colors. |
| 7 | Color Sequence: two targets in rounds 1–2, three in round 3; each has its own 3-second deadline. |
| 8 | Memorize the colors around the 5×5 ring. Half of the tiles are white decoys. When the colors disappear, follow the arrow clockwise by 1–4 tiles, counting white tiles too. Then move to the target color’s new spot. |
| Endless | After Level 8, each round draws one rule from Levels 4–8, including the shifting ring. Lives and score carry over. Your last life ends the run. |

After Level 2, the Sprint Tutorial lets you practice reaching the cyan row. Its countdown starts when you move. Take as many tries as you need. Your lives, score and run statistics carry over from Level 2. Clearing practice opens Level 3, Round 1.

The first round of each campaign level opens a level introduction. Read the rule, then press Space to start. The character stays still and the board stays hidden while you read. You then have 2 seconds to prepare and can move. Later rounds and retries begin automatically. Endless preparation lasts 4 seconds to read the sampled rule and also begins automatically. The HUD identifies movement restrictions, target order, remaining time, lives and score. Losing the final life opens Run Summary after the fall feedback.

Starting Level 4 or 7 saves a checkpoint for the current run. If you run out of lives during the campaign, Run Summary lets you continue from your latest checkpoint with three lives and the score you had when you reached it. **Play again** starts a fresh run and keeps your settings and best score.

Central hints use outlined text without a background panel. They sit 45 pixels higher than the previous HUD, leaving more of the board visible below; target swatches, text and timers retain their enlarged sizes, with a compact sequence layout for narrow viewports.

## Reproducing a board

F3 toggles the gameplay debug display, including its board code. Start a fixture with `godot --path . -- --board=CODE`. Codes store the layout seed, level, round, sampled mode and applicable sequence length/ring state; actual answers still depend on player movement and normal rule timing. Older codes migrate across the inserted levels. Replay fixtures do not update best records. `--debug-gameplay` enables the development-only N round skip.

## Checks

Run from the repository with Godot on PATH:

```sh
godot --headless --editor --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/campaign_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/ui_flow_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/level_intro_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/preferences_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/role3_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/yourui_features_test.gd
godot --path . --windowed --fixed-fps 60 --script res://tests/fullscreen_test.gd
```

The fullscreen suite requires a real window. The preferences suite intentionally loads one malformed file and expects its parser diagnostic while checking safe recovery. Tests use isolated settings fixtures. Visual review and player feedback remain useful alongside these automated checks.

UI typography uses Oxanium under SIL OFL 1.1. See [third-party notices](THIRD_PARTY_NOTICES.md) and the [bundled font license](assets/fonts/OFL.txt).
