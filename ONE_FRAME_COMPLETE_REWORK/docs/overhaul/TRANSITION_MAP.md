# ONE FRAME — Transition Map

| From | To | Trigger / Window | Blend / Safety Rule |
|---|---|---|---|
| `RelaxedSheathed` | `Draw` / `DrawQuick` / `DrawCombat` / `DrawSlow` | Equip input | `transfer=true`; left hand steadies throat, `stow` swaps at end of `t[1]` |
| `Draw*` | `CombatReady` | End of `t[4]` | `D.settle` into asymmetric *chudan* |
| `CombatReady` | `Walk` / `Sprint` | Speed threshold (`1.15` / `14`) | Restored `HipYaw=0.13`, `ChestYaw=-0.10`, grounded foot-plant IK |
| `Cross` | `Reverse` | Light input (`>= impactAt`) | Buffer lead `0.16s`, max hold `0.40s` |
| `Reverse` | `Diagonal` | Light input (`>= impactAt`) | Preserves blade continuity via `difference()` angle wrapping |
| `Diagonal` | `Turn` | Light input (`>= 0.24s`) | Smooth 360° hip-driven `spin` with `D.snapEase` |
| `CombatReady` | `Block` | Guard input | `hold=true` clamps phase at `t[1] + t[2]*contactAt` |
| `Block` | `Parry` | Timed parry (`0.052..0.135s`) | Priority 4 overrides standard swings |
| `Parry` | `Riposte` | Light/Strong in `0.80s` counter window | Priority 4 decisive counter |
| Any active | `Hit` / `Break` / `Interrupt` | Server-authoritative strike | Priority 5/6 hard-cancels active trails via `Slash:cancel()` |
| `CombatReady` | `Sheathe` / `SheatheSlow` / `SheathePostCombat` | Unequip | `sheathAlign=true`; left hand guides *sayaguchi*, blade aligns before `stow -> 1` |


## Rework v2 transition additions
- Aerial --Strong(air, >=.30)--> Plunge
- (airborne idle) --Strong--> Plunge
- Riposte --Light(>=.30)--> Reverse ; Riposte --Strong(>=.34)--> Turn
- Knockdown --(on finish, automatic)--> Recovery (get-up) --> idle
- sheathed --Light/attack+sprint--> DrawQuick ; +active counter--> DrawCombat ; else Draw
- drawn --Sheathe after recent combat--> SheathePostCombat ; else Sheathe
- drawn --H--> Chiburi
