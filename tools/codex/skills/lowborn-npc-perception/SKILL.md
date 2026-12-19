---
name: lowborn-npc-perception
description: Für Tagesabläufe, räumliche Wege, Licht, Geräusche, Sicht, Suche und individuelle Erinnerungen von LOWBORN-Figuren.
---

# LOWBORN · Bewohner und Wahrnehmung

**K04.** Tagesplan, grant und reale Wegzeit aus data/k04/city.json getrennt von tatsächlicher Anwesenheit behandeln. Bei S05 und S06 aus docs/K04-Spiel.md für jede Person Ort, Sicht, Gehör, Schlaf und zugestellte Nachricht vor und nach einer Sektorgrenze protokollieren.

1. Nimm eine konkrete Person aus docs/K03.md. Zeichne für Anfang, Störung und Rückkehr Zeit, Ort, Höhe, Blickrichtung, Ziel, anwesende Personen und verfügbare Ausgänge auf. Nutze die tatsächlichen Verbindungen aus city_plan.gd und smithy_map.gd. Ein Termin ist ein Ziel, kein Ortswechsel.
2. Prüfe den Weg mit einer geschlossenen Tür und einer belegten Schwelle. Falls die Person ihr Ziel nicht erreicht, bestimme Warteort, neuerlichen Versuch und Ausweichziel. Vergleiche normales Gehen mit Zeitraffer, Zeitsprung und Laden. Ein Darstellungswechsel darf keine Person verdoppeln.
3. Trenne pro Beobachter Gehörtes, Gesehenes, erkannte Person, erkannte Handlung, letzten bekannten Ort und weitergegebene Information. Gib zu jeder Zustandsänderung den Reiz und die verfügbare Evidenz an. Teste auch einen uninformierten Dritten. Eine angenommene Identität darf nicht aus der internen Spieler-ID entstehen.
4. Prüfe Licht und Deckung mit gleicher Spielfigur bei gedrehter Kamera. Vergleiche hohen und niedrigen Sichtschutz, Türzustand, Schlaf, Viertelgrenze und beide Ebenen am Tor. Verfolge nach Sichtverlust nur bekannte Spuren und definiere ein Ende der Suche.
5. Liefere den kleinsten reproduzierbaren Zeitablauf und einen Gegenversuch aus docs/K03-Pruefung.md. Für Übermittlung, Anklage und Strafmaß gelten die Fallregeln aus docs/K03.md.
