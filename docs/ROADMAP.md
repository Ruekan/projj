# Reihenfolge und Abnahme

> **K04-Stand:** Die zukünftigen Pakete ab P04.4 sind durch die [K04-Umsetzungsroadmap](K04-Roadmap.md) abgelöst. Die unten stehende frühere Tabelle bleibt als historische Zuordnung erhalten; sie ist keine Freigabe zur Implementierung. K04 selbst ist Konzept/Planung geprüft, Gameplay wartet auf Konzeptabnahme.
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

## Nächste Arbeitspakete nach K03

Die folgenden Pakete sind offen. Die Reihenfolge ersetzt die frühere Belegung P05 bis P11. Jeder Schritt erhält die bestehenden Spielstände, die deutsche Bedienung, verständliche Rückmeldungen und die freie Wahl ohne Pflichtaufträge. Die Spielprobe nach P07 soll bereits einen vollständigen kleinen Diebstahl ermöglichen. Die größere Fassung folgt erst nach der persönlichen Probe zu P15.

| Paket | Voraussetzung und Inhalt | Fertig, wenn … |
| --- | --- | --- |
| P04.4 · Außenwelt | Auf P04.3 Bildzeiten, Speicher, Kollisionen, wechselnde Kamerawinkel und Engstellen prüfen. | Die Laufstrecke zwischen Brunnen, Taverne, Packhof und Kate funktioniert bei Tag und Nacht. Referenzwerte und auffällige Stellen sind dokumentiert, T01. |
| P05 · Alltag | Nach P04.4 zuerst Krämer und Wache auf echten Wegen, anschließend die zehn Personen aus K03 einschließlich der vier bisherigen Rollen. Dienst, Schlaf und Reaktion bei blockierter Tür. | Der Tagesablauf lässt eine vorhersehbare Gelegenheit entstehen. Niemand teleportiert oder erscheint doppelt. Uhr, Speichern und Laden stimmen überein, T02 und laufend T15. |
| P06 · Besitz | Nach P05 Inventar, Behälter, Geld, Schlüssel, Reservierung, Rückgabe und Barrenmigration verbinden. Eine offene Ware und einen Beutel nutzbar machen. | Jede Menge hat genau einen Ort. Kaufen, leihen, unerlaubt nehmen und zurückgeben verwenden dieselben Güter, T03. |
| P07 · Heimlichkeit | Nach P06 Wahrnehmung, lokale Helligkeit, Schritte, Deckung, Suche und Verstecken. Erste Einladung und genau ein Ankauf von Tuch in Kate 17. | Tuch greifen, ungesehen entkommen und verkaufen gelingt. Ein sichtbarer Griff führt zu einer verständlichen lokalen Reaktion, T04 und T05. |
| P08 · Schlösser | Nach P07 Schlüsselgruppen, getrennte Zutrittsrechte, Dietrich, hörbare Probe, Abbruch und Öffnung. | Schlüssel, Werkzeug und Warten sind unterscheidbar. Sichere Ausgänge bleiben frei, T06. |
| P09 · Taschen | Nach P08 bewegliche Ziele, Unruhe, Griff nach Geld oder Schlüssel, Verlust und Rückgabe. | Der Schlüssel fehlt nach einem erfolgreichen Griff am verriegelten Hof. Ein Abbruch lässt ihn bei Lenz, T07. |
| P10 · Einbruch | Nach P09 Fächer, Truhen, Durchsuchen und mehrere Rückwege an den fünf Orten zusammenführen. | Mindestens zwei Wege zum selben Tuch funktionieren. Das Risiko verändert sich mit Zeit, Anwesenheit und Last, T08 und T09. |
| P11 · Zeugenaussagen | Nach P10 persönliche Erinnerung, Identifikation, Bericht und Zustellung. | Geräusch oder Fehlbestand allein macht den Spieler nicht zum Gesuchten. Weitergabe braucht eine nachvollziehbare Verbindung, T10. |
| P12 · Verfolgung | Nach P11 Suche über Türen und Straßen, Sichtverlust, Wiedererkennen und Aufgabe. | Flucht ist möglich. Der Verfolger bleibt an Wege und sein Wissen gebunden. Festsetzen bis P14 nur als kontrollierten Testabschluss prüfen, T11. |
| P13 · Hehlerei | Nach P12 den ersten Ankauf ausbauen. Mehrere Waren, Herkunft, begrenzte Kasse, externer Abfluss und Nachschub. | Verkäufe haben echte Gegenbuchungen. Wiederholte Transaktionen und Tageswechsel duplizieren weder Ware noch Geld, T12. |
| P14 · Recht und Haft | Nach P13 Geldstrafe, freiwillige und erzwungene Haft, Verwahrung, Entlassung und Wiedereinstieg. | Der Spieler kann ohne Kupfer aus eigener Kraft weiterleben. Ein Vorfall endet genau einmal, T13. |
| P15 · Diebesfassung | Nach P14 Übung, sichtbarer Fortschritt, Balance und persönliche Zwei-Tage-Probe ohne vorgegebenen Weg. | T14 und T15 bestehen. Der Spieler entdeckt Alternativen, kann eine Reaktion erklären und nach einem Fehler ohne Neuladen weiterspielen. |
| P16 · Ausbau | Erst nach persönlicher Abnahme von P15. Erprobte Regeln schrittweise auf die übrigen Häuser und bis zu 40 namentliche Personen ausweiten. | Wege, Betten, Eigentum, zeitrichtige Ablösung und Tagesversorgung pro Gruppe geprüft. Laufzeit sowie Speicher mit P04.4 vergleichen, T16. |
| P17 · Gesamtprüfung | Nach P16 Langzeitsimulation, Exploits, Spielstände, Windows-Export, UI, Ton und freie Spielprobe. | T01–T16 im passenden Umfang geprüft. Diebesweg, Mischweg und Neustart aus Armut sind im Export spielbar. Persönliche Abnahme gesondert dokumentiert. |

## Bewusst zurückgestellt

- Vier Erwerbswege, zwei Gesellenlaufbahnen und Handwerksvertiefung. Tagelohn, Aushilfe und legale Einkäufe bleiben nutzbar.
- Wirtschaft mit vollständigen Lieferketten, langfristigem Preisvergleich und Karriereprofilen. Bestände, Beute und Zahlungsfähigkeit für den Diebesweg gehören schon in P06 und P13.
- Miete, Eigenheim, Möbel, Bürgerrecht, Rufausbau sowie umfangreiche Dialoge und eine eigene Kartenoberfläche. Keine davon ist Voraussetzung für den ersten Einbruch.
- Das frühere Exportziel „Geselle mit Haus“ wird bei der späteren Lebenssimulation wieder geprüft.
