# Reihenfolge und Abnahme

**Jetzt spielbar** ist [P38 mit den nachgebesserten Spielhilfen](P24-P38.md). **Ab P39 gilt der [Konzeptentwurf für das vollständige Diebes-RPG](RPG-Roadmap.md)**. Die Umsetzung ist offen. Der einzige geplante persönliche Spieltest liegt nach dem fertigen Windows-Kandidaten in P50c.

[Spielregeln](RPG-Spiel.md) · [Prüfplan](RPG-Pruefung.md) · [Abnahmekarte](RPG-Spieltest.md) · [Arbeitsstand](STATE.md)

## Bisheriger Weg

A00 bis A05, Q00, K01, P00 bis P04.3, K02 bis einschließlich K02.6 und das Konzeptpaket K03 freigegeben. Schieferlicht verbindet Architektur aus A mit Licht aus C. Der begehbare Test ist in [A03.md](A03.md) dokumentiert. Die [A04-Serie](A04.md) hat die [Gesamtprüfung A05](A05.md) bestanden. Persönliche Grafikabnahme und K01-Wegeprobe offen.
- A00 IDs, Bedarf, Abhängigkeiten, Zählung und Methoden validieren. A01 acht Motive prüfen, Export und Editorimport belegen, Animation bewerten. Freigabe einholen.
- A02 Stilbilder bei gleichem Maßstab vergleichen, Auswahl fixieren. A03 erst dann Tag/Nacht, Innenraum, Markt, drei NPCs, Kamera, Y-Sort, Kollision und Zugang prüfen. Freigabe vor A04.
- A04 Katalog nach Priorität abarbeiten, Varianten automatisch testen und in Godot prüfen. A05 Vollständigkeit, Lizenzen, Übergänge, Bewegung, Import und Gesamtübersicht abnehmen.
- Q00 Qualitätssicherung und Versionsverwaltung gemäß docs/Q00.md. Keine Gameplay-Freigabe.
- [K01 · Sandbox und Gebäude](K01.md) ist als Konzept abgeschlossen. Die [25 Häuser](K01-Stadt.md), zwei Grundrisse, vier Beispielwege und der [Grafikbedarf](ART_DIRECTION.md) sind geplant. Die Papierprobe ersetzt keinen Laufzeittest. Persönliche Grafikabnahme und P00 bleiben getrennte Entscheidungen.

## Bisheriger Stand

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
| [K03.1 bis K03.11](K03.md) | Ein freigegebenes Konzeptpaket für die erste Diebesfassung. Fünf vertiefte Orte, zehn Personen, [technische Bestandsprüfung](K03-Technik.md) und [16 geplante Testfälle](K03-Pruefung.md). Keine neue Spielmechanik implementiert. |
| [K04.1–15](K04.md) | Konzept für die ganze Stadt am 19.12.2026 abgenommen. |
| [P20](P20.md) | P04.3 mit T01 vermessen, T15 bestanden und ID-Vertrag gesichert. Lange Bildunterbrechungen dokumentiert. Kaltstart nach Neustart und persönliche Probe offen. |
| [P21a–P22b](P21-P22.md) | Begehbare Stadt und Zugänge als eigene Raumprobe. |
| [P23a–P23b](P23.md) | Zeit, Stadtleben, Begegnungen und Ausweichen als eigene Bewohnerprobe. |
| [P24–P38](P24-P38.md) | Zusammenhängendes freies Spiel mit 420 Bewohnern, Nacharbeit und Bedienhilfen. Ausstehende Nachweise in P39.0 abgleichen. |

## Entwurf bis zur fertigen Fassung

Die [K04-Matrix](K04-Roadmap.md) hält die früheren Paketpflichten, T01–T16, R01–R17, S01–S06 und V01–V25 fest. Die [neue Roadmap](RPG-Roadmap.md) regelt den weiteren Verlauf einschließlich der RPG-Erweiterungen und des persönlichen Tests. Das abgenommene Stadtziel bleibt erhalten.

| Etappe | Ergebnis der geplanten Arbeit |
|---|---|
| [P39.0–e](RPG-Roadmap.md#p39) | Offene Befunde aus P38 bearbeiten, Wirtschaft und erste Inventarhandlungen verbinden, Dauertest und Windows-Fassung prüfen. |
| [M40](RPG-Roadmap.md#m40) | Technisch geprüfte Großstadt als interner Vergleich. |
| [P41–P43](RPG-Roadmap.md#p41) | Eigentum und Ausrüstung, Lernen und Auftreten, Wohnung und unmittelbare Interaktionen in der Stadt. |
| [P44–P46](RPG-Roadmap.md#p44) | Wirtschaft, Beziehungen, Diebeswege und Recht unterscheiden sich je nach Vorbereitung und Umständen. |
| [P47–P49](RPG-Roadmap.md#p47) | Alle Viertel, langfristige Ziele, verständlicher Einstieg, Einstellungen und verlässliche Spielstände. |
| [P50a–c](RPG-Roadmap.md#p50) | Vollständigen Kandidaten eigenständig prüfen, nacharbeiten und lokal startbereit übergeben. |
| P50d–e | Persönliches freies Spiel, Rückmeldung und gegebenenfalls Korrekturen. Nur die ausdrücklich angenommene Version wird lokal 1.0. |

Bei einer späteren Gesamtfreigabe bis P50c kann der Hauptagent den freigegebenen Umfang ohne regelmäßige Teilabnahmen abarbeiten. Die Umsetzung ab P39 und eine etwaige Veröffentlichung bleiben eigene Entscheidungen.
