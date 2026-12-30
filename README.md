# Waxy Squish

A cozy ASMR tower obby for Roblox. Every platform is dipped in wax that cracks where you step, showing the cute object underneath.

**Play it:** https://www.roblox.com/games/87165948450063

## Features

- 12 themed levels, from Candle Cottage to New Year's Eve
- 76 objects to climb, including cakes, animals, pumpkins and ornaments
- Wax that breaks into jagged pieces under your feet, then grows back
- Moving and squishy platforms, seasonal weather and music
- Two checkpoints per level, and a respawn when you fall

## Open it

Open `WaxySquish.rbxlx` in Roblox Studio and press Play. The tower is built when the game starts, so the editor looks empty until then.

## Code

| Path | What it does |
|---|---|
| `src/server/TowerBuilder` | Builds the tower and handles checkpoints |
| `src/server/TowerBuilder/Objects.luau` | Every climbable object |
| `src/client/WaxClient.client.luau` | Wax cracking, movement, weather, music and menus |
| `src/shared/Themes.luau` | Level names, colours, weather and object lists |
| `src/shared/Audio.luau` | Sound and music IDs |
| `src/shared/Fracture.luau`, `Shapes.luau` | Wax-breaking and shape geometry |

`default.project.json` lets you sync the code with [Rojo](https://rojo.space).
