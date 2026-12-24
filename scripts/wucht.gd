class_name Wucht
extends Node3D
## Rangfolge im Kampf: Was der Spieler gebaut hat, fällt auf, Alltägliches tritt zurück. Dazu Treffer auf den Kessel.
## Reine Darstellung. Liest aus Sim und den Ereignissen, ändert dort nichts und benutzt auch nicht dessen Zufall.
##
## Jeder Besiegte wird dem Teil des Aufbaus zugeschrieben, der ihn gefällt hat (grund): Geschmack, Skill oder Truppe.
## Fallen mehrere dicht hintereinander am selben Fleck, ist das eine Kette. Sie zählt sichtbar mit ("Knallig ×9").
## Ragt eine Kette über das Übliche hinaus (latte), entlädt sie sich: Das Licht fällt auf sie, eine Druckwelle, ein Stoß.
## Die Latte steigt mit jeder Entladung und sinkt langsam wieder. So bleibt der Rhythmus gleich, egal wie stark der Aufbau ist.

const KEINER := -1
const SKILL := 10 # ab hier: 10 + Truppe, deren Skill traf
const TRUPPE := 30 # ab hier: 30 + Schadensquelle, die ohne Geschmack mit einem Knall traf
const NAH := 8.0 # so weit auseinander gehört es noch zur selben Kette, Meter
const PAUSE := 0.75 # so lange wartet sie auf den Nächsten
const LATTE := 6.0 # so viele braucht die erste Entladung
const BODEN := 4.0 # tiefer sinkt die Latte nie
const RUHE := 6.0 # Sekunden zwischen zwei Entladungen
const SCHILDER := 2 # so viele Ketten zählen zugleich sichtbar mit
const SCHRIFT := 40
const TOPF_TAKT := 0.3 # Treffer auf den Kessel werden so lange gesammelt

class Kette:
	var grund: int
	var n := 0
	var ort: Vector3
	var offen := 0.0 # so lange darf der Nächste noch auf sich warten lassen
	var entladen := false
	var schild: Label
	var gross := 1.0
	var hoch := 0.0 # so weit ist das Schild schon gestiegen, Meter

var w: World
var ketten: Array[Kette] = []
var schilder: Array[Label] = [] # freie
var latte := LATTE
var ruhe := 0.0
var licht := 0.0 # Scheinwerfer, läuft von 1 auf 0
var licht_ort := Vector3.ZERO
var licht_r := 0.3
var grund_jetzt := KEINER # wer den letzten Treffer verursacht hat
var opfer := -1 # und wen
var opfer_grund := {} # id -> grund, bis der Treffer zu sehen ist
var topf_dmg := 0.0
var topf_wer := 0
var topf_zeit := 0.0
var topf_latte := 0.0 # im Gedränge zählt nur jeder große Schlag groß, auch hier steigt und sinkt eine Latte

func _init(world: World) -> void:
	w = world

func bereit() -> void:
	for i in SCHILDER: # liegen über dem Filmfilter, bleiben also auch im Grauen bunt und im Scheinwerfer hell
		var l := Label.new()
		l.label_settings = LabelSettings.new()
		l.label_settings.font = load("res://stil/lobster.ttf")
		l.label_settings.font_size = SCHRIFT
		l.label_settings.outline_size = 14
		l.label_settings.outline_color = World.INK
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.visible = false
		schilder.append(l)

func start() -> void:
	for k in ketten:
		_frei(k)
	ketten.clear()
	opfer_grund.clear()
	latte = LATTE
	ruhe = 0.0
	licht = 0.0
	topf_dmg = 0.0
	w.film.scheinwerfer(Vector2.ZERO, Vector2.ZERO, 1.0, 1.0, 0.0)
	for l in schilder:
		if l.get_parent() == null:
			w.film_layer.add_child(l)

# ---------------------------------------------------------------- Wer war das?

## Welcher Teil des Aufbaus steckt hinter diesem Treffer? KEINER: die Diener des Kessels oder ein gewöhnlicher Hieb.
func _grund(ev: Dictionary) -> int:
	var s := w.sim
	var src: int = ev.src
	if ev.get("skill", -1) >= 0:
		return SKILL + int(ev.skill)
	var wahl := KEINER
	var bits: int = s.zunge[src]
	if src == Sim.SRC_FUND: # platzende Besiegte oder ein Feuer ohne Feuerteufel
		bits |= (1 << Geschmack.KNALLIG) | (1 << Geschmack.SCHARF)
	elif src == Sim.SRC_FEUER:
		bits |= 1 << Geschmack.SCHARF
	for g in Geschmack.ANZAHL: # der stärkste Geschmack bekommt den Ruhm
		if bits & 1 << g and s.combo(g) > (0 if wahl < 0 else s.combo(wahl)):
			wahl = g
	if wahl < 0 and src in [Sim.SRC_SCHLEIM, Sim.SRC_GOLEM, Sim.SRC_FEUER, Sim.SRC_PILZ, Sim.SRC_MIX]:
		return TRUPPE + src
	return wahl

func farbe(grund: int) -> Color:
	if grund >= TRUPPE:
		return World.kind_color(grund - TRUPPE - 1)
	if grund >= SKILL:
		return World.kind_color(grund - SKILL)
	return Geschmack.COLOR[grund] if grund >= 0 else w.brew

func _name(grund: int) -> String:
	if grund >= TRUPPE:
		return tr(Sim.T_NAMES[grund - TRUPPE - 1]) if grund - TRUPPE - 1 < Sim.KINDS else ""
	return tr(Skill.NAMES[grund - SKILL] if grund >= SKILL else Geschmack.NAMES[grund])

## Hat der Aufbau diesen Gegner gerade getroffen, oder war es Alltag? Gilt bis der Treffer zu sehen ist.
func gebaut(id: int) -> bool:
	return opfer_grund.get(id, KEINER) >= 0

func ereignis(ev: Dictionary) -> void:
	match ev.e:
		"hurt":
			opfer = ev.id
			grund_jetzt = _grund(ev)
			if grund_jetzt >= 0 or not opfer_grund.has(ev.id): # im selben Augenblick geht der Aufbau vor
				opfer_grund[ev.id] = grund_jetzt
		"die":
			if ev.id == opfer and not Sim.is_boss(ev.kind):
				ev.grund = grund_jetzt
				if grund_jetzt >= 0:
					_zaehlt(grund_jetzt, World.v3(ev.pos))
			else:
				ev.grund = KEINER

# ---------------------------------------------------------------- Ketten

func _zaehlt(grund: int, p: Vector3) -> void:
	if w.trick.frei_tempo or w.trick.klein:
		return
	var k: Kette = null
	for o in ketten:
		if o.grund == grund and o.offen > 0.0 and o.ort.distance_to(p) < NAH:
			k = o
			break
	if k == null:
		k = Kette.new()
		k.grund = grund
		k.ort = p
		ketten.append(k)
	k.n += 1
	k.ort = k.ort.lerp(p, 1.0 / k.n)
	k.offen = PAUSE
	if k.n >= maxf(4.0, latte * 0.6):
		_schild(k)
	if k.n >= latte and ruhe <= 0.0 and not k.entladen and _im_bild(k.ort):
		_entladung(k)

## Am Rand oder unter den Anzeigen lenkt ein großer Moment nur ab.
func _im_bild(p: Vector3) -> bool:
	var q := w.cam.unproject_position(p + w.trick.by) / Vector2(w.get_viewport().get_visible_rect().size)
	return q.x > 0.1 and q.x < 0.9 and q.y > 0.16 and q.y < 0.76

func _schild(k: Kette) -> void:
	var name_ := _name(k.grund)
	if name_ == "" or k.schild == null and w.skills.ruhe > 0.4: # da steht gerade der Name eines Skills, zwei Schriften liegen sonst übereinander
		return
	if k.schild == null:
		if schilder.is_empty(): # eine größere Kette verdrängt eine kleinere
			for o in ketten:
				if o.schild != null and o.n < k.n:
					_frei(o)
					break
		if schilder.is_empty():
			return
		k.schild = schilder.pop_back()
		var c := farbe(k.grund)
		k.schild.label_settings.font_color = c.lightened(clampf(0.72 - c.get_luminance(), 0.0, 0.5)) # auf Tusche muss auch Braun leuchten
		k.schild.visible = true
		k.gross = 0.3
	k.schild.text = "%s ×%d" % [name_, k.n]
	k.gross = maxf(k.gross, _gross(k) * 1.4) # hüpft bei jedem, der dazukommt

func _gross(k: Kette) -> float:
	return clampf(0.75 + 0.04 * k.n, 0.85, 1.5)

## Über der Kette, aber nie vor dem Gesicht des Kessels, unter den Anzeigen oder auf einem anderen Schild
func _haengen(k: Kette) -> void:
	var l := k.schild
	var full := Vector2(w.get_viewport().get_visible_rect().size)
	var halb := l.get_minimum_size() * 0.5
	var p := w.cam.unproject_position(k.ort + w.trick.by * (4.4 + k.hoch))
	var topf_ := w.cam.unproject_position(w.kpos + w.trick.by * 3.6 * w.shown_scale)
	var r := absf(w.cam.unproject_position(w.kpos + w.trick.by * 3.6 * w.shown_scale + w.trick.bx * 2.4 * w.shown_scale).x - topf_.x)
	if absf(p.y - topf_.y) < r + halb.y and absf(p.x - topf_.x) < r + halb.x:
		p.x = topf_.x + (r + halb.x) * (1.0 if p.x >= topf_.x else -1.0)
	p = p.clamp(Vector2(full.x * 0.04 + halb.x, full.y * 0.27), Vector2(full.x * 0.96 - halb.x, full.y * 0.74))
	for o in ketten:
		if o == k:
			break
		if o.schild != null and absf(o.schild.position.y + halb.y - p.y) < halb.y * 2.2 and absf(o.schild.position.x + halb.x - p.x) < halb.x * 2.2:
			p.y += halb.y * 2.2
	l.pivot_offset = halb
	l.position = p - halb
	l.scale = Vector2.ONE * k.gross
	l.rotation = -0.05

func _frei(k: Kette) -> void:
	if k.schild != null:
		k.schild.visible = false
		schilder.append(k.schild)
		k.schild = null

## Der Aufbau hat gerade richtig abgeräumt.
func _entladung(k: Kette) -> void:
	k.entladen = true
	latte = maxf(latte, k.n) * 1.25
	ruhe = RUHE
	var c := farbe(k.grund)
	licht = 1.0
	licht_ort = k.ort
	licht_r = clampf(0.2 + 0.006 * k.n, 0.24, 0.36)
	druckwelle(k.ort, 8.0, 24.0)
	var ring := w.trick.marke(Trick.RING, k.ort + w.trick.by * 0.2, 13.0, c, 0.5, Vector3.ZERO, 0.0)
	if ring != null:
		ring.flach = 0.55
	w.trick.einschlag(k.ort + w.trick.by, 8.0)
	w.trick.halt(k.ort, 0.09, 8.0)
	w.trick.stoss(Vector2(signf(k.ort.x - w.kpos.x) * 0.6, 0.5), 0.45)
	for i in 10:
		w._splat(k.ort + w.trick.by, c, 3.6, 0.6)
	w.kettle.freu(0.9)

## Lebende Gegner im Umkreis werden vom Fleck geschleudert und federn zurück. Bosse und Kolosse kaum.
func druckwelle(p: Vector3, r: float, kraft: float) -> void:
	for s: World.Show in w.shows.values():
		if not s.freund and not s.boss:
			var weg := s.feet - p
			var d := weg.length()
			if d < r:
				_stoss(s, weg, kraft * (1.0 - 0.6 * d / r))

func _stoss(s: World.Show, weg: Vector3, kraft: float) -> void:
	var z := s.z
	if z.art != "" or kraft <= 0.0:
		return
	var v := Vector2(weg.x, weg.z)
	v = v.normalized() if v.length_squared() > 0.01 else Vector2(z.seite, 0)
	z.ov = (z.ov + v * kraft * (0.25 if s.wide > 3.0 else 1.0)).limit_length(26.0)
	z.wach = true

## Rückstoß eines sichtbaren Treffers. Gibt zurück, welcher Teil des Aufbaus es war.
func treffer(s: World.Show, zuckt: bool) -> int:
	var g: int = opfer_grund.get(s.id, KEINER)
	opfer_grund.erase(s.id)
	if g >= 0 and zuckt and not s.boss:
		var k := w.trick.knall
		var von := World.v3(k) if k != Vector2.INF and w.t - w.trick.knall_t < 0.3 else w.kpos
		_stoss(s, s.feet - von, 11.0)
	return g

# ---------------------------------------------------------------- Treffer auf den Kessel

## Sammelt, was in einem Augenblick zusammenkommt. Sonst flackert er im Gedränge nur noch.
func topf(ev: Dictionary) -> void:
	topf_dmg += ev.dmg
	if topf_dmg <= ev.dmg or Sim.is_boss(ev.kind):
		topf_wer = ev.kind

func _topf_hieb() -> void:
	var teil := topf_dmg / maxf(1.0, w.sim.max_hp)
	var boss := Sim.is_boss(topf_wer)
	topf_dmg = 0.0
	if teil < 0.0015 or w.kettle.aus:
		return
	topf_zeit = TOPF_TAKT if teil < 0.02 else 0.5
	var g := w.shown_scale
	var von := _angreifer()
	var links := von.x < 0.0
	var seite := -1.0 if links else 1.0
	var at := w.kpos + w.trick.bx * seite * 2.25 * g + w.trick.by * clampf(2.6 + von.y * 0.3, 1.4, 3.8) * g
	var wucht := clampf(sqrt(teil / 0.05), 0.15, 1.0) if not boss else clampf(sqrt(teil / 0.05), 0.75, 1.0)
	if wucht < topf_latte and not (boss and topf_latte < 1.0):
		wucht = minf(wucht, 0.4)
	else:
		topf_latte = wucht + 0.35
	w.kettle.hieb(-seite, wucht)
	var rand := w.kpos + w.trick.by * 4.2 * g
	for i in 2 + int(9.0 * wucht): # Suppe schwappt auf der anderen Seite über
		var ziel := rand - w.trick.bx * seite * randf_range(1.5, 3.0 + 3.5 * wucht) * g + Vector3(0, 0, randf_range(-0.8, 1.8))
		ziel.y = 0.1
		w._drop(rand - w.trick.bx * seite * g, ziel, w.brew, randf_range(0.5, 0.85) * (0.8 + 0.5 * wucht), randf_range(0.8, 1.2), 1.0 + 2.0 * wucht)
	if wucht < 0.45:
		w.trick.marke(Trick.STERN, at, 1.7 + 2.4 * wucht, Trick.CREME, 0.26)
		return
	w.trick.marke(Trick.EINSCHLAG, at, 4.0 + 5.5 * wucht, ROT, 0.34)
	w.trick.marke(Trick.STERN, at, 2.6 + 2.0 * wucht, Trick.CREME, 0.3)
	w.trick.klecks(w.kpos - w.trick.bx * seite * 3.0 * g, 3.0 + 2.5 * wucht, w.brew, 1.8)
	w.trick.stoss(Vector2(-seite, 0.15), 0.35 + 0.4 * wucht)
	if wucht > 0.8:
		w.trick.halt(w.kpos, 0.1, 9.0)
		w.trick.staub(w.kpos, 1.8, 4)

const ROT := Color("ff4a2e")

## Aus welcher Richtung im Bild kam der Schlag? Der nächste Gegner dieser Art zählt, bei Werfern der Wurf.
func _angreifer() -> Vector2:
	var best := INF
	var weg := Vector2(1.0 if randf() < 0.5 else -1.0, 0.0)
	for e in w.sim.enemies:
		if e.kind == topf_wer and not e.gone:
			var d := e.pos.distance_squared_to(w.sim.kp)
			if d < best:
				best = d
				weg = e.pos - w.sim.kp
	return Vector2(weg.x, -weg.y)

# ---------------------------------------------------------------- Je Bild

func laufen(delta: float, moving: bool) -> void:
	if opfer_grund.size() > 400: # wessen Treffer nie zu sehen war
		opfer_grund.clear()
	topf_zeit -= delta
	topf_latte = maxf(0.45, topf_latte - 0.32 * delta)
	if topf_dmg > 0.0 and topf_zeit <= 0.0:
		_topf_hieb()
	if moving:
		ruhe -= delta
		latte = maxf(BODEN, latte * exp(-0.03 * delta))
	for i in range(ketten.size() - 1, -1, -1):
		var k := ketten[i]
		k.offen -= delta
		if k.schild != null:
			var ziel := _gross(k)
			if k.offen < -0.35: # zieht sich weg, halb durchsichtig wäre er nur Matsch
				ziel = 0.01
			k.gross = lerpf(k.gross, ziel, 1.0 - exp(-14.0 * delta))
			k.hoch += delta * 0.7
			_haengen(k)
		if k.offen < (-0.6 if k.schild != null else 0.0):
			_frei(k)
			ketten.remove_at(i)
	if licht > 0.0:
		licht = maxf(0.0, licht - delta / 0.9)
		var full := Vector2(w.get_viewport().get_visible_rect().size)
		w.film.scheinwerfer(w.cam.unproject_position(licht_ort + w.trick.by) / full, w.cam.unproject_position(w.kpos + w.trick.by * 3.0 * w.shown_scale) / full, licht_r / w.abstand(), 0.13 / w.abstand(), smoothstep(0.0, 0.45, licht) * smoothstep(1.0, 0.93, licht) if not Film.ruhig else 0.0)
