# LOWBORN · Grafik

## K02.3 bis K02.6 · Schiefer & Glut

**K04 und Schiefer & Glut.** [Bedarf je Viertel](../assets/k04_plan.json) verbindet vorhandene Kataloggruppen mit neuen Silhouetten, Zuständen und Klängen. Bei der Auswahl erst im Gesamtbild Tor, Handwerk, Kirche und Burg unterscheiden, dann im Nahbild Lichtkante, Riegel und Körperhaltung lesen. Armut über Flickstellen und Enge, Wohlstand über Hofraum und Material zeigen. Die blaue Burgfarbe des Plans ist ein Kartenzeichen. Der Spielstil behält Schieferdächer und warme Lichtinseln.

P25 prüft Bestand, P26 nur ausdrücklich freigegebene Originalmuster. Pro [Block](K04-Register.md) Freigabe, Katalog-ID, Original unter art/, deterministische Varianten, zwei Kameradistanzen und Nachtbild nachweisen. Serien erst nach P37 und Auftrag. Die frühere MVP-Bezeichnung im A-Katalog bezeichnet den historischen Bestand.

D ist der Stil des [2,5D-Markttags](K02.md) und die Vorgabe für den weiteren Ausbau. F6 in der Vergleichsszene erhält die drei älteren Varianten.

- **Kamera und Maßstab** · Orthografisch bei 992 × 672, vierfache Kantenglättung, 39° Neigung außen, 42° innen, 23° Grunddrehung. Die Kameragröße bei normalem Zoom beträgt außen 15,3 m und innen 12 m. 16 Einheiten der bisherigen Karte entsprechen einem Meter am Boden. Türen, Handlungen und Augenhöhe im Spiel bleiben an die vorhandenen Regeln gebunden.
- **Figuren** · Die gemeinsame Gelenkfigur und die fünf Vorlagen aus K02.1 und K02.2 weiterverwenden. Der Wanderer trägt eine blaue Tunika und den roten Schal. Die Kapuze des Waldläufers muss auch im Schatten von der Umgebung zu unterscheiden sein. Anprobe und Spiel zeigen dasselbe Modell. Der Bezug zu OpenPixel ist die Palette aus `art/a04/motion/motion_01.openpixel`.
- **Materialien** · Blauschiefer #394e69, heller Kalkputz #e4c398, Holz #75422e, graubraunes Pflaster #a0968d und roter Stoff #a33636. Feine, versetzte Schindeln an Schmiede und Brunnen. Gröbere Deckung an Kulissenhäusern. Gebrauchs- und Rußspuren dort konzentrieren, wo tatsächlich gearbeitet wird. Gehwege und Schwellen ruhig halten.
- **Licht** · Warmes Abendlicht, kühlere Schatten und kleine helle Fenster. Feuer und Laternen beleuchten das direkte Umfeld. Figuren erhalten zusätzlich gerichtetes Licht, damit Gesicht, Hände und Umriss auch bei Nacht lesbar bleiben. Die Beobachtung durch NPCs richtet sich nach der Simulation.
- **Sichtprobe** · Start am Brunnen, Blick durch das Brunnendach, Türen im Hof, Schmied am Amboss, Kapuze beim Schleichen in der Gasse. Auch mit Last prüfen. Pflaster, Brunnenkörper und Dach getrennt behandeln.

Die folgenden Angaben zu Pixelmaßen und dem 2D-Zeichensatz gelten für die bisherigen Originale und die weiterhin spielbare 2D-Fassung.

## K01 · Räume für unterschiedliche Spielweisen

[Beispielwege](K01-Wege.png) und [Häuserliste](K01-Stadt.md) sind Konzeptmaterial. Schieferlicht, die vorhandenen Originale und die Zählung aus A05 bleiben erhalten.

| Bedarf | Entscheidung für den ersten Test |
| --- | --- |
| Vorhandene Teile | Boden, Innenwand, Türschwelle, Treppe, Geländer, Regal, Paravent, Truhen, Werkbänke, Karren, Lampen, Dietrich, Schlüssel und Schleichbewegung verwenden. Auge, Ohr, Privat- und Eigentumssymbole sind vorhanden. |
| Neue Anordnung | Raumvorlagen in zusammenhängende Ebenen aufteilen. Für die Schmiede Werkstatt und Eisenlager mit Hof, Rückfassade, Tor und Blickschutz neu zusammensetzen. Am Rathaus Dienstgasse und Regal einplanen. Den Rückgabepunkt zunächst durch ein beschriftetes Fach darstellen. |
| Gezielte Ergänzung | Für Türen in seitlichen Wänden fehlt eine eindeutig seitliche Ansicht im Katalog. Zuerst eine seitliche Laibung mit sichtbarem Riegel in offenem und geschlossenem Zustand erproben. Bei Bedarf halb offene Stellung ergänzen. Ein eigener Bodenhinweis für den Treppenabgang ist nur nötig, wenn Treppe, Geländer und Licht die Richtung nicht vermitteln. |
| Vorläufig zurückstellen | Keine pauschale Neuzeichnung der 25 Fassaden, kein eigener Sichtkegel pro Bewohner, keine vollständigen neuen Innenraumbilder je Haus. Eigenes Symbol für Schlüsselrückgabe erst nach Lesbarkeitstest entscheiden. |

Ein Feld misst 16 × 16 Pixel. Bei 248 × 168 Pixeln sieht die Kamera 15,5 × 10,5 Felder. Das geplante Erdgeschoss der Schmiede misst 576 × 384 Pixel einschließlich Hof, das des Rathauses 672 × 448 Pixel. Daher Kamera am Fußpunkt nachführen, vor einer Schwelle genug Vorblick für Tür und Warnung lassen und verdeckte Räume ausblenden. Die Darstellung darf keine Personen durch Wände verraten.

Die Türgrafik misst 24 × 40 und der Figurenbogen pro Pose 32 × 40 Pixel. In A03 hat der Fußkreis einen Durchmesser von acht Pixeln. Eine lichte Öffnung von 16 Pixeln lässt bei mittigem Durchgang vier Pixel Spielraum je Seite. Das ist ein Startwert. Für Begegnungen auf beiden Seiten zwei freie Felder, auf Transportwegen drei vorsehen. Seitliche Türen, getragene Last, versetztes Anlaufen, Gegenverkehr und die Kanten der Kamera in P01 prüfen. Ein NPC muss warten oder ausweichen können.

## A04 · Serie

Die [Galerie](A04.md) zeigt einzeln alle 44 Gruppen. Grundlage bleibt die Schieferlicht-Palette von A02. Die 16er-Kacheln, 24 × 40 großen Türen und 32 × 40 großen Figuren behalten ihr natives Raster. Oberflächen setzen Rahmen aus neun Teilen und eine eigene kleine Pixelschrift ein. Für A05 besonders dunkle Gesichter, ähnliche Hausformen, Übergänge, Handobjekte und Lesbarkeit bei vierfacher Vergrößerung beurteilen.

## A03 · Markt und Schmiede

Die [begehbare Studie](A03.md) prüft Schieferlicht in Bewegung. Das Tageslicht mischt warme und kühle Umgebungsfarben. Fenster, Feuer und Laternen setzen örtliche Akzente. Bei Verdeckung werden große Vordergrundobjekte durchsichtig. Der Figurenanker bleibt zwischen den Füßen. Die begehbare Schmiede trägt das Ambossschild.

## A02 · Schieferlicht

Gewählt wurde die Schiefergasse mit der Lichtstimmung der Abendwacht. Die Umsetzung trägt den Arbeitsnamen Schieferlicht. Referenz in art/a02/LOWBORN_A02_Schieferlicht.gif und .png, OpenPixel-Originale schieferlicht_hof und schieferlicht_figuren. Die Ansicht zeigt die Dämmerung mit fest gezeichnetem Licht. Ein dynamischer Tagesverlauf gehört zu A03.

- Sichtbare Fachwerkfassaden und Proportionen aus A. 16-px-Grundraster, Türblatt 24 × 40, Bogen und Schwelle als separate Rahmendetails einplanen. Gebrauchte Materialien, sichtbare Reparaturen, unregelmäßige Begrünung. Die Straße im Laufbereich ruhig halten.
- Figuren auf 32 × 40, Fußanker (16,36). Spieler 31 px im Stand, geflicktes Leinen, roter Schal, helle Beinwickel und dunkle Stiefel. Ein Pixel dunkle Außenkontur, größere zusammenhängende Farbflächen. Pro Gehrichtung sechs Bilder zu 100 ms. Die vier Ansichten der Studie bleiben die Referenz für die späteren Richtungen.
- Palette aus art/a02/source.cjs für schieferlicht. Blaue Schieferdächer (#21304a, #506b87), warmes Holz (#56343a, #b5734b), Leinen (#b4936c, #e5c697) und Schal (#ae3032, #dc4830). Kühle Schatten, warme Fenster (#ffab3f, #ffdb72), kurze gebrochene Reflexe auf Pflaster und Wasser. Helle Spitzen sparsam setzen.
- PNG in Originalgröße, Nearest und ganzzahlige Vergrößerung. Die Größen im Katalog gelten für neue Figuren und Türen. Historische A01-Testdaten behalten ihre Originalmaße.

### Ursprünglicher Vergleich

Vergleich in art/a02/LOWBORN_A02.gif und .png, Einzelbilder und Animationen jeweils mit _A, _B und _C. Ein Durchgang dauert 4,5 Sekunden. Feste Kamera, gleicher Türbereich, Schmied, Truhe und Brunnen. Der Weg ist in allen Varianten identisch. Die drei Lichtstimmungen sind fest gezeichnet. Der Vergleich variiert mehrere Merkmale gleichzeitig.

| Stil | Spieler im Stand | Wirkung und offene Punkte |
|---|---:|---|
| A Schiefergasse | 31 px | Mattes Holz, Schiefer, geflicktes Leinen und roter Schal. Passt gut zum Start ohne Besitz. Die Beine haben auf dunklen Steinen wenig Kontrast. |
| B Apfelhof | 26 px | Große Köpfe, türkise Jacke, helle Fassaden. Die Figur bleibt gut erkennbar. Die bunte Umgebung lässt Armut weniger deutlich werden. |
| C Abendwacht | 32 px | Kapuze, spitze Giebel und warmes Fensterlicht. Gute Silhouette am Haus, geringerer Kontrast auf dem Weg. Der Mantel wirkt auffälliger und wertvoller. |

### Aufbau der Studie

OpenPixel-Originale unter art/a02/, PNGs unter lowborn/assets/a02/. Namen beginnen mit schiefer, apfelhof oder abendwacht. _hof enthält drei Ebenen bei 248 × 168. _figuren enthält Zellen von 32 × 40 mit Fußanker (16,36). Erste Zeile Spieler im Stand und Schmied, folgende Zeilen Süd, Ost, Nord und West mit sechs Bildern zu je 100 ms. West ist gespiegelt. Die Figur steht 900 ms, dann läuft sie je eine, zwei, eine und zwei Schrittfolgen. Die Kleidung ist Teil der Studie. Kein modularer Ausrüstungswechsel.

node art/a02/source.cjs schieferlicht hof gibt die reproduzierbaren OpenPixel-Aufrufe als JSON aus. Zweites Argument hof oder figuren. Die Ausgabe schreibt keine Dateien. Die acht gespeicherten Modelle sind direkt editierbar. Neubau über new_sprite, set_palette, add_layer und paint_slice gemäß Ausgabe, danach save_model und export_png frontal bei 1× ohne zusätzliche Kontur.

## A01 · vorläufig
Eigene spätmittelalterliche Welt, Ansicht von oben mit sichtbaren Fassaden. Grundraster 16 px. Figuren 24 × 32, Anker zwischen den Füßen. Türen mindestens Figurenhöhe, glaubwürdige Tiefe an Dächern und Brunnen. Licht links oben, kühle Schatten, gebrochene dunkle Kontur, große lesbare Farbflächen. Palette art/a01/style.json mit Petrol, Ocker, Ziegelrot und Laubgrün. PNG RGBA 1:1, Nearest, ganzzahlige Vergrößerung. Keine freigegebene Referenz.
Walk ist eine Zeile S/O/N/W, vier Bilder je Richtung zu 140 ms. Linke Seite gespiegelt. Keine eigene Diagonalanimation. Acht Richtungen erst in P01. Kleidung, Haare und Handobjekte später mit Ankern.
A01-Kritik: Spieler wirkt zu gut gekleidet, Schritte frontal etwas steif, Schatten kräftig, wiederholte Baumkronen, ähnliche dunkle Farben und verdickte Pixelkanten. Pixel-Perfect nicht pauschal auf Balken, Blattgruppen oder Fugen anwenden. A02 gleiche Szene mit matteren Erdfarben, geflicktem Stoff, zwei Größen und längerer Schrittfolge vergleichen. Keine Entscheidung vor Bewertung.
