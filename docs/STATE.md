# LOWBORN · 17.12.2026

A00 validiert. A01 bis A03 technisch und visuell geprüft. Gewählt ist Schieferlicht mit Architektur aus A und Lichtstimmung aus C. A03 ist als begehbare Grafikstudie umgesetzt. Die persönliche Abnahme steht aus. Keine Serienproduktion und kein Gameplay freigegeben.

- Q00 eingerichtet. Prüfergebnisse und Grenzen in docs/Q00.md. Die Freigabe zur öffentlichen Bereitstellung des geprüften Stands in Ruekan/projj liegt vor. Beim Fortsetzen immer zuerst Branch, Schreibrechte und tatsächlichen Remote-Stand prüfen. Bei leerem main im ursprünglichen geschützten Arbeitsordner liegt die Git-Arbeitskopie unter local-backup/q00-git. Keine zweite Historie eröffnen.
- Start über lowborn/project.godot in Godot 4.8. F5 öffnet den Markt. WASD oder Pfeile, E für die Schmiedetür, T für Licht, R zum Zurücksetzen. F6 bei scenes/a01.tscn oder scenes/a02.tscn für ältere Studien. Bedienung und Prüfweg in docs/A03.md.
- assets/catalog.json enthält 1.090 visuelle und 30 Audio-Einträge einschließlich abgeleiteter Varianten. assets/production.json führt den Einzelstatus. 0 Serienassets abgenommen. A01 bis A03 bleiben Studien.
- Zentrale Prüfung mit python tools/validate.py --changed oder --all. Details in docs/QUALITY.md. Bei leerer lokaler Git-Historie entspricht --changed praktisch dem Gesamtlauf. Der Godot-MCP-Projektclient benötigt die lokale Konfiguration aus docs/ENVIRONMENT.md. Globale Einstellungen anderer Projekte erhalten.
- Nächste Entscheidung nach persönlicher Sichtung von A03 ist die Freigabe für A04.
