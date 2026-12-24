class_name Zwischenbild
extends Node3D
## Bilder und Schauspiel der Zwischenbosse, Regeln siehe zwischenboss.gd. Bewegungen spielt Bosse (bosse.gd), hier steht, was jeder extra tut.

const SILBER := Color("dfe3e6")
const TRAENE := Color("a9d8ea")
const SCHALE := Color("b7b0b4")
## Wer fällt vom Himmel, wer kommt von der Seite herein?
const KOMMT := {Zwischenboss.PUDDING: "fall", Zwischenboss.NUSS: "fall"}
const SEITE := {Zwischenboss.ZWIEBEL: 9.0, Zwischenboss.RADIESCHEN: 17.0, Zwischenboss.OBER: 14.0}
const GEHT := ["", "luftballon", "kreisel", "scheppert", "kreisel", "scheppert", "luftballon"]
const GROSS := 1.5
const EINZUG := 0.75 # Sekunden

var w: DammbruchWelt
var groesse := {} # id -> geglättete Größe
var seit := {} # id -> Sekunden seit dem Auftritt
var graeber := {} # id der Truppe -> Grabstein

func _init(welt: DammbruchWelt) -> void:
	w = welt

func leer() -> void:
	groesse.clear()
	seit.clear()
	for g: Node in graeber.values():
		g.queue_free()
	graeber.clear()

## Nach World._place: Größe, Blickrichtung, Einzug von der Seite
func stelle(s: World.Show, u: Sim.Unit, delta: float) -> void:
	var soll := 1.0
	match u.zb:
		Zwischenboss.PUDDING:
			soll = [1.0, 0.5, 0.72, 1.05][u.zs]
		Zwischenboss.ZWIEBEL:
			soll = lerpf(0.72, 1.15, float(u.zs) / Zwischenboss.SCHALEN[mini(u.zn, 5)])
	soll *= GROSS * (1.0 + 0.05 * u.zn) # später kommen sie größer
	var g: float = lerpf(groesse.get(u.id, soll), soll, 1.0 - exp(-9.0 * delta))
	groesse[u.id] = g
	if not seit.has(u.id):
		seit[u.id] = 0.0 if u.emerge > 0.0 else 9.0 # Stücke eines Puddings kommen ohne Auftritt
		if u.emerge > 0.0 and KOMMT.has(u.zb):
			s.z.art = KOMMT[u.zb]
			s.z.seit = 0.0
	seit[u.id] += delta
	s.gleitet = false
	s.f.x *= g
	s.f.y *= g
	if SEITE.has(u.zb) and seit[u.id] < EINZUG:
		var k: float = 1.0 - seit[u.id] / EINZUG
		var rechts := 1.0 if s.feet.x >= w.kpos.x else -1.0
		s.f.position += w.trick.bx * rechts * SEITE[u.zb] * k * k
		if Engine.get_process_frames() % 3 == 0:
			w.trick.staub(s.f.position, 1.0, 1)
	if u.zb == Zwischenboss.OBER and u.emerge <= 0.0: # das Tablett zeigt dorthin, wo es abfängt
		var links := cos(u.zw) < 0.0
		if absf(cos(u.zw)) > 0.12 and s.left != links:
			s.left = links
			s.f.schau(links)

## Zeichen am Boden, jedes Bild nach dem Rauschbild
func laufen() -> void:
	for u in w.bruch.zwischen:
		if u.zb == Zwischenboss.OBER and u.emerge <= 0.0:
			var m := World.v3(u.pos, 0.08)
			w.rausch._bogen(m, 2.3, u.zw - Zwischenboss.SCHILD_WEIT, u.zw + Zwischenboss.SCHILD_WEIT, 0.17, SILBER)
			w.rausch._bogen(m, 1.95, u.zw - Zwischenboss.SCHILD_WEIT * 0.8, u.zw + Zwischenboss.SCHILD_WEIT * 0.8, 0.06, SILBER)
	for id: int in graeber.keys():
		if not w.bruch.begraben.any(func(u: Sim.Unit) -> bool: return u.id == id):
			var g: Node3D = graeber[id]
			graeber.erase(id)
			w.trick.staub(g.position, 1.6, 3)
			g.queue_free()

func _tat(id: int, akt: String) -> void:
	if w.shows.has(id):
		w.bosse.tat(w.shows[id], akt)

func _quetsch(id: int, q: float) -> void:
	if w.shows.has(id):
		w.shows[id].z.q = q
		w.shows[id].z.wach = true

func ereignis(ev: Dictionary) -> void:
	match ev.e:
		"zb_schale":
			var p := World.v3(ev.pos, 1.6)
			for i in 3:
				w._splat(p, SCHALE, 2.6, 0.55)
			_quetsch(ev.id, 0.86)
			_tat(ev.id, "getroffen")
		"zb_heult":
			for i in 16: # zwei Bögen aus Tränen
				var a := i * TAU / 16.0
				w._drop(World.v3(ev.pos, 1.9), World.v3(ev.pos + Vector2.from_angle(a) * randf_range(3.5, 6.0)), TRAENE, 0.42, 0.7, 2.6)
		"zb_prallt":
			w.trick.marke(Trick.STERN, World.v3(ev.pos, 1.7) + w.trick.bx * randf_range(-1.0, 1.0), 1.3, Trick.CREME, 0.2)
		"zb_knackt":
			var p := World.v3(ev.pos, 1.6)
			for i in 12:
				w._splat(p, [SCHALE, World.INK][i % 2], 4.0, 0.7)
			w.trick.einschlag(p, 8.0)
			w.trick.halt(World.v3(ev.pos), 0.12)
			w.trick.stoss(Vector2.UP, 0.6)
			_quetsch(ev.id, 0.6)
		"zb_pling":
			_tat(ev.id, "block")
			w.trick.marke(Trick.STERN, World.v3(ev.pos, 1.7), 1.5, Trick.CREME, 0.2)
		"zb_sturz":
			var p := World.v3(ev.pos)
			w.trick.staub(p, 2.2, 5)
			w.trick.einschlag(p + Vector3(0, 1, 0), 6.0)
			w.trick.stoss(Vector2.UP, 0.5)
			_quetsch(ev.id, 0.5)
		"zb_teilt", "zb_waechst":
			var p := World.v3(ev.pos, 1.0)
			for i in 8:
				w._splat(p, [Trick.CREME, World.INK][i % 2], 2.6, 0.6)
			_quetsch(ev.id, 0.5)
			w.trick.stoss(Vector2.UP, 0.3)
			if ev.has("weg") and w.shows.has(ev.weg):
				w.shows[ev.weg].z.tod = "versinken"
		"zb_graebt":
			var g := Sprite3D.new()
			g.texture = preload("res://stil/effekte/grab.png")
			g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			g.shaded = false
			g.pixel_size = 2.3 / g.texture.get_height()
			g.offset.y = g.texture.get_height() * 0.45
			g.position = World.v3(ev.pos)
			g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			add_child(g)
			graeber[ev.wen] = g
			g.scale = Vector3(1.6, 0.1, 1.0)
			g.create_tween().tween_property(g, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			w.trick.staub(g.position, 1.8, 4)
			_tat(ev.id, "spott")
		"zb_weg":
			w.trick.spaeter(Trick.BOSS_ENDE - 0.2, w.trick.jubel)
