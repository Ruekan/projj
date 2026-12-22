# LOWBORN · Arbeitsübergabe und Abnahme bis 1.0

[Reihenfolge und Aufträge](RPG-Roadmap.md) · [Spielregeln](RPG-Spiel.md) · [Bisherige Tests](QUALITY.md) · [Ausgangsstand](P24-P38.md)

**Plan, kein Ergebnisprotokoll.** Die Gesamtfreigabe umfasst P39.0 bis P50c. Nur ein belegter Prüfstand weist den tatsächlichen Fortschritt aus.

## Arbeitskarte

### Erste Sitzung nach der Freigabe

1. Auftrag und Obergrenze aus der tatsächlichen Freigabe übernehmen. AGENTS, [STATE](STATE.md), die aktuelle Zeile der Roadmap, zugehörige G-Fälle und nur die benötigten Projektabschnitte lesen. Die freigegebene Obergrenze und noch offene Freigaben festhalten. Kein künstlicher Halt an einer Chatgrenze.
2. Aktiven Projektpfad und Git-Arbeitskopie unterscheiden. Lokale Änderungen, Branch, Remote, gemeinsame Basis und letzte geprüfte Version vergleichen. Bei leerer Git-Historie im Hauptverzeichnis die bestehende Kopie gemäß STATE abgleichen. Keine parallele Historie. Änderungen anderer erhalten. Keine Umgebungs- oder Rechteänderungen.
3. **Start P39.0.** Zuerst eine getrennte Vergleichskopie des aktuellen Windows-Pakets und ein leeres Profil erstellen. Ausgangspunkt Ende P38 ist `45f22d7`, bisheriger SHA-256-Anfang der Datendatei `92812e042fee`. Bei neuerem Stand erst Unterschiede feststellen. Kein Zurücksetzen auf diesen historischen Wert. Programmdateien und persönliche Stände getrennt halten.
4. Eine kleine Prüftabelle je Auftrag führen. Jeweils **geplant → umgesetzt → automatisch geprüft → selbst gesichtet → integriert** mit Versionskennung. Fehlende Pflichtbelege bleiben **offen** oder **blockiert**. Persönlich angenommen ist eine eigene Angabe. Keine Abnahme aus Schweigen, Anzahl der Tests oder Fertigstellung einer Datei ableiten.
5. Als erstes Ergebnis von P39.0 einen Vergleich der realen Zustände liefern. Die 63 Lose gegen [Baubuch](K04-Register.md) und [Stadtdaten](../data/k04/city.json), jede P38-Pflicht gegen einen überprüfbaren Spielvorgang und die [K04-Matrix](K04-Roadmap.md) gegen vorhandene Belege halten. Bei offenen Altpflichten eine kleine reproduzierbare Probe vor der Korrektur anlegen. Fehlende Belege und bestätigte Fehler separat zählen.

### Vorgehen je Auftrag

| Schritt | Der Hauptagent übernimmt |
|---|---|
| Ausgangslage | Spielerziel, betroffene IDs, Vorgängerversion, kleinsten erfolgreichen Weg und einen misslingenden Gegenlauf festlegen. Bei neuen Funktionen auch den bisher fehlenden Übergang zeigen. |
| Ausarbeitung | Erst eine vollständige Handlung in einem realen Haus, dann Variante, Störung und Übertragung auf die vorgesehenen Rollen oder Blöcke. Keine separate Regelwelt für die Probe. |
| Umsetzung | Definition, Simulation und Darstellung nacheinander verbinden. Bei geänderten Daten zuerst Einleseweg und Vergleichskopie. Eingabe, Rückmeldung, H-Hilfe, Beleg und Speichern gehören zur Funktion. |
| Kontrolle | Neuer Fall und Gegenprobe, betroffene alte Regeln, echte Eingaben, Speichern und Laden, benachbarte Systeme, sichtbare Änderung in Bildern prüfen. Ersten abweichenden Schritt isolieren. Nach Korrektur die ursprüngliche Eingabefolge wiederholen. |
| Abschluss | Eigene Pfade prüfen, sensible Daten, Herkunft und Lizenzen kontrollieren. Kleiner Commit gemäß AGENTS. Phasenstand gemäß bestehender Projektregel sichern und vergleichen. Keine Veröffentlichung der Windows-Dateien. Bei einer roten Pflichtprobe keinen grünen Phasenabschluss eintragen. |
| Fortsetzung | Den folgenden freigegebenen Schritt selbst aufnehmen. Sperrt ein Defekt den nächsten Vorgang, zunächst Ursache und Gegenlauf bearbeiten. Unabhängige Vorarbeiten mit getrenntem Ergebnis sind möglich. Abhängige Ergebnisse bleiben offen. |

**Vorlage für die spätere Fortschrittsnotiz.** Die letzte Karte knapp in STATE verlinken. Große Protokolle und persönliche Daten bleiben lokal. Im Bericht genügt die folgende Struktur.

```text
Freigegebener Umfang / Grenze
Auftrag / Block / konkrete IDs / vorheriger gesicherter Stand
Status / korrigierter Befund / bewusst gewählte Vorgabe
Startprofil / Zeit / Eingaben / erwartete Folge / Beobachtung
Prüffälle und Ergebnisse / Sichtung / ausgelassene oder blockierte Pflicht
Revision / Paketkennung / lokale Belege / sichere Rückkehr
Nächster freigegebener Schritt / erster offener Fehler / nötige Entscheidung
Persönliche Abnahme getrennt
```

**Wiedereinstieg.** Stand und Karte abgleichen, letzten kurzen Erfolgsweg und zuletzt offenen Gegenlauf wiederholen. Bei Widerspruch zählt die belegte Revision. Fehlende Nachweise nachholen, gültige Arbeit behalten. Keine Routinefrage nach Bezeichnungen, Anordnung, Testdaten oder der nächsten Zeile. Nur bei nicht ersetzbarer Autorisierung, echter Unvereinbarkeit oder fehlender notwendiger Ressource den verbleibenden Bedarf gebündelt benennen.

## Anschluss an das bestehende Spiel

| Bereich | Zuerst prüfen | Wo die Regel umgesetzt wird |
|---|---|---|
| Dinge und Ausrüstung | `lowborn/game/alltag/stock.gd`, `lowborn/game/alltag/alltag.gd`, `access.gd` | Instanz, Behälter und Reservierung im Alltag. Menüs zeigen Folgen und senden eine Absicht. Stücke niemals in der Ansicht kopieren. |
| Handel und Verbrauch | `lowborn/game/alltag/trade.gd`, `supply.gd` | Ein Auftrag und seine Gegenbuchung. Händlerbestand, Privatgeld, Leihgabe und Ankauf getrennt. |
| Welt und Lernschritte | `lowborn/game/freies_leben.gd`, `umfeld.gd`, `city_life.gd`, `city_footwork.gd` | Gemeinsame Zeitachse und lokale Fakten. Erweiterungen für Lernen und Beziehungen mit gespeicherten IDs an dieselbe Handlung binden. |
| Zugang, Beweise und Folgen | `lowborn/game/wache/`, `lowborn/rules/viertel.gd` | Zugang nach Recht und aktuellem Zustand. Wahrnehmung erzeugt Hinweise, Zustellung aktualisiert Empfängerwissen, Gericht entscheidet je Fall. |
| Eingabe und Bild | `lowborn/scenes/frei.gd`, `frei_hud.gd`, `stadtvolk.gd`, `hausrat.gd` | Derselbe Aktionskatalog für Maus, Tastatur und Hilfe. Modell, Kleidung, Animation und Anzeigen lesen den Zustand. Kamera und Stummschaltung haben keine Beweiswirkung. |
| Speicher | `lowborn/game/frei_save.gd`, `life_save.gd`, `city_save.gd`, `save_store.gd` | Spielerprofil, Weltschema, zwei gültige Generationen, geprüfte Migration und getrennte Altleser. Nie bloß eine Versionsnummer erhöhen. |

**Verträge.** Windows und Godot 4.8, statisch typisiertes GDScript, offline, keine Laufzeit-KI. Stabile IDs für Personen, Plätze, Dinge, Gesprächsereignisse, Beweise und Buchungen. Bewegungen und Entscheidungen bleiben von Zoom, Tageswechsel, Aufteilung der Stadt und Szenenwechsel unabhängig. [Reihenfolge gleicher Zeitpunkte](K04-Technik.md) einhalten. Bei simultanem Abbruch und Übergabe gewinnt der Abbruch. Jede abgeschlossene Übergabe ist wiederholungssicher.

**Migration.** Die frühe Tasche in P39b nutzt bestehende Stücke. Bereits vor der ersten gespeicherten Erweiterung eine Kopie von `aschenfurt.frei.1` mit leerer Tasche, laufendem Griff, Leihe, offenem Handel, Mietfach und Haftfrist in getrennten Fällen sichern. Beim Übergang zu Instanzen stabile Zuordnung samt Herkunft dokumentieren. Unbekannte Zuordnungen sperren die Übernahme, lassen den Altstand unberührt und benennen das Problem. Bei 1–4 des Markttags immer die bisherigen Leser und den [P20-Vertrag](P20.md) mit den sechs ungeklärten Nebenzugängen beachten. F5 und die F6-Proben behalten ihre eigenen Zugänge und Speicherfamilien.

## Spielprüfungen

Die G-Fälle ergänzen die alten Prüfungen. Bei der ersten zugehörigen Etappe nur die bereits fälligen Teile prüfen und die verbleibenden Teilfälle ausweisen. Ein später abhängiger Teil ist keine bestandene Prüfung. Vor P50c muss jeder Fall einschließlich der Gegenläufe am vollständigen Kandidaten belegt sein.

| Fall | Aufbau und Handlung | Gegenprobe und erwartetes Ergebnis |
|---|---|---|
| G01 · Eigentum | B-001, zwei gleiche Brote aus Kauf und Diebstahl, eine reservierte Leihgabe. Teilen, übertragen, stapeln, abbrechen, doppelt bestätigen und laden. | Getrennte Herkunft, nachweisbare Menge und genau ein Träger je Stück. Keine verschachtelte Behälterschleife, kein Verlust bei vollem Ziel. |
| G02 · Körper | Sieben Last mit und ohne Ranzen, fünf Last Eisen, Laterne, Sohlen, Gugel und sichtbarer Ring. Wechsel bei Drehung, Treppe und Lastgrenze. | Bei dieser Vorlast kein Barren ohne angelegten Ranzen und zwei freie Hände. Mit Ranzen zwölf von 13. Nach Ablegen stimmen Körper, freie Hände, Reize und Kapazität. Keine Unsichtbarkeit durch Kleidung. |
| G03 · Handwerk | Verschlissene Schuhe selbst flicken und im Gegenlauf Handwerker bezahlen. Abbruch vor Verbrauch, fehlender Lederrest, ausbleibender Dienst, Laden vor Abholung. | Material, Zustand und Lohn je einmal. Kein Fortschritt aus Reparieren intakter Schuhe, keine Bereinigung der Herkunft durch Kombination. |
| G04 · Welt | B-001 und B-109. Tisch, zwei Fächer, Boden und Ebene, Sitzplatz, Versteck, Lesestoff, Schlaf, Fenster und Mietende. | Nur erreichbares Ziel benutzbar. Inhalt bleibt bis zur Handlung verborgen. Freier Rückweg nach Platzierung und Laden, abgelegte und verwahrte Stücke bleiben eindeutig. |
| G05 · Kreislauf | Geldbeutel vor Lohn, nach Zahlung und nach Einkauf prüfen. Bedarfsgesicherte Reihe mit mindestens 41 Lasten und 21 Briefen über reale Folgetage. | Kassenstand vor und nach jeder Buchung. Im Mangelzweig kein unbezahlter Auftrag, im finanzierten Zweig kein dauerhaft leeres Angebot. Kein Geld allein durch Zeit oder Laden. |
| G06 · Versorgung | Null Kupfer, Erschöpfung, leerer Stand, abwesende Ausgabehilfe und Entlassung. Vergleiche Kaufen, Nehmen, Verzicht und Suppe. | Ein Laib kann nur einmal abgehen. Bei null Geld bleiben Wasser, Essen, Schlaf und spätere bezahlte Arbeit erreichbar. Ausfall und Ersatz haben Kosten, Zeitpunkt und Ort. |
| G07 · Lernen | Gleiche Startlage früh und nach drei verschiedenen Gelegenheiten. Unterricht einmal bezahlt, einmal über Gefallen. Jeder Attributwirkung einen Gegenlauf ohne Verbesserung gegenüberstellen. | Keine Übung aus wiederholter Quittung oder neu geladenem Erfolg. Fähigkeit ändert eine erkennbare Wahl. Alle fünf Attribute und sieben Fähigkeiten einzeln belegen. |
| G08 · Sozialleben | Annet, Luz und Tilo sowie Fenna und Mira. Zusagen erfüllen, brechen, reparieren. Handel ablehnen, Geschenk, Gerücht, Unterricht und Kredit prüfen. | Nur Beteiligte und tatsächlich Informierte reagieren. Ein leeres Angebot zählt nie als Verkauf. Keine Endlosschleife für Geld oder Vertrauen. Hilfe bei Armut bleibt. |
| G09 · Öffentlichkeit | Gleiche Person in Arbeitskleidung, sauberem Rock, Gugel und mit Ring bei Tilo und am Hoftor. Lüge, Bestechungsversuch, fremder Zeuge, verspätete Meldung. | Erlaubnis, persönliche Haltung und Beweislage bleiben getrennt. Kein Urteil aufgrund von Ruf oder Kleidung. Ablehnung hat einen sichtbaren Grund oder bleibt als Unsicherheit kenntlich. |
| G10 · Zugriff | 3,8 m Zielwahl und 1,65 m Griff jeweils beiderseits und auf der Grenze prüfen. Bewegung, freie Hände, Unruhe 100, Pause/Hilfe, Licht, Schlüssel, Werkzeug, Frist und Abbruch. | Tab und automatische Auswahl getrennt testen. Bei 1,65 m ist der Griff erreichbar, bei 1,66 m gesperrt. Kein Wechsel auf Raumanker oder andere Person nach einer Minute. F genau einmal, Esc ohne Beute. |
| G11 · Folgen | Gewöhnlicher Silberring bei Fenna und Hedwigs Wappenring in getrennten Ständen. Meldung vor/nach Übergabe, verschlossene Route, Sichergestelltes und zweiter Zeuge nach Haft. | Testkassen aus S02/T12, je Stück einmaliger Träger. Kein Einbruchsnachweis allein aus dem Angebot. Eine Sanktion, rechtmäßige Rückgabe, erreichbarer Heimweg. |
| G12 · Stadt | Pro Haus Normalfall und Störung, pro Viertel früher und vorbereiteter Weg, Tag/Nacht, gesperrte Brücke, beide Burgtore einzeln, König und Rat ohne Spieler. | Ort, Konflikt, Dienst, Gegenstand, Zugang, Konsequenz und Folgetag je ID belegt. Bei Marktandrang keine gestapelten Körper, doppelten Bewohner oder blockierten Pflichtwege. |
| G13 · Langzeitziele | Zwei Figuren mit ähnlichem Geld und verschiedener Geschichte. Je ein früher und später Versuch, Wohnung, verlorener Kontakt, Ausrüstung, Vermögensverlust, Neustart aus Kopie. | Für jedes der vier Vorhaben bleiben nach Erfolg eine echte Wahl und nach Verlust ein Wiederaufbau. Mindestens zwei unterschiedliche erreichbare Handlungen durch Wissen oder Beziehung belegen. Keine unbekannten Tatsachen im Notizbuch. |
| G14 · Bedienung | Jeweils nur Tastatur und nur Maus für die Menüs, umbelegte Tasten, UI-Skalierung 100/125/150 %, 1280×720, 1920×1080 und 3840×2160 soweit verfügbar. Nacht, hohe Last und Stummschaltung. | Kein abgeschnittener Pflichttext, kein Aktionsverlust, kein vorausgewählter gefährlicher Abschluss. Hinweise haben Wort oder Symbol. Hilfe kehrt zum Ziel zurück. Eigene Schritte aus, Reaktionen identisch. |
| G15 · Fortsetzen | Neuanlage, manuell und automatisch speichern, beschädigte jüngste Generation, abgebrochener Schreibvorgang, Laden am Tor, im Versuch und eine Minute vor Freilassung. | Zweite Generation, alter Modus, unveränderte Originale und klare Erklärung bei Inkompatibilität. Nach Prozesswechsel identischer Verlauf, keine zweite Zahlung oder Freilassung. |
| G16 · Auslieferung | Auslieferungsordner ohne Editor und Netz, frischer Nutzerpfad mit Leerzeichen und Umlauten, Aktualisierung aus Vergleichskopie, Rückkehr zum alten Programm. | Korrekte Datenversion, keine Testtasten, alle benötigten Dateien, deutsche Anleitung, Lizenzen und Fehlerliste. Bekannter Stand weiter spielbar. Kennungen von Test und Übergabe stimmen überein. |

## Wann welche Prüfung greift

Die [ursprünglichen Zeilen und V01–V25](K04-Roadmap.md), [T01–T16](K03-Pruefung.md) und [S01–S06](K04-Spiel.md) enthalten die einzelnen Bedingungen. Diese Übersicht nennt die zuständigen Aufträge für Wiederholungen und die zusätzlichen Proben. Jede einzelne ID bekommt im Laufprotokoll eine Zeile mit Versionskennung, Profil, Eingabe, Soll, Ist, Beleg und offenem Rest. Ein Gruppenergebnis reicht dafür nicht.

| Bisheriges Ziel | Erneut prüfen bei | Ergänzung |
|---|---|---|
| V01–V05 · Anfang, Rückschlag, Morgen und Aufstieg | P39.0–c, P42, P45, P48 | R07/R08/R10/R13, T11/T13–T15, S01/S04, G01/G06–G08/G13 |
| V06–V09 · Reichweite, Herrschaft und Alltag | P39.0, P43, P47 | R01/R04/R05/R12/R17, T02, S06, G04/G12 |
| V10–V12 · Versorgung, Dienst und Sinne | P39a, P42–44, P46–47 | R09/R13, T04/T05/T11, S05/S06, G05/G06/G09/G10 |
| V13–V15 · Besitz, Zugang und Griff | P39b, P41, P43, P46 | T03/T06–T09, S01/S03, G01–G04/G10 |
| V16–V18 · Fahndung, Absatz und Recht | P44–46 | T10–T13, S02/S04, G08/G09/G11 |
| V19–V23 · Altdaten, Leistung, Bild, Dauer und Paket | P39b–e, bei jeder Formatänderung, P47, P49 | R02/R04/R06/R14–R16, T01/T15/T16, G12/G14–G16 |
| V24 · Persönliches Urteil | P37 und M40 dokumentieren, P50d getrennt vorlegen | R11/R17 intern wiederholen. Keine stellvertretende Annahme. |
| V25 · Mehrere Wege | P39.0, P43, P46–47 | R03, T03, S01/S03, G02/G04/G10 |

In M40 alle bisherigen technischen Nachweise auf der Vergleichsfassung zusammenführen. Neue G-Fälle dort nur für bereits eingeführte Handlungen ausführen, alle übrigen als geplant ausweisen. In P50a–c **alle** Anforderungen für die gesamte Fassung prüfen. Persönliche Urteile bis zur Rückmeldung offen lassen.

### Die sechs Verläufe als Gegenprobe

Jeweils vom selben gesicherten Anfang abzweigen. Die folgenden Merkmale helfen, Verwechslungen zu finden. Weitere Äste, Personen, Zeiten und Kassen im Original bleiben verbindlich. Testwerte in isolierten Aufbauten festhalten. Abweichende Live-Verhältnisse zusätzlich untersuchen, ohne die Referenz still zu verändern.

| Verlauf | Entscheidender Unterschied |
|---|---|
| S01.window | B-051, Fenster nur prüfen oder Riegel versetzen. Lenz bemerkt bei der Kontrolle um 12:40 nur eine reale Änderung. Um 22:15 Licht und Dunkelheit vergleichen. |
| S02.ring | Je Lauf nur ein Wappenring. Otto behält 28 − 20 = 8 K, Mira 26 − 12 = 14 K. Warnung erst nach Botengang. T12 separat mit Fennas gewöhnlichem Ring und 18 − 14 = 4 K. |
| S03.key | B-054 um 18:30. Bei Lenz Geld, Schlüssel oder Abbruch wählen. Tilos Blick, offene oder erneut verriegelte Hintertür B-052 und tatsächlichen Ersatzweg vergleichen. |
| S04.failure | Festsetzung ohne Geld. Um 11:59 speichern, die Frist um 12:00 erreichen. Je Lauf genau eine Entlassung. Schlafen, Warten und Laden müssen dieselbe Quittung ergeben. |
| S05.light | Markt bei Tag und Straße bei Nacht, B-108 bei abwesender und schlafender Bewohnerin. Richtung hören, aufwachen, Bewegung sehen und Identität erkennen einzeln belegen. |
| S06.city | Tag 1 Kornkahn mit und ohne Annets Ersatzlast. Tag 2 Jost fehlt. Tag 3 Uta und Pera bei gesperrtem Tor mit und ohne Vorrat. Tag 4 Sana und Ivo regulär. Jeder ausgefallene Weg hat eine nachprüfbare Folge. |

### Dauer, Spielweisen und Leistungsvertrag

- **R13.** Arm, legale Arbeit, kleiner Diebstahl, riskanter Zugriff bei der Oberschicht und wiederholte Haft. Je sieben Tage ab regulärem Morgen, verspätetem Beginn und unterbrochener Versorgung. Diese 15 Partien erhalten feste Ausgangsdaten. Pro Tag Zeit, Ertrag nach Kosten, Mahlzeiten, Ruhe, Haft, Verlust, beobachtete Alternative und nächsten erreichbaren Ausweg auswerten. Kein erzwungener Beruf. Eine stets überlegene Handlung über Risiko, Weg und Ertrag hinweg ist ein Balancebefund.
- **R15.** 7, 30 und 100 Tage je ohne Eingriff, mit Diebstahl und mittellos. Für vergleichbare Zeitabschnitte dieselben fälligen Vorgänge bei 1×, 12×, Schlaf und Wiederaufnahme prüfen. Jede Abweichung durch eine echte Handlung wie Erholung im Bett gesondert begründen. Bei Störungen einen zweiten Lauf ohne Störung danebenstellen. An jedem Kontrolltag Waren, Geld, Dienste, Hunger, Fallfristen, Wissenswege und Speicher prüfen. Jeweils in die Welt zurückkehren, eine Person verfolgen und eine Handlung abschließen. Für P50 außerdem die [Wirtschaftsläufe](QUALITY.md) bis 365 Tage mit mehreren festen Ausgangswerten je passendem Profil ausführen. Kein solcher Bilanzlauf ersetzt die begehbare Probe.
- **R14.** 8 Viertel × 2 Tageszeiten × 4 Winkel ergeben 64 Ansichten, je mit beiden Zoomgrenzen. Bewegte Übergänge und Innenräume zusätzlich ansehen. Die 30 Tonpositionen samt Stummschaltung, Richtungswechsel, Untertiteln oder sichtbaren Hinweisen dokumentieren. Ein Bild belegt weder Geräusch noch flüssige Bewegung.
- **R02/R04.** Maßgeblich sind [Messverfahren, Gerät und Rohzeiten](K04-Technik.md). Windows-Release, 1080p, ungekappt, fünf neue Prozesse, erster nach dokumentiertem Neustart. Bis steuerbar kalt ≤ 8 s, warm ≤ 3 s. Keinen Nutzerrechner selbst neu starten. Ohne belegten Kaltstart bleibt der Wert offen. Dreimal zehn Minuten gleiche Strecke. Bildzeiten p95 ≤ 16,7 ms, p99 ≤ 33,3 ms, Spitze ≤ 100 ms. Arbeitssatz ≤ 2 GiB, Grafik ≤ 2,5 GiB, warmes Wachstum nach fünf Runden < 5 %.
- **Stadt unter Last.** Alle 420 Personen erhalten, 64 vollständig in der Nähe simulieren, bis 80 sichtbar einschließlich Spieler. Am Markt 20, 40, 80 und erzwungene 100 testen. 1.000 Wege bei gesperrtem Tor, p95 ≤ 2 ms je Anfrage, höchstens 4 ms je Bild für Wege, kein Auftrag länger als 1 s unentschieden. Bei 12× über zehn Spielstunden höchstens 5 % Rückstand. Acht Stunden Schlaf ≤ 2 s.
- **T15/T16.** Zwei Generationen pro Platz nach 100 Tagen. Je Generation ≤ 8 MiB, Laden ≤ 3 s, bestätigtes Schreiben ≤ 1 s und dabei kein Spielbild über 100 ms. Älteres 128-KiB-Limit separat. Frühere Läufe und reine Bewohnerproben sind Vergleichswerte. Ein fehlender Messkanal bleibt offen.

### Bestehende Werkzeuge und noch zu bauende Prüfungen

| Heute vorhandener Einstieg | Zweck und Grenze |
|---|---|
| `python tools/validate.py --changed` und `python tools/validate.py --planning --selftest` | Änderungen, Stadtvertrag und absichtlich beschädigte Gegenbeispiele. Nach Regeländerungen auch betroffene alte Proben gemäß [QUALITY](QUALITY.md). |
| `python tools/validate.py --godot --visual` und bei Grafik `python tools/validate.py --assets` | Alte Spielwege, Bilder und Herkunft. Bilder selbst ansehen. Keine automatische Übernahme neuer Referenzen. |
| `python tools/viertel_export.py` und `python tools/frei_qa.py` | Stadtzuschnitt, Regeln, Bewohner, Räume, neue und alte Weltstände nach verfügbarer Abdeckung. Der Lauf mit `--headless` lässt die Bildprobe aus. |
| `python tools/frei_wege.py --pack <Pfad-zur-Aschenfurt.pck>` | Beide vorhandenen Tastaturwege mit isoliertem Profil am angegebenen Paket. Kennung vergleichen. Für neue Handlungen zusätzliche Wege anlegen. |
| `python tools/rpg_rundgang.py <Pfad-zur-neuen-PCK>` | Drei zehnminütige P21-Runden in der vollständigen Stadt am Windows-Paket. Dieselben Daten mit `--warm` für die gesonderte Messung des Speicherwachstums. |
| `python tools/frei_last.py` | Zehn Spielstunden als Ausgangsmessung. Ein separat gebauter Messstand ist kein Beleg für die Identität des Übergabepakets. |

Die tatsächlich ausgeführten Teilfälle, Eingabefolgen und Bilanzvergleiche stehen im [Prüfstand](P39-P50.md). Im jeweiligen Auftrag zuerst den fehlenden Nachweis ergänzen. Für Teilumfänge wie P39b die bereits ausführbaren Schritte belegen und die übrigen dem nächsten zuständigen Auftrag zuordnen. In P50 darf kein technischer Pflichtfall mehr ausstehen. Ein erfolgreiches vorhandenes Prüfprogramm bescheinigt keinen ungeprüften Fall. Nur eine Godot-Instanz gleichzeitig. Vergleiche mit eigenen, leeren Profilen, ohne das private Profil des Spielers zu öffnen.

## Übergabe und Fehlerbehandlung

1. **Sofort korrigieren.** Absturz, Datenverlust, unspielbare Eingabe, unerreichbarer Rückweg, Stillstand, doppelter Besitz, doppelte Strafe oder Ausfall der letzten Grundversorgung sperren die Übergabe. Dasselbe gilt für eine nicht erfüllte technische Pflicht. Den kleinsten Gegenfall sichern, Ursache beheben, angrenzende Abläufe prüfen und ursprünglich gescheiterten Lauf wiederholen.
2. **Vor dem Testkandidaten klären.** Missverständliche Bedienung, systematisch beste Wahl, widersprüchliches Wissen, verdeckte Figuren, unverständliche Folgen oder fehlende Ortsunterschiede mit einer zweiten Situation vergleichen. Kleine verbleibende Schönheitsfehler mit Ort, Auswirkung und Umgehung nennen. Keine pauschale Fertigmeldung nach Anzahl bestandener Tests.
3. **Ein Paket durch alle Prüfungen.** In P50a den Kandidaten aus festem Stand bauen und prüfen. In P50b den geprüften Inhalt in den Übergabeordner übernehmen, neu installieren und aktualisieren. Programm, Daten, Version und Prüfsummen vergleichen. Bei geändertem Spiel oder Paket den neuen Kandidaten erneut vollständig prüfen. In P50c aus genau diesem Ordner starten und den letzten Beleg anhängen. Vorversion und Sicherungsweg lokal erhalten.
4. **Was nur Menschen beurteilen können.** Erstkontakt ohne Hilfe, Lesbarkeit, Atmosphäre, Wunsch weiterzuspielen und Rückkehr nach einer Pause getrennt erfassen. Weitere Windows-Rechner und unbegleitete Erstspieler nur bei tatsächlicher Verfügbarkeit und passender Erlaubnis einbeziehen. Fehlende Fremdtests offen ausweisen. Sie begrenzen Aussagen zur breiten Veröffentlichung. Die lokale Testfassung braucht keine öffentliche Verteilung.
5. **Ein persönlicher Termin.** Startpunkt, Kennung, bekannte Grenzen und [freiwillige Testkarte](RPG-Spieltest.md) liefern. Alte persönliche Prüfungen nach Thema aufschlüsseln, ohne sie zur Pflichtarbeit des Spielers zu machen. In P50d frei spielen lassen. In P50e die Rückmeldung der getesteten Fassung zuordnen. Bei Änderungen bekannte Fehler und erneute Belege zusammenstellen. Nur ausdrücklich angenommene Versionen so bezeichnen.
