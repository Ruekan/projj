# LOWBORN · 18.12.2026

A00 validiert. A01 bis A03 technisch und visuell geprüft. Schieferlicht verbindet Architektur aus A mit Lichtstimmung aus C. A04 umgesetzt und geprüft. A05 technisch abgeschlossen. Persönliche Grafikabnahme offen.

**[K01 · Sandbox und Gebäude](K01.md)** ist als Konzept abgeschlossen. [25 Hausprofile](K01-Stadt.md), [Beispielwege](K01-Wege.png), Zugangsrechte, Wahrnehmung und Prüfplan liegen vor. Grundrisse, 14 Obergeschosse und vier Keller sind Vorschläge.

**[P00 · Gebäuderegeln](P00.md)** umgesetzt. Statische Daten für die Schmiede und Validator mit python tools/validate.py --rules prüfen. GUT 9.7.1 separat erprobt, keine zusätzliche Spielabhängigkeit.

**[P01 und P02 · Markttag](P01-P02.md)** umgesetzt und in Godot getestet. Beide Eingänge, sechs Übergänge, ein Tag mit Arbeit und Versorgung, drei Wege zum selben Barren, Schichtwechsel, Beobachtung und Rückgabe. Persönliche K01-Wegeprobe offen. Noch keine Spielstände.

**[K02.3 · Schiefer & Glut](K02.md)** umgesetzt und geprüft. F6 bei scenes/k02.tscn startet in Stil D mit den animierten Figuren aus K02.1 und der Anprobe aus K02.2. K öffnet die Anprobe. 1 bis 4 wechseln den Stil, G und T zeigen Abend und Nacht. Offline-Vergleich unter local-backup/qa/visual/LOWBORN_K02.html. [Gestaltungsleitfaden](ART_DIRECTION.md) aktualisiert. Persönliche Abnahme von D und Übernahme in F5 offen. P03 bleibt der nächste reguläre Auftrag nach Freigabe. Siehe [Roadmap](ROADMAP.md).

- Q00 eingerichtet. Prüfergebnisse und Grenzen in docs/Q00.md. Die Freigabe zur öffentlichen Bereitstellung des geprüften Stands in Ruekan/projj liegt vor. Beim Fortsetzen immer zuerst Branch, Schreibrechte und tatsächlichen Remote-Stand prüfen. Bei leerem main im ursprünglichen geschützten Arbeitsordner liegt die Git-Arbeitskopie unter local-backup/q00-git. Keine zweite Historie eröffnen.
- Start über lowborn/project.godot in Godot 4.8. F5 öffnet scenes/day.tscn am Brunnen. WASD oder Pfeile, E benutzen, H Hilfe und Pause. F6 bei scenes/a01.tscn bis scenes/a03.tscn für ältere Studien.
- A04 über F6 bei scenes/a04.tscn ansehen. Pfeile auf/ab wechseln die Gruppe, links/rechts das Motiv. Ende springt zu Audio, Leertaste spielt ab. Siehe docs/A04.md. Von 1.120 erstellten und technisch geprüften Einträgen sind 1.090 visuell geprüft und 30 Audio. Keine persönliche Abnahme. assets/production.json führt den Einzelstatus.
- Zentrale Prüfung mit python tools/validate.py --changed oder --all. Details in docs/QUALITY.md. Bei leerer lokaler Git-Historie entspricht --changed praktisch dem Gesamtlauf. Der Godot-MCP-Projektclient benötigt die lokale Konfiguration aus docs/ENVIRONMENT.md. Globale Einstellungen anderer Projekte erhalten.
- A05 mit python tools/validate.py --visual reproduzieren. Offline-Galerie unter local-backup/qa/visual/LOWBORN_A05.html. Ergebnisse und Grenzen in docs/A05.md. Im gleichen Ordner liegen die zehn aktuellen P02-Bilder.
