# Reihenfolge und Abnahme
A00 bis A05 und Q00 freigegeben. Schieferlicht verbindet Architektur aus A mit Licht aus C. Der begehbare Test ist in [A03.md](A03.md) dokumentiert. Die [A04-Serie](A04.md) hat die [Gesamtprüfung A05](A05.md) bestanden. Persönliche Abnahme und Freigabe von P00 sind offen.
- A00 IDs, Bedarf, Abhängigkeiten, Zählung und Methoden validieren. A01 acht Motive prüfen, Export und Editorimport belegen, Animation bewerten. Freigabe einholen.
- A02 Stilbilder bei gleichem Maßstab vergleichen, Auswahl fixieren. A03 erst dann Tag/Nacht, Innenraum, Markt, drei NPCs, Kamera, Y-Sort, Kollision und Zugang prüfen. Freigabe vor A04.
- A04 Katalog nach Priorität abarbeiten, Varianten automatisch testen und in Godot prüfen. A05 Vollständigkeit, Lizenzen, Übergänge, Bewegung, Import und Gesamtübersicht abnehmen.
- Q00 Qualitätssicherung und Versionsverwaltung gemäß docs/Q00.md. Keine Gameplay-Freigabe.
- [K01 · Sandbox und Gebäude](K01.md) ist als Konzept abgeschlossen. Die [25 Häuser](K01-Stadt.md), zwei Grundrisse, vier Beispielwege und der [Grafikbedarf](ART_DIRECTION.md) sind geplant. Die Papierprobe ersetzt keinen Laufzeittest. Persönliche Grafikabnahme und P00 bleiben getrennte Entscheidungen.

## Vorgeschlagene Umsetzung nach K01

| Phase | Ergebnis und Prüfkriterium |
| --- | --- |
| P00 | Git- und Headless-Prüfungen erweitern, GUT unter Godot 4.8 isoliert bewerten. Der Spielregel-Datenvalidator erkennt doppelte IDs, fehlende Ziele, unpaarige Übergänge, unzulässige Rechte und Räume ohne vorgesehenen Rückweg. Mit kleinen positiven und absichtlich fehlerhaften Beispielen beginnen. |
| P01 | Bewegung und Kamera auf einem kleinen Straßenstück mit Marktseite und Liefergasse. Beide Türen zum Erdgeschoss der Schmiede in beide Richtungen prüfen. Fußpunkt, Sichtschutz, Riegel, Last und Gegenverkehr testen. Keine Kollision darf den Rückweg dauerhaft sperren. |
| P02 | Einen Tag mit Arbeit, Kauf, Essen, Trinken und Schlaf spielen. Einen Barren kaufen, anvertraut tragen oder unbefugt nehmen. Mit einem einfachen Schichtwechsel und einem Beobachter Sicht, Lärm und Rückgabe früh testen. Die persönliche Wegeprobe aus K01 durchführen. |
| P03 | Speichern, Sicherung und Diagnose. Vor und nach Türwechsel, Schichtende und Beobachtung laden. Gleiche Zeit, Bestände, Schlüssel, Rechte und Reaktionen wie im durchgehenden Lauf. |
| P04 | Zuerst Rathaus mit zwei Wegen, Wachwechsel und Treppe prüfen. Vor dem Ausbau klären, ob die zweite Route ohne Marker auffindbar und die Reaktion verständlich ist. Anschließend für alle 25 Häuser die vereinbarten Straßen-, Raum- und Etagenverbindungen in beide Richtungen prüfen. |
| P05 | 40 namentlich zugeordnete NPCs mit Schlafplatz, Beziehungen und Tagesplan. Wege für Arbeit, Lieferung, Besuch, Pause und Heimkehr samt blockierter Tür und Zeitsprung testen. |
| P06 | Vier Erwerbswege und zwei Gesellenlaufbahnen. Leihschlüssel, Teilmengen, Schichtabbruch und Rückgabe ohne doppelte Auszahlung prüfen. |
| P07 | 100 Tage ohne Spieler. Versorgung und Preise bleiben stabil. Keine Duplizierung oder garantierten Wiederverkaufsgewinne. Fehlbestände durch Diebstahl und regulären Nachschub mitprüfen. |
| P08 | Eigentum und Wahrnehmung auf alle betroffenen Räume und NPCs ausweiten. Identifikation, Bericht, Hehler, Geldstrafe und endliche Haft vollständig verbinden. Ohne Besitz zur nächsten bezahlten Schicht zurückfinden. |
| P09 | Miete, Eigenheim, Möbel, Bürgerrecht und Ruf. Zutritt zu Gemeinschaftsflächen und fremden Fächern getrennt prüfen. |
| P10 | Deutsche UI, Dialog, Audio, Karte und Einstieg ohne Questführung. Unerlaubte Handlungen, Geräusche und Entdeckung müssen verständlich sein. |
| P11 | Windows-Export, Performance, Save-Stabilität, Zeitsprünge, Aufstieg zum Gesellen mit Haus, Kriminalität, gemischter Weg und Neustart aus Armut. Spielspaß persönlich abnehmen. |
