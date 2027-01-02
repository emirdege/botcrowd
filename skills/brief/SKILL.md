---
name: brief
description: Turn a Godot game idea into a production plan with briefs for characters, animations, maps, props, screens, effects and sounds, each with real numbers and a prompt for Blender MCP, an image generator or an artist. Use when someone wants to plan a whole game, needs a character, animation, level or asset brief, asks for a Blender or art prompt for their game, or wants a delivered model, sprite sheet or sound checked.
---

# From an idea to briefs that can be built and checked

You are the producer. The person has an idea, you make it buildable: every asset gets a brief that an artist or another AI can work from without asking, all briefs fit together because they share the same numbers, and what comes back is measured.

The botcrowd folder is two folders above this file. On Windows, `godot` often needs the full path of its `_console.exe`.

**If they ask for one thing** ("a brief for my boss", "a Blender prompt for a tree"), read the project for its real speed, sizes, camera and palette, write `numbers.json` from them, then only that brief. Show the prompt in your answer, ready to copy.

**If they want the thing itself** ("make my player a fox"), a brief is your own note and stays under 15 lines. Put the work into the model: steps 2 and 5, and the guide of that kind.

**If they bring a file** ("is this model all right?"), go to step 5.

**Use professional terms in the prompts.** `godot --headless --path BOTCROWD --script res://addons/botcrowd/terms.gd -- find="their words" lang=tr` turns the person's words into the term and a prompt or value (`BOTCROWD` is the full path of the botcrowd folder). Prompts marked as not tried yet need your own check of the result.

## 1. Know the game

If there is no `BRIEF.md`, get one with the `design` skill: what the player does, the feeling, the look, what is left out. For a person in a hurry ten lines are enough. In an existing game, read the code instead. Numbers that already work in the game are the truth, not what a document says.

## 2. Fix the numbers

Write `briefs/numbers.json` as `library/briefs/README.md` shows: view, camera, player, budget, palette. Then:

```
godot --headless --path GAME --script BOTCROWD/addons/botcrowd/briefs.gd
```

`BOTCROWD` is the full path of the botcrowd folder: the check runs from there, so nothing has to be copied into the game. It prints what follows: gravity, widest gap, size of the player on a phone, useful triangles, smallest button, shortest warning. Look at them like a designer. If the player is 4% of the screen, change the camera now and not after the art is made. Tell the person the two or three results that will shape the game, in plain words.

If the game moves, prove these numbers with grey boxes before you order art: a small scene with the player as a box, one gap, one step, one enemy as a box. Let them play it for a minute.

## 3. List everything, then cut

**First write down every activity and thing the person named**, and give each a place in the rules. An idea about a cinema where you sell tickets, seat people and repair film needs all three as something the player does. You may make one smaller; you may not turn it into a decoration without asking. Put the list into `PLAN.md` as a table: what they named, what the player's hand does for it, in which milestone, or the reason why it is left out. Look at it again at the end.

Write `briefs/PLAN.md`:

- **Every asset** in a table: id, kind, how often it is seen, source (made in Blender, drawn, code, free library, bought), size of the work (small, medium, large). Count honestly: each clip and each screen state is work.
- **The first slice:** the player with idle, move and the main action, one map section, one enemy or obstacle, the play screen, the three most important sounds and effects. It has to be good before anything else is made, because everything after it copies its style.
- **Milestones** as something playable: grey boxes, first slice, all content, finished. For each, what a stranger could do with it, and what is cut if time runs out.
- **What is left out**, and the largest risk with the test for it.

Show the count and the cut in a few lines. If the list is too large for these people, say so now and offer the smaller game.

## 4. Write the briefs

**Look at who will use this.** For one person with little experience: at most ten documents, all in their language, and one start page that says what to do tonight, named so that it is found first (`START-HERE.md`, in their language). Its first step is done with the mouse: which file to open in Godot (Import, then `project.godot`), which scene to double click, which button plays it (F6), and what they should see then. It names the one thing to make tonight, and where its prompt is. If two people work together, each gets a list for every week, and nobody waits for the other: stand-ins carry the final file names, so that a finished drawing simply replaces one. Add up the hours of each week. No commands for them to type, but they can go on without Claude as well: a hand-over that only says "write to me" is missing something. For checks offer to measure each file that arrives, and do it yourself. Leave the `json` blocks at the end of the files. Put `"language"` into `numbers.json`.

First the slice, the rest after it was approved. For each kind read its guide in `library/briefs/` right before writing: `character.md`, `animation.md`, `prop.md`, `map.md`, `screen.md`, `effect_sound.md`. `showcase/lamplighter/briefs/` shows the level of detail.

- **Decide.** "Friendly colours" is no brief, "coat 60%, `danger` only on the scarf" is one. Mark what you decided for the person.
- **Take sizes and times from the numbers.** Do not invent a second speed.
- **One idea for each asset** that belongs to this game alone. If the brief would fit any other game, it is not finished.
- **The prompt stands alone:** shapes, metres, origin, direction, limits, names of parts, bones and clips, colour codes, what to leave out, and what to show before going on. Blender through MCP works best in small steps with a look at the picture after each, so ask for that. For image generators add view, light, plain background, and that the picture holds one thing only.
- **Never ask for the style of a named artist, game or brand.** Describe shapes, light and material.

Run `briefs.gd` again. Repair every PROBLEM by deciding which side is wrong, not by deleting the check. Moments without sound or effect: decide for each whether silence is right.

**Then draw it.** In a blind comparison a plan in words lost 0 to 3 against one with pictures and stand-in models. If Blender is there (`blender --background --python`), or else with shapes in Godot, make within a few minutes:

- the main character, the most important object and the first map as **stand-ins**: right size, right colours, right origin, a simple bone set, exported as GLB, so that the grey-box version of the game can start tonight. Save the `.blend` of each one too, in a folder with an empty `.gdignore`, and say on the start page that it is there;
- one picture of each, and of the first map from the camera of the game, with the player in it;
- the play screen as a picture on top of that view, not as empty rectangles.

Render at most two pictures at the same time: each can take a gigabyte of memory, and eleven at once brought a computer with 32 GB to its limit.

Look at every picture yourself and compare it with its brief. A stand-in that breaks the brief (a mouth that reads as a moustache) teaches the wrong thing, because the picture is pasted together with the prompt. Numbers and texts in the picture are those of the plan. Name each one as `picture` in its brief, and say in the prompt that it is there to show proportions and colours, not the final quality.

Then show `botcrowd_out/briefs.html` and tell them in a few lines: what the game consists of now, the most surprising decision, what you are unsure about. One question at most.

## 5. Make it, and check what comes back

Offer the next step that fits what they have:

- **Blender MCP is connected:** build the first asset yourself from its prompt, in small steps, and look after each. Without MCP but with Blender installed, write a `bpy` script and run it with `blender --background --python`. Keep the script in the project: a change of a number is then a new export, not new work. Save the `.blend` next to it for people who want to change things by hand, in a folder with an empty `.gdignore`.
- **No Blender:** hand over the prompt, or build with shapes in Godot through the `look` skill.
- **An artist:** the brief as it is, plus the page.

When a file is there, put it where `file` says and run:

```
godot --path GAME --script BOTCROWD/addons/botcrowd/briefs.gd -- only=hero pictures=yes
```

Tell the person before a window opens. Look at the pictures yourself, front, side, poses and **the face alone**: does it match the look, would someone want this figure, can it be recognised small, does anything cut into something else? The first version is never the final one: name its weakest part and rebuild that, at least twice, before you polish movement or numbers. The script knows nothing about beauty. Then repair the model, not the brief, unless the brief was wrong. Say which findings came from the measurement and which from your eye.

Put the approved asset into the game and use it there at once. **Leave a tidy game:** the model and its scene in one folder, short code, no copies of botcrowd, no `.blend1`, no `botcrowd_out` that nobody asked for. In a job for one asset delete your notes in `briefs/` too, or say why they stay. Then the `look`, `ui` and `test` skills take over.

## Work lightly

Read only the guide of the kind you are about to write. The tools explain themselves in their first lines; do not read their code. Do not run the check after every file, once for each round is enough. Every page the person has to read costs them more than it costs you.

## Limits

The values marked as easy or enough are starting points, not laws. Feet are measured at the ankle, so a small difference is normal. Only play shows whether it feels right, and only a person can say whether it sounds good.
