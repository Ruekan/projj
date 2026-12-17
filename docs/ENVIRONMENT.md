# Entwicklungsumgebung · 17.12.2026
Godot-Projekt im Unterordner lowborn. Godot 4.8.stable.official.6b1d9928d, Git 2.51.0, Python 3.11.9, Node 22.18.0. Das Prüfprofil sucht Godot über GODOT_BIN, PATH oder den Desktop. Projektbezogene Windows-Schutzregeln respektieren.

## Start und Prüfung

Für die A04-Serie in Godot scenes/a04.tscn auswählen und F6 drücken. Zum Ansehen reichen die eingecheckten Daten. Die separaten Werkzeuge für die Neuerzeugung stehen in [A04.md](A04.md).

In Godot lowborn/project.godot importieren und F5 drücken. A03 startet auf dem Markt bei 248 × 168 Pixeln mit vierfacher Fenstergröße und Nearest. WASD oder Pfeile bewegen die Figur. E am Eingang wechselt zwischen Markt und Schmiede, T wechselt die Lichtphase und R setzt die Ansicht zurück. Details in [A03.md](A03.md). Über F6 in scenes/a01.tscn oder scenes/a02.tscn die alten Studien einzeln starten. In A02 zeigen 1/2/3 die Entwürfe und 4 die Kombination. Pfeile wechseln den Stil, Leertaste pausiert und R startet die Automatik.

Im Repository ausführen
```powershell
python tools/validate.py --quick --assets
python tools/validate.py --all
```
Abweichende Installation mit --godot-bin und absolutem EXE-Pfad angeben. Ergebnisprofile in docs/QUALITY.md. Das ältere tools/check_a01.py bleibt für A01 und den einfachen Lesetest erhalten. Nur für dessen --mcp-Lauf den normalen Editor vorher schließen.

## Lokale MCP-Werkzeuge
- OpenPixel 2.1.0, %LOCALAPPDATA%\Programs\OpenPixel\resources\core\openpixel.exe mit --mcp. Konfiguration beibehalten, bei Neuinstallation tatsächlichen Pfad über Agents ermitteln. https://openpixel.dev/agents/codex
- Godot MCP Toolkit 1.0.0 aus lokaler MIT-Kopie von NPGameDev inklusive Lizenz unter lowborn/addons/godot_mcp_toolkit. Die Plugin-Doku gibt Tests bis 4.7 an. npm-Brücke @npgamedev/godot-mcp-server 1.1.2 aus lokalem Cache. Authentifizierung, Projektnamen und Szenenbaum unter 4.8 erfolgreich getestet. Vor Update API-Kompatibilität erneut testen. https://github.com/NPGameDev/godot-mcp-toolkit
- lowborn/.mcp.json ist maschinenspezifisch und von Git ausgeschlossen. Für eine neue Installation dort node als command, den absoluten Pfad zum installierten dist/index.js als einziges args-Element und unter env die Werte GODOT_MCP_CONFIG_VERSION = "1" sowie GODOT_MCP_PROJECT_PATH = absoluter Godot-Projektordner setzen. Der Test verwendet die beim Paket installierte MCP-SDK. Keine Tokens kopieren.
- Die eingebaute Chat-Verbindung wurde mit dem übergeordneten Arbeitsordner gestartet und fand dort keine Registry. Nur in Clients, die .mcp.json laden, greift die lokale Datei direkt. Für den Desktop-Connector muss dessen Prozess den Godot-Ordner als Arbeitsverzeichnis oder GODOT_MCP_PROJECT_PATH erhalten und der reguläre Editor laufen. Das separate Prüfprofil lässt sich unabhängig davon verwenden.

## MCP für LOWBORN
Bei geöffnetem LOWBORN-Editor aus der Repository-Wurzel `node tools/godot_mcp.cjs scene_get_tree` verwenden. Der Client setzt Arbeitsverzeichnis und Projektpfad nur für den Kindprozess auf lowborn und prüft vor dem Aufruf den Projektnamen. Der normale Modus ist lesend. Vor Schreibaufrufen den lokalen Zielpfad und die Editor-Identität prüfen. Für die automatisierte Prüfung python tools/validate.py --mcp verwenden. Sie arbeitet in einer temporären Kopie mit eigenem Projektnamen, zufälligen lokalen Ports, eigener Registry und frischem Token. Alternativ prüft `node tools/check_mcp.cjs` die geöffnete A01-Szene.

Für Parameter ein JSON-Objekt als zweites Argument oder per Standardeingabe mit dem Argument `-` übergeben. Schreibende Aufrufe erfordern zusätzlich das dritte Argument `--write`. Eine geerbte Nur-Lese-Einstellung bleibt wirksam. In der temporären Projektkopie wurde über scene_create eine Testszene angelegt und auf der Festplatte geprüft. Die direkte Chat-Integration und globale Pfade anderer Projekte blieben unverändert.

## Arbeitsdateien
assets/catalog.json und docs/ sind gültig. art/a01/project_notes.json und art/a01/catalog.json enthalten nur den alten Notexport. assets/a01 außerhalb von lowborn enthält frühe Tests. Lokale Sicherung der ursprünglichen Projektdatei in local-backup/project.godot.before-a01. Keine dieser Sicherungen gehört ins Spiel.
