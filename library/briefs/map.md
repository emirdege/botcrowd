# Map brief

## Say this

1. **What it teaches** and which feeling it leaves. One of each.
2. **The route in sections:** metres, what happens, why it is there. The order that works: a safe try, the same with a risk, a twist, a rest. A new thing never comes together with another new thing.
3. **What is seen from where.** The goal or a landmark early, danger always before it can hurt. One view worth a picture.
4. **Where the player goes when lost**, and what a mistake costs in seconds.
5. **Build:** grid, pieces with counts, layers behind, light, which colours are forbidden in the background because they mean something.
6. **What moves in it** and how many at once.

For puzzles and boards: size of the board, the goal, which pieces and blockers, the move limit and who should win at the first try. Test that with `plan.gd` before drawing anything. For arenas: distances for fighting, cover, where enemies come from, ways out. For open maps: a landmark in every view, and something interesting every 30-60 s of walking.

## Start with

- Gaps, steps, passages: what `briefs.gd` prints as easy. In the first map stay below 60% of the longest jump. Hard ones up to 90%, never 100%.
- Danger is visible for at least `reaction` + 0.5 s before it matters, twice that when it is new.
- 30-90 s for a level on a phone, a safe point at least every 20 s.
- A rest after every second challenge.

## Build it grey first

Boxes in Godot with the right sizes, the real player and the real speed. Change the numbers there until it plays well, write them back into the brief, and only then order art. Maps drawn before they were played are thrown away.

## Fields

`grid`, `length`, `seconds` (planned, without mistakes), `gap`, `step` (the largest ones), `narrow` (the narrowest passage), `ahead` (from how far the nearest danger can be seen), `pieces` {id: count} and `characters` {id: count} that are in view together at most.
