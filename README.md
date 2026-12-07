Individual Contributions and Competency Claims

Yourui Yang (yyryang-source)

Main Role: Technical Artist
Sub-role: Tutorial and Onboarding

Contribution Overview

I was responsible for developing the technical-art and interactive tutorial systems, connecting visual presentation with core gameplay mechanics. My contributions addressed gameplay fairness, rendering quality, player onboarding, automated testing, and final project delivery. Six source files bearing my author credit contain a combined 1,083 lines, including comments and blank lines.

1. Debugging and Testing — Developed

I developed a dedicated automated testing suite to verify material behavior, tutorial progression, answer validation, collision recovery, and retry mechanisms. I also compared the original project with my feature branch to investigate potential integration regressions.

Evidence: tests/yourui_features_test.gd

2. Versioning and Team Development — Mastered

I managed my feature development through an independent Git branch, organizing changes into focused components to minimize interference with other developers. I used baseline comparisons and targeted testing to support integration and maintain a reviewable development history.

Evidence: https://github.com/Cai047/recall-or-fall/tree/feature/yourui-visual-tutorial

3. Interaction Design — Developed

I designed and implemented an interactive tutorial that teaches movement, camera control, color memorization, and recall through actual gameplay. The tutorial includes timed challenges, progress validation, immediate feedback, and recovery mechanisms, helping new players understand the game without relying entirely on written instructions.

Evidence: scripts/tutorial/tutorial_controller.gd

4. Engine Usage — Developed

I implemented runtime material management, dynamic visual feedback, conditional emission, and configurable graphics settings using Godot. The three graphics presets provide configurable shadows and anti-aliasing, with persistent configuration for subsequent sessions.

Evidence: scripts/visual/graphics_settings.gd

5. Code Standards — Developed

I organized my implementation into modular components with separate responsibilities for rendering, configuration, tutorial logic, and user interface presentation. I used typed interfaces, named constants, defensive validation, and reusable functions to improve maintainability and reduce unnecessary dependencies.

Evidence: scripts/visual/ and scripts/tutorial/

6. Game Systems — Developed

I implemented visual systems that support the game's central memory mechanic by concealing tile colors during recall and revealing appropriate feedback afterward. I also developed a five-state tutorial system with answer validation, failure detection, retry logic, and state restoration.

Evidence: scripts/visual/visual_manager.gd

7. Evaluation and Iteration — Developed

I evaluated my implementation through dedicated feature tests, baseline comparisons, and manual gameplay verification. Both the earlier baseline and feature branch reported 67 smoke checks with nine failures. This comparison helped investigate integration risks, although final automated validation remains necessary.

Evidence: tests/yourui_features_test.gd

Additional Contributions

Beyond my assigned programming responsibilities, I handled the browser-compatible game export, itch.io publication, browser gameplay verification, festival presentation, QR code preparation, and final gameplay trailer submission. These contributions helped transform the team's development build into an accessible game suitable for public demonstration.

Playable Game:
https://bestkevin123.itch.io/recall-or-fall

Final Trailer:
https://drive.google.com/file/d/1Ux49oPtmuY6LSpxWDIpeHre4VqXzFf-W/view

My contributions span technical implementation, gameplay systems, player experience, software verification, team collaboration, and final product delivery. Existing assets and shared gameplay systems remain collaborative team work. The competency levels above are requested assessment levels.
