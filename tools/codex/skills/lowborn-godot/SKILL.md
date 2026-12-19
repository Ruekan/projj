---
name: lowborn-godot
description: Für Architektur, GDScript, Szenen, Ressourcen, Speicherstände, Performance und MCP-Diagnose von LOWBORN unter Godot 4.8.
---

# LOWBORN · godot

**K04.** Vor dem Import docs/K04-Technik.md lesen. F5 und F6 isoliert prüfen, Referenzroute mit Gerät erfassen, Tor oben und unten laden. Bei 1×, 12× und Sprung gleiche Zustandsfolge über die Sektorgrenze verlangen. Kein Spielumbau allein aus Planungsdaten.

1. Prüfe docs/ARCHITECTURE.md und den betroffenen Datenfluss. Trenne statische Ressourcen mit stabilen IDs, veränderliche Simulation und Darstellung. Weise jede Mutation einem Verantwortlichen zu. Bevorzuge bestehende Komponenten und lokale Szenen vor neuen Autoloads.
2. Typisiere GDScript statisch. Prüfe fragliche APIs anhand der installierten 4.8 oder versionspassender Godot-Doku. Bei Speicherformatänderungen Migration und Roundtrip testen. Miss Performance vor Optimierung.
3. MCP gemäß docs/ENVIRONMENT.md projektbezogen nutzen. Vor Schreibzugriff Zielpfad und Projektidentität belegen, Tests isolieren. Bei Bedarf die Werkzeuggruppen und Diagnose aus CompanionSkills des Add-ons lesen. Erweiterungsanleitung nur für eigene MCP-Tools.
4. Starte python tools/validate.py --godot, bei sichtbarer Änderung zusätzlich --visual im selben Aufruf. Prüfe die betroffene Szene und die Konsole.
5. Prüfe für den Ausbau den betroffenen Datenfluss in docs/K03-Technik.md. Vergleiche aktuelle Implementierung und Entwurf. Halte den Zustand über Viertel-, Ebenen- und Szenenwechsel hinweg in der Simulation. Prüfe bei neuen gespeicherten Daten die Größe und die Übernahme der bisherigen Formate. Beobachtung darf keine Kameradaten benötigen.
