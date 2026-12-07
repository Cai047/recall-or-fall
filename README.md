Individual Contributions and Competency Claims

Yourui Yang (yyryang-source)

Main Role: Technical Artist

Sub-role: Tutorial and Onboarding

Contribution Overview

I was responsible for developing the technical-art and interactive tutorial systems, connecting visual presentation with core gameplay mechanics. My contributions addressed gameplay fairness, rendering quality, player onboarding, automated testing, and final project delivery. Six source files bearing my author credit contain a combined 1,083 lines, including comments and blank lines.

1. Debugging and Testing — Developed

I developed a dedicated automated testing suite to verify material behavior, tutorial progression, answer validation, collision recovery, and retry mechanisms. I also compared the original project with my feature branch to investigate potential integration regressions and improve implementation reliability.

Evidence:

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/tests/yourui_features_test.gd

2. Versioning and Team Development — Mastered

I independently managed my feature development through a dedicated Git branch, organizing changes into modular components to minimize interference with other developers. I used baseline comparisons, targeted testing, and structured version control to support team integration, reduce potential conflicts, and maintain a reviewable development history.

Evidence:

https://github.com/Cai047/recall-or-fall/commits/feature/yourui-visual-tutorial/

https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial

3. Interaction Design — Developed

I designed and implemented an interactive tutorial that teaches movement, camera control, color memorization, and recall through actual gameplay. The tutorial includes timed challenges, progress validation, immediate feedback, and recovery mechanisms. This system helps new players understand the core gameplay mechanics without relying entirely on written instructions.

Evidence:

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/tutorial/tutorial_controller.gd

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/tutorial/tutorial_hud.gd

4. Engine Usage — Developed

I implemented runtime material management, dynamic visual feedback, conditional emission, and configurable graphics settings using Godot. The three graphics quality presets provide configurable shadows and anti-aliasing, with persistent configuration for subsequent sessions. These features give players greater control over their visual experience.

Evidence:

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/visual/graphics_settings.gd

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/visual/tile_materials.gd

5. Code Standards — Developed

I organized my implementation into modular components with separate responsibilities for rendering, configuration, tutorial logic, and user interface presentation. I used typed interfaces, named constants, defensive validation, and reusable functions to improve maintainability, reduce unnecessary dependencies, and facilitate collaborative development.

Evidence:

https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial/scripts/visual

https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial/scripts/tutorial

6. Game Systems — Developed

I implemented visual systems that directly support the game's central memory mechanic by concealing tile colors during recall and revealing appropriate visual feedback afterward. This contributes to gameplay fairness and consistency. I also developed a five-state tutorial system with answer validation, failure detection, retry logic, and state restoration.

Evidence:

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/visual/visual_manager.gd

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/scripts/tutorial/tutorial_controller.gd

7. Evaluation and Iteration — Developed

I evaluated my implementation through dedicated feature tests, baseline comparisons, and manual gameplay verification. Both the earlier baseline and my feature branch reported 67 smoke checks with nine failures. The matching results helped investigate potential integration risks without attributing existing failures to my implementation. Final automated validation remains necessary.

Evidence:

https://github.com/Cai047/recall-or-fall/blob/feature/yourui-visual-tutorial/tests/yourui_features_test.gd

Additional Contributions — Web Release and Festival Delivery

Beyond my assigned programming responsibilities, I took responsibility for preparing the browser-compatible game release, publishing the game on itch.io, verifying browser gameplay, creating the festival presentation, preparing the game QR code, and recording and submitting the final gameplay trailer.

These contributions helped transform the team's development build into an accessible and presentable game suitable for public demonstration.

Playable Game:

https://bestkevin123.itch.io/recall-or-fall

Final Trailer:

https://drive.google.com/file/d/1Ux49oPtmuY6LSpxWDIpeHre4VqXzFf-W/view

Team Integration:

https://github.com/Cai047/recall-or-fall/pull/10

Conclusion

My contributions extend across technical implementation, core gameplay systems, player experience, software verification, collaborative development, and final product delivery. By combining technical-art development with interactive tutorial design and release preparation, I contributed to both the functionality of the game and its readiness for the final festival.

Existing assets and shared gameplay systems remain collaborative team work. The competency levels listed above represent my requested assessment levels.
