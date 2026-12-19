# K03.9 bis K03.11 · Arbeitsweise, Gegenproben und Abnahme

> **Einordnung für K04.** T01–T16 bleiben Sollfälle. [Neue Pakete und Zeitbezug](K04-Roadmap.md). Der Zusatzriegel in T08 braucht eine anwesende Person. [S03](K04-Spiel.md) prüft den Ausfall.

[Spielentwurf](K03.md) · [Technische Grenzen](K03-Technik.md) · [Arbeitspakete](ROADMAP.md)

**Prüfstatus.** K03 ist eine Konzeptprüfung. Die Szenarien unten sind Sollfälle für die spätere Implementierung. Eine Prüfung der Dokumente oder der Projektanleitungen ist kein Beleg für funktionierende Diebesmechaniken. Die Ausgangsfassung P04.3 mit ihren spielbaren Sonderfällen bleibt die Vergleichsbasis.

## K03.9 · Welche Anleitung wann hilft

Die projektbezogenen Anleitungen stehen unter tools/codex/skills/ im jeweiligen Unterordner. Der Einstieg ist AGENTS.md. Pro Änderung nur einschlägige Anleitungen wählen. Die drei neuen Bereiche haben unterschiedliche Ergebnisse.

| Thema | Anleitung | Erwartetes Ergebnis |
| --- | --- | --- |
| Freies Ziel, Alternativen, Folgen am nächsten Tag | lowborn-game-design | Eine Entscheidung, bei der ein anderer Plan plausibel besser sein kann |
| Zugriff, Schloss, Tasche, Abbruch | lowborn-crime-stealth | Spielbarer Ablauf mit sichtbaren Hinweisen und letzter Abbruchstelle |
| Wege, Licht, Geräusche, Erinnerung | lowborn-npc-perception | Zeitlinie pro Person mit getrenntem Wissen |
| Eigentumsverletzung, Meldung, Strafe | lowborn-crime-justice | Fall vom beobachteten Vorfall bis zum Abschluss oder zur Entlastung |
| Laufzeit, Zustände, Speicherformate | lowborn-godot | Verantwortliche Schreibstelle und reproduzierbare Übernahme |
| Darstellung von Zugriff, Deckung und Alarm | lowborn-pixelart | Lesbarkeit bei Tag und Nacht, auch ohne reine Farbunterscheidung |
| Beute, Tagesverdienst und Hehlerkasse | lowborn-economy | Bilanz für Spieler, Opfer, Käufer und externe Warenbewegung |
| Steuerung, Bild und Spielgefühl | lowborn-playtesting | Eingabefolge, Gegenversuch und getrennte persönliche Beurteilung |
| Reproduktion, Zustandsfehler und Regression | lowborn-qa | Erster abweichender Zustand, Fehlerursache und gezielter Nachtest |

Beispiel für die Arbeitsteilung beim Schlüsselverlust. Der Zugriff endet mit genau einer Übergabe oder einem Abbruch. Die Wahrnehmung beschreibt, wer die Handbewegung oder später den Verlust bemerkt. Die Fallprüfung untersucht erst danach, ob jemand eine Handlung und die betreffende Person bezeugen kann. Damit bleiben auch entdeckte, aber ungeklärte Diebstähle möglich.

## K03.10 · Prüfkette für künftige Pakete

Die Phasen in der [Roadmap](ROADMAP.md) bestimmen, ab wann ein Fall ausführbar sein muss. Abhängige Paarvergleiche vorab als Entwurf behalten. Keine stummen Erfolgswerte für noch fehlende Mechaniken.

- **Regeln.** In den bestehenden Godot-Prüfungen oder in einem ergänzenden Test unter lowborn/tests/ mit den produktiven Klassen zunächst die kleinste Abweichung nachstellen. Statische IDs, Rechte, Türgruppen, sichere Ausgänge und gegenseitige Ausschlüsse prüfen. Ein früher Fehler muss die betroffene Person, das Gut oder den Fall nennen.
- **Integration.** Je Lauf Startzeit, Spielversion, Bewegung, Eingaben, beteiligte IDs und ersten abweichenden Schritt festhalten. Zeiten als Spielminuten, kurze Proben zusätzlich in festen Simulationsschritten angeben. Soweit Zufall eingeführt wird, auch seinen Ausgangszustand erfassen. Reihenfolge von Stimuli, Wahrnehmung, Buchung und Zustellung vergleichen. Keine zweite Regelimplementierung in Python.
- **Speichern.** Einmal durchspielen, dann denselben Lauf vor, während und nach der kritischen Handlung unterbrechen, in einem zweiten Prozess laden und mit denselben Eingaben fortsetzen. Simulation und Folgewirkung vergleichen. Für die Gleichheit zählen keine Dateiseriennummern, Kameraanimationen oder Zeitstempel des Betriebssystems.
- **Bild und Eingabe.** In F5 ab Brunnen über echte simulierte Eingaben laufen. Für Alltagsschritte, illegale Bestätigung, Abbruch, Warnung, Entdeckung und Entlassung vor und nach der Eingabe sowohl Zustand als auch Bild prüfen. Prototyp zuerst bei fester Bildrate, dann für Timingproben mit 30 und 60 Bildern pro Sekunde. Mit Q/R und unterschiedlichem Zoom Sichtregeln gegenprüfen. Die bestehende Referenz der F6-Studien bleibt getrennt.
- **Werkzeuge.** Ausführbare Phasen nach [QUALITY.md](QUALITY.md) in --rules, --godot, --visual und die passende Git-Auswahl einbinden. Für K03 selbst prüfen --quick und --selftest die Anleitungen, Dateifilter, Syntax und Werkzeuge. Die statische Prüfung kann keine automatische Erkennung durch einen Client nachweisen.

### Fälle für den ersten spielbaren Durchlauf

| ID und ab wann | Ausgangslage und Handlung | Erwartung und Gegenprobe |
| --- | --- | --- |
| T01 · P04.4 | Tag und Nacht zwischen Brunnen, Gasthaus, Packhof und Kate laufen. Am Tor Kamera drehen, oben und unten speichern. | Keine blockierte Rückkehr. Erhöhte Position bleibt erhalten. Bildzeiten, Speicher und längste Unterbrechung für denselben Lauf vor und nach Optimierung erfassen. |
| T02 · P05 | Lenz verlässt um 18 Uhr den Laden. Einmal freie Route, einmal belegte Schwelle. | Nur eine Person. Warten oder Umweg kostet Zeit. Ankunft erst nach zurückgelegtem Weg. Bei zwölfmal schnellerer Zeit und Zeitsprung dieselben fälligen Entscheidungen. |
| T03 · P06 | Denselben Barren kaufen, leihen, behalten, ablegen und zurückgeben, jeweils vom passenden Ausgangsstand. | Zu jedem Zeitpunkt genau ein Ort. Kein zusätzlicher Verkauf aus leerem Bestand. Doppelter Abschluss zahlt einmal. Rückgabe nach 18 Uhr bleibt möglich. |
| T04 · P07 | Dasselbe Tuch einmal hinter einem hohen Regal und einmal im Blickfeld nehmen. Zweite Figur im Nachbarraum. | Nur der Beobachter mit freier Sicht kann den Griff bezeugen. Ein Geräusch allein führt zur Suche. Ein einzelner Verkauf bei Fenna ist aus dem versteckten Lauf möglich. |
| T05 · P07 | Gleicher Schritt auf Stein und Holz, im hellen und dunklen Bereich, mit und ohne Eisen. Dann Kameradrehung. | Last und Holz ändern die Hörweite. Licht wirkt auf Erkennungsdauer und nie durch ein Regal. Kamera und bloßer Viertelname ändern keine Beobachtung. |
| T06 · P08 | Schritt vor Erfolg abbrechen, falsch bestätigen, dann erfolgreich öffnen. Vergleich mit richtigem und falschem Schlüssel. | Abbruch ändert keinen Riegel, Lärm bleibt. Richtiger Schlüssel bewegt nur die passende Gruppe. Rechte bleiben gleich. Innen bleibt der Ausgang benutzbar. |
| T07 · P09 | Zwei Kupfer statt eines Schlüssels wählen. Versuch wiederholen, nachdem das Ziel losgeht. Bei 100 Unruhe im letzten Schritt abbrechen oder bestätigen. | Nur der gewählte Gegenstand wechselt. Volle Unruhe und verlorene Reichweite verhindern die Übergabe. Die ersten Berührungen bleiben wirksam. |
| T08 · P10 | Taverne, Hof und Packraum um 18.30 Uhr mit dem Schlüssel erreichen. Erneut nach 21 Uhr und mit identischer Beute versuchen. | Zusätzlicher Riegel ab 21 Uhr. Ein zweiter Zugriff auf das leere Fach liefert nichts. Lenz muss bei verlorenem Schlüssel und wieder verriegeltem Hof ausweichen. Bei offenem Hof nutzt er den direkten Weg. |
| T09 · P10 | Am letzten Schritt einer Suche wird die Schicht beendet, die Tasche voll oder der Inhalt bereits vergeben. | Keine unerlaubte Umwandlung und kein doppelter Griff. Reservierung endet. Grund in Rot, freiwilliger Abbruch bleibt neutral. |
| T10 · P11 | Zeugin A sieht das Gesicht vor dem Griff und verliert den Blick. B sieht nur eine unbekannte Hand. Dann Gegenlauf mit ununterbrochener Beobachtung durch A. | Im ersten Lauf keine Zuordnung durch Kombination. Im zweiten Lauf erst nach glaubhafter Zustellung personenbezogene Fahndung. Eine Zeugin ohne Kontakt zu einer Wache kann den Bericht nicht unmittelbar zustellen. |
| T11 · P12 | Während der Flucht hinter einem Haus die Richtung wechseln und eine Viertelgrenze passieren. Eine Wache bleibt hinter einer verschlossenen Tür. | Kein Wissen über die neue Richtung. Suche nur auf bekannten Wegen, Ende ohne Spur. Personenfahndung überdauert die Suche. Wache verwechselt Tor und Wehrgang nicht. |
| T12 · P13 | 18 Kupfer Kasse, Ring für 14, dann Tuch für 5. Vor Abschluss speichern, laden und erneut bestätigen. | Nach dem Ring verbleiben 4. Das Tuch bleibt beim Spieler. Kein negatives Geld. Zweite Zustellung derselben Quittung erzeugt keine Einnahme. |
| T13 · P14 | Zwei Zeugen desselben Diebstahls. Einmal zahlen, einmal mittellos in Haft, nach Entlassung verspätete Aussage. | Genau eine Sanktion. Endlicher Entlassungstermin. Berechtigte Habe und der Weg zu Wasser, Brot, Schlaf und Arbeit bleiben erhalten. |
| T14 · P15 | Dieselbe leere Tasche wiederholt prüfen und denselben Griff laden. Anschließend andere Ziele erfolgreich versuchen. | Kein mehrfacher Fortschritt für eine Gelegenheit. Bessere Fertigkeit gibt Spielraum, beseitigt das Risiko jedoch nicht. |
| T15 · ab erster Formatänderung | Formate 1–4, beide Ebenen am Tor, alte Suche und jede Barrenlage übernehmen. Neue Stände mit halbem Griff, ungesendeter Meldung und Haft zusätzlich prüfen, sobald verfügbar. | Identischer Fortgang. Beschädigte oder übergroße Daten ersetzen keinen intakten Stand. Keine zweite Beute, Strafe oder Freilassung. |
| T16 · P16/P17 | Wachsende Bevölkerung und 7, 30, dann 100 Tage ohne Eingriff, mit Diebstahl sowie bei vollständiger Armut simulieren. | Waren und Kassen lassen sich bilanzieren. Keine unerreichbare Nahrungsquelle, Endlossuche oder doppelte Schicht. Laufzeit, Dateigröße und Wegabbrüche getrennt ausweisen. |

### Persönliche Spielprobe vor der Ausweitung

Start mit F5 am Brunnen, ohne Einweisung in den Lösungsweg. Freie Aufgabe für die Testperson „Sorge dafür, dass du heute satt wirst, und finde etwas, das du morgen anders machen würdest.“ Keine Aufforderung, genau den Krämer zu bestehlen. Erst nach der ersten eigenen Entscheidung fragen, was sie zu sehen oder hören glaubte.

1. Welche Gelegenheit hast du selbst entdeckt? Woran hast du sie erkannt?
2. Wann hast du deinen Plan geändert? Gab es eine glaubwürdige Alternative zum Neuladen?
3. Wer hat deiner Meinung nach was mitbekommen? Beobachtung danach mit dem Ereignisprotokoll vergleichen.
4. Was hat sich am zweiten Tag geändert? Weshalb würdest du es noch einmal versuchen?

**Voraussetzung für P16.** Mindestens zwei unterschiedliche, selbst gewählte Vorgehensweisen müssen lohnend spielbar sein. Ein verpatzter Versuch muss im selben Spielstand weitergehen können. Mindestens eine Konsequenz am nächsten Tag muss erkennbar sein. Bleibt die Reaktion rätselhaft oder funktioniert nur ein wiederholt abgearbeiteter Weg, zuerst Ursache und Rückmeldung überarbeiten. Automatische Erfolge ersetzen diese Beurteilung nicht.

## K03.11 · Gegenprüfung des Konzepts

| Kritischer Fall | Ergebnis der Papierprobe | Entwurfsentscheidung |
| --- | --- | --- |
| Jeder wartet bis alle schlafen | Ein ungestörter Nachtzugang wäre der einzig vernünftige Weg. | Lenz kommt abends nach Hause, der zweite Riegel schließt um 21 Uhr, Veit übernimmt. Tagsüber weniger Schlösser, mehr Augen. Die tatsächliche Aufsicht im Spiel messen. |
| Das erste Werkzeug kostet Geld | Ein mittelloser Dieb wäre zur Arbeit gezwungen. | Münzen, offenes Tuch und Tasche funktionieren ohne Werkzeug. Gratiswasser und Stroh erhalten. |
| Hehler wohnt im Privatbereich | Die einzige Absatzmöglichkeit würde bereits eine neue Straftat erfordern. | Einladung an der Schwelle prüfen, Ablauf beim Verlassen, kein Recht für das Lager. |
| Kleiner Zugriff bringt weniger als Arbeit | Ein Tuch für 5 abzüglich eines neuen Dietrichs für 4 lässt nur 1 Kupfer. Ein Brot kostet 2. | Frühen Kauf freiwillig und Werkzeug wiederverwendbar halten. Ertrag, Zeit, Fehlschläge und Kosten über mehrere Tage mit dem Tagelohn vergleichen. Ein teures Risiko muss sich manchmal auszahlen. |
| Ring plus Tuch direkt verkaufen | 14 + 5 übersteigt die Startkasse um 1. Erzwungener Teilverkauf oder Verlust wäre unfair. | Restkasse vorab sichtbar, Auswahl beim Spieler, sichere Ablehnung ohne Verlust. Aufbewahrung bis morgen testen. |
| Nur der Hehler schafft neue Nachfrage | Bei leerer Kasse oder endlos wieder aufgefüllter Tasche kippt die Wirtschaft. | Frisches Geld nur durch verbuchten Abfluss oder nachvollziehbares Einkommen. Kein Auffüllen bei Szenenwechsel. Eine Lieferung ist kein zweiter Verkauf desselben Stücks. |
| Arbeit, Schlaf oder Laden überspringt eine Meldung | Ein Zeitwechsel könnte Zeugen löschen oder Leistungen verdoppeln. | Fällige Ereignisse in gleicher Reihenfolge. Unruhe, Übergabe und Tatbezug bleiben erhalten. Arbeit und Schlaf während unmittelbarer Verfolgung sperren und erklären. |
| Haft wird kostenlose Erholung oder Endlosschleife | Eine Nacht in Haft kann Hunger umgehen. Zwei Zeugen könnten eine zweite Haft auslösen. | Grundversorgung ohne Lohn und ohne Erholungsbonus über die notwendige Versorgung hinaus. Zeitverlust und Rückführung der Tatbeute bleiben. Einmaliger Abschluss. |
| Gleiche Taste für Griff und Bestätigung | Eine unerwünschte Eingabe könnte eine ganze Partie verändern. | Harmloser Standard, explizite Handlung, erneuter Tastendruck. Wiederholung nach Laden und gehaltene Taste prüfen. |
| Alle zehn laufen zur selben Tür | Die Verfolgung könnte Ausgänge sperren oder Rollen duplizieren. | Begrenzte Menge reagierender Personen je Reiz, Wartepunkte neben dem Durchgang und reale Ankunft. Ausweichziel und Schichtübergabe bei besetztem Posten. |

**Gegenprobe zum Schlüssel.** Grete sieht die Hand nicht. Lenz spürt den Griff nicht. Bei einer offenen Hoftür geht er direkt hinein und prüft ihre Stellung. Bei einer erneut verriegelten Tür geht er zum Laden, wodurch der Spieler mehr Zeit hat. Sieht Grete dagegen den Griff und erkennt die Person, kann der Fall bereits in der Taverne beginnen. Lenz erfährt von der Zeugenaussage erst durch einen Kontakt. Alle drei Verläufe müssen ohne vorgegebenes Ereignis am Krämerhaus entstehen.

**Zwei weitere Grenzen.** Wenn eine offene Tür nach der Nutzung automatisch in den alten Zustand springt, verschwindet die Wahl beim Krämer. Türstellung, Riegel und Schlüsselbesitz deshalb getrennt speichern. Wenn das Spiel während einer unbefugten Probe durch ein Auswahlfenster beliebig viel sichere Beobachtungszeit gibt, wird die Unruhe bedeutungslos. Das Pausenmenü friert deshalb den gesamten relevanten Zustand ein. Solange es offen ist, gibt es weder neuen Einblick in Taschen noch Kamerabewegung oder Fortschritt.

**Noch offen.** Ob die Unruhekurve Spannung oder Hektik erzeugt, ob zwei Abende genug unterschiedliche Geschichten liefern und ob der Hehler ohne Wegbeschreibung auffindbar ist, lässt sich nur im Spiel entscheiden. Bei Zeitdruck zuerst den seltenen Ring und weitere Fertigkeitsstufen kürzen. Schlüsselverlust, eine unbeobachtete Tat, eine glaubhafte Entdeckung und der spielbare nächste Morgen sind der Kern.
