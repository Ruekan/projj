# P04.1 bis P04.3 · Eine gemeinsame Außenkarte

> **K04-Status:** Die 229 × 181-m-Außenkarte bleibt die historische Laufprobe. Aschenfurts Zielausdehnung, Burg und Datenschema stehen in [K04](K04.md); kein K04-Gameplay hat diesen Stand geändert.

## P04.1 · Entscheidungen vor dem Umbau

Der Brunnen bleibt der Bezugspunkt. Die Schmiede und die Grundversorgung behalten ihre Koordinaten. Das Rathaus liegt westlich, Handel und Wohnhäuser östlich, das Handwerk nördlich. Kirche und Obdach liegen im Süden. Die Mauer umschließt den Ort mit zwei Durchfahrten. Im Osten führt die Straße zu Hof, Mühle und Scheune. Der Waldweg im Westen verbindet beide Tore außerhalb der Mauer.

- Von Platz zu Platz läuft man mit WASD oder den Pfeiltasten. Wegweiser dienen der Orientierung. E bleibt für Türen, Innenraumtreppen und Handlungen reserviert. Beim Vorbeigehen darf kein Auswahlmenü aufspringen.
- Der direkte Weg führt über die gepflasterte Marktachse. Hinter den Häusern bieten schmalere Lieferwege Deckung und Zugang zu den Nebentüren. Der längere Weg über die Mauer bietet Aussicht. Weder Geld noch Ausrüstung werden für die Rückkehr zum Brunnen benötigt. Eine Last kostet auf der längeren Route weiterhin Zeit.
- Straßen behalten zur Orientierung und Übernahme alter Spielstände ihre Namen und Kennungen. Alle Außenpositionen verwenden dieselbe Ebene. Die Innenräume, Öffnungszeiten und Eigentumsregeln bleiben bestehen. Auf der Mauer muss die Höhe über einem Durchgang auch nach dem Laden erhalten bleiben.
- Für die Probe vom Brunnen zur Bürgerhalle und zum Postzugang gehen. Durch ein Tor hinaus und durch das andere zurücklaufen. Das Gehen darf weder die Zeit anhalten noch Bestände auffrischen. Die Wand darf abseits von Treppen und Toren keinen Durchgang erlauben. Die Stadt bleibt bei Nacht zugänglich.

Die vertiefte Optimierung und systematische Belastungsprobe gehören zu P04.4. Tagespläne und die durch die Stadt laufende Bevölkerung folgen mit P05.


## P04.2 · Durch die Stadt

F5 öffnet das Hauptspiel. Am Brunnen ein paar Schritte auf die breite Straße südlich des Brotstands gehen. Nach Westen kommt zuerst das Rathaus mit der Uhr und dahinter das Wachhaus vor dem Westtor. Der Posteingang liegt hinter dem Rathaus. Nach Osten folgen die Händler und das Osttor. Die Kamera lässt sich mit Q und R drehen. Die Wegweiser am Straßenrand zeigen die Richtung an.

Die Außenkarte umfasst 229 × 181 m einschließlich Bebauung und Mauer. 25 Gebäude, 107 Innenbereiche einschließlich Höfen und elf benannte Außenbereiche nutzen weiter ihre Kennungen. Die bisherigen 16 Straßenverbindungen mit Auswahl per E entfallen. Für die verbleibenden 129 Türen und Treppen gelten weiterhin die jeweiligen Riegel und Zutrittsrechte.

An der Innenseite der Nord- und Südmauer steht jeweils etwa in der Mitte eine Holztreppe. Beide sind direkt begehbar. Auf dem 3,60 m hohen Wehrgang kannst du einmal um die Stadt gehen. Die beiden Tore sind unten frei. Automatisches Speichern berücksichtigt das Betreten und Verlassen des Wehrgangs. Version 4 unterscheidet deine Position auf und unter der Mauer. Bei älteren Spielständen bleibt die Position in Innenräumen erhalten. Auf versetzten Straßen dient die nächste frühere Haustür als Bezugspunkt. Ist der alte Standort blockiert, wird ein freier Platz in der Nähe gewählt.

## P04.3 · Vor den Toren

Die Marktstraße wechselt vor den Toren von Pflaster zu festgetretener Erde. Ein Feldweg verbindet das Osttor mit Bauernhof, Mühle und Scheune. Der Rundweg führt zwischen Bauernhof und Mauer hindurch. Nach Norden und Süden verläuft er am Waldrand entlang zum Westtor. Seitlich liegen Baumgruppen, Felsen und blühende Wiesen. Die neun eingezäunten Getreide- und Gemüseflächen einschließlich der Stadtgärten haben jeweils zwei Zugänge. Die Feldfrüchte sind Kulisse. Die Ernte gehört bisher zu keiner Spielhandlung.

## Prüfung und Grenzen

- Der Lauf in tests/world.gd sucht ab dem Brunnen Wege zu 50 Interaktionspunkten, den beiden Treppen und sechs Wegpunkten im Umland. Er geht sie über die Bewegungslogik ab. Zusätzlich prüft er alle 258 Richtungen an Übergängen, die vollständige Mauerrunde, den nächtlichen Rundweg, beide Ebenen am Osttor und die Übernahme älterer Spielstände.
- Die gerenderte Probe in tools/capture_world.gd läuft mit simulierten Tasteneingaben über das Westtor ins Freie, zurück durch die Stadt und am Osttor vorbei zur Mühle und zu den Feldern. Ein zweiter Start führt über die Nordtreppe auf die Mauer und zurück. Die Übersicht am Ende nutzt eine eigene Testkamera. Sie ist keine Kartenfunktion im Spiel.
- Werkzeuge, Modellteile und Farben aus dem bestehenden 2,5D-Spiel werden wiederverwendet. Die Außenwelt entsteht deterministisch im Spiel. Die separate 2D-Studie bleibt unverändert. Die persönliche Wegeprobe sowie die systematische Prüfung von Bildzeiten und Kollisionsgrenzen in P04.4 stehen noch aus.
