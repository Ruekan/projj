---
name: lowborn-pixelart
description: Für neue oder geänderte LOWBORN-Pixelgrafiken, OpenPixel-Originale, Varianten, Figuren, Gebäude und Animationen.
---

# LOWBORN · pixelart

**K04.** Für das Los in docs/K04-Register.md zuerst die Kataloggruppen in assets/k04_plan.json prüfen. Muster bei Tag, Fackellicht und beiden Zoomgrenzen mit Eingang, Höhe und Silhouette abnehmen lassen. Vor P26 keine Serie, neue Originale nur nach eigener Freigabe.

1. Hole die ID und Vorgaben aus assets/catalog.json. Prüfe aktuelle Maße, Anker und Referenz in docs/ART_DIRECTION.md. A01 bleibt historisch.
2. Suche wiederverwendbare Module. Verwende OpenPixel mit passender Palette, getrennten Ebenen und Snapshot. Arbeite an einer Kopie. Erzeuge Serienvarianten deterministisch erst nach Freigabe.
3. Vergleiche Snapshot, Modellanalyse, Einzelbilder und Animation bei 1× und ganzzahliger Vergrößerung mit Schieferlicht. Beurteile Silhouette, Licht, Stand, Richtung und Übergänge. Korrigiere technische Fehler, begründe bewusste Abweichungen.
4. Sichere Original, exportiere RGBA 1× und ggf. Bogen mit Bildzeiten. Prüfe den Export nach docs/QUALITY.md, dann in Godot mit Nearest und im Szenenkontext. Aktualisiere Produktionsdaten und Probleme je ID. Keine automatische Abnahme.
5. Prüfe bei einer Diebesszene aus normaler Spielkamera, ob Blickrichtung, Sichtschutz, belegte Hände, Türzustand und nutzbare Behälter bei Tag und Nacht erkennbar sind. Ergänze Farbe durch Form oder Bewegung. Unterscheide tatsächliche Deckung von ausgeblendeten Vordergründen. Für die bestehende 2,5D-Darstellung zuerst vorhandene Modelle und Materialvarianten prüfen.
