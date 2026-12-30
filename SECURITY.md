# Security

## Report a problem in private

Please do not open a public issue for a security problem. Use [this private form](https://github.com/emirdege/botcrowd/security/advisories/new) instead. Only the maintainers and you can read it, and we answer you there.

Tell us:

- what somebody could do with the problem
- the steps that show it, on the example game if possible
- your Godot version, your system and the botcrowd commit

Leave out private parts of your own game. Once a fix is out we publish what happened, with your name if you want it.

## Which version gets fixes

Only the newest state of the `main` branch.

## What counts

botcrowd runs on your own computer. It starts Godot, runs the code of the game you point it at, and writes its results into that project. So these matter most:

- a game, a file name or a card that makes botcrowd run commands or write files outside the project
- a bot run that reaches a real store, ad network or analytics service because of botcrowd
- text in this repository that makes an AI assistant do something its user did not ask for

Running a game you do not trust is not made safe by botcrowd. Its code runs with your rights, as it does when you open it in Godot.

Problems in Godot itself belong to [the Godot project](https://github.com/godotengine/.github/blob/master/SECURITY.md).
