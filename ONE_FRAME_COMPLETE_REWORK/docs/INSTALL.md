# Installation

The project is delivered as readable Luau source plus the untouched original place file.
The `.rbxl` was NOT modified (it is a binary; no Roblox tooling was available). Two ways to use the source:

## A. Rojo (recommended)
1. Install Rojo 7.x (plugin + CLI).
2. Open `ONE FRAME R6.rbxl` in Studio (it contains `ServerStorage.OF_LabRig`, the `Intent`/`Frame` remotes and the original weapon/cape assets).
3. `rojo serve default.project.json`, connect from the Studio plugin. `src/` overwrites the matching scripts.
   `Intent` and `Frame` RemoteEvents are declared in `default.project.json`; the new `Strike` RemoteEvent is created at runtime by `Match.server.luau`, so no manual instance is needed.
4. Press Play. The world builds on the server a few seconds after start (terrain is written in yielded batches).

## B. Manual
Copy every file under `src/<Service>/` to the same path inside the place (`.server.luau` = Script, `.client.luau` = LocalScript, plain `.luau` = ModuleScript).
New scripts you must add: everything under `ReplicatedStorage/OneFrame/Route`, `VFX`, `World`; `ServerStorage/CombatServer`, `ServerStorage/World/Builder`; `ServerScriptService/World.server`.

## Requirements
- R6 rig (unchanged). `ServerStorage.OF_LabRig` must exist for training dummies (in the original place).
- Game setting: Workspace.Terrain writes allowed (default). StreamingEnabled is not required; if you enable it, tagged-part sway/anomalies only animate streamed-in parts.
- No external assets are used. Particle textures are Roblox built-ins (`rbxasset://textures/particles/*_main.dds`).
