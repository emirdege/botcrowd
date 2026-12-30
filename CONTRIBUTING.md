# Contributing

Thank you for helping. Small pull requests are welcome, and so are reports that only say "this did not work with my game".

## Good places to start

- **Run the example on Windows or macOS** and open an issue with what happened. Include your Godot version.
- **Compare bots with real players.** If you know how many real people pass each level of your game, tell us how the bots' order of difficulty compares. No need to share the game.
- **Add a personality.** They are a few numbers in `addons/botcrowd/personas.gd`. Say what kind of player it stands for.
- **Add a design card.** How did a game you know well solve something? See [what a card must have](library/README.md#what-a-card-must-have).
- **Try a new kind of game** and tell us what the adapter could not express.

## Working on the code

Run the example after every change:

```sh
godot --headless --path . --script res://addons/botcrowd/run.gd
```

The report should still say that nobody finishes level 6 and that level 2 has one spot where players lose. The same seed must give the same numbers when you run it twice.

## Rules of thumb

- Bots stay plain GDScript. No AI calls and no network while they play.
- Bots play through the game's own input and rules. They never set variables to win.
- No real store, ad network or analytics is ever contacted.
- Nothing about one particular game goes into `addons/botcrowd`. That belongs in an adapter.
- The report says only what was measured.

## Reporting a problem

Attach `botcrowd_out/summary.md` and `botcrowd_out/worker_0.log`. Read them first and remove anything private.

Found a security problem? Do not open an issue, follow [SECURITY.md](SECURITY.md).

## How we treat each other

Everybody here follows the [code of conduct](CODE_OF_CONDUCT.md).
