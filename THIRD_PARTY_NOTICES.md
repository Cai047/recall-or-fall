# Third-party sources

Johnny Rouddro’s tutorial served as a learning reference. The project adapts
its idle, walk, and run clips to Sky Ninja, whose model and rig were generated
with Tripo. [Tutorial video](https://www.youtube.com/watch?v=rgpcSJTTGoc) ·
[Upstream Unlicense](third_party/johnny_rouddro/LICENSE)

## Sprint tuning

Qiuxiang Cai reviewed the sprint pose and asked for a deeper forward lean
across several revisions, with both arms swept back throughout the stride.
The animation edits adjusted chest and arm rotations while retaining the
tutorial run’s hip and leg motion. A check across the full loop confirmed
that both hands stayed behind the shoulders.

## Fall and recovery

The fall uses new keyframes that extend the arms for balance and
alternate the knee bends. Godot blends in the pose when the character loses
ground contact and starts descending, then clears it on respawn. Qiuxiang
asked for an automatic return to the board and flagged an abrupt screen
flash. The recovery now fades to dark over the final 0.20 seconds before
respawn, then reveals the board over 0.32 seconds.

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

## UI typography

Oxanium by Severin Meyer / The Oxanium Project Authors. The unmodified variable font is distributed under the SIL Open Font License 1.1.

- [Author and font information](https://sev.dev/fonts/oxanium/)
- [Distribution source](https://github.com/google/fonts/tree/main/ofl/oxanium)
- [Bundled license and copyright notice](assets/fonts/OFL.txt)
