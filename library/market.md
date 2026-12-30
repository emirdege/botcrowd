# How mobile games in each genre earn

From an open dataset of 8,055 games on the App Store and Google Play, read on November 4, 2026. A game can count in more than one genre.

| Store genre | Games | Shows ads | Sells inside the game | Costs money to download | Median size on iPhone |
|---|---|---|---|---|---|
| Puzzle | 2,115 | 83% | 84% | 11% | 303 MB |
| Casual | 2,298 | 86% | 87% | 8% | 318 MB |
| Simulation | 1,714 | 73% | 83% | 17% | 337 MB |
| Action | 1,286 | 72% | 84% | 17% | 346 MB |
| Board | 840 | 77% | 85% | 19% | 267 MB |
| Role-Playing | 834 | 53% | 82% | 21% | 404 MB |
| Adventure | 802 | 53% | 74% | 28% | 414 MB |
| Strategy | 764 | 47% | 85% | 26% | 372 MB |
| Sports | 586 | 73% | 82% | 24% | 271 MB |
| Card | 734 | 66% | 77% | 25% | 255 MB |
| Word | 563 | 87% | 87% | 22% | 184 MB |
| Racing | 507 | 75% | 88% | 24% | 376 MB |
| Casino | 425 | 70% | 77% | 23% | 234 MB |
| Trivia | 411 | 77% | 83% | 27% | 127 MB |

- **This is not the whole market.** The dataset holds games from the US top charts, other well-rated games of the same studios, and a few curated lists. Small and failed games are mostly missing.
- Ads and purchases come from the labels on Google Play, so they only cover games that were found there. The price is the US App Store price.
- It shows what is common, not what works.

## Finding example games

The full table has names, ratings, downloads, prices and store links for each game. Download it when you need examples of a genre, and filter it instead of reading it whole:

```sh
curl -LO https://raw.githubusercontent.com/phescobbar/mobile-games-data/HEAD/mobile-games.csv
```

## Source

[Boltshorts](https://boltshorts.com/data/) mobile games data, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The table above is our own summary of it.
