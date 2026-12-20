# Aschenfurt zu Fuß

Öffne in Godot 4.8 die Szene `scenes/stadtspaziergang.tscn` und drücke **F6**. Der Spaziergang startet um 16:30 vor „Unterm Schiefen Dach“. Für einen ersten Eindruck geh mit **2** zum Marktbrunnen. Drehe die Kamera mit **Q** oder **R** und wechsle mit **N** in die Nacht. Mit **3** kommst du auf die Brücke. Noch einmal **N** zeigt den Fluss am Morgen.

## Unterwegs

| Taste | Wirkung |
| --- | --- |
| WASD oder Pfeile | Gehen relativ zur Kamera. Umschalt zum Rennen, Strg zum Schleichen |
| 1 · 2 · 3 · 4 | Aschenwinkel · Kornmarkt · Brückenhandel · Schmiedegasse |
| 5 · 6 · 7 · 8 | Lindenhof · Sonnenhang · Ratsberg · Kronfeste |
| M | Stadtplan. Ziffern markieren Ziele, Buchstaben die acht Häuser mit Innenräumen |
| Q / R · Mausrad · Y | Drehen · Zoomen · Blickhöhe wechseln |
| N · J | Licht wechseln · leisen Umgebungston ein- oder ausschalten. Beim Start ist es still. Keine Schritte |
| E | Tür benutzen oder am Treppenansatz den Wehrgang betreten |
| H · Esc · F4 | Hilfe und Pause · zurück · Anzeige aus oder ein |
| P / O | Nur den Spaziergang speichern oder laden |
| V · K · L · T | Riegel innen bedienen · Prüfschlüssel · Last · Zeitmaß |

Ein Ortswechsel führt aus einem Innenraum wieder ins Freie. Der Speicherort `user://aschenfurt/spaziergang` ist von der [Raumprobe](P21-P22.md) getrennt. F5 öffnet weiter den Markttag. Die frühere F6-Szene `scenes/aschenfurt.tscn` bleibt verfügbar.

## Was die Probe zeigt

Die Straßen, Höhen, Bauplätze und Eingänge folgen dem [Stadtplan](K04-Stadtplan.html). Alle acht Viertel bilden eine zusammenhängende Außenwelt mit 63 Blöcken, 252 Gebäuden, vier Brücken und der Kronfeste. Die erste Fassung der Fassaden, Anbauten, Marktstände, Ufer, Laternen und Vegetation entsteht beim Start aus den Plandaten. Die Formen wiederholen sich noch. Bei verdeckter Spielfigur wird das vordere Gebäude bis auf den Sockel ausgeblendet. In engen Gassen und an Toren ist der Wechsel sichtbar.

Die acht Musterhäuser mit 43 Räumen stammen aus P22. Die übrigen Gebäude haben nur Außenansichten. Bis zu 22 sichtbare Statisten laufen auf den Wegen oder stehen an Betrieben. Nachts sind weniger Menschen unterwegs. Sie handeln nicht und haben weder Beziehungen noch gespeicherte Tagesabläufe. Der Spaziergang verwendet vorhandene LOWBORN-Figuren und Umgebungstöne. Die Gestaltung ist eine Vorschau. Die persönliche Beurteilung von Stadtgefühl und Stil steht aus. P23 und die Serienproduktion bleiben offen.

## Prüfung

`python tools/tour_qa.py` lädt eine isolierte Projektkopie. Der Test prüft Straßen in höchstens 22 cm Abstand, 358 Zugangspunkte, die Hindernisse, drei Aufgänge, den R02-Rundgang mit sechs Kontrollorten, Bewegung, Kamerasteuerung, Karte, Ortswechsel, Tageslicht und einen Speicherwechsel mit verriegelter Tür. Der Audiotest prüft Ein- und Ausschalten mit stummer Ausgabe. Die Bilder liegen lokal in `local-backup/qa/rundgang`. Sie ergänzen die [bestehende Bildprüfung](QUALITY.md).
