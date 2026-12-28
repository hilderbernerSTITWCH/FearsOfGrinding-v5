class_name Ch
extends RefCounted
## Alle Daten der sechs Kapitel an einer Stelle.

static func data(n := 0) -> Dictionary:
	return ALL[(G.chapter if n == 0 else n) - 1]

static func p(de: String, en: String, price: int, cost: int, count: int, step: int, top: int, stock: int, shelf: int, col: Color) -> Array:
	return [de, en, price, cost, count, step, top, stock, shelf, col]

# Produktfelder: 0 de, 1 en, 2 Marktpreis, 3 Einkauf je Stück, 4 Bestellmenge, 5 Preisschritt, 6 Höchstpreis, 7 Lager, 8 Regal, 9 Farbe
const ALL := [
	{
		"info": ["Kartenladen · 5 Nächte · 5 Minuten pro Tag", "Card shop · 5 nights · 5 minutes per day"],
		"goal": ["Verkaufe Karten. Du hast %s Minuten, dann wird es Nacht.", "Sell cards. You have %s minutes, then night falls."],
		"most": 4, "wages": [30, 10], "pay": ["Versicherung", "Insurance"], "bonus": 100,
		"boss": ["Er war die ganze Zeit im Keller!", "He was in the cellar all along!"],
		"dark": ["Der Strom ist weg. Der Sicherungskasten ist im Keller (Treppe hinten links).", "The power is out. The fuse box is in the cellar (stairs at the back left)."],
		"de": "Kapitel 1: Der Kartenladen", "en": "Chapter 1: The card shop", "level": "res://scripts/level.gd", "music": "day",
		"day": 300.0, "nights": [150.0, 180.0, 200.0, 220.0, 270.0], "cap": 12, "max_qty": 1, "spawn": [8.0, 13.0],
		"products": [
			["Booster", "Boosters", 7, 4, 5, 1, 20, 6, 6, Color(0.8, 0.3, 0.2)],
			["Decks", "Decks", 20, 12, 2, 2, 50, 2, 2, Color(0.2, 0.6, 0.8)],
			["Sammlerboxen", "Collector boxes", 90, 60, 1, 5, 200, 0, 0, Color(0.8, 0.65, 0.2)]],
		"titles": [["Spuren im Schnee", "Tracks in the snow"], ["Die fremde Zeitung", "The strange newspaper"],
			["Der fehlende Schlüssel", "The missing key"], ["Schritte über dir", "Footsteps above"], ["Der Mann vom Dachboden", "The man in the attic"]],
		"plans": [
			[[18.0, "stalker"]],
			[[15.0, "stalker"], [65.0, "breaker"]],
			[[12.0, "stalker"], [45.0, "crawler"], [110.0, "breaker"]],
			[[10.0, "stalker"], [35.0, "crawler"], [80.0, "breaker"], [140.0, "lady"]],
			[[10.0, "stalker"], [40.0, "crawler"], [90.0, "boss"], [150.0, "lady"]]],
		"voices": ["n1", "n2", "n3", "n4", "n5"],
	},
	{
		"info": ["Milch, Wasser, Cola · 7 Nächte · 3 Minuten pro Tag", "Milk, water, cola · 7 nights · 3 minutes per day"],
		"goal": ["Fülle die Regale auf und kassiere. Du hast %s Minuten.", "Restock the shelves and ring up customers. %s minutes."],
		"most": 7, "wages": [40, 15], "pay": ["Nachtzulage", "Night bonus"], "bonus": 150,
		"boss": ["Er kam aus dem Kühlraum!", "He came out of the cold room!"],
		"dark": ["Der Strom ist weg. Der Sicherungskasten ist im Lager (hinten links).", "The power is out. The fuse box is in the storage room (back left)."],
		"de": "Kapitel 2: Der Supermarkt", "en": "Chapter 2: The supermarket", "level": "res://scripts/level_market.gd", "music": "market",
		"day": 180.0, "nights": [130.0, 140.0, 150.0, 160.0, 180.0, 200.0, 240.0], "cap": 24, "max_qty": 4, "spawn": [4.0, 7.0],
		"products": [
			["Milch", "Milk", 3, 1, 12, 1, 12, 16, 16, Color(0.92, 0.94, 0.97)],
			["Wasser", "Water", 2, 1, 12, 1, 9, 16, 16, Color(0.35, 0.65, 0.95)],
			["Cola", "Cola", 4, 2, 10, 1, 14, 14, 14, Color(0.55, 0.05, 0.05)],
			["Brot", "Bread", 5, 2, 8, 1, 16, 8, 10, Color(0.7, 0.45, 0.18)],
			["Chips", "Crisps", 4, 2, 10, 1, 14, 10, 12, Color(0.95, 0.7, 0.1)],
			["Schokolade", "Chocolate", 3, 1, 12, 1, 12, 12, 12, Color(0.3, 0.15, 0.3)]],
		"titles": [["Die erste Schicht", "First shift"], ["Eine Kamera zu viel", "One camera too many"], ["Die lange Frau", "The tall woman"],
			["Der Kühlraum", "The cold room"], ["Stromausfall", "Blackout"], ["Frische Ware", "Fresh goods"], ["Der Metzger", "The butcher"]],
		"plans": [
			[[20.0, "stalker"]],
			[[15.0, "crawler"], [60.0, "stalker"]],
			[[12.0, "lady"], [55.0, "crawler"]],
			[[12.0, "stalker"], [40.0, "crawler"], [80.0, "breaker"]],
			[[10.0, "lady"], [35.0, "crawler"], [70.0, "stalker"], [110.0, "breaker"]],
			[[10.0, "butcher"], [45.0, "crawler"], [70.0, "crawler"], [120.0, "lady"]],
			[[10.0, "stalker"], [35.0, "crawler"], [70.0, "lady"], [100.0, "butcher"], [160.0, "crawler"]]],
		"voices": ["k2_sec1", "k2_ansage", "k2_sec2", "mon_krabbler", "k2_ansage", "mon_metzger", "mon_metzger"],
	},
	{
		"info": ["Lehrer an der Pausentheke · 5 Nächte · 1:30 pro Tag · 3000 € für den Schulleiter", "Teacher at the break counter · 5 nights · 1:30 per day · 3000 € for the principal"],
		"goal": ["Quatsch mit den Schülern, verkaufe in den Pausen. %s Minuten. Ziel am Ende: 3000 € für den Schulleiter.", "Chat with the students, sell during breaks. %s minutes. Final goal: 3000 € for the principal."],
		"most": 9, "wages": [250, 75], "pay": ["Aufsichtszulage und Spenden", "Supervision pay and donations"], "bonus": 450,
		"boss": ["Er saß die ganze Zeit im Klassenzimmer!", "He was sitting in the classroom all along!"],
		"dark": ["Der Strom ist weg. Der Sicherungskasten ist im Flur, ganz links.", "The power is out. The fuse box is at the far left of the corridor."],
		"de": "Kapitel 3: Die Schule", "en": "Chapter 3: The school", "level": "res://scripts/level_school.gd", "music": "school",
		"day": 90.0, "nights": [120.0, 140.0, 160.0, 180.0, 220.0], "cap": 24, "max_qty": 3, "spawn": [1.2, 2.0],
		"products": [
			["Äpfel", "Apples", 2, 1, 15, 1, 8, 20, 20, Color(0.55, 0.75, 0.15)],
			["Brezeln", "Pretzels", 3, 1, 15, 1, 10, 20, 20, Color(0.55, 0.28, 0.08)],
			["Müsliriegel", "Granola bars", 3, 1, 15, 1, 10, 20, 20, Color(0.85, 0.55, 0.15)],
			["Kakao", "Cocoa", 4, 2, 12, 1, 12, 16, 16, Color(0.4, 0.22, 0.14)],
			["Saft", "Juice", 4, 2, 12, 1, 12, 16, 16, Color(0.95, 0.5, 0.05)],
			["Schokobrötchen", "Chocolate buns", 5, 2, 12, 1, 14, 14, 14, Color(0.75, 0.5, 0.25)]],
		"titles": [["Der erste Schultag", "First day"], ["Die Schlüssel des Hausmeisters", "The caretaker's keys"], ["Nachsitzen", "Detention"],
			["Niemand im Lehrerzimmer", "Nobody in the staff room"], ["Die Schule ist geschlossen", "School is closed"]],
		"plans": [
			[[20.0, "stalker"]],
			[[15.0, "crawler"], [65.0, "stalker"]],
			[[12.0, "lady"], [60.0, "crawler"], [100.0, "stalker"]],
			[[10.0, "stalker"], [30.0, "crawler"], [75.0, "lady"], [110.0, "crawler"]],
			[[10.0, "crawler"], [40.0, "lady"], [70.0, "janitor"], [130.0, "stalker"]]],
		"voices": ["k3_schueler2", "mon_krabbler", "mon_lang", "k3_schueler2", "mon_haus"],
	},
	{
		"info": ["Entführt im eigenen Hotel · 3 Fluchtnächte · Zeitlimit", "Kidnapped in your own hotel · 3 escape nights · time limit"],
		"goal": ["", ""],
		"most": 0, "wages": [60, 20], "pay": ["Trinkgeldkasse", "Tip jar"], "bonus": 0,
		"boss": ["Sie haben den Generalschlüssel!", "They have the master key!"],
		"dark": ["Der Strom ist weg. Der Sicherungskasten hängt im Flur.", "The power is out. The fuse box is in the corridor."],
		"end_voice": "k4_ende",
		"end": [["ENTKOMMEN", "ESCAPED"], ["Drei Nächte, ein Autoschlüssel, keine Zeugen. Das Hotel und seine Angestellten sind frei erfunden.\nWeiter geht es in Kapitel 5: Der Kanal.", "Three nights, one car key, no witnesses. The hotel and its staff are fiction.\nContinue with chapter 5: The sewer."]],
		"de": "Kapitel 4: Das Hotel", "en": "Chapter 4: The hotel", "level": "res://scripts/level_hotel.gd", "music": "hotel",
		"day": 0.0, "nights": [240.0, 260.0, 300.0], "cap": 0, "max_qty": 1, "spawn": [9.0, 12.0],
		"products": [],
		"titles": [["Zimmer Sieben", "Room seven"], ["Der Safe", "The safe"], ["Die Vordertür", "The front door"]],
		"plans": [
			[[25.0, "bellboy"], [95.0, "maid"]],
			[[18.0, "bellboy"], [50.0, "chef"], [120.0, "maid"]],
			[[12.0, "chef"], [35.0, "maid"], [65.0, "bellboy"], [110.0, "bade"], [180.0, "stalker"]]],
		"voices": ["k4_durchsage", "mon_page", "mon_koch"],
	},
	{
		"info": ["Käsestand für Ratten · 5 Nächte · 2:30 pro Tag", "Cheese stall for rats · 5 nights · 2:30 per day"],
		"goal": ["Verkaufe Käse an die Ratten. Du hast %s Minuten, dann gehen die Lichter aus.", "Sell cheese to the rats. You have %s minutes, then the lights go out."],
		"most": 7, "wages": [60, 20], "pay": ["Schutzgeld der Ratten (andersherum)", "The rats' protection money (reversed)"], "bonus": 150,
		"boss": ["Sie kam aus dem Abflussrohr!", "It came out of the drain pipe!"],
		"dark": ["Der Strom ist weg. Der Sicherungskasten ist am Kai, hinten links.", "The power is out. The fuse box is on the quay, back left."],
		"end_voice": "k5_ende",
		"end": [["AUFGESTIEGEN", "CLIMBED UP"], ["Fünf Nächte im Kanal. Die Ratten, der Käse und alles darunter sind frei erfunden.\nWeiter geht es in Kapitel 6: Die Astraldimension.", "Five nights in the sewer. The rats, the cheese and everything down there are fiction.\nContinue with chapter 6: The astral dimension."]],
		"de": "Kapitel 5: Der Kanal", "en": "Chapter 5: The sewer", "level": "res://scripts/level_sewer.gd", "music": "sewer",
		"day": 150.0, "nights": [120.0, 140.0, 160.0, 180.0, 210.0], "cap": 24, "max_qty": 3, "spawn": [3.0, 5.0],
		"products": [
			["Gouda", "Gouda", 4, 2, 10, 1, 14, 14, 14, Color(0.95, 0.72, 0.15)],
			["Emmentaler", "Emmental", 5, 2, 10, 1, 16, 12, 12, Color(0.98, 0.86, 0.4)],
			["Camembert", "Camembert", 5, 2, 10, 1, 16, 12, 12, Color(0.92, 0.9, 0.82)],
			["Stinkkäse", "Stink cheese", 6, 3, 8, 1, 18, 10, 10, Color(0.8, 0.55, 0.12)],
			["Gorgonzola", "Gorgonzola", 7, 3, 8, 1, 20, 8, 8, Color(0.75, 0.82, 0.68)],
			["Goldkäse", "Gold cheese", 15, 8, 4, 2, 40, 4, 4, Color(1.0, 0.76, 0.1)]],
		"titles": [["Unter der Straße", "Under the street"], ["Gitter wackeln", "Rattling grates"], ["Der Taucher", "The diver"],
			["Die nasse Frau", "The wet woman"], ["Der Rattenkönig", "The rat king"]],
		"plans": [
			[[20.0, "sewerrat"]],
			[[15.0, "sewerrat"], [50.0, "crawler"]],
			[[12.0, "diver"], [55.0, "sewerrat"], [85.0, "sewerrat"]],
			[[10.0, "bade"], [40.0, "crawler"], [65.0, "sewerrat"], [100.0, "diver"]],
			[[10.0, "sewerrat"], [30.0, "crawler"], [60.0, "bade"], [90.0, "ratking"]]],
		"voices": ["k5_warn", "mon_ratte", "mon_taucher", "bade_2", "mon_ratte"],
	},
	{
		"info": ["Laden zwischen den Sternen · 7 Nächte · jede Nacht nur 1 Minute", "A shop among the stars · 7 nights · each night just 1 minute"],
		"goal": ["Verkaufe Sternenzeug an die Geister. %s Minuten, dann ist es 22 Uhr.", "Sell star goods to the spirits. %s minutes, then it is 10 p.m."],
		"most": 7, "wages": [80, 30], "pay": ["Sternenlohn", "Star wages"], "bonus": 200,
		"boss": ["Er ist dir durch alle Dimensionen gefolgt!", "He followed you through every dimension!"],
		"dark": ["Die Sternenlichter sind aus. Zünde sie am Kristall hinten links an.", "The star lights are out. Relight them at the crystal, back left."],
		"end_voice": "k6_ende",
		"end": [["AUFGEWACHT", "AWAKE"], ["Sieben Nächte zu je einer Minute. Alles hier oben ist frei erfunden, vermutlich.\nDas war die letzte Tür. Fürs Erste.", "Seven nights of one minute each. Everything up here is fiction, probably.\nThat was the last door. For now."]],
		"de": "Kapitel 6: Die Astraldimension", "en": "Chapter 6: The astral dimension", "level": "res://scripts/level_astral.gd", "music": "astral",
		"day": 120.0, "nights": [60.0, 60.0, 60.0, 60.0, 60.0, 60.0, 60.0], "cap": 20, "max_qty": 2, "spawn": [3.0, 5.0],
		"products": [
			["Sternenstaub", "Stardust", 6, 3, 10, 1, 18, 12, 12, Color(0.6, 0.8, 1.0)],
			["Mondmilch", "Moon milk", 8, 4, 10, 1, 22, 10, 10, Color(0.9, 0.93, 1.0)],
			["Traumflaschen", "Bottled dreams", 9, 4, 8, 1, 26, 10, 10, Color(0.7, 0.35, 1.0)],
			["Kometensplitter", "Comet shards", 12, 6, 8, 2, 32, 8, 8, Color(0.3, 1.0, 0.85)],
			["Seelenkarten", "Soul cards", 15, 8, 6, 2, 40, 6, 6, Color(1.0, 0.4, 0.55)],
			["Zeitsand", "Time sand", 22, 12, 4, 2, 60, 4, 4, Color(1.0, 0.78, 0.25)]],
		"titles": [["Zwischen den Sternen", "Among the stars"], ["Das Ebenbild", "The double"], ["Die Lange", "The tall one"],
			["Fresser", "Devourer"], ["Nasse Sterne", "Wet stars"], ["Alle auf einmal", "All at once"], ["Die letzte Minute", "The last minute"]],
		"plans": [
			[[4.0, "devourer"]],
			[[3.0, "echo"], [20.0, "devourer"]],
			[[3.0, "devourer"], [14.0, "lady"]],
			[[2.0, "echo"], [10.0, "devourer"], [24.0, "crawler"]],
			[[2.0, "devourer"], [12.0, "bade"], [22.0, "echo"]],
			[[2.0, "lady"], [8.0, "devourer"], [18.0, "echo"], [28.0, "devourer"]],
			[[2.0, "devourer"], [6.0, "echo"], [12.0, "lady"], [18.0, "boss"], [28.0, "devourer"]]],
		"voices": ["k6_intro3", "mon_echo", "mon_lang", "mon_fresser", "mon_echo", "mon_fresser", "mon_echo"],
	},
]

const GOAL := 3000
