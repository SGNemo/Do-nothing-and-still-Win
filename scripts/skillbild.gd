class_name Skillbild
extends Wuerze
## Zeichnet die Auftritte der zwölf Truppen-Skills (skill.gd). Reine Darstellung, mit demselben Baukasten wie die Geschmäcker.
## Bilder: tools/werkstatt/skills.py, gleiche Reihenfolge wie hier. Beim ersten Mal im Run steht der Name des Skills dabei,
## noch einmal, wenn er ab Stufe Skill.GROSS mehr kann.

enum { S_KOPF, S_FEDER, S_WOLKE, S_BLITZ, S_FAUST, S_RISS, S_KRALLE, S_PLUMPS, S_REITER, S_HIEB, S_NIESER, S_SPOREN, S_STICH, S_KRACH, S_NOTE, S_SPOT, S_PFEIFE, S_EI, S_SCHALE, S_FORMEN }
const NAME_DAUER := 1.5

var genannt := {} # Skill -> schon beim Namen genannt
var ruhe := 0.0 # nie zwei Namen auf einmal
var hand := false

func _init(world: World) -> void:
	super(world)
	datei = "skills"
	formen = S_FORMEN

func start() -> void:
	super()
	genannt.clear()
	ruhe = 0.0

## Spielsekunden in echte
func _echt(sek: float) -> float:
	return sek / maxf(0.5, w.pace)

func ereignis(ev: Dictionary) -> void:
	match ev.e:
		"skill":
			_skill(ev)
		"hurt":
			if ev.get("skill", -1) == Sim.KRAKE and w.shows.has(ev.id) and kleb_frei >= 1.0:
				kleb_frei -= 1.0
				var sh: World.Show = w.shows[ev.id]
				var z := zeig(S_PFEIFE, VORN, sh.feet + w.trick.by * sh.mitte * 2.0, 2.7, 0.3)
				hand = not hand
				if z != null:
					z.spiegel = float(hand)
		"spukhieb":
			if w.shows.has(ev.id):
				var sh: World.Show = w.shows[ev.id]
				var z := zeig(S_HIEB, VORN, (sh.feet + World.v3(ev.to)) * 0.5 + w.trick.by * 1.1, 2.9, 0.32)
				if z != null:
					z.spiegel = 1.0 if ev.to.x < sh.feet.x else 0.0
		"blast":
			match ev.get("skill", -1):
				Sim.KRAEHEN:
					zeig(S_PLUMPS, VORN, World.v3(ev.pos, 0.9), 1.6 + ev.r, 0.5)
				Sim.HUHN:
					zeig(S_SCHALE, VORN, World.v3(ev.pos, 1.0), 1.4 + ev.r, 0.6)

func _skill(ev: Dictionary) -> void:
	var p := World.v3(ev.pos)
	var sh: World.Show = w.shows.get(ev.id)
	var mal := 1.2 if ev.gross else 1.0
	match ev.k:
		Sim.SKELETT:
			var dur := maxf(0.25, _echt(Skill.KOPF_WEIT / 10.0))
			var hin := World.v3(ev.to, 1.1)
			_flug(S_KOPF, p + w.trick.by * 1.6, hin, 1.7 * mal, dur, 0.5, 0.0)
			_flug(S_KOPF, hin, p + w.trick.by * 1.6, 1.7 * mal, dur, 0.5, dur)
		Sim.SCHLEIM:
			zeig(S_FEDER, HINTEN, p + w.trick.by * 0.9, 2.8 * mal, 0.45)
		Sim.IRRLICHT:
			for i in ev.ziele.size():
				var q := World.v3(ev.ziele[i])
				if zeichen.filter(func(z: Zeichen) -> bool: return z.form == S_WOLKE).size() >= 4: # sonst sieht man vor lauter Wolken die Horde nicht
					break
				zeig(S_WOLKE, VORN, q + w.trick.by * 5.0, 2.5 * mal, 0.75, Vector3.ZERO, 0.0, 0.07 * i)
				var b := zeig(S_BLITZ, VORN, q + w.trick.by * 2.4, 2.4 * mal, 0.4, Vector3.ZERO, 0.0, 0.07 * i + 0.06)
				if b != null:
					b.flach = 1.8
			w.trick.stoss(Vector2.DOWN, 0.14)
		Sim.GOLEM:
			zeig(S_RISS, BODEN, p, ev.r * 2.1, 0.6)
			zeig(S_FAUST, VORN, p + w.trick.by * 2.2, 3.6 * mal, 0.55)
			w.trick.beben(p, ev.r + 0.8, 7.0)
			w.trick.stoss(Vector2.DOWN, 0.25)
		Sim.GEIST:
			var o: World.Show = w.shows.get(ev.wen)
			if o != null: # springt hinein
				_flug(S_REITER, p + w.trick.by * 1.5, o.feet + w.trick.by * o.mitte * 2.6, 2.0, 0.25, 1.0, 0.0)
		Sim.PILZ:
			zeig(S_SPOREN, BODEN, p, ev.r * 2.2, 0.65)
			zeig(S_NIESER, VORN, p + w.trick.by * 1.5, 4.2 * mal, 0.5)
		Sim.FEUER:
			var z := zeig(S_STICH, VORN, World.v3(ev.to) + w.trick.by * 2.6, 3.0 * mal, 0.6)
			if z != null:
				z.flach = 2.0
		Sim.MOPS:
			zeig(S_KRACH, VORN, p + w.trick.by * 1.0, minf(5.0, 2.4 + 0.2 * ev.n) * mal, 0.5)
			w.trick.stoss(Vector2.UP, 0.12 + 0.015 * mini(ev.n, 14))
		Sim.HASE:
			for id: int in ev.wer:
				var o: World.Show = w.shows.get(id)
				if o != null:
					_flug(S_NOTE, p + w.trick.by * 2.0, o.feet + w.trick.by * 1.8, 1.8, 0.4, 2.2, 0.0)
					zeig(S_SPOT, BODEN, o.feet, 3.6, 0.7, Vector3.ZERO, 0.0, 0.35)
			if ev.wer.is_empty():
				zeig(S_SPOT, BODEN, p, 9.0, 0.5)
		Sim.HUHN:
			zeig(S_SPOT, BODEN, p, 3.0, 0.5)
	_nennen(ev, sh.feet if sh != null else p)

func _flug(form: int, von: Vector3, nach: Vector3, size: float, dur: float, hoch: float, wart: float) -> void:
	var z := zeig(form, VORN, von, size, dur, Vector3.ZERO, 0.0, wart)
	if z != null:
		z.zu = nach
		z.schleife = true
		z.spiegel = 0.0
		z.bogen = hoch
		z.steif = true

func laufen(delta: float, moving: bool) -> void:
	var s := w.sim
	t += delta
	ruhe -= delta
	voll.fill(0)
	kleb_frei = minf(4.0, kleb_frei + delta * 14.0)
	for e in s.enemies: # die Krähen tragen ihn, bis er fällt
		if e.fall > 0.0 and w.shows.has(e.id):
			var sh: World.Show = w.shows[e.id]
			_setz(VORN, S_KRALLE, _bild(e.id, 18.0), sh.f.position + w.trick.by * (sh.mitte * 2.6 * sh.size + 0.5), 2.6, 2.6)
	for e in s.besessene:
		var sh: World.Show = w.shows.get(e.id)
		if sh != null and not e.gone and sh.f.visible and e.spuk < Skill.SPUK_ZEIT - _echt(0.25):
			_setz(VORN, S_REITER, _bild(e.id, 10.0), sh.f.position + w.trick.by * (sh.mitte * 2.5 * sh.size + 0.35), 2.0, 2.0)
	for g in s.eggs:
		if g.gross:
			var grow := minf(1.0, (16.0 - g.ttl) * 3.0 + 0.3)
			var rollt := g.ziel != null and not g.ziel.gone
			var at := World.v3(g.pos)
			w._shadow(at, 1.5)
			_setz(HINTEN, S_EI, _bild(g.id, 12.0) if rollt and moving else 0, at + w.trick.by * 0.85, 2.1 * grow, 2.1 * grow, 0.0, 1.0 if rollt and g.ziel.pos.x < g.pos.x else 0.0)
	_einmalige(delta)
	for i in 3:
		lagen[i].visible_instance_count = voll[i]

## Der Name in Schreibschrift über der Truppe
func _nennen(ev: Dictionary, wo: Vector3) -> void:
	var schluessel: int = ev.k * 2 + int(ev.gross)
	if genannt.has(schluessel) or ruhe > 0.0 or w.trick.klein or w.wucht.schilder.size() < Wucht.SCHILDER: # zählt gerade eine Kette, kommt der Name beim nächsten Mal
		return
	genannt[schluessel] = true
	if ev.gross:
		genannt[ev.k * 2] = true
	ruhe = NAME_DAUER + 0.4 # erst wenn der letzte weg ist, sonst liegen zwei übereinander
	var l := Label3D.new()
	l.text = Skill.NAMES[ev.k]
	l.font = load("res://stil/lobster.ttf")
	l.pixel_size = 0.0105
	l.font_size = 128
	l.outline_size = 40
	var c := World.kind_color(ev.k)
	l.modulate = c.lightened(clampf(0.75 - c.get_luminance(), 0.0, 0.5)) # auf Tusche muss auch Braun leuchten
	l.outline_modulate = World.INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 9
	l.outline_render_priority = 8
	add_child(l)
	var weg := wo + w.trick.by * 3.6 - w.kpos # bleibt im Bild, auch wenn die Truppe am Rand steht
	var z := w.abstand() # bei jedem Zoom gleich groß und im Bild
	l.position = w.kpos + w.trick.bx * clampf(weg.dot(w.trick.bx), -9.0 * z, 9.0 * z) + w.trick.by * clampf(weg.dot(w.trick.by), -4.0 * z, 6.0 * z)
	l.pixel_size *= z
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * (1.15 if ev.gross else 1.0), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(l, "position", l.position + w.trick.by * 0.8, NAME_DAUER)
	tw.tween_property(l, "scale", Vector3.ONE * 0.01, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK) # zieht sich weg, halb durchsichtig wäre er nur Matsch
	tw.tween_callback(l.queue_free)
