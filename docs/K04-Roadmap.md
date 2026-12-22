# K04.14 · Von der Bestandsprobe zum spielbaren Aschenfurt

[Zielbild](K04.md) · [Technik und Messgrenzen](K04-Technik.md) · [Gegenproben](K03-Pruefung.md) · [Papierfälle](K04-Spiel.md) · [genaue Baulose](K04-Register.md)

**Freigabegrenze.** K04.1–15 ist als Konzept abgenommen. [P20](P20.md), [P21a bis P22b](P21-P22.md), [P23a und P23b](P23.md) und [P24 bis P38](P24-P38.md) haben einen dokumentierten Stand. Für die Fortsetzung gilt der neue [Entwurf P39.0 bis 1.0](RPG-Roadmap.md). Die Umsetzung bis einschließlich P50c ist als Gesamtpaket freigegeben. Neue Grafikserien und Veröffentlichung bleiben eigene Entscheidungen.

**Leseregel pro Zeile.** ID und Ziel, Voraussetzung, zuständiges System und Schritte, Ausschluss, Ergebnis mit automatischer Probe A und persönlicher Probe M. A umfasst die betroffene Regression und ab erster Speicheränderung T15. Der Zeitpunkt aller M-Proben ist auf den abschließenden Spieltest P50d verschoben. Der Hauptagent spielt die Wege vorab selbst durch und trennt seine Belege vom persönlichen Urteil. Tage, Risiken H und X sowie Bündel der letzten Spalte dokumentieren die ursprüngliche K04-Schätzung. Sie enthalten keine RPG-Erweiterungen und schreiben keine Chatgrenzen vor.

**Kritischer Pfad.** P20 → P21 → P22 → P23 → P24 → P27 → P28 → P29 → P30 → P31 → P32 → P33 → P34 → P35 → P36 → P37 → alle P38-Lose → P39.0–e → M40 → P41–P49 → P50a–c → persönlicher Test P50d → P50e und 1.0. Der Ast P25 und P26 mündet vor P37 in die Spielprobe. Die technischen Stopps und die Grenzen der Grafikfreigaben bleiben erhalten. Für die Fortsetzung gelten [Arbeitskarte und Prüffälle](RPG-Pruefung.md).

## Grundlage, Vollfläche und Last

| Paket und Spielerziel | Voraussetzung | System und Schritte · Ausschluss | Ergebnis A / M | Tage · Risiko · R · Bündel |
|---|---|---|---|---|
| P20 · Meine alte Partie bleibt spielbar | Konzept und P20 freigegeben | game/save_state, save_store, tests/world, tools. Altfixtures 1–4 sichern, T01 messen, Haus- und ID-Brücke festlegen, Messgerät protokollieren. Kein Weltaustausch | A T01/T15 für 129 Übergänge, 2 Tore × 2 Ebenen, Barrenlagen und Dateigrenze. M F5 neu und weiter, F6 Tag, Stil und Studien | 4–8 · verdeckte v4-Zweige · X · einzeln |
| P21a · Ich überblicke die ganze Stadt | P20 | rules, overland, city_plan, scenes/landscape. Plan importieren, alle Parzellen als Volumen, Höhe, Mauern, Tore, vier Brücken und Burg setzen. Keine Innenkunst | A R01 alle 252 Hüllen mit ID, acht Bezirke und beide Hofschwellen erreichbar, vier einzelne Brückensperren überwindbar. M Markt vom Start und Burg ohne Pfeil finden | 6–12 · Maßstab · X · Raum |
| P21b · Ich laufe flüssig um die Mauer | P21a | travel, city_setting, k02/showcase. Sektoren schneiden, Kollision laden, Dachebenen und Rampe trennen, Strecke mit 3 und 4 s messen. Keine Bevölkerung | A R02 T01, alle 50 alten Punkte weiterhin erreichbar, neue Runde innerhalb Bild- und Ladegrenzen. M Q/R, Mausrad, Durchfahrt und Wehrgang nachts | 6–12 · Ruckler an Grenzen · X · Raum |
| P22a · Ich erkenne, wohin die Tür führt | P21b | rules/passage, room, site, validator. Zwei Seiten, Ebenen und Ausgänge modellieren, B-001/051/078 bauen. Keine Schlossprobe | A R03 alle drei Häuser hin und zurück, keine Falle hinter geänderter Tür. M Straße und Hof mit Last vergleichen | 5–9 · verkehrte Anker · H · Innen |
| P22b · Ich kann einen zweiten Weg wählen | P22a | city, smithy_map, setting. B-052/054/108/138 sowie B-158 als Grundrisstypen anschließen, Rückkehr und Höhe speichern. Keine fertigen Serien | A R03 fünf weitere Muster, jede Schwelle beidseitig und nach Laden. M Schankraum, Amtsweg, Keller und Galerie ohne Karte | 6–12 · wiederholte Etagen · H · Innen |
| P23a · Lenz geht wirklich nach Hause | P22b | game/day, travel, neue Zeit- und Terminmodule. Uhr lösen, Anker in Kanten übersetzen, 10 K03-Figuren und Ruhetag, Warten und Umweg. Keine Bevölkerungskopie | A T02 Lenz 18:00 Ladenschluss und 18:10 Abgang, besetzte Schwelle, 1×/12×/Sprung gleich. M Lenz und Rika folgen | 6–11 · Uhrdrift · X · Zeit |
| P23b · Niemand verdoppelt sich hinter mir | P23a | Zeit, Stadtgraph, save_state/store. 40, dann 420 Datensätze im Rohbau, Entfernung wechseln, Woche und Speicherbudget messen. Keine fertigen Biografien | A R04 T15/T16, null doppelte IDs, Termine und Türzustände identisch, Leistungsziele P23. M Wache an Grenze überholen, laden und umkehren | 8–15 · Fernsimulation · X · einzeln |
| P24a · Ich darf zum Hof gehen | P23b | rules/grant, civic_watch, Burg- und Amtsgrundrisse. Torrechte, B-158/161/163 und B-172/173/184 verbinden, Versorgung sperren. Keine Schatzinhalte | A R05 beide Torvarianten mit und ohne Auftrag, aus jedem erlaubten Raum zurück. M als Fremder am Hof abgewiesen werden und Weg zum Rat finden | 5–10 · Rechteleck · X · Hof |
| P24b · Ich sehe einen echten Wechsel | P24a | Dienstplan und Graph. W01–12 besetzen, Sichtfächer drehen, Runden und Ausfall abspielen. Keine Fallakten | A R05 336 Dienste pro Woche, sechs Minuten Übergabe, Störung S06 mit expliziter Vakanz. M Jost und W12 beobachten | 5–10 · fiktive Hilfe · X · Hof |
| P25 · Ich erkenne die Viertel schon am Dach | P24b | assets/catalog, production, k04_plan, A05. Bestand zuordnen, fehlende Silhouetten und Zustände bemustern, Sichtlast abschätzen. Keine Serien | A R06 alle acht Bedarfszeilen belegt, IDs und Herkunft geprüft. M acht Konturen und Nachtlicht blind zuordnen, jede Verwechslung beheben | 3–6 · Gleichförmigkeit · H · Gestaltung |
| P26 · Häuser, Figuren und Zugänge sind lesbar | P25 plus Musterfreigabe | art, assets, scenes/k02. Je ein repräsentatives Straßen-, Haus-, Hof- und Figurenmuster, Tag/Nacht und Tonmuster testen. Keine Vermehrung | A R06 A05 bleibt grün, P21-Bildbudget mit Mustern. M vier Muster bei beiden Zoomgrenzen und Lampenlicht abnehmen | 6–12 · Stilbruch · H · Gestaltung |

**Stopp nach P24b.** Messbericht mit Strecken, Vollbestand, Kapazitätsstörungen, Kaltstart und Spitzen vorlegen. Bei offenen Zeit- oder Speicherfehlern keine detailreichen Modelle beginnen. P26 erlaubt nur die ausdrücklich bestellten Muster.

## Erstes freies Erlebnis und Vertiefung

| Paket und Spielerziel | Voraussetzung | System und Schritte · Ausschluss | Ergebnis A / M | Tage · Risiko · R · Bündel |
|---|---|---|---|---|
| P27 · Ich weiß, was mir gehört | P24b | day, Regeln, Inventar. Eisen auf eindeutigen Träger umstellen, dann Geld, Brot, Behälter, Gewicht und Reservierung. Keine Hehlerkette | A T03/T09 fünf Barrenlagen, Doppelklick und voller Beutel, keine negative Menge. M leihen, verstecken und zurückgeben | 6–12 · Duplikate · X · Besitz |
| P28 · Ich kann das Risiko einschätzen | P27 | watch, Raumdaten, Licht und Ton. Haltung, hohe und niedrige Deckung, Last, Schritte und Schlaf prüfen. Keine Fahndung | A T04/T05 und S05 jeweils mit Gegenlauf, Kameradrehung neutral. M denselben Weg hell, dunkel und beladen probieren | 6–12 · allwissende Zeugen · X · Sicht |
| P29a · Ich beginne zu Hause | P28 | markttag, HUD, day, B-001/002/003. Neuen Modus wählen, Kleidung, Wasser, Hunger, Bett, Luz und Lastendienst verbinden. Kein Zwangsdialog | A R07 null Kupfer, acht Bezirke frei, Essen und Schlaf mit und ohne Lohn erreichbar. M erste Stunde ohne Anweisung | 4–8 · Sackgasse · H · Kreislauf |
| P29b · Mein erster Diebstahl verändert morgen | P29a | Inventar, watch, Fenna, Speicher. Tuch nehmen, gesehen fliehen oder unbemerkt verkaufen, essen, schlafen, Verlust bemerken lassen. Nur ein Käufer und lokale Reaktion | A R08 T04/T12, zwei Folgetage ab gleichem Start, Ware weg, Kasse stimmt, Zeuge ortsgebunden. M freiwillig stehlen oder arbeiten und Unterschiede benennen | 6–12 · geskriptete Lösung · X · Kreislauf |
| P30a · Ich kann einen Versuch abbrechen | P29b | Interaction, passage, HUD. Schlüsselgruppen, abstrakte Probe, Geräusch, Abbruch, Innenriegel. Keine Kletterroute | A T06 Fehlgriff, rechter und falscher Schlüssel, Abbruch vor Wirkung. M roten Grund und neutralen Rückzug unterscheiden | 4–8 · verlorener Ausgang · H · Zugriff |
| P30b · Ich bereite die Nacht vor | P30a | Türzustand, Fenster, Kontrollen, save_state. Kammer B-051, Balkon B-138, Keller B-054 mit Rückweg. Keine zweite Inventarlogik | A S01 beide Kontrollen bei vier Zeitarten gleich, Last blockiert Klettern. M Riegel mit und ohne Licht feststellen | 5–10 · Tagesreset · X · Zugriff |
| P31a · Ich wähle Geld oder Schlüssel | P30b | Interaktion, Bewegung, Taschenansicht. Annähern, auswählen, Reichweite und Unruhe bis Abschluss. Keine automatische Entnahme | A T07 S03 zwei Ziele, 100 Unruhe, Abbruch und Weggehen. M Tilo ausweichen und bewusst abbrechen | 5–9 · unfairer Abbruch · H · Diebeswege |
| P31b · Ich plane den Rückweg | P31a | Raumgraph, Fächer, Beute, Zeit. Fünf K03-Ziele, Reservierung, Suche, Hof, Versteck und Folgetag. Keine Fernfahndung | A T08/T09 S03 Hof offen, erneut verschlossen, Zusatzriegel und leeres Fach. M zwei Zugänge mit und ohne Schlüssel | 6–12 · nur ein Lösungsweg · X · Diebeswege |
| P32 · Nur wer mich erkennt, kann mich benennen | P31b | watch, civic_watch, Zeugenspeicher. Reiz, Handlung, Gesicht, Bericht und Zustellung trennen. Keine Strafe | A T10 S02 getrennte Zeugen ergeben keine Identität, blockierter Bote kein Wissen. M Aushang vor und nach Zustellung vergleichen | 6–12 · Wissen springt · X · Beweise |
| P33 · Ich entkomme oder gebe auf | P32 | Wachdienst, Wege, Suche. Alarm und Ersatz, letzte Sichtung, lokale Frist, Wiedererkennen und Festsetzung. Kein Kampf | A T11 S04/S06 Straße, Höhe, Tür und Zuständigkeit wechseln, Suche endet. M ohne Waffe fliehen und sich stellen | 6–12 · ewige Verfolgung · X · Beweise |
| P34a · Ich entscheide, wem ich etwas anbiete | P33 | Konten, Gegenstandsakte, Fenna, Mira, Otto, Oswin. Angebot, Warnung, Bericht und Quittung. Kein globaler Preis | A T12 S02 alle Verkaufszweige, Ring genau einmal, 4 Rest bei Fenna. M vor und nach Meldung anbieten | 5–9 · Verkauf als Tatbeweis · X · Handel |
| P34b · Die Stadt muss morgen wieder essen | P34a | Warenbuch und Arbeitsaufträge. Ein Brotlos, 14 lokale Lose, vier Importlose, Brennstoff, Wasser, zweite Mahlzeit, Abgabe, Abfall, Ersatz. Keine Berufskarriere | A R09 S06 sieben Tage, Tagesabschluss je Konto und Ware auf null Differenz, Ausfall und Reserve sichtbar. M leeren Stand und Ersatz beobachten | 8–15 · Preis- und Hungerkrise · X · Handel |
| P35 · Nach Haft geht es weiter | P34b | Gericht, Verwahrung, Zeit, save_store. Beweise bewerten, Sanktion wählen, Frist, Entlassung. Kein Hochgericht | A T13/T15 S04 zwei Zeugen, eine Sanktion, einmal frei mit rechtmäßiger Habe. M mit null Kupfern heimgehen | 5–10 · Doppelstrafe · X · Folgen |
| P36 · Ich kann mir einen besseren Plan leisten | P35 | Fortschritt, Kontakte, Ausstattung, Miete. Übung deduplizieren, Gegenstände und Unterkunft wechseln, Verlust und Rückkehr. Keine Meisterlaufbahn | A T14 R10 wiederholter Griff ohne Gewinn, drei verschiedene Chancen, Mietverlust. M früher Eliteversuch und späterer Gegenlauf | 5–10 · Stufenzwang · H · Folgen |
| P37 · Meine Geschichte trägt zwei Tage | P36 und P26 | Markttag, Tests, Auswertung. Fünf tiefe Ziele mit zehn Personen, dann 40 im selben Netz, zwei Starts und eine misslungene Nacht. Keine Gebietskürzung | A R11 T01–15 im passenden Modus, T16 erste Woche mit 40, alle S-Fälle soweit besetzt. M zwei Tage frei spielen und bei P50d getrennt beurteilen | 5–10 · Pflichtpfad · X · einzeln |

**Interne Prüfungen nach P29b und P37.** Zuerst muss der kleine Diebstahl mit Verkauf, Reaktion, Heimweg und verändertem Morgen tragen. Den erweiterten Ablauf ohne Lösungshinweise kann der Spieler am Ende beurteilen. Die fünf K03-Orte sind Rathaus, Schmiede, Taverne, Laden mit Packhof und Fennas Kate B-017 nach der [K03-Zuordnung](K03-Technik.md). Weitere Räume als Hilfsorte sind erlaubt. Sonderrollen für Gegenproben kommen aus dem Vollregister.

## P38 · Die ganze Stadt

**Vertrag für jedes Los.** Die 63 Zeilen im [Baubuch](K04-Register.md) ergänzen die acht folgenden Aufträge. Jedes Los erbt Spielerziel, Abhängigkeit, Ausschluss, Risikofall, Stufe und beide Proben seiner Viertelzeile. Je Block ein getrenntes Ergebnis. Start mit der unten genannten Ankerstelle, weitere Blöcke nach angrenzender Straße, bei Gleichstand nach Feldnummer. Bestehende Muster anpassen statt ein zweites Haus daneben zu stellen. Übergang zum nächsten Viertel erst nach vollständiger Prüfung des vorherigen. Der Rest des Rohbaus und die Ferntermine bleiben währenddessen aktiv.

1. Über Block-ID in city.json exakt die Häuser, deren users und Haushalte wählen. Zusätzlich alle Figuren mit Wohnung, Arbeit oder Sondertermin dort und durchlaufende Wege beider Nachbarseiten aufnehmen. Person nur einmal am Wohnort erzeugen. Falls Arbeit zuerst fertig wird, dieselbe ID aus dem Rohbau anfordern.
2. In rules und Stadtgraph alle Türen, Betten, Geschosse, Nutzungsrechte und reservierbaren Plätze ausarbeiten. Standardhaus 1–3 Tage, ★ 4–9 Tage. Bei mehr als einem ★ jedes tiefe Haus als eigenen Teilauftrag mit angehängter B-ID prüfen. Bei leerem Marktblock stattdessen 2–4 Tage für Standorte und Besucherströme.
3. Persönliche Kontakte, Schichten, Kunden, Waren und Geld an game und Speicher binden. Tages- und Nachtprobe, ein Ausfall und ein individueller Konflikt je Haus. Bewohner mit gleicher Tätigkeit in mindestens einer Bindung und einem Ziel unterscheiden. 2–5 Tage je Block einschließlich Wege.
4. Nur freigegebene Module aus [der Bedarfsliste](../assets/k04_plan.json) gestalten. Fehlende Originale als getrennte Freigabe mit Katalog-ID, Quelle und Vorschau behandeln. Einbau, Licht, Ton und Probe 2–5 Tage je Block mit vorhandenen Modulen. Serienaufwand erst nach P26 schätzen.
5. A R12 exportierte und erwartete ID-Mengen gleich, alle Eingänge mit berechtigtem Hin- und Rückweg, eine Ablehnung je geschütztem Haus, kein Doppelbett, sieben Tage mit Schichtwechsel, Kassen- und Ladetest. M vom vorherigen Block anreisen, Haus und Bewohner erkennen, Chance nutzen oder verlassen, am Folgetag andere Seite aufsuchen. Fehler mit ID und Uhrzeit festhalten. Viertelabschluss zusätzlich 2–4 Tage Integration gemäß Zeile, keine erneute Berechnung der Blockkosten.

| Paket und Spielerziel | Voraussetzung | System, erster Block und Warenübergang · Ausschluss | Zusätzliche Prüfung A / M | Tage · Risiko · R · Bündel |
|---|---|---|---|---|
| P38.P · Ich komme auch arm zurecht | P37 intern und Freigabe je Grafikserie | Aschenwinkel ab P38.P05, dann alle P-Lose. B-001/002/003, Luz, Lasten, Fenna, Mira. Flickwerk und Brunnen an Backweg binden. Keine Karriere | A R12 S04 Bett und Hilfe trotz Ausfall von Luz. M vom Obdach zu Tilo und zurück bei Nacht | 2–4 · Notstand · H · je Block |
| P38.M · Ich finde Brot und Gedränge | P38.P | M25 Kornmarkt. Ida, Waage, Händler, B-030 und Platz 33, Brot nach Süden, Mehl aus Westen. Keine Dauerfüllung | A R12 28 stationäre Personen plus Passanten am Knoten 43 unter Last. M am Stand wählen, Gasse bei Sperrung finden | 2–4 · Gedränge · X · je Block |
| P38.T · Ich kann Ware verfolgen | P38.M | T53 Brückenhandel über T55 nach T75. Lenz, Rika, Tilo, Oswin, Otto, Annet, Korn und Tuch. Kein Außengebiet | A R12 S01/S03 Lager einmal geleert, Kai bei Brückensperre erreichbar. M vom Fasskeller zur gegenüberliegenden Goldschmiede | 2–4 · Hofgasse · X · je Block |
| P38.H · Ich nutze die wechselnde Werkstatt | P38.T | H03 Schmiedegasse, Mühle, Holz, Kohle und Hanno in H12. Lasten vom Steg, Mehl retour. Keine Meisterstufe | A R12 T03 und S06 Rückgabe nach Dienst, Mahlgang bei Fehlmenge. M Hämmer als Geräuschdeckung vergleichen | 2–4 · Materialkopie · H · je Block |
| P38.B · Ich erkenne den Unterschied zwischen Arbeit und Wohnen | P38.H | B36 Lindenhof. Elin, Pfarrhof, Schule, Spital, Miete, Kräuter und Heu zum Hof. Kein Hauskauf | A R12 S05 Stube frei, Betrieb darunter aktiv, Bett bei Verlust. M Schichten zur Kirche und Amtsweg folgen | 2–4 · private Etage · H · je Block |
| P38.A · Ich verfolge meine eigene Anzeige | P38.B | A31 Ratsberg. Schreibpost, Rat, Gericht, Wache, Haft, Verwahrung, Boten und Abgaben. Keine Doppelgerichtsbarkeit | A R12 S04 Zustellung und Entlassung an Dienstgrenze einmal. M Halle und Hinterweg, aus Haft ohne Geld zur Ausgabe | 2–4 · Sackgasse · X · je Block |
| P38.R · Ich riskiere den Ring | P38.A | R52 Sonnenhang. Hedwig, Gartenpersonal und W09, Tuchlieferung, Aushang nach T75, Steigung nach 72. Kein Allwissen | A R12 S02 vor und nach Nachricht mit denselben Waren. M Garten, Balkon und beobachtete Rückkehr | 2–4 · Macht als Beweis · X · je Block |
| P38.C · Ich erlebe einen arbeitenden Hof | P38.R | C71 Stall → C60 Garnison → C61 Vorrat/Küche → C81 Dienste → C70 König, Rat und Tafel → C80 Schatz und Archiv. Keine Thronquest | A R12 alle 22 Hofbauten, beide Zugänge, W10–12, Tafel mit und ohne Sana. M bis zum Tor, als Lieferant hinein, Rückweg und gesicherte Schatzschwelle | 2–4 · Pflichtweg · X · je Block |

## P39 und M40 · Eine Windows-Fassung intern absichern

**Vorlauf P39.0.** Vor P39a den Stand von P37 und aller acht P38-Lose gegen die ursprünglichen Ziele prüfen, Abweichungen reproduzieren und fehlende Pflichten schließen. Die folgenden K04-Zeilen behalten ihre Prüfnummern. Alle zusätzlichen Aufgaben, Reihenfolge und Gegenproben stehen in [P39](RPG-Roadmap.md#p39) und [M40](RPG-Roadmap.md#m40).

| Paket und Spielerziel | Voraussetzung | System und Schritte · Ausschluss | Ergebnis A / M | Tage · Risiko · R · Bündel |
|---|---|---|---|---|
| P39a · Ich überstehe Rückschläge | P39.0 mit allen acht P38-Abschlüssen | Wirtschaft, Bedürfnisse, Justiz, Übung. Beutel, Brot am Stand, 21. Hoflieferung und 41. Last absichern. Profile arm, legal, kleiner Diebstahl, Elite und wiederholte Haft vergleichen. Keine neuen Berufe | A R13 je drei Startvarianten, sieben Tage, kein unwiderruflicher Hunger oder doppelter Erlös. M vermögend werden, alles verlieren, weiterspielen | 5–10 · optimaler Einheitsweg · X · Balance |
| P39b · Ich verstehe und höre die Stadt | P39a | Erstes Inventar mit Schuhwechsel, Brot und Truhe. HUD, Eingabe, Kamera, Ton, A05 und Stadtbilder. Vier Blickrichtungen, Zoomgrenzen, Menüs, Schatten und Schall prüfen. Keine Stiländerung | A R14 8 Viertel × 2 Tageszeiten × 4 Winkel, keine fehlende Referenz, 30 Tonpositionen prüfen. M Deutsch, rot lesbar, Ton ortbar, stumm ohne Spielnachteil | 4–9 · unsichtbare Schwelle · H · Abnahme |
| P39c · Meine Stadt bleibt nach Wochen intakt | P39b | Simulation und Speicher. Läufe 7/30/100 Tage, ohne Eingriff, mit Diebstahl und mittellos. Kontrolllauf mit Schlaf, Störung und Laden. Keine Testabkürzung | A T15/T16 R15 je Lauf Bilanz, Hunger, Ausfälle, Dienste, Fallende und Speichergrenzen, null doppelte Ereignisse. M nach 100 Tagen einsteigen und bekannte Person verfolgen | 6–14 · Zustandswachstum · X · einzeln |
| P39d · Die Stadt bleibt bedienbar | P39c | Release-Profil, Sektoren, Zeit und Speicher. Alte Messroute plus Marktdruck, Burgwechsel, Sprung. Kein Herabsetzen der Grenzen | A R02/R04 alle Grenzwerte aus Technik, Messgerät und Rohdaten. M flüssige volle Runde nach kaltem Start | 4–10 · Spitzen · X · Abnahme |
| P39e · Ich starte ohne Editor | P39d | Windows-Export, Ressourcen und neue Testprofile. Lokales Release exportieren, Herkunft prüfen, isoliert offline starten, speichern, beenden und erneut öffnen. Keine Veröffentlichung | A R16 zwei Prozesse, keine Abhängigkeit vom Projektpfad, Fortsetzung gleich, ältere Daten geschützt. M ohne Godot vom Desktop laden und Tasten prüfen | 3–7 · fehlende Importdatei · H · einzeln |
| M40 · Ich kann die ganze Stadt durchspielen | P39e und alle technischen Belege | Release-Stand fixieren, Nachweismatrix ausfüllen und Vergleich sichern. Keine persönliche Freigabe vorwegnehmen | A R17 vollständiger Lauf am identischen Stand und null blockierende Defekte. M ausdrückliche persönliche Beurteilung mit Versionskennung bei P50d | 2–5 · nur Teilwelt geprüft · X · einzeln |

## Rückverfolgung

Die ersten sieben V-IDs bleiben erhalten. Ihre Reichweite folgt jetzt der gesamten Stadt. A bleibt für den internen Abschluss erforderlich. M bleibt bis zur persönlichen Beurteilung offen. R bezeichnet eine neue Sollprobe in der jeweiligen Zeile. T bleibt die [historische Prüfanweisung](K03-Pruefung.md), S der [verzweigte Papierfall](K04-Spiel.md).

| Anforderung | Paket | Prüffall | Abnahmekriterium |
|---|---|---|---|
| V01 Herkunft und Freiheit | P29a | R07 | 18, Kleidung, B-001, 0 Kupfer und drei bekannte Menschen, beliebige erste Richtung |
| V02 Erster Tag | P29b | R08 | Mit und ohne freiwillige Arbeit satt, Diebstahl als eigener Weg |
| V03 Misslungene Nacht | P33 P35 | T11 T13 S04 | Flucht, Aufgabe und Festsetzung ohne Kampf, endliche Rückkehr |
| V04 Folgetag | P30b P32 | S01 T15 | Nur ein tatsächlicher Eingriff ändert Riegel oder Wissen, auch nach Schlaf und Laden |
| V05 Aufstieg | P36 | T14 R10 | Geübte Option, Kontakt, Ausrüstung, Unterkunft und Rückschritt erlebbar |
| V06 Freie Stadt | P21a P24a | R01 R05 | Jede Zone und beide Hofschwellen an Tag 1 ohne Quest erreichbar |
| V07 Vollbestand | P38.C M40 | R12 R17 | Alle 252 Häuser und 420 NPC im Export, Spieler zusätzlich, alle Blocklose geprüft |
| V08 Herrschaft | P38.A P38.C | S06 R12 | König, Hof, Rathaus, Rat, Haft und zwei Zuständigkeiten aktiv |
| V09 Haushalte und Alltag | P23b P38.B | T02 R04 | Eindeutiger Schlafplatz, Arbeitsort, Kontakt und abweichender Ruhetag pro Person |
| V10 Waren und Armut | P34b P39a | R09 R13 | Beide Mahlzeiten, Geld und Vorräte auch bei Ausfall bilanziert, Rückweg mit null Kupfern |
| V11 Wache und Meldung | P24b P33 | T11 S06 | Wechsel kostet Wegzeit, fehlende Person kann keinen Alarm beantworten |
| V12 Schleichen und Sinne | P28 | T04 T05 S05 | Nachweisbarer Unterschied durch Deckung, Helligkeit, Last, Lärm und Schlaf |
| V13 Eigentum | P27 | T03 T09 | Eine Ware, ein Ort, Abbruch löst Sperre, alter Barren erhalten |
| V14 Zugang | P30a P30b | T06 S01 | Schlüssel, Schloss, Fenster, Balkon und Keller getrennt, zwei Zugriffspläne |
| V15 Tasche und Einbruch | P31a P31b | T07 T08 T09 S03 | Auswahl, Abbruch, Hofzustand, leeres Fach und Flucht verlässlich |
| V16 Aussage und Fahndung | P32 P33 | T10 T11 | Keine Identität aus unverbundenen Sichtungen, endliche lokale Suche |
| V17 Käufer und Einfluss | P34a P38.R | T12 S02 | Getrenntes Käuferwissen, Kasse und Herkunft, Verkauf allein beweist keinen Einbruch |
| V18 Recht | P35 | T13 S04 | Ein Fall, eine Sanktion, rechtmäßige Habe zurück |
| V19 Migration | P20 P23b | T01 T15 | F5/F6 und v1–4 erhalten, Ebene und Frist unverändert |
| V20 Technik | P21b P39d | R02 R04 | Alle Lade-, Speicher-, Weg-, Zeit- und Bildgrenzen mit Gerät belegt |
| V21 Schiefer & Glut | P25 P26 P39b | R06 R14 | Eigenständige 2,5D-Welt, Ton, Q/R, Mausrad, deutsche Hilfe und rote Gründe |
| V22 Dauerbetrieb | P39c | T16 R15 | 7, 30 und 100 Tage ohne Dopplung oder Versorgungssackgasse |
| V23 Offline-Windows | P39e | R16 | Ohne Netz, Laufzeit-KI oder Editor starten und fortsetzen |
| V24 Persönliche Abnahme | P37 M40 | R11 R17 | Kleine Probe und komplette Großstadt beim Abschlusstest P50d getrennt beurteilen. Nur ausdrücklich angenommene Versionen so kennzeichnen. |
| V25 Mehrere Wege | P22a P22b P38.H | R03 T03 | Rückweg vom Hof und aus dem Obergeschoss, legale Schmiede erhalten |

### Alte Aufträge und ihre Nachfolger

| Alt | Neue Zuständigkeit | Erhaltene Probe und Änderung |
|---|---|---|
| P04.4 | P20 P21b | T01 bleibt Altstrecke, neue Vollrunde kommt hinzu |
| P05 | P23a P23b | T02 auch bei entfernten Personen |
| P06 | P27 | T03 ein Eisenstück statt Sonderfälle |
| P07 | P28 P29b | T04 T05 Sinne vor erstem Verkauf |
| P08 | P30a P30b | T06 zusätzlich bleibende Fenster |
| P09 | P31a | T07 Geld und Schlüssel einzeln |
| P10 | P31b | T08 T09 neuer Hofweg statt gemeinsamer Gebäudeschwelle |
| P11 | P32 | T10 Boten und getrennte Beobachtung |
| P12 | P33 | T11 Grenzen, Ebenen und Dienstvertretung |
| P13 | P29b P34a P34b | T12 kleine Kasse vor vollem Warenverkehr |
| P14 | P35 | T13 Entlassung und Eigentum |
| P15 | P36 P37 | T14 persönliche Zwei-Tage-Probe intern |
| P16 | P23b P38.P P38.C | T16 frühe Last und alle acht Viertel statt Obergrenze 40 |
| P17 | P39c P39d P39e M40 | T16 Export und Langzeit im gesamten Umfang |
| Jede Formatänderung | P20 P23b P35 P39c | T15 ab erster Änderung und vor Export, auch laufende Interaktion |

## Interner Meilenstein M40

- [ ] Windows-Kennung und Prüfprotokoll stimmen überein. Alle technischen V-Pflichten sind belegt. Offene persönliche Bewertungen sind getrennt markiert.
- [ ] Alle P38-Zeilen aus dem Baubuch enthalten ihre realen Bewohner, Betten, Zugänge, Dienste und Güter. Krone und Rat arbeiten auch ohne Spieler.
- [ ] Am ersten Tag frei bis zur Burg, Arbeit fakultativ. Drei Diebeswege, Abbruch, Flucht, Scheitern und Wiedereinstieg ohne Geld nach Verlust nachgespielt.
- [ ] Die sechs Gegenproben und T01–16 laufen produktiv. Keine unendliche Suche, doppelte Ware oder doppelte Strafe. Langzeit und Messbudgets bestanden.
- [ ] Deutsche Bedienung, Ton, Nacht, Kameradrehung, Zoom und Fehlermeldungen geprüft. Altpartien und F6 bleiben erreichbar.
- [ ] Lokaler Windows-Export startet ohne Editor und Netzwerk, speichert und setzt fort. Lizenzliste, bekannte Restfehler und Vergleichskopie liegen vor.

## Fortsetzung bis 1.0

[P41–P49](RPG-Roadmap.md#p41) vertiefen die Welt zum Diebes-RPG. [P50](RPG-Roadmap.md#p50) wiederholt die Nachweise an der fertigen Fassung, bevor der Spieler den Kandidaten erhält. Die [Testkarte](RPG-Spieltest.md) ist freiwillig. Die persönlichen Eindrücke der kleinen Probe und der Großstadt sowie die ausdrückliche Abnahme der fertigen Version bleiben getrennt.
