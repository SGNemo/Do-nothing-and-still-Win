class_name Variante
extends RefCounted
## Varianten der Truppen, freigeschaltet mit Ruhm. Vor dem Run wählt man je Truppe eine, das Original geht immer.
## Eine Variante ist nicht stärker, sondern anders: Sie steigt mit anderen Werten auf, hat andere Körper und eskaliert auf ihre eigene Art.
## Jede Truppe hat so für jeden der drei Werte eine Fassung. Texte, Preise und Regeln stehen hier, Bilder in variantenbild.gd, Kauf in save.gd.
## Neue Variante: Zeile in LISTE, Fall in takt() (oder burst, roller), Bild in variantenbild.gd und tools/werkstatt/varianten.py, englischer Text.

const T := Sim.TICK
const K := Sim.KRAFT
const Z := Sim.ZAEH
const TE := Sim.TEMPO
static var PREIS: Array[int] = [0, 400, 900] # Original, zweite, dritte Fassung

## werte: welche zwei Werte sie braucht, der wichtigere zuerst. figuren: je Karte (0 wie das Original). leib: Leben und Schaden je Figur. gross: Größe im Bild.
## text: was sie tut. rausch: was nach dem Ausrasten passiert. stark: gleicht aus, wie gut der Ausraster trifft.
static var LISTE: Array = [
	[{"id": "werfer", "name": "Knochenwerfer", "text": "Wirft Knochen wie Bumerangs durch die Reihen", "rausch": "Knochen fliegen wie Bumerangs durch alle durch und zurück", "werte": [TE, K], "figuren": 0, "leib": 1.0, "gross": 1.0, "stark": 1.0, "farbe": "ffb46a"},
		{"id": "riese", "name": "Klapperriese", "text": "Einer statt drei, dafür riesig. Springt mitten hinein", "rausch": "Springt in den dicksten Haufen, dabei stehen Gefallene für dich auf", "werte": [K, Z], "figuren": 1, "leib": 2.6, "gross": 1.4, "stark": 1.0, "farbe": "b9c4ff"}],
	[{"id": "kleber", "name": "Klebeschleim", "text": "Saugt erst alle zu sich heran, dann knallt er", "rausch": "Zieht einen ganzen Haufen zusammen, dann knallt es in der Mitte", "werte": [Z, K], "figuren": 0, "leib": 1.0, "gross": 1.1, "stark": 1.25, "farbe": "ff9ad2"},
		{"id": "flummi", "name": "Flummischleim", "text": "Hüpft weiter, statt nur einmal zu platzen", "rausch": "Hüpft von Haufen zu Haufen, jeder Aufprall knallt", "werte": [TE, K], "figuren": 0, "leib": 1.0, "gross": 0.85, "stark": 1.0, "farbe": "7fe0ff"}],
	[{"id": "gewitter", "name": "Gewitterlicht", "text": "Lässt Blitze vom Himmel fallen", "rausch": "Blitze schlagen überall in die Horde ein", "werte": [K, TE], "figuren": 0, "leib": 1.0, "gross": 1.15, "stark": 1.0, "farbe": "ffe14a"},
		{"id": "zaun", "name": "Stromzaun", "text": "Drei Lichter spannen einen Zaun um den Kessel", "rausch": "Der Zaun um den Kessel steht unter Strom. Mehr Lichter, größerer Zaun", "werte": [Z, TE], "figuren": 3, "leib": 1.0, "gross": 1.0, "stark": 1.4, "farbe": "ff8ae0"}],
	[{"id": "gegnerwerfer", "name": "Gegnerwerfer", "text": "Packt Gegner und wirft sie auf andere Gegner", "rausch": "Schleudert Gegner in die Horde, wo sie landen, bebt der Boden", "werte": [K, TE], "figuren": 0, "leib": 1.0, "gross": 1.1, "stark": 1.0, "farbe": "ff8f7a"},
		{"id": "kiesel", "name": "Kieselbande", "text": "Drei kleine statt einem großen, hüpfen im Takt", "rausch": "Stampfen reihum, und jeder Hopser ist ein kleines Beben", "werte": [TE, Z], "figuren": 3, "leib": 0.42, "gross": 0.62, "stark": 1.0, "farbe": "c4d4ff"}],
	[{"id": "sturzflug", "name": "Sturzflieger", "text": "Stürzen sich auf den größten Gegner", "rausch": "Stürzen auf den Dicksten herab, Bosse trifft das besonders hart", "werte": [K, TE], "figuren": 0, "leib": 1.0, "gross": 1.2, "stark": 1.0, "farbe": "ff8a70"},
		{"id": "diebe", "name": "Diebesbande", "text": "Klauen Gegner und werfen sie in den Kessel", "rausch": "Werfen Gegner in den Kessel, jeder heilt ihn ein bisschen", "werte": [Z, TE], "figuren": 0, "leib": 1.0, "gross": 1.0, "stark": 1.0, "farbe": "c9a0ff"}],
	[{"id": "schreck", "name": "Schreckgespenst", "text": "Erschreckt alle so, dass sie ineinanderrennen", "rausch": "Buh! Alle ringsum fliegen vor Schreck in die Reihen hinter ihnen", "werte": [Z, TE], "figuren": 0, "leib": 1.0, "gross": 1.25, "stark": 1.0, "farbe": "b6ff9a"},
		{"id": "sammler", "name": "Seelensammler", "text": "Sammelt Gefallene und schickt sie zurück", "rausch": "Je mehr deine Bande besiegt, desto mehr Seelen jagen los", "werte": [K, TE], "figuren": 0, "leib": 1.0, "gross": 1.0, "stark": 1.0, "farbe": "8fd0ff"}],
	[{"id": "bovist", "name": "Riesenbovist", "text": "Ein dicker Pilz, der in alle Richtungen pustet", "rausch": "Pustet eine riesige Giftwolke, die alle umwirft", "werte": [K, Z], "figuren": 0, "leib": 1.0, "gross": 1.5, "stark": 1.0, "farbe": "ffe0b0"},
		{"id": "hexenring", "name": "Hexenring", "text": "Pflanzt Pilze im Kreis um den Kessel", "rausch": "Rund um den Kessel sprießen Pilze, die jeden hochwerfen", "werte": [TE, Z], "figuren": 0, "leib": 1.0, "gross": 1.0, "stark": 1.0, "farbe": "c08cff"}],
	[{"id": "spucker", "name": "Feuerspucker", "text": "Spuckt lange Flammen quer durch die Reihen", "rausch": "Eine Flamme quer durch die ganze Horde", "werte": [TE, K], "figuren": 0, "leib": 1.0, "gross": 1.0, "stark": 1.0, "farbe": "ff9d5c"},
		{"id": "pulverfass", "name": "Pulverfass", "text": "Zündet alle an. Wer brennend fällt, explodiert", "rausch": "Wer brennend fällt, explodiert und steckt die Nächsten an", "werte": [Z, K], "figuren": 0, "leib": 1.0, "gross": 1.15, "stark": 1.2, "farbe": "d0a080"}],
	[{"id": "flipper", "name": "Flippermops", "text": "Prallt von Gegner zu Gegner und wird dabei schneller", "rausch": "Prallt kreuz und quer durch die Horde, jeder Treffer macht ihn schneller", "werte": [TE, K], "figuren": 0, "leib": 1.0, "gross": 0.8, "stark": 1.0, "farbe": "ffd45c"},
		{"id": "walze", "name": "Dampfwalze", "text": "Einer statt zwei. Dreht Runden um den Kessel", "rausch": "Walzt ohne Pause im Kreis um den Kessel alles platt", "werte": [Z, K], "figuren": 1, "leib": 1.9, "gross": 1.15, "stark": 1.3, "farbe": "d9a6ff"}],
	[{"id": "kapelle", "name": "Kapellmeister", "text": "Gibt den anderen den Takt vor", "rausch": "Jeder Schlag lässt die anderen Ausgerasteten früher loslegen", "werte": [K, TE], "figuren": 0, "leib": 1.0, "gross": 1.0, "stark": 1.2, "farbe": "ffd9a0"},
		{"id": "pauke", "name": "Paukenhase", "text": "Drei leise Schläge, dann ein gewaltiger", "rausch": "Drei leise Schläge, beim vierten fliegt das halbe Feld", "werte": [Z, TE], "figuren": 0, "leib": 1.0, "gross": 1.35, "stark": 1.12, "farbe": "ffa0a0"}],
	[{"id": "tinte", "name": "Tintenwerfer", "text": "Wirft Tinte, auf der alle ausrutschen", "rausch": "Auf jeder Tintenpfütze rutscht die halbe Horde aus", "werte": [K, TE], "figuren": 0, "leib": 1.0, "gross": 1.0, "stark": 1.0, "farbe": "9a8cff"},
		{"id": "karussell", "name": "Karussell", "text": "Packt Gegner und dreht sich mit ihnen im Kreis", "rausch": "Wirbelt einen Haufen im Kreis und mäht damit die anderen um", "werte": [TE, Z], "figuren": 0, "leib": 1.0, "gross": 1.15, "stark": 1.2, "farbe": "ffc46a"}],
	[{"id": "glucke", "name": "Glucke", "text": "Ihre Küken bleiben da und bewachen den Kessel", "rausch": "Eine Kükenwache rennt im Kreis um den Kessel, mit jeder Karte mehr", "werte": [Z, K], "figuren": 0, "leib": 1.0, "gross": 1.3, "stark": 1.0, "farbe": "ffe08a"},
		{"id": "eierregen", "name": "Eierregen", "text": "Lauter kleine Eier statt einem großen", "rausch": "Es regnet Eier, und jedes knallt", "werte": [TE, K], "figuren": 0, "leib": 1.0, "gross": 0.9, "stark": 1.1, "farbe": "ffb8e6"}]]

## v: 0 ist das Original und hat keinen Eintrag
static func von(k: int, v: int) -> Dictionary:
	return LISTE[k][v - 1] if v > 0 and k < Sim.KINDS else {}

## Welche zwei Werte sie braucht, der wichtigere zuerst
static func werte(k: int, v: int) -> Array[int]:
	var w: Array[int] = []
	if v > 0:
		w.assign(von(k, v).werte)
		return w
	var n: Array = Sim.NEEDS[k][2]
	var a := n.find(n.max())
	for i in 3:
		if i != a and n[i] > 0:
			return [a, i]
	return [a, a]

static func titel(k: int, v: int) -> String:
	return LISTE[k][v - 1].name if v > 0 and k < Sim.KINDS else Sim.T_NAMES[k]

static func melden(s: Dammbruch, d: Dictionary) -> void:
	if s.record_events:
		s.events.append(d)

# ---------------------------------------------------------------- Ausraster

## Wie Rausch.takt: true heißt, ihr normaler Angriff ruht gerade.
static func takt(s: Dammbruch, u: Sim.Unit) -> bool:
	var k := u.kind
	var g := s.mass(k)
	var a: float = s.ausbau[k]
	var v := s.varianten[k]
	match k * 2 + v - 1:
		0: # Knochenwerfer
			if u.r_cd <= 0.0:
				var t := s._densest(s.kp, 14.0)
				if t != null:
					u.r_cd = 2.2
					var n := mini(7, 1 + int(a * 0.3))
					for i in n:
						var weg := (t.pos - u.pos).normalized().rotated((i - (n - 1) * 0.5) * 0.35)
						s.wuerfe.append({"id": s.neue_id(), "art": "knochen", "pos": u.pos, "vel": weg * 11.0, "t": 1.7, "um": 0.85, "r": 0.9 * g, "k": k, "u": u, "wen": {}})
					s._swinging(u)
		1: # Klapperriese: springt, landet, bebt
			if u.r_t > 0.0:
				u.r_t = 0.0
				u.r_cd = 2.3
				Rausch.ring(s, u.pos, 4.0 * g, k, 5.0, 1.0, "beben")
				for i in 2 + int(a * 0.4):
					s.armee(u.pos + Vector2.from_angle(i * 2.4) * 1.5, Sim.SCHLAEGER)
				s._swinging(u)
				return true
			if u.r_cd <= 0.0:
				var t := s._densest(s.kp, 12.0)
				if t != null:
					u.r_t = 0.6
					s._fling(u, u.pos, t.pos, 0.6)
					melden(s, {"e": "satz", "id": u.id, "pos": t.pos, "t": 0.6})
					return true
		4: # Gewitterlicht
			if u.r_cd <= 0.0 and not s.enemies.is_empty():
				u.r_cd = 2.0
				for i in 2 + int(a * 0.45):
					var t: Sim.Unit = s.enemies[s.rng.randi_range(0, s.enemies.size() - 1)]
					if s.frei(t) and t.pos.distance_squared_to(s.kp) < 340.0:
						s.einschlaege.append({"t": 0.12 * i, "art": "blitz", "pos": t.pos, "r": 1.8 * g, "k": k, "weit": 3.0, "voll": 1.0})
		5: # Stromzaun: Die Lichter stehen gleichmäßig um den Kessel, die Erste schaltet den Strom
			var alle := lichter(s)
			var nr := alle.find(u)
			var r := 4.4 * minf(1.8, g)
			s._go(u, s.kp + Vector2.from_angle(s.time * 0.25 + nr * TAU / maxi(1, alle.size())) * r, 6.0)
			if nr == 0 and u.r_cd <= 0.0:
				u.r_cd = 0.75
				zaun(s, alle)
			return true
		6: # Gegnerwerfer
			if u.r_cd <= 0.0:
				var t := s._densest(s.kp, 15.0)
				var wen: Sim.Unit = null
				var bd := 22.0
				for e in s.enemies:
					var d := e.pos.distance_squared_to(u.pos)
					if d < bd and s.frei(e) and not s.riese(e):
						bd = d
						wen = e
				if wen != null and t != null:
					u.r_cd = 2.1
					var hin := t.pos - wen.pos
					if hin.length() < 3.0:
						hin = (wen.pos - s.kp).normalized() * 6.0
					var platz := wen.pos + hin
					s.werfen(wen, hin, hin.length(), s.wucht(k) >= s.haerte, 0, k)
					s.einschlaege.append({"t": wen.air_t, "art": "beben", "pos": platz, "r": 3.4 * g, "k": k, "weit": 5.0, "voll": 1.0})
					s._swinging(u)
				elif s._nearest(u.pos, 5.0) != null: # nur Große da: dann eben mit der Faust
					u.r_cd = 2.1
					Rausch.ring(s, u.pos, 3.4 * g, k, 5.0, 1.0, "beben")
					s._swinging(u)
		7: # Kieselbande
			if u.r_t > 0.0:
				u.r_t = 0.0
				u.r_cd = 1.5
				Rausch.ring(s, u.pos, 2.5 * g, k, 4.0, 1.0, "hopser")
				return true
			if u.r_cd <= 0.0:
				var t := s._nearest(u.pos, 12.0)
				if t != null:
					u.r_t = 0.4
					s._fling(u, u.pos, u.pos.move_toward(t.pos, 4.0), 0.4)
					melden(s, {"e": "satz", "id": u.id, "pos": u.goal, "t": 0.4})
					return true
		8: # Sturzflieger
			if u.r_t > 0.0:
				u.r_t = 0.0
				u.r_cd = 1.9
				if u.target != null and not u.target.gone:
					s.umhauen(u.target, k, u.target.pos - s.kp, 5.0, 0, 3.0)
				puff(s, u.pos, 2.3 * g, k, 4.5, 1.0, "aufschlag")
				return true
			if u.r_cd <= 0.0:
				var t := dickster(s, 15.0, u.slot)
				if t != null:
					u.target = t
					u.r_t = 0.5
					s._fling(u, u.pos, t.pos, 0.5)
					melden(s, {"e": "satz", "id": u.id, "pos": t.pos, "t": 0.5})
					return true
		9:
			return diebe(s, u, g, a)
		10: # Schreckgespenst
			if u.r_cd <= 0.0 and s._nearest(u.pos, 5.0) != null:
				u.r_cd = 2.5
				Rausch.ring(s, u.pos, 4.4 * g, k, 7.5, 0.85, "buh")
				Rausch.melden(s, u, 0.0, 4.4 * g)
		11: # Seelensammler: zählt, was die ganze Bande schafft
			if u.slot == 0:
				var neu := s.kills - s.seelen
				if neu >= 5 and u.r_cd <= 0.0:
					u.r_cd = 0.7
					s.seelen = s.kills
					var n := 0
					for w in s.wuerfe:
						n += 1 if w.art == "seele" else 0
					for i in mini(2 + int(a * 0.5) + neu / 10, 26 - n):
						s.wuerfe.append({"id": s.neue_id(), "art": "seele", "pos": u.pos, "vel": Vector2.from_angle(s.rng.randf() * TAU) * 9.0, "t": 3.0, "um": 0.0, "r": 1.4 * g, "k": k, "u": u, "wen": {}})
			if u.r_cd < -4.0 and u.slot == 0: # und fängt damit an, auch wenn noch nichts gefallen ist
				s.seelen = s.kills - 5
		12: # Riesenbovist
			if u.r_cd <= 0.0 and s._nearest(u.pos, 6.0) != null:
				u.r_cd = 2.9
				for e in Rausch.nahe(s, u.pos, 4.6 * g):
					s._poison(e, s._troop_dmg(k))
				Rausch.ring(s, u.pos, 4.6 * g, k, 4.5, 1.0, "wolke")
				s._swinging(u)
		13: # Hexenring
			if u.r_cd <= 0.0:
				u.r_cd = 2.3
				var n := 4 + int(a * 0.5)
				var ab := s.rng.randf() * TAU
				for i in n:
					Rausch.ableger(s, s.kp + Vector2.from_angle(ab + i * TAU / n) * (4.2 + 1.8 * (i % 2)) * (1.0 + 0.02 * a), u.pos)
		14: # Feuerspucker
			if u.r_cd <= 0.0:
				var t := s._densest(u.pos, 12.0)
				if t != null:
					u.r_cd = 1.6
					var dir := (t.pos - u.pos).normalized()
					var lang := 7.0 * g
					for e in s.enemies:
						var d := e.pos - u.pos
						var vor := d.dot(dir)
						if vor > 0.0 and vor < lang and absf(d.cross(dir)) < 0.7 + vor * 0.16 and s.frei(e):
							s._ignite(e, s._troop_dmg(k))
							s.umhauen(e, k, dir.rotated(s.rng.randf_range(-0.5, 0.5)), 4.0, 0)
					s._swinging(u)
					melden(s, {"e": "feuerstoss", "id": u.id, "pos": u.pos, "dir": dir, "lang": lang})
		15: # Pulverfass: Das Explodieren steht in gefallen()
			if u.r_cd <= 0.0 and s._nearest(u.pos, 3.4 * g) != null:
				u.r_cd = 1.5
				for e in Rausch.nahe(s, u.pos, 3.4 * g):
					s._ignite(e, s._troop_dmg(k) * 2.0)
				for e in Rausch.nahe(s, u.pos, 2.2 * g):
					s.umhauen(e, k, e.pos - u.pos, 4.0, 0)
				s._swinging(u)
				melden(s, {"e": "zuendeln", "id": u.id, "pos": u.pos, "r": 3.4 * g})
		18: # Kapellmeister
			if u.r_cd <= 0.0 and s._nearest(u.pos, 9.0) != null:
				u.r_cd = 2.3
				Rausch.huepf(s, u.pos, 4.4 * g, 0.8, 0)
				for o in s.troops:
					if o.dead > 0.0 or o.kind == k:
						continue
					if o.r_t <= 0.0:
						o.r_cd -= 0.7 + 0.04 * a
					o.cd -= 0.6
				s._swinging(u)
				melden(s, {"e": "takt", "id": u.id, "pos": u.pos, "r": 0.0})
		19: # Paukenhase
			if u.r_cd <= 0.0 and s._nearest(u.pos, 9.0) != null:
				u.r_cd = 0.8
				u.r_n += 1
				if u.r_n % 4 == 0:
					u.r_cd = 1.6
					Rausch.ring(s, u.pos, 7.5 * g, k, 6.0, 1.2, "pauke")
				else:
					Rausch.huepf(s, u.pos, 2.6 * g, 0.4, 0)
				s._swinging(u)
		20: # Tintenwerfer
			if u.r_cd <= 0.0:
				var t := s._densest(s.kp, 13.0)
				if t != null and s.pfuetzen.size() < 6:
					u.r_cd = 2.6
					s.einschlaege.append({"t": 0.6, "art": "tinte", "pos": t.pos, "r": 2.3 * g, "k": k, "weit": 0.0, "voll": 0.0})
					s._swinging(u)
					melden(s, {"e": "wurfding", "ding": "tinte", "von": u.pos, "hin": t.pos, "t": 0.6})
		21:
			return karussell(s, u, g, a)
		22: # Glucke
			if u.r_cd <= 0.0:
				u.r_cd = 3.0
				var da := 0
				for q in s.kueken:
					da += 1 if q.has("wache") else 0
				for i in mini(2 + int(a * 0.5), 10 + int(1.5 * a) - da):
					s.kueken.append({"id": s.neue_id(), "pos": u.pos, "vel": Vector2.RIGHT, "t": 9.0, "wache": s.rng.randf() * TAU, "r": s.rng.randf_range(3.0, 5.2)})
				s._swinging(u)
		23: # Eierregen
			if u.r_cd <= 0.0 and s._nearest(s.kp, 16.0) != null:
				u.r_cd = 1.7
				for i in 2 + int(a * 0.45):
					var t: Sim.Unit = s.enemies[s.rng.randi_range(0, s.enemies.size() - 1)]
					if s.frei(t) and t.pos.distance_squared_to(s.kp) < 300.0:
						var wann := 0.7 + 0.1 * i
						s.einschlaege.append({"t": wann, "art": "ei", "pos": t.pos, "r": 1.6 * g, "k": k, "weit": 4.0, "voll": 1.0})
						melden(s, {"e": "wurfding", "ding": "ei", "von": u.pos, "hin": t.pos, "t": wann})
				s._swinging(u)
	return false

## Alles in diesem Kreis bekommt einen Treffer ab
static func puff(s: Dammbruch, p: Vector2, r: float, k: int, weit: float, voll: float, art: String) -> void:
	for e in Rausch.nahe(s, p, r):
		s.umhauen(e, k, e.pos - p + Vector2.from_angle(s.rng.randf() * TAU) * 0.3, weit * s.rng.randf_range(0.8, 1.2), 0, voll)
	melden(s, {"e": "puff", "art": art, "pos": p, "r": r, "kind": k})

## Der Brocken mit dem meisten Leben, jede Krähe nimmt sich einen anderen
static func dickster(s: Dammbruch, weit: float, nr: int) -> Sim.Unit:
	var da: Array[Sim.Unit] = []
	for e in s.enemies:
		if s.frei(e) and e.pos.distance_squared_to(s.kp) < weit * weit:
			da.append(e)
	if da.is_empty():
		return null
	var best: Sim.Unit = null
	var bw := -1.0
	for e in da:
		var w := (e.max_hp if s.riese(e) or e.kind == Sim.KOLOSS else 0.0) + (e.id * 37 + nr * 11) % 50
		if w > bw:
			bw = w
			best = e
	return best

static func lichter(s: Dammbruch) -> Array[Sim.Unit]:
	return s.troops.filter(func(u: Sim.Unit) -> bool: return u.kind == Sim.IRRLICHT and u.dead <= 0.0 and u.air <= 0.0)

static func zaun(s: Dammbruch, alle: Array[Sim.Unit]) -> void:
	var punkte: Array[Vector2] = []
	for u in alle:
		punkte.append(u.pos)
	if punkte.is_empty():
		return
	punkte.append(punkte[0] if punkte.size() > 2 else s.kp)
	var ids: Array[int] = []
	for e in s.enemies:
		if not s.frei(e):
			continue
		for i in punkte.size() - 1:
			if Geometry2D.get_closest_point_to_segment(e.pos, punkte[i], punkte[i + 1]).distance_to(e.pos) < 1.6 + Sim.E_SIZE[e.kind] * 0.4:
				ids.append(e.id)
				s.umhauen(e, Sim.IRRLICHT, e.pos - s.kp, 5.0, 0)
				break
	for e in s.enemies: # an Großen kommt der Strom auch ohne Zaun an, sonst stünden sie ewig davor
		if s.riese(e) and s.frei(e) and not ids.has(e.id) and e.pos.distance_squared_to(s.kp) < 200.0:
			ids.append(e.id)
			s.umhauen(e, Sim.IRRLICHT, e.pos - s.kp, 5.0, 0)
	melden(s, {"e": "zaun", "punkte": punkte, "ids": ids})

static func diebe(s: Dammbruch, u: Sim.Unit, g: float, a: float) -> bool:
	var dran := s.geklebt(u)
	if u.r_t <= 0.0:
		if u.r_cd > 0.0 or s._densest(s.kp, 16.0) == null:
			return false
		u.r_t = 3.0
		melden(s, {"e": "satz", "id": u.id, "pos": u.pos, "t": 0.0})
	u.r_t -= T
	var platz := 3 + int(1.2 * a) - dran.size()
	var heim := platz <= 0 or u.r_t < 1.1 and not dran.is_empty()
	if heim:
		u.r_t = maxf(u.r_t, 0.2)
		s._steer(u, s.kp, 8.0, 7.0)
		if u.pos.distance_to(s.kp) < Sim.KETTLE_R + 1.6: # Plumps, in die Suppe
			for e in dran:
				e.an = null
				e.pos = s.kp
				s.erledigt(e, u.kind)
			var heil := minf(dran.size() * 0.003, 0.03) * s.max_hp
			s.hp = minf(s.max_hp, s.hp + heil)
			melden(s, {"e": "suppe", "pos": s.kp, "n": dran.size()})
			u.r_t = 0.0
			u.r_cd = 0.9
		return true
	if (s.tick + u.id) % 4 == 0 or u.target == null or u.target.gone or not s.frei(u.target):
		u.target = s._densest(s.kp, 14.0)
	s._steer(u, u.target.pos if u.target != null else s.kp + Vector2.from_angle(u.angle) * 6.0, 7.5, 5.0)
	for e in Rausch.nahe(s, u.pos, 1.5 * g):
		if e.kind == Sim.KOLOSS or s.riese(e) or platz <= 0 or s.wucht(u.kind) < s.haerte * 0.8:
			s.umhauen(e, u.kind, e.pos - s.kp, 4.0, 0)
			continue
		platz -= 1
		s.kleben(e, u, dran.size())
		dran.append(e)
	if u.r_t <= 0.0:
		u.r_cd = 0.9
	return true

const DREHT := 3.4
static func karussell(s: Dammbruch, u: Sim.Unit, g: float, a: float) -> bool:
	if u.r_t <= 0.0:
		if u.r_cd > 0.0:
			return false
		var um := Rausch.nahe(s, u.pos, 7.0)
		if um.size() < 4:
			return false
		u.r_t = DREHT
		var platz := 6 + int(2.0 * a)
		var nr := 0
		for e in um:
			if e.kind != Sim.KOLOSS and not s.riese(e) and nr < platz:
				s.kleben(e, u, nr)
				nr += 1
		Rausch.melden(s, u, DREHT, 3.4 * g)
		return true
	u.r_t -= T
	var t := s._densest(s.kp, 12.0) # und wandert dabei langsam ins Gedränge
	if t != null:
		s._go(u, t.pos, 2.2)
	var r := 3.0 * g
	if s.tick % 2 == 0:
		for e in Rausch.nahe(s, u.pos, r + 0.7):
			s.umhauen(e, u.kind, (e.pos - u.pos).orthogonal() + (e.pos - u.pos) * 0.6, 5.0, 0)
	if u.r_t <= 0.0:
		u.r_cd = 2.6
		Rausch._loslassen(s, u, s.geklebt(u), 6.0, 9.0)
	return true

## Rollmops: true, wenn die Variante das Rollen übernimmt
static func roller(s: Dammbruch, u: Sim.Unit) -> void:
	var g := s.mass(Sim.MOPS)
	if s.varianten[Sim.MOPS] == 2: # Dampfwalze: immer im Kreis
		u.hold = 1.0
		u.r_cd -= T
		var alle := s.troops.filter(func(o: Sim.Unit) -> bool: return o.kind == Sim.MOPS and o.dead <= 0.0)
		var w := (u.pos - s.kp).angle() + 7.5 / 5.0 * T
		if alle.size() > 1: # Abstand halten
			w = lerp_angle(w, (alle[0].pos - s.kp).angle() + alle.find(u) * TAU / alle.size(), 0.1)
		var r := 4.6 + 1.6 * sin(s.time * 0.5 + u.slot)
		var hin := s.kp + Vector2.from_angle(w) * r
		var alt := u.pos
		u.pos = u.pos.move_toward(hin, 9.5 * T)
		u.vel = (u.pos - alt) / T
		for e in Rausch.nahe(s, u.pos, 1.5 * g):
			s.umhauen(e, Sim.MOPS, e.pos - s.kp + u.vel * 0.3, 5.5, 0)
		return
	if u.hold <= 0.0: # Flippermops
		if u.cd > 0.0:
			return
		var t := s._densest(s.kp, 16.0)
		if t == null:
			s._go(u, s._post(u), 4.0)
			return
		u.hold = 3.4
		u.r_n = 0
		u.vel = (t.pos - u.pos).normalized() * 8.0
		s._swinging(u)
		melden(s, {"e": "roll", "id": u.id, "pos": u.pos})
		return
	u.hold -= T
	u.r_t = maxf(0.0, u.r_t - T)
	u.pos += u.vel * T
	if u.pos.distance_to(s.kp) > 15.0:
		u.vel = (s.kp - u.pos).normalized() * u.vel.length()
	s._around(u, Sim.KETTLE_R + 1.0)
	var getroffen := false
	for e in Rausch.nahe(s, u.pos, 1.15 * g):
		s.umhauen(e, Sim.MOPS, u.vel.rotated(s.rng.randf_range(-0.6, 0.6)), 5.5, 0)
		getroffen = true
	if getroffen and u.r_t <= 0.0:
		u.r_t = 0.2
		u.r_n += 1
		var t: Sim.Unit = null
		var bd := 90.0
		for e in s.enemies: # der Nächste, der nicht gerade hier steht
			var d := e.pos.distance_squared_to(u.pos)
			if d < bd and d > 5.0 and s.frei(e):
				bd = d
				t = e
		if t != null:
			u.vel = (t.pos - u.pos).normalized() * minf(17.0, 8.0 + 0.5 * u.r_n)
			melden(s, {"e": "prall", "id": u.id, "pos": u.pos})
	if u.hold <= 0.0:
		u.hold = 0.0
		u.r_t = 0.0
		u.cd = 0.9 / s._haste()

## Ein Bombenschleim ist nach dem Ausrasten geplatzt
static func burst(s: Dammbruch, u: Sim.Unit) -> void:
	var g := s.mass(Sim.SCHLEIM)
	if s.varianten[Sim.SCHLEIM] == 1:
		var r := 4.4 * g
		for e in Rausch.nahe(s, u.pos, r):
			var hin := u.pos - e.pos
			s.werfen(e, hin, maxf(0.6, hin.length() * 0.9), false, 0, Sim.SCHLEIM)
		s.einschlaege.append({"t": 0.85, "art": "klebeknall", "pos": u.pos, "r": 2.9 * g, "k": Sim.SCHLEIM, "weit": 6.0, "voll": 1.6})
		melden(s, {"e": "sog", "pos": u.pos, "r": r})
	else:
		s.einschlaege.append({"t": 0.05, "art": "flummi", "pos": u.pos, "r": 2.1 * g, "k": Sim.SCHLEIM, "weit": 4.5, "voll": 1.0, "n": 2 + int(s.ausbau[Sim.SCHLEIM] * 0.35)})

## Pulverfass: Wer brennend fällt, explodiert
static func gefallen(s: Dammbruch, e: Sim.Unit) -> void:
	if s.varianten[Sim.FEUER] != 2 or e.burn_t <= 0.0 or not s.raging(Sim.FEUER) or s.count[Sim.FEUER] == 0:
		return
	var n := 0
	for w in s.einschlaege:
		n += 1 if w.art == "fass" else 0
	if n < 3 + int(s.ausbau[Sim.FEUER] * 0.5) and s.rng.randf() < 0.6:
		s.einschlaege.append({"t": 0.25, "art": "fass", "pos": e.pos, "r": 1.7 * s.mass(Sim.FEUER), "k": Sim.FEUER, "weit": 4.5, "voll": 1.0})

# ---------------------------------------------------------------- was unterwegs ist, einmal je Takt

static func welt(s: Dammbruch) -> void:
	if s.einschlaege.is_empty() and s.wuerfe.is_empty() and s.pfuetzen.is_empty():
		return
	s._spots() # inzwischen sind welche gegangen
	var jetzt: Array = []
	for w in s.einschlaege:
		w.t -= T
		if w.t <= 0.0:
			jetzt.append(w)
	s.einschlaege = s.einschlaege.filter(func(w: Dictionary) -> bool: return w.t > 0.0)
	for w in jetzt:
		match w.art:
			"beben":
				Rausch.ring(s, w.pos, w.r, w.k, w.weit, w.voll, "beben")
			"tinte":
				s.pfuetzen.append({"id": s.neue_id(), "pos": w.pos, "r": w.r, "t": 4.0, "k": w.k})
				melden(s, {"e": "pfuetze", "pos": w.pos, "r": w.r, "t": 4.0})
			"fass":
				for e in Rausch.nahe(s, w.pos, w.r * 1.3):
					s._ignite(e, s._troop_dmg(Sim.FEUER) * 2.0)
				puff(s, w.pos, w.r, w.k, w.weit, w.voll, "fass")
			"flummi":
				puff(s, w.pos, w.r, w.k, w.weit, w.voll, "flummi")
				if w.n > 0:
					var t := s._densest(w.pos + Vector2.from_angle(s.rng.randf() * TAU) * 3.0, 9.0)
					if t != null:
						var weiter: Dictionary = w.duplicate()
						weiter.n = w.n - 1
						weiter.t = 0.45
						weiter.pos = t.pos
						s.einschlaege.append(weiter)
						melden(s, {"e": "wurfding", "ding": "schleim", "von": w.pos, "hin": t.pos, "t": 0.45})
			_:
				puff(s, w.pos, w.r, w.k, w.weit, w.voll, w.art)
	for p in s.pfuetzen: # wer hineintritt, rutscht in seiner Laufrichtung aus
		p.t -= T
		var n := 0
		for e in Rausch.nahe(s, p.pos, p.r):
			if (s.tick + e.id) % 5 == 0 and n < 6:
				n += 1
				s.umhauen(e, p.k, (s.kp - e.pos).rotated(s.rng.randf_range(-1.4, 1.4)), 4.2, 0)
	s.pfuetzen = s.pfuetzen.filter(func(p: Dictionary) -> bool: return p.t > 0.0)
	for w in s.wuerfe:
		_wurf(s, w)
	s.wuerfe = s.wuerfe.filter(func(w: Dictionary) -> bool: return w.t > 0.0)

static func _wurf(s: Dammbruch, w: Dictionary) -> void:
	w.t -= T
	if w.art == "seele": # sucht sich selbst ein Ziel
		var t := s._nearest(w.pos, 30.0)
		if t != null and w.t < 2.6:
			var zu: Vector2 = t.pos - w.pos
			w.vel = Vector2.from_angle(rotate_toward(w.vel.angle(), zu.angle(), 7.0 * T)) * 10.0
			if zu.length() < 1.2 + Sim.E_SIZE[t.kind] * 0.5:
				puff(s, w.pos, w.r, w.k, 4.5, 1.0, "seele")
				w.t = 0.0
				return
		w.pos += w.vel * T
		return
	if w.um > 0.0: # Knochen: hin, wenden, zurück
		w.um -= T
		if w.um <= 0.0:
			w.wen.clear()
	elif w.u.dead <= 0.0:
		w.vel = (w.u.pos - w.pos).normalized() * 12.0
		if w.pos.distance_to(w.u.pos) < 1.2:
			w.t = 0.0
			return
	w.pos += w.vel * T
	for e in Rausch.nahe(s, w.pos, w.r):
		if not w.wen.has(e.id):
			w.wen[e.id] = true
			s.umhauen(e, w.k, w.vel.rotated(0.7 if e.id % 2 else -0.7), 4.5, 0)

## Küken der Glucke laufen im Kreis um den Kessel statt geradeaus. false: ein gewöhnliches Küken
static func wache(s: Dammbruch, q: Dictionary) -> bool:
	if not q.has("wache"):
		return false
	q.wache += 6.5 / q.r * T
	var hin: Vector2 = s.kp + Vector2.from_angle(q.wache) * q.r
	q.vel = (hin - q.pos).limit_length(1.0) * 7.0
	q.pos = q.pos.move_toward(hin, 9.0 * T)
	return true
