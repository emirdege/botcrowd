---
name: ui
description: Check and fix the interface of a Godot game on phones and tablets. Use when a game looks wrong, cut off, stretched or tiny on a phone, when buttons are hard to hit or text is hard to read, or for menus, HUD, safe area, screen sizes and translations.
---

# Interface

You measure first, then repair, then measure again. The person sees every screen of their game at five sizes, before and after.

The botcrowd folder is two folders above this file. On Windows, `godot` often needs the full path of its `_console.exe`.

**If they say what bothers them in their own words** ("text is hard to read"), `godot --headless --path BOTCROWD --script res://addons/botcrowd/terms.gd -- find="their words" lang=tr` gives the professional term and how Godot does it, and for a vague wish the questions to ask. The first hit can be wrong: if it does not fit, say the wish in other words (`BOTCROWD` is the full path of the botcrowd folder). Then still measure.

## 1. Take the pictures

Copy `addons/botcrowd/` into the game's `addons/`, on a branch or in a copy, and import once with `godot --headless --path GAME --import`. Find out which screens there are and which buttons lead to them: menu, game, pause, shop, settings, win, loss. Then:

```
godot --headless --path GAME --script res://addons/botcrowd/screens.gd -- go="Play>Pause"
```

It starts as a new player with a save of its own, presses those buttons, and measures each screen as a small phone, a tall phone, one with a camera cut-out, an open foldable and a tablet. `scene=` opens other scenes directly, `wait=5` waits for a logo, `save=keep` goes on after an introduction. Run it once for each path through the menus. For screens that no button reaches, such as a loss, write a small scene that opens them.

For the pictures a window opens outside the visible screen. Tell the person before. If they are playing or presenting, use `pictures=no` and take the pictures later.

Look at `botcrowd_out/screens.png` yourself, large enough to read. If a picture shows a logo or an empty screen, nothing was measured. Look for what no number tells: what the eye finds first, empty corners on the tablet, a thumb that covers the thing it moves, a stretched picture. Games that draw their buttons themselves are only partly measured, and the output says so. For those:

**Touches in what the game draws itself** (cards, tiles, pieces to drag). Write `touch_areas.gd` in the game's root, about 20 lines: where each thing lies, what a short tap on it has to change, and what the game remembers. The comments in `addons/botcrowd/touch_areas.gd` explain the three functions, `showcase/scrap-quilt/touch_areas.gd` is an example. Take the places from the game's own functions, not from a picture. Then:

```
godot --headless --path GAME --script res://addons/botcrowd/touch.gd -- times=20 pictures=yes
```

It taps the middle and the corners of everything on all five sizes, slips a little, and takes the finger away as a phone does for a gesture. It names touches that are swallowed, go to the neighbour, count twice, or count although nothing should happen, with a picture of the place. If everything is swallowed, suspect `start()` or `state()` first.

**The same way through a game again and again**, with drags: `walk.gd -- steps="tap Play; wait 1; drag 360,900 > 200,500 in 0.4; shot moved"` takes full-size pictures. Use it instead of writing a script of your own. All steps are listed at its top.

## 2. Judge the findings

| Finding | Limit | From |
|---|---|---|
| Touch target | 48 dp, or 44 points | [Google](https://support.google.com/accessibility/android/answer/7101858), [Apple](https://developer.apple.com/design/human-interface-guidelines/accessibility) |
| Text size | 11 points | Apple |
| Contrast | 4.5 to 1, large text 3 to 1 | [WCAG 2.2](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum) |
| Under the cut-out or system bar | nothing to touch or read | [Godot](https://docs.godotengine.org/en/stable/classes/class_displayserver.html) |
| Cut off, overlapping, off the screen | none | our own rule |

These are advice, not rules of the stores. A finding can be on purpose: a tiny credit line, a faded button, a large invisible touch area around a small icon. Check each one in the picture and in the code. Say which ones you leave and why.

If all sizes look right and the person is still unhappy, it is not the interface. For style, animation and effects go on with the `look` skill. If it stutters, use `test`. If it cannot be installed, use `release`.

## 3. Repair

Change as little as possible: the same style, the same scenes, the keyboard still works. Repair causes, not places. The usual ones, in this order:

1. **Stretch.** `display/window/stretch/mode="canvas_items"`, aspect `expand`, and a base size close to a phone, such as 720 x 1280 upright.
2. **Anchors and containers** in place of fixed positions. Put controls into `MarginContainer`, `VBoxContainer` and `HBoxContainer`, tied to the edge where the thumb or the eye needs them. On a tablet, give the column a greatest width.
3. **Safe area.** One `MarginContainer` around everything that is touched or read, filled from `DisplayServer.get_display_safe_area()`, turned from window pixels into the size of the viewport, and set again when the size changes. The background still goes to the edge. `parts/safe_area.gd` does all of this, and `screens.gd` pretends a cut-out for it. Copy it if the game has nothing of its own.
4. **Theme.** Sizes and colours belong into one `Theme`, not onto single controls. `custom_minimum_size` for buttons.
5. **Text that grows.** `autowrap_mode`, and room for 40% more. Try it with `longer=1.4`, which lengthens text without translating it.
6. **Controls on the screen** for games made for keys: `VirtualJoystick` (Godot 4.7 or newer) or `TouchScreenButton`. Then send two fingers from a script, moving and jumping at once, let go in both orders, and check that nothing stays pressed.

## 4. Measure again

Run the same command again with `before=res://botcrowd_out/screens.png`, for all sizes, because a repair on one can break another. That also writes `before_after.png`. Show it, and say in a few lines: what was wrong, what you changed, what you left and why. Say what only a real phone can tell: the true cut-out, how it feels under a thumb, sunlight and speed.

Take `addons/botcrowd/` and `botcrowd_out/` out again, or keep them out of the commit, unless the person wants to keep using them. `godot --headless --path BOTCROWD --script res://addons/botcrowd/tidy.gd -- game=GAME` says what would go, and `do=yes` does it.
