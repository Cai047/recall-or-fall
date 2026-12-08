# Recall or Fall

A third-person color-memory game for Godot 4.7.2. Open `project.godot` and run the project to enter the main menu.

## Playing

Move with WASD or the arrow keys, look with the mouse, and hold Shift to sprint once you clear Level 2. Esc opens pause. Controls, mouse sensitivity, music, effects and graphics quality are adjustable in Settings. There is no jump action. Winning advances you to the next round automatically. If you lose a life and have lives left, the round retries automatically. In **How to play**, press **R** to retry the current step.

Each level has three rounds worth 30, 30 and 40 points. You start with three shared lives. Finishing Level 2, 4 or 6 restores one life, up to three. When the countdown ends, you must be standing on the right tile. You earn points when you complete the whole round.

In campaign and Endless memory rounds, the colors disappear and a **WAIT** countdown holds you in place. It lasts 2 seconds, or 4 seconds in Delayed Recall. When it ends, the target appears and your move timer starts.

| Level | Rule |
| --- | --- |
| 1 | 3×3 board, three colors; 5 seconds to memorize and 5 to move. |
| 2 | 4×4 board, three colors; 2 seconds to memorize and 3 to move. |
| 3 | Four colors on a 4×4 board. All three rounds give you 3 seconds to memorize and 3 to reach the target. |
| 4 | In Frozen Memory, look around from one spot for 3 seconds. Hold still through the 2-second wait, then move for 3 seconds. |
| 5 | In Delayed Recall, memorize for 3 seconds, wait 4 seconds on the gray board, then move for 3 seconds. |
| 6 | Close Shades: distinguish four similar warm colors. |
| 7 | Color Sequence shows two targets in rounds 1–2 and three in round 3. The full sequence appears after one 2-second wait. Each target gets 3 seconds, and the next timer starts as soon as you clear a target. |
| 8 | Memorize the colors around the 5×5 ring. Half of the tiles are white decoys. When the colors disappear, follow the arrow clockwise by 1–4 tiles, counting white tiles too. After the shift, wait 2 seconds, then move to the target color’s new spot. |
| Endless | After Level 8, each round draws one rule from Levels 4–8, including the shifting ring. Lives and score carry over. Your last life ends the run. |

After Level 2, the Sprint Tutorial lets you practice reaching the cyan row. You can move right away, and your first movement starts the countdown. Take as many tries as you need. Your lives, score and run statistics carry over from Level 2. Clearing practice opens Level 3, Round 1.

The first round of each campaign level opens a level introduction. Read the rule, then press Space to start. The character stays still and the board stays hidden while you read. You then have 2 seconds to prepare and can move. Later rounds and retries begin automatically.

After you clear Level 8, the Endless Mode welcome screen lists the five possible rules. Press **Space** to draw the first one. From there, each round gives you 4 seconds to read its rule before memorization begins automatically. Losing your last life opens Run Summary after the fall.

Starting Level 4 or 7 saves a checkpoint for the current run. If you run out of lives during the campaign, Run Summary lets you continue from your latest checkpoint with three lives and the score you had when you reached it. **Restart from Level 1** starts a fresh run and keeps your settings and best score.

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

## Competency Claims

### Qiuxiang Cai

**What project or work is this claim based on?**

These claims are based on *Recall or Fall*. My main role was Animation and Visuals. My work also included the early third-person movement prototype, fall and recovery feedback, and later gameplay changes that I coordinated with the team.

#### Interaction Design · Mastered

**Where can we examine your work?**

- [Sprint practice and unlock prompt changes](https://github.com/Cai047/recall-or-fall/commit/ba1e0f1117ff76b1cf417ae4f52c4c71d4543aef)
- [Godot checks for the prompt, timer, free retries, and Level 3 transition](https://github.com/Cai047/recall-or-fall/blob/95821c71c03bf9272407285b16ff19bf71351624/tests/level_intro_test.gd#L113-L188)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

In one early build I tried, an extra confirmation screen made me stop before I could practice sprinting. A later version let me move right away, but practice still took the place of the first scored round of Level 3. I wanted players to try sprinting as soon as it unlocked, before the four-color challenge began. I moved the lesson between Levels 2 and 3 and asked for “Sprint Unlocked” to be as prominent as the level titles. The prompt tells players to hold their sprint key and head for the cyan tiles.

I kept the immediate movement and the countdown that starts when players move, so they can read the prompt at their own pace. A failed attempt retries without costing a life, and completing practice opens the regular Level 3 introduction without changing the score. I replayed the transition from Level 2 and could go straight from the unlock prompt into practice. The automated checks confirmed that standing still or holding Shift alone leaves the clock stopped, actual movement starts it, and practice preserves lives and score.

**What was your individual contribution?**

I noticed the pause while playing, chose when practice should happen, and specified how prominent the unlock message should be. I tried the revised flow myself and used that comparison to decide to keep it.

**What assistance did you receive?**

The change built on Kai's sprint lesson and Sam's UI. Codex helped implement my changes and write and run the automated checks.

#### Versioning and Team Development · Developed

**Where can we examine your work?**

- [PR #8 into Kai's level branch](https://github.com/Cai047/recall-or-fall/pull/8)
- [PR #9 into Sam's updated UI branch](https://github.com/Cai047/recall-or-fall/pull/9)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

I kept my gameplay proposal on its own branch and targeted Kai's `rounds-per-level` branch. This gave Kai a build with both sets of changes so we could try them together. When I added checkpoints and the shifting ring, I based the follow-up on Sam's updated UI branch so the review showed the new gameplay changes against his current UI. I documented what to try in each PR. GitHub records Kai merging #8 and Sam merging #9.

**What was your individual contribution?**

I decided which changes to group, which branch each PR should target, and what I wanted teammates to try in the combined build.

**What assistance did you receive?**

Codex helped prepare the branches and PRs and run the Godot checks listed in PR #9.

#### Code Standards and Review · Developed

**Where can we examine your work?**

- [Removal of the old campaign reset handlers and introduction of `retry_tutorial_step`](https://github.com/Cai047/recall-or-fall/commit/95821c71c03bf9272407285b16ff19bf71351624)
- [Regression checks for older key bindings](https://github.com/Cai047/recall-or-fall/blob/95821c71c03bf9272407285b16ff19bf71351624/tests/preferences_test.gd#L101-L114)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

While testing the game, I flagged the “Continue after round” setting because campaign rounds already advanced automatically. I wanted R to have one clear use in How to Play. The cleanup removed the campaign's old reset handlers, gave the remaining action the specific name `retry_tutorial_step`, and let the tutorial handle the retry. Since older settings could assign R to movement, a regression test loaded those settings, checked that the conflicting movement key moved to an available key, and reloaded the file to verify the other settings were preserved.

**What was your individual contribution?**

I identified the confusing binding and chose to remove it from the campaign while keeping a way to retry the tutorial step.

**What assistance did you receive?**

Codex implemented the cleanup, migration, and regression tests and ran the checks.
