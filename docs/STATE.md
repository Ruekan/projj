# LOWBORN · 17.12.2026

A00 validiert. A01 und A02 sind technisch und visuell geprüft. Gewählt ist Schieferlicht mit Architektur aus A und Lichtstimmung aus C. Referenz art/a02/LOWBORN_A02_Schieferlicht.gif. Persönliche Sichtung der Kombination und Freigabe für A03 stehen aus. Keine Serienproduktion und kein Gameplay freigegeben.

- Q00 eingerichtet. Prüfergebnisse und Grenzen in docs/Q00.md. Die Freigabe zur öffentlichen Bereitstellung des geprüften Stands in Ruekan/projj liegt vor. Beim Fortsetzen immer zuerst Branch, Schreibrechte und tatsächlichen Remote-Stand prüfen. Bei leerem main im ursprünglichen geschützten Arbeitsordner liegt die Git-Arbeitskopie unter local-backup/q00-git. Keine zweite Historie eröffnen.
- Start über lowborn/project.godot in Godot 4.8. F5 öffnet Schieferlicht. 1/2/3 für Entwürfe, 4 für Kombination, Leertaste pausiert und R startet den Vergleich. F6 bei scenes/a01.tscn zeigt A01. Keine Spielersteuerung.
- assets/catalog.json enthält 1.090 visuelle und 30 Audio-Einträge einschließlich abgeleiteter Varianten. assets/production.json führt den Einzelstatus. 0 Serienassets abgenommen. A01 und A02 bleiben Studien.
- Zentrale Prüfung mit python tools/validate.py --changed oder --all. Details in docs/QUALITY.md. Bei leerer lokaler Git-Historie entspricht --changed praktisch dem Gesamtlauf. Der Godot-MCP-Projektclient benötigt die lokale Konfiguration aus docs/ENVIRONMENT.md. Globale Einstellungen anderer Projekte erhalten.
- Nächste Entscheidung ist die Freigabe von A03 als begrenzter Test für Lichtwechsel, Innenraum, Markt, drei NPCs, Kamera, Y-Sort, Kollision und Zugang.
