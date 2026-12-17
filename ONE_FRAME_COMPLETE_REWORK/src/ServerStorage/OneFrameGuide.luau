-- Studio reference. This module has no gameplay effects.
return [==[
# ONE FRAME · R6 laboratory

Play in the existing Studio session. All movement and review are designed for the native StarterCharacter. Use a single local client for inspection. This place is a development build.

## Desktop controls

| Input | Action |
| --- | --- |
| Mouse | Orbit manually |
| WASD and Shift | Travel and sprint |
| Left mouse | Draw if sheathed; cross swing if drawn |
| 1, 2, 3, 4 | Reverse, overhead, rising, diagonal swings |
| E, R, Z, X, C | Thrust, heavy, lunge, turning, aerial swings |
| G, V | Block pose, parry pose |
| B | Sheathe sword |
| Mouse wheel | Zoom |
| Q | Directional Flash Step or aerial Sky Step when burst allows |
| Space | Jump or ascend in flight |
| F and left Control | Toggle flight and descend |
| Left Alt | Release or recapture the pointer |
| F4 | Open or close previews, tuning and diagnostics |

The temporary test sword uses a configurable two-handed grip. Buttons select authored swing poses; the server simulates the blade along each preset trajectory with bounded torque. There is no direct limb steering, target lock or automatic defensive interception. Transfers, unarmed damage and elimination remain unfinished.

## Review

The Anchor on the center circle holds a stationary blade. Use the preset keys to review authored trajectories and physical contact. Inspect → Velocity and balance shows body direction, support normals, motion vectors and transient contact vectors. Inspect → Tip path plots recent samples. The HUD shows the current swing, burst, exertion, projected leg drift, estimated frame rate and local script time.

Heavy and the other named actions are Studio-only visual studies. They cannot report hits to the server. The test sword and connected fabric rig exist in Play only. Effects start disabled. No gear template is needed.

See docs/CURRENT_STATE.md for remaining work and docs/TEST_MATRIX.md for reproducible tests. The offline viewer in ONE FRAME - R6 Review/index.html includes stationary angles, adjustable playback speed, frame stepping and note export. The six short main videos each show normal and half-speed playback.
]==]