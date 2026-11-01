# Recall or Fall

A small Godot 4 prototype for our single-player color-memory game. This first
version establishes the sky arena, running movement and third-person camera.

## Open and play

1. Clone this repository with GitHub Desktop, or download the source.
2. In **Godot 4.7**, choose **Import** and select `project.godot` in this folder.
3. Let Godot import the character, then press **F5** to run the project.
4. Click the game window to capture the mouse if needed.

No paid assets, external Godot plugins or extra packages are required. The
project uses the Compatibility renderer. Godot's `.godot` cache is generated
locally and is intentionally excluded from Git.

## Controls

| Input | Action |
| --- | --- |
| WASD / arrow keys | Run relative to the camera |
| Hold Shift while moving | Walk slowly |
| Mouse | Orbit the third-person camera |
| R | Return to the middle tile |
| Esc | Release the mouse and stop walking |
| Left click in game | Capture the mouse again |

Walking off the outside edge returns the character to the center after a short
fall. This is a development reset, without a fall animation or life penalty.

## Included in this first version

- A floating **3 × 3** board with nine different colors.
- **3.4 × 3.4 meter** thin, saturated-color tiles, with narrow traversable seams.
- Johnny Rouddro's original Godot-Chan character and its idle/walk/run animations.
- Camera-relative running at **5.2 m/s**, or **1.8 m/s** when holding Shift.
- Smooth acceleration, turning, idle/walk/run blending and mouse orbit.
- A closer, slightly offset third-person camera, framing the character from
  mid-screen toward the bottom, based on the supplied video reference.
- A sky, clouds, sunlight and an on-screen control guide.

The memory rounds, gray-out phase, target prompt, three-minute win condition,
lives, jumping, rolling and fall animation are not implemented in this prototype.

## Where to work

| File | Responsibility |
| --- | --- |
| `scenes/main.tscn`, `scripts/main.gd` | Connect the independent systems |
| `scenes/arena.tscn`, `scripts/arena.gd` | Board construction, tile colors, sky |
| `scenes/player.tscn`, `scripts/player.gd` | Character movement and idle/walk/run blending |
| `scripts/camera_rig.gd` | Mouse orbit and camera settings |
| `scripts/hud.gd` | The prototype control guide |
| `assets/character/` | Original imported character asset |

The arena exposes tile-coordinate, color and tile-body lookup methods so the
round system can be added later. Movement and camera parameters are exported
in the Inspector. Change tile size on the Arena node or in `arena.gd`.

## Working together

The repository owner can invite teammates at **Settings → Collaborators**.
After accepting the invitation, each teammate can clone the same repository.
Use a branch per feature, pull before starting, commit a small coherent change,
then open a pull request. Coordinate before editing the same `.tscn` file.
Commit the `.uid` and `.import` metadata Godot creates; do not commit `.godot/`.

## Asset and source credits

The requested tutorial is [Godot Third Person Control – Intro, by Johnny Rouddro](https://www.youtube.com/watch?v=rgpcSJTTGoc).
Its original project targets Godot 3; this prototype imports the **exact original
`Godot_Chan_Stealth.glb` model** from the
[video's source repository](https://github.com/JohnnyRouddro/Godot_Third_Person_Controller)
directly into Godot 4.7. The original `idle`, `walk_forward` and `run_forward`
clips are blended continuously according to movement speed. The 0.6-second run
cycle plays at its original rate. The 1.2-second walk cycle plays at 1.09× speed.

The camera framing, tile proportions and travel speed are estimates based on
the team's reference video, not extracted parameters from the original game.
Current camera settings: 2.8 m spring distance, 1.65 m pivot height, 55° vertical
FOV, −18° initial pitch, and a 0.22 m horizontal offset.
The new movement and camera scripts are a simplified implementation inspired
by the tutorial's camera-relative movement and smoothed yaw/pitch approach.

The character and animations are third-party assets, not models authored by our
team. The original repository includes the **Unlicense**, preserved here.
See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and the preserved upstream
license for the precise sources and included file. The prototype was assembled
with AI assistance; follow the course's attribution requirements in reports.

## Check the prototype

From a terminal, with the Godot executable on your path:

```sh
godot --headless --editor --path . --import
godot --headless --path . --script res://tests/smoke_test.gd
```

The smoke test exercises real platform collisions, seam traversal, movement,
skeletal walk/run playback, Shift-to-walk, idle transitions, camera framing,
orbit limits and respawning.
