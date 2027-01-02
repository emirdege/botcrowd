# Botcrowd

[English](../../README.md) · [Türkçe](README.tr.md) · **Deutsch** · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [हिन्दी](README.hi.md)

**Simulierte Spieler für dein Godot-Spiel und Befehle, die reparieren, was sie finden.** Bots spielen in Minuten Hunderte Runden und sagen dir, wo und warum sie verloren haben. Den Rest macht Claude: von der Idee zur ersten spielbaren Fassung, Schwierigkeit, Aussehen, Handy-Bildschirme, Spielstände und Stores.

Das hier ist die kurze Fassung. Bilder, alle Optionen und die Grenzen stehen auf der [englischen Seite](../../README.md).

<img src="../demo.gif" width="700" alt="">

## Installieren

Du brauchst [Godot](https://godotengine.org/download) 4.5 oder neuer und [Claude Code](https://claude.com/claude-code). Starte Claude im Ordner deines Spiels so:

```sh
git clone https://github.com/emirdege/botcrowd
claude --plugin-dir /path/to/botcrowd
```

Für ein neues Spiel reicht ein leerer Ordner. Schreib dann in deinen eigenen Worten. Claude wählt den Befehl, oder du tippst ihn.

## Die Befehle

| Befehl | Du sagst | Du bekommst |
|---|---|---|
| `/botcrowd:start` | „Ich möchte ein Strategiespiel machen“ „Wo fange ich an?“ | Ein paar Fragen zu Genre, Thema und dem, was du schon hast, einen Plan für Bildschirme und Einnahmen und eine erste Fassung, die Bots gespielt haben |
| `/botcrowd:test` | „Ist es zu schwer?“ „Manchmal stürzt es ab“ „Es ruckelt“ | Was simulierte Spieler erlebt haben, Abstürze, kaputte Spielstände und was jedes Skript kostet |
| `/botcrowd:ui` | „Auf meinem Handy sieht es falsch aus“ | Jeder Bildschirm in fünf Größen, gemessen, repariert und noch einmal gemessen |
| `/botcrowd:look` | „Es läuft, sieht aber langweilig aus“ | Ein fertiges neues Aussehen in deinem Spiel und Tasten zum Vergleichen beim Spielen |
| `/botcrowd:mobile` | „Speichere den Fortschritt“ „Was fehlt noch?“ | Speichern, Touch, Pause bei Anrufen, Ton, Einstellungen, Übersetzungen, Plätze für Werbung |
| `/botcrowd:design` | „Ich habe eine Idee für ein Spiel übers Nachtangeln“ | Ähnliche Spiele und ihre Lösungen, ein Konzept und ein spielbarer Versuch |
| `/botcrowd:brief` | „Schreib mir einen Blender-Prompt für die Heldin“ | Briefings mit Maßen für Figuren, Animationen, Karten, Bildschirme und Töne und eine Prüfung dessen, was zurückkommt |
| `/botcrowd:release` | „Kann ich es bei Google Play anbieten?“ | Deine Einstellungen im Vergleich mit den Regeln der Stores und eine Fassung zum Ausprobieren |

## Ohne Claude ausprobieren

```sh
cd botcrowd
godot --headless --path . --import
godot --headless --path . --script res://addons/botcrowd/run.gd
```

Du kennst den Fachbegriff nicht? Such mit deinen Worten. Die Liste gibt es auf Englisch, Türkisch, Deutsch, Spanisch, Portugiesisch und Hindi.

```sh
godot --headless --path . --script res://addons/botcrowd/terms.gd -- lang=de find="der Boss soll mächtig wirken"
```

## Gut zu wissen

- Die simulierten Spieler sind Schätzungen. Sie vergleichen Level miteinander, sagen aber nicht, wie viele echte Menschen bleiben, und können Spaß nicht messen. Hast du Zahlen echter Spieler für jedes Level, vergleicht `calibrate.gd` beide. Für ein auffälliges Level probiert `try.gd` andere Werte aus und zeigt, welcher hilft, ohne dein Spiel zu ändern.
- Um dein eigenes Spiel anzuschließen, gibt es in `addons/botcrowd/templates` drei Vorlagen: Match-3, Plattformspiel und Idle. `check_adapter.gd` sagt vor dem ersten Lauf, was an der Verbindung falsch ist, und `idle.gd` spielt 30 Tage eines Idle-Spiels. Es geht auch in Godot selbst: Schalte in den Projekteinstellungen unter Plugins "Botcrowd" ein, dann erscheint unten ein Feld mit Knöpfen.
- `goals.gd` prüft die Wirtschaft eines Spiels mit Spielern, die Verschiedenes wollen: Geld aus dem Nichts, doppelt vergebene Belohnungen, übersprungene Level, zu viel oder zu wenig Geld, Bezahlschranken und nutzlose Produkte.
- `story.gd` geht alle Wege einer verzweigten Geschichte: unerreichbare Szenen, Sackgassen und Entscheidungen, die nichts ändern.
- Ein Computer ist kein Handy. Probiere das Spiel vor der Veröffentlichung auf einem echten Gerät aus.
- Die Werkzeuge schreiben auf Englisch, Claude spricht deine Sprache.
- Diese Übersetzung stammt von Claude. Wenn ein Satz falsch klingt, hilft uns deine Korrektur.

[Mitmachen](../../CONTRIBUTING.md) · [Lizenz](../../LICENSE)
