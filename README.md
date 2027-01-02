# +1 Gymnastics

A Roblox game. Do floor gymnastics tricks to get stronger, open up ten track sections and learn their skills, then chain
them into combos in the lobby. Wins buy leotards, pets, auras and flourishes. The repo keeps its first name, `gymnast-evolution`.

## Setup

1. Install [Roblox Studio](https://create.roblox.com/) and [Rokit](https://github.com/rojo-rbx/rokit).
2. In this folder, run `rokit install` to get the pinned versions of Rojo, Selene and StyLua.
3. Run `rojo plugin install` to add the Rojo plugin to Studio.

## Development

1. Build a place file and open it in Studio: `rojo build -o gymnast-evolution.rbxl`
2. Run `rojo serve`, then click **Connect** in Studio's Rojo plugin.
3. Edit code in `src/`. Changes sync to Studio when you save.

Before committing, run `stylua src` (format) and `selene src` (lint).

## Structure

| Folder | In Roblox | Contents |
| --- | --- | --- |
| `src/server` | `ServerScriptService.Server` | Game logic, one module per system in `Services` |
| `src/client` | `StarterPlayerScripts.Client` | UI, input and animations, in `Controllers` |
| `src/shared` | `ReplicatedStorage.Shared` | Code and balancing values (`Config`) used by both sides |
| `assets/map` | `Workspace.Map` | The lobby, gym and scenery |
| `marketing` | | Icon, thumbnail and description for the Roblox page |

## Changing the map

The map is JSON in `assets/map`, and syncs one way: from this folder into Studio. Changes made to it in Studio are lost the
next time Rojo syncs, so edit the files instead. See [docs/MAP.md](docs/MAP.md).

## More

- [docs/GAME.md](docs/GAME.md): how the game plays, and decisions already made
- [docs/MAP.md](docs/MAP.md): where everything is, and the tags that scripts look for
- [docs/STATUS.md](docs/STATUS.md): what's untested, and what's left before launch
- [CLAUDE.md](CLAUDE.md): guidance for Claude Code
