# K04 · Umsetzungsroadmap bis Großstadt-MVP

**Geltung:** ersetzt ab Konzeptabnahme die offene Zukunftsplanung P04.4/P05–P17, nicht die historischen Berichte. Aufwand ist eine Spanne in Personentagen für eine erfahrene Person, ohne Wartezeit auf Abnahmen; keine Kostenzusage. `R` ist die empfohlene Reasoning-Stufe. Jeder Paketabschluss verlangt `--changed`, passende produktive Tests und die bezeichnete persönliche Probe.

| Paket | Ziel, Umfang / Ausschluss | Voraussetzung · Dateien/Systeme | Ergebnis, Kriterien und Tests | Aufwand / Risiko / R |
| --- | --- | --- | --- | --- |
| P20 Grundlage | Ich verliere beim Umbau nichts. IDs, v5-Migration, Benchmark-Harness; keine Stadtgeometrie. | K04, save_*, city_plan, tests | v1–v4→v5 Roundtrip, Datenmodell eingefroren, 7/30/100-Tage-Harness. T01/T15. | 5–8; Migrationsverlust; hoch |
| P21 Rohstadt | Ich laufe die vollständige Stadt und Burg ohne Lade-Trick ab. Sektoren, Höhen, Straßen, Tore, Rohvolumen; keine Details. | P20, overland, landscape, city data | 960×760 m, alle Viertel/Burg erreichbar, 3 Rückwege, Zielwerte gemessen. T01. | 12–20; Bildzeit; hoch |
| P22 Raumfamilien | Häuser unterscheiden sich erkennbar und haben sinnvolle Ausgänge. Acht Außen- und sechs Innenfamilien; keine Serienkunst. | P21, setting, rules | 192 IDs auf Module abgebildet, 15 tiefe Ziele mit zwei Wegen. Sichtprobe. | 10–16; Modulmonotonie; hoch |
| P23 Bevölkerungskern | Ich treffe Personen an nachvollziehbaren Orten. 228 Daten, Sektor-Simulation, Routenziele; keine Dialogbäume. | P20–22, Schedule/TimeSystem | keine Doppelung, Bett/Arbeit/Schicht, Annäherung materialisiert identisch. T02/T16. | 12–18; Zeitsprünge; hoch |
| P24 Burg & Amt | Ich erreiche Hof, Rat und Haft mit legitimen und riskanten Wegen. | P21–23, palace/rathaus | Vorburg→Palas, Amt→Zelle, Dienst-/Lieferwege, Schichten. T01/T02. | 9–14; Zugangslogik; hoch |
| P25 Sichtbarer Stadtbedarf | Ich kann Viertel, Funktion, Licht und Gefahren lesen. Assetlisten/Proben, keine Serienproduktion. | K04 asset plan, Art | Modulbriefs und 1×/4×-Lesbarkeit, keine `erstellt`-Behauptung. | 4–6; Lesbarkeit; mittel |
| P26 Produktion Viertel | Die Rohstadt erhält freigegebene Schiefer-&-Glut-Module. | P25 + eigene Grafikfreigabe | je Viertel Katalog/Original/Visualtest, Burg separat. | 30–60; Produktionsmenge; hoch |
| P27 Eigentum | Ich weiß, was ich nehmen darf und was genau wechselt. Güter, Behälter, Schlüssel, Reservierung; keine Fertigkeit. | P20, Property/Inventory | Ort/Eigentümer/Herkunft exakt eins, Abbruch null Transfer. T03. | 8–12; Duplikate; hoch |
| P28 Wahrnehmung | Ich kann aus Licht, Lärm und Deckung entscheiden. | P23/P27, watch/crime | pro Beobachter Reiz/Wissen, Kamera unabhängig. T04/T05. | 8–13; verborgenes Wissen; hoch |
| P29 Gelegenheit | Ich sichere ohne Auftrag die erste Mahlzeit oder arbeite. Startquartier, Wasser, Brot, Aushilfe, erste offene Beute. | P27–28 | zwei sinnvolle Optionen, Armutspfad ohne Geld, Folgetag. V01/V02. | 6–10; erzwungener Diebstahl; hoch |
| P30 Schlösser & Fenster | Ich bereite Zugriff vor oder breche sichtbar ab. | P27–29 | getrennte Rechte, Schlüssel/Dietrich, persistentes Fenster. T06, S01. | 6–10; Zeitwechsel; hoch |
| P31 Tasche & Einbruch | Ich wähle zwei Wege zum Ziel und kann entkommen. | P30 | Tasche, Fenster, Keller, Balkon, Last, Versteck. T07–T09, S03. | 10–16; unfaire Probe; hoch |
| P32 Wissen & Meldung | Ich verstehe, wer was weiß. | P28/P31 | Beobachtung→Zeugnis→Kontakt→Bericht; keine Kombinationsidentität. T10. | 7–11; Allwissen; hoch |
| P33 Suche & Wachen | Ich kann fliehen, mich stellen oder den Zeitpunkt ändern. | P24/P32 | Routen, Übergabe, Sichtverlust, Aufgabe; kein Teleport. T11. | 7–12; blockierte Ausgänge; hoch |
| P34 Hehlerei & Wirtschaft | Ich verkaufe nicht endlos und kann Risiko abwägen. | P27/P32 | Käuferwissen/Kasse/Nachschub, Brot-/Lohn-Bilanz. T12, S02. | 8–13; Geldexploit; hoch |
| P35 Recht & Rückkehr | Nach Strafe lebe ich weiter. | P32–34 | einmaliger Fall, Beschlagnahme, Geldstrafe/endliche Haft, Grundversorgung. T13/S04. | 7–11; Softlock; hoch |
| P36 Aufstieg | Übung erweitert Optionen, nicht nur Werte. | P29–35 | 3 Stufen, Kontakte, Werkzeug, Unterkunft, Vermögensverlust. T14. | 6–10; Grind; mittel |
| P37 Erste freie Geschichte | Ich spiele zwei Tage ohne Lösungsvorgabe. Integration/Balancing, keine Vollproduktion. | P29–36 | V01–V05; persönliche Zwei-Tage-Probe besteht. T14/T15. | 8–14; unlesbare Folgen; hoch |
| P38 Viertelpakete | Jede Zone hat Personen, Güter, Wege, Zugänge und Proben. | P21–37 + P26 | acht einzeln abnehmbar: Arm, Markt, Handel, Handwerk, Bürger, Reich, Amt, Burg. | 32–56; Reststadt; hoch |
| P39 Langzeit & Export | Ich kann die Stadt über Zeit zuverlässig spielen. | P38 | 7/30/100 Tage, Saves, Windows-Export, UI/Ton/Leistung. T16. | 12–18; Skalierung; hoch |
| M40 Großstadt-MVP | Freie vollständige Stadt statt Demo. Keine Karriere/Kampf. | P39 | V01–V07, alle T01–T16, visuelle + persönliche Abnahme, offene Risiken dokumentiert. | 5–8; Integrationsfehler; hoch |

**Zuordnung:** V01→P29→T04/T05→zwei erkennbare Pläne; V02→P29/P34→T12→Essen ohne Pflichtjob; V03→P31/P33/P35→T09/T11/T13→Abbruch/Flucht/Haft; V04→P20/P30/P32→T10/T15/S01→persistente Folge; V05→P34/P36/P37→T14→sichtbarer Wahlraum; V06→P21/P24→T01→keine künstliche Sperre; V07→P21–26/P38–40→T16→vollständiger Plan und Lauf.

**Alte Zuordnung:** P04.4→P20/P21; P05→P23; P06→P27; P07→P28/P29; P08→P30; P09/P10→P31; P11→P32; P12→P33; P13→P34; P14→P35; P15→P36/P37; P16→P38; P17→P39/M40. T01–T16 bleiben an den genannten Nachfolgern.
