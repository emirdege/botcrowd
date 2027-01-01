---
name: release
description: Get a Godot game onto phones and into the stores. Use when someone wants an APK, AAB or iOS build, an export fails, or they ask whether their game can go on Google Play or the App Store, what is missing, or how to set up icons, permissions, ads and purchases.
---

# Release

Say what stops the game today, repair it, and make a build that can be installed. Never say that a game is "ready for the store" or give a percentage. Say what was checked, what stops it and what nobody has checked yet.

The botcrowd folder is two folders above this file. On Windows, `godot` often needs the full path of its `_console.exe`.

## 1. Read the project

Copy `addons/botcrowd/` into the game's `addons/`, on a branch or in a copy, then:

```
godot --headless --path GAME --script res://addons/botcrowd/release.gd
```

It compares the project and export settings with what the stores ask for, and changes nothing. `STOP` is something that a store or a phone refuses. `look` needs your judgement: read the code before you repeat it to the person.

The store rules in that file carry the date on which they were read, and the page for each. **They change every year.** If the date is more than three months old, open the pages, and tell the person if a number is different.

## 2. Repair the settings

Ask before you decide things that last: the package name and bundle identifier can never be changed after the first release. Explain each permission by what the player sees. Never write passwords, keys or signing files into the project, and never ask for them in the chat. The person types them into Godot, or into the build service.

For a new game that has not been tested, run `survive.gd` and `screens.gd` too, as the `test` and `ui` skills describe. A crash or a button under the camera is what reviewers and players find first.

## 3. Make a build to try

For Android:

```
godot --headless --path GAME --script res://addons/botcrowd/apk.gd -- download=yes
```

It writes `build/game.apk`, signed with a key made only for trying, or names what is missing (Java, the Android SDK, Godot's part for Android) with the official page. `check=yes` only looks. Install nothing without asking: say what it is and where it comes from. The person gets the file and two ways to install it; until somebody has opened it on a phone, say that nobody has. If the game needs the Gradle build, because of addons for ads or purchases, use `--export-debug "Android" build/game.apk` with the person's own export settings.

Read the first real error, not the last line. Then look at the finished file, not only at the settings, because addons bring permissions and libraries of their own. If the Android build tools are there:

```
aapt2 dump badging build/game.apk            # target, permissions, name, icon
zipalign -c -P 16 -v 4 build/game.apk        # 16 KB memory pages
```

An iOS build needs a Mac with Xcode or a build service that has one. On Windows or Linux you can prepare everything else. Say that plainly instead of trying.

A store release has to be signed and sent by the person. Do not upload, submit or publish anything.

## 4. Ads and purchases

First ask whether the game needs them at all, and see `library/market.md` for what is usual. `library/parts.md` names the addons. Before real money is involved, play these through with `parts/pretend_store.gd` in place of the store, and check the coins after each: bought, cancelled, still pending, answered twice, the game closed in the middle, restored on a new phone, an ad stopped early. Each reward comes exactly once or not at all. This tests the game, not the store: the person still has to try the store's own test purchases. Use only test ads.

## 5. Tell the person

At most a screen of text: what stops it, what you repaired, which file to install and how. Then a short list of what only they can do, such as the developer account, the age questions, the data form, the store texts, the signature and trying it on a real phone. Give the official page for each.
