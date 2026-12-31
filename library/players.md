# Where the numbers of the simulated players come from

Most of them are guesses. This page says which ones can be compared with something that was measured, and with what. Checked on 2026-12-31. If a number in the code changes, `library/check.gd` asks for this page to change too.

- **Related**: something close to it was measured, not the same thing. In range means only that the value is not absurd.
- **Guess**: we found no measurement of the same quantity, or none that we could open and read.

No value here is a direct measurement of people playing phone games.

## Real-time games

`REALTIME` in [personas.gd](../addons/botcrowd/personas.gd), novice / impatient / expert.

| Value | Ours | Kind | What we compared it with |
|---|---|---|---|
| `reaction` | 0.3 / 0.22 / 0.16 | Related | Pressing a button when something appears took 0.231 s on average, 0.213 s without the delay of the screen and mouse, and differed by 0.027 s (one standard deviation) between people [1]. Following a target that moves unpredictably by hand lagged 0.221 s behind, with a wide spread of 0.110 s [2]. All three values lie within two standard deviations of [2]. For plain reactions [1], 0.3 is slow and 0.16 is fast. |
| `foresight` | 0.95 / 0.95 / 1.0 | Guess | People lag only 0.054 s behind a target that they can predict [2], so they do make up for most of their delay. That was about a target, and `foresight` is about one's own controls, so the numbers cannot be converted. |
| `lookahead` | 0.5 / 0.5 / 1.2 | Guess | |
| `think_every` | 0.15 / 0.12 / 0.04 | Guess | |
| `error` | 0.28 / 0.2 / 0.07 | Guess | It is a share of the whole stick. Studies give pixels or degrees. `calibrate.gd` can fit it to your players. |
| `learn_floor` | 0.6 / 0.8 / 0.4 | Guess | |
| `boldness` | 0.2 / 0.9 / 0.7 | Guess | |
| `care` | 1.0 / 1.0 / 1.0 | Guess | Multiplies the distance from danger that your adapter keeps. 1 is your own guess. |

## Puzzles and turns

`ALL` in the same file, novice / impatient / expert.

| Value | Ours | Kind | What we compared it with |
|---|---|---|---|
| `think_steps` | 14 / 10 / 400 | Guess | |
| `noise` | 0.14 / 0.09 / 0.02 | Guess | |
| `seconds` | 2.5 / 1.0 / 0.5 | Guess | |
| `patience` | 9.0 / 4.0 / 25.0 | Guess | That people have a personal limit of tries and leave when a level asks for more is also how a published model of a real match-3 game works [3], but we found no limits in numbers. |
| `hint_after` | 3 / 2 / 8 | Guess | |
| `wait_ok` | 0.8 / 0.35 / 0.95 | Guess | |
| `combo` | 0.15 / 0.3 / 0.6 | Guess | |

## Money

`ALL` in [spender.gd](../addons/botcrowd/spender.gd), never pays / watches ads / pays a little / pays a lot.

| Value | Ours | Kind |
|---|---|---|
| `ads` | 0.2 / 0.95 / 0.4 / 0.1 | Guess |
| `pay` | 0.0 / 0.0 / 0.35 / 0.9 | Guess |
| `budget` | 0.0 / 0.0 / 2.0 / 30.0 | Guess |
| `looks` | 0.1 / 0.1 / 0.15 / 0.4 | Guess |

## Visits

The four people in [journey.gd](../addons/botcrowd/journey.gd). Related: in the best quarter of mobile games a session lasts about 5.2 minutes and there are 5.3 to 5.7 sessions a day [4]. That is an average over the players of a game, from a summary of the report. Our people come less often and stay longer.

| Who | Visits a day | Minutes each | Days a week |
|---|---|---|---|
| looks in once | 1 | 6 | 1 |
| a bit every day | 2 | 8 | 7 |
| loves it | 4 | 15 | 7 |
| only at the weekend | 2 | 20 | 2 |

## How hard are real levels?

For your level plan, not for the bots. In one match-3 game people needed about 1.4 tries for each win on the earliest levels and about 3 later, with strong ups and downs, and more than 30 in 0.34% of all cases [5]. Those players had all reached level 200, so whoever left early is missing. Another study of a match-3 game measures difficulty as wins divided by all tries [6], as `calibrate.gd` does.

We looked for free data of real levels to compare the bots with, and found none.

## Sources

1. Woods and others, "Factors influencing the latency of simple reaction time", 2015, 1,469 people in a laboratory: https://pmc.ncbi.nlm.nih.gov/articles/PMC4374455/
2. Parker and others, "Sensorimotor delays in tracking may be compensated by negative feedback control of motion-extrapolated position", 2021, 28 people: https://pmc.ncbi.nlm.nih.gov/articles/PMC7884356/
3. Roohi and others, "Predicting Game Difficulty and Churn Without Players", 2020: https://arxiv.org/abs/2008.12937
4. "GameAnalytics: Mobile and PC Game Benchmarks in 2026", a summary by GameDev Reports. The report itself was too large for us to open: https://gamedevreports.substack.com/p/gameanalytics-mobile-and-pc-game
5. "Personalized Game Difficulty Prediction Using Factorization Machines", 2022: https://arxiv.org/abs/2209.13495
6. "Statistical Modelling of Level Difficulty in Puzzle Games", 2021: https://arxiv.org/abs/2107.03305
