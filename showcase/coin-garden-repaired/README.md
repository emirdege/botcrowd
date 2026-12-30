# Coin Garden, repaired

[Coin Garden](../coin-garden) after Claude went through it with the commands `test`, `ui`, `look` and `mobile`. Same rules: tap the flowers, thirty seconds are one day.

```sh
godot --path showcase/coin-garden-repaired
```

| | Before | After |
|---|---|---|
| Different errors in random play | 7 | none found |
| Problems on the screens, five sizes | 6 | none found, also with texts 40% longer |
| Coins after a call or an empty battery | lost | at most the last two seconds are missing |
| Android's back button | closes the game | goes back, then asks |

- **Look:** a seed packet from the seventies. Striped sun, flat flowers, and every flower has a coin for a heart. The sun crosses the sky once a day, so nobody has to read the clock. All of it is drawn in [art.gd](art.gd).
- **Saves:** [save_file.gd](parts/save_file.gd) takes over the old `garden.json`, so players keep their coins.
- **Fairness in the shop:** no buttons over each other, the price is on the button, and a pot can be given back for the same price.

The fonts are [Shrikhand](fonts/Shrikhand-OFL.txt) and [Outfit](fonts/Outfit-OFL.txt), both under the SIL Open Font License.
