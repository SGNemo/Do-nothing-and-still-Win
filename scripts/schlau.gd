class_name Schlau
extends RefCounted
## Schlaue Automaten für die Simulation. Sie kennen nur, was ein Mensch auf dem Bildschirm sieht:
## die Karten, die eigenen Truppen, Stufen und Werte, das Leben des Kessels und die Regeln auf den Karten.
## Nie benutzen: den Zufall der Sim, künftige Karten, geheime Mischungen.
##
## Gedanke: Wie viel stärker macht mich diese Karte, jetzt und als Schritt zur nächsten Stufe?

## "schlau" nimmt, was am meisten bringt. "schlau Scharf" und so weiter sammelt zuerst Arten dieses Geschmacks.
const NAMEN: Array[String] = ["schlau", "schlau Scharf", "schlau Knallig", "schlau Spukig", "schlau Schleimig", "schlau Herzhaft", "schlau Spritzig"]
## So viel hält ein Spieler von Stufe 1 bis 3 einer Combo, als Anteil der ganzen Stärke.
static var COMBO: Array[float] = [0.0, 0.12, 0.3, 0.55]
static var VORLIEBE := 1.5 # so viel mehr zählt eine Art aus dem Plan
static var SCHRITT := 0.7 # so viel zählt der Fortschritt zu einer Stufe gegenüber der Stufe selbst
static var ZUSATZ := 0.35 # Breite: eine neue Art bringt neben Kampfkraft auch neue Wege zu Stufen
static var MINDEST := 0.35 # auslassen, wenn die beste Karte weniger als diesen Anteil einer guten bringt

## Der Geschmack eines Plans, -1 ohne Plan.
static func _geschmack(plan: Array) -> int:
	return int(plan[0]) if not plan.is_empty() else -1

static func _plan(style: String) -> Array:
	var g := NAMEN.find(style) - 1
	return [] if g < 0 else [g]

static func _passt(plan: Array, k: int) -> bool:
	return not plan.is_empty() and Geschmack.VON[k].has(plan[0])

static func stark(sim: Sim, plan: Array, count: Array, level: Array, stat: Array) -> float:
	var s := 1.5 # der Kessel selbst mit seinen Winzlingen
	for k in Sim.KINDS:
		if count[k] > 0:
			s += count[k] * (1.0 + Sim.LEVEL_BONUS * (level[k] - 1)) * (VORLIEBE if _passt(plan, k) else 1.0)
	for m in sim.mixes: # eine fertige Mischung sieht jeder
		s += 3.0 * sim.power[m]
	var gut := 1.0
	for g in Geschmack.ANZAHL:
		var n: int = sim.prise[g]
		for k in Sim.KINDS:
			if (count[k] > 0 or sim.merged.has(k)) and Geschmack.VON[k].has(g):
				n += 1
		gut += COMBO[Geschmack.stufe(n)] * (VORLIEBE if g == _geschmack(plan) else 1.0)
	return s * gut * (1.0 + 0.2 * stat[Sim.KRAFT]) * (1.0 + 0.12 * stat[Sim.TEMPO]) * (1.0 + 0.12 * stat[Sim.ZAEH]) * (1.0 + 0.06 * stat[Sim.GLUTHITZE])

## Wert einer Karte als Anteil der jetzigen Stärke.
static func wert(sim: Variant, id: String, plan: Array) -> float:
	var i := Sim.num(id)
	var c: Array = sim.count.duplicate()
	var l: Array = sim.level.duplicate()
	var s: Array = sim.stat.duplicate()
	var now := stark(sim, plan, c, l, s)
	var mal: int = sim.card_gain(id)
	match id[0]:
		"f": # Goldkarte
			return 9.0
		"w":
			return 0.45 if sim.wagons.size() < Western.bot_wagons and sim.seats_taken() >= sim.seats() - 1 else 0.02
		"h":
			return 0.4 if sim.helle < mini(Krimi.bot_licht, 1 + sim.player_level / 4) else 0.03
		"t":
			c[i] += mal
			var v := (stark(sim, plan, c, l, s) - now) / now
			if sim.count[i] == 0: # belegt einen Platz: Passt sie zu dem, was schon da ist?
				var frei: int = sim.max_kinds() - sim.kinds()
				v *= (1.0 + ZUSATZ) if plan.is_empty() or _passt(plan, i) else (0.8 if frei > 2 else 0.3)
				if sim.missing(i).max() == 0:
					v *= 1.4 # gleich bereit für eine Stufe
			return v
		"l":
			l[i] += mal
			return (stark(sim, plan, c, l, s) - now) / now * 1.05
		"s":
			s[i] += mal
			var v := (stark(sim, plan, c, l, s) - now) / now
			for k in Sim.KINDS:
				if sim.count[k] == 0 or sim.level[k] >= Sim.MAX_LEVEL or i == Sim.GLUTHITZE:
					continue
				var m: Array = sim.missing(k)
				if m[i] > 0: # ein Schritt auf dem Weg zur nächsten Stufe
					var l2 := l.duplicate()
					l2[k] += 1
					v += SCHRITT * (stark(sim, plan, c, l2, s) - now) / now * mini(mal, m[i]) / float(m[0] + m[1] + m[2] + 1)
			return v
	return Bots.score(sim, id, "ein Favorit", RandomNumberGenerator.new()) / 25.0 # unbekannte Kartenart

## Das bringt eine gute Karte in dieser Lage ungefähr, zum Vergleich fürs Auslassen.
static func ueblich(sim: Sim) -> float:
	return 0.9 / (2.0 + 0.45 * sim.player_level)

static func choose(sim: Sim, style: String) -> void:
	var plan := _plan(style)
	var best := _beste(sim, plan)
	if best[1] < ueblich(sim) and sim.can_redeal() and sim.player_level > 3:
		sim.redeal()
		best = _beste(sim, plan)
	var hold: bool = best[1] < MINDEST * ueblich(sim) and sim.hp > sim.max_hp * 0.4 and sim.player_level > 2
	match sim.pot:
		Sim.K_DRUCK:
			hold = hold or sim.will_bang() and (sim.hp < sim.max_hp * 0.6 or sim.boss != null)
		Sim.K_SUPPE: # köcheln lassen, bis es sich lohnt
			hold = sim.player_level > 2 and sim.sud < 2 and sim.hp > sim.max_hp * 0.5
	if hold or not sim.take(best[0]):
		sim.keep()

static func _beste(sim: Sim, plan: Array) -> Array:
	var out := ["", -1.0]
	for id in sim.offer:
		var v := wert(sim, id, plan)
		if v > out[1]:
			out = [id, v]
	return out
