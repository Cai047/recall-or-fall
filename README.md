# Recall or Fall

A third-person color-memory game for Godot 4.7.2. Open `project.godot` and run the project to enter the main menu.

## Project Resources

- [Play Recall or Fall on itch.io](https://bestkevin123.itch.io/recall-or-fall)
- [Recall or Fall Press Kit](https://cai047.github.io/recall-or-fall-press-kit/)
- [Watch Trailer](https://drive.google.com/file/d/1Ux49oPtmuY6LSpxWDIpeHre4VqXzFf-W/view)
- **Final version for grading** — [7df8e11](https://github.com/Cai047/recall-or-fall/tree/7df8e11984351768c98f5135b4e538dc4c2bb949)

[Playing](#playing) · [Known Issues](#known-issues) · [Development Notes](#development-notes) · [Team Roles and Contributions](#team-roles-and-contributions) · [Competency Claims](#competency-claims)

---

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

---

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

---

## Competency Claims

- [Qiuxiang Cai (Cai047)](#qiuxiang-cai-cai047)
- [Yifan Li (BoAlanL)](#yifan-li-boalanl)
- [Yourui Yang (yyryang-source)](#yourui-yang-yyryang-source)
- [Kai Suzuki (suzkai)](#kai-suzuki-suzkai)
- [Hao Yin (samhyin)](#hao-yin-samhyin)
- [Wenhao Liu (wenhao12344)](#wenhao-liu-wenhao12344)

### Qiuxiang Cai (Cai047)

**What project or work is this claim based on?**

These claims are based on *Recall or Fall*. My main role was Animation and Visuals. My work also included the early third-person movement prototype, fall and recovery feedback, and later gameplay changes that I coordinated with the team.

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

<a name="quantumphantom-swmwl3p-boalanl"></a>

### Yifan Li (BoAlanL)

*Also listed as QuantumPhantom-SWMWL3P.*

Role 3: Procedural Content Design and Audio

#### Code Standards and Review — Mastered (requested)

**Evidence:** [My board implementation commit](https://github.com/Cai047/recall-or-fall/commit/9e781b21c6efe84a72ddfc61fe205bae088715ee), [shared board lookup](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/scripts/board_map.gd#L41-L66), [board boundary tests](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/tests/role3_test.gd#L83-L125), [PR #7 review request](https://github.com/Cai047/recall-or-fall/pull/7), and [suzkai’s audio fix](https://github.com/Cai047/recall-or-fall/commit/3b6e93e121a0fe3df701e806a981ac271bbefa25).

**Explanation:** I used a shared board map so rendering and scoring agree about which tile owns a position. A tile keeps its color ID when its color is hidden, and a gap between tiles belongs to neither tile. The tests document the boundary rule. On the gapless test board, `(2, 0, 2)` belongs to the last tile, while `(2.001, 0, 2)` is outside. Keeping that rule in one place lets the rendering and scoring code use it consistently.

Suzkai requested my review on PR #7 and implemented the audio fix. The old audio code checked the primary `mode_level`, so a countdown tick could replace the step chime when Sequence was active as a secondary rule. Suzkai changed the audio code to use the round controller’s `check_variation()` method. That gives audio and gameplay the same answer about whether Sequence is active. In the comparison of the old and fixed versions, the ordinary and Sequence-only cases behaved the same. The fix preserved the step chime in the combined Warm + Sequence case.

My follow-up recommendation is to add a regression case with Warm as the primary rule and Sequence as the secondary rule. When the player clears the first target, the test should check that the audio player still has the step chime selected after the countdown update. An ordinary round should still play its countdown tick. This would check both sides of the change: keeping the cue for a new sequence step and preserving countdown feedback in normal rounds.

**Cited:** I worked on the board implementation with ChatGPT, which generated the initial code and tests. ChatGPT compared the two audio versions and helped write this explanation and the proposed regression check.

#### Evaluation and Iteration — Mastered (requested)

**Evidence:** [Shorter timing windows as levels advance](https://github.com/Cai047/recall-or-fall/commit/13b4b01dce3d8574c22d967c70ae329c07efc70d), [timed color sequences](https://github.com/Cai047/recall-or-fall/commit/5e8b69347b14fc806e338bafc448e816d6960b3b), [my round audio implementation](https://github.com/Cai047/recall-or-fall/commit/613f8033df1f68a82ff6a2cd3f5d4c956887fdf0), and [countdown behavior checks](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/tests/role3_test.gd#L139-L155).

**Explanation:** After playing several rounds, I suggested increasing the challenge as players advanced. My concern was replayability. Once players know how to memorize a board and reach one target, later rounds should ask more of that skill. The team explored two ways to do that. Suzkai shortened the time available in some rounds, which puts more pressure on the same task. Cai047 added timed color sequences, which also ask the player to remember the order of the targets. My contribution to those changes was the playtest feedback. My teammates implemented the difficulty and sequence changes.

This tradeoff matters to my audio work because clear timing cues help the player tell how much time remains as the task gets harder. I implemented and played with round-synchronized audio, including a movement cue and distinct countdown tones. The automated checks verify that the cue matches the current timer value, that repeated updates within the same second do not replay it, and that a long frame plays the current cue without playing the missed ticks in sequence. These checks establish the behavior of the timing feedback in the game.

**Cited:** ChatGPT generated the initial audio code and tests and helped draft this claim. I worked on the audio implementation, tried it in the game, and contributed the playtest feedback about difficulty progression.

#### Versioning and Team Development — Developed (requested)

**Evidence:** [PR #3 and its three commits](https://github.com/Cai047/recall-or-fall/pull/3/commits), [merge into `main`](https://github.com/Cai047/recall-or-fall/commit/5377d1f92f26df9fcc7523fa7a4303944aeb85a2), and [Role 3 integration test](https://github.com/Cai047/recall-or-fall/blob/1033fc08b0e785de84b38c34e687460b14d05717/tests/role3_test.gd#L17-L43).

**Explanation:** I submitted my Role 3 work under my `BoAlanL` account in PR #3. The first commit covers board generation and tile lookup. The second covers round audio and volume controls. The third exercises both features in the game scene. That split lets teammates inspect the board rules and audio behavior separately, then see how they work together. Suzkai merged the PR into `main` on December 2. After two more PRs were merged, the Role 3 suite passed all 51 checks on a clean export of team commit `1033fc0` in Godot 4.7.2. That run checked that the board and audio still worked together after the additional integration.

**Cited:** Codex helped prepare the Git submissions, verify the merge, and draft this claim. Codex ran the 51 automated checks on the merged project.

---

### Yourui Yang (yyryang-source)

- **Main Role** — Technical Artist

- **Sub-role** — Tutorial and Onboarding

**Contribution Overview**

I was responsible for developing the technical-art and interactive tutorial systems, connecting visual presentation with core gameplay mechanics. My contributions addressed gameplay fairness, rendering quality, player onboarding, automated testing, and final project delivery.

#### Debugging and Testing — Developed

I developed a dedicated automated testing suite to verify material behavior, tutorial progression, answer validation, collision recovery, and retry mechanisms. I also compared the original project with my feature branch to investigate potential integration regressions and improve implementation reliability.

**Evidence**

- [Feature tests](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/tests/yourui_features_test.gd)

#### Versioning and Team Development — Mastered

I independently managed my feature development through a dedicated Git branch, organizing changes into modular components to minimize interference with other developers. I used baseline comparisons, targeted testing, and structured version control to support team integration, reduce potential conflicts, and maintain a reviewable development history.

**Evidence**

- [Feature branch commit history](https://github.com/Cai047/recall-or-fall/commits/feature/yourui-visual-tutorial/)
- [Feature branch](https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial)

#### Interaction Design — Developed

I designed and implemented an interactive tutorial that teaches movement, camera control, color memorization, and recall through actual gameplay. The tutorial includes timed challenges, progress validation, immediate feedback, and recovery mechanisms. This system helps new players understand the core gameplay mechanics without relying entirely on written instructions.

**Evidence**

- [Tutorial controller](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/tutorial/tutorial_controller.gd)
- [Tutorial HUD](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/tutorial/tutorial_hud.gd)

#### Engine Usage — Developed

I implemented runtime material management, dynamic visual feedback, conditional emission, and configurable graphics settings using Godot. The three graphics quality presets provide configurable shadows and anti-aliasing, with persistent configuration for subsequent sessions. These features give players greater control over their visual experience.

**Evidence**

- [Godot scripts](https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial/scripts)
- [Project settings](https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/project.godot)

---

<a name="suzkai"></a>

### Kai Suzuki (suzkai)

I worked mostly on the round controller.

[Presentation build](https://github.com/Cai047/recall-or-fall/commit/95821c71c03bf9272407285b16ff19bf71351624)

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

---

### Hao Yin (samhyin)

**Main role:** User Interface and Input. **Sub-role:** Gameplay Testing.

My contribution covers menus, settings and saved preferences, the gameplay HUD, UI/input integration, and regression testing. I extended the team's existing round, movement, camera, audio and tutorial systems. The original campaign rules, board generation, sprint challenge, ring mechanics, checkpoints and standalone tutorial were collaborative or teammate work; I do not claim their original implementation. The evidence below identifies my changes within shared files. I have personally reviewed and explained these UI/input changes; the automated checks are reported separately.

#### Interaction Design — Mastered (User Experience)

**Problem and contribution.** Players need to read the current rule, target and deadline while still seeing the tiles. I organized the HUD around the active phase: three hearts and score at the left, progression at the right, and phase/target/timing information above the board. The target uses its actual board color and a name. During a sequence, completed targets receive checkmarks and the current target is identified explicitly. Upcoming answers stay hidden during memorization and WAIT.

**Decisions and evaluation.** I used a transparent background, outlined text and larger target elements, then raised the central group after my play feedback showed that it still occupied too much board space. I also changed the sprint instruction to name the cyan tiles and reflect the player's configured sprint key. These choices address visibility, timing and input clarity together. Text supplements the color cue, but this does not establish that the color-memory game is accessible to every player.

**Evidence and level justification.** Inspect [`update_round()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/hud.gd#L261), [`_show_sequence()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/hud.gd#L470), [`_layout()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/hud.gd#L513), and my [HUD and sprint wording revision](https://github.com/Cai047/recall-or-fall/commit/103e4041adc1c205d5a850d64e6efb43e9c8e822). The [mode-hint checks](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/ui_flow_test.gd#L154) and [sequence checks](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/ui_flow_test.gd#L186) verify hidden answers, deadline-based checkmarks and current-target feedback. The Mastered request is based on selecting and revising the presentation for this game's competing visibility demands, explaining the tradeoffs, and evaluating the resulting behavior.

#### Debugging and Testing — Mastered (Software Engineering)

**Problem and contribution.** UI failures crossed several boundaries: changing a setting could exit fullscreen, menu input could also reach gameplay, and pausing could alter movement state. I contributed focused regression tests and the corresponding UI/input fixes, including malformed-save recovery, reserved-key validation and legacy Space-binding migration.

**Decisions and evaluation.** The fullscreen defect came from applying a saved window-mode preference during ordinary settings refresh. Fullscreen is now established by [`App._ready()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/app.gd#L37); [`apply_preferences()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/app.gd#L248) applies controls, sound, sensitivity and graphics without changing window mode. For Space confirmation, gameplay uses unhandled input so activating a menu button does not also dismiss the next introduction. Tests exercise actual keyboard/mouse events and native window state as well as direct state transitions. An injected failure tests the missing-fall-event recovery path; it is distinct from a physical fall test.

**Evidence and level justification.** The [fullscreen suite](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/fullscreen_test.gd), [preferences suite](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/preferences_test.gd), [introduction input cases](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/level_intro_test.gd#L14), and [airborne fallback case](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/ui_flow_test.gd#L269) make these failures reproducible. The Mastered request rests on connecting symptoms to their causes, changing the responsible boundary, and checking both recovery and adjacent behavior. Test counts alone are not the justification.

#### System Interrelations — Mastered (Design)

**Problem and contribution.** Opening a menu must coordinate the round clock, player physics, camera capture, animations, sound preview and saved settings. My integration gives menus and gameplay explicit control ownership while continuing to use the round controller's authoritative target, lives and score.

**Decisions and evaluation.** The application pauses the gameplay scene tree and releases mouse capture; the audio node remains able to preview settings. Resuming restores the existing round instead of rebuilding it. Losing menu capture must not erase horizontal momentum, while gameplay phases that prohibit movement still stop it. Result recording also rejects the same result twice. This makes the dependencies explicit: UI changes affect presentation and control access, while the round controller determines success and progression. Keeping audio active during pause requires cancelling its preview when play resumes.

**Evidence and level justification.** See [`_load_content()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/app.gd#L46), [`resume_game()` and `show_menu()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/app.gd#L99), [`_record_round()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/app.gd#L260), and the [movement/capture integration](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/round_controller.gd#L585). The [pause/settings test](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/ui_flow_test.gd#L80) checks frozen physics, clocks and tweens alongside a working audio preview. The [second-sequence-target pause test](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/ui_flow_test.gd#L186) checks target identity, remaining time, position, momentum and score before and after interruption. These interacting constraints and interruption checks support the Mastered request. The later checkpoint implementation in the same application file belongs to my teammate.

#### Engine Usage — Developed (Software Engineering)

**Problem and contribution.** The independently developed game and tutorial scenes needed one application shell with usable menus, keyboard focus, consistent settings and persistent records. I implemented the [application scene](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scenes/app.tscn), scene-loading/menu integration, and [player preferences](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/player_preferences.gd).

**Decisions and evaluation.** CanvasLayer and Containers organize the interface; process modes separate paused gameplay from active menus and audio. Deferred menu focus targets the current controls after rebuilding a page. InputMap updates the real physical-key bindings, releases held actions when remapping, and retains arrow-key alternatives. ConfigFile loading validates types, ranges and duplicate/reserved keys before applying saved data.

**Evidence and level justification.** Inspect [`_focus_menu()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/app.gd#L158), [`_input()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/app.gd#L308), and [`load_data()`, `save_data()`, `apply_input()` and `set_binding()`](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/scripts/player_preferences.gd#L24). The [preferences tests](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/preferences_test.gd) and [menu/settings tests](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/ui_flow_test.gd#L80) verify persistence, malformed data, rebinding and focus. This applies Godot services to the distinct problem of integrating the team's scenes, with recovery for ordinary input and storage errors.

**Verification snapshot — December 9, 2026.** On game-code revision `103e404`, the existing [preferences](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/preferences_test.gd), [level-introduction](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/level_intro_test.gd), [UI-flow](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/ui_flow_test.gd) and [native fullscreen](https://github.com/Cai047/recall-or-fall/blob/17b1e8c1e2bc1ec6d491d3dcf6983dbb223dab96/tests/fullscreen_test.gd) suites passed **69, 163, 133 and 26 assertions**, respectively, with zero assertion failures. These 391 assertions are not 391 independent playtests. The current UI-flow suite includes teammate-added checkpoint and tutorial cases. The malformed-save fixture intentionally emits a ConfigFile parser diagnostic while testing recovery. Use the commands in [Checks](#checks); fullscreen verification requires a rendered window. These automated results support the specific claims above and do not replace individual explanation or instructional-team assessment.

---

### Wenhao Liu (wenhao12344)

**What project or work is this claim based on?**

These claims are based on *Recall or Fall*. My assigned role was Movement / Physics / Press Kit and Trailer. The claims below cover my work on the ninja’s movement, the third-person camera, and player controls during rounds.

#### Engine Usage — Developed

**Where can we examine your work?**

- [PR #5 — Godot scene and script changes](https://github.com/Cai047/recall-or-fall/pull/5/files)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

I used Godot’s Inspector to adjust how the ninja starts, stops, turns, and falls. I lowered acceleration from `16.0` to `14.5` and braking from `20.0` to `18.0` to give the character a little more momentum when starting and stopping. I raised turn smoothing from `10.0` to `11.0` so the character faces the direction of travel sooner. I also raised sprint speed from `6.0` to `6.8` to make sprinting feel different from regular running and increased gravity from `22.0` to `24.0` to make falls feel less floaty.

I tried the mouse-controlled third-person camera in-game and was happy with how it felt. This work demonstrates how I used Godot’s scene settings and the existing player controller to adjust specific parts of the game’s movement.

**What was your individual contribution?**

I chose and applied the movement settings and tried the camera in-game.

**What assistance did you receive?**

ChatGPT explained what the movement and camera parameters do and suggested values I could try. I chose and applied the movement settings myself.

#### Versioning and Team Development — Developed

**Where can we examine your work?**

- [PR #5 — Pull request into main](https://github.com/Cai047/recall-or-fall/pull/5)
- [PR #5 — Commit history](https://github.com/Cai047/recall-or-fall/pull/5/commits)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

I used GitHub Desktop to commit and push my Godot changes on `wenhaonewbranch`, then opened PR #5 into `main`. This gave my teammate a place to read the changes and merge them when ready. When my teammate asked for movement during `MEMORIZE`, I committed that change separately so it could be reviewed on its own.

**What was your individual contribution?**

I selected the changed files, created the commits, pushed my branch, and opened the pull request. I left the merge to my teammate.

**What assistance did you receive?**

ChatGPT walked me through selecting files, committing, pushing, and opening a pull request in GitHub Desktop and GitHub.

#### Interaction Design — Developed

**Where can we examine your work?**

- [Movement during the MEMORIZE phase in `scripts/round_controller.gd`](https://github.com/Cai047/recall-or-fall/commit/4991698cd8bcfd175d42ed755a45d2ca9b731881)

**What did you do, and why does it demonstrate this competency at the level you're claiming?**

My teammate pointed out that players could move during the countdown, but the ninja stopped as soon as the game entered `MEMORIZE`. I changed the round controller so players can keep moving while the board colors are visible. This lets them reposition while studying the tiles and makes the transition out of the countdown feel less abrupt. I kept movement disabled during `HIDE` and `CHECK`, where the game hides the colors and checks the player’s position, respectively.

**What was your individual contribution?**

I changed the movement setting for `MEMORIZE` in `scripts/round_controller.gd`.

**What assistance did you receive?**

My teammate reported the issue and asked for the change. ChatGPT helped me locate the phase-specific movement setting. I made the edit in Godot.
