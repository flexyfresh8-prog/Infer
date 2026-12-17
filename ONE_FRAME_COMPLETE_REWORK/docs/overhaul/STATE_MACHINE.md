# ONE FRAME — Animation State Machine

```mermaid
stateDiagram-v2
    [*] --> RelaxedSheathed
    RelaxedSheathed --> Draw: Draw / DrawQuick / DrawCombat / DrawSlow
    Draw --> CombatReady: stow -> 0
    Draw --> Cross: Draw-to-attack cancel
    CombatReady --> Walk: speed > 1.15
    Walk --> Sprint: speed > 14
    Sprint --> Brake: sharp decel
    Brake --> CombatReady
    CombatReady --> LightChain: Cross -> Reverse -> Diagonal -> Turn
    CombatReady --> HeavyChain: Overhead -> Heavy -> Swing
    CombatReady --> Thrust: Forward + Light / Lunge
    CombatReady --> Rising: Back + Light -> Aerial
    CombatReady --> Block: Hold Guard
    Block --> Parry: Tap Guard (0.052..0.135s window)
    Parry --> Riposte: Counter window
    LightChain --> Chiburi: Post-kill flourish
    CombatReady --> Sheathe: Sheathe / SheatheSlow / SheathePostCombat
    Sheathe --> RelaxedSheathed: stow -> 1
```

## Priority Tiers
- Priority 2: Standard attacks (`Cross`, `Reverse`, `Diagonal`, `Turn`, `Overhead`, `Heavy`, `Swing`, `Thrust`, `Rising`, `Aerial`, `Lunge`, lifecycle moves).
- Priority 3: `Feint`, `Miss` (early anticipation cancel).
- Priority 4: `Parry`, `Riposte`, `Clash`, `Blocked`.
- Priority 5: `Hit`, `Interrupt`.
- Priority 6: `Break` (guard break reaction).
