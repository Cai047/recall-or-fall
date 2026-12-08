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

I played two versions of the sprint lesson. In the first, I had to press another key before I could move. In the second, I could move right away, but the practice was still part of Level 3's scored rounds. I decided to keep the second version's immediate movement and put practice just after Level 2, when sprint unlocks. That gives the player a chance to learn the new control before they have to memorize four colors.

When I tried the new transition, I asked for “Sprint Unlocked” to be white and the same size as the “Four Colors” title. I wanted the player to see what had unlocked first, then read the instruction to hold Shift and run to the cyan tiles. I replayed the end of Level 2 and could go straight from reading the prompt to trying the move. I kept that flow. The Godot checks confirmed that the timer waits for actual movement, that a failed attempt gives a free retry, and that finishing practice opens the regular Level 3 introduction with the same score and lives.

**What was your individual contribution?**

I identified the two interruptions in play, chose where the lesson fit, and specified how the unlock and instructions should appear. My own replay let me compare the order and feel of the screens. The automated checks verified the timing, retry, and score rules behind that experience.

**What assistance did you receive?**

I built on Kai's sprint lesson and Sam's UI. I asked Codex to connect my chosen flow to the round controller and HUD, including free retries and the return to Level 3. Codex also wrote and ran the Godot checks I cite above.

#### Versioning and Team Development · Developed

**Where can we examine your work?**

- [PR #8 into Kai's level branch](https://github.com/Cai047/recall-or-fall/pull/8)
- [PR #9 into Sam's updated UI branch](https://github.com/Cai047/recall-or-fall/pull/9)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

I wanted Kai and the team to try my rule changes alongside Kai's existing rounds before deciding what belonged in the final game. I chose to keep the proposal separate from my animation branch and use a draft PR targeting Kai's `rounds-per-level` branch. I gave the team a branch they could run and pointed out two things to try, the wait in Level 5 and the time allowed for a three-color sequence. For the later checkpoint and shifting-ring changes, I chose Sam's active UI branch as the review target so he could test the gameplay with his latest menus and HUD. Kai merged PR #8 and Sam merged PR #9.

**What was your individual contribution?**

I made the branch and review decisions. I grouped the changes so each teammate could review them with the system they were working on, and I left the merge decision with that teammate.

**What assistance did you receive?**

I used Codex to carry out the Git commands, prepare the PR descriptions from my instructions, and run the Godot checks listed in PR #9.

#### Code Standards and Review · Developed

**Where can we examine your work?**

- [Removal of the old campaign reset handlers and introduction of `retry_tutorial_step`](https://github.com/Cai047/recall-or-fall/commit/95821c71c03bf9272407285b16ff19bf71351624)
- [Check that R preserves the campaign's automatic advance](https://github.com/Cai047/recall-or-fall/blob/95821c71c03bf9272407285b16ff19bf71351624/tests/ui_flow_test.gd#L258-L269)
- [Regression checks for older key bindings](https://github.com/Cai047/recall-or-fall/blob/95821c71c03bf9272407285b16ff19bf71351624/tests/preferences_test.gd#L101-L111)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

While playing, I saw R listed as “Continue after round” and had to ask what it did. Since campaign rounds already advanced on their own, I asked to remove that extra action from the campaign and agreed to keep R for retrying a step in How to Play. That gave the cleanup a clear rule. The campaign owns round progress, and the tutorial owns its retry. The old campaign reset handlers were removed, and the tutorial now uses `retry_tutorial_step`. One check presses R during the campaign's win feedback and confirms the countdown is still in place. Another loads older settings with R bound to movement and confirms the game picks a free key while preserving the other settings.

**What was your individual contribution?**

I raised the problem from a real playthrough and decided which behavior to remove and which to keep. My feedback set the scope for the code change.

**What assistance did you receive?**

I used Codex to trace the old input handlers and implement the cleanup, including the fix for saved key bindings. Codex wrote and ran the regression checks above.
