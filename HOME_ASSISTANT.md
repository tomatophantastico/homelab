# Home Assistant Setup

Die Wohnung liegt im 3. Stock in der Breitkopfstr. 24, Leipzig.
Das Haus ist Baujahr 2021 und gut gedämmt & mit ausschliesslich großen, bodentiefen Fenstern.
Die Breitkopfstrasse hat eine Nord-Süd Ausrichtung.
Das Haus hat Fenster nach Osten und Westen.
Die Nord-Südachse ist um ca. 10 Grad nach Osten gekippt.

## Räume

### Kammer

Vorratskammer, innenliegend

### Kleines Bad

Bad, innenliegend
Dusche + WC

### Grosses Bad

Bad, innenliegend
WC + Badewanne

### Flur

Kein Tageslicht.
3 Lampen, mehrere Tasten mit Relais

### Wohnzimmer/Küche

Wohnküche, mit Balkon.
Richtung Westen
2 Raffstore
Der Balkon-Raffstore soll nicht zu mehr als ca. 60% (genauer Wert wird bestimmt) geschlossen werden, da der Raffstore sonst auf dem Sessel aufliegt.

### Schlafzimmer

Elternschlafzimmer
Richtung Osten
1 Raffstore

### Kinderzimmer Oskar

Richtung Osten
Zugang zum Ostbalkon
1 Raffstore

### Kinderzimmer Charlotte

Zugang zum Ostbalkon
Richtung Osten
1 Raffstore

## Beleuchtung

Wenn möglich, soll die Beleuchtung sich den Tageszeiten anpassen.

Im Flur soll zudem ein Nachtlicht einschalten: Wenn das Licht nach 21:30 noch an ist, dann soll nur das Panel mit minimaler Helligkeit brennen.

Nach dem Wiederanschalten soll dann die Ziel-Einstellung vorgenommen werden
(Correct-after-power-on).

Future Work: Flurlicht wird auf Dauerstrom gestellt, im Sicherungskasten wird die Tasterbetätigung abgenommen.

## Hitzeschutz Automatik

Die Raffstores sind shelly 2pm gen2.
https://medium.com/@lukasvice/a-utility-script-for-controlling-venetian-blinds-with-shelly-in-home-assistant-2e5cbf2d8d5f

TODO: Laut HA sind die verbauten Geräte Shelly 2.5 (Gen1), nicht 2PM Gen2 — kein natives Lamellen-Tilt, Steuerung nur per Skript/Zeitimpulsen; fürs Schlafzimmer ggf. gleich ein Gen2/Gen3 2PM kaufen.

Die Wohnung besitzt keine Klimatisierung.
Der Hitzeschutz wird durch die aussenliegenden Raffstores gewährleistet.
Die Raffstores sind relativ leicht und können auch von den Kindern angehoben werden.
Der Raffstore zum West-Balkon wird grundsätzlich nicht vollständig runtergefahren.
Es besteht dadurch keine Gefahr des Ausschließens.

Dies soll durch einen an- und abstellbaren Automatikmodus gewährleistet werden.
Dieser soll zentral abstellbar sein.
Die Automatik ist bei einer definierbaren Vorhersage-Temperatur aktiv.
Da kein Windmesser verbaut ist, muss ein automatisches Hochfahren der Raffstores implementiert werden.
Vorschlag: Bei vorhandener DWD-Unwetterwarnung mit Windbezug werden die Raffstores hochgefahren. Nach Beendigung wird das Automatikprogramm fortgeführt.

Wenn im Automatik-Modus ein Raffstore manuell betätigt wird, ist dieser für den heutigen Tag aus der Automatik rausgenommen.

TODO: Widerspruch zur Ost-Sequenz — das manuelle Runterfahren nach der Zu-Bett-Geh-Zeit ist dort der Einstieg in die Automatik, würde den Raffstore nach dieser Regel aber für den Tag ausschließen; Ausnahme und Ende des Overrides definieren.

Grundsätzlich soll ein Raffstore nur runtergefahren sein, wenn die Sonne darauf scheint.
Damit aber vor allem morgens keine Lärmbelästigung stattfindet, sollte eine typische Sequenz im Automatik-Modus so sein:

Wenn der Automatik-Modus aktiv ist und nach der eingestellten Zu-Bett-Geh-Zeit:

- der Raffstore bereits runtergefahren ist
- oder zwischen der Zu-Bett-Geh-Zeit in einem der ostwärtigen Räumen der Raffstore vollständig runtergefahren
  => Also der nach Zu-Bett-Geh-Zeit der Raffstore den Zustand "geschlossen" erreicht hat.
  => Der Raffstore wird also nicht automatisch runtergefahren.

* Stellt er die Lamellen horizontal um eine hohe Luftzirkulation zu ermöglichen
* Mit dem Aufgang der Sonne (zusätzlich zum Horizont sind ca. 15° von angrenzenden Häusern bedeckt) werden die Lamellen geschlossen.
* Zur Weckzeit werden die Lamellen auf einen Winkel gestellt, der einen leichten Lichteinfall ermöglicht.
* 30 min später werden die Lamellen wieder vollständig geschlossen.
* Sobald die Sonne die Fenster nicht mehr erreicht, wird der Raffstore vollständig geöffnet.

Für jeden ostwärtigen Raum gibt es eine einstellbare Zu-Bett-Geh-Zeit und eine Weckzeit.
Zu jedem Raum gibt es noch einen:

- Abwesenheits-Modus: Die Raffstores werden mit Sonnenaufgang runtergefahren
- Wochenend-Modus: Die Raffstores ignorieren die Weckzeiten und bleiben geschlossen. Automatisch am Wochenende aktiv.

TODO: Klären, ob im Wochenend-Modus nur die Weckzeit-Schritte entfallen und das vollständige Öffnen bei Sonnenaustritt weiterhin gilt.

Aktuell werden die Kinder noch ins Bett gebracht, so dass der Sonnenschutz nicht vergessen wird.

Die westseitigen Raffstores sollen sich so verhalten:

- wenn nachmittags die Sonne die Fenster bescheint, schließen diese sich zum definierten Maximum.
- mit dem Untergang der Sonne (horizont + ca. 10°) öffnen diese sich wieder vollständig.
- über eine Fernbedienung soll die synchrone Steuerung der west-seitigen Raffstores möglich sein.

TODO: Fernbedienung festlegen (welches Gerät, z.B. BILRESA) und Tasten-Mapping definieren.
