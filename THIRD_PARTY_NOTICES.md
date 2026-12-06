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

## UI typography

Oxanium by Severin Meyer / The Oxanium Project Authors. The unmodified variable font is distributed under the SIL Open Font License 1.1.

- [Author and font information](https://sev.dev/fonts/oxanium/)
- [Distribution source](https://github.com/google/fonts/tree/main/ofl/oxanium)
- [Bundled license and copyright notice](assets/fonts/OFL.txt)
