# LOWBORN · Arbeit, Beutel und Versorgung

## Was im Spiel passiert

Am Lastenhof B-005 oder am Steg B-064 nimmt die Figur ab 06:00 eine Last an. Drei Kupfer bleiben bis zur Quittung gesperrt. Am markierten Platz in B-002 erhält sie den Lohn. Erst diese Abgabe begründet eine Forderung gegen den nächsten bezahlten Trägeranteil der Backstube. Um 16:40 geht höchstens ein solcher Anteil an die Lastenkasse. Eine Rückgabe oder die Frist um 18:00 hebt die Reservierung auf.

Der Lieferbrief vom Steg gilt für den Weg in die Hofküche B-184 bis Mittag. Der Rat bewilligt pro tatsächlicher Nachlieferung an die Küche höchstens eine Botengebühr. Die Kasse kann einschließlich hinterlegter Löhne höchstens 60 Kupfer dafür halten. Fehlende Mittel, fehlende Lasten und ein leerer Hofvorrat erscheinen als verschiedene Gründe am Schalter.

Die Wochenpläne stellen die 420 Namen, Haushalte und Tätigkeiten. Aus den vorhandenen 16.000 Kupfern des Haushaltsverbunds werden einmalig Privatgeld und ein Grundanteil pro Bewohner für die Haushaltskassen abgezweigt. Das Anfangsgeld variiert zwischen null und sieben Kupfern. Auch Fenna hat eine eigene Börse neben der Kasse für den Ankauf. Die Tagesabrechnung prüft jede Börse und jedes Haus einzeln. Das Beutelbuch hält die letzten fünf Vorgänge je Person mit Zeit, laufender Nummer, Gegenkonto, altem und neuem Betrag fest.

Bei voller Besetzung müssen Beschäftigte an ihrem Arbeitsort angetroffen werden. Die Prüfung um 09:00 und 14:15 fasst den Arbeitstag zusammen. Für ausgelassene Personen der kleineren Proben gilt der Arbeitstag des Wochenplans. Annet bekommt nach mindestens zwei Stunden erfasster Arbeit drei Kupfer aus dem bezahlten Transport, sofern mindestens ein Los gebacken wurde. Wer Geld zu Hause lässt, trägt es danach nicht mehr auf der Straße. Beim Broteinkauf hilft nach einem Verlust zuerst die eigene Haushaltskasse.

Der Stand gibt bei Kauf und Griff das älteste verfügbare Brot derselben Charge aus. Beide Vorgänge nehmen je ein Stück. Verzicht verändert den Vorrat nicht. Bei leerem Stand bleibt der Ausgabetisch in B-002 oder B-003 erreichbar. Fehlt Luz, dauert es in B-002 sechs Minuten länger. Bei Bedarf kocht die Ausgabe mittags bis zu zwei Portionen aus dem vorhandenen Bohnenvorrat. So bleibt die zweite Schale vor der nächsten Ofenlieferung erreichbar. Eine tatsächliche Notportion kommt auf Ratsschuld über das Westtor und wird vor Ort gegessen.

Ausfuhrerlöse stammen aus abgenommenen Handwerkslosen. Ein Los bindet eine anwesende Handwerkskraft, Werkzeug und vier Kupfer Material. Der Händler zahlt 20 Kupfer. Nur der Teil des Außenkontos über dem Anfangskapital von 8.000 Kupfern finanziert die Nettozahlung. Der Ausfuhrzoll beträgt bis zu sieben Kupfer pro Los und endet mit der Deckung des Ratsetats. Die Begrenzung verhindert einen Zufluss allein durch Warten. Die Material- und Geldströme sind Sammelbuchungen. Die Probe erfasst keine Einzelwege eines auswärtigen Kaufmanns.

Gewöhnliche Funde haben bei mittlerem Bedarf einen Ausgangssatz von 70 Prozent. Fremde Herkunft kostet 20 Prozentpunkte. Der Bestand beim Käufer, Werkzeugmangel, zwei abgeschlossene Geschäfte und die Spezialisierung von Mira verändern das Angebot. Der Zustand skaliert den Grundwert. Nach dem Abrunden begrenzt das Bargeld die Auszahlung. Neuer Kenntnisstand oder geänderter Preis stoppen die Übergabe. Die festen Gegenproben mit Tuch, Silberring und Wappenring behalten ihre eigenen Preise. Elins Ersatzbrosche benötigt eine neue Stücknummer, Altmetall, Werkzeug, Oswins Dienst und drei Kupfer von Elin. Der Wappenring bleibt einmalig.

## Vergleich mit P38

Aus demselben Tagesablauf an 41 aufeinanderfolgenden Tagen. Der Prüflauf stellt die Figur an den jeweiligen Dienstort. Wege, Blickkontakt und Eingabegeräte werden separat geprüft.

| Beobachtung | P38 | Nach der Änderung |
|---|---:|---:|
| Bezahlte Lasten | 40 | 41 |
| Bezahlte Briefe | 20 | 41 |
| Lastenkasse am Schluss | 0 K | 120 K |
| Hofkasse am Schluss | 0 K | 60 K |
| Portionen Nothilfe | 524 | 0 |
| Ratsschulden | 524 K | 0 K |
| Fenna bei einem fremden Fund von 4 bzw. 12 K | 2 und 2 K | 2 und 6 K |

Der P38-Griff schrieb zwei Kupfer vom gemeinsamen Konto ab und hinterließ ein leeres Merkmal. Die neue Gegenprobe prüft Annet vor und nach dem Lohn, zweigt vor dem Griff ab und verfolgt den nächsten Einkauf auf beiden Wegen. Bei der Übernahme von P38 bleiben bekannte leere Börsen leer. Eine unbekannte Person, ein fehlender Nachweis zur Börse oder eine zweite Erstverteilung sperren die Übernahme.

## Prüfläufe

Aus einer isolierten Projektkopie mit leerem Profil, Godot 4.8 und einer Instanz. Die Befehlsargumente folgen auf `--headless --audio-driver Dummy --script`.

| Argumente | Umfang |
|---|---|
| `res://tests/rpg_wirtschaft.gd` | G05 und G06 mit Gegenbuchungen, Engpässen, Pfand, Übernahme, Laden, Fehlversuchen und Warenersatz |
| `res://tests/rpg_wirtschaft_profile.gd` | R13 mit fünf Spielweisen ab 07:00, verspätet ab 10:50 oder bei unterbrochener Kornzufuhr. Sieben Tage je Start |
| `res://tests/rpg_wirtschaft_stadt.gd` | R15 mit 420 Personen, 100 Tagen je Verlauf und zwei Dateigenerationen an den Kontrolltagen. `-- --tage=1` begrenzt die Laufzeitprobe auf einen Tag |
| `res://tests/rpg_wirtschaft_profile.gd -- --jahr` | Zusätzlich zehn Wirtschaftsprofile mit den Startwerten 39001 und 39003 bis Tag 365 |

Die Bilanzprofile benutzen die produktiven Aktionen mit vorgegebenen Standorten. In den Haftfällen prüfen die Wache und das Gericht den Vorfall am Ratsberg. Bei der Gegenüberstellung kleiner und großer Beute stellen die Beträge eine erfolgreiche, unentdeckte Entnahme dar. Sie sagen nichts über die Wahrscheinlichkeit des Erfolgs auf dem Weg dorthin. Ein nicht erreichter Meilenstein steht im Protokoll als `-1`. Für den Hauskauf gibt es im geprüften Ausschnitt keinen Vorgang.

## Messungen vom 22.12.2026

R13 bestand 755 Prüfungen über 15 Partien. Der erste späte Arbeitsstart scheiterte zunächst an Durst. Die Wiederholung prüft die Sperre, trinkt am Brunnen und nimmt danach die Last an. Die Erschöpfungsgrenze blieb bei 85.

| Spielweise über sieben Tage | 07:00 | 10:50 | Kornkahn und Ersatz ausgefallen |
|---|---:|---:|---:|
| Arm, am letzten Tag eine Last | 3 K | 3 K | 3 K |
| Jeden Tag eine Last und ein gekauftes Brot | 7 K | 7 K | 7 K |
| Kleiner Griff mit wechselnden Zielen | 20 K | 16 K | 22 K |
| Wappenring bei Otto, danach Hedwigs Beutel | 43 K | 43 K | 43 K |
| Dreimal Ersatzhaft | 0 K | 0 K | 0 K |
| Minuten im Gewahrsam einschließlich Aufnahme | 525 | 507 | 525 |

Die drei Starts verwenden unterschiedliche feste Zufallsfolgen für die Wahl des kleinen Ziels. Die Differenz von sechs Kupfern ist damit kein isolierter Effekt des Kornkahns. Bei der Arbeit gingen von 21 Kupfern Lohn 14 für Brot ab. Die übrigen Profile nutzten die kostenlose Ausgabe. Diebstahlerträge neben die Haftdauer zu stellen zeigt den möglichen Verlust von Arbeitszeit. Eine allgemeine Rangfolge der Spielweisen lässt sich daraus nicht ableiten.

R15 bestand 1.487 Prüfungen in der vollständigen Stadt. Die drei Verläufe rechnen je 100 Tage ab 07:00. An den Tagen 7, 30 und 100 wurden zwei Generationen geschrieben und die jüngste geladen. Im geladenen Zweig wurde Lenz bis zum nächsten Termin verfolgt und anschließend in B-002 getrunken. Der ursprüngliche Verlauf lief separat weiter.

| Kontrolltag | Brotreserve in allen drei Läufen | Hunger ohne Eingriff / nach Diebstahl / mittellos | Dateigröße ohne Eingriff / nach Diebstahl / mittellos in Bytes |
|---|---:|---|---|
| 7 | 806 | 100 / 100 / 57 | 183.912 / 185.042 / 184.766 |
| 30 | 591 | 100 / 100 / 58 | 189.487 / 190.617 / 190.302 |
| 100 | 595 | 100 / 100 / 58 | 193.947 / 195.077 / 194.769 |

Alle Tagesabschlüsse gingen auf. An den Kontrolltagen standen Nothilfe und Ratsschulden bei null. Im Diebstahllauf blieb eine Akte erhalten. Nur die mittellose Figur aß, trank und schlief regelmäßig. Die anderen beiden nutzten die Versorgung absichtlich nicht. Der Vergleich um den Einkauf um 12:30 ergab dieselben Stadtvorgänge für 1×, 12×, Zeitsprung, unterbrochenen Schlaf und Wiederaufnahme.

Über die neun Speicherproben betrugen die Maxima 131 ms für das Schreiben und 224 ms für das Laden. Die größte Generation blieb unter dem Budget von 8 MiB, überschritt aber die historische Marke von 128 KiB. Diese Messung erfasst keine Bildunterbrechung beim Speichern.

Die Zeit für 100 Tage ohne Darstellung lag je nach Ablauf bei 131,2 s, 151,1 s und 441,6 s. Im mittellosen Lauf dauerten die Abschnitte von je zehn Tagen zuerst 28,5 s, gegen Ende 81,1 s und zuletzt 59,4 s. Zwei Prozessmessungen nach Tag 90 zeigten je 189.751.296 Bytes Arbeitssatz und 167.415.808 Bytes privaten Speicher. Die Ursache der Zeitabweichung bleibt offen. Der Lauf erlaubt keine Aussage zur Bildrate oder zur Systemlast auf anderen Rechnern.

### Wiederholung an der Datendatei 63c6737d6150

Alle 1.487 R15-Prüfungen liefen erneut im isolierten Profil an der Datendatei aus dem Windows-Spielordner. Die Dateigrößen an den neun Kontrollpunkten entsprechen der obigen Reihe. Unter den neun Kontrollpunkten benötigten Schreiben und Laden höchstens 188 und 299 ms. Die reinen Simulationszeiten für je 100 Tage betrugen diesmal 349,9 s ohne Eingriff, 189,2 s beim Diebstahl und 230,8 s mittellos. Damit liegt die längste Laufzeit diesmal beim passiven Verlauf. Die Streuung lässt sich anhand dieser beiden Reihen keiner bestimmten Spielhandlung zuordnen.

Die Wiederholung der Jahresprofile am selben Paket bestand 54.555 Prüfungen. Die zwanzig Endstände in Kupfern stimmen mit der [Übersicht im Prüfbericht](P39-P50.md) überein.
