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

Godot 4 imports the preserved original GLB directly. This prototype uses the original
`idle-loop`, `walk_forward-loop` and `run_forward-loop` clips, imported as `idle`,
`walk_forward` and `run_forward`.
Other supplied clips remain in the original unmodified model but are not used.
Godot extracts the embedded armor, backpack, face and hair textures alongside
the model during import; those generated texture files have the same source.

The prototype uses its own simplified Godot 4 movement and camera scripts,
inspired by the tutorial's camera-relative movement and smoothed yaw/pitch.
An AnimationTree blends the author's idle/walk/run clips after retargeting them
to the replacement character. The original character model and supplied
animations were not created by the Recall or Fall team.

The first prototype commit used the same author's later Godot 4 asset. It has
been replaced with the exact video asset to match the requested character and
walking motion. The later asset is no longer part of the current project.

## Active original sky-ninja character — Tripo-generated mesh and rig

`assets/character/sky_ninja.glb` is the active character. The original design
was developed for Recall or Fall: an adult female ninja with silver-blue short
hair, a navy/teal/gold outfit and one sheathed sword across the back. Concept
images and consistent front/side/back views were generated in the user's Tripo
account, followed by Tripo H3.1 modeling and Humanoid auto-rigging with the
Mixamo skeleton preset. The team does not claim manual modeling.

- Tripo source asset: https://studio.tripo3d.ai/workspace/generate/e55017aa-2d7c-4f51-8634-85abf5eef5f8
- Generation date: November 1, 2026.
- Export: 39,113 triangles, one material, three embedded 2K textures and 55 joints.
- Local processing: normalized to approximately 1.7 m, feet at ground level,
  and the three credited tutorial clips retargeted using neutral-pose alignment.
  The generated skin weights, geometry and textures are preserved.
- `sky_ninja.provenance.json` records source hashes, bone mapping and processing.
- Concept generation, retargeting and integration used AI assistance.

The original tutorial asset remains unchanged as an animation source and
fallback. Its Unlicense applies to the tutorial's supplied files; the generated
character comes from the user's Tripo workflow and is documented separately.

## Ninja sprint animation variation

The local `ninja_sprint-loop` clip is an AI-assisted pose variation of the
credited tutorial's `run_forward-loop`, retargeted to the original sky ninja.
It preserves the retargeted run's hips and lower-body motion. Torso, head,
shoulder, arm and hand rotations were posed locally to create a forward lean
with both arms swept backward. The original three animation clips, mesh,
textures, rig and skin weights remain unchanged. No animation or character
asset was taken from the Naruto reference image.

The new clip is imported as `ninja_sprint`; the existing source credits and
upstream Unlicense are retained. Details are recorded in
`assets/character/sky_ninja.provenance.json`.

## Sky ninja falling animation

The active sky ninja includes a new AI-assisted falling clip, `fall_down-loop`,
authored from new skeletal keyframes on the existing Tripo rig. Its arms reach
for balance as the knees alternate, while Godot physics moves the character
downward. The tutorial's supplied falling pose is retained in the unmodified
tutorial model for reference. The existing locomotion and sprint credits still
apply.

## Floating arena scenery

- [Namaqualand Boulder 04](https://polyhaven.com/a/namaqualand_boulder_04) and
  [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01), Poly Haven,
  CC0. The boulder's 1K textures were recompressed and its material was tinted
  to suit the island. Both scans were packed as self-contained GLBs.
- The Great Torii was built for the game using the
  [official Miyajima photographs](https://miyajima.or.jp/english/spot/spot_ootorii.html)
  and the [Prefectural University of Hiroshima diagram](https://www.pu-hiroshima.ac.jp/uploaded/attachment/20890.pdf)
  as design references. The geometry is adapted to the floating island.
- [Rough Wood](https://polyhaven.com/a/rough_wood), Poly Haven, CC0. The 1K
  normal and roughness maps were recompressed for the Great Torii's painted
  timber and roof.
- [Photoreal Woodland Bracken Fern](https://scenecrate.com/free-3d-game-assets),
  SceneCrate, CC0. The standard GLB was converted to Godot-compatible vertex
  data and instanced around the Great Torii.
- [Kloofendal 48d Partly Cloudy (Pure Sky)](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky),
  Poly Haven, CC0. The photographed panorama was resized to 4096 × 2048 and
  blended into haze beneath the arena.
