# LOWBORN · Architektur und Zielbild

## Laufender Stand P01, P02 und K02

[Markttag](P01-P02.md) bindet das Regelwerk aus P00 ein. In lowborn/game/ übersetzt smithy_map.gd die Anker in Pixel und enthält feste Hindernisse. travel.gd bewegt den Fußpunkt und hält Riegel und Positionen. day.gd verwaltet Minuten, Versorgung, Rechte, Transaktionen und die einzige Eisenmenge. watch.gd nutzt AStarGrid2D zur Suche und trennt gehörten Ort, letzte Sichtung und erkannte Tat. Die Skripte besitzen keine Szenenknoten. Unter lowborn/scenes/ bündelt day.gd Eingabe, Menüs und Ton. Die 2D-Fassung nutzt quarter.gd und day_hud.gd. Die [2,5D-Hauptszene](K02.md) verwendet k02/showcase.gd mit markttag_hud.gd und gemeinsamer Simulation. Nur k02.tscn aktiviert die Stil- und Lichtprobe. Die Raumgeometrie in k02/setting.gd entsteht beim ersten Besuch aus der Karte. 16 Einheiten entsprechen einem Meter auf der XZ-Ebene. Kamera und Ausblendungen betreffen allein die Darstellung. Alles wird pro Spielstart aufgebaut. Zustand über Raumwechsel bleibt im Speicher. Persistenz ist für P03 geplant.

## Ausbau
Godot 4.8, Windows, statisch typisiertes GDScript. Offline und lokalisierbar. Szenen für Präsentation und Eingabe, Simulation ohne UI, Custom Resources für statische Definitionen. Veränderlicher Zustand getrennt nach stabilen IDs. Keine pauschalen Autoloads.
- TimeSystem liefert geordnete Ereignisse auch bei Zeitsprüngen. ScheduleSystem wählt Ziele aus Regeln und Prioritäten. TileMapLayer, AStarGrid2D, Eingangsanker und getrennte Innenräume.
- InteractionSystem prüft Akteur, Ziel, Besitz, Eingaben, Dauer und Kosten. Abbruch gibt Reservierungen frei. Abschluss verbucht Effekte genau einmal. InventorySystem schützt Kapazität und Stapel. EconomySystem übernimmt Bestände, Preise und Geldflüsse.
- JobSystem und SkillSystem vergeben Erfahrung, NeedsSystem steuert Verbrauch und Erholung. PropertySystem prüft Miete, Zutritt und Möbelplätze. CrimeSystem erzeugt Beobachtungen. JusticeSystem verarbeitet belastbare Berichte. RelationshipSystem hält persönliche Werte unabhängig vom Stadtruf.
- SaveSystem mit Versionsnummer, Migrationen, temporärer Datei und Sicherung. Zustand einschließlich Uhr, geplanter Ereignisse und Zufallszustand speichern. Tests über deterministische Schritte, Integrationsfälle, Langzeitläufe und Save-Roundtrip.

## K01 · Anforderungen an die P-Phasen

Die beiden [Gebäudeproben](K01.md) setzen dieselben Schnittstellen voraus. [P00](P00.md) führt für die statischen Daten typisierte Godot-Ressourcen unter lowborn/rules/ ein. Site hält Room, Passage, Station und Grant in einer Textressource je Standort zusammen. Der Validator arbeitet ohne Szene und schreibt keine Zustände. Die folgenden veränderlichen Daten sind weiterhin geplant.

| Bereich | Stabile Definition | Veränderlicher Zustand |
| --- | --- | --- |
| Ort | Haus `buildings_05`, Ebene `05.eg`, Raum `05.eg.lager`, Zone, Schwellen, feste Hindernisse | Nutzer, bewegte Gegenstände, aktuelles Licht |
| Übergang | Tür `05.hof_lager` oder Treppe mit zwei Raum-IDs, Ankern auf beiden Seiten, Schlossgruppe und Ausstiegsregel | Offen, verriegelt, aktuelle Reservierung |
| Eigentum | Betrieb `betrieb.05`, Fach `05.lager.eisen`, zulässige Tätigkeiten und Schlüsselgruppen | Eigentümer, Träger oder Lagerort, Herkunft, anvertraute Menge, Rückgabepunkt |
| Berechtigung | Rolle, Raum, Handlung, gegebenenfalls Ziel oder Gegenstand | Person, Gültigkeitsintervall, ausgeliehener Schlüssel, Widerruf, ausstehende Rückgabe |
| Beobachtung | Sichtblocker, Schallwege, Lichtquellen und Oberflächen | Zeuge, Zeit, Ort, Reiz, letzter Sichtkontakt, erkannte Person soweit bekannt, Tat und Meldestatus |

- **Wege** · Ein Übergang besitzt genau einen gemeinsamen Türzustand für beide Seiten. Innerhalb einer Ebene führt der Weg über das Raster, zwischen Ebenen über verknüpfte Anker. Bei einer verschlossenen Tür kann ein NPC warten, erneut planen oder ein erreichbares Ersatzziel wählen. Keine Teleportation durch eine gesperrte Schwelle. Räume dürfen aus der Darstellung verschwinden, ohne den Zustand zurückzusetzen.
- **Handlungen** · PropertySystem ermittelt getrennt, was physisch möglich und was erlaubt ist. InteractionSystem zeigt Konsequenzen vor dem Start und prüft beim Abschluss Zeit, Eigentum und Reservierung erneut. Ein unbefugter Versuch braucht eine bewusste Eingabe. Ein Zeitsprung über das Schichtende darf einen erlaubten Vorgang nicht still in eine Straftat umwandeln. Angefangene Rückgaben bleiben möglich.
- **Waren** · Der Barren aus `raw_09` ist ein Warentyp. Eine konkrete Teilmenge hat genau einen Ort und einen Eigentümer. Wechsel von Lager zu Träger entfernt dieselbe Menge aus dem verfügbaren Bestand. Anvertraute und gestohlene Ware bleibt von eigener Ware getrennt, auch beim Aufteilen und Stapeln. Kauf, Transport, Ablage und Verkauf verwenden dieselbe Bestandsführung. Eine Transaktions-ID schützt bei Abbruch, Zeitsprung und Laden vor einer zweiten Auszahlung.
- **Wahrnehmung** · Sicht wird gegen Raumgeometrie, Türzustand und Beleuchtung geprüft. Schall folgt den Raumverbindungen mit Dämpfung. Eine geschlossene Tür sperrt den Blick, eine offene Treppe kann Schall weiterleiten. Verdeckungen für die Kamera ändern keine Spielregeln. Verdacht gehört zum jeweiligen NPC. Erst ein übermittelter Bericht wird Wissen der Wache.
- **Speichern** · Zusätzlich zu aktiven Orten auch Schlüssel, Leihgaben, Reservierungen, Zugangsdauer, betroffene Warenstapel, Ziele abwesender NPCs, Wahrnehmung und noch nicht verbuchte Meldungen sichern. Fällige Ereignisse in gleicher Reihenfolge wie bei normalen Zeitschritten abarbeiten. Bei gleicher Zeit endet eine befristete Erlaubnis vor der Prüfung einer neuen Entnahme. Die letzte Rückgabemöglichkeit bleibt bestehen.
