# 100 Days After

Post-collapse survival on Roblox. Built as a **Rojo** game with clear server/client/shared layers — not a pile of free-floating scripts.

## Locked design

| Rule | Choice |
| --- | --- |
| Players per server | **6** |
| Survival cycle | **100 days** |
| Bases | **Individual** — one protected plot per player |
| Progression | **Persistent** XP, levels, and unlocked recipes (DataStore) |
| On death | Keep XP / level / recipes · drop some carried loot · respawn at your base · base + stored resources stay safe |

## Architecture

```
src/
  shared/     Config, Types, Remotes (safe for both sides)
  server/     Bootstrap + Services (authority: data, plots, days, death, XP)
  client/     Bootstrap + Controllers (HUD, plot feedback)
```

- **Server owns truth** — progression, plots, day clock, death loot.
- **Client owns presentation** — HUD, local feedback.
- **Shared** holds config/types/remotes only (no gameplay authority).

## Open in Studio

1. Install [Aftman](https://github.com/LPGhatguy/aftman) then run `aftman install`.
2. `rojo serve` from this repo.
3. In Roblox Studio: Rojo plugin → Connect → sync.
4. Publish / play. Plots are generated at runtime if none exist in Workspace.

## Next systems (scaffolded hooks)

Crafting recipes, world loot, threats, and base storage UI plug into the existing services without rewriting the bootstrap.
