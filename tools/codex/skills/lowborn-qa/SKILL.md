---
name: lowborn-qa
description: Für LOWBORN-Fehlerdiagnose, gezielte Reviews, Regressionstests, Testabdeckung und Abnahme.
---

# LOWBORN · qa

**K04.** Für K04 zuerst python tools/validate.py --planning --selftest. Nach Änderungen an Geometrie, Wegen oder Zeiten die drei Kartenansichten und das betroffene Kontaktfenster aus docs/K04-Register.md gegenprüfen. Bei Drift Ursache am Seed oder Generator korrigieren.

1. Bestimme das verletzte Kriterium. Reproduziere den Fehler mit kleinstem Eingabesatz und protokolliere Ist und Soll. Verfolge die Ursache bis zur verantwortlichen Schnittstelle.
2. Wo sinnvoll zuerst einen scheiternden Regressionstest ergänzen. Behebe die Ursache, wiederhole den Test und prüfe abhängige Systeme über python tools/validate.py --changed oder explizite Bereiche gemäß docs/QUALITY.md.
3. Schütze korrekte Tests und Referenzen. Bei Anforderungsänderung neuen Sollwert begründen und Referenzänderung separat prüfen. Bei sichtbaren Änderungen Bilder ansehen.
4. Prüfe Diff, Randfälle und Abdeckung. Melde nur nachweisbare Ergebnisse mit Reproduktion und verbleibendem Risiko. Unterscheide blockiert, übersprungen, fehlgeschlagen und bestanden.
5. Grenze bei einer Tat den ersten falschen Zustand ein. Prüfe nacheinander Berechtigung, Reservierung, Besitzerwechsel, Wahrnehmung, Zustellung und Fallabschluss. Vergleiche Abbruch, Doppelklick, Raumwechsel, Zeitraffer und Laden. Formuliere den Fehler mit betroffener ID und erstem abweichenden Zeitpunkt. Geplante Fälle in docs/K03-Pruefung.md sind kein Nachweis einer Implementierung.
