# K04.13 und K04.15 · Revisionsprotokoll

## Was sich geändert hat

Die erste K04-Fassung 8bd3d33 war trotz grünem Eigentest unzureichend. Beim Abgleich lagen 167 von 192 Hauspositionen außerhalb ihres zugewiesenen Viertels. Der alte Test prüfte das nicht. Die früheren Mengen und räumlichen Aussagen sind abgelöst. Die Ursache war die voneinander getrennte Erzeugung von Viertelbild und Objektpositionen. Für eine Ursache im Modellwechsel gibt es keinen Beleg.

- Gemeinsame Blöcke bestimmen nun Parzelle, Baukörper, Zugänge, Wege und Darstellung. Die Raumprüfung vergleicht die tatsächliche Lage statt bloß den Bezirksnamen. Gegenprobe mit versetztem Eckpunkt. Alte B- und Personenkennungen bleiben auffindbar. Die Spielfigur wird getrennt gezählt. Alte numerische Positionen und automatisch erzeugte Rollen sind keine Migrationsgarantie.
- Frühe Neuberechnung mit 13 doppelten Namen und 9,72 Prozent Burganteil verworfen. Namen und Eckpunkte korrigiert, die wirkliche Polygonfläche ausgewertet. Das ist eine entworfene Größe, kein historischer Sollwert.
- Für Wohnung, Bett und Arbeitsort getrennte Gegenlisten. Sieben Tage statt einer exemplarischen Schicht. Der reguläre Kalender deckt alle zwölf Zuständigkeiten ab. Am dritten Tag fehlen Sana und Ivo für die normale Tafel. [S06](K04-Spiel.md) enthält dafür zwei zusätzliche, zeitlich geprüfte Ersatzpläne. Der tatsächliche Vorrat bleibt eine Laufzeitfrage.
- Vorschau der gesamten Stadt, des Startblocks und der Burg gesichtet. Kollidierende Ortsnamen und Torbeschriftungen versetzt, abgetrennten Nordpfeil im Burgausschnitt korrigiert, erneut gerendert und angesehen. Perspektive und Dachformen bleiben schematisch. Dichte, einzelne Hofeingänge und Straßen an der Burgmauer sind im 3D-Rohbau zu überprüfen.

## Geltung und geprüfte Bereiche

| Bereich | Entscheidung |
|---|---|
| AGENTS, STATE, DESIGN und ROADMAP | Herkunft, Ziel, offene Freigabe und Nachfolge ersetzt. P04.3 bleibt Spielstand. Alte Paketkennungen sind in der Übernahmetabelle auffindbar. |
| ARCHITECTURE, K01 mit Stadt, K02, K03 mit Technik und Prüfung, P04 mit Welt | Rückverweise auf die weiter geltenden Regeln, historischen Umfang und abgelöste Ziele gesetzt. Grundrisse, Messwerte, F5/F6 und bisherige T-Proben bleiben als Belege erhalten. |
| P00, P01–P02, P03 | Regelbeispiel, Ablauf und Speicherhistorie gelten für den alten Spielstand. Keine rückwirkende Änderung dieser Berichte. Konkrete Übernahme in [Technik](K04-Technik.md). |
| ART_DIRECTION, A01/A02-Prüfdaten, A03–05, art, catalog, production | Stil und technisch erfasster Bestand bleiben erhalten. Viertelbedarf separat ausgewiesen. Weder Lizenzänderung noch Produktionsbuchung. |
| ENVIRONMENT, Q00, THIRD_PARTY | Windows-Werkzeuge, Offline-Betrieb, isolierte Prüfläufe und Herkunft gelten weiter. Keine neue Laufzeitbibliothek. Die Karte besteht aus eigenen Geometriedaten, Recherche verweist auf Quellen. |
| QUALITY, validate, git_qa und test_quality | Aktuelle Dokumentation, Bedarf und Planung mitprüfen. Negativproben für alle Anleitungen, beschädigte Register und Zuordnungen. Alte Referenzbilder bleiben unverändert. |
| lowborn/game, scenes, rules und tests | Bestand auf feste Listen, Übergänge, Takt, Speicher und Abnahmewerte geprüft. Kein Schreibauftrag für das Spiel. Details in der Pfadtabelle. |

### Arbeitsanleitungen und Rollen

Aufruf je nach Aufgabe über tools/codex/skills/lowborn-NAME/SKILL.md. Zehn Projektdateien sind prüfbar. Automatische Erkennung im Client ist nicht nachgewiesen. Anleitungen sind keine Freigabe für weitere Phasen. Rollen unter tools/codex/agents sind optionale lesende Prüfaufträge.

| Name | Prüfung und begründete Ergänzung |
|---|---|
| game-design | Frühversuch und Folgetag statt eines vorgegebenen Wegs, V-Matrix anwenden |
| godot | Messstrecke, Fernwechsel und negative Positionen vor dem Ausbau |
| pixelart | Viertelbedarf und Muster mit Tag/Nacht trennen |
| playtesting | Erst freier Entscheidungsweg, danach kontrollierter Gegenlauf |
| qa | Planvergleich, Bildsichtung, absichtliche Defekte und produktive Tests getrennt |
| economy | Einzelbrotlos, Versorgung im großen Maßstab, getrennte Käuferkonten |
| crime-stealth | Riegel, Last und Abbruch vor dem letzten Schritt |
| npc-perception | Sollzeit, echter Ort, Schlaf und zugestellte Kenntnis unterscheiden |
| crime-justice | Besitzbeweis, Tatzuschreibung und einmaliges Fallende getrennt |
| city-planning | Neu für den zuvor unbesetzten Abgleich zwischen Block, Dienstwoche und Last. Zusammen mit godot bei Sektoren verwenden |
| qa_reviewer | Im angeforderten Diff einen nachvollziehbaren Fehlerfall samt Prüflücke suchen |
| art_reviewer | Maßstab, Sichtbarkeit und Viertelunterschiede am konkreten Muster bewerten |
| economy_analyst | Fehlmengen und Gegenkonten bei Lieferausfall belegen |

## Prüfstand

- **Planungsdaten.** Das [erzeugte Register](K04-Register.md) nennt Mengen, Wegstrecken, Dienstverteilung und ausgewählte Kontakte. Die Prüfung kontrolliert Lage in konvexen Parzellen, Baukörperüberschneidungen, Türanschluss, Rechte auf jeder benutzten Kante, Hin- und Rückwege, Umwege bei einzeln gesperrten Brücken und Burgtoren, Betten und stationäre Spitzen. Es handelt sich um Sollwerte. Die Straßenkapazität zählt geplante Aufenthalte. Laufende Passanten, Reaktionen und kurzfristige Ersatzdienste sind noch nicht simuliert.
- **Bedienprobe.** Lokaler Chromium-Browser mit temporärem Profil. Anzahl der Hausgruppen, Gesamt-, Burg- und Startschalter, Suche nach Alrik, Weganzeige sowie Umschalten der Ebenen. Die Druckansichten wurden zusätzlich visuell kontrolliert.
- **Papierprobe.** [S01–S06](K04-Spiel.md) verzweigen anhand von Ankunft, Wissen, Besitz und Alternativen. Geldbeträge sind Beispiele. Kein statistischer Nachweis für Tragfähigkeit oder Spielspaß.
- **Regression.** Am 19.12.2026 bestand python tools/validate.py --changed die Bereiche quick, planning, assets, selftest (acht Tests), rules und godot. Darin P04 mit 1.682 und Welt mit 1.237 Prüfungen ohne Fehler. visual und mcp waren in diesem Lauf nicht ausgewählt. Den abschließenden Ersatzdienst und die Kartenbeschriftung anschließend separat neu erzeugt, --check und Browserprobe wiederholt. Der Lauf am bisherigen Spielstand kann ausschließlich alte Funktionen bestätigen. Keine interaktive persönliche Abnahme, kein Leistungsbeleg für die Großstadt, kein neuer Windows-Export.
- **Offen.** Gehen sich die Höhen mit Karren aus? Kommt der Bewohner in eine bereits belegte Stube? Fühlt sich der Markt groß an? Wo wird Warten lästig? Reichen Ofen- und Hilfsdienste? Die [Roadmap](K04-Roadmap.md) macht die Antworten zu Kriterien vor der nächsten Produktionsstufe.
