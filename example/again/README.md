# One command after every change, against testing again with Claude

Connecting a game to the bots is the expensive part. Does it pay off when the same game is tested again and again?

Two games of more than 5000 lines each, made for this by another AI (Codex). To each it wrote five ordinary updates, one after another, without knowing botcrowd. Five of the ten updates break something that shows only while playing: an upgrade without effect, a reward that comes twice, a stretch that is far too hard. The rules were fixed before the updates were written. Somebody else (Codex again) judged the answers without knowing whose they were.

- **botcrowd:** one session connects the game and leaves one command behind. After each update only this command plays, without AI.
- **Plain Claude:** after each update a new session gets "did my last change break something for the players?" and may test for 30 minutes.

| | botcrowd | Plain Claude |
|---|---|---|
| Broken updates caught, with the right effect | 5 of 5 | 5 of 5 |
| False alarms | 0 of 5 | 0 of 5 |
| Connecting both games | 70 minutes, $7.75 | nothing |
| Ten updates | 20 minutes, $0 | 44 minutes, $7.15 |
| **Together** | **90 minutes, $7.75** | **44 minutes, $7.15** |

**For five updates botcrowd was slower and a little dearer, and found no more.**

When would it be ahead? This is **calculated from the table, not measured**. Nobody has played more than five updates:

| | Cheaper from update | Faster from update |
|---|---|---|
| First game (connected in 41 minutes, $4.04) | 7 | 12 |
| Second game (29 minutes, $3.71) | 5 | 22 |

It assumes that every further update costs as much as these five did on average. **It leaves out the cost of bringing the connection up to date** when a change alters the game's rules or renames what the connection uses. The command could be played after all ten updates without touching the connection, so we have no number for it, and we did not check whether everything new in them was covered. With that cost, both columns move to later updates.

What else we saw:

- Plain Claude names the line and the cause. The command mostly names what a player meets ("day 54 is suddenly hard"), and somebody still has to look for the reason.
- One of the five was not caught by the bots, but by a test of 900 lines that Claude had written while it connected the game.
- It is a small trial: two games, one attempt for each side, and mistakes that were planted.

`check.gd` in this folder is something else: it makes sure that the command sees ten known changes of our small games and keeps quiet when nothing broke.
