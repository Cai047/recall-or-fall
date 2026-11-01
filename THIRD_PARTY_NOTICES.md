# Third-party sources

## Godot Chan character and animations — Johnny Rouddro

`assets/character/godot_chan.glb` is the unmodified `GameModules/Player/godot_chan_4.glb` from Johnny Rouddro's official **Godot 4 Third Person Controller – Source Code** download. The file contains the character, materials, textures, skeleton, and animation clips. This prototype uses its idle and walk clips.

Godot extracts the embedded `godot_chan_anime_eye1.png` and `godot_chan_face.png` textures alongside the model during import; those files come from the same asset and have the same source credit.

- Original tutorial requested for this prototype: [Godot Third Person Control – Intro](https://www.youtube.com/watch?v=rgpcSJTTGoc).
- Author's original tutorial repository: [JohnnyRouddro/Godot_Third_Person_Controller](https://github.com/JohnnyRouddro/Godot_Third_Person_Controller). The original is for Godot 3; this project uses the author's Godot 4 release of the same controller project.
- Official Godot 4 source and license listing: [Godot 4 Third Person Controller – Source Code](https://johnnyrouddro.itch.io/godot-4-third-person-controller).
- Official archive: `Godot_4_Third_Person_Controller.zip` (downloaded November 1, 2026).
- Imported character file SHA-256: `c37a51ba9f049491b11ae7352fe6e74cb35cea19bcb69e019bbc8fd7e50f606f`.

The author's official download page lists the **asset license as Creative Commons Zero v1.0 Universal (CC0)** and the **code license as Unlicense**. It also explicitly offers the project as a free download for Godot 4.x. The archive includes the Unlicense text, preserved in [`third_party/johnny_rouddro/LICENSE`](third_party/johnny_rouddro/LICENSE).

- [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)
- [The Unlicense](https://unlicense.org/)

The character and supplied animations were created by their original author, not by the Recall or Fall team. This record is retained for source credit and the course report.

The prototype's movement and camera controller is a simplified adaptation of the tutorial's third-person approach. It does not include the tutorial's complete controller, stance, or jumping systems.
