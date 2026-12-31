# Three adapters to start from

An adapter connects your game to the bots. Copy the `adapter.gd` that is closest to your game to `res://botcrowd_adapter.gd`, then change every line marked with "YOURS". Each folder also holds the small game it belongs to, so you can see both sides.

| Template | For | The game says | Run |
|---|---|---|---|
| `match3/` | One move after another: match-3, merge, cards, tiles, turns | which moves are possible, what a move does | `run.gd` |
| `platform/` | Steering all the time with Godot's physics: platformers, runners | where the figure is, which keys move it | `run.gd` |
| `idle/` | Games that go on while nobody plays: idle, clicker, tycoon | what the shop offers, what time earns | `idle.gd` |

1. Keep the rules of your game in a script without drawing if you can. Then bots can try a move on a copy.
2. Change the lines marked "YOURS".
3. Try it. Repair the first problem, then run it again:

```sh
godot --headless --path . --script res://addons/botcrowd/check_adapter.gd
```

4. Run `run.gd` or `idle.gd`. If the experts lose a level that you win easily, look at `decide()` or `judge()` first.

**What goes wrong most often**

- `sense()` returns the player's node. The bot then sees the present and not what it saw 0.2 seconds ago. Return new numbers.
- `judge()` makes the move on the real board. Try it on a copy.
- Something is random on its own (`randomize()`, the clock). Then no result can be repeated. Take random numbers from the generator that the adapter gets.
- `decide()` passes danger too closely. The bots' hands shake, so they lose where people would not. This one number can change the losses many times over. Try a smaller and a larger distance, and believe only what stays.
- The levels are a `const`. Godot does not let `turn()` change those. Load them into a `var` with `duplicate(true)`, or leave `knobs()` out.
- A game for the finger: start from `platform/`, and in `act()` use `press()` and `drag()` in place of `hold()`. The comments in `realtime_adapter.gd` say how.
- The bot presses a key whose action has another name in your project.

The tea garden in `idle/` has a wall made on purpose: after the first week nothing new comes. Run `idle.gd` on it to see how the report shows that. Leave the folder out of your finished game; `.gdignore` keeps Godot from importing it.
