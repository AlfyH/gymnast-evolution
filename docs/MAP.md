# The map

Everything is in `assets/map` as Rojo `.model.json` files, and appears under `Workspace.Map`. There are no `.rbxm` files.
Map changes made in Studio are **not** saved back here; edit the JSON, usually with a short script.

## Directions

The track runs along **+X**, centred on z 0. The lobby is at its start, around x −90 to 40, and the freestyle mat and its
equipment stretch away along **+Z**. Ground level is y 0. Positions below are approximate centres, in studs.

| Area | x | z | File |
| --- | --- | --- | --- |
| Spawn, facing the track | −22 | 0 | `Lobby/Spawn` |
| Track, ten sections | 36 to 636 | −16 to 16 | `Gym/Track` |
| Arena, crowd ("FLOOR TRAINING") | 34 to 646 | −28 to 28 | `Scenery/Arena` |
| Section decorations | 36 to 636 | −44 to 44 | `Scenery/SectionThemes` |
| Bars training, closed: coming soon | 34 to 646 | 54 to 110 | `Scenery/BarsTraining` |
| Upgrades building | −85 to −31 | −30 to 24 | `Scenery/ShopBuilding` |
| Leotards and Wall of Fame | −90 to −61 | −17 to 17 | `Lobby/LeotardShop` |
| Robux pads, in a row | −81 to −38 | −26 | `Lobby/RobuxCircles` |
| Beth, Freddie, Skye, Cassie | −22, −7, 9, 24 | −22 | `Lobby/AuraStore`, `FlourishStore`, `ComboStore`, `PetStore` |
| Pet training billboard, coming soon | 39 | −30 | `Scenery/PetBillboard` |
| Admin pads | −36 to 36 | −43 | `Lobby/AdminArea` (and `Gym/AdminPads` on the track) |
| Pull-up bar and its upgrade stand | 33 | 37 to 56 | `Lobby/PullUpBar`, `BarUpgrade` |
| Freestyle mat | −28 to 24 | 9 to 200 | `Lobby/FreestyleMat` |
| Coach, podium, swinging bars | −26 to 22 | 13 to 137 | `Lobby/Playground` |
| Trampoline, beams, ball pit, springboard | −25 to 20 | 155 to 188 | `Lobby/Equipment` |
| Obby park | −89 to 14 | 45 to 181 | `Lobby/ObbyPark` |
| Invisible walls | −94 to 639 | −48 to 212 | `Boundary` |

`LobbyPark`, `CandyForest`, `Nature` and `Horizon` in `Scenery` are decoration.

When adding or moving something, check that it stays inside the boundary, doesn't overlap its neighbours, and doesn't block
the way to the track, the bars entrance or the shops. If an area is full, extend the freestyle mat and boundary along +Z.

## Tags

| Tag | What it is | Attributes |
| --- | --- | --- |
| `TrickFloor` | A gym floor or piece of equipment | `Section`, or `Freestyle`; `Equipment`, `LandsIn`, `HeightBoost`, `TravelScale`, `JumpHeight`, `MaxHeight`, `BounceGain`, `MaxBounces` |
| `TrackGate`, `HomePad` | Section gates, and pads back to the lobby | `Section` |
| `SectionProp`, `SectionCannon` | Moving decorations and confetti cannons | `Spin`, `Bob` on props; `Section` on cannons |
| `CheerFan` | Crowd | |
| `LeotardStand` | Shop stand | `Tier` |
| `AuraStore`, `FlourishStore`, `ComboStore`, `PetStore` | Shop counters, each with a `TalkPrompt` | |
| `BarUpgrade`, `PullUpBar` | The pull-up bar and its stand | |
| `RobuxCircle` | A Robux pad | `Item`: a `Key` in `RobuxShop` |
| `FameBoard` | Wall of Fame board | `Board`: `Strength` or `Show` |
| `Podium` | Podium step | `Place` |
| `Ride`, `RidePrompt`, `RideSwing` | Swinging bars, rings and zip lines | `RideName`, `Kind`, `Length`, `Next`, `Landing`, `EndPoint` |
| `ObbyStage`, `ObbyFinish`, `ObbyFloor` | Obby checkpoints, end and floor | `Index` on stages |
| `Star` | Star to collect | `Index` |
| `AdminPad`, `AdminArea` | Testing pads | `Action`, `HoldSeconds`, `Section` |
| `SwingingPlatform` | Moving obby platform | `Home`, `Seconds`, `Swing` |
| `Coach`, `BenchSeat`, `Slide`, `TrickObstacle`, `WavingArm`, `HotAirBalloon`, `LobbySpawn` | As named | |

The script that uses a tag explains its attributes in its opening comment.

## Size

The map has over 5,000 parts, mostly scenery. Phone performance hasn't been measured, so prefer replacing parts to adding them.
