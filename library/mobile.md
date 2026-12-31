# What a phone game needs, and how Godot does it

Search for what the person says. Each row gives the way in Godot, the mistake that is made most often, and a check that can be run or done by hand. Read against the class reference of Godot 4.7 on 30 December 2026. "Part" means a file to copy from [`parts/`](../parts).

## Never lose the player

| They say | In Godot | The usual mistake | Check |
|---|---|---|---|
| "Save the progress" | Part `save_file.gd`: writes to a second file, keeps a backup, changes old saves step by step | Overwriting the only file. Saving only when the game is closed, which phones do not announce | `survive.gd`, and a script that sets coins and items, starts again and compares |
| "Someone calls, or the home button" | Part `interruptions.gd`: `NOTIFICATION_APPLICATION_PAUSED` and `FOCUS_OUT`, which can come alone or one after the other | The fight goes on at once when the player is back. Nodes are added inside the notification, which can fail: use `call_deferred()` | `survive.gd` |
| "Android's back button" | `quit_on_go_back` off, then `NOTIFICATION_WM_GO_BACK_REQUEST`. In the same part | The game closes from the shop | `survive.gd` names it, then by hand |
| "The camera hides my button" | Part `safe_area.gd` | Using the value as it is. It is in pixels of the screen, not in units of the interface, and a computer answers with the usable part of its whole screen | `screens.gd` pretends the cut-out for this part |
| "The keyboard covers the text field" | `DisplayServer.virtual_keyboard_get_height()` in every frame while a field is active, in screen pixels | Asking once: it grows while it opens. Android 7 and 8 can answer 0 the first time, so move the field up anyway | On a phone |

## Touch and feel

| They say | In Godot | The usual mistake | Check |
|---|---|---|---|
| "A joystick" | `VirtualJoystick` from 4.7. Before that a small scene with `InputEventScreenTouch` and its `index` | Reading the mouse: `emulate_mouse_from_touch` knows only one finger | Two fingers from a script, let go in both orders. Nothing may stay pressed |
| "Swipe" | Start and end of one `index`: distance above 5% of the width within 0.3 s, and one direction clearly larger | Waiting for the finger to be lifted. React as soon as the distance is reached | 20 swipes from a script at different speeds and angles |
| "Pinch to zoom" | Keep the place of each finger by its `index`: set by `InputEventScreenTouch`, moved by `InputEventScreenDrag`, removed when lifted. One finger may stand still. Zoom around the middle of both | Counting on `InputEventMagnifyGesture`. On Android it is off by default | By hand |
| "Jumping feels late" | `library/craft.md`: coyote time, input buffering | Moving in `_process()` and the physics in `_physics_process()` | The same press at 60 and 30 frames |
| "Vibrate" | `Input.vibrate_handheld(20, 0.5)` for a hit. On Android the `VIBRATE` permission in the export | Long or constant buzzing, no switch to turn it off | On a phone |

## Sound

| They say | In Godot | The usual mistake | Check |
|---|---|---|---|
| "A volume setting" | One slider on the bus Master is enough for a start. Two switches need buses Music and Effects in `default_bus_layout.tres`. `AudioServer.set_bus_volume_db(bus, linear_to_db(x))`, and `set_bus_mute` at 0 | Putting 0 to 1 into decibels directly. The standard knob of a slider is too small for a thumb | Slider at 0, 0.5 and 1, then a new start |
| "The same sound gets on my nerves" | `AudioStreamRandomizer` with 3 to 5 sounds and pitch 1.05 | Playing ten at once when ten coins arrive. Limit with `max_polyphony` | Listen |
| "Music that follows the game" | `AudioStreamInteractive`, `AudioStreamSynchronized` | Cutting hard between two songs | Listen |
| "It is silent on the iPhone" | `audio/general/ios/session_category`. `Playback` plays even in silent mode | Playing over the silent switch in a game for the bus. Often it is better to respect it | On a phone |

## Fast, cool and small

| They say | In Godot | The usual mistake | Check |
|---|---|---|---|
| "It stutters" | `speed.gd` first. Then the largest number | Building an object pool because the internet says so. It brings bugs of its own, so measure whether creating nodes is really the reason | `speed.gd` before and after |
| "It freezes when a level opens" | `ResourceLoader.load_threaded_request()` behind a transition | `load()` in the middle of play | `speed.gd` names single slow frames |
| "The phone gets hot" | `Engine.max_fps = 60`, 30 in menus. `OS.low_processor_usage_mode` for puzzle games that stand still | Calling `queue_redraw()` in each frame for things that did not change. Godot keeps a drawing until then | 20 minutes on a phone in its case |
| "The screen goes dark while I think" | `display/window/energy_saving/keep_screen_on`, on by default. In long menus `DisplayServer.screen_set_keep_on(false)`, and `true` again in play | Leaving it on everywhere | On a phone |
| "The download is too large" | Look at the largest files. Vorbis for music, pictures no larger than they are shown, exclude filters in the export | Sources of pictures and test scenes in the build | Size of the build before and after |

## For everybody

| They say | In Godot | The usual mistake | Check |
|---|---|---|---|
| "Translate it" | A CSV or PO file, keys through `tr()`, the language from `OS.get_locale_language()`, a switch in the settings | Joining sentences from pieces: word order differs. Use `"{name} has {n}"` with `format()`. A font without the letters | `screens.gd` with `longer=1.4`, and a picture in each language |
| "Settings" | `ConfigFile` in `user://settings.cfg`, apart from the save. Sound, music, vibration, language, less movement | Asking the phone for "less movement": `accessibility_should_reduce_animation()` answers only on Windows and macOS, so it has to be a switch | Change all, start again, compare |
| "Colour-blind players" | A shape or sign for each colour that matters | Red against green only | The picture in grey: can it still be played? |
| "For the left hand" | A switch that mirrors the controls | | `screens.gd` |

## The first minute and coming back

| They say | In Godot | The usual mistake | Check |
|---|---|---|---|
| "People do not understand it" | The first level teaches by its shape: one new thing, no way to lose, a hand that shows the gesture only after 3 s without the right move | Text to read before playing, and a tutorial that cannot be skipped | `run.gd`: do novices win level 1 at the first try? Then one real person who gets no help |
| "A daily reward" | `Time.get_unix_time_from_system()`, plus `Time.get_time_zone_from_system().bias * 60`, divided by 86,400: the day where the player lives. Stored in the save | Punishing a missed day. A clock set forward gives rewards and set back blocks them: never go below the last time seen. Without a server it cannot be made safe, and in a game for one that is fine | A script with the days: same, next, after a week, clock set back |
| "Notifications" | Not in Godot itself: needs an addon and, from Android 13 on, the permission in the export and `OS.request_permission("android.permission.POST_NOTIFICATIONS")` | Asking at the first start. Ask when the player has something to wait for | On a phone |
| "Ask for a rating" | Needs an addon for the stores' own window | Asking after a loss, or offering something for it, which the stores forbid | After a win, not in the first session |

## Money and rules

| They say | In Godot | The usual mistake | Check |
|---|---|---|---|
| "All the screens around the game" | Part `shell.gd` with a [`journey.json`](journey/README.md) | Writing home, levels, shop and settings again for each game, and leaving out the way back after a week | `parts/shell_check.gd`, `journey.gd` |
| "Sell something" | Addons in [parts.md](parts.md). The game talks to one script of its own, behind it the addon or part `pretend_store.gd` | Giving the reward before it is saved, or twice when the answer comes twice. Finishing the order before the reward is saved: then it is lost for good. Forgetting purchases that are paid later. Coins that were bought live only in the save, so tell people, or keep them on a server | `parts/check.gd`: ok, twice, cancelled, offline, pending, closed in the middle, restored |
| "Can I show it to a friend?" | `one_file.gd` makes one HTML file that opens with a double click | Sending a project folder, or a web export that only works from a server | Open it on another computer |
| "Show ads" | Same way. Load early, show between levels, and use test ads until the release | Giving a reward for an ad that was stopped. An ad in the first minutes | `answers = ["stopped", "ok", "offline"]` |
| "A high score list" | `HTTPRequest` with `timeout`, and the game works without a network | Trusting the number that the phone sends | Flight mode from the start, and switched on in the middle |
| "What data do I have to declare?" | The `release` command | Forgetting what addons collect | The stores' forms, by the person |

## Adding a row

A row needs a request in plain words, names that exist in the class reference, the mistake you have seen, and a check. If the check can only be done on a phone, say so.
