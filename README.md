# Recall or Fall

A third-person color-memory game for Godot 4.7.2. Open `project.godot` and run the project to enter the main menu.

## Playing

Move with WASD or the arrow keys, look with the mouse, and hold Shift to sprint after Level 3 unlocks it. Esc opens pause. Controls, mouse sensitivity, music, effects and graphics quality are adjustable in Settings. There is no jump action. R can continue after a successful round; failures retry automatically while lives remain.

Each level has three rounds worth 30, 30 and 40 points. You start with three shared lives. Finishing Level 2, 4 or 6 restores one life, up to three. When the countdown ends, you must be standing on the right tile. You earn points when you complete the whole round.

| Level | Rule |
| --- | --- |
| 1 | 3×3 board, three colors; 5 seconds to memorize and 5 to move. |
| 2 | 4×4 board, three colors; 2 seconds to memorize and 3 to move. |
| 3 | First round teaches sprinting to the far row; its timer starts when movement begins. Later rounds use four colors, 3 seconds to memorize and 3 to move. |
| 4 | Frozen Memory: look around during memorization; movement unlocks after the tiles turn gray. |
| 5 | Delayed Recall: memorize, wait 3 seconds without seeing a target, then move. |
| 6 | Close Shades: distinguish four similar warm colors. |
| 7 | Color Sequence: two targets in rounds 1–2, three in round 3; each has its own 3-second deadline. |
| 8 | Memorize the colors around the 5×5 ring. Half of the tiles are white decoys. When the colors disappear, follow the arrow clockwise by 1–4 tiles, counting white tiles too. Then move to the target color’s new spot. |
| Endless | After Level 8, each round draws one rule from Levels 4–8, including the shifting ring. Lives and score carry over. Your last life ends the run. |

The first round of each campaign level, except the sprint lesson, opens a level introduction. Read the rule, then press Space to start: the character stays still, board colors and targets stay hidden, and no countdown or active run time passes while reading. Space is reserved for this confirmation. Each introduction appears once per level per run; rounds 2–3 and failed-attempt retries continue automatically.

After confirmation, normal preparation lasts its full 2 seconds with movement available. Level 3's sprint lesson begins immediately with a single hint showing the configured sprint key. It skips the introduction and preparation, reveals the board and allows movement; its countdown appears and starts only when the character moves. Retrying the lesson uses the same immediate start. Endless preparation lasts 4 seconds to read the sampled rule and always begins automatically, without Space confirmation. The HUD identifies movement restrictions, target order, remaining time, lives and score. Losing the final life opens Run Summary after the fall feedback.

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

## Competency Claims — Sam (samhyin)

**Main role:** User Interface and Input. **Sub-role:** Gameplay Testing.

 My contribution covers menus, settings and saved preferences, the gameplay HUD, UI/input integration, and regression testing. I extended the team's existing round, movement, camera, audio and tutorial systems. The original campaign rules, board generation, sprint challenge, ring mechanics, checkpoints and standalone tutorial were collaborative or teammate work; I do not claim their original implementation. The evidence below identifies my changes within shared files. I have personally reviewed and explained these UI/input changes; the automated checks are reported separately.

**1. Interaction Design — Mastered (User Experience)**

**Problem and contribution.** Players need to read the current rule, target and deadline while still seeing the tiles. I organized the HUD around the active phase: three hearts and score at the left, progression at the right, and phase/target/timing information above the board. The target uses its actual board color and a name. During a sequence, completed targets receive checkmarks and the current target is identified explicitly. Upcoming answers stay hidden during memorization and WAIT.

**Decisions and evaluation.** I used a transparent background, outlined text and larger target elements, then raised the central group after my play feedback showed that it still occupied too much board space. I also changed the sprint instruction to name the cyan tiles and reflect the player's configured sprint key. These choices address visibility, timing and input clarity together. Text supplements the color cue, but this does not establish that the color-memory game is accessible to every player.

**Evidence and level justification.** Inspect [`update_round()`](scripts/hud.gd#L261), [`_show_sequence()`](scripts/hud.gd#L470), [`_layout()`](scripts/hud.gd#L513), and my [HUD and sprint wording revision](https://github.com/Cai047/recall-or-fall/commit/103e4041adc1c205d5a850d64e6efb43e9c8e822). The [mode-hint checks](tests/ui_flow_test.gd#L154) and [sequence checks](tests/ui_flow_test.gd#L186) verify hidden answers, deadline-based checkmarks and current-target feedback. The Mastered request is based on selecting and revising the presentation for this game's competing visibility demands, explaining the tradeoffs, and evaluating the resulting behavior.

**2. Debugging and Testing — Mastered (Software Engineering)**

**Problem and contribution.** UI failures crossed several boundaries: changing a setting could exit fullscreen, menu input could also reach gameplay, and pausing could alter movement state. I contributed focused regression tests and the corresponding UI/input fixes, including malformed-save recovery, reserved-key validation and legacy Space-binding migration.

**Decisions and evaluation.** The fullscreen defect came from applying a saved window-mode preference during ordinary settings refresh. Fullscreen is now established by [`App._ready()`](scripts/app.gd#L37); [`apply_preferences()`](scripts/app.gd#L248) applies controls, sound, sensitivity and graphics without changing window mode. For Space confirmation, gameplay uses unhandled input so activating a menu button does not also dismiss the next introduction. Tests exercise actual keyboard/mouse events and native window state as well as direct state transitions. An injected failure tests the missing-fall-event recovery path; it is distinct from a physical fall test.

**Evidence and level justification.** The [fullscreen suite](tests/fullscreen_test.gd), [preferences suite](tests/preferences_test.gd), [introduction input cases](tests/level_intro_test.gd#L14), and [airborne fallback case](tests/ui_flow_test.gd#L269) make these failures reproducible. The Mastered request rests on connecting symptoms to their causes, changing the responsible boundary, and checking both recovery and adjacent behavior. Test counts alone are not the justification.

**3. System Interrelations — Mastered (Design)**

**Problem and contribution.** Opening a menu must coordinate the round clock, player physics, camera capture, animations, sound preview and saved settings. My integration gives menus and gameplay explicit control ownership while continuing to use the round controller's authoritative target, lives and score.

**Decisions and evaluation.** The application pauses the gameplay scene tree and releases mouse capture; the audio node remains able to preview settings. Resuming restores the existing round instead of rebuilding it. Losing menu capture must not erase horizontal momentum, while gameplay phases that prohibit movement still stop it. Result recording also rejects the same result twice. This makes the dependencies explicit: UI changes affect presentation and control access, while the round controller determines success and progression. Keeping audio active during pause requires cancelling its preview when play resumes.

**Evidence and level justification.** See [`_load_content()`](scripts/app.gd#L46), [`resume_game()` and `show_menu()`](scripts/app.gd#L99), [`_record_round()`](scripts/app.gd#L260), and the [movement/capture integration](scripts/round_controller.gd#L585). The [pause/settings test](tests/ui_flow_test.gd#L80) checks frozen physics, clocks and tweens alongside a working audio preview. The [second-sequence-target pause test](tests/ui_flow_test.gd#L186) checks target identity, remaining time, position, momentum and score before and after interruption. These interacting constraints and interruption checks support the Mastered request. The later checkpoint implementation in the same application file belongs to my teammate.

**4. Engine Usage — Developed (Software Engineering)**

**Problem and contribution.** The independently developed game and tutorial scenes needed one application shell with usable menus, keyboard focus, consistent settings and persistent records. I implemented the [application scene](scenes/app.tscn), scene-loading/menu integration, and [player preferences](scripts/player_preferences.gd).

**Decisions and evaluation.** CanvasLayer and Containers organize the interface; process modes separate paused gameplay from active menus and audio. Deferred menu focus targets the current controls after rebuilding a page. InputMap updates the real physical-key bindings, releases held actions when remapping, and retains arrow-key alternatives. ConfigFile loading validates types, ranges and duplicate/reserved keys before applying saved data.

**Evidence and level justification.** Inspect [`_focus_menu()`](scripts/app.gd#L158), [`_input()`](scripts/app.gd#L308), and [`load_data()`, `save_data()`, `apply_input()` and `set_binding()`](scripts/player_preferences.gd#L24). The [preferences tests](tests/preferences_test.gd) and [menu/settings tests](tests/ui_flow_test.gd#L80) verify persistence, malformed data, rebinding and focus. This applies Godot services to the distinct problem of integrating the team's scenes, with recovery for ordinary input and storage errors.

**5. Interaction Loops — Developed (User Experience)**

**Problem and contribution.** Players need a continuous path through learning a rule, playing, receiving feedback, retrying and starting a new run. I connected the main/pause/settings/results menus to the campaign and added an introduction that appears once at the first round of each ordinary level.

**Decisions and evaluation.** Reading an introduction freezes the character and timers. Space starts the full preparation period; subsequent rounds and failed-attempt retries continue automatically. The sprint lesson enters movement immediately with one instruction, retaining the original challenge's movement-triggered countdown. Final-life failure leads to Run Summary, and Play again resets run state while keeping preferences and best records. This separates deliberate rule reading from repeated attempts without adding a confirmation to every round.

**Evidence and level justification.** See [`start_round()` and `confirm_level_intro()`](scripts/round_controller.gd#L188), [`new_game()`](scripts/app.gd#L76), and the [introduction, sprint, retry and endless/new-run tests](tests/level_intro_test.gd). My [introduction commit](https://github.com/Cai047/recall-or-fall/commit/18699962187940128dd6152de6d7f3c688fae05d) and [direct-sprint revision](https://github.com/Cai047/recall-or-fall/commit/f9cbd6fa3cbb246fc78da40b1798148cac21c284) show this adaptation of the existing campaign loop. The Developed request concerns the implemented transitions and their behavior under repetition and interruption.

**6. Evaluation and Iteration — Developed (User Experience)**

**Problem and contribution.** I used my own play feedback and the captain's recommendations to revise the UI and entry flow. The documented changes respond to concrete problems:

| Feedback | Revision | Follow-up evidence |
| --- | --- | --- |
| The central HUD occupied too much board space. | Removed the background panel and refined its placement; the final adjustment raised it from y=116 to y=71. | [HUD revision](https://github.com/Cai047/recall-or-fall/commit/103e4041adc1c205d5a850d64e6efb43e9c8e822), [`_layout()`](scripts/hud.gd#L513), and the [upper-screen layout check](tests/ui_flow_test.gd#L35). |
| Confirming an introduction interrupted the sprint lesson. | Allowed immediate movement and kept its countdown idle until movement starts. | [Sprint revision](https://github.com/Cai047/recall-or-fall/commit/f9cbd6fa3cbb246fc78da40b1798148cac21c284) and [`_test_sprint_entry()`](tests/level_intro_test.gd#L110). |
| “Opposite row” did not state the destination clearly enough. | Named the actual target color: cyan in the normal sprint lesson. | [Wording revision](https://github.com/Cai047/recall-or-fall/commit/103e4041adc1c205d5a850d64e6efb43e9c8e822) and the default/rebound-key checks in [`_test_sprint_entry()`](tests/level_intro_test.gd#L110). |

**Level justification and limits.** These are traceable feedback–revision–verification cycles, supporting Developed. The follow-up tests check implementation and preserved behavior. I am not claiming an unfamiliar-player study, measured learning gains, or broad preference based on this feedback.

**7. Versioning and Team Development — Developed (Software Engineering)**

**Problem and contribution.** My UI work had to remain usable as teammates changed the campaign. I kept a dedicated UI branch and used focused revisions for the campaign UI integration, level introductions, sprint entry and later HUD adjustments.

**Evidence.** My commits are [campaign/UI integration](https://github.com/Cai047/recall-or-fall/commit/b0e8d7818035fd31ede3dcc25621c7623c5afa7c), [introductions and input](https://github.com/Cai047/recall-or-fall/commit/18699962187940128dd6152de6d7f3c688fae05d), [sprint entry](https://github.com/Cai047/recall-or-fall/commit/f9cbd6fa3cbb246fc78da40b1798148cac21c284), and [HUD/target wording](https://github.com/Cai047/recall-or-fall/commit/103e4041adc1c205d5a850d64e6efb43e9c8e822). The current history also includes the captain's [checkpoint/ring changes](https://github.com/Cai047/recall-or-fall/commit/492dba2f0954e75ffeaa55dc510e2ba0fe9451ca) and [tutorial update](https://github.com/Cai047/recall-or-fall/commit/e40a0b01441a9f55e9c56071eac1825dded46158).

**Decisions, verification and level justification.** The integration retained the teammates' updates alongside my HUD placement and cyan instruction. Our changes to the shared UI test occupied different regions and merged without a conflict; I do not claim conflict resolution that did not occur. Integration checks covered both the retained input behavior and the updated tutorial. The Developed request is supported by identifiable contribution boundaries, preserved upstream history and verification after integration. The original UI branch and its later campaign integration are not counted as two independent implementations.

**Verification snapshot — December 9, 2026.** On game-code revision `103e404`, the existing [preferences](tests/preferences_test.gd), [level-introduction](tests/level_intro_test.gd), [UI-flow](tests/ui_flow_test.gd) and [native fullscreen](tests/fullscreen_test.gd) suites passed **69, 163, 133 and 26 assertions**, respectively, with zero assertion failures. These 391 assertions are not 391 independent playtests. The current UI-flow suite includes teammate-added checkpoint and tutorial cases. The malformed-save fixture intentionally emits a ConfigFile parser diagnostic while testing recovery. Use the commands in [Checks](#checks); fullscreen verification requires a rendered window. These automated results support the specific claims above and do not replace individual explanation or instructional-team assessment.
