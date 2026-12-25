class_name Starauftritt
extends Control
## Der große Moment einer Truppe, ganz ohne Worte: Eine Irisblende schließt sich um sie, sie steht riesig im Bild, holt aus,
## schlägt zu, und mit dem Schlag reißt die Blende auf. Dahinter fegt der Dammbruch die Horde weg.
## So lange steht das Spiel (`haelt`), zugeschlagen wird genau auf das Ereignis `dammbruch` aus dammbruch.gd.

const MITTE := Vector2(640, 372)
const KREIS := 316.0 # Halbmesser der Blende
const AUSHOLEN := 0.9 # Sekunden, danach läuft das Spiel weiter und der Schlag beginnt
const HOECHSTENS := 2.0 # spätestens dann ist Schluss, auch ohne Knall
const SCHLAG := AUSHOLEN + 0.3 # ab hier schlägt sie zu, der Treffer sitzt dann auf dem Ereignis
const AUF := 0.55 # so lange reißt die Blende auf und die Truppe stürzt zurück aufs Feld
const INK := Color("120c11")

static var da: Starauftritt

var haelt := true
var hud: Hud
var pfad := ""
var bilder: SpriteFrames # die Bögen der Horde kennen nur die Grafikkarte, für den Auftritt wird die Figur kurz einzeln geladen
var ton_ := Color.WHITE
var hell := Color("ffd84a")
var dunkel := Color("e8492f")
var rang := 0
var welt_: World
var art := 0
var fuss_ := Vector2.ZERO # wo im Bild die Füße stehen
var tempo := 1.0
var t := 0.0
var knall := -1.0 # seit dem Schlag
var samen := 0
var ruhig := false

static func laeuft() -> bool:
	return is_instance_valid(da) and not da.is_queued_for_deletion()

static func haelt_an() -> bool:
	return laeuft() and da.haelt

static func zeig(h: Hud, welt: World, kind: int, stufe: int, schnell := 1.0, steht := true) -> void:
	if laeuft():
		da.queue_free()
	var s := Starauftritt.new()
	s.pfad = "res://stil/figuren/%s.tres" % World.TROOP[kind]
	ResourceLoader.load_threaded_request(s.pfad)
	s.hud = h
	s.welt_ = welt
	s.art = kind
	var m: Dictionary = welt.schar._masse("figuren/" + World.TROOP[kind])
	s.fuss_ = Vector2(m.fuss[0], m.fuss[1])
	s.rang = stufe
	s.tempo = maxf(1.0, schnell)
	s.haelt = steht
	s.ruhig = Film.ruhig
	var v: int = (h.sim as Dammbruch).varianten[kind]
	if v > 0:
		s.ton_ = Variantenbild.farbe(kind, v).lerp(Color.WHITE, 0.4)
	var c := Icon.farbe("t%d" % kind)
	c.v = maxf(c.v, 0.75)
	if c.s < 0.4: # helle Truppen heben sich sonst nicht ab
		c = Color("e8862f")
	s.dunkel = [c, Color("e0322a"), Color("7a35c9")][stufe]
	s.hell = [Color("ffe27a"), Color("ffc22e"), Color("ff8ad0")][stufe]
	da = s
	h.add_child(s)

## Jetzt trifft es: Die Blende platzt.
static func trifft() -> void:
	if laeuft() and da.knall < 0.0:
		da.haelt = false
		da.knall = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	visible = not hud.sim.paused and not hud.sim.over and not hud.titel.haelt
	if hud.sim.over:
		haelt = false
		queue_free()
		return
	if not visible:
		return
	delta = minf(delta, 0.05) * tempo
	if bilder == null:
		if ResourceLoader.load_threaded_get_status(pfad) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			bilder = ResourceLoader.load_threaded_get(pfad)
		if bilder == null:
			delta = minf(delta, maxf(0.0, 0.1 - t)) # die Blende schließt sich schon, die Figur kommt gleich
	t += delta
	samen = int(t * 12.0)
	if knall >= 0.0:
		knall += delta
		if knall > AUF:
			queue_free()
	elif t > AUSHOLEN:
		haelt = false
		if t > HOECHSTENS:
			trifft()
	queue_redraw()

func _zacken(m: Vector2, r: float, tief: float, n: int, dreh: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2:
		p.append(m + Vector2.from_angle(TAU * i / (n * 2.0) + dreh) * r * (1.0 if i % 2 == 0 else tief))
	return p

func _draw() -> void:
	var k := minf(size.x / 1280.0, size.y / 720.0)
	draw_set_transform((size - Vector2(1280, 720) * k) * 0.5, 0.0, Vector2.ONE * k)
	var zu := smoothstep(0.0, 0.2, t)
	var r := lerpf(980.0, KREIS + 12.0 * rang, 1.0 - pow(1.0 - zu, 3.0))
	var spannung := smoothstep(0.25, AUSHOLEN, t)
	r *= 1.0 - 0.1 * spannung # die Blende zieht sich zusammen, während sie ausholt
	if knall >= 0.0:
		_offen(r)
		if bilder != null:
			_figur(1.0)
		return
	# Strahlen im Kreis, sie drehen sich immer schneller
	var dreh := t * 0.5 + 2.4 * spannung * spannung * t
	if ruhig:
		dreh = t * 0.3
	draw_circle(MITTE, r + 4.0, hell)
	var n := 11 + 2 * rang
	for i in n:
		var a := TAU * i / n + dreh
		draw_colored_polygon(PackedVector2Array([MITTE, MITTE + Vector2.from_angle(a) * (r + 6.0), MITTE + Vector2.from_angle(a + PI / n * 0.5) * (r + 9.0), MITTE + Vector2.from_angle(a + PI / n) * (r + 6.0)]), dunkel)
	if zu >= 1.0: # dahinter ein Stern, der mit der Spannung wächst
		var s := r * (0.42 + 0.28 * spannung) * (1.0 + 0.03 * (samen % 2))
		draw_colored_polygon(_zacken(MITTE, s + 9.0, 0.72, 13, samen * 0.19), INK)
		draw_colored_polygon(_zacken(MITTE, s, 0.72, 13, samen * 0.19), dunkel.darkened(0.72))
	_blende(r)
	if bilder != null:
		_figur(spannung)

## Alles außerhalb des Kreises ist schwarz, der Rand leicht zittrig wie von Hand gezogen
func _blende(r: float) -> void:
	var innen := PackedVector2Array()
	var n := 48
	for i in n + 1:
		var a := TAU * (i % n) / n
		innen.append(MITTE + Vector2.from_angle(a) * (r + 2.2 * sin(i % n * 5.3 + samen * 2.1)))
	for i in n:
		var a := (innen[i] - MITTE).normalized() * 1500.0
		var b := (innen[i + 1] - MITTE).normalized() * 1500.0
		draw_colored_polygon(PackedVector2Array([innen[i], innen[i + 1], MITTE + b, MITTE + a]), INK)
	draw_polyline(innen, INK, 9.0)

func _figur(spannung: float) -> void:
	var schlag := t >= SCHLAG
	var an := "angriff" if schlag else "ausholen"
	for art: String in ["-pointe", "-wild"]:
		if bilder.has_animation(an + art):
			an += art
			break
	var n := bilder.get_frame_count(an)
	var q := clampf((t - SCHLAG) / 0.62, 0.0, 0.999) if schlag else clampf((t - 0.2) / 0.5, 0.0, 0.999)
	var bild := bilder.get_frame_texture(an, int(q * n))
	var gross := 2.15 + 0.35 * spannung + 0.12 * rang + (0.5 * smoothstep(0.0, 0.5, q) if schlag else 0.0)
	var rein := clampf((t - 0.08) / 0.2, 0.0, 1.0) # springt von unten herein
	var stauch := 1.0 + 0.22 * sin(rein * PI * 1.5) * (1.0 - rein) - 0.13 * spannung * (0.0 if schlag else 1.0)
	var zittern := Vector2.ZERO if ruhig or schlag else Vector2(sin(t * 95.0), cos(t * 83.0)) * 7.0 * spannung * spannung
	if knall >= 0.0: # mit dem Knall stürzt sie auf ihren Platz im Feld
		var f := clampf((knall - 0.1) / (AUF - 0.16), 0.0, 1.0)
		var k := minf(size.x / 1280.0, size.y / 720.0)
		var platz := (_platz() - (size - Vector2(1280, 720) * k) * 0.5) / k
		f *= f
		draw_set_transform_matrix(_ort((MITTE + Vector2(0, 165)).lerp(platz, f) - Vector2(0, 150.0 * sin(f * PI)), Vector2.ONE * lerpf(gross * 1.15, 0.25, f)))
		draw_texture(bild, -fuss_, Color(ton_, 1.0 - smoothstep(0.85, 1.0, f)))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var fuss := MITTE + Vector2(0, 165.0 + 520.0 * pow(1.0 - rein, 2.0)) + zittern
	var masse := gross * Vector2(2.0 - stauch, stauch)
	draw_set_transform_matrix(_ort(fuss, masse))
	draw_texture(bild, -fuss_, ton_)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _ort(p: Vector2, masse: Vector2) -> Transform2D:
	var k := minf(size.x / 1280.0, size.y / 720.0)
	return Transform2D(0.0, Vector2.ONE * k, 0.0, (size - Vector2(1280, 720) * k) * 0.5) * Transform2D(0.0, masse, 0.0, p)

func _platz() -> Vector2:
	for u in hud.sim.troops:
		if u.kind == art and welt_.shows.has(u.id):
			return welt_.cam.unproject_position(welt_.shows[u.id].feet)
	return size * 0.5

## Der Schlag: ein weißes Bild, dann fliegt die Blende als gezackter Ring aus dem Bild und gibt die Welt frei
func _offen(r: float) -> void:
	var q := clampf(knall / AUF, 0.0, 1.0)
	if q < 0.14 and not ruhig:
		draw_rect(Rect2(-400, -400, 2100, 1600), Color("fffbe8"))
		draw_colored_polygon(_zacken(MITTE, 560.0, 0.6, 15, 0.1), INK)
		draw_colored_polygon(_zacken(MITTE, 520.0, 0.6, 15, 0.1), hell)
		return
	var weit := lerpf(r, 1250.0, 1.0 - pow(1.0 - q, 2.2))
	var n := 17
	for z: Array in [[1.0, INK, 1700.0], [1.0, dunkel, 95.0 * (1.0 - q) + 12.0], [0.97, hell, 42.0 * (1.0 - q) + 6.0]]:
		for i in n * 2:
			var a := TAU * i / (n * 2.0) + 0.1
			var b := TAU * (i + 1) / (n * 2.0) + 0.1
			var ra: float = weit * z[0] * (1.0 if i % 2 == 0 else 0.76)
			var rb: float = weit * z[0] * (1.0 if i % 2 == 1 else 0.76)
			draw_colored_polygon(PackedVector2Array([MITTE + Vector2.from_angle(a) * ra, MITTE + Vector2.from_angle(b) * rb, MITTE + Vector2.from_angle(b) * (rb + z[2]), MITTE + Vector2.from_angle(a) * (ra + z[2])]), z[1])
