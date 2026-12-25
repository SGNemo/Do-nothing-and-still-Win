class_name Welt
extends Node2D
## Landschaft, Himmel, Fahnen und Mond. Gezeichnet wird nur, was die Kamera sieht.
## Entfernungen sind im Bild gestaucht (Wurzel), sonst wäre ein großer Wurf nur ein Strich.

const ORTE := [
	{"name": "Friedhof", "ab": 0.0, "boden": Color("5b7f4c"), "tief": Color("3f5c3a"), "oben": Color("33505c"), "unten": Color("a7b99a"), "atlas": "friedhof",
		"nah": ["grab-1", "grab-2", "grab-3", "grab-4", "zaun-1", "zaun-2", "busch-1", "busch-2", "kuerbis-1", "baum-1", "baum-2", "tanne", "engel", "laterne", "scheuche", "stumpf", "gruft"], "fern": ["schloss", "kapelle", "weide", "baum-1", "baum-2", "tanne", "weide", "gruft"], "vogel": ["rabe-2", "rabe-3"]},
	{"name": "Wilder Westen", "ab": 45.0, "boden": Color("d39a56"), "tief": Color("a86f3c"), "oben": Color("c4583f"), "unten": Color("f6cd84"), "atlas": "western",
		"nah": ["saguaro", "kugel", "agave", "fels-1", "schaedel", "planwagen", "rad", "windrad", "mast", "schild", "fass", "koppel", "saloon", "kirche", "sheriff", "wasserturm", "dino", "feuer"], "fern": ["tafel-1", "tafel-2", "tafel-3", "bogen"], "vogel": ["geier-2", "geier-3"]},
	{"name": "Große Stadt", "ab": 300.0, "boden": Color("777b8f"), "tief": Color("50536a"), "oben": Color("29305c"), "unten": Color("b48a9b"), "atlas": "krimi",
		"nah": ["haus-1", "haus-2", "haus-3", "haus-4", "haus-5", "hydrant", "tonne", "auto", "zelle", "briefkasten", "kran", "leuchtturm", "faesser", "haus-7"], "fern": ["fern-1", "fern-2"], "vogel": ["taube-2", "taube-3"]},
	{"name": "Ende der Welt", "ab": 1100.0, "boden": Color("bdb6cf"), "tief": Color("8d85a6"), "oben": Color("120f26"), "unten": Color("5a4a86"), "atlas": "friedhof",
		"nah": ["stein-1", "stein-2", "knochen"], "fern": [], "vogel": []}]
const TUSCHE := Color("1a1218")
const PX := 175.0 # Bildpunkte je Wurzel aus Metern

var bahn: Array = [] # [{von,bis,px0,px1}]
var fahnen: Array = [] # [{px, text, farbe, an}]
var schilder: Array = []
var dinge: Array = []
var ferne: Array = []
var wolken: Array = []
var kam := Vector2.ZERO
var zoom := 1.0
var mond := Vector2.INF
var mond_treffer := 0.0 # 0 schläft, dann Zeit seit dem Treffer
var t := 0.0
var bilder := {}
var font: Font
var himmel := Node2D.new()
var krater: Array = []
var schatten := Vector2.ZERO # wo der Kessel seinen Schatten wirft und wie stark

func _init() -> void:
	font = load("res://bild/lobster.ttf")
	for a in ["friedhof", "western", "krimi"]:
		bilder[a] = load("res://bild/%s.png" % a)
	himmel.draw.connect(_himmel)

func strecke_px(m: float) -> float:
	return PX * sqrt(maxf(m, 0.0))

func px_von(m: float) -> float:
	if m <= 0.0 or bahn.is_empty():
		return minf(m, 0.0) * 40.0 if m <= 0.0 else strecke_px(m)
	for f in bahn:
		if m <= f.bis:
			return lerpf(f.px0, f.px1, (m - f.von) / maxf(f.bis - f.von, 0.001))
	return bahn[-1].px1 + strecke_px(m - bahn[-1].bis)

func meter_von(px: float) -> float:
	if px <= 0.0 or bahn.is_empty():
		return 0.0
	for f in bahn:
		if px <= f.px1:
			return lerpf(f.von, f.bis, (px - f.px0) / maxf(f.px1 - f.px0, 0.001))
	return bahn[-1].bis + pow((px - bahn[-1].px1) / PX, 2.0)

func ort(m: float) -> int:
	var o := 0
	for i in ORTE.size():
		if m >= ORTE[i].ab:
			o = i
	return o

func baue(saat: int, bis_m: float) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	dinge.clear()
	ferne.clear()
	wolken.clear()
	schilder.clear()
	krater.clear()
	var ende := px_von(bis_m) + 2600.0
	var x := -1500.0
	var zuletzt := ""
	while x < ende:
		var o: Dictionary = ORTE[ort(meter_von(x))]
		var n: String = o.nah[z.randi_range(0, o.nah.size() - 1)]
		if n != zuletzt and not (x > -760.0 and x < 520.0):
			var r: Array = KulissenTeile.TEILE[o.atlas][n]
			var tiefe := z.randf_range(-34.0, -14.0)
			dinge.append({"x": x + r[2] * 0.5, "y": tiefe, "atlas": o.atlas, "r": r, "s": z.randf_range(0.95, 1.15) * (1.25 if r[3] < 120 else 1.0)})
			x += r[2] * 0.9
		zuletzt = n
		x += z.randf_range(60.0, 330.0)
	x = -1200.0
	var schloss := -99999.0
	var fernzuletzt := ""
	while x < ende:
		var o: Dictionary = ORTE[ort(meter_von(x))]
		if o.fern.size() > 0:
			var n: String = o.fern[z.randi_range(0, o.fern.size() - 1)]
			if x < -400.0 and x > -1000.0:
				n = "schloss"
			if n == fernzuletzt or (n == "schloss" and x - schloss < 2600.0):
				n = "weide" if o.atlas == "friedhof" else n
			if n == "schloss":
				schloss = x
			fernzuletzt = n
			var r: Array = KulissenTeile.TEILE[o.atlas][n]
			ferne.append({"x": x, "atlas": o.atlas, "r": r, "s": z.randf_range(1.0, 1.35)})
		x += z.randf_range(240.0, 420.0)
	x = -1500.0
	while x < ende:
		wolken.append({"x": x, "y": -z.randf_range(480.0, 2300.0), "s": z.randf_range(0.7, 1.9), "k": z.randi()})
		x += z.randf_range(120.0, 340.0)
	x = -1000.0
	while x < ende:
		var a: Array = ORTE[ort(meter_von(x))].vogel
		if a.size() > 0:
			wolken.append({"x": x, "y": -z.randf_range(330.0, 760.0), "vogel": a, "atlas": ORTE[ort(meter_von(x))].atlas, "s": 0.8, "k": z.randi()})
		x += z.randf_range(500.0, 1300.0)
	x = 0.0
	while x < ende:
		if ort(meter_von(x)) == 3:
			krater.append({"x": x, "y": z.randf_range(20, 170), "r": z.randf_range(18, 60)})
		x += z.randf_range(50, 160)
	for g in [10, 25, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000, 100000, 1000000]:
		if px_von(g) < ende:
			schilder.append({"px": px_von(g), "text": weite(g)})

static func weite(m: float) -> String:
	if m >= 1e9:
		return "%.1f Mio. km" % (m / 1e9)
	if m >= 1e7:
		return punkte(roundi(m / 1000.0)) + " km"
	if m >= 10000:
		return ("%.1f km" % (m / 1000.0)).replace(".0 km", " km").replace(".", ",")
	return punkte(int(m)) + " m"

static func punkte(n: int) -> String:
	var s := str(n)
	var r := ""
	while s.length() > 3:
		r = "." + s.right(3) + r
		s = s.left(s.length() - 3)
	return s + r

func _process(dt: float) -> void:
	t += dt
	if mond_treffer > 0.0:
		mond_treffer += dt
	position = Vector2(640, 360) - kam * zoom
	scale = Vector2.ONE * zoom
	queue_redraw()
	himmel.queue_redraw()

func _misch(feld: String) -> Color:
	var m := meter_von(kam.x)
	var i := ort(m)
	var c: Color = ORTE[i][feld]
	if i + 1 < ORTE.size():
		var rest := px_von(ORTE[i + 1].ab) - kam.x
		if rest < 700.0:
			c = c.lerp(ORTE[i + 1][feld], 0.5 * (1.0 - rest / 700.0))
	if i > 0:
		var seit := kam.x - px_von(ORTE[i].ab)
		if seit < 700.0:
			c = c.lerp(ORTE[i - 1][feld], 0.5 * (1.0 - seit / 700.0))
	return c

func _himmel() -> void:
	var hoch := clampf((-kam.y - 900.0) / 2600.0, 0.0, 1.0)
	var oben := _misch("oben").lerp(Color("0b0918"), hoch)
	var unten := _misch("unten").lerp(Color("2a2358"), hoch)
	himmel.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]), PackedColorArray([oben, oben, unten, unten]))
	var st := maxf(hoch * 1.4, 1.0 if ort(meter_von(kam.x)) == 3 else 0.0)
	if st > 0.05:
		for i in 70:
			var h := hash(i * 77)
			var p := Vector2(fposmod(float(h % 1400) - kam.x * 0.03, 1400.0) - 60.0, fposmod(float((h / 1400) % 760) - kam.y * 0.03, 760.0) - 20.0)
			var r := 1.6 + (h % 3) + 0.8 * sin(t * 3.0 + i)
			_stern(himmel, p, r * 1.9, Color(1, 0.95, 0.75, clampf(st, 0.0, 1.0)))
	# hinten ziehen Hügel langsam mit
	var gr := 360.0 - kam.y * zoom
	for lage in [[0.18, 0.55, 90.0], [0.34, 0.8, 55.0]]:
		var y0: float = gr - 20.0
		var c := unten.lerp(_misch("tief"), lage[1])
		var vor := Vector2.ZERO
		for k in 33:
			var x := k * 40.0
			var w: float = (x / zoom + kam.x * lage[0]) * 0.004
			var p := Vector2(x, y0 - (lage[2] + lage[2] * 0.7 * sin(w * 1.3) + lage[2] * 0.4 * sin(w * 2.9 + 1.0)) * zoom * 2.0)
			if k > 0 and minf(p.y, vor.y) < 740.0:
				var u := maxf(760.0, maxf(p.y, vor.y) + 20.0)
				himmel.draw_colored_polygon(PackedVector2Array([vor, p, Vector2(p.x, u), Vector2(vor.x, u)]), c)
			vor = p

static func _stern(n: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	if r < 1.5:
		return
	var q := PackedVector2Array()
	for i in 8:
		q.append(p + Vector2.from_angle(i * PI / 4) * (r if i % 2 == 0 else r * 0.35))
	n.draw_colored_polygon(q, c)

func _ding(d: Dictionary, p: Vector2, farbe := Color.WHITE) -> void:
	var r: Array = d.r
	var f: float = bilder[d.atlas].get_width() / KulissenTeile.GROESSE[d.atlas].x
	var s: float = d.s
	draw_texture_rect_region(bilder[d.atlas], Rect2(p.x - r[4] * s, p.y - (r[3] - r[5]) * s, r[2] * s, r[3] * s), Rect2(r[0] * f, r[1] * f, r[2] * f, r[3] * f), farbe)

func _draw() -> void:
	var halb := 640.0 / zoom + 420.0
	var l := kam.x - halb
	var r := kam.x + halb
	for w in wolken:
		if w.has("vogel"):
			var x: float = w.x + fposmod(t * 40.0, 4000.0) - 2000.0
			if x > l and x < r:
				_ding({"atlas": w.atlas, "s": w.s, "r": KulissenTeile.TEILE[w.atlas][w.vogel[int(t * 6.0 + w.k % 7) % 2]]}, Vector2(x, w.y + 12 * sin(t * 2 + w.k % 9)))
		elif w.x > l and w.x < r:
			_wolke(Vector2(w.x, w.y), w.s, w.k)
	if mond != Vector2.INF:
		_mond()
	if kam.y + 360.0 / zoom > -900.0:
		for d in ferne:
			var x: float = d.x + (kam.x - d.x) * 0.45
			if x > l - 200 and x < r + 200:
				_ding(d, Vector2(x, 4), Color(0.78, 0.8, 0.86).lerp(_misch("unten"), 0.25))
		_boden(l, r)
		for d in dinge:
			if d.x > l and d.x < r:
				_ding(d, Vector2(d.x, d.y))
		if schatten.y > 0.0:
			draw_set_transform(Vector2(schatten.x, 14), 0.0, Vector2(1.0, 0.2))
			draw_circle(Vector2.ZERO, 40.0 + 24.0 * schatten.y, Color(0.05, 0.03, 0.08, 0.4 * schatten.y))
			draw_set_transform(Vector2.ZERO)
		for k in schilder:
			if not bahn.is_empty() and k.px > l and k.px < r:
				_schild(k.px, k.text)
		for f in fahnen:
			if f.px > l and f.px < r:
				_fahne(f)

func _boden(l: float, r: float) -> void:
	for i in ORTE.size():
		var a := px_von(ORTE[i].ab) if i > 0 else -99999.0
		var b := px_von(ORTE[i + 1].ab) if i + 1 < ORTE.size() else 1e9
		a = maxf(a, l)
		b = minf(b, r)
		if b <= a:
			continue
		draw_rect(Rect2(a, -40, b - a, 2400), ORTE[i].boden)
		draw_rect(Rect2(a, 46, b - a, 2400), ORTE[i].boden.lerp(ORTE[i].tief, 0.45))
		draw_rect(Rect2(a, 150, b - a, 2400), ORTE[i].tief)
		draw_line(Vector2(a, -40), Vector2(b, -40), ORTE[i].tief, 4.0)
		if i > 0:
			var g := px_von(ORTE[i].ab)
			for e in [[-40.0, ORTE[i].boden, 150.0], [46.0, ORTE[i].boden.lerp(ORTE[i].tief, 0.45), 230.0], [150.0, ORTE[i].tief, 320.0]]:
				for k in 40:
					var v := k / 40.0
					draw_rect(Rect2(g - e[2] * (0.35 * v + 0.65 * v * v) - 6.0 * sin(k * 1.3), e[0] + 300.0 * v, 400.0, 8.5), e[1])
		var x := ceilf(a / 90.0) * 90.0
		while x < b:
			var h := hash(int(x))
			var y := 14.0 + h % 120
			draw_line(Vector2(x + h % 50, y), Vector2(x + h % 50 + 18 + h % 26, y), Color(ORTE[i].tief, 0.7), 4.0)
			x += 90.0
	for k in krater:
		if k.x > l and k.x < r:
			draw_set_transform(Vector2(k.x, k.y), 0.0, Vector2(1, 0.3))
			draw_circle(Vector2.ZERO, k.r, Color("7d7498"))
			draw_circle(Vector2(0, 8), k.r * 0.85, Color("a49cbb"))
			draw_set_transform(Vector2.ZERO)

func _wolke(p: Vector2, s: float, k: int) -> void:
	var teile_ := [Vector3(-70, 10, 34), Vector3(-28, -14, 46), Vector3(26, -8 - k % 12, 52), Vector3(74, 12, 32), Vector3(0, 18, 40)]
	for c in teile_:
		draw_circle(p + Vector2(c.x, c.y) * s, c.z * s + 5.0, Color("4a4460"))
	for c in teile_:
		draw_circle(p + Vector2(c.x, c.y) * s, c.z * s, Color("d9d3dd"))
	for c in teile_:
		draw_circle(p + Vector2(c.x - 5, c.y - 7) * s, c.z * s * 0.82, Color("fbf6ea"))

func _schild(x: float, text: String) -> void:
	var b := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 26.0
	draw_line(Vector2(x, 0), Vector2(x, -74), TUSCHE, 12.0)
	draw_line(Vector2(x, 0), Vector2(x, -74), Color("8a5a34"), 7.0)
	draw_rect(Rect2(x - b / 2 - 4, -114, b + 8, 48), TUSCHE)
	draw_rect(Rect2(x - b / 2, -110, b, 40), Color("e8cf9b"))
	draw_string(font, Vector2(x - b / 2 + 13, -81), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, TUSCHE)

func _fahne(f: Dictionary) -> void:
	var x: float = f.px
	var h := 330.0
	draw_line(Vector2(x, 6), Vector2(x, -h), TUSCHE, 14.0)
	draw_line(Vector2(x, 6), Vector2(x, -h), Color("f3ead6"), 8.0)
	draw_circle(Vector2(x, -h), 12.0, TUSCHE)
	draw_circle(Vector2(x, -h), 8.0, Color("ffd24a"))
	var o := PackedVector2Array()
	var u := PackedVector2Array()
	for k in 15:
		var v := k / 14.0
		var w := sin(t * 6.0 - v * 5.0) * 10.0 * v
		o.append(Vector2(x + 5 + v * 210.0, -h + 14 + w))
		u.append(Vector2(x + 5 + v * 210.0 - (10.0 if k == 14 else 0.0), -h + 104 + w))
	for k in 14:
		draw_colored_polygon(PackedVector2Array([o[k], o[k + 1], u[k + 1], u[k]]), f.farbe)
	u.reverse()
	o.append_array(u)
	o.append(o[0])
	draw_polyline(o, TUSCHE, 6.0, true)
	draw_string(font, Vector2(x + 20, -h + 72), f.text, HORIZONTAL_ALIGNMENT_LEFT, 180, 38, Color("fff6e0"))

const MR := 250.0
func _mond() -> void:
	var wackel := 0.0
	if mond_treffer > 0.0:
		wackel = sin(mond_treffer * 34.0) * 22.0 * exp(-mond_treffer * 2.2)
	var m := mond + Vector2(wackel, wackel * 0.4)
	draw_circle(m, MR + 90, Color(1, 0.95, 0.7, 0.10))
	draw_circle(m, MR + 45, Color(1, 0.95, 0.7, 0.16))
	draw_circle(m, MR + 9, TUSCHE)
	draw_circle(m, MR, Color("e2cf97"))
	draw_circle(m + Vector2(-14, -16), MR - 22, Color("f8ebc0"))
	for k in [Vector3(-150, -120, 30), Vector3(120, -170, 22), Vector3(160, 60, 34), Vector3(-60, 185, 26), Vector3(-190, 50, 18)]:
		draw_circle(m + Vector2(k.x, k.y), k.z, Color("d9c48a"))
		draw_arc(m + Vector2(k.x, k.y), k.z, 2.6, 5.6, 12, Color("b09a60"), 5.0)
	var auge_l := m + Vector2(-72, -30)
	var auge_r := m + Vector2(72, -30)
	if mond_treffer <= 0.0:
		for a in [auge_l, auge_r]:
			draw_circle(a, 44, TUSCHE)
			draw_circle(a, 38, Color("fffdf4"))
			draw_circle(a + Vector2(-16, 6), 16, TUSCHE)
			draw_arc(a + Vector2(0, -8), 46, PI * 1.12, PI * 1.88, 12, TUSCHE, 8.0)
		draw_arc(m + Vector2(0, 60), 60, 0.35, PI - 0.35, 18, TUSCHE, 9.0)
	else:
		draw_line(auge_r + Vector2(-30, -26), auge_r + Vector2(26, 2), TUSCHE, 11.0)
		draw_line(auge_r + Vector2(-30, 26), auge_r + Vector2(26, 2), TUSCHE, 11.0)
		draw_circle(m + Vector2(6, 112), 52 + 5 * sin(t * 20), TUSCHE)
		draw_circle(m + Vector2(6, 128), 30, Color("e2574c"))
		for i in 2:
			var fall := fposmod(t * 1.4 + i * 0.5, 1.0)
			draw_circle(auge_r + Vector2(12 + i * 14, 34 + fall * 150), 11 * (1 - fall * 0.5), TUSCHE)
			draw_circle(auge_r + Vector2(12 + i * 14, 34 + fall * 150), 7 * (1 - fall * 0.5), Color("8fd6f2"))
	draw_circle(m + Vector2(0, 28), 30, TUSCHE)
	draw_circle(m + Vector2(0, 28), 24, Color("f3dfa2"))
	draw_circle(m + Vector2(-140, 42), 26, Color(0.93, 0.5, 0.4, 0.45))
	draw_circle(m + Vector2(140, 42), 26, Color(0.93, 0.5, 0.4, 0.45))
