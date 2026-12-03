# Recall or Fall

A third-person memory game on a floating tile board. Memorize the colors, find the requested color after the board turns gray, and stay on a matching tile. Correct answers advance the round; failed attempts retry automatically.

Open `project.godot` in Godot 4.7.2 and press F5 (Run Project). The entry scene is `scenes/app.tscn`.

## Playing

- **Play** starts a fresh run. Each round opens with a three-second `ROUND` screen. Movement, camera look, and the memory timer stay locked until the introduction ends.
- **WASD / arrow keys** move; **mouse** rotates the camera. **Shift** sprints once the board reaches 5×5.
- **Space** jumps when grounded. Press again after landing for another jump; holding the key does not repeat. Jump can be rebound in Settings. Land on the correct tile before the answer timer expires.
- **R** retries the current round, or continues after a correct result. **Esc** pauses or resumes. Losing window focus pauses automatically.
- The upper-center HUD shows the memory countdown, then the target's name, swatch, and movement countdown. Results appear briefly between rounds.
- The pause menu shows cleared rounds, failed attempts, active play time, and saved best results. **End run** opens the run summary. Failure keeps the existing automatic retry flow.
- **How to play** opens the existing interactive tutorial. **Enter** advances its instructions, the configured retry key retries a step, and **F1** exits it. Completing the tutorial and pressing Enter starts a fresh run.

The game starts fullscreen. Menus and settings keep that display mode, including when loading older windowed preferences or restoring defaults.

Menus support mouse, Tab/Shift+Tab, and Enter. Settings provide control rebinding, mouse sensitivity, separate music/effects volumes, countdown preview, and three graphics presets. Reserved menu keys and conflicting bindings are rejected; arrows remain available as movement alternatives. Restore defaults keeps best results. Changes apply immediately; **Save & back** or **Esc** saves them.

Settings and best results use Godot's `user://player_settings.cfg`; the existing graphics integration uses `user://graphics_settings.cfg`. Best round means the highest cleared round. Best streak counts consecutive successful rounds. Tutorial activity does not count toward results.

## Testing and debugging

F3 toggles an optional diagnostic display during play. It includes the phase, clock, round, board size, layout code, target ID, tile coordinates, input lock, mouse capture, and frame rate. The display is hidden by default. A board layout can be reproduced by launching with `-- --board=v1-SIDE-COLORS-SEED`. This reproduces the layout, not target selection or player input; runs using that argument do not update best results.

Run from the project directory with the course engine's executable in place of `godot`:

```sh
godot --headless --editor --path . --quit
godot --headless --fixed-fps 60 --path . --script res://tests/preferences_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/ui_flow_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/jump_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/smoke_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/role3_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/yourui_features_test.gd
```

The UI tests cover round introduction, pause/resume, menus, settings integration, automatic retries, statistics, and tutorial transitions. Preference tests cover persistence and rejected input. Existing suites cover movement, board generation/lookup, audio, materials, and tutorial behavior. Automated checks do not replace observing players use the game.

Fullscreen behavior requires a real window. Run `godot --windowed --fixed-fps 60 --path . --script res://tests/fullscreen_test.gd` to verify automatic fullscreen startup with older settings and fullscreen retention across menu actions.

## Integration and ownership

This UI/Input work builds on the team's merged systems at `1033fc0`:

| Area | Existing contribution | UI/Input integration |
| --- | --- | --- |
| Round rules | suzkai: phases, timing, result checks, progression | Frozen introduction, complete pause, outcome statistics |
| Animation and scenery | Qiuxiang Cai: character/tile animation, feedback, recovery fade, environment | Keep effects; replace persistent corner notices with transient HUD |
| Board and audio | BoAlanL: seeded generation, tile lookup, replay codes, synthesized audio | Settings controls, saved volume, pause-aware audio preview |
| Movement | wenhao12344: movement tuning and movement during memorization | Remapping, sensitivity, camera/input ownership |
| Technical art and tutorial | Yourui Yang: materials, graphics presets, interactive tutorial | Menu entry/exit, pause support, current control labels |

The UI coordinator is [app.gd](scripts/app.gd), persistence/input validation is [player_preferences.gd](scripts/player_preferences.gd), and the transient HUD is [hud.gd](scripts/hud.gd) with [hud_view.tscn](scenes/hud_view.tscn). Round outcomes remain owned by [round_controller.gd](scripts/round_controller.gd). The app owns menu input and scene pausing; existing scenes retain their standalone behavior when opened independently.

See [third-party sources](THIRD_PARTY_NOTICES.md) for asset attribution.
