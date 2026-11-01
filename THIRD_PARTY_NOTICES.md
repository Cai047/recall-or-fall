# Third-party sources

## Original tutorial character and animations — Johnny Rouddro

`assets/character/godot_chan.glb` is an unmodified copy of
`Player/Godot_Chan_Stealth.glb` from the **original tutorial repository**, renamed
only to keep the project's resource path stable. It contains the character,
materials, embedded textures, skeleton and supplied animation clips.

- Requested tutorial: [Godot Third Person Control – Intro](https://www.youtube.com/watch?v=rgpcSJTTGoc).
- Original source: [JohnnyRouddro/Godot_Third_Person_Controller](https://github.com/JohnnyRouddro/Godot_Third_Person_Controller).
- Source commit: `0c4119d32f33a3b2429f6ff044d525545352e139`.
- Original file: [`Player/Godot_Chan_Stealth.glb`](https://github.com/JohnnyRouddro/Godot_Third_Person_Controller/blob/0c4119d32f33a3b2429f6ff044d525545352e139/Player/Godot_Chan_Stealth.glb).
- File SHA-256: `d8d06bbd041ab03247a71336892c486d80704469a0eae7313dbecad104cb65aa`.
- Upstream license: **Unlicense**, preserved at [`third_party/johnny_rouddro/LICENSE`](third_party/johnny_rouddro/LICENSE).

Godot 4 imports the original GLB directly. This prototype uses the original
`idle-loop`, `walk_forward-loop` and `run_forward-loop` clips, imported as `idle`,
`walk_forward` and `run_forward`.
Other supplied clips remain in the original unmodified model but are not used.
Godot extracts the embedded armor, backpack, face and hair textures alongside
the model during import; those generated texture files have the same source.

The prototype uses its own simplified Godot 4 movement and camera scripts,
inspired by the tutorial's camera-relative movement and smoothed yaw/pitch.
An AnimationTree blends the author's original idle/walk/run clips; the character
model and supplied animations were not created by the Recall or Fall team.

The first prototype commit used the same author's later Godot 4 asset. It has
been replaced with the exact video asset to match the requested character and
walking motion. The later asset is no longer part of the current project.
