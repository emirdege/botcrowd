---
checked: 2026-12-30
---
# How mobile games in each genre earn

From an open dataset of 8,055 games. Its store pages were read in late October 2026.

| Store genre | Games counted | Free, ads and purchases | Free, only ads | Free, only purchases | Free, neither | Costs money |
|---|---|---|---|---|---|---|
| Puzzle | 1,508 | 76% | 8% | 7% | 1% | 9% |
| Casual | 1,701 | 78% | 8% | 7% | 1% | 6% |
| Simulation | 1,284 | 68% | 5% | 12% | 0% | 15% |
| Action | 962 | 64% | 6% | 14% | 1% | 14% |
| Board | 579 | 69% | 8% | 7% | 0% | 16% |
| Role-Playing | 643 | 49% | 3% | 29% | 1% | 18% |
| Adventure | 575 | 51% | 2% | 17% | 2% | 28% |
| Strategy | 605 | 43% | 2% | 30% | 0% | 24% |
| Sports | 395 | 68% | 3% | 11% | 3% | 15% |
| Card | 434 | 53% | 12% | 17% | 3% | 16% |
| Word | 308 | 80% | 4% | 5% | 0% | 10% |
| Racing | 302 | 70% | 4% | 10% | 1% | 16% |
| Casino | 203 | 60% | 8% | 15% | 11% | 7% |
| Trivia | 207 | 68% | 7% | 10% | 2% | 13% |

- **It shows what is common, not what works or what players like.** For that, read player reviews and what developers say, and be careful with numbers from companies that sell ads.
- It is not the whole market: mostly games from the US charts and other games of the same studios. Small and failed games are missing.
- Only games found on both stores are counted, because the labels for ads and purchases come from Google Play and the price from the App Store. A game can be in several genres.

## Finding example games

The table behind this has one row per game with ratings, downloads, prices and store links. It is 4 MB, so filter it and never read it whole:

```sh
curl -sL https://raw.githubusercontent.com/phescobbar/mobile-games-data/HEAD/mobile-games.csv -o "${TMPDIR:-/tmp}/games.csv"
python3 - Racing no "${TMPDIR:-/tmp}/games.csv" <<'EOF'
import csv, sys
rows = [g for g in csv.DictReader(open(sys.argv[3], encoding="utf-8")) if sys.argv[1] in g["genres"].split("; ") and g["android_ads"] == sys.argv[2]]
rows.sort(key=lambda g: -int(g["ios_ratings"] or 0))
for g in rows[:25]:
    print(g["name"], g["studio"], g["genres"], g["price_ios"], "ads:" + g["android_ads"], "purchases:" + g["android_iap"], sep=" | ")
EOF
```

`no` lists games without ads, `yes` games with ads, and `""` games whose labels are missing. Studios choose their own genres, so check that a game really belongs there before you use it as an example.

## Source

[Boltshorts](https://boltshorts.com/data/) mobile games data, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The table above is our own summary of it.
