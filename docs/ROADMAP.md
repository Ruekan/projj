# Reihenfolge und Abnahme
A00 bis A05, Q00, K01, P00 bis P04.3 und K02 bis einschließlich K02.6 freigegeben. Schieferlicht verbindet Architektur aus A mit Licht aus C. Der begehbare Test ist in [A03.md](A03.md) dokumentiert. Die [A04-Serie](A04.md) hat die [Gesamtprüfung A05](A05.md) bestanden. Persönliche Grafikabnahme und K01-Wegeprobe offen.
- A00 IDs, Bedarf, Abhängigkeiten, Zählung und Methoden validieren. A01 acht Motive prüfen, Export und Editorimport belegen, Animation bewerten. Freigabe einholen.
- A02 Stilbilder bei gleichem Maßstab vergleichen, Auswahl fixieren. A03 erst dann Tag/Nacht, Innenraum, Markt, drei NPCs, Kamera, Y-Sort, Kollision und Zugang prüfen. Freigabe vor A04.
- A04 Katalog nach Priorität abarbeiten, Varianten automatisch testen und in Godot prüfen. A05 Vollständigkeit, Lizenzen, Übergänge, Bewegung, Import und Gesamtübersicht abnehmen.
- Q00 Qualitätssicherung und Versionsverwaltung gemäß docs/Q00.md. Keine Gameplay-Freigabe.
- [K01 · Sandbox und Gebäude](K01.md) ist als Konzept abgeschlossen. Die [25 Häuser](K01-Stadt.md), zwei Grundrisse, vier Beispielwege und der [Grafikbedarf](ART_DIRECTION.md) sind geplant. Die Papierprobe ersetzt keinen Laufzeittest. Persönliche Grafikabnahme und P00 bleiben getrennte Entscheidungen.

## Vorgeschlagene Umsetzung nach K01

| Phase | Ergebnis und Prüfkriterium |
| --- | --- |
| [P00](P00.md) | Umgesetzt und geprüft. Git- und Headless-Prüfungen erweitert, GUT unter Godot 4.8 isoliert bewertet. Der Spielregel-Datenvalidator erkennt doppelte IDs, fehlende Ziele, unpaarige Übergänge, unzulässige Rechte und Räume ohne vorgesehenen Rückweg. |
| [P01](P01-P02.md) | Umgesetzt und technisch geprüft. Bewegung, Kamera, Markt und Liefergasse, alle sechs Übergänge in beide Richtungen, Fußpunkt, Sichtschutz, Riegel, Last und Gegenverkehr. Die Wegeprüfung deckt alle Interaktionspunkte ab. |
| [P02](P01-P02.md) | Spieltag mit Arbeit, Kauf, Essen, Trinken und Schlaf umgesetzt und getestet. Kauf, Transport und Diebstahl desselben Barrens, Schichtwechsel, Sicht, Lärm und Rückgabe geprüft. K01-Wegeprobe automatisiert durchlaufen, persönliche Probe offen. |
| [K02](K02.md) | Drei spielbare 2,5D-Stile für Markt und Schmiede geprüft. Ansicht, Bildzeiten und Aufwand verglichen. Zusammenführung in K02.3. |
| [K02.1](K02.md) | In der F6-Probe umgesetzt und geprüft. Spieler und Schmied teilen das 3D-Modell. Stand, Gehen, Rennen, Schleichen und Tragen mit Gelenken und Last geprüft. |
| [K02.2](K02.md) | Anprobe mit fünf Vorlagen und zehn Merkmalen umgesetzt und geprüft. Freie Kombinationen sind rein optisch. Die positive Rückmeldung zur Figur ist in K02.3 berücksichtigt. |
| [K02.3](K02.md) | D · Schiefer & Glut als Standard für F6 umgesetzt und geprüft. Vergleich am Markt bei Tag, Abend und Nacht sowie in Werkstatt und Gasse. Positive Rückmeldung zur Stilrichtung. |
| [K02.4](K02.md) | F5 startet den 2,5D-Markttag mit eigener Anzeige, Kamerasteuerung und Anprobe. 2D und Stilprobe über F6 erhalten. |
| [K02.5](K02.md) | Markt, Gasse und vier Bereiche der Schmiede in D ausgestattet. Spielbare Figur, Schmied und Handlungen an P02 angebunden. |
| [K02.6](K02.md) | Geometrie reduziert, Aufbau und Bildabstände gemessen. Eingaben, 151 Sichtvergleiche und 16 Aufnahmen der Hauptszene geprüft. Persönliche Wegeprobe offen. |
| [P03](P03.md) | Speichern, Sicherung und Diagnose umgesetzt. Zeit, Bestände, Schlüssel, Rechte und Reaktionen vor und nach Türwechsel, Schichtende und Beobachtung mit durchgehendem Lauf verglichen. Getrennte Neustartprozesse und defekte Dateien geprüft. |
| [P04](P04.md) | Rathaus zuerst mit zwei Wegen, Wachwechsel, Sichtschutz und Treppen geprüft. Alle 25 Häuser angeschlossen. Ursprünglich 145 Übergänge in beiden Richtungen geprüft, nächtlicher Rückweg getestet. Persönliche Beurteilung zu Auffindbarkeit und Rückmeldungen offen. |
| [P04.1](P04-Welt.md) | Zusammenhängende Stadt um den bisherigen Markt mit Hinterwegen und zwei Toren geplant. |
| [P04.2](P04-Welt.md) | Gemeinsame Außenebene und Wehrgang umgesetzt. Alle 50 Interaktionspunkte vom Brunnen erreichbar, 129 verbleibende Übergänge in beide Richtungen getestet. |
| [P04.3](P04-Welt.md) | Wegweiser, Pflaster, Felder, Wald und Übergänge ins Umland umgesetzt. Beide Tore zu Fuß und Rundweg nachts geprüft. Persönliche Wegeprobe offen. |
| P04.4 | Offen. Bildzeiten und Speicher bei längeren Läufen, Kollisionen an Engstellen, Kamera aus allen Richtungen und freie Wege bei Tag und Nacht prüfen. |
| P05 | 40 namentlich zugeordnete NPCs mit Schlafplatz, Beziehungen und Tagesplan. Wege für Arbeit, Lieferung, Besuch, Pause und Heimkehr samt blockierter Tür und Zeitsprung testen. |
| P06 | Vier Erwerbswege und zwei Gesellenlaufbahnen. Leihschlüssel, Teilmengen, Schichtabbruch und Rückgabe ohne doppelte Auszahlung prüfen. |
| P07 | 100 Tage ohne Spieler. Versorgung und Preise bleiben stabil. Keine Duplizierung oder garantierten Wiederverkaufsgewinne. Fehlbestände durch Diebstahl und regulären Nachschub mitprüfen. |
| P08 | Eigentum und Wahrnehmung auf alle betroffenen Räume und NPCs ausweiten. Identifikation, Bericht, Hehler, Geldstrafe und endliche Haft vollständig verbinden. Ohne Besitz zur nächsten bezahlten Schicht zurückfinden. |
| P09 | Miete, Eigenheim, Möbel, Bürgerrecht und Ruf. Zutritt zu Gemeinschaftsflächen und fremden Fächern getrennt prüfen. |
| P10 | Deutsche UI, Dialog, Audio, Karte und Einstieg ohne Questführung. Unerlaubte Handlungen, Geräusche und Entdeckung müssen verständlich sein. |
| P11 | Windows-Export, Performance, Save-Stabilität, Zeitsprünge, Aufstieg zum Gesellen mit Haus, Kriminalität, gemischter Weg und Neustart aus Armut. Spielspaß persönlich abnehmen. |
