# LOWBORN · 17.12.2026

A00 validiert. A01 bis A03 technisch und visuell geprüft. Schieferlicht verbindet Architektur aus A mit Lichtstimmung aus C. A04 umgesetzt und geprüft. Persönliche Abnahme, A05 und Gameplay stehen aus.

- Q00 eingerichtet. Prüfergebnisse und Grenzen in docs/Q00.md. Die Freigabe zur öffentlichen Bereitstellung des geprüften Stands in Ruekan/projj liegt vor. Beim Fortsetzen immer zuerst Branch, Schreibrechte und tatsächlichen Remote-Stand prüfen. Bei leerem main im ursprünglichen geschützten Arbeitsordner liegt die Git-Arbeitskopie unter local-backup/q00-git. Keine zweite Historie eröffnen.
- Start über lowborn/project.godot in Godot 4.8. F5 öffnet den Markt. WASD oder Pfeile, E für die Schmiedetür, T für Licht, R zum Zurücksetzen. F6 bei scenes/a01.tscn oder scenes/a02.tscn für ältere Studien. Bedienung und Prüfweg in docs/A03.md.
- A04 über F6 bei scenes/a04.tscn ansehen. Pfeile auf/ab wechseln die Gruppe, links/rechts das Motiv. Ende springt zu Audio, Leertaste spielt ab. Siehe docs/A04.md. Von 1.120 erstellten und technisch geprüften Einträgen sind 1.090 visuell geprüft und 30 Audio. Keine persönliche Abnahme. assets/production.json führt den Einzelstatus.
- Zentrale Prüfung mit python tools/validate.py --changed oder --all. Details in docs/QUALITY.md. Bei leerer lokaler Git-Historie entspricht --changed praktisch dem Gesamtlauf. Der Godot-MCP-Projektclient benötigt die lokale Konfiguration aus docs/ENVIRONMENT.md. Globale Einstellungen anderer Projekte erhalten.
- Nächste Entscheidung ist die Freigabe der Gesamtprüfung A05. Bis dahin die separate Marktstudie als Startszene behalten.
