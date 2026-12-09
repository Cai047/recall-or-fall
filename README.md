# Recall or Fall

A third-person color-memory game for Godot 4.7.2. Open `project.godot` and run the project to enter the main menu.

## Project Resources

- [Play Recall or Fall on itch.io](https://bestkevin123.itch.io/recall-or-fall)
- [Recall or Fall Press Kit](https://cai047.github.io/recall-or-fall-press-kit/)
- [Watch Trailer](https://drive.google.com/file/d/1Ux49oPtmuY6LSpxWDIpeHre4VqXzFf-W/view)
- [Team Roles and Contributions](#team-roles-and-contributions)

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

## Known Issues

No known gameplay issues at this time.

## Development Notes

<details>
<summary>Board replay and automated checks</summary>

### Reproducing a board

F3 toggles the gameplay debug display, including its board code. Start a fixture with `godot --path . -- --board=CODE`. Codes store the layout seed, level, round, sampled mode and applicable sequence length/ring state; actual answers still depend on player movement and normal rule timing. Older codes migrate across the inserted levels. Replay fixtures do not update best records. `--debug-gameplay` enables the development-only N round skip.

### Checks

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

</details>

UI typography uses Oxanium under SIL OFL 1.1. See [third-party notices](THIRD_PARTY_NOTICES.md) and the [bundled font license](assets/fonts/OFL.txt).

## Team Roles and Contributions

### Kai Suzuki — Game Logic and Game Feel

Built the original round controller, which runs the memory phase, hides the colors, shows the target, and checks the result. Added the three-round level structure, the first sprint lesson, and the original ring board with an open center.

[Round controller](https://github.com/Cai047/recall-or-fall/pull/1) · [Three rounds per level](https://github.com/Cai047/recall-or-fall/commit/286f807) · [Sprint lesson](https://github.com/Cai047/recall-or-fall/commit/da522df) · [Ring board](https://github.com/Cai047/recall-or-fall/commit/d533864)

### Hao Yin (Sam) — UI and Input

Built the menus, settings, and in-game HUD, and connected them to the campaign. Added level introductions so players can read the rules before the timer starts. Updated the target colors, countdown, and other prompts so players could read them without losing sight of the board.

[Campaign and UI integration](https://github.com/Cai047/recall-or-fall/commit/b0e8d78) · [Level introductions](https://github.com/Cai047/recall-or-fall/commit/18699962) · [HUD update](https://github.com/Cai047/recall-or-fall/commit/103e404)

### Yifan Li — Board Generation and Audio

Built the balanced board generator and replay codes. The board uses the same tile lookup for drawing the grid and checking where the player landed, so a tile keeps its identity even when its color is hidden. Added music, countdown and result sounds, and separate music and effects volume controls.

[Board and audio PR](https://github.com/Cai047/recall-or-fall/pull/3)

### Qiuxiang Cai — Animation, Visuals, and Campaign Design

Worked on the early third-person prototype, ninja animations, fall and retry feedback, and the floating arena with the Great Torii. Designed and playtested later campaign changes, including timed color sequences, checkpoints, and randomized Endless rounds. Built on Kai’s ring layout by adding white decoys and a rule that shifts the colors around the ring. After trying the sprint lesson, moved it between Levels 2 and 3 so players could practice without losing lives or changing their score.

[Character and arena PR](https://github.com/Cai047/recall-or-fall/pull/2) · [Campaign changes PR](https://github.com/Cai047/recall-or-fall/pull/10) · [Sprint practice](https://github.com/Cai047/recall-or-fall/commit/ba1e0f1)

### Wenhao Liu — Movement and Camera Tuning

Tuned the existing player and camera setup. Adjusted sprint speed, acceleration, braking, turning, and gravity. The final campaign scene uses those movement settings.

[Movement and camera PR](https://github.com/Cai047/recall-or-fall/pull/5)

### Yourui Yang — Technical Art and Onboarding

Built the tile materials, target highlights, and graphics quality presets. Created the original interactive **How to Play** tutorial, where players practice moving, looking around, memorizing colors, and choosing a tile. Added tests for tutorial progress and visual behavior.

[Technical art and tutorial PR](https://github.com/Cai047/recall-or-fall/pull/4)

## Competency Claims

- [Qiuxiang Cai (Cai047)](#qiuxiang-cai-cai047)
- [QuantumPhantom-SWMWL3P (BoAlanL)](#quantumphantom-swmwl3p-boalanl)
- [Yourui Yang](#yourui-yang-yyryang-source)
- [Kai Suzuki](#suzkai)

---

### Qiuxiang Cai (Cai047)

**What project or work is this claim based on?**

These claims are based on *Recall or Fall*. My main role was Animation and Visuals. My work also included the early third-person movement prototype, fall and recovery feedback, and later gameplay changes that I coordinated with the team.

---

#### Interaction Design — Mastered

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

---

#### Versioning and Team Development — Developed

**Where can we examine your work?**

- [PR #8 into Kai's level branch](https://github.com/Cai047/recall-or-fall/pull/8)
- [PR #9 into Sam's updated UI branch](https://github.com/Cai047/recall-or-fall/pull/9)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

I wanted Kai and the team to try my rule changes alongside Kai's existing rounds before deciding what belonged in the final game. I chose to keep the proposal separate from my animation branch and use a draft PR targeting Kai's `rounds-per-level` branch. I gave the team a branch they could run and pointed out two things to try, the wait in Level 5 and the time allowed for a three-color sequence. For the later checkpoint and shifting-ring changes, I chose Sam's active UI branch as the review target so he could test the gameplay with his latest menus and HUD. Kai merged PR #8 and Sam merged PR #9.

**What was your individual contribution?**

I made the branch and review decisions. I grouped the changes so each teammate could review them with the system they were working on, and I left the merge decision with that teammate.

**What assistance did you receive?**

I used Codex to carry out the Git commands, prepare the PR descriptions from my instructions, and run the Godot checks listed in PR #9.

---

#### Code Standards and Review — Developed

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

---

### QuantumPhantom-SWMWL3P (BoAlanL)

Role 3: Procedural Content Design and Audio

---

#### Code Standards and Review — Mastered (requested)
**Evidence:** [Board lookup](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/scripts/board_map.gd#L41-L66), [boundary tests](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/tests/role3_test.gd#L83-L125), [PR #7 review request](https://github.com/Cai047/recall-or-fall/pull/7) and [audio fix](https://github.com/Cai047/recall-or-fall/commit/3b6e93e121a0fe3df701e806a981ac271bbefa25).

**Explanation:** My Role 3 board map gives rendering and scoring the same rule for tile ownership. Hiding a tile preserves its color ID, and a point in the gap between tiles has no owner. The boundary test makes that rule precise: `(2, 0, 2)` is on the last tile, while `(2.001, 0, 2)` is outside. In PR #7, suzkai requested my review of a change that affected round audio. My review recommendation is to keep the rule for whether Sequence is active in the round controller and add a Warm + Sequence regression case. An ordinary round and a Sequence-only round behaved identically before and after the fix. The combined round exposed the defect: the old code replaced the step chime with a countdown tick because it checked only the primary rule. suzkai’s fix preserved the chime when Sequence was the secondary rule.

**Cited:** I wrote the Role 3 board implementation with help from ChatGPT, which generated the initial code and tests. ChatGPT also compared the two audio versions and helped draft this claim.

---

#### Evaluation and Iteration — Mastered (requested)
**Evidence:** [Difficulty progression change](https://github.com/Cai047/recall-or-fall/commit/13b4b01dce3d8574c22d967c70ae329c07efc70d), [timed color sequences](https://github.com/Cai047/recall-or-fall/commit/5e8b69347b14fc806e338bafc448e816d6960b3b) and [Role 3 countdown checks](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/tests/role3_test.gd#L133-L155).

**Explanation:** I played several rounds and suggested increasing the difficulty as players advanced. My feedback was about replayability: once a player knows how to memorize the board and reach a target, later levels need to ask more of that same skill. The team explored two ways to do that. In one revision, suzkai shortened the movement window by half a second on even-numbered levels and the memorization window by half a second on every third level, down to four and three seconds respectively. In another, Cai047 added timed color sequences, so players had to remember an order as well as a location. The tradeoff matters for my audio work: a shorter timer adds pressure, while a consistent countdown still tells the player how much time remains. My contribution to this iteration was the playtest feedback. My teammates implemented the linked changes.

**Cited:** I wrote the audio implementation with help from ChatGPT, which generated the initial code and tests. I also tested the audio by playing the game several times. ChatGPT ran the two mixes on a separate copy of the project and helped draft this claim. The reported measurements came from Godot’s audio players.

---

#### Versioning and Team Development — Developed (requested)
**Evidence:** [PR #3 commits](https://github.com/Cai047/recall-or-fall/pull/3/commits), [merge commit](https://github.com/Cai047/recall-or-fall/commit/5377d1f92f26df9fcc7523fa7a4303944aeb85a2) and [integration test](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/tests/role3_test.gd#L17-L43).

**Explanation:** My Role 3 contribution went through PR #3 under my account, `BoAlanL`. The branch has three focused commits: one for board generation and tile lookup, one for round audio and volume controls, and one that exercises both features through the main game scene. This gives the round-controller developer a specific change to inspect when scoring or countdown behavior changes. On December 2, suzkai merged all three commits into `main`. After two further PR merges, the Role 3 suite passed all 51 checks on a clean export of team commit `1033fc0` in Godot 4.7.2. That later run verifies that the board and audio still worked together after other teammates’ changes.

**Cited:** Codex helped prepare the Git submissions, verified the merge, and helped draft this claim. Codex ran the 51 automated checks on the merged project.

---

### Yourui Yang (yyryang-source)

- **Main Role** — Technical Artist

- **Sub-role** — Tutorial and Onboarding

#### Contribution Overview

I was responsible for developing the technical-art and interactive tutorial systems, connecting visual presentation with core gameplay mechanics. My contributions addressed gameplay fairness, rendering quality, player onboarding, automated testing, and final project delivery.

---

#### Debugging and Testing — Developed

I developed a dedicated automated testing suite to verify material behavior, tutorial progression, answer validation, collision recovery, and retry mechanisms. I also compared the original project with my feature branch to investigate potential integration regressions and improve implementation reliability.

**Evidence**

- [Feature tests](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/tests/yourui_features_test.gd)

---

#### Versioning and Team Development — Mastered

I independently managed my feature development through a dedicated Git branch, organizing changes into modular components to minimize interference with other developers. I used baseline comparisons, targeted testing, and structured version control to support team integration, reduce potential conflicts, and maintain a reviewable development history.

**Evidence**

- [Feature branch commit history](https://github.com/Cai047/recall-or-fall/commits/feature/yourui-visual-tutorial/)
- [Feature branch](https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial)

---

#### Interaction Design — Developed

I designed and implemented an interactive tutorial that teaches movement, camera control, color memorization, and recall through actual gameplay. The tutorial includes timed challenges, progress validation, immediate feedback, and recovery mechanisms. This system helps new players understand the core gameplay mechanics without relying entirely on written instructions.

**Evidence**

- [Tutorial controller](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/tutorial/tutorial_controller.gd)
- [Tutorial HUD](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/tutorial/tutorial_hud.gd)

---

#### Engine Usage — Developed

I implemented runtime material management, dynamic visual feedback, conditional emission, and configurable graphics settings using Godot. The three graphics quality presets provide configurable shadows and anti-aliasing, with persistent configuration for subsequent sessions. These features give players greater control over their visual experience.

**Evidence**

- [Godot scripts](https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial/scripts)
- [Project settings](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/project.godot)

---

Kai Suzuki (suzkai)

I worked mostlyon the round controller.

Presentation build: https://github.com/Cai047/recall-or-fall/commit/95821c71c03bf9272407285b16ff19bf71351624

---

#### Code Standards and Review — Developed

**Evidence**

- [Original round variations](https://github.com/Cai047/recall-or-fall/commit/64bfb16f907576fc411eb01833a96dcdd89260af)
- [Ring board](https://github.com/Cai047/recall-or-fall/commit/d5338647396ab4c7677500cc43faa0206ef52ec3)
- [Cai’s shifting rings and landing tests](https://github.com/Cai047/recall-or-fall/commit/492dba2f0954e75ffeaa55dc510e2ba0fe9451ca)
- [Review of the Sequence audio](https://github.com/Cai047/recall-or-fall/blob/d5a0e396f5dfd85c50f580a2d633897f8e993887/README.md#L152-L157)
- [Fix for the Sequence chime](https://github.com/Cai047/recall-or-fall/commit/3b6e93e121a0fe3df701e806a981ac271bbefa25)

**What I changed and why**

When I adapted Cai’s round variations for the ring, we had to account for the missing center tiles. I marked holes with -1 so the arena skips their collisions, routed the player around the edge, and rejected boards with no playable tiles.

Fix on the audio in PR #7. Suggested keeping the rule check in the round controller. My fix on rounds-per-level uses check_variation() so the step chime still plays when Sequence is the second rule.

**Results**

Falling through the middle cost one life and restarted the same round on a perimeter tile.

---

#### Versioning and Team Development — Developed

**Evidence**

- [Three rounds per level](https://github.com/Cai047/recall-or-fall/commit/286f8071a93aa9c90c80c1b37eef70805a8313c0)
- [My sprint tutorial](https://github.com/Cai047/recall-or-fall/commit/da522dfdfb0d7c33218723b62d04c69eeb1f4310)
- [Cai’s randomized Endless rules](https://github.com/Cai047/recall-or-fall/commit/64bfb16f907576fc411eb01833a96dcdd89260af)
- [Merge of Cai’s changes](https://github.com/Cai047/recall-or-fall/commit/24372f2b5a8ab676f35b00df8763bb16455eeaed)
- [Sam’s campaign and HUD integration](https://github.com/Cai047/recall-or-fall/commit/b0e8d7818035fd31ede3dcc25621c7623c5afa7c)
- [Cai’s sprint practice](https://github.com/Cai047/recall-or-fall/commit/ba1e0f1117ff76b1cf417ae4f52c4c71d4543aef)

**What I changed and why**

Cai’s Endless rules and my sprint tutorial both changed how rounds start in round_controller.gd. When I merged his PR #8 into my rounds-per-level branch, I kept the immediate start for sprint practice and the rule preview for Endless.

**Results**

Sprint retries don't affect your lives and Endless showed the rule before memorization.
