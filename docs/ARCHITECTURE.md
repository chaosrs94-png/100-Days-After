# Architecture

## Layers

| Layer | Path | Role |
| --- | --- | --- |
| Shared | `src/shared` | Config, types, remotes — no gameplay authority |
| Server | `src/server` | Bootstrap + services; owns DataStore, plots, day clock, death, XP |
| Client | `src/client` | Bootstrap + controllers; HUD and local feedback only |

## Service map

```
init.server
 ├─ Remotes.get()
 ├─ DataService          persistent profiles (XP, level, recipes, carried, storage)
 ├─ PlotService          6 protected plots, assign / release / teleport
 ├─ DayService           1..100 day clock + day/night lighting
 ├─ ProgressionService   addXp, unlockRecipe, bestDayReached
 └─ DeathService         drop carried fraction, keep progression + storage, respawn at base
```

## Locked death contract

Implemented in `DeathService`:

1. **Keep** `xp`, `level`, `unlockedRecipes`, entire `storage` table.
2. **Drop** `DeathDropFraction` of each `carried` stack as a world loot pile.
3. **Respawn** via `LoadCharacter` then `PlotService:teleportToBase`.
4. Base plot ownership is unchanged; stored resources never move to the drop pile.

## Extending

- **Crafting** — new `CraftingService` that checks `ProgressionService:hasRecipe` and mutates `carried` / `storage` through `DataService:mutate`.
- **Threats** — new `ThreatService` that damages Humanoids; death already handled.
- **Raids** — gate build/damage using `PlotService:isPlotOwner` and `ProtectedPlotAttribute`.
