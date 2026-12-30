# A lamp catches fire

The reward of the game. Three layers, all from the same moment:

1. **0 to 0.05 s:** glass white, 1 frame, `hero` after that. The game around it stands still for 0.05 s (hit stop).
2. **0.05 to 0.35 s:** 24 sparks, `GPUParticles3D`, one shot, upward 1 to 2 m/s, falling with 3 m/s². They shrink to nothing, they do not fade, so nothing transparent is drawn over each other.
3. **0.05 to 0.6 s:** the light grows from 0 to 5 m, eased out, with one overshoot of 8%.

With "less movement": no hit stop, no overshoot.

## Check

```json
{"id": "lamp_lit", "kind": "effect", "on": "lamplighter.light.contact", "seconds": 0.6, "particles": 24, "colours": ["hero"]}
```
