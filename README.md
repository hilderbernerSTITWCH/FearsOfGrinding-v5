# FEARS OF GRINDING (Version 5)

Horrorspiel für Godot 4.7. Tagsüber verkaufst du, nachts verteidigst du dich.

## Starten
1. ZIP in einen neuen Ordner entpacken.
2. Godot 4.7 öffnen, "Importieren", `project.godot` auswählen.
3. F5. Beim ersten Öffnen importiert Godot Bilder und Stimmen, das dauert kurz.

Dein Spielstand aus Version 3 oder 4 wird beim ersten Start übernommen.

**Windows ohne Godot:** die `FearsOfGrinding.exe` aus dem Windows-Paket starten. Sie ist nicht signiert,
Windows warnt deshalb eventuell ("Weitere Informationen" → "Trotzdem ausführen").

## Neu in Version 5
- Kapitel 4 (Hotel), 5 (Kanal) und 6 (Astraldimension)
- 30 geheime Enden, 5 je Kapitel. Hinweise im Hauptmenü unter "Geheime Enden"
- 5 Schwierigkeiten: Superleicht, Leicht, Mittel, SCHWER, Alptraum
- Neue Stimmen (jedes "Danke, schönen Tag noch" als Frau und als Mann), neue Monster,
  die Frau im Bikini, die tagsüber hereinkommt
- Zwischensequenzen mit Kamerafahrten, Blenden, Titelkarten und Filmkorn, neue Töne und Musik
- Anbauten: Scheune (Kap. 1), Getränkemarkt (Kap. 2), Turnhalle (Kap. 3)
- Der Fernseher in Kapitel 1 steht nicht mehr in der Treppe

## Kapitel
Alle sechs Kapitel sind im Hauptmenü direkt wählbar.

| Kapitel | Tagsüber | Zeit | Nächte |
|---|---|---|---|
| 1 Der Kartenladen | Karten, Booster, Sammlung | 5:00 pro Tag | 5 |
| 2 Der Supermarkt | Milch, Wasser, Cola, Brot, Chips, Schokolade | 3:00 pro Tag | 7 |
| 3 Die Schule | Als Lehrer Snacks an der Pausentheke | 1:30 pro Tag | 5 |
| 4 Das Hotel | Kein Laden: entführt, du musst entkommen | 4:00 bis 5:00 pro Nacht | 3 |
| 5 Der Kanal | Käse an Ratten verkaufen | 2:30 pro Tag | 5 |
| 6 Die Astraldimension | Sternenzeug an Geister, Portal zur zweiten Insel | 2:00 pro Tag, **1:00 pro Nacht** (22 bis 0 Uhr) | 7 |

Kapitel 3 verlangt am Ende mindestens 3.000 € für den Schulleiter. Booster kannst du 5 pro Tag öffnen.

**Kapitel 4:** Nacht 1 raus aus Zimmer 7 und durch den Flur, Nacht 2 der Safe, Nacht 3 die Vordertür.
Läuft die Zeit ab, fangen sie dich. Geldumschläge zählen für die Season-Note.

**Kapitel 6:** Um Mitternacht schläfst du ein, die Nacht ist dann geschafft.

## SEASON 1: START GRINDING
Jede geschaffte Nacht bekommt eine Note von A+ bis F und XP (30 Stufen mit Titeln, Jacken,
Hüten, Lampenfarben, Schläger-Skins, Hundefarben und Geld).

**A+** = Umsatzziel erreicht **und** mindestens 1 Kill. Sterben = F. Teufelsgeld zählt nur halb.

| Schwierigkeit | Kap. 1 | Kap. 2 | Kap. 3 | Kap. 4 | Kap. 5 | Kap. 6 | XP bei A+ |
|---|---|---|---|---|---|---|---|
| Superleicht | 2.500 | 2.500 | 2.500 | 2.500 | 2.500 | 2.500 | 500 |
| Leicht | 440 | 190 | 180 | 360 | 300 | 380 | 1.000 |
| Mittel | 480 | 200 | 180 | 360 | 320 | 400 | 1.600 |
| SCHWER | 470 | 200 | 170 | 360 | 310 | 390 | 2.000 |
| Alptraum | 460 | 190 | 160 | 360 | 290 | 370 | 2.500 |

Auf Superleicht zahlen Kunden jeden Preis; stell ihn am PC hoch, sonst schaffst du die 2.500 € nicht.

## Online-Koop (2 Spieler)
Beide brauchen **dieselbe Version** des Spiels. Hauptmenü → "ONLINE-KOOP mit Freund".

**Weg 1: Raum-Code (übers Internet)**
1. Du: "Raum-Code erzeugen" und den Code (z. B. `1-ABC234`) an deinen Freund schicken.
2. Freund: Code eintippen → "Mit Code beitreten".
3. Du (Host) startest.

Das läuft über kostenlose öffentliche Vermittlungsserver (MQTT: broker.hivemq.com, broker.emqx.io,
test.mosquitto.org, Port 1883). Ich konnte diese Server nicht erreichen; getestet ist der Weg nur
mit einem lokalen Server. Die Server gehören Dritten, sind ohne Verschlüsselung und ohne Garantie.
Sendet also nichts Privates darüber, der Code gehört nur zu euch beiden.

**Weg 2: Direkt per IP (gleiches WLAN, VPN wie Tailscale/Hamachi oder Portfreigabe)**
1. Du: "Direkt hosten". Die angezeigte IP weitergeben.
2. Freund: IP eintippen → "Per IP beitreten".

Port: **24872 UDP** (in der Windows-Firewall beim ersten Start erlauben).

Wenn Weg 1 ruckelt oder nicht verbindet, nimm Weg 2. Der Spielstand des Hosts zählt.
Online pausiert das Menü das Spiel nicht. Die Dachboden-Zwischensequenz in Nacht 5 sieht nur der Host.
PC und iPad sollen zusammen spielen können (gleicher Online-Modus). Getestet habe ich das nur mit
zwei Instanzen auf einem Rechner, nie zwischen PC und iPad. Am besten hostet der PC.

## iPad / iOS
Das Spiel hat Touch-Steuerung (links Stick, rechts wischen zum Umsehen, Knöpfe für Aktionen).
Nach dem Export-Bau ist die App **unsigniert**; das Signieren übernimmst du.

**Ohne eigenen Mac (GitHub):**
1. Neues GitHub-Repository anlegen und den Inhalt dieses Ordners hochladen,
   auch den versteckten Ordner `.github` (am einfachsten mit GitHub Desktop).
2. Im Repository: "Actions" → "iPad-Build (unsignierte IPA)" → "Run workflow".
3. Danach unten beim Lauf `FearsOfGrinding-unsigniert` herunterladen, entpacken, signieren lassen.

**Mit Mac:**
1. Godot 4.7 + Export-Vorlagen installieren, Projekt öffnen.
2. Projekt → Exportieren → "iOS". Bei "App Store Team ID" deine eigene ID eintragen
   (dort steht der Platzhalter `ABCDE12345`), ggf. die Bundle-ID ändern.
3. Exportieren, das erzeugte Xcode-Projekt öffnen und bauen.

Stand: Das Erzeugen des Xcode-Projekts habe ich hier durchgeführt. Den Bau in Xcode, den
GitHub-Ablauf und das Spielen auf einem echten iPad konnte ich nicht testen.
Ein iPad ab A12-Chip wird vorausgesetzt. Ruckelt es: Einstellungen → Grafik "Niedrig".

## Gegner
Maskierte, Einbrecher, der Mann vom Dachboden, der Krabbler, die lange Frau (steht still, solange
jemand hinsieht), der Metzger, der Hausmeister. Neu: Page, Zimmermädchen und Koch im Hotel,
Kanalratten, der Taucher, der Rattenkönig, die nasse Frau, der Fresser und dein Ebenbild.

## Grafik
Einstellungen → Grafik: Niedrig, Hoch (Standard am PC), Ultra (starke Grafikkarte nötig).

## Steuerung
WASD, Maus, Shift rennen, Strg ducken (schleichen), E benutzen, F Lampe, Linksklick angreifen,
1/2 Waffe, G Falle, H Verband, Tab Sammlung (Kapitel 1), Esc Pause, F11 Vollbild.
Xbox-360-Controller: Spieler 2 im Splitscreen (Hauptmenü "Spieler: 2"), allein auch für Spieler 1.

## Eigene Töne und Bilder
- Lege OGG-Dateien nach `assets/audio/` (Name wie der Ton, z. B. `bark.ogg`), sie ersetzen die erzeugten.
- Poster, Fotos und Karten liegen in `assets/art/` und lassen sich 1:1 austauschen.

Quellen und Lizenzen: `docs/sources.md`.
