---
name: lowborn-playtesting
description: Für reproduzierbare Godot-Laufzeit-, Interaktions- und visuelle Regressionstests in LOWBORN.
---

# LOWBORN · playtesting

1. Beschreibe Startszene, isolierten Zustand, Seed, FPS, Eingaben, Zeitpunkte und erwartete Messwerte. Trenne objektive Fehler von Geschmack.
2. Nutze python tools/validate.py --visual für Bildfolgen und --mcp für den isolierten Verbindungstest. Interaktionen über echte Eingaben mit Vorher-/Nachher-Zustand, Konsole und gezielten Screenshots prüfen. Ein Standbild beweist weder Kollision noch Transaktion.
3. Prüfe bei Bewegung, Zugang und NPCs Grenzpositionen sowie Verdeckung. Prüfe bei Handel, Arbeit, Bedürfnissen, Strafverfolgung und Laden zusätzlich Zustandsinvarianten. Nur vorhandene Systeme testen.
4. Sichte Kontaktbogen und auffällige Frames. Vergleiche Erstausfall und Nachtest mit identischem Ablauf. Halte Szenario und Restfehler fest. Keine persönlichen Spielstände oder automatischen Referenzupdates.
