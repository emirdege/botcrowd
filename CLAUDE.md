# botcrowd: notes for Claude

A Claude Code plugin for people who make Godot games: eight commands (`skills/`), tools in GDScript (`addons/botcrowd/`), ready parts for a game (`parts/`) and a library (`library/`). Godot 4.5 is the oldest version we promise.

To work on it and use it at the same time, start Claude Code in this folder with `claude --plugin-dir .`

## Where things are

| Folder | What it holds | Read first |
|---|---|---|
| `skills/*/SKILL.md` | What Claude does for `/botcrowd:start`, `design`, `brief`, `ui`, `look`, `mobile`, `test`, `release` | the one you change |
| `addons/botcrowd/` | Simulated players, checks, plans, search for terms and games | the comment at the top of each file |
| `parts/` | Saving, safe area, interruptions, pretend store, and `shell.gd`: everything around the round, built from `journey.json` | [library/mobile.md](library/mobile.md) |
| `library/` | Design cards, genres, terms, briefs, the plan of a game | [library/README.md](library/README.md) |
| `example/`, `showcase/` | Small games for the checks. The mistakes in them are there on purpose: do not repair them | [showcase/README.md](showcase/README.md) |
| `docs/` | Pictures and the README in other languages | |

## Checks

The commands are in [CONTRIBUTING.md](CONTRIBUTING.md). While you work, run only the check of the part you changed. Before a pull request run all of them, best with 4.5 and 4.7. Things that already cost time:

- Import first (`--import`). Godot now and then crashes while it imports, and the game then says "Could not resolve class". Import again before you look for a bug. In scripts use `Alone.import()`, which tries three times.
- On Windows use the `_console.exe` of Godot, otherwise nothing is printed.
- macOS never draws a window nobody sees, so waiting for `frame_post_draw` hangs there. Use `Alone.drawn()`.
- Do not run two copies of `library/briefs/check.gd` at once: they share one `user://` folder.
- GitHub runs a new `library/<name>/check.gd` by itself. Any other new check needs its own step in `.github/workflows/checks.yml`.

## Rules

- Follow the rules of thumb in [CONTRIBUTING.md](CONTRIBUTING.md): no AI calls and no network while bots play, nothing about one particular game in `addons/botcrowd` (except the small games in `templates/`).
- This repository is public. No private email, no keys, no code from or findings about somebody's own game. Show a problem in one of our showcase games instead.
- One branch and one pull request for each piece of work. Merge only when the owner says so.
- When a command is added or changed, also change the README, its translations in `docs/readme/`, and both files in `.claude-plugin/`.
- `library/terms.json` is a copy of the word list of a website that is not public yet. Correct words there first, otherwise the next copy overwrites them.
- A card in `library/` needs sources that were really opened: see [what a card must have](library/README.md#what-a-card-must-have).

## What the trials taught

Skills are compared with plain Claude: the same request, once with and once without botcrowd, judged by others who do not know which is which.

- The results are mixed, and the README says so. Never write that botcrowd is better than plain Claude in general.
- A complete game beats a better plan. A version that only planned screens and saving lost every time.
- The hands must do what the person named. A repair game whose repairs were a pipe puzzle lost.
- Plain Claude often looks prettier at first sight. The first picture decides much.
- Rewording a first reply changes nothing that can be measured. Put the effort into things plain Claude does not do: play the game, simulate, measure, compare.
- When you change a skill, try it on a request it has never seen. A repeat of the same request proves little.
