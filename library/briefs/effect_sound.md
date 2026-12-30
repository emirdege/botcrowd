# Effect and sound brief

Both answer one moment. Name it: `"on": "hero.attack.contact"` (character, clip, event), `"menu.play"` (screen, touch) or `"game.win"` (an event of the rules). `briefs.gd` finds moments that nothing answers, and answers to moments that no longer exist.

## Effect: say this

1. **What it tells the player:** hit, reward, danger, only mood. The strongest effect belongs to the most important moment, so rank them before designing one.
2. **Layers with times:** flash (1-2 frames), shape (0.05-0.3 s), what remains (0.3-1 s).
3. **Numbers:** how many particles, how fast, how they end. Shrinking is cheaper than fading, because transparent things are drawn over each other.
4. **Colour by meaning**, from the palette. Danger and reward never share one.
5. **What happens with "less movement"** switched on. At most three flashes in a second.

Start with: small hit 0.15 s and 6-10 particles, reward 0.6 s and 20-40, win 1.5 s. In Godot `GPUParticles2D/3D`, `CPUParticles2D` for small bursts, a `Tween` for everything with one shape.

## Sound: say this

1. **Material and size** in ordinary words: "a boot on clay", not "a nice step".
2. **Layers:** attack (tells when), body (tells how heavy), tail (tells where).
3. **Loudness as a rank:** danger, own actions, rewards, surroundings, music. What becomes quieter while it plays.
4. **Variants** for everything heard more than once in 10 s: 3-5 of them, pitch ±5%.
5. **Where it comes from:** recorded, made in code, bought, free with licence.

For music also: beats a minute, key, length in bars, which stems, what makes it change. Rewards in the key of the music never sound wrong.

Start with: peaks at -3 dB for the loudest effect, -12 dB for steps. WAV for short sounds, Ogg Vorbis for music and long ones ([docs](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_audio_samples.html)). No silence at the start: 30 ms are already felt as late.

Claude cannot hear. The script finds silence, wrong length and peaks. Whether it sounds good, a person decides.

## Fields

`on` (one, or a list), `seconds`, and for effects `particles`, for sounds `loop`, `peak_db`, `variants` with `{n}` in the `file`: `res://sounds/step_{n}.wav`.
