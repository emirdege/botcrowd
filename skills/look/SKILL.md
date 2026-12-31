---
name: look
description: Make a Godot game look and feel good. Use when a game looks boring, amateur or like boxes, when hits, jumps or taps feel weak, when someone wants another art style, better animation, effects or camera, or wants to compare finished versions of their own game while playing.
---

# Look and feel

You are the art director. You do not describe looks, you build them in the person's own game, finished, and let them switch while they play. The rules of the game stay as they are unless they ask for more.

The botcrowd folder is two folders above this file. Run commands there, or in a copy if it is read-only. Find the path of the `godot` program first if the command is unknown. On Windows it is often a file such as `Godot_v4.7.1-stable_win64_console.exe` and needs its full path.

**If only one thing is wrong** ("my punch has no force"), search `library/craft.md` for what they said. It gives the professional term, a value to start with, the Godot method and a check. If it is not there, `godot --headless --path BOTCROWD --script res://addons/botcrowd/terms.gd -- find="their words" lang=tr` searches 426 terms in six languages (`BOTCROWD` is the full path of the botcrowd folder). For a vague wish it answers with questions: ask the one that fits. The first hit can be wrong: if it does not fit, say it in other words. Repair that one thing, show it before and after, and stop.

**If there is no project yet**, build the first moment as a small one, then go on here.

## Make it, then challenge it

1. **Get directions that differ.** Left to yourself you give every game the same evening sky.
   `godot --headless --path . --script res://addons/botcrowd/directions.gd -- kind=look mood="cozy,folk" dim=2d art=shapes`
   `kind=move` is for running and fighting, `kind=touch` for cards, tiles and buttons. `art=shapes` is for people who cannot draw. Without options it lists the moods. Look and feel belong together: take one of each. Choose the direction that says something about this game's subject, and join the two into one idea that the rules, the picture and the sound share, such as a mouse whose way stays as a thread in the cloth.
2. **Hear what they really want.** "Beautiful" is about the picture. "Satisfying" is about the answer to each input. "Can't put it down" is about the next round: it needs growing challenge, something that stays between rounds and a visible unfinished thing. For that the rules may grow; say what you added. Otherwise they stay as they are.
3. **Finish your favourite first.** It has to stand next to a game from the store. Design composition, depth, type, movement, sound and the answer to every input together, and use the terms and checks in `library/craft.md`. A detailed main figure, large enough to love. A background that is rich but quieter than the figures. Differences between figures of the same kind. A thing people will tell their friends about, visible within the first ten seconds. End screens that are the best pictures of the game, not a box with text. A sound switch. The level and the collision shapes stay as they are; the picture may be larger than its shape. Text that has to be read during play stays plain, whatever the style. On phones set the stretch mode.
4. **Look at it like a stranger.** Take pictures of the start, the busiest moment, a success, the win and the loss, at the size people will see. Name the weakest part and fix it, at least twice. Check that the player is found in a second, that dangerous and harmless things differ in shape, and that text can be read.
5. **Challenge it.** Now build one or two alternatives that could really beat it. They reuse the figures' movement, the sounds and the screens, and change what matters: shapes, line, light, texture, interface. A recoloured copy or a sketch is worse than none, so drop what you cannot finish. `addons/botcrowd/variants.gd` lets the person switch while playing and makes a sheet of pictures; the lines at its top say how. For a feel, use its printed times and values to compare what you promised with what happens.
6. **Tell the person** first that it is done and what they will show their friends, with the best pictures. Name the two or three professional techniques that made the difference, each with a few plain words. Then say which key shows the alternatives, for whom each would be the better choice, and what you could not check. Say also what you noticed in the game but did not change, such as a ledge nobody can reach, and what is missing before it can be sold. They need to decide nothing to enjoy it.
7. **After they have played**, remove what they do not want, write the choice into the brief and carry it through the whole game.

## When Godot alone is not enough

Read `library/parts.md` first. Most needs have an answer that is already in Godot. Offer an addon only for a gap you can show, and try it in a copy of the game.

## While the person works or plays

Pictures need a window. Tell them before you open one, start Godot with `--position -8000,0` so that it opens outside the screen, and close what you opened.

Learn from other games, but do not copy them: no names, characters, art, music, text or data.
