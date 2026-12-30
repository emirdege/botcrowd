# Scrap Quilt, a test for botcrowd

A small phone puzzle: drag scraps of cloth onto the quilt, full rows and columns make room again. Two buttons at the bottom switch between the game with its mistakes and the repaired one.

```sh
godot --path showcase/scrap-quilt
```

<img src="../../docs/tap.webp" width="600" alt="Two phones side by side. A short tap on a scrap sews it onto the quilt on the left. On the right it goes back into the basket.">

## We hid three mistakes and did not tell botcrowd. This is what it found

A separate Claude got a copy without the switch, the comments and this page. It was asked only: "Test my game before I show it to other people." It had the commands of this repo and took 5 minutes.

| | How it was found | Before | After |
|---|---|---|---|
| **Hidden by us** | | | |
| A short tap on a scrap is taken as a move | read the code, then sent real touches with a script of its own | 259 of 300 first taps | 0 of 300 |
| Buttons beside the camera | `screens.gd` | on 2 of 5 screen sizes | on none |
| A half-written save loses the best score | `survive.gd` | error, best score 0 | comes back from the backup |
| **Not planned by us** | | | |
| The quilt is gone when the phone closes the game | played, killed the game and started it again | lost | goes on where it was |
| One tap on "New quilt" throws everything away | sent a touch | no question | asks first |
| A touch that the phone takes away still counts | sent a cancelled touch | sewn on | goes back |
| "Start again" does not look like a button | looked at the pictures | pale on pale | dark blue |

The counts in the table are our own, measured afterwards on both versions.

What this does not show: one trial is not a statistic, and we did not try the same thing without botcrowd. Shortly before, we had met the tap mistake in another game and written into the `test` command that a touch without dragging should be tried.

## The simulated players

120 of them played each version. They touch a scrap now and then without dragging it, as often as we told them to. The game with the mistakes took 128 of 468 such taps as a move, the repaired one none of 470. They won about equally often in both, so the repair makes the game less annoying, not easier.

```sh
mkdir -p showcase/scrap-quilt/addons && cp -r addons/botcrowd showcase/scrap-quilt/addons/
godot --headless --path showcase/scrap-quilt --import
godot --headless --path showcase/scrap-quilt --script res://addons/botcrowd/run.gd -- n=40 losses=1
```

The font is [Outfit](fonts/Outfit-OFL.txt), under the SIL Open Font License. Everything else is drawn in [patches.gd](patches.gd).
