# Coin Garden, a game with mistakes

A tiny phone game that is broken on purpose, to see what the tests find. Copy `addons/botcrowd` from this repo into this folder, then:

```sh
godot --headless --path . --import
godot --headless --path . --script res://addons/botcrowd/night.gd -- hours=0.05 go="Play>II>Shop"
```

After about three minutes, read `botcrowd_out/night.md`. Try to find the mistakes yourself first.

<details>
<summary>The mistakes</summary>

- Menu: the best day can hardly be read. Everything has a fixed place, so it sticks to the left on wide screens.
- Garden: the pause button lies under the camera of some phones. The 25th flower in a day causes an error, and no new one grows.
- Shop: two buttons cover each other, the x is too small, one text is too small and one is cut off.
- Saves: written only when the game is closed properly, and a broken save causes an error at the start.
- A bee is never freed, and coming back to the game tries to add a timer at a moment when that is not allowed.
- Android's back button closes the game from every screen.

</details>
