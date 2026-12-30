# Screen brief

## Say this

1. **What the player wants here**, one thing. That is the largest and lowest button.
2. **Order for the eye:** first, second, third. Everything else is quiet.
3. **Layout** on the base screen: which edge each group is tied to, what grows on a tablet, what stays out of the safe area.
4. **All states:** first visit, nothing there yet, full, not enough money, no network, paused by a call. Most ugly screens are a state that nobody drew.
5. **What answers a touch** and how the screen comes and goes, in seconds.
6. **Words**, as they will stand there. The longest language needs 40% more room.
7. **Where every button leads**, and the way back.

Draw the path of all screens first. From opening the game to the first move there should be one touch or none.

## Start with

- Buttons 48 dp or more, texts 11 points or more. `briefs.gd` prints both in pixels of your base screen. The main button is twice that.
- At least 8 dp between two things that can be touched. Things that cost money or delete something are not next to the main button.
- Touch: down to 94% within 0.06 s, back with a small overshoot. Windows come in 0.2 s and leave in 0.12 s.
- One typeface with two weights, or two typefaces. Three sizes of text.
- Contrast 4.5 to 1 for text, over the busiest background it can have.

## After building

`screens.gd` from the `ui` command measures the real screen at five sizes. The brief only says what was planned.

## Fields

`start`: true for the first screen, `touch` [{`name`, `size` [w, h]}], `text` [{`name`, `size`}], `leads_to` [ids], `states` [names].
