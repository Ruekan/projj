# LOWBORN · 22.12.2026

**[RPG-Ausbau P39.0 bis P50c](RPG-Roadmap.md)** als Paket freigegeben. Die [lokale Windows-Fassung und Nachweise](P39-P50.md) liegen als Prüfstand `63c6737d6150` vor. Start mit `local-backup/Aschenfurt-RPG/Aschenfurt.exe` oder F6 in `scenes/abend.tscn`. Im Spiel I für das Reisebuch, Leertaste für die Möglichkeiten vor Ort, M für Ziele und H für Hilfe. [Wirtschaft](RPG-Wirtschaft.md) und [Stadt](RPG-Stadt.md) teilen die Zeitachse mit Bewohnern, Eigentum und Wache. P38 bleibt als Vergleich erhalten. Drei Zehn-Minuten-Runden, Speicherwachstum, 100-Tage-Partien und Jahresbilanzen geprüft. P50c bleibt wegen Startzeiten, einzelner Bildspitzen und offener [Pflichtbelege](RPG-Pruefung.md) unvollständig. Keine persönliche Abnahme, kein P50d/e und keine öffentliche Windows-Verteilung.

**[P24 bis P38 · Freies Leben](P24-P38.md)** als gemeinsames Paket freigegeben. F6 mit `scenes/frei.tscn`, aus der Markttag-Pause mit F2. Eigener Speicher. 420 Wochenpläne, 252 Gebäude, 944 Innenräume, 358 Außenübergänge und beide Hofzugänge. Lieferung, Arbeit, Essen, Schlaf, Diebstahl, Verkauf, Zeugenaussage und Haft im selben Stadtlauf. Nachgeprüft wurden Hausrechte, tatsächliche Blickrichtungen, Liegeplätze, Dienste, Lohn, Kontakte, Erholung und Übung. H öffnet neun Hilfethemen. Der Griff zeigt Reichweite, Beutewahl und eine pausierte Entscheidung mit F oder Esc. Die Prüfung nach einer Spielminute berücksichtigt den sichtbaren Platz einer stehen gebliebenen Person. Zwei automatisierte Wege mit Tastatureingaben ergänzen die Raumprüfungen und Sichtproben im Bericht. Die persönliche Abnahme bleibt offen.

**[P23a und P23b · Stadtleben](P23.md)** Eigene F6-Szene scenes/stadtleben.tscn. 420 Wochenpläne, 9.530 Wege in sieben Tagen. Überarbeitetes Ausweichen, Treffpunkte und individuelle Kleidung in acht Vierteln geprüft. B Lenz, C Rika, G Veit, F hinreisen, T Zeitraffer, U belegte Ladentür. Eigener Speicher. 100 Tage, Neustart, Überholen, Rückweg und R04 im Windows-Release geprüft. Die Beobachtungsszene bleibt zum Vergleich erhalten.

**[Stadtspaziergang](Stadtspaziergang.md)** als eigene Atmosphärenprobe. F6 bei scenes/stadtspaziergang.tscn. 1–8 für Viertel, M für Karte, N für Licht und J für den anfangs ausgeschalteten Umgebungston. Eigener Speicher. 501 Wege, 358 Zugangspunkte, sechs Kontrollorte und Windows-Start geprüft. Statisten ohne Alltag, acht Häuser mit Innenräumen. Persönliche Sichtung offen.

**[K04.1–15](K04.md) als Konzept abgenommen.** [Stadtbuch](K04-Stadtplan.html), [Ortsbuch](K04-Register.md), [Prüfprotokoll](K04-Pruefung.md) und [Roadmap bis M40](K04-Roadmap.md). [P20](P20.md) technisch und visuell geprüft. Altformate 1–4 und 258 Übergangsseiten bestanden. Sechs Nebenzugänge ohne sichere Übertragung. Drei Release-Rundgänge mit zwei Runden je Lauf, bis 974 ms Unterbrechung. Echter Kaltstart und persönliche F5/F6-Probe offen. P04.3 bleibt als Markttag erhalten.

**[P21a–b](P21-P22.md)** umgesetzt. F6 bei scenes/aschenfurt.tscn startet am Schiefen Dach. 252 Hüllen, vier Brücken, Höhen und Kronfeste. R01 und R02 mit drei Release-Läufen bestanden. Wehrgang per E an den Treppen. Vier Sekunden je Minute. Persönliche Orientierung und Bedienprobe offen.

**[P22a–b](P21-P22.md)** Acht Musterhäuser mit 43 Innenräumen und 118 Übergangsseiten. E für Übergänge, V für Riegel und K für den Prüfschlüssel. P/O speichern und laden nur die Raumprobe. R03 und Szenenprobe mit Prozessneustart bestanden. Persönliche Wegeprobe offen.

**Markttag · Schrittgeräusche.** Wiedergabe für Erde, Stein und Holz vorerst aus. Hörweite der Wachen unverändert. Godot-Tonprobe beim Gehen und Rennen stumm, Tür hörbar. 113 Markttag-Prüfungen und Bildvergleich bestanden.

**Stadtbild · Frühere Rückmeldung aus der Raumprobe.** Die Wirkung einer gewachsenen spätmittelalterlichen Stadt fehlte damals. Der F5-Markt wirkt zu glatt und aufgeräumt. In der F6-Probe liegen rund 6,2 m zwischen der Haustür B-001 und dem Rand der Gasse 05–06. Bei einer künftigen Gestaltungsprobe zuerst Straßenbreite, Hausabstände, Hofzugänge und sichtbare Nutzung im Aschenwinkel beurteilen. Keine Änderung am Stadtplan oder Freigabe weiterer Phasen.

A00 validiert. A01 bis A03 technisch und visuell geprüft. Schieferlicht verbindet Architektur aus A mit Lichtstimmung aus C. A04 umgesetzt und geprüft. A05 technisch abgeschlossen. Persönliche Grafikabnahme offen.

**[K01 · Sandbox und Gebäude](K01.md)** ist als Konzept abgeschlossen. [25 Hausprofile](K01-Stadt.md), [Beispielwege](K01-Wege.png), Zugangsrechte, Wahrnehmung und Prüfplan liegen vor. P04 setzt die 14 Obergeschosse und vier Keller mit angepassten Grundrissen um.

**[P00 · Gebäuderegeln](P00.md)** umgesetzt. Statische Daten für die Schmiede und Validator mit python tools/validate.py --rules prüfen. GUT 9.7.1 separat erprobt, keine zusätzliche Spielabhängigkeit.

**[P01 und P02 · Markttag](P01-P02.md)** umgesetzt und in Godot getestet. Beide Eingänge, sechs Übergänge, ein Tag mit Arbeit und Versorgung, drei Wege zum selben Barren, Schichtwechsel, Beobachtung und Rückgabe. Fehlgeschlagene Aktionen zeigen den Grund kurz in Rot. Persönliche K01-Wegeprobe offen.

**[K02.4 bis K02.6 · Schiefer & Glut](K02.md)** als regulärer 2,5D-Markttag umgesetzt und geprüft. Alle sechs Bereiche, Wanderer und Schmied. K öffnet die Anprobe. Q/R drehen die Kamera, das Mausrad zoomt. Offline-Galerie unter local-backup/qa/visual/LOWBORN_Markttag.html. Die persönliche Wegeprobe bleibt offen.

**[P03 · Spielstände](P03.md)** umgesetzt. P oder die Pause öffnet die Auswahl im Hauptspiel. Manuell und automatisch getrennt, zwei lokale Dateien je Platz. Bei einem Defekt bietet das Spiel die intakte Sicherung an. Technische und visuelle Prüfung einschließlich Neustart, Schichtende und Beobachtung. Persönliche Probe offen.

**[P04 · Stadt und Rathaus](P04.md)** umgesetzt. Beide Rathauswege, Wachwechsel, alle 25 Häuser, 14 Obergeschosse, vier Keller und beide Tore technisch und visuell geprüft. Persönliche Probe ohne Wegbeschreibung offen.

**[P04.1 bis P04.3 · Eine gemeinsame Außenkarte](P04-Welt.md)** umgesetzt und in Godot geprüft. F5 öffnet die Stadt mit 25 Gebäuden, zwei Toren, Wehrgang, Feldern und Waldweg. Vom Brunnen zu Fuß nach Westen zum Rathaus, nach Osten zur Mühle. E an Türen, keine Straßenmenüs. Spielstände ab Version 4 speichern die Höhe am Tor. Ältere Stände werden übernommen. Die persönliche Wegeprobe bleibt offen.

**[K03](K03.md)** bleibt Konzeptbasis für Diebeshandlungen und T01–T16. Fünf Häuser, zehn und 40 Menschen sind interne Meilensteine. P04.4/P05 gehen in der neuen Roadmap auf.

- Q00 eingerichtet. Prüfergebnisse und Grenzen in docs/Q00.md. Die Freigabe zur öffentlichen Bereitstellung des geprüften Stands in Ruekan/projj liegt vor. Beim Fortsetzen immer zuerst Branch, Schreibrechte und tatsächlichen Remote-Stand prüfen. Bei leerem main im ursprünglichen geschützten Arbeitsordner liegt die Git-Arbeitskopie unter local-backup/q00-git. Keine zweite Historie eröffnen.
- Start über lowborn/project.godot in Godot 4.8. F5 öffnet scenes/markttag.tscn am Brunnen oder mit der Auswahl zum Fortsetzen. F6 bei scenes/day.tscn für 2D oder scenes/k02.tscn für den Stil- und Lichtvergleich. WASD oder Pfeile, E benutzen, H Hilfe und Pause. F6 bei scenes/a01.tscn bis scenes/a03.tscn für ältere Studien.
- A04 über F6 bei scenes/a04.tscn ansehen. Pfeile auf/ab wechseln die Gruppe, links/rechts das Motiv. Ende springt zu Audio, Leertaste spielt ab. Siehe docs/A04.md. Von 1.120 erstellten und technisch geprüften Einträgen sind 1.090 visuell geprüft und 30 Audio. Keine persönliche Abnahme. assets/production.json führt den Einzelstatus.
- Zentrale Prüfung mit python tools/validate.py --changed oder --all. Details in docs/QUALITY.md. Bei leerer lokaler Git-Historie entspricht --changed praktisch dem Gesamtlauf. Der Godot-MCP-Projektclient benötigt die lokale Konfiguration aus docs/ENVIRONMENT.md. Globale Einstellungen anderer Projekte erhalten.
- A05 mit python tools/validate.py --visual reproduzieren. Offline-Galerie unter local-backup/qa/visual/LOWBORN_A05.html. Ergebnisse und Grenzen in docs/A05.md. Im gleichen Ordner liegen die zehn aktuellen P02-Bilder.
