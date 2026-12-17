---
name: lowborn-qa
description: Für LOWBORN-Fehlerdiagnose, gezielte Reviews, Regressionstests, Testabdeckung und Abnahme.
---

# LOWBORN · qa

1. Bestimme das verletzte Kriterium. Reproduziere den Fehler mit kleinstem Eingabesatz und protokolliere Ist und Soll. Verfolge die Ursache bis zur verantwortlichen Schnittstelle.
2. Wo sinnvoll zuerst einen scheiternden Regressionstest ergänzen. Behebe die Ursache, wiederhole den Test und prüfe abhängige Systeme über python tools/validate.py --changed oder explizite Bereiche gemäß docs/QUALITY.md.
3. Schütze korrekte Tests und Referenzen. Bei Anforderungsänderung neuen Sollwert begründen und Referenzänderung separat prüfen. Bei sichtbaren Änderungen Bilder ansehen.
4. Prüfe Diff, Randfälle und Abdeckung. Melde nur nachweisbare Ergebnisse mit Reproduktion und verbleibendem Risiko. Unterscheide blockiert, übersprungen, fehlgeschlagen und bestanden.
