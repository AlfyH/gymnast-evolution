# +1 Gymnastics

A Roblox game, built with Rojo. The repo is called `gymnast-evolution`; the public name is **+1 Gymnastics**.
Players are mostly young children, many of whom can't read.

Read before working on:

- **What's going on now, what's untested, launch steps:** [docs/STATUS.md](docs/STATUS.md)
- **How the game plays, and decisions already made:** [docs/GAME.md](docs/GAME.md)
- **The map, its tags and coordinates:** [docs/MAP.md](docs/MAP.md)

Balancing numbers live in `src/shared/Config`. Every script opens with a comment saying what it does.

## Working with the user

- Build what they ask straight away with sensible defaults, and say what you chose.
- Reply in short, plain, friendly words: what changed, how to try it, and what hasn't been tested.
- Commit and push only when asked. Work happens on `main`.
- They run Studio and `rojo serve` themselves. Don't stop those.
- They often edit files by hand between messages. Check `git status` first and keep their changes.

## Checks

The tools are in `~/.rokit/bin`, which may not be on the PATH:

```sh
export PATH="$HOME/.rokit/bin:$PATH"
stylua --check src
selene src
rojo build -o /tmp/check.rbxl
```

There are no automated tests in the repo, and nothing here can run the game. Passing these checks doesn't
mean a feature works, so say when it hasn't been seen in Studio.

To see a change: **Stop** in Studio, **Accept** in the Rojo plugin, then **Play**. Pushing to GitHub doesn't
update the live game. The user publishes from Studio, and players get it when they join a new server.

## How the code fits together

- `src/server/Main.server.luau` and `src/client/Main.client.luau` load every module in `Services` and
  `Controllers` and call `.start()`. Anything in those folders needs a `start()`; helpers go outside them.
- The server decides everything that matters: strength, wins, purchases, skills and falls. Clients animate and show UI.
- All progress goes through `DataService`. Never write to player stats another way.
- State reaches clients as attributes on the player, character or Workspace. Requests use the RemoteEvents
  in `src/shared/Remotes`, each a small `.model.json` file.
- Map objects are found by CollectionService tag, never by path.

## Don't break saves

- Saves store upgrades as positions in the Config lists. Only add to the end; never reorder or remove.
- Never change a trick's `Id` or a Robux item's `Key`.
- Give every new saved field a default in `DataService.setUpPlayer`, for older saves.
- `Config/Trails` and `TrailService` look unused, but players who bought trails still have them.

## Look and feel

- **Tricks and flourishes should pop.** Everything else stays calm and uncluttered.
- Nothing may cover the gymnast. UI goes at the sides, mainly the right.
- Pictures before words. The exception is anything costing Robux, which needs words too.
- Candy theme, `SmoothPlastic`, creams instead of pure white. No Neon or strong glow, but not dark either.
- No voices, no floating tooltips on equipment, and no boxes around hints (children try to press them).
- On-screen styling comes from `src/client/Theme.luau`; badges and buttons from `SideBar.luau`.

## Traps

- Attributes in map JSON need their type: `{"Tier": {"Float64": 1}}`, `{"Board": {"String": "Show"}}`. Plain
  values break the build.
- Some attributes hold positions, such as `Landing`. Update them when moving the object.
- A disabled ScreenGui has no `AbsoluteSize`. Keep it enabled and hide its children instead.
- `TrickFalls` on a character is cleared when the swipes are done, and left alone after a fall. Clients rely on that.
- An anchored character means "busy" (trick, pull-up bar, ride). Check for it before starting something new.
- When editing map JSON with a script, keep the file's indentation so that diffs stay small.
