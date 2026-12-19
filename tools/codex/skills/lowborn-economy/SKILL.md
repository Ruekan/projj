---
name: lowborn-economy
description: Für LOWBORN-Balancing, Preisbildung, Produktionsketten, Geld- und Warenflüsse sowie die Auswertung von Wirtschaftstests.
---

# LOWBORN · economy

In K04 erst die modellierte Kette und S02 prüfen; Preise, Kassen und Erträge bleiben Annahmen, bis P34 sie mit produktiven Regeln misst.

1. Nutze die Regeln aus docs/DESIGN.md und die Testprofile in docs/QUALITY.md. Teste nur implementierte produktive GDScript-Regeln. Python koordiniert und wertet aus.
2. Vergleiche dieselben Profile und Seeds vor und nach einer Änderung. Bilanziere Anfangsbestand, Quellen, Senken, Transfers und Endbestand je Ware und Geld. Prüfe Rundungen, negative Bestände, Duplikate, wiederholbare Handelskreise und fehlgeschlagene Transaktionen.
3. Vergleiche Verfügbarkeit, Preise, Löhne, Mieten, legale und illegale Nettoerträge, Bestrafung und Aufstieg. Suche Armutsspiralen und prüfe den Wiedereinstieg ohne Besitz. Untersuche Extremfälle neben Medianen.
4. Trenne harte Invarianten von Balancezielen. Belege Abweichungen mit Seed, Tag und minimalem Ablauf. Schlage eine isolierte Stellschraube und den Kontrolllauf vor.
5. Für die erste Fassung gelten die Testwerte in docs/K03.md. Bilanziere Beute aus Sicht von Opfer, Träger und Hehler samt Herkunft, begrenzter Kasse und externem Abfluss. Vergleiche Nettoerlös und Zeit bis zur nächsten Mahlzeit bei Erfolg, Abbruch, Entdeckung und Haft mit dem Tagelohn. Prüfe Teilverkauf, fehlenden Nachschub, Rückgabe und wiederholtes Laden.
