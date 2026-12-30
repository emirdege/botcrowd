"""Builds library/games.tsv and library/phone_games.tsv again from newer data. Only needed to refresh the tables.

python3 library/make_games_table.py games.csv mobile-games.csv
  games.csv         from https://huggingface.co/datasets/FronkonGames/steam-games-dataset (MIT)
  mobile-games.csv  from https://github.com/phescobbar/mobile-games-data (Boltshorts, CC BY 4.0)
"""
import collections
import csv
import pathlib
import re
import sys

ADULT = {"Hentai", "NSFW", "Sexual Content", "Nudity", "Mature"}
NOT_GAMES = {"Utilities", "Software", "Design & Illustration", "Animation & Modeling", "Video Production",
             "Audio Production", "Photo Editing", "Web Publishing", "Game Development", "Software Training", "Education"}
SAYS_LITTLE = {"Singleplayer", "Great Soundtrack", "Moddable", "Steam Machine", "Controller", "Masterpiece", "Epic", "Foreign", "TrackIR"}
MIN_REVIEWS = 300
MIN_PHONE_RATINGS = 1000


def plain(name):
    return re.sub(r"[^a-z0-9]", "", re.sub(r"[™®©]", "", name).lower())


def main(steam, phones):
    csv.field_size_limit(10**9)
    on_phones, phone_rows = set(), []
    for g in csv.DictReader(open(phones, encoding="utf-8")):
        if int(g["ios_ratings"] or 0) >= MIN_PHONE_RATINGS:
            phone_rows.append([re.sub(r"\s+", " ", g["name"]).strip(), g["released"][:4], int(g["ios_ratings"]), g["ios_rating"][:3],
                               g["price_ios"], g["android_ads"], g["android_iap"], g["genres"].replace("; ", ";")])
        on_phones.add(plain(g["name"]))
        short = plain(re.split(r"[:\-–(]", g["name"])[0])   # "Name: what it is" also counts as "Name"
        if len(short) > 7:
            on_phones.add(short)
    rows, count = [], collections.Counter()
    for g in csv.DictReader(open(steam, encoding="utf-8-sig", newline="")):
        good, bad = int(g["Positive"] or 0), int(g["Negative"] or 0)
        tags = [t.strip() for t in g["Tags"].split(",") if t.strip()]
        if good + bad < MIN_REVIEWS or not tags or {"Hentai", "NSFW"} & set(tags) or "Sexual Content" in tags[:8]:
            continue
        if tags[0] in NOT_GAMES or "Utilities" in tags[:3]:
            continue
        tags = [t for t in tags if t not in ADULT | SAYS_LITTLE][:15]
        if len(tags) < 4:
            continue
        name = re.sub(r"[™®©]", "", re.sub(r"\s+", " ", g["Name"])).strip()
        rows.append([name, g["Release date"][-4:], good + bad, round(100 * good / (good + bad)), int(plain(name) in on_phones), tags])
        count.update(tags)
    rows.sort(key=lambda r: -r[2])
    with open(pathlib.Path(__file__).with_name("games.tsv"), "w", newline="", encoding="utf-8") as f:
        out = csv.writer(f, delimiter="\t", lineterminator="\n")
        out.writerow(["name", "year", "reviews", "positive", "phone", "tags"])
        for r in rows:
            out.writerow(r[:5] + [";".join(t for t in r[5] if count[t] >= 15)])
    phone_rows.sort(key=lambda r: -r[2])
    with open(pathlib.Path(__file__).with_name("phone_games.tsv"), "w", newline="", encoding="utf-8") as f:
        out = csv.writer(f, delimiter="\t", lineterminator="\n")
        out.writerow(["name", "year", "ratings", "stars", "price", "ads", "purchases", "genres"])
        out.writerows(phone_rows)
    print(len(rows), "PC games,", len(phone_rows), "phone games")


if __name__ == "__main__":
    main(*sys.argv[1:])
