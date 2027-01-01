# Gymnast Evolution

A Roblox game. Train on the pull-up bar and upgrade your leotard in the lobby to get stronger, then head to the gym to perform floor gymnastics tricks.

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
| `assets/map` | `Workspace.Map` | Lobby and gym models |

## Saving map work

Scripts sync from this folder into Studio. Models built in Studio do not come back automatically: right-click the model, choose **Save to File**, and save it as `assets/map/Lobby.rbxm` or `assets/map/Gym.rbxm`, then commit it.
