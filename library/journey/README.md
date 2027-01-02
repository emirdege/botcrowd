# The way of a player through a game

Which screen comes when, where each one sends the player, what waits for people who come back, and where money is earned. Written down before it is built, in one file: `journey.json`. [ads.json](ads.json) is a whole one for a game that lives from ads, [shop.json](shop.json) for one that only sells.

```sh
godot --headless --path GAME --script BOTCROWD/addons/botcrowd/journey.gd
```

`BOTCROWD` is the full path of the botcrowd folder. It looks for ways that end nowhere and for things the stores forbid, then plays a week with four kinds of people and a month with the one who comes every day and writes `botcrowd_out/journey.html` to look at. A `PROBLEM` breaks a rule or leaves the player stuck. A `note` is advice. The four people are guesses: they show what the plan does to someone, never how many will stay.

## The plan runs

[`parts/shell.gd`](../../parts/shell.gd) builds everything around the round from the same file: the first start in the game, result, home, levels, what got ready, shop, places for ads by the rules above, settings, saving and the welcome for people who come back. You make the round, it does the rest. Copy it with its four neighbours, and change a number in `journey.json` to change the game. It pretends the shop and the ads until the real ones are connected.

## The fields

| Field | What it says |
|---|---|
| `game`, `genre`, `language`, `audience` | `language` is the one of the page (`tr` is built in, others through `words`: `{"Screens": "Pantallas"}`). `audience`: `kids` or `everyone` |
| `earn` | `ads`, `shop`, `both`, `once` (one purchase opens everything) or `none` |
| `currency` | The sign beside prices in the trial version |
| `round` | `count` of levels (0: endless), `seconds` of a level or match, `win` as a share from 0 to 1, `results`: seconds on the screen after it |
| `screens` | By a short id. `name` is what the player reads, `start`, `for` (why the player is here), `main` (the one large button), `leads_to`. Call the playing screen `game` |
| `first_minutes` | `at` in seconds, `what`. `play: true` where the player acts for the first time |
| `later` | What is new after days and not after rounds: `{"what": "guest", "day": 8, "every": 3, "many": 7}` is seven different guests, one every three days from day 8 on. `many` is how many different ones you will really make. What repeats is not new |
| `opens` | New things and when each appears: for the id of a screen or a name from `back` the number of played rounds, for all else, such as a new rule, the number of won levels |
| `back` | What gets ready while the player is away: `what`, `hours`, `from_round`, `misses` (`nothing` or `lost`) |
| `ads` | `kind`: `full` (between rounds), `chosen` (tapped for a reward), `banner`. `where`: `after_win`, `after_loss`, `after_round`, `app_open`. `from_round`, `every` (seconds between two), `seconds`, `gives`, `a_day` |
| `shop` | `id`, `price`, `kind`: `unlock`, `no_ads`, `coins`, `looks`, `random`, `season`. `about` (one sentence), `restore`, `odds`, `helps` (makes winning easier), `gives` (how many coins) |
| `ask` | Permissions and ratings: `what`, `round`, `after` |
| `assume` | Only the person's own guesses, for a sum: `full_ad` and `chosen_ad` (money for one ad seen), `buyers` (share from 0 to 1), `basket`, `store_share`, `wanted` (each month), `price_of_a_player`, `players` (`{"loves it": 0.1}`) |

## Where each screen sends the player

The first screen of a new player is the game itself. Apple gives the same advice: play at launch, no splash screens, menus or agreements first, one step at a time, and no request for a rating or notifications during it [1]. The home screen may wait until there is something to choose.

| Screen | The question in the player's head | The large button | Also here | Not here |
|---|---|---|---|---|
| Play | What do I do? | the game itself | pause | shop, offers |
| Result, won | Was I good? What next? | Next | what was gained, one thing that is almost reached | three offers |
| Result, lost | What went wrong? | Again, in one touch | how close it was, one tip or a chosen ad for help | a full-screen ad |
| Home | Where am I? | Play, with the next goal on it | the one thing that is ready now | more than one red dot |
| Collection | What do I have, what is missing? | Play for the next piece | where to find it | an empty grid with 200 locks |
| Shop | What do I get for it? | the honest best seller | price in real money, restore | countdowns that begin again |
| Pause | I have to go | Go on | sound, leave without loss | |

## People who stopped

Look at how long they were away, and send them to one thing.

| Away | What they meet |
|---|---|
| Less than a day | Exactly where they stopped |
| One to three days | What got ready while they were away, collected in one touch, then play |
| A week | One line about where they were, an easy round to find back in, then what is new |
| A month | The offer to repeat the first lesson, a present that is useful at once, everything they own still there |
| Lost the last five rounds | Another way: an easier side path, more help, a different mode. Nobody comes back to a wall |
| Never comes back | They cannot be reached from inside the game. An update, a store page and other people have to do it |

Notifications need permission. New Android apps have them off until the player agrees [2], so ask at the moment when something is getting ready, and say what the message will be. Apple forbids making them a condition, and advertising in them needs an opt-in and a way out [3].

## A game that lives from ads

People pay with time, so many short rounds and natural breaks matter most.

- **Ads the player chooses come first.** Offer them where the wish is already there: one more try, a hint, double the reward. See [ads the player asks for](../earning/without-annoying/chosen-ads.md).
- **Full-screen ads only at a real break.** Google Play names an ad at the beginning of a level, or after a button that should start something, as not allowed. After the score screen is fine [4].
- **Start late.** Count in rounds and in minutes, not only in one of them. One studio that lives from ads starts them after about eight minutes in one of its games and leaves out the ad after a loss in another [5].
- **Reset the clock when somebody chose an ad.** They have just paid.
- **Sell "no ads".** It should also keep the rewards that the chosen ads gave.
- **Design for it:** rounds under two minutes, a reward that can be doubled, a break that feels like a breath.

## A game that lives only from its shop

Few people buy, so the game has to be loved for long before the shop is seen.

- **No ads at all, and say so** on the store page. It is a reason to choose the game.
- **Sell more of the good thing:** a people, a chapter, a mode, a look. [Expansions](../earning/without-annoying/more-of-it.md) are the cleanest form.
- **Show it where it is wished for:** the locked people in the choice of peoples, playable once, not a window at the start.
- **Do not sell the way out of a wall you built.** Let bots without money play first (`test` skill). If they stop where the offer begins, players will notice too.
- **Coins that cost money** hide the price. EU consumer offices ask for the price in real money beside it, and against bundles that never fit [6]. Bought coins may not run out, and the chances of random boxes have to be shown before buying [3].
- **Design for it:** depth, things worth owning, a reason to talk about it with friends.

**Both together** works when they serve different people: chosen ads for those who never buy, and one purchase that ends every full-screen ad. **Paid once** needs a store page that convinces alone: no first minute can help before the purchase.

## Sources

Read in December 2026. Rules change, so open them again before a release.

1. [Apple, onboarding for games](https://developer.apple.com/app-store/onboarding-for-games/)
2. [Android, notification permission](https://developer.android.com/about/versions/13/changes/notification-permission)
3. [Apple, App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) 3.1.1 and 4.5.4
4. [Google Play, better ads experiences](https://support.google.com/googleplay/android-developer/answer/12271244)
5. [Azur Games about its own games](https://azurgames.com/blog/the-nuances-of-our-ad-monetization-setup-when-to-replace-rewarded-ads-with-interstitials-and-when-its-better-not-to-show-ads-at-all/), State.io and Stack Ball. The company sells games that live from ads, so it is not neutral
6. [Lewis Silkin about the EU principles for in-game money](https://www.lewissilkin.com/insights/2026/10/15/eu-consumer-protection-network-launches-action-involving-nine-video-games-compani-102o5do)

The tables are our advice, not measured facts.
