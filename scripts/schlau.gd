class_name Schlau
extends RefCounted
## Schlaue Automaten für die Simulation. Sie kennen nur, was ein Mensch auf dem Bildschirm sieht:
## die Karten, die eigenen Truppen, Stufen und Werte, das Leben des Kessels und die Regeln auf den Karten.
## Nie benutzen: den Zufall der Sim, künftige Karten, geheime Mischungen.
##
## Gedanke: Wie viel stärker macht mich diese Karte, jetzt und als Schritt zur nächsten Stufe?

## "schlau" nimmt, was am meisten bringt. "schlau Scharf" und so weiter sammelt zuerst Arten dieses Geschmacks.
const NAMEN: Array[String] = ["schlau", "schlau Scharf", "schlau Knallig", "schlau Spukig", "schlau Schleimig", "schlau Herzhaft", "schlau Spritzig", "schlau ohne Vorschau", "plan", "schlau breit", "schlau tief"]
## "plan" spielt auf einen festen Build hin, den tools/lauf.gd vorgibt: Karten in der Reihenfolge, in der sie wichtig sind.
static var ziel: Array[String] = []
## So viel hält ein Spieler von Stufe 1 bis 3 einer Combo, als Anteil der ganzen Stärke.
static var COMBO: Array[float] = [0.0, 0.12, 0.3, 0.55]
static var VORLIEBE := 1.5 # so viel mehr zählt eine Art aus dem Plan
static var VORAUS := 5.0 # so viele Karten plant er voraus
static var WEITBLICK := 0.6 # so viel zählt die Aussicht gegenüber sofort
static var _aussicht_jetzt := 1.0
static var NEU_AB := 0.75 # neu ziehen, wenn die beste Karte darunter liegt
static var MERKEN := 0.9 # Zweitbeste vormerken, wenn sie so gut ist
static var FRAGE := 0.6 # so viel mehr zählt eine Truppe, die auf die Leitfrage antwortet
static var _gefragt: Array[float] = []
static var SUPPE: Array[float] = [1.4, 2.4] # Suppentopf: nimmt erst, wenn es sich so sehr lohnt
static var SUD_WEG: Array[float] = [1.0, 0.7, 0.45]
static var LOG := 0.0
static var MINDEST := 0.35 # auslassen, wenn die beste Karte weniger als diesen Anteil einer guten bringt

## Der Geschmack eines Plans, -1 ohne Plan.
static func _geschmack(plan: Array) -> int:
	return int(plan[0]) if not plan.is_empty() else -1

## Spielweisen quer zum Geschmack: 1 = viele Arten, -1 = wenige Arten auf hoher Stufe
static var _weite := 0

static func _plan(sim: Sim, style: String) -> Array:
	_weite = 1 if style == "schlau breit" else -1 if style == "schlau tief" else 0
	var g := NAMEN.find(style) - 1
	_vorschau(sim, style != "schlau ohne Vorschau")
	return ZIEL if style == "plan" else [] if g < 0 or g >= Geschmack.ANZAHL else [g]

## Truppen, die auf die Leitfrage und die nächste Welle antworten, zählen mehr. Beides steht in der Vorschau.
static func _vorschau(sim: Sim, an: bool) -> void:
	_gefragt.resize(Sim.KINDS)
	_gefragt.fill(1.0)
	if not an:
		return
	for q in Fragen.offen(sim):
		if q >= 0:
			var x := FRAGE if q == sim.leitfrage() else FRAGE * 0.5
			for k in Sim.KINDS:
				_gefragt[k] += x if Fragen.HILFT[q].has(k) else -x * 0.5

static func _passt(plan: Array, k: int) -> bool:
	return not plan.is_empty() and Geschmack.VON[k].has(plan[0])

## Was der Skill des Kessels aus dieser Truppe macht, so wie es auf dem Plakat im Kino steht. Siehe kesselkunst.gd
static func _zum_kessel(sim: Sim, count: Array, level: Array) -> float:
	var arten := sim.mixes.size()
	var knallt := 0.0
	var alle := 0.01
	var beste := 0.0
	var geschmack := [0, 0, 0, 0, 0, 0]
	for k in Sim.KINDS:
		if count[k] > 0:
			var x: float = count[k] * (1.0 + Sim.LEVEL_BONUS * (level[k] - 1))
			arten += 1
			alle += x
			beste = maxf(beste, x)
			knallt += x if Geschmack.VON[k].has(Geschmack.KNALLIG) else 0.0
			for g: int in Geschmack.VON[k]:
				geschmack[g] += 1
	match sim.pot:
		Sim.K_ALT:
			return 1.0 + 0.12 * Geschmack.stufe(geschmack.max())
		Sim.K_DRUCK:
			return 1.0 + 0.6 * knallt / alle
		Sim.K_SUPPE:
			return 1.0 + Kesselkunst.SUPPE_KRAFT / pow(maxi(2, arten), 2.0) * beste / alle
		Sim.K_FONDUE:
			return 1.0 + (Sim.FONDUE_UP + 0.08) * maxi(0, arten - Sim.FONDUE_AB)
	return 1.0

static func stark(sim: Sim, plan: Array, count: Array, level: Array, stat: Array) -> float:
	var s := 1.5 # der Kessel selbst mit seinen Winzlingen
	for k in Sim.KINDS:
		if count[k] > 0:
			s += count[k] * (1.0 + Sim.LEVEL_BONUS * (level[k] - 1)) * _gefragt[k] * (1.2 if level[k] >= Sim.MAX_LEVEL else 1.0) * (VORLIEBE if _passt(plan, k) else 1.0)
	for m in sim.mixes: # eine fertige Mischung sieht jeder
		s += 3.0 * sim.power[m]
	s *= _zum_kessel(sim, count, level)
	var gut := 1.0
	if _weite != 0:
		var arten := 0
		var tiefe := 0.0
		for k in Sim.KINDS:
			if count[k] > 0:
				arten += 1
				tiefe += count[k] * (level[k] - 1)
		gut += 0.25 * arten if _weite > 0 else 0.12 * tiefe - 0.25 * maxi(0, arten - 3)
		gut = maxf(gut, 0.3)
	for g in Geschmack.ANZAHL:
		var n: int = sim.prise[g]
		for k in Sim.KINDS:
			if (count[k] > 0 or sim.merged.has(k)) and Geschmack.VON[k].has(g):
				n += 1
		gut += COMBO[Geschmack.stufe(n)] * (VORLIEBE if g == _geschmack(plan) else 1.0)
	return s * gut * (1.0 + 0.2 * stat[Sim.KRAFT]) * (1.0 + 0.12 * stat[Sim.TEMPO]) * (1.0 + 0.12 * stat[Sim.ZAEH]) * (1.0 + 0.06 * stat[Sim.GLUTHITZE])

## Wie stark kann ich mit den nächsten VORAUS Karten werden? Wer Truppen wählt, die dieselben Werte brauchen, kommt weiter.
## Rechnet mit Karten, wie sie im Schnitt kommen, nicht mit denen, die wirklich kommen.
static func aussicht(sim: Sim, plan: Array, count: Array, level: Array, stat: Array) -> float:
	var c := count.duplicate()
	var l := level.duplicate()
	var st := stat.duplicate()
	var now := stark(sim, plan, c, l, st)
	var rest := VORAUS
	var arten := c.slice(0, Sim.KINDS).filter(func(x: int) -> bool: return x > 0).size() + sim.mixes.size()
	while rest > 0.0:
		var bg := 0.0
		var was := Vector2i(-1, -1)
		var kosten := 1.0
		for k in Sim.KINDS:
			if c[k] == 0 and (arten >= sim.max_kinds() or sim.merged.has(k) or not sim.open_troops.has(k)):
				continue
			if c[k] < sim.max_count():
				c[k] += 1
				var g := log(stark(sim, plan, c, l, st) / now) / (1.3 if c[k] > 1 else 2.0)
				c[k] -= 1
				if g > bg:
					bg = g
					was = Vector2i(0, k)
					kosten = 1.3 if c[k] > 0 else 2.0
			if c[k] > 0 and l[k] < Sim.MAX_LEVEL:
				var n: Array = Sim.NEEDS[k][l[k] - 1]
				var alt := st.duplicate()
				var teuer := 1.0
				for x in 3:
					teuer += 1.3 * maxi(0, n[x] - st[x])
					st[x] = maxi(st[x], n[x])
				if teuer <= rest + 1.0:
					l[k] += 1
					var g := log(stark(sim, plan, c, l, st) / now) / teuer
					l[k] -= 1
					if g > bg:
						bg = g
						was = Vector2i(1, k)
						kosten = teuer
				st = alt
		if was.x < 0:
			break
		if was.x == 0:
			arten += 1 if c[was.y] == 0 else 0
			c[was.y] += 1
		else:
			for x in 3:
				st[x] = maxi(st[x], Sim.NEEDS[was.y][l[was.y] - 1][x])
			l[was.y] += 1
		rest -= kosten
		now = stark(sim, plan, c, l, st)
	return now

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
		"g":
			return GEWUERZ[i] * _anteil(sim, id, plan)
		"p":
			return _handel(sim, i, plan)
		"m":
			return _meister(sim, i, plan)
		"w":
			return 0.45 if sim.wagons.size() < Western.bot_wagons and sim.seats_taken() >= sim.seats() - 1 else 0.02
		"h":
			return 0.4 if sim.helle < mini(Krimi.bot_licht, 1 + sim.player_level / 4) else 0.03
		"t":
			c[i] += mal
		"l":
			l[i] += mal
		"s":
			s[i] += mal
		_:
			return Bots.score(sim, id, "ein Favorit", RandomNumberGenerator.new()) / 25.0 # unbekannte Kartenart
	var jetzt := stark(sim, plan, c, l, s) / now - 1.0
	var spaeter := aussicht(sim, plan, c, l, s) / _aussicht_jetzt - 1.0
	return lerpf(jetzt, spaeter, WEITBLICK)
## So viel traut ein Spieler einem Gewürz zu, wenn es zur ganzen Truppe passt.
static var GEWUERZ: Array[float] = [0.35, 0.4, 0.35, 0.3, 0.3, 0.3, 0.4, 0.15, 0.25, 0.3, 0.4, 0.45]

## Anteil der Truppe, dem die Karte hilft, wie die Bilder auf der Karte. Mit Plan zählt, was noch kommt, ein wenig mit.
static func _anteil(sim: Sim, id: String, plan: Array) -> float:
	var a := Karten.anteil(sim, id)
	return maxf(a, 0.6) if id[0] == "g" and not plan.is_empty() and Sim.num(id) / 2 == plan[0] else a

static func _handel(sim: Sim, i: int, plan: Array) -> float:
	match i:
		Karten.LIMIT:
			return 0.25 if sim.hp > sim.max_hp * 0.8 else 0.0
		Karten.KOST:
			return 0.35 * _anteil(sim, "p1", plan) - 0.1
		Karten.GEPAECK:
			return 0.3 * _anteil(sim, "p2", plan) - 0.1 if Karten.knallt(sim.beste_art()) else 0.0
		Karten.PERSONAL:
			return 0.45 - 2.0 / (4.0 + sim.player_level)
		Karten.KUECHE:
			return 0.1 if sim.player_level < 7 else 0.0
		Karten.PUMP: # zwei Karten sofort gegen ein Fünftel der künftigen
			return 1.6 * ueblich(sim) - 0.012 * maxi(0, 26 - sim.player_level) * ueblich(sim) / 0.1
		Karten.BESETZUNG:
			return 0.55 if sim.kinds() == sim.max_kinds() - 1 else 0.05
		Karten.LOCKSTOFF:
			return 0.08 if sim.hp > sim.max_hp * 0.9 else 0.0
	return 0.0

static func _meister(sim: Sim, i: int, plan: Array) -> float:
	var a := _anteil(sim, "m%d" % i, plan)
	match i:
		Karten.HAUPTROLLE:
			return 1.5 * a - 0.5
		Karten.BUFFET:
			return 0.09 * sim.kinds() - (0.3 if sim.count.max() > 2 else 0.05)
		Karten.GEISTERSTUNDE:
			return 0.35 * a
		Karten.PULVERFASS:
			return 1.1 * a - 0.3
		Karten.GAREN:
			return 2.0 * a - 0.35
		Karten.DICKSCHAEDEL:
			return 0.15 * sim.stat[Sim.ZAEH] - 0.05
		Karten.FASTENKUR:
			return 0.05 * sim.kept - 0.05
		Karten.VERSTAERKER:
			var v := -0.2
			for g in Geschmack.ANZAHL:
				v += COMBO[Geschmack.stufe(sim.aroma[g] + 1)] - COMBO[Geschmack.stufe(sim.aroma[g])] if sim.aroma[g] >= 2 else 0.0
			return v
	return 0.0

## Das bringt eine gute Karte in dieser Lage ungefähr, zum Vergleich fürs Auslassen.
static func ueblich(sim: Sim) -> float:
	return 0.9 / (2.0 + 0.45 * sim.player_level)

static func choose(sim: Sim, style: String) -> void:
	var plan := _plan(sim, style)
	var best := _beste(sim, plan)
	while best[1] < NEU_AB * ueblich(sim) and sim.can_redeal() and sim.player_level > 3:
		sim.redeal()
		best = _beste(sim, plan)
	if LOG > 0.0:
		print("L;%d;%.3f;%s" % [sim.player_level, best[1], best[0]])
	var hold: bool = best[1] < MINDEST * ueblich(sim) and sim.hp > sim.max_hp * 0.4 and sim.player_level > 2
	match sim.pot:
		Sim.K_DRUCK:
			hold = hold or sim.will_bang() and (sim.hp < sim.max_hp * 0.6 or sim.boss != null)
		Sim.K_SUPPE: # köcheln lassen, bis es sich lohnt
			hold = sim.player_level > 2 and sim.sud < 2 and sim.hp > sim.max_hp * 0.5 and best[1] < SUPPE[sim.sud] * ueblich(sim)
	if sim.pinned == best[0] or sim.pinned == "" and best[2] != "": # das Zweitbeste für später aufheben
		if best[3] > MERKEN * ueblich(sim) and best[2] != "" and best[2] != sim.pinned:
			sim.pin(best[2])
	Bots.nimm(sim, "" if hold else best[0])

const ZIEL := [-7]

## Was zum Build gehört, geht vor. Fremde Arten nur, wenn nach ihm noch Platz ist oder er ohne sie den Anfang nicht übersteht.
static func _fuers_ziel(sim: Sim, id: String, v: float, ueb: float) -> float:
	var i := Sim.num(id)
	var w := ziel.find(id)
	if w >= 0:
		if id[0] != "t" or sim.count[i] == 0:
			return maxf(v, ueb) * (3.0 - 0.08 * w)
		return v * 1.5
	if id[0] == "t" and sim.count[i] == 0:
		var offen := ziel.filter(func(z: String) -> bool: return z[0] == "t" and not sim.dabei(Sim.num(z))).size()
		return v * 0.5 if sim.kinds() + offen < sim.max_kinds() else 0.0
	if id[0] == "l":
		return v * (1.5 if ziel.has("t%d" % i) else 0.6)
	if id[0] == "s":
		return v * (1.6 if ziel.has("s%d" % i) else 0.8)
	if id[0] == "m" and ziel.any(func(z: String) -> bool: return z[0] == "m"):
		return 0.0 # der Platz ist vergeben
	return v

## Beste Karte mit Wert, dann die zweitbeste.
static func _beste(sim: Sim, plan: Array) -> Array:
	var out := ["", -1.0, "", -1.0]
	_aussicht_jetzt = aussicht(sim, plan, sim.count, sim.level, sim.stat)
	var ueb := ueblich(sim)
	for id in sim.offer:
		var v := wert(sim, id, plan) if plan != ZIEL else _fuers_ziel(sim, id, wert(sim, id, []), ueb)
		if sim.pot == Sim.K_SUPPE and "gpm".contains(id[0]): # was nur einmal zählt, verschwendet den Sud
			v *= SUD_WEG[sim.sud]
		if v > out[1]:
			out = [id, v, out[0], out[1]]
		elif v > out[3]:
			out[2] = id
			out[3] = v
	return out
