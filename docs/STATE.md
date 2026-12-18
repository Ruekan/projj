# LOWBORN · 18.12.2026

A00 validiert. A01 bis A03 technisch und visuell geprüft. Schieferlicht verbindet Architektur aus A mit Lichtstimmung aus C. A04 umgesetzt und geprüft. A05 technisch abgeschlossen. Persönliche Grafikabnahme offen.

**[K01 · Sandbox und Gebäude](K01.md)** ist als Konzept abgeschlossen. [25 Hausprofile](K01-Stadt.md), [Beispielwege](K01-Wege.png), Zugangsrechte, Wahrnehmung und Prüfplan liegen vor. P04 setzt die 14 Obergeschosse und vier Keller mit angepassten Grundrissen um.

**[P00 · Gebäuderegeln](P00.md)** umgesetzt. Statische Daten für die Schmiede und Validator mit python tools/validate.py --rules prüfen. GUT 9.7.1 separat erprobt, keine zusätzliche Spielabhängigkeit.

**[P01 und P02 · Markttag](P01-P02.md)** umgesetzt und in Godot getestet. Beide Eingänge, sechs Übergänge, ein Tag mit Arbeit und Versorgung, drei Wege zum selben Barren, Schichtwechsel, Beobachtung und Rückgabe. Fehlgeschlagene Aktionen zeigen den Grund kurz in Rot. Persönliche K01-Wegeprobe offen.

**[K02.4 bis K02.6 · Schiefer & Glut](K02.md)** als regulärer 2,5D-Markttag umgesetzt und geprüft. Alle sechs Bereiche, Wanderer und Schmied. K öffnet die Anprobe. Q/R drehen die Kamera, das Mausrad zoomt. Offline-Galerie unter local-backup/qa/visual/LOWBORN_Markttag.html. Die persönliche Wegeprobe bleibt offen.

**[P03 · Spielstände](P03.md)** umgesetzt. P oder die Pause öffnet die Auswahl im Hauptspiel. Manuell und automatisch getrennt, zwei lokale Dateien je Platz. Bei einem Defekt bietet das Spiel die intakte Sicherung an. Technische und visuelle Prüfung einschließlich Neustart, Schichtende und Beobachtung. Persönliche Probe offen.

**[P04 · Stadt und Rathaus](P04.md)** umgesetzt. In F5 vom Brunnen zum Wegweiser südlich am Brotstand, dann E. Beide Rathauswege, Wachwechsel, alle 25 Häuser, 14 Obergeschosse, vier Keller und beide Tore technisch und visuell geprüft. Persönliche Probe ohne Wegbeschreibung offen. Die 40 namentlichen Bewohner mit Tagesplänen gehören zu P05 und warten auf Freigabe.

- Q00 eingerichtet. Prüfergebnisse und Grenzen in docs/Q00.md. Die Freigabe zur öffentlichen Bereitstellung des geprüften Stands in Ruekan/projj liegt vor. Beim Fortsetzen immer zuerst Branch, Schreibrechte und tatsächlichen Remote-Stand prüfen. Bei leerem main im ursprünglichen geschützten Arbeitsordner liegt die Git-Arbeitskopie unter local-backup/q00-git. Keine zweite Historie eröffnen.
- Start über lowborn/project.godot in Godot 4.8. F5 öffnet scenes/markttag.tscn am Brunnen oder mit der Auswahl zum Fortsetzen. F6 bei scenes/day.tscn für 2D oder scenes/k02.tscn für den Stil- und Lichtvergleich. WASD oder Pfeile, E benutzen, H Hilfe und Pause. F6 bei scenes/a01.tscn bis scenes/a03.tscn für ältere Studien.
- A04 über F6 bei scenes/a04.tscn ansehen. Pfeile auf/ab wechseln die Gruppe, links/rechts das Motiv. Ende springt zu Audio, Leertaste spielt ab. Siehe docs/A04.md. Von 1.120 erstellten und technisch geprüften Einträgen sind 1.090 visuell geprüft und 30 Audio. Keine persönliche Abnahme. assets/production.json führt den Einzelstatus.
- Zentrale Prüfung mit python tools/validate.py --changed oder --all. Details in docs/QUALITY.md. Bei leerer lokaler Git-Historie entspricht --changed praktisch dem Gesamtlauf. Der Godot-MCP-Projektclient benötigt die lokale Konfiguration aus docs/ENVIRONMENT.md. Globale Einstellungen anderer Projekte erhalten.
- A05 mit python tools/validate.py --visual reproduzieren. Offline-Galerie unter local-backup/qa/visual/LOWBORN_A05.html. Ergebnisse und Grenzen in docs/A05.md. Im gleichen Ordner liegen die zehn aktuellen P02-Bilder.
