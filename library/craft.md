# Words of the trade

What people say, what professionals call it, a value to start with and how to check it. Use the professional name when you write a brief or build something: it says exactly what is meant. When you talk to the person, add what it means the first time.

Values without a source are our own starting points. Change them by playing. Frames here are physics ticks at 60 per second, 17 ms each. Test a time window from both sides: just inside it works, just outside it does not.

## Movement and controls

| What people say | What it is called | Start with | Check |
|---|---|---|---|
| "I pressed jump and it did not jump" | Jump buffering [1] | 0.1 s | 5 ticks before landing it jumps, 8 before it does not |
| "I fell although I was on the edge" | Coyote time [1] | 0.08-0.1 s | 4 ticks after the edge it jumps, 8 after it does not |
| "Jumping feels like the moon" | Fall gravity multiplier, time to apex | x1.8, 0.35 s; gravity = 2h/t² | Measure height and time, not the constants |
| "I want small and big jumps" | Variable jump height | Cut the upward speed by half on release | Tap and hold differ by 2 times or more |
| "I need a bit more time at the top" | Apex modifier (half gravity at the peak [1]) | Below 40 px/s | Only while the button is held |
| "I bumped my head on a corner" | Corner correction [1] | 4-6 px | Jump against a ledge corner: it slides past |
| "It slides like on ice" | Acceleration and deceleration time | 0.06 s and 0.05 s | Frames to top speed and to standstill |
| "My finger covers the game" | Thumb zone, floating joystick, touch offset | Lower third; aim point 60 px above the finger | Play on a real phone with one hand |

## Hits and fights

| What people say | What it is called | Start with | Check |
|---|---|---|---|
| "My punch has no force" | Hit stop: both sides freeze [2] | 50 ms light, 120 ms heavy | The game around them goes on, input is still read |
| "It came out of nowhere" | Telegraph, startup frames | 0.4-0.6 s, shape and sound | A bot with 0.3 s reaction time can avoid it |
| "I can hit without thinking" | Recovery frames, commitment | 12-20 frames | Missing costs something |
| "My combo does not come out" | Input buffer, cancel window | 0.15 s, room for one press, used once; last third of the recovery | A press inside the window comes out, an older one does not |
| "He keeps hitting me" | Invincibility frames | 0.8 s with blinking | Two enemies cannot trap the player |
| "I cannot move after a hit" | Hit stun | 0.15-0.3 s, always shorter than the invincibility | Seconds until the player has control again |
| "The enemy flies away and I miss" | Knockback against reach | Distance at the hit + knockback stays inside the reach, or the attacker steps along | A hit at full reach, then a second one: it lands |
| "Everybody attacks at once" | Attack tokens | 1-2 attackers at a time | Count the attackers in a crowd |
| "The shaking makes me sick" | Trauma-based shake with a setting | trauma² x 8 px, gone in 0.4 s | The setting at 0 turns it off |
| "It is unfair" | Hurtbox smaller than the picture | 70-80% for the player, 100-110% for targets | Turn on Visible Collision Shapes |

## Camera

| What people say | What it is called | Start with | Check |
|---|---|---|---|
| "I cannot see where I am going" | Look-ahead, dual-forward focus [3] | 12-15% of the screen, 0.5 s to change side | Turning back and forth does not swing the picture |
| "The picture jumps with every jump" | Platform snapping [3] | Height changes only after landing | Ten jumps on the spot: the camera stays |
| "It follows every little step" | Camera window (dead zone) [3] | 10% of the width | Small steps do not move the camera |

## Look

| What people say | What it is called | Start with | Check |
|---|---|---|---|
| "It looks messy" | Value structure, focal point | 3 groups of brightness; the brightest contrast on the player | A small grey screenshot still shows who is who |
| "All enemies look the same" | Silhouette, shape language | Round is friendly, pointed is dangerous | Black shapes at 48 px can be told apart |
| "The colours do not fit" | Limited palette, hue shifting | About 60% main, 30% second, 10% accent on the screen; shadows shift in hue | Measure the share in a screenshot; the accent marks only what matters |
| "It looks dead" | Secondary motion, idle animation, ambient particles | 2-4% movement, out of step | One second of standing still still lives |
| "It looks cheap" | Consistency and finish: line width, pixel size, light direction, depth | One rule for each; three tones on what matters; every screen is designed, the end screens too | Put five things from the game side by side: one hand made them |
| "It is too small to love" | Screen presence of the focal object | Figure games 1/8 to 1/5 of the screen height. The picture may be larger than its collision shape | People name it from a thumbnail 300 px wide |
| "It moves like a robot" | Anticipation, follow-through, easing | 3-5 frames before, 6-10 after | Starts and stops are eased where something has weight; machines and shots may move evenly |

## Sound

| What people say | What it is called | Start with | Check |
|---|---|---|---|
| "The sound gets on my nerves" | Pitch and sample variation | ±5-8%, 3 variants, never the same twice | Play it 20 times in a row |
| "I cannot hear the important things" | Ducking, sound priority | Music -6 dB for 0.3 s | Danger is heard in the loudest moment |
| "I have no sounds" | Procedural audio | `AudioStreamWAV` filled in code: noise for paper and steps, a falling sine for a hit, a pentatonic scale for success | Someone has to listen: Claude cannot hear |
| "It needs more punch" | Layering: attack, body, tail | Click, low hit, short room | Mute each layer: something is missing |
| "The music does not fit the action" | Vertical layering | 3 stems that fade in over 1 bar | Changes happen on the beat |

## The first minutes and coming back

| What people say | What it is called | Start with | Check |
|---|---|---|---|
| "They leave at once" | First-time user experience, time to fun | First success within 10 s, no menu before it | Bots show how early a success is possible, only strangers show if it is understood |
| "They do not understand it" | Teach by playing: safe try, use, twist | One new idea at a time, no text wall | A stranger needs no explanation |
| "It is boring after a while" | Difficulty curve with rests, interest curve | Every 4th-5th part easier | `plan.gd` or the `botcrowd` skill |
| "They do not come back" | Open loop: something visibly unfinished | One at the end of every visit | Ask strangers what they would do next. Bots cannot tell |
| "They have too much money" | Sources and sinks | Hours needed for the next thing grow slowly and never jump | Money left and hours to the next buy over 30 days, with `grow.gd` or the real shop |
| "It is only luck" | Meaningful choice; luck before the decision, not after | Two good options that differ | Good players do not always pick the same one |

## For everyone

| What people say | What it is called | Start with | Check |
|---|---|---|---|
| "I cannot read it" | Text size and contrast | On phones at least 18 px at 100 DPI and growing with it, so 72 px at 400 DPI [4]; contrast 4.5:1 for text, 3:1 for large text [5] | Measure where the background is closest to the text |
| "I cannot tell the colours apart" | Redundant coding | Shape or sign as well as colour | A grey screenshot can still be played |
| "It flashes too much" | Reduce motion and flashes | At most 3 flashes in any second, all effects together [6] | Fast hits in a row stay below it; a setting lowers the rest |
| "The camera hole covers the button" | Safe area | `DisplayServer.get_display_safe_area()` | Test long and short screens |
| "It sits small in a corner of the phone" | Stretch mode and aspect | `canvas_items` and `expand`, controls tied to the edges | Windows of 9:16, 9:21 and 3:4 |
| "It gets slow" | Frame budget, draw calls, overdraw | 16.7 ms for 60 pictures a second | Measure on a cheap phone, not on the computer |

## Sources

1. [Maddy Thorson, Celeste and Forgiveness](https://maddymakesgames.com/articles/celeste_and_forgiveness/index.html) names these techniques. The values are ours.
2. [Capcom, Street Fighter seminar](https://game.capcom.com/cfn/sfv/column/131545?lang=en) explains hit stop and uses 8, 12 and 16 frames as an example.
3. [Itay Keren, Scroll Back](https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers) describes and names the ways a camera can follow.
4. [Xbox Accessibility Guideline 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101)
5. [Xbox Accessibility Guideline 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102)
6. [W3C, Three Flashes or Below Threshold](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html)
