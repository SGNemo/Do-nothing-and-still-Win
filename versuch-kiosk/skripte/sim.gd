class_name Sim
extends RefCounted
## Regeln des Spaziergangs. Zeichnet nichts, läuft auch ohne Fenster.
## Kern: Jedes Ding (Blitz, Rakete, Bass, Mäher, Strahl) tötet. Pfeilkarten sagen, was ein Toter auslöst.
## Schließen die Pfeile einen Kreis, läuft die Kettenreaktion von allein weiter.

enum {BLITZ, RAKETE, BASS, MAEHER, STRAHL}
const DT := 1.0 / 30.0
const MAXZ := 6000
const SCHEIBEN := 4
const ZELLE := 64.0
const GW := 128
const GH := 64
const WEG := 480.0          # Sekunden bis zum Kiosk
const TEMPO := 46.0
const WAHLEN: Array[float] = [4.0, 40.0, 85.0, 135.0, 190.0, 245.0, 300.0, 360.0]
const LICHT0 := 165.0
const LICHTMAX := 860.0

# Balance-Hebel
const LEBEN: Array[float] = [1.0, 1.1, 1.7, 2.7, 4.3, 6.8, 10.5, 15.0, 19.0, 24.0]   # je Minute
const DICHTE: Array[float] = [0.035, 0.10, 0.20, 0.33, 0.48, 0.64, 0.76, 0.84, 0.90, 0.95]
const SCHADEN: Array[float] = [1.3, 1.3, 0.75, 1.4, 1.25]
const TAKT: Array[float] = [0.62, 1.2, 2.3, 0.0, 0.66]
const JEDER: Array[int] = [8, 10, 8, 10, 8]      # so viele Tote braucht ein frischer Pfeil, je Ziel

var rng := RandomNumberGenerator.new()
var zeit := 0.0             # Uhr für alles, was sich bewegt
var weg := 0.0              # Sekunden Fußweg, bestimmt Wahlen, Stärke der Zombies und das Ziel
var geduld := 0.0
var steht := false          # wartet eine Wahl länger, bleibt er stehen: nichts wird schwerer, kein Kaffee geht verloren
var schritt := 0
var gx := 0.0
var gy := 0.0
var licht := LICHT0
var kaffee := 100.0
var tote := 0
var totrate := 0.0
var nachher := 0.0
var ende := 0               # 1 angekommen, -1 Kaffee leer
var ziel := 0
var angreifer := 0
var riesen := 0

var px := PackedFloat32Array()
var py := PackedFloat32Array()
var vx := PackedFloat32Array()
var vy := PackedFloat32Array()
var hp := PackedFloat32Array()
var typ := PackedInt32Array()
var lebt := PackedByteArray()
var blitzt := PackedFloat32Array()   # Zeitpunkt des letzten Treffers
var frei := PackedInt32Array()
var n := 0
var kopf: Array[PackedInt32Array] = []
var naechster := PackedInt32Array()
var zahl: Array[PackedInt32Array] = []
var dichtefeld := PackedInt32Array()

var hat: Array[int] = [0, 0, 0, 0, 0]          # Stufe je Ding, 0 = nicht dabei
var pfeile := {}                                # von*5+zu -> [jeder, zaehler, zu, im Kreis?], im Kreis zündet er viermal so oft
var von: Array = [[], [], [], [], []]
var genommen: Array = []
var angebot: Array = []
var gewaehlt := 0
var uhr: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var winkel := 0.0

var eimer: Array[PackedFloat32Array] = []
var mx := PackedFloat32Array()
var my := PackedFloat32Array()
var mvx := PackedFloat32Array()
var mvy := PackedFloat32Array()
var mt := PackedFloat32Array()

var ereignisse := PackedFloat32Array()   # je 6: art, x, y, a, b, stufe (fürs Bild)
var leichen := PackedFloat32Array()      # je 7: x, y, art, typ, rx, ry, nr
var zaeh := false                       # für Aufnahmen: Kaffee geht nicht aus
var laut := true                         # Ereignisse merken
var treffer := PackedInt32Array()
var ausgeloest: Array[int] = [0, 0, 0, 0, 0]
var kills_je: Array[int] = [0, 0, 0, 0, 0]

func _init(saat := 1) -> void:
	rng.seed = saat
	for a in [px, py, vx, vy, hp, blitzt]: a.resize(MAXZ)
	typ.resize(MAXZ); lebt.resize(MAXZ); naechster.resize(MAXZ)
	for i in range(MAXZ - 1, -1, -1): frei.append(i)
	for s in SCHEIBEN:
		var k := PackedInt32Array(); k.resize(GW * GH); k.fill(-1); kopf.append(k)
		var z := PackedInt32Array(); z.resize(GW * GH); zahl.append(z)
	dichtefeld.resize(GW * GH)
	for i in 32: eimer.append(PackedFloat32Array())
	treffer.resize(400)

static func kurve(k: Array[float], minute: float) -> float:
	var i := clampi(int(minute), 0, k.size() - 2)
	return lerpf(k[i], k[i + 1], clampf(minute - i, 0.0, 1.0))

func sicht() -> float:      # halbe Bildhöhe in Welteinheiten
	return maxf(290.0, licht * 1.22)

# ---------------------------------------------------------------- Schritt
func tick() -> void:
	if ende != 0: _nachspiel(); return
	zeit += DT; schritt += 1
	geduld = 0.0 if angebot.is_empty() else geduld + DT
	steht = geduld > 6.0
	if not steht: weg += DT; gx += TEMPO * DT
	gy = sin(gx * 0.004) * 26.0
	_scheibe(schritt % SCHEIBEN)
	_nachschub()
	_waffen()
	_kette()
	_maeher()
	kaffee -= angreifer * (0.0 if steht else 0.40) * DT * SCHEIBEN if schritt % SCHEIBEN == 0 else 0.0
	if schritt % SCHEIBEN == 0: angreifer = 0
	totrate = lerpf(totrate, 0.0, DT / 3.0)
	var soll := LICHT0 + 11.0 * pow(totrate, 0.72)
	licht = lerpf(licht, minf(soll, LICHTMAX), DT * (0.55 if soll > licht else 0.22))
	if gewaehlt < WAHLEN.size() and angebot.is_empty() and weg >= WAHLEN[gewaehlt]: _biete()
	if zaeh: kaffee = 100.0
	if kaffee <= 0.0: kaffee = 0.0; ende = -1
	elif weg >= WEG: ende = 1

func _nachspiel() -> void:
	# Angekommen: Alles fliegt weg. Kaffee leer: Sie wollten nur den Kaffee und trotten davon.
	zeit += DT; schritt += 1; nachher += DT
	_scheibe(schritt % SCHEIBEN)
	mx.clear(); my.clear(); mvx.clear(); mvy.clear(); mt.clear()
	if ende == 1:
		licht = minf(licht + 320.0 * DT, 1000.0)
		var r := nachher * 620.0
		if schritt % 5 == 0:
			for j in 5:
				var a := rng.randf() * TAU
				_bild(RAKETE, gx + cos(a) * r * 1.0, gy + sin(a) * r * .8, 95.0, 0, 3)
		for i in range(schritt % 3, MAXZ, 3):
			if lebt[i] == 1:
				var dx := px[i] - gx; var dy := py[i] - gy
				if dx * dx + dy * dy < r * r: _triff(i, 1e6, rng.randi() % 5, dx / (r + 1.0), dy / (r + 1.0))
	else: licht = lerpf(licht, 120.0, DT * .5)

func _scheibe(s: int) -> void:
	var k := kopf[s]; var z := zahl[s]
	for c in k.size(): dichtefeld[c] -= z[c]
	k.fill(-1); z.fill(0)
	var dt := DT * SCHEIBEN
	var weit := sicht() * 1.78 + 260.0
	var hoch := sicht() + 230.0
	var i := s
	while i < MAXZ:
		var l := lebt[i]
		if l == 0: i += SCHEIBEN; continue
		if l == 2:
			lebt[i] = 0; frei.append(i); n -= 1; i += SCHEIBEN; continue
		var x := px[i] + vx[i] * dt
		var y := py[i] + vy[i] * dt
		var dx := gx + 6.0 - x
		var dy := gy - y
		if absf(dx) > weit or absf(dy) > hoch:
			# zu weit weg: vorn wieder einreihen
			lebt[i] = 0; frei.append(i); n -= 1; riesen -= 1 if typ[i] == 4 else 0; i += SCHEIBEN; continue
		var d := sqrt(dx * dx + dy * dy) + 0.01
		var t := typ[i]
		var v := 62.0 if t == 1 else (40.0 if t == 4 else 52.0)
		if x < gx - 60.0: v += 34.0
		var c := (int(floor(x / ZELLE)) & 127) + (int(floor(y / ZELLE)) & 63) * GW
		var ax := dx / d * v
		var ay := dy / d * v
		var voll := dichtefeld[c]
		if voll > 2:
			var l1 := dichtefeld[(c & ~127) | ((c - 1) & 127)]
			var r1 := dichtefeld[(c & ~127) | ((c + 1) & 127)]
			var o1 := dichtefeld[(c - GW) & 8191]
			var u1 := dichtefeld[(c + GW) & 8191]
			var st := 9.0 + voll * 1.5
			ax += clampf((l1 - r1) * st, -75.0, 75.0) + ((i * 37) % 17 - 8) * voll * 0.7
			ay += clampf((o1 - u1) * st, -75.0, 75.0) + ((i * 53) % 17 - 8) * voll * 0.7
		if ende < 0: ax *= -.7; ay *= -.7
		elif d < 40.0 + (18.0 if t == 4 else 0.0):
			ax = 0.0 if steht else TEMPO; ay = 0.0; angreifer += 4 if t == 4 else 1
		elif d < 66.0 and d > 1.0:
			ax += -dy / d * ((i % 3) - 1) * 20.0; ay += dx / d * ((i % 3) - 1) * 20.0
		vx[i] = lerpf(vx[i], ax, 0.45); vy[i] = lerpf(vy[i], ay, 0.45)
		px[i] = x; py[i] = y
		naechster[i] = k[c]; k[c] = i; z[c] += 1; dichtefeld[c] += 1
		i += SCHEIBEN

func soll_zahl() -> int:
	var h := sicht(); var b := h * 1.78
	var flaeche := 4.0 * (b + 110.0) * (h + 110.0) - PI * licht * licht * 0.8
	return mini(int(flaeche / 1150.0 * kurve(DICHTE, weg / 60.0)), MAXZ - 60)

func _nachschub() -> void:
	ziel = soll_zahl()
	var k := mini(ziel - n, 8 + ziel / 55)
	var h := sicht() + 70.0; var b := sicht() * 1.78 + 60.0
	for j in k:
		if frei.is_empty(): return
		var x: float; var y: float
		if rng.randf() * (b + h) < h * 1.25:
			x = b + rng.randf() * 130.0
			if rng.randf() < 0.36: x = -x
			y = rng.randf_range(-h, h)
		else:
			x = rng.randf_range(-b, b * 1.1); y = h + rng.randf() * 110.0
			if rng.randf() < 0.5: y = -y
		_setze(gx + x, gy + y)

func _setze(x: float, y: float) -> void:
	var i := frei[frei.size() - 1]; frei.resize(frei.size() - 1)
	n += 1
	var w := rng.randf(); var m := weg / 60.0
	var t := 0
	if w < 0.30: t = 1
	elif w < 0.48: t = 2
	elif w < 0.70: t = 3
	if m > 2.4 and riesen < int(m * 1.6) - 2 and rng.randf() < 0.02: t = 4; riesen += 1
	var l := kurve(LEBEN, m)
	hp[i] = l * (9.0 if t == 4 else (1.6 if t == 2 else 1.0))
	typ[i] = t; px[i] = x; py[i] = y; vx[i] = 0.0; vy[i] = 0.0; blitzt[i] = -9.0
	lebt[i] = 1

func fuellen() -> void:      # für Bilder: sofort die volle Menge hinstellen
	while n < soll_zahl() and not frei.is_empty():
		var h := sicht() + 70.0
		var x := rng.randf_range(-h * 1.8, h * 1.8); var y := rng.randf_range(-h, h)
		if x * x + y * y > licht * licht: _setze(gx + x, gy + y)

# ---------------------------------------------------------------- Suchen, treffen
func _sammle(x: float, y: float, r: float) -> int:
	var m := 0; var r2 := r * r
	var x0 := int(floor((x - r) / ZELLE)); var x1 := int(floor((x + r) / ZELLE))
	var y0 := int(floor((y - r) / ZELLE)); var y1 := int(floor((y + r) / ZELLE))
	for cy in range(y0, y1 + 1):
		var zeile := (cy & 63) * GW
		for cx in range(x0, x1 + 1):
			var c := zeile + (cx & 127)
			if dichtefeld[c] == 0: continue
			for s in SCHEIBEN:
				var i := kopf[s][c]
				while i >= 0:
					if lebt[i] == 1:
						var dx := px[i] - x; var dy := py[i] - y
						if dx * dx + dy * dy < r2:
							treffer[m] = i; m += 1
							if m >= 400: return m
					i = naechster[i]
	return m

func _triff(i: int, d: float, art: int, rx: float, ry: float) -> void:
	if lebt[i] != 1: return
	hp[i] -= d
	if hp[i] > 0.0: blitzt[i] = zeit; return
	if typ[i] == 4: riesen -= 1
	lebt[i] = 2; tote += 1; totrate += 1.0 / 3.0; kills_je[art] += 1
	var x := px[i]; var y := py[i]
	if laut: leichen.append_array([x, y, art, typ[i], rx, ry, i])
	var ax := x - gx; var ay := y - gy
	if ende != 0 or ax * ax + ay * ay > licht * licht * 1.3: return
	for p in von[art]:
		p[1] += 1
		if p[1] >= (p[0] if not p[3] else maxi(1, p[0] / 4)):
			p[1] = 0
			var e := (schritt + 3 + (i & 3)) & 31
			eimer[e].append(x); eimer[e].append(y); eimer[e].append(p[2])

func _schaden(art: int) -> float:
	return SCHADEN[art] * pow(2.1, maxi(hat[art], 1) - 1)

func _bild(art: int, x: float, y: float, a: float, b: float, st: float) -> void:
	if laut: ereignisse.append_array([art, x, y, a, b, st])

# ---------------------------------------------------------------- Was die Dinge tun
func _kette() -> void:
	var e := eimer[schritt & 31]
	var m := e.size() / 3
	var jetzt := mini(m, 70)
	for j in jetzt: loese(int(e[j * 3 + 2]), e[j * 3], e[j * 3 + 1])
	if m > jetzt: eimer[(schritt + 1) & 31].append_array(e.slice(jetzt * 3))
	eimer[schritt & 31] = PackedFloat32Array()

func loese(art: int, x: float, y: float) -> void:
	ausgeloest[art] += 1
	var st := maxi(hat[art], 1); var d := _schaden(art)
	match art:
		BLITZ: _blitz(x, y, 1 + 2 * st, 150.0 + 25.0 * st, d)
		RAKETE: _knall(x, y, 52.0 + 26.0 * st, d)
		BASS: _welle(x, y, 85.0 + 40.0 * st, d)
		MAEHER:
			for j in st: _los(x, y)
		STRAHL:
			var a := atan2(y - gy, x - gx) + rng.randf_range(-1.0, 1.0)
			for j in st: _strahl(x, y, a + (j - (st - 1) * 0.5) * 0.6, 230.0 + 60.0 * st, d)

func _blitz(x: float, y: float, spruenge: int, r: float, d: float) -> void:
	var m := _sammle(x, y, r)
	if m == 0: return
	var liste := treffer.slice(0, m)
	var cx := x; var cy := y
	for j in mini(spruenge, m):
		var b := -1; var bd := 1e9
		for v in 5:
			var i := liste[rng.randi() % m]
			if lebt[i] != 1: continue
			var q := (px[i] - cx) * (px[i] - cx) + (py[i] - cy) * (py[i] - cy)
			if q < bd: bd = q; b = i
		if b < 0: continue
		_bild(BLITZ, cx, cy, px[b], py[b], hat[BLITZ])
		var l := sqrt(bd) + 1.0
		var dx := (px[b] - cx) / l; var dy := (py[b] - cy) / l
		cx = px[b]; cy = py[b]
		_triff(b, d, BLITZ, dx, dy)

func _knall(x: float, y: float, r: float, d: float) -> void:
	_bild(RAKETE, x, y, r, 0, hat[RAKETE])
	var m := _sammle(x, y, r)
	for j in m:
		var i := treffer[j]
		_triff(i, d, RAKETE, (px[i] - x) / r, (py[i] - y) / r)

func _welle(x: float, y: float, r: float, d: float) -> void:
	_bild(BASS, x, y, r, 0, hat[BASS])
	var m := _sammle(x, y, r)
	for j in m:
		var i := treffer[j]
		var dx := px[i] - x; var dy := py[i] - y; var l := sqrt(dx * dx + dy * dy) + 1.0
		if typ[i] != 4: vx[i] += dx / l * 260.0; vy[i] += dy / l * 260.0
		_triff(i, d, BASS, dx / l * 1.4, dy / l * 1.4)

func _strahl(x: float, y: float, a: float, l: float, d: float) -> void:
	var c := cos(a); var s := sin(a)
	_bild(STRAHL, x, y, x + c * l, y + s * l, hat[STRAHL])
	var q := 20.0
	while q < l:
		var m := _sammle(x + c * q, y + s * q, 30.0)
		for j in m: _triff(treffer[j], d, STRAHL, c, s)
		q += 42.0

func _los(x: float, y: float) -> void:
	if mx.size() >= 60: return
	var a := rng.randf() * TAU
	mx.append(x); my.append(y); mvx.append(cos(a) * 210.0); mvy.append(sin(a) * 210.0); mt.append(3.0)

func _maeher() -> void:
	var d := _schaden(MAEHER)
	var j := 0
	while j < mx.size():
		mt[j] -= DT
		var x := mx[j] + mvx[j] * DT; var y := my[j] + mvy[j] * DT
		var dx := x - gx; var dy := y - gy
		var r := sqrt(dx * dx + dy * dy)
		# Im Licht bleiben und am Rand entlang kurven
		var w := atan2(mvy[j], mvx[j])
		if r > licht * 1.02: w = lerp_angle(w, atan2(-dy, -dx), 0.16)
		else: w += 0.035 * (1 if j % 2 == 0 else -1)
		mvx[j] = cos(w) * 230.0; mvy[j] = sin(w) * 230.0
		mx[j] = x; my[j] = y
		if (schritt + j) % 2 == 0: _maehe(x, y, 34.0, d)
		if mt[j] <= 0.0:
			var l := mx.size() - 1
			mx[j] = mx[l]; my[j] = my[l]; mvx[j] = mvx[l]; mvy[j] = mvy[l]; mt[j] = mt[l]
			for a in [mx, my, mvx, mvy, mt]: a.resize(l)
		else: j += 1
	if hat[MAEHER] > 0:
		winkel += DT * 2.3
		for k in feste():
			var p := fest(k)
			if (schritt + k) % 3 == 0: _maehe(p.x, p.y, 36.0, d)

func feste() -> int: return 2 + hat[MAEHER] if hat[MAEHER] > 0 else 0
func fest(k: int) -> Vector2:
	var a := winkel + TAU * k / feste()
	var r := 66.0 + maxf(licht - 190.0, 0.0) * 0.5
	return Vector2(gx + cos(a) * r, gy + sin(a) * r * 0.9)

func _maehe(x: float, y: float, r: float, d: float) -> void:
	var m := _sammle(x, y, r)
	for q in m:
		var i := treffer[q]
		_triff(i, d, MAEHER, (px[i] - x) / r, (py[i] - y) / r)

func _naechster_zombie(streu: bool) -> int:
	var rs: Array[float] = [80.0, 150.0, licht * 0.7, licht * 1.05]
	if streu and rng.randf() < 0.5: rs = [licht * 1.05]
	for r in rs:
		var m := _sammle(gx, gy, r)
		if m > 0:
			var b := -1; var bd := 1e9
			for v in 8:
				var i := treffer[rng.randi() % m]
				var q := (px[i] - gx) * (px[i] - gx) + (py[i] - gy) * (py[i] - gy)
				if q < bd: bd = q; b = i
			return b
	return -1

func _waffen() -> void:
	for art in 5:
		if hat[art] == 0 or art == MAEHER: continue
		uhr[art] -= DT
		if uhr[art] > 0.0: continue
		var d := _schaden(art) * 1.3
		var st := hat[art]
		if art == BASS:
			if _sammle(gx, gy, 150.0) == 0: continue
			uhr[art] = TAKT[art] / (1.0 + 0.4 * (st - 1)); _welle(gx, gy, 150.0 + 25.0 * st, d); continue
		var i := _naechster_zombie(art == RAKETE and hat[art] > 1)
		if i < 0: continue
		uhr[art] = TAKT[art] / (1.0 + 0.4 * (st - 1))
		match art:
			BLITZ:
				_bild(BLITZ, px[i] + 30.0, py[i] - 420.0, px[i], py[i], st + 10)
				_blitz(px[i], py[i], 1 + 2 * st, 160.0, d)
			RAKETE:
				_bild(5, gx, gy - 40.0, px[i], py[i], 0)
				var e := (schritt + 14) & 31
				eimer[e].append(px[i] + vx[i] * 0.4); eimer[e].append(py[i] + vy[i] * 0.4); eimer[e].append(RAKETE)
			STRAHL:
				var a := atan2(py[i] - gy, px[i] - gx)
				for j in st: _strahl(gx, gy, a + (j - (st - 1) * 0.5) * 0.5, maxf(230.0, licht), d)

# ---------------------------------------------------------------- Karten
# Karte: {art="neu", a}  {art="pfeil", a, b}  {art="mehr", a}
func kreis_mit(a: int, b: int) -> bool:      # schließt der Pfeil a -> b einen Kreis?
	var offen := [b]; var war := {}
	while not offen.is_empty():
		var k: int = offen.pop_back()
		if k == a: return true
		if war.has(k): continue
		war[k] = true
		for p in von[k]: offen.append(int(p[2]))
	return false

func im_kreis(a: int, b: int) -> bool: return pfeile.has(a * 5 + b) and kreis_mit(a, b)

func _biete() -> void:
	angebot = []
	if genommen.is_empty():
		var l := [0, 1, 2, 3, 4]
		for j in 3:
			var k := rng.randi() % l.size(); angebot.append({art = "neu", a = l[k]}); l.remove_at(k)
		return
	var topf := []
	for a in 5:
		if hat[a] == 0: continue
		if hat[a] < 5: topf.append([{art = "mehr", a = a}, 1.1])
		for b in 5:
			if a == b: continue
			var k := a * 5 + b
			if pfeile.has(k) and pfeile[k][0] < JEDER[b]: continue
			topf.append([{art = "pfeil", a = a, b = b}, 1.0])
	# Ohne Kreis liegt ab der dritten Wahl immer eine Karte dabei, die einen schließt
	var zu := false
	for q in pfeile: zu = zu or pfeile[q][3]
	if not zu and genommen.size() >= 2:
		var gut := []
		for t in topf:
			if t[0].art == "pfeil" and kreis_mit(t[0].a, t[0].b): gut.append(t)
		if not gut.is_empty():
			var t: Array = gut[rng.randi() % gut.size()]; angebot.append(t[0]); topf.erase(t)
	while angebot.size() < 3 and not topf.is_empty():
		var s := 0.0
		for t in topf: s += t[1]
		var w := rng.randf() * s
		for j in topf.size():
			w -= topf[j][1]
			if w <= 0.0 or j == topf.size() - 1:
				angebot.insert(rng.randi() % (angebot.size() + 1), topf[j][0]); topf.remove_at(j); break

func nimm(k: int) -> void:
	if k >= angebot.size(): return
	var c: Dictionary = angebot[k]
	angebot = []; gewaehlt += 1; gib(c)

func gib(c: Dictionary) -> void:
	genommen.append(c)
	match c.art:
		"neu": hat[c.a] = maxi(hat[c.a], 1)
		"mehr": hat[c.a] += 1
		"pfeil":
			var k: int = c.a * 5 + c.b
			if pfeile.has(k): pfeile[k][0] = maxi(1, pfeile[k][0] / 2)
			else:
				pfeile[k] = [JEDER[c.b], 0, c.b, false]; von[c.a].append(pfeile[k])
				hat[c.b] = maxi(hat[c.b], 1)
			for q in pfeile: pfeile[q][3] = kreis_mit(q / 5, q % 5)
