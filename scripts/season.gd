class_name Season
extends RefCounted
## SEASON 1: START GRINDING. Jede geschaffte Nacht bekommt eine Note (A+ bis F) und XP.

const TIERS := 30
const XP_PER_TIER := 1000

# Geldziel für A+ je Schwierigkeit und Kapitel. Dazu braucht es mindestens einen Kill.
# Sehr leicht: vom Spieler gewünscht. Die anderen Werte liegen bei rund 75–85 % dessen,
# was tests/income.gd als fehlerfreier Bot an einem Tag umsetzt.
const TARGETS := {
	"veryeasy": [2500, 2500, 2500, 2500, 2500, 2500],
	"easy": [440, 190, 180, 360, 300, 380],
	"normal": [480, 200, 180, 360, 320, 400],
	"hard": [470, 200, 170, 360, 310, 390],
	"nightmare": [460, 190, 160, 360, 290, 370],
}
const BASE_XP := {"A+": 1000, "A": 750, "B": 550, "C": 400, "D": 250, "E": 150, "F": 100}
const DIFF_XP := {"veryeasy": 0.5, "easy": 1.0, "normal": 1.6, "hard": 2.0, "nightmare": 2.5}

# Belohnung je Stufe: [Art, Wert]
const REWARDS := [
	["money", 150], ["title", ["Lehrling", "Apprentice"]], ["jacket", 7], ["money", 200], ["hat", 4],
	["torch", 1], ["jacket", 8], ["money", 300], ["title", ["Nachtschicht", "Night Shift"]], ["skin", 1],
	["dog", 4], ["money", 300], ["jacket", 9], ["torch", 2], ["hat", 5],
	["title", ["Geldjäger", "Money Hunter"]], ["money", 400], ["skin", 2], ["dog", 5], ["jacket", 10],
	["torch", 3], ["money", 500], ["title", ["Unkündbar", "Unfireable"]], ["hat", 6], ["jacket", 11],
	["money", 600], ["skin", 3], ["torch", 4], ["money", 800], ["hat", 7],
]

const EXTRA_JACKETS := {7: Color(0.55, 0.22, 0.02), 8: Color(0.02, 0.22, 0.24), 9: Color(0.34, 0.02, 0.36), 10: Color(0.02, 0.02, 0.02), 11: Color(0.55, 0.4, 0.04)}
const TORCHES := [["Weiß", "White"], ["Eisblau", "Ice blue"], ["Giftgrün", "Toxic green"], ["Blutrot", "Blood red"], ["Gold", "Gold"]]
const TORCH_COLORS := [Color(0.95, 0.93, 0.85), Color(0.55, 0.78, 1.0), Color(0.6, 1.0, 0.45), Color(1.0, 0.35, 0.28), Color(1.0, 0.78, 0.35)]
const SKINS := [["Holz", "Wood"], ["Blutig", "Bloody"], ["Neon", "Neon"], ["Gold", "Gold"]]
const HATS := [["keine", "none"], ["Kappe", "cap"], ["Hut", "hat"], ["Mütze", "beanie"], ["Stirnlampe", "headlamp"], ["Zylinder", "top hat"], ["Kürbis", "pumpkin"], ["Krone", "crown"]]

static func target(diff: String, chapter: int) -> int:
	return TARGETS[diff][chapter - 1]

## Umsatz, der für die Note zählt. Teufelsgeld zählt nur halb und höchstens bis zum
## halben Ziel, sonst wäre der Stab der einzige Weg zu A+.
static func counted(total: int, devil: int, goal: int) -> int:
	return maxi(0, total - devil) + mini(devil / 2, goal / 2)

## r: {money, devil, kills, hp, downs, died}
static func grade(r: Dictionary, diff: String, chapter: int) -> Dictionary:
	var goal := target(diff, chapter)
	var money := counted(int(r["money"]), int(r.get("devil", 0)), goal)
	var share := clampf(float(money) / goal, 0.0, 1.0)
	var score := 80.0 * share
	if int(r["kills"]) >= 1:
		score += 12.0
	if int(r.get("downs", 0)) == 0:
		score += 8.0 * clampf(float(r.get("hp", 1.0)), 0.0, 1.0)
	var letter := "F"
	if r.get("died", false):
		letter = "F"
	elif money >= goal and int(r["kills"]) >= 1:
		letter = "A+"
	elif score >= 85.0:
		letter = "A"
	elif score >= 70.0:
		letter = "B"
	elif score >= 55.0:
		letter = "C"
	elif score >= 40.0:
		letter = "D"
	elif score >= 25.0:
		letter = "E"
	var xp := 0 if r.get("died", false) else roundi(BASE_XP[letter] * DIFF_XP[diff])
	return {"grade": letter, "xp": xp, "money": money, "goal": goal, "kills": int(r["kills"]), "score": roundi(score)}

static func tier() -> int:
	return mini(TIERS, int(G.season["xp"]) / XP_PER_TIER)

## XP gutschreiben und neue Stufen auszahlen. Liefert die Texte der neuen Belohnungen.
static func add(result: Dictionary) -> Array:
	var before := tier()
	G.season["xp"] = int(G.season["xp"]) + int(result["xp"])
	G.season["nights"] = int(G.season["nights"]) + 1
	var letters: Array = ["F", "E", "D", "C", "B", "A", "A+"]
	if letters.find(result["grade"]) > letters.find(G.season.get("best", "F")):
		G.season["best"] = result["grade"]
	var out: Array = []
	for i in range(before, tier()):
		var r: Array = REWARDS[i]
		if r[0] == "money":
			G.bank += r[1]
		elif r[0] == "title":
			G.season["title"] = i
		out.append(describe(i))
	return out

static func unlocked(kind: String, value: int) -> bool:
	for i in tier():
		if REWARDS[i][0] == kind and REWARDS[i][1] is int and REWARDS[i][1] == value:
			return true
	return false

static func describe(i: int) -> String:
	var r: Array = REWARDS[i]
	match r[0]:
		"money":
			return G.t("+%d € aufs Konto", "+%d € to your account") % r[1]
		"title":
			return G.t("Titel „%s“", "Title \"%s\"") % G.t(r[1][0], r[1][1])
		"jacket":
			return G.t("Neue Jackenfarbe %d", "New jacket colour %d") % (r[1] - 6)
		"hat":
			return G.t("Kopfschmuck: %s", "Headwear: %s") % G.t(HATS[r[1]][0], HATS[r[1]][1])
		"torch":
			return G.t("Lampenfarbe: %s", "Torch colour: %s") % G.t(TORCHES[r[1]][0], TORCHES[r[1]][1])
		"skin":
			return G.t("Schläger-Skin: %s", "Bat skin: %s") % G.t(SKINS[r[1]][0], SKINS[r[1]][1])
		"dog":
			return G.t("Neue Hundefarbe %d", "New dog colour %d") % (r[1] - 3)
	return ""

static func title_text() -> String:
	var i := int(G.season.get("title", -1))
	if i < 0 or i >= REWARDS.size():
		return ""
	return G.t(REWARDS[i][1][0], REWARDS[i][1][1])
