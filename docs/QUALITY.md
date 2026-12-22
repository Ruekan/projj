# LOWBORN · Qualität

## Stadtleben · P23

- `python tools/validate.py --planning` gleicht den Wochenplan samt Schichten, Ausnahmen und Betten mit den 420 K04-Einträgen ab. Nur bei absichtlicher Änderung der Quelle mit `python tools/p23_export.py --write` neu ableiten und den Unterschied prüfen.
- `--godot` führt P23a und P23b einschließlich Wochenlauf, wechselnder Entfernung, Speicherschäden und 100 Tagen aus. `--visual` ergänzt die Eingabeprobe mit Prozessneustart. Einzelne Bildserie mit `python tools/p23_qa.py` unter `local-backup/qa/stadtleben/`.
- In der P23-Bildprobe prüft `p23_flow.gd` Abstände im Wochenverlauf, Gegenverkehr, Verhalten am Spieler, Innenräume und 12× am Kornmarkt. `p23_streets.gd` vergleicht die Kombinationen der 420 Bewohner und erzeugt Bilder aller acht Viertel unter `stadtleben/strassen/`. Für die Marktwaage und den Brunnen Tag 4 um 17:34 mit Blick nach Süden verwenden. Die Einzelheiten stehen im [P23-Bericht](P23.md).
- `python tools/frei_qa.py` prüft das [freie Spiel P24 bis P38](P24-P38.md) in einer eigenen Projektkopie. Der Lauf prüft das Baubuch, Alltag und Wache, die Stadt mit 10, 40 und 420 Personen, Speichern und die Bilder der acht Viertel. `--headless` lässt die Bildprobe aus. Ergebnisse unter `local-backup/qa/frei`. Die älteren Prüfungen bleiben separat verpflichtend.
- `python tools/frei_last.py` misst den Windows-Release des freien Spiels mit zehn beschleunigten Spielstunden. `--quick` ist eine kurze Vorprobe.
- `python tools/p23_measure.py` misst die isolierte Windows-Releaseversion bei 1080p bis einschließlich zehn Spielstunden im Zeitraffer. Rohdaten liegen unter `local-backup/qa/p23/<Zeitstempel>/run/`. `--quick` ist nur eine kurze Vorprobe. [Ablauf, Grenzen und persönliche Probe](P23.md).

## Ablauf

Python 3.11+, Node und Godot 4.8. Aus der Projektwurzel `python tools/validate.py` mit kombinierbaren Optionen starten. Standard ist --quick. Exit 0 bestanden, 1 Fehler, 2 blockiert oder Aufruffehler. Nicht gewählte Bereiche werden übersprungen. Einzelprotokolle und result.json in local-backup/qa/, letzter Lauf je Bereich. --verbose zeigt Details.

| Option | Umfang |
| --- | --- |
| `python tools/k04_plan.py --check` | Reproduzierbare K04-Planung: IDs, Ortsreferenzen, Betten, lückenlose Tagespläne, Szenarien und Wachposten. Kein Godot-/Laufzeitnachweis. |
| --planning | K04 gegen Neuerzeugung und Dokumente prüfen. [P20](P20.md) prüft historische Formate, Alt-IDs, Maßstab, Haus- und Rollenziele sowie Übernahmesperren. |
| --quick | Struktur und Syntax der zehn Projektanleitungen, Rollendefinitionen, Dateifilter, A00 und Katalogreferenzen |
| --assets | Katalog, PNG-Daten, A01-Sondermaße, A02-Palette und Zellen, A02/A03-Ebenen, A04-Modelle und Varianten gegen Pixelpläne, Abhängigkeiten, Galerie sowie A05 mit Herkunft, Import-IDs, Kanten und Posen |
| --progress | Zusätzlich Stückzahlen pro Kategorie |
| --rules | [P00](P00.md) mit Gebäudedaten und positiven sowie negativen Beispielen unter Godot 4.8 ohne Grafikimport |
| --godot | Einschließlich --rules, frischer Import und A01 bis A05 in temporärer Kopie einschließlich Galerie, Montagegrenzen, Türphasen, Animationszyklen, Audiodekodierung und Schleifen. [P01 und P02](P01-P02.md) prüfen Wege, Wahrnehmung, Besitz und Eingabefolgen in der 2D-Fassung. Der F5-Test prüft zusätzlich Arbeit, Transport, Hintereingang, Diebstahl, Anprobe und Kamera in 2,5D. [P03](P03.md) vergleicht fortgesetzte Läufe, prüft Schreibfehler und defekte Sicherungen und trennt Schreiben und Laden zusätzlich in zwei Godot-Prozesse. [P04](P04.md) prüft Stadtplan, lokale Fußwege, alle Übergänge, Rückwege bei Nacht, Wachwechsel und Speichern während einer Suche. [Welt](P04-Welt.md) prüft die durchgehende Karte mit 58 Fußwegen, 129 paarigen Übergängen, Toren, Treppen, Wehrgang, nächtlicher Runde und überführten Spielständen. [P20](P20.md) lädt Version 1–4, läuft an 258 Seiten über die Schwelle und prüft Fortsetzung, beide Torebenen, alle Barrenfälle sowie die Bytegrenze. [K02](K02.md) prüft Kamera, Darstellung, Lichtwechsel, Sicht am Brunnen, Interaktion beim Stilwechsel, Gelenke, Barren und Anprobe. |
| --visual | Einschließlich --godot, A01/A02-Referenzabgleich, A03-Helligkeit, Sichtbarkeit, A04-Galerie mit neun Rendervergleichen und Kontaktbögen sowie [A05-Übersicht](A05.md) als eigenständige HTML-Datei. Zehn P02-Aufnahmen und 36 K02-Aufnahmen mit Sichtprüfung, Bildzeiten, fünf Bewegungszyklen und lokaler Vergleichsgalerie LOWBORN_K02.html. F5 ergänzt die Sichtvergleiche am Markt und an der Schmiede und 16 Aufnahmen in LOWBORN_Markttag.html. Acht weitere Aufnahmen P03-*.png dokumentieren Speichern, Fortsetzen und Rückgriff auf die Sicherung. P04.png zeigt 18 Aufnahmen. Beide Rathauswege werden mit Tastatureingaben gespielt. Für alle 258 Tür- und Treppenpunkte wird die Figur im Bild mit und ohne sichtbares Modell verglichen. 16 frühere Straßenwechsel mit je zwei Enden entfallen seit P04.2. Welt.png ergänzt zwölf Aufnahmen von Toren, Wald, Höfen, Mauer und Stadt mit einem durchgängigen Tastaturlauf vom Brunnen durch beide Tore und einer getrennten Treppenprobe. |
| --mcp | Isolierter Projektclient mit lokaler lowborn/.mcp.json |
| --selftest | Kontrollierte Fehler und Git-Hooks ohne externes Ziel einschließlich fehlerhafter vorgemerkter Gebäudedaten. Prüft auch fehlende, falsch benannte oder leere Anleitungen aller zehn Bereiche. Benötigt Godot 4.8. |
| --changed | Arbeitsbaum, Index und neue Dateien, passende Bereiche vereinigt |
| --all | Alle implementierten Bereiche einmal |

Godot-Pfad über GODOT_BIN oder --godot-bin. Der normale Import prüft das Spiel ohne aktive MCP-Verbindung. Der separate MCP-Test aktiviert das Add-on in einer Wegwerfkopie. Persönliche Saves und Referenzen bleiben unangetastet. Bildabweichungen zuerst mit demselben Backend reproduzieren. Erstbild, erster Fehler und Kontaktbogen ansehen. Abweichung erklären, beheben und betroffenen Lauf wiederholen. Neue Referenz nur nach begründeter Entscheidung separat speichern. Interaktionen und Spielregeln erfordern zusätzlich echte Eingaben und Zustandsvergleiche.

## Produktion

assets/catalog.json definiert den Bedarf. assets/production.json ist eine dünne Zuordnung von ID zu Ist-Daten. Kein Eintrag bedeutet geplant. Varianten heißen Ausgangs-ID~1 bis ~N gemäß variantsPerSource und hängen automatisch von ihrem Ursprung ab. Typ, Herkunft, Default-Lizenz und Gruppenabhängigkeiten werden geerbt. Die IDs der Studien bleiben getrennt. Für zeilenweise OpenPixel-Animationen den Bogen horizontal pro Frame exportieren. Mehrzeilige handgezeichnete Bögen sind ein einzelner OpenPixel-Frame. Nichts aus A01 bis A03 automatisch übernehmen.

Pro Eintrag status (geplant, in_arbeit, erstellt), bei Fertigstellung export und für eigene Bildmotive source (.openpixel), size [Breite,Höhe] des PNG-Bogens, optional alpha (mindestens ein klarer Pixel), palette (Hex-Liste), depends (IDs), origin und license. technical und visual sind unabhängige Prüfnachweise als boolesche Werte. accepted erfordert beide und explizite Abnahme ohne offene issues (Liste). Bei Änderung Nachweise zurücksetzen. Fehlend umfasst alles noch nicht Erstellte. Qualitätsmerkmale sind überlappend.

Optional animation mit cell [Breite,Höhe], anchor [x,y], counts (belegte Zellen je Zeile), ms pro Bild. Abweichungen gezielt über footTolerance, edgeAllowed oder repeatAllowed als Liste von [Zeile,Spalte] ab Null begründen. Transparenz, Palette und Kontur im Kontext überprüfen. OpenPixel Snapshot vor der Änderung sichern, Varianten als atomare Batch-Operation mit festen Parametern erzeugen, compare_snapshot und analyze_model verwenden. Eingriff auf das vereinbarte Motiv begrenzen. Modell mit review_model und mehrere Entwürfe mit review_set vergleichen, PNG und Spritesheet exportieren. Bei Schieferlicht Quelle und Export pixelgenau prüfen.

## Git und Desktop

Änderungen unter lowborn/rules/ und am Test lowborn/tests/p00.gd aktivieren beim Commit zusätzlich --rules auf dem vorgemerkten Stand. Bei --changed und vor dem Push kommt die vollständige Godot-Prüfung hinzu. Bei Problemen mit der Installation GODOT_BIN auf die ausführbare Datei setzen. Der GUT-Vergleich ist separat und bleibt außerhalb von --all.

Im normalen beschreibbaren Checkout einmal `git config --local core.hooksPath .githooks` nach Prüfung vorhandener lokaler Hooks. Git-Hooks arbeiten mit dem vorgemerkten Baum bzw. der übertragenen Revision. pre-commit prüft schnell einschließlich Dateifilter und Katalog. pre-push prüft Änderungen gegenüber dem Remote-Stand, bei neuer Referenz vollständig. Bei fehlendem Vergleichsobjekt zuerst fetch. Keine globalen Hooks. pre-push nutzt den letzten erfolgreich geprüften Commit höchstens acht Stunden erneut, solange die geforderten Bereiche abgedeckt sind und sich die lokale Prüfkonfiguration nicht geändert hat. Bei Toolwechsel neu prüfen. Ein Pattern-Filter ersetzt keine Diff- und Lizenzprüfung.

Die zehn projektbezogenen Anleitungen und ihre [Einsatzgebiete](K04-Pruefung.md) liegen als Vorlagen unter tools/codex/skills und sind über AGENTS.md erreichbar. Standardorte laut [Skills](https://developers.openai.com/codex/skills/) und [Subagents](https://developers.openai.com/codex/subagents/) sind .agents/skills und .codex/agents. Benutzerrechte werden vererbt. Lesender Auftrag ist eine Arbeitsanweisung. In geschützten Arbeitsbereichen keine Rechte verändern. Bei ausbleibender Erkennung in einem regulären Checkout Client neu öffnen und Verfügbarkeit erneut prüfen.

[Codex Hooks](https://developers.openai.com/codex/hooks/) kennt SessionStart, PostToolUse, Stop und SubagentStop sowie .codex/hooks.json oder [hooks] in .codex/config.toml. Lokale Projekthooks benötigen Projektvertrauen und Freigabe der genauen Definition. Kein zusätzlicher Lifecycle-Hook ohne nachgewiesenen Desktop-Support und Nutzen. Stattdessen Einstieg über STATE, betroffene Bereiche über --changed, Abschluss über Tests und Review. Keine automatischen Modellaufrufe.

## Diebesfassung

Die [Sollfälle T01 bis T16](K03-Pruefung.md) folgen der [Paketzuordnung](K04-Roadmap.md). Persönliche Probe nach P37 und erneut bei M40.

## Spätere Testbereiche

Der [isolierte GUT-Vergleich](P00.md) ist abgeschlossen. Höchstens ein zusätzliches Framework bei belegtem Nutzen. Spätere Szenarien nutzen GDScript mit denselben produktiven Regeln für Unit-, Integrations-, Savegame-, NPC- und Langzeittests. Python startet Läufe und aggregiert Ergebnisse. Vergleichsdatensatz je Lauf mit Revision, Regelversion, Profil, Startzustand, Seed, Dauer, Tagesdaten und erstem Fehler. Bei Save-Tests Zustand nach Laden und identischer Eingabefolge vergleichen.

Wirtschaft über 7/30/100/365 Spieltage, mehrere feste Seeds je Profil. Tagelöhner, Karriere, Handel, Diebstahl, Mischweg, Sparer, Verschwender, Exploit-Suche, passiver Spieler und vollständige Armut. Messe Tage bis Unterkunft und Hauskauf, Nettoeinkommen, Vermögen, Lebenshaltungskosten, Verfügbarkeit, Preise, Karriere, illegale Gewinne, Verhaftungen und Softlocks. Nicht erreichte Meilensteine separat zählen. Buchungsfehler und Vervielfältigung sind Fehler, Zielwerte für Balancing getrennt bewerten. Keine zweite Wirtschaftssimulation.

## K04 prüfen

- `python tools/validate.py --planning --selftest` liest den abgelegten Datensatz und vergleicht ihn mit einer Neuberechnung. Manipulierte Wege, Belegung, Wachen, Querverweise und Anleitungstexte müssen auffallen. Vor Commit Planung am Index, beim Push am Commit prüfen.
- Nur zur bewussten Neuerzeugung `python tools/k04_plan.py --write`. Bei geänderter Geometrie anschließend `python tools/k04_render.py "C:/Program Files/Google/Chrome/Application/chrome.exe"`. Das rendert ausschließlich K04-Druckbilder samt Prüfsummen und die lokale Startansicht. Die Browserprobe nutzt ein temporäres Profil. Gesamtbild, Burg und Start selbst ansehen, dann erneut --planning ausführen. Alte Referenzen bleiben unverändert.
- Ab P20 die [Messvorschrift](K04-Technik.md) mit Maschine, Rohzeiten und Spitzen anwenden. Ab P23 1×, 12×, Schlaf und Laden fachlich vergleichen. Vor M40 alle [Gegenläufe](K04-Spiel.md) produktiv und persönlich nachweisen. Getrennt angeben, welche Stufe aussteht.

## P20 nachstellen

- `python tools/validate.py --changed` vor dem Commit. Gezielt `python tools/validate.py --planning --godot --selftest` auch bei sauberem Baum. Die Regression liest die abgelegten [Muster](../data/p20/history.json). Die Git-Historie und die Release-Vorlage werden dafür nicht benötigt.
- Optional `python tools/p20_history.py` in einem Checkout mit den drei Quellrevisionen. Das Skript rekonstruiert Muster mit den alten Schreibern in isolierten Projekten. `python tools/p20_inventory.py --replay --views` vergleicht den Abzug, wiederholt T15 und legt neun Bilder in `local-backup/qa/p20/scenes/` ab. Neue Abzüge getrennt in der QA-Ablage prüfen. Die Werkzeuge überschreiben keine Referenz unter data/.
- Windows x64, Godot 4.8 stable. Die Skripte suchen das Godot-Programm auf dem Desktop oder akzeptieren `--godot PFAD`. Für die separate Leistungsmessung die [offiziellen Exportvorlagen](https://godotengine.org/download/archive/4.8-stable/) als `local-backup/qa/p20/Godot_v4.8-stable_export_templates.tpz` lokal bereithalten. Der Prüfer vergleicht die SHA-256-Summe vor dem Entpacken. Keine Installation oder Weitergabe.
- Andere Prüfläufe beenden. Rechnerzustand, Neustart, Cache und Treiber gemäß [Messprotokoll](P20.md) getrennt erfassen. `python tools/p20_measure.py` erstellt eine temporäre Kopie und einen Release-Export für fünf Startprozesse. Etwa 33 Minuten einplanen. `python tools/p20_measure.py --resume` misst ergänzend drei Fortsetzungen. Ein kurzer Funktionstest mit `--smoke 15` zählt nie als Messserie. Nur der Hauptlauf liefert T01.
- `python tools/p20_report.py JJJJMMTT-HHMMSS` verwendet den ausgegebenen Zeitstempel des Hauptlaufs und schreibt nur in dessen Verzeichnis. `--verify` vergleicht die Originalserie mit dem [festgehaltenen Ergebnis](../data/p20/baseline.json). Neue Zahlen separat vergleichen. Dieselbe Strecke, Geräteangaben und isolierte Ablage verwenden. Eine abweichende Route braucht einen eigenen Vergleich.
- Keine parallele Godot-Instanz. Die Langmessung ist absichtlich vom Commit-Hook getrennt. Belege und Grenzen der persönlichen F5/F6-Probe in [P20](P20.md) vermerken.

## Aschenfurt nachstellen

- Der [Stadtspaziergang](Stadtspaziergang.md) läuft in der Bildprüfung nach der bisherigen Stadtprobe. Einzeln startet ihn `python tools/tour_qa.py` mit Godot 4.8 vom Desktop. Import und Speichern erfolgen in einer temporären Kopie. Bilder und Protokoll landen in `local-backup/qa/rundgang`. Die acht Zielansichten, die Lesbarkeit der Karte, die Sicht am Tor und den Markt bei Nacht anhand der Bilder beurteilen. Die Tonprüfung verwendet den stummen Ausgabetreiber und prüft den Wiedergabezustand.

- `python tools/p21_export.py` vergleicht den veröffentlichten Plan mit der Godot-Ressource. `python tools/p21_timing.py` vergleicht die Wegzeiten mit drei und vier Sekunden je Minute. Beides läuft unter `--planning`.
- `python tools/validate.py --planning --godot --visual` prüft auch die Altstrecke, P20 und R01 bis R03. Die P22-Speicherprobe arbeitet in einem eigenen temporären Verzeichnis. Einzeln erzeugt `python tools/city_qa.py` die Szenenbilder in local-backup/qa/aschenfurt. Ein zweiter Godot-Prozess lädt dort den Südtorstand aus dem temporären Prüfverzeichnis. Nach Änderungen Start, Karte, Tore, Treppe, alle Musterhäuser, Keller, Galerie, Empore und Wiedereinstieg ansehen.
- Für Win64 mit der geprüften lokalen P20-Exportvorlage erst `python tools/p21_measure.py --smoke 14`, anschließend `python tools/p21_measure.py`. Fünf neue Release-Prozesse seriell auf demselben Gerät. Rechnerneustart und Cachezustand gesondert dokumentieren. Der erste Lauf nach Programmstart allein gilt nicht als Kaltstart des Rechners. Originalserie mit `python tools/p21_report.py 20261219-141954 --verify` auf dem Messrechner nachrechnen. Für einen neuen Zeitstempel ohne `--verify` auswerten, Referenz niemals automatisch ersetzen.
- `python tools/p21_measure.py --warm` prüft gesondert den Speicher über sechs vollständige Umläufe in einer Szene bei festem Simulationsschritt. Diese beschleunigte Probe liefert keine Bildzeiten für die Abnahme. [Prüfbericht und persönliche Wegeprobe](P21-P22.md).
