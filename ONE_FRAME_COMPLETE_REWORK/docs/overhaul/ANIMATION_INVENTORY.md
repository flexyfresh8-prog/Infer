# ONE FRAME — Animation Inventory (Overhaul)

Total authored procedural moves in `Motion.luau`: **29** (16 original `AttackOrder` IDs preserved + 6 new lifecycle moves + 7 defense/reaction studies + `Swing`).

| Move | Category | Load (`t[1]`) | Active (`t[2]`) | Zanshin/Follow (`t[3]`) | Recover (`t[4]`) | Total |
|---|---|---:|---:|---:|---:|---:|
| Cross | Combat | 0.120s | 0.105s | 0.155s | 0.220s | 0.600s |
| Reverse | Combat | 0.100s | 0.105s | 0.165s | 0.220s | 0.590s |
| Overhead | Combat | 0.185s | 0.100s | 0.195s | 0.260s | 0.740s |
| Rising | Combat | 0.150s | 0.110s | 0.175s | 0.210s | 0.645s |
| Diagonal | Combat | 0.145s | 0.100s | 0.175s | 0.220s | 0.640s |
| Thrust | Combat | 0.105s | 0.082s | 0.130s | 0.190s | 0.507s |
| Lunge | Combat | 0.180s | 0.100s | 0.190s | 0.280s | 0.750s |
| Turn | Combat | 0.165s | 0.175s | 0.210s | 0.280s | 0.830s |
| Heavy | Combat | 0.300s | 0.140s | 0.220s | 0.340s | 1.000s |
| Aerial | Combat | 0.130s | 0.145s | 0.165s | 0.240s | 0.680s |
| Block | Defense | 0.065s | 0.160s | 0.090s | 0.160s | 0.475s |
| Parry | Defense | 0.042s | 0.072s | 0.130s | 0.190s | 0.434s |
| Riposte | Defense | 0.082s | 0.095s | 0.180s | 0.240s | 0.597s |
| Swing | Combat | 0.280s | 0.092s | 0.240s | 0.320s | 0.932s |
| Draw | Lifecycle | 0.280s | 0.620s | 0.260s | 0.300s | 1.460s |
| DrawQuick | Lifecycle | 0.120s | 0.220s | 0.160s | 0.180s | 0.680s |
| DrawCombat | Lifecycle | 0.200s | 0.420s | 0.200s | 0.220s | 1.040s |
| DrawSlow | Lifecycle | 0.420s | 1.020s | 0.340s | 0.360s | 2.140s |
| Sheathe | Lifecycle | 0.160s | 0.240s | 0.280s | 0.220s | 0.900s |
| SheatheSlow | Lifecycle | 0.260s | 0.420s | 0.520s | 0.320s | 1.520s |
| SheathePostCombat | Lifecycle | 0.140s | 0.280s | 0.340s | 0.260s | 1.020s |
| Chiburi | Lifecycle | 0.160s | 0.110s | 0.340s | 0.280s | 0.890s |
| Feint | Reaction | 0.043s | 0.058s | 0.070s | 0.160s | 0.331s |
| Clash | Reaction | 0.035s | 0.066s | 0.120s | 0.247s | 0.468s |
| Blocked | Reaction | 0.034s | 0.071s | 0.105s | 0.220s | 0.430s |
| Miss | Reaction | 0.060s | 0.125s | 0.143s | 0.240s | 0.568s |
| Hit | Reaction | 0.028s | 0.065s | 0.104s | 0.245s | 0.442s |
| Break | Reaction | 0.062s | 0.108s | 0.330s | 0.465s | 0.965s |
| Interrupt | Reaction | 0.040s | 0.045s | 0.065s | 0.145s | 0.295s |

## Named Idle Stances (`Config.Weapon.Stances`)
- `Unarmed` — Relaxed arms-free stance.
- `RelaxedSheathed` — Calm carry with sword resting on left hip scabbard.
- `CombatReady` — Asymmetric *chudan* guard (blade forward across left shoulder line).
- `Focused` — Coiled, lower-weight combat alert.
- `PostCombat` — Slightly lowered, breathing-settled exit guard.
- `LowEnergy` — Heavy, fatigued shoulder drop and deeper stance compression.


## Rework v2 additions (Motion library now 37 moves)
New moves: Plunge (aerial finisher), Recover (get-up).
Lifecycle variants now have full body keys in Combat.luau and are gameplay-reachable:
DrawQuick, DrawCombat, DrawSlow, SheatheSlow, SheathePostCombat, Chiburi.
AttackOrder ids 17..24 appended (append-only). Light/Strong intents now 25/26.
New route: Plunge. New reaction: Recovery (chained from Knockdown).
New slash profile: Plunge.
