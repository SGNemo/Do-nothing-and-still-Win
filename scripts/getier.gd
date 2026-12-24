class_name Getier
## Kleine Tiere in der Kulisse: Raben und Frösche, Geier und Echsen, Tauben, Möwen und Katzen.
## Sie sitzen herum, bis der Kessel, eine Figur oder ein Knall zu nah kommt, und machen sich dann davon. Reine Zierde, die Regeln kennen sie nicht.
## Gezeichnet werden sie zusammen mit Laub und Dampf (Umgebung.wind), gemalt in tools/werkstatt/leben.py.

const VIELE := 9
## Welche Tiere es je Welt und Gegend gibt
const WER := {"friedhof": [["rabe"], ["frosch", "frosch", "rabe"], ["rabe", "rabe", "frosch"]],
	"western": [["echse", "geier"], ["geier", "echse"], ["echse"]],
	"krimi": [["taube", "taube", "katze"], ["taube", "katze"], ["moewe", "moewe", "katze"]]}
const GROSS := {"rabe": 1.15, "frosch": 1.25, "geier": 1.2, "echse": 1.3, "taube": 1.15, "moewe": 1.15, "katze": 1.25}

class Tier:
	var art := ""
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var flieht := false
	var t := 0.0
	var links := false
	var warte := 0.0 # nach der Flucht dauert es, bis wieder eins auftaucht

var u: Umgebung
var alle: Array[Tier] = []
var r := RandomNumberGenerator.new()
var dran := 0

func _init(umgebung: Umgebung) -> void:
	u = umgebung

func start(kessel: Vector3) -> void:
	r.seed = hash(Vector2i(roundi(kessel.x), u.akt))
	alle.clear()
	for i in VIELE:
		var t := Tier.new()
		alle.append(t)
		_setze(t, kessel, i % 3 > 0)

## Sucht einen Platz: im Bild, aber nicht beim Kessel, oder knapp außerhalb.
func _setze(t: Tier, m: Vector3, im_bild: bool) -> void:
	var w := r.randf() * TAU
	var q := Vector3(cos(w) * (r.randf_range(12.0, 25.0) if im_bild else 41.0 * u.weit), 0, sin(w) * (r.randf_range(8.0, 14.0) if im_bild else 25.0 * u.weit))
	if u.art != "friedhof": # Straße und Gleis laufen nach rechts, neue Tiere warten dort
		q = Vector3(q.x if im_bild else r.randf_range(39.0, 60.0) * u.weit, 0, r.randf_range(-16.0, 13.0))
	t.p = Vector3(m.x + q.x, 0, m.z + q.z)
	var wahl: Array = WER[u.art][u._gegend(t.p.x)]
	t.art = wahl[r.randi() % wahl.size()]
	if u.art == "western":
		t.p.z = r.randf_range(4.5, 13.0) if r.randf() < 0.55 else r.randf_range(-13.0, -4.8)
	elif u.art == "krimi":
		t.p.z = (r.randf_range(-10.6, -9.9) if r.randf() < 0.6 else 14.3) if t.art == "katze" else r.randf_range(-10.4, 12.0)
	t.flieht = false
	t.v = Vector3.ZERO
	t.links = r.randf() < 0.5
	t.t = r.randf() * 10.0
	t.warte = 0.0

## Alles im Umkreis macht sich davon.
func scheuche(p: Vector3, weit: float) -> void:
	for t in alle:
		if not t.flieht and Vector2(t.p.x - p.x, t.p.z - p.z).length_squared() < weit * weit:
			_flieh(t, p)

func _flieh(t: Tier, vor: Vector3) -> void:
	var d := Vector3(t.p.x - vor.x, 0, (t.p.z - vor.z) * 0.6)
	d = d.normalized() if d.length() > 0.1 else Vector3.RIGHT
	t.flieht = true
	t.t = 0.0
	match t.art:
		"frosch":
			t.v = d * 5.0
		"echse":
			t.v = d * 9.0
		"katze": # immer am Bordstein entlang
			t.v = Vector3(8.0 if d.x >= 0.0 else -8.0, 0, 0)
		_:
			t.v = d * r.randf_range(5.0, 7.5) + Vector3(0, r.randf_range(4.0, 5.5), 0)
	t.links = t.v.x < 0.0

## Bewegt alle und zeichnet sie ab Platz n in Umgebung.wind. Gibt den nächsten freien Platz zurück.
func lauf(delta: float, n: int, m: Vector3) -> int:
	if u._kein_vorn: # im kleinen Fenster wären es nur Krümel
		return n
	for t in alle:
		t.t += delta
		if t.warte > 0.0:
			t.warte -= delta
			if t.warte <= 0.0:
				_setze(t, m, false)
			continue
		var weg := Vector2((t.p.x - m.x) / 1.6, t.p.z - m.z).length()
		if weg > (42.0 if not t.flieht else 26.0) * u.weit or t.p.y > 17.0:
			if t.flieht:
				t.warte = r.randf_range(3.0, 9.0)
			else:
				_setze(t, m, false)
			continue
		var bild := 0
		var hoch := 0.0
		var dreh := 0.0
		if t.flieht:
			t.p += t.v * delta
			match t.art:
				"frosch":
					var k := fposmod(t.t * 1.9, 1.0)
					hoch = 1.3 * sin(k * PI)
					bild = 1 if k > 0.08 and k < 0.92 else 0
					if t.t > 1.55: # drei Sätze, dann sitzt er wieder
						t.flieht = false
						t.v = Vector3.ZERO
				"echse":
					bild = int(t.t * 16.0) % 2
					if t.t > 1.1:
						t.flieht = false
						t.v = Vector3.ZERO
				"katze":
					bild = 1 + int(t.t * 9.0) % 2
				_:
					bild = 2 + int(t.t * (9.0 if t.art != "geier" else 5.0)) % 2
					dreh = 0.25 if not t.links else -0.25
		elif t.art == "echse":
			bild = 0
		elif t.art != "frosch" and t.art != "katze": # Vögel picken ab und zu
			bild = 1 if fposmod(t.t, 4.7) > 3.6 and int(t.t * 5.0) % 2 == 0 else 0
		elif t.art == "frosch":
			hoch = 0.05 * absf(sin(t.t * 3.0))
		if absf(t.p.x - m.x) < 38.0 * u.weit:
			u._setze_ding(u.wind, n, "%s-%d" % [t.art, bild], t.p + Vector3(0, hoch, 0), GROSS[t.art], t.links, dreh)
			n += 1
	return n

## Je Bild wird ein Tier geprüft: Kommt ihm eine Figur zu nah? figuren: World.Show je Kennung
func wache(figuren: Dictionary, kessel: Vector3) -> void:
	dran = (dran + 1) % alle.size()
	var t := alle[dran]
	if t.flieht or t.warte > 0.0:
		return
	if t.p.distance_squared_to(kessel) < 25.0:
		_flieh(t, kessel)
		return
	for s: World.Show in figuren.values():
		if absf(s.feet.x - t.p.x) < 1.9 and absf(s.feet.z - t.p.z) < 1.7:
			_flieh(t, s.feet)
			return
