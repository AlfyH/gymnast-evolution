# How the game works

Numbers here are for orientation. The code is the truth: mostly `src/shared/Config`, or constants at the top of each service.

## The loop

1. **Get stronger.** Strength comes from tricks and the pull-up bar, multiplied by leotard × pet × the 2x Strength pass.
2. **Open track sections.** Each of the ten sections has a gate that needs strength (0 up to 1,000,000).
3. **Learn the section's skill.** Land it 10 times there. It can then be done anywhere outside the track.
4. **Win trophies ("wins")** from the lobby's games and combos.
5. **Spend wins** on upgrades, and go further.

Lobby prizes are multiples of `getBestPayout`: the `Wins` of the best section whose skill is learnt and whose
strength is met, × aura × the 2x Wins pass.

## Tricks

- **In a track section:** E, click or tap does that section's trick. There is no choosing.
- **Anywhere else:** hold E, the mouse or the on-screen button, drag to a skill on the wheel and let go. A quick
  press repeats the last one.
- **Swipes:** every trick has 1–4 swipes, always the same ones. Missing any means falling, even once learnt.
  Swipe, drag, arrow keys, WASD or D-pad. Wrong swipes are forgiven.
- A fall still gives strength, but no progress towards learning, and it ends the chain.
- **Combo:** three or more tricks chained with no stop, fall or same trick twice in a row. It pays bonus wins
  every third trick. The next trick must be asked for before 80% of the current one (`QUEUE_UNTIL`).

| Section | Trick | Strength needed |
| --- | --- | --- |
| 1 Beginner | Cartwheel | 0 |
| 2 Intermediate | Front Handspring | 50 |
| 3 Advanced | Backflip | 200 |
| 4 Elite | Full Twist | 600 |
| 5 Champion | Double Double | 1,500 |
| 6 Master | Double Layout | 6,000 |
| 7 Legend | Triple Backflip | 25,000 |
| 8 Mythic | Quad Twist | 100,000 |
| 9 Superstar | Triple Triple | 350,000 |
| 10 IMPOSSIBLE | SUGAR RUSH SUPERNOVA | 1,000,000 |

Sections get livelier along the track. Home pads in each one go back to the lobby, and always work.

## Shops (paid in wins, bought in order)

| Shop | Sells | Does |
| --- | --- | --- |
| Upgrades building | 10 leotards | Strength ×2 to ×256 |
| Stand by the pull-up bar | 8 bars | More strength per pull-up |
| Beth | 8 auras | Multiplies wins, ×2 to ×15 |
| Freddie (a little girl) | 7 landing flourishes | Only for show: a pose and effects after landing |
| Skye | 7 combo flourishes | Only for show: effects in the air from a combo's third trick. There is a free basic one |
| Cassie | 7 pets | Strength ×2 to ×10 |

Players can switch between auras, flourishes and pets they own. The best one owned always sets the multiplier.
Landing and combo flourishes are two separate things, sold by two separate people.

## Lobby games

- **Show time:** every 4 minutes, for 1 minute. Points for landings on the freestyle mat: repeats are worth less,
  harder tricks and long combos more. Copies of the top three cheer on the podium until the next show.
- **Coach Summer:** copy her skills in order, one more each round, up to 7 rounds.
- **Obby park:** checkpoints, swinging rings and zip lines. Falling goes back to the last checkpoint. The prize returns after 3 minutes.
- **Stars:** 10 in the obby park. They come back 3 minutes after finding them all.
- **Wall of Fame:** top 5 for strength and for best show score, across all servers.
- **Pull-up bar:** passive strength, for at most 3 minutes at a time. Players can get straight back on.
- **Swinging bars and rings:** jump within 2 seconds or fall. Zip lines have no limit.

## Robux shop

Four passes (2x Strength, 2x Wins, Unicorn Pet, VIP) and four products (three sizes of wins, and starting a show).
All are in `Config/RobuxShop.luau`. An item with `Id = 0` is hidden in the published game and free to try in Studio.
A receipt is only confirmed once it is saved, and is never given twice. Nothing pops up by itself.

## Saving

- Published saves are in `PlayerData`, Studio's in `PlayerData_Studio`. Autosave is every 60 seconds, and on leaving.
- If loading fails, that player is never saved, so a good save can't be overwritten. They see a warning.
- The Wall of Fame uses `Fame_*`, or `FameTest_*` in Studio and while admin pads are on for everyone.

## Testing switches

Both are at the top of `DataService.luau`:

- `ADMIN_PADS_FOR_EVERYONE`: shows the admin pads to all players. Keep it `false` in the released game.
- `TESTER_USER_IDS`: accounts with admin pads and unlimited strength and wins in the published game.

Everyone is an admin in Studio, starting from normal progress.

## Tried and dropped

Don't bring these back unless asked:

- Win pads on the track (now home pads), individual practice, and the routine button. `RunRoutine` still works on the server, but nothing calls it.
- Landing targets, knock-over blocks, and the foam tower.
- Summer's trail shop (she is the coach now), and a Super Speed pass.
- Voices, signposts to home, Twinkle Twinkle in the music, and floating signs on equipment.
- Robux pads in a side room: they need to be in plain view.
- A darker sky, bright white floors and dense candy scenery.
