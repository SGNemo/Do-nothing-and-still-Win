class_name Wuerze
extends Node3D
## Macht den Aufbau im Kampf sichtbar: je Geschmack eine eigene Effektsprache in drei Stufen, dazu Gewürze und Meisterkarten.
## Reine Darstellung. Liest aus Sim und den Ereignissen, ändert dort nichts und benutzt auch nicht dessen Zufall.
##
## Was dauert (Feuer, Pfützen, Ringe), liegt auf dem Boden oder HINTER den Figuren und verdeckt sie nie.
## Nur was kurz aufblitzt, liegt vorn. Treffer teilen sich das Budget der Treffersterne (Trick.frei), es kommt also nichts obendrauf.
## Bilder: tools/werkstatt/geschmack.py, gleiche Reihenfolge wie hier.

enum { FLAMME, TEUFEL, ZISCH, HOPSER, PLATZ, KONFETTI, KNALLRING, TAUMEL, RUSS, GEIST, KRALLE, HAND, SEELENRING, PFUETZE, HONIG, PLATSCH, FAEDEN, BLASEN, KLUMPEN,
	DECKEL, WACHE, WUCHT, KRUSTE, KRUEMEL, RETTICH, SPRITZER, DOPPEL, BOGEN, SAUSE, SCHOTE, PFEFFER, BRAUSE, MEHL, KNOCHEN, DAMPF, KANDIS, LICHT, GARGLUT, DINGE, FORMEN }
enum { BODEN, HINTEN, VORN }
const PLATZ_JE := [150, 230, 90]
## So sieht ein Treffer aus, und das steigt auch aus dem Kessel. Reihenfolge wie Geschmack.
const TREFFER := [ZISCH, PLATZ, GEIST, PLATSCH, WUCHT, SPRITZER]
## Bild in der Zeile DINGE je Meisterkarte (Hauptrolle, Buffet, Geisterstunde, Pulverfass, Garen, Dickschädel, Fastenkur, Verstärker)
const DING := [6, 0, 1, 2, 7, 5, 3, 4]
const VIELE := 26 # brennen oder kleben mehr, werden ihre Zeichen kleiner

class Zeichen:
	var form: int
	var lage: int
	var pos: Vector3
	var vel: Vector3
	var size: float
	var flach := 1.0
	var t := 0.0 # unter 0: kommt erst noch
	var dur: float
	var dreh := 0.0
	var spiegel := 0.0
	var zu := Vector3.INF # springt dorthin
	var schleife := false
	var bogen := 2.2 # so hoch fliegt es dorthin
	var steif := false # neigt sich im Sprung nicht in Flugrichtung

var w: World
var datei := "geschmack" # Bildtafel, siehe auch gespann.gd
var formen: int = FORMEN
var lagen: Array[MultiMesh] = []
var voll: Array[int] = [0, 0, 0]
var zeichen: Array[Zeichen] = []
var t := 0.0
var knall_frei := 4.0 # so viele Knalle dürfen gerade noch eigene Zeichen haben
var kleb_frei := 4.0 # dasselbe für Sprünge
var knallt := false # der letzte Knall hat eigene Zeichen, die übliche Wolke bleibt dann klein
var duft := 0.0 # bis zum nächsten Dampf aus dem Kessel
var duft_g := 0
var stark := 1.0 # Geschmacksverstärker
var stufe: Array[int] = [0, 0, 0, 0, 0, 0]
var schmeckt: Array = [] # je Art die Geschmäcker als Bits
var brand := {} # id -> true, wer im letzten Bild brannte
var heil := {} # wer noch unverletzt war, nur mit Kandis
var leben := {} # id der Truppe -> Leben im letzten Bild
var tote := {} # Truppen, die im letzten Bild noch standen
var aufer := {} # id -> true, wer auf deiner Seite aufgestanden ist
var viel_feuer := 0
var viel_kleb := 0
var letzter := -1 # der Treffer davor, für den Saftbogen
var letzte_src := -1
var gezaehlt := 0
var doppelt := false
var wach_t := 0.0 # die Deckelwache zuckt nach einem Treffer

func _init(world: World) -> void:
	w = world

func bereit() -> void:
	var tafel: Texture2D = load("res://stil/effekte/%s.png" % datei)
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/wuerze.gdshader")
		m.set_shader_parameter("tafel", tafel)
		m.set_shader_parameter("formen", float(formen))
		m.render_priority = [World.P_RING, World.P_SCENE + 1, World.P_DROP][i]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = PLATZ_JE[i]
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 40, 10000))
		add_child(mi)
		lagen.append(mm)

func start() -> void:
	zeichen.clear()
	for d: Dictionary in [brand, heil, leben, tote, aufer]:
		d.clear()
	schmeckt.clear()
	for k in Sim.ALL_KINDS:
		var bits := 0
		for g in Geschmack.ANZAHL:
			bits |= 1 << g if Karten.schmeckt(k, g) else 0
		schmeckt.append(bits)
	letzter = -1
	gezaehlt = 0
	for i in 3: # einmal winzig zeigen, damit der Shader nicht erst im Kampf übersetzt wird
		zeig(ZISCH, i, World.v3(w.sim.kp, 0.1), 0.02, 0.2)

## Neues Zeichen. wart: Sekunden, bis es erscheint
func zeig(form: int, lage: int, pos: Vector3, size: float, dur: float, vel := Vector3.ZERO, dreh := 0.0, wart := 0.0) -> Zeichen:
	if zeichen.size() > 110:
		return null
	var z := Zeichen.new()
	z.form = form
	z.lage = lage
	z.pos = pos
	z.size = size * stark
	z.flach = 0.62 if lage == BODEN else 1.0
	z.dur = dur
	z.vel = vel
	z.dreh = dreh
	z.t = -wart
	z.spiegel = float(randi() % 2)
	zeichen.append(z)
	return z

## Etwas springt im Bogen von hier nach da
func _sprung(form: int, von: Vector3, nach: Vector3, size: float, dur: float) -> void:
	var z := zeig(form, VORN, von, size, dur)
	if z != null:
		z.zu = nach
		z.schleife = true
		z.spiegel = 0.0

func _setz(lage: int, form: int, bild: int, pos: Vector3, sx: float, sy: float, dreh := 0.0, spiegel := 0.0, deckt := 1.0) -> void:
	var i := voll[lage]
	var mm := lagen[lage]
	if i >= mm.instance_count:
		return
	mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sx, sy, 1.0)), pos))
	mm.set_instance_color(i, Color(1, 1, 1, deckt))
	mm.set_instance_custom_data(i, Color(form, bild, spiegel, dreh))
	voll[lage] = i + 1

# ---------------------------------------------------------------- Ereignisse

func ereignis(ev: Dictionary) -> void:
	var s := w.sim
	match ev.e:
		"hurt":
			_folge(ev)
		"die":
			letzter = -1
			_gefallen(ev)
		"raise":
			if stufe[Geschmack.SPUKIG] > 0 or s.meister == Karten.GEISTERSTUNDE:
				zeig(HAND, VORN, World.v3(ev.pos, 0.9), 2.3 + (0.7 if s.meister == Karten.GEISTERSTUNDE else 0.0), 0.75)
			if s.gewuerze[Karten.KNOCHENMEHL]:
				zeig(KNOCHEN, VORN, World.v3(ev.pos, 1.4), 2.5, 0.7)
		"swing":
			if stufe[Geschmack.SPUKIG] >= 2 and aufer.has(ev.id) and w.shows.has(ev.id) and _darf():
				var f: World.Show = w.shows[ev.id]
				var z := zeig(KRALLE, VORN, f.feet + w.trick.bx * (-1.1 if f.left else 1.1) + w.trick.by * 1.2, 1.9 if not s.gewuerze[Karten.MUSKAT] else 2.8, 0.3)
				if z != null:
					z.spiegel = 1.0 if f.left else 0.0
		"blast":
			_knall(ev)
		"throw":
			if stufe[Geschmack.HERZHAFT] > 0 and ev.to.distance_to(s.kp) > 1.6: # ein Herzhafter hält den Deckel hin
				zeig(DECKEL, VORN, World.v3(ev.to, 1.5), 2.3 + 0.3 * stufe[Geschmack.HERZHAFT], 0.5, Vector3.ZERO, 0.0, 0.42)
		"kettle":
			wach_t = 0.35
		"combo": # der Geschmack schießt als Fontäne aus dem Kessel
			var n: int = 3 + 2 * ev.stufe
			for i in n:
				var a := PI * (i + 0.5) / n
				zeig(TREFFER[ev.g], VORN, _rand(0.0), 1.7 + 0.35 * ev.stufe, 0.75, Vector3(cos(a) * 9.0, 4.0 + 7.0 * sin(a), 0), 0.0, 0.04 * i)

func _darf() -> bool:
	if w.trick.frei < 1.0:
		return false
	w.trick.frei -= 1.0
	return true

## Stufe 3 von Spritzig: Die Regeln melden erst den Nachbarn, dann den, von dem es übersprang.
func _folge(ev: Dictionary) -> void:
	if stufe[Geschmack.SPRITZIG] < 1 or not w.sim.zunge[ev.src] & 1 << Geschmack.SPRITZIG:
		letzter = -1
		return
	var n := w.sim.treffer / Sim.SPRITZ_JEDER
	doppelt = doppelt or n != gezaehlt
	gezaehlt = n
	if stufe[Geschmack.SPRITZIG] < 3:
		return
	if letzter < 0 or letzte_src != ev.src:
		letzter = ev.id
		letzte_src = ev.src
		return
	var a: World.Show = w.shows.get(ev.id)
	var b: World.Show = w.shows.get(letzter)
	letzter = -1
	if a == null or b == null or a == b or kleb_frei < 1.0:
		return
	var weg := b.feet - a.feet
	if weg.length() > 3.4:
		return
	kleb_frei -= 1.0
	var im := Vector2(weg.dot(w.trick.bx), weg.dot(w.trick.by))
	var z := zeig(BOGEN, VORN, (a.feet + b.feet) * 0.5 + w.trick.by * 1.3, maxf(2.6, im.length() * 1.35), 0.32, Vector3.ZERO, im.angle() if im.x >= 0.0 else im.angle() - PI)
	if z != null:
		z.spiegel = 0.0 if im.x >= 0.0 else 1.0

func _gefallen(ev: Dictionary) -> void:
	var s := w.sim
	var sh: World.Show = w.shows.get(ev.id)
	if sh == null or Sim.is_boss(ev.kind):
		return
	if stufe[Geschmack.SCHARF] >= 2 and brand.has(ev.id): # das Feuer hüpft weiter
		var n := 0
		for e in s.enemies:
			if n < 2 and kleb_frei >= 1.0 and not e.gone and e.burn_t > 0.0 and w.shows.has(e.id) and e.pos.distance_squared_to(ev.pos) < 14.0:
				_sprung(HOPSER, sh.feet + w.trick.by, w.shows[e.id].feet + w.trick.by, 2.3, 0.34)
				kleb_frei -= 1.0
				n += 1
	if stufe[Geschmack.SPUKIG] > 0 and sh.z.src >= 0 and s.zunge[sh.z.src] & 1 << Geschmack.SPUKIG and _darf():
		zeig(GEIST, VORN, sh.feet + w.trick.by * 1.6, 1.8 + 0.3 * stufe[Geschmack.SPUKIG], 0.6, Vector3(0, 3.0, 0))

func _knall(ev: Dictionary) -> void:
	var s := w.sim
	var g := stufe[Geschmack.KNALLIG]
	var at := World.v3(ev.pos, 0.8)
	if s.gewuerze[Karten.BACKPULVER]: # eine knallige Truppe ist gefallen
		for id: int in tote:
			if tote[id].distance_squared_to(ev.pos) < 1.0:
				zeig(MEHL, VORN, at, ev.r * 1.5, 0.6)
				tote.erase(id)
				break
	knallt = knall_frei >= 1.0 and (g > 0 or s.meister == Karten.PULVERFASS)
	if knall_frei < 1.0:
		return
	knall_frei -= 1.0
	if s.meister == Karten.PULVERFASS:
		zeig(RUSS, HINTEN, at, ev.r * 2.5, 0.55)
	if s.gewuerze[Karten.BRAUSE]:
		zeig(BRAUSE, BODEN, World.v3(ev.pos, 0.1), ev.r * 2.5, 0.6)
	if g >= 1:
		zeig(PLATZ, VORN, at, minf(6.5, ev.r * 1.9), 0.34)
	if g >= 2:
		zeig(KNALLRING, BODEN, World.v3(ev.pos, 0.1), ev.r * 2.3, 0.42)
	if g >= 3 and zeichen.filter(func(z: Zeichen) -> bool: return z.form == KONFETTI).size() < 2: # eine Kette soll kein Haufen werden
		zeig(KONFETTI, VORN, at + w.trick.by * 0.9, minf(5.5, ev.r * 2.0), 0.7)

## Ein Gegner wurde getroffen: Zeichnet den Geschmack der Waffe statt des üblichen Sterns. false: Sie schmeckt nach nichts.
func treffer(sh: World.Show, src: int) -> bool:
	var id := sh.id
	var s := w.sim
	if src < 0 or src >= s.zunge.size():
		return false
	var at := sh.feet + w.trick.bx * randf_range(-0.4, 0.4) + w.trick.by * randf_range(0.9, 1.6)
	var alle: int = s.schmeckt_src[src]
	if s.gewuerze[Karten.KANDIS] and heil.has(id) and alle & 1 << Geschmack.SPRITZIG and _darf():
		heil.erase(id)
		zeig(KANDIS, VORN, at, 2.6, 0.42)
		return true
	if s.gewuerze[Karten.CHILI] and brand.has(id) and alle & 1 << Geschmack.SCHARF and randf() < 0.6 and _darf():
		zeig(SCHOTE, VORN, at, 2.3, 0.4)
		return true
	var bits: int = s.zunge[src]
	if bits == 0:
		return false
	if not _darf():
		return true
	var wahl := -1
	for g in Geschmack.ANZAHL: # der stärkste Geschmack kommt am häufigsten
		if bits & 1 << g and (wahl < 0 or randf() * (stufe[g] + stufe[wahl]) < stufe[g]):
			wahl = g
	var form: int = TREFFER[wahl]
	var size := 1.55 + 0.3 * stufe[wahl]
	if wahl == Geschmack.SPRITZIG and doppelt:
		doppelt = false
		form = DOPPEL
		size += 0.8
	zeig(form, VORN, at, size, 0.3 if form != GEIST else 0.5, Vector3.ZERO if form != GEIST else Vector3(0, 2.0, 0))
	return true

# ---------------------------------------------------------------- Was dauert

## Stelle über dem Topf, x von -1 bis 1
func _rand(x: float) -> Vector3:
	return w.kpos + w.trick.bx * x * 1.3 * w.shown_scale + Vector3(0, (4.3 + w.kettle.wesen.hoch) * w.shown_scale, 0)

func laufen(delta: float, moving: bool) -> void:
	var s := w.sim
	t += delta
	voll.fill(0)
	knall_frei = minf(4.0, knall_frei + delta * 5.0)
	kleb_frei = minf(4.0, kleb_frei + delta * 7.0)
	wach_t = maxf(0.0, wach_t - delta)
	stark = 1.2 if s.meister == Karten.VERSTAERKER else 1.0
	for g in Geschmack.ANZAHL:
		stufe[g] = s.combo(g)
	_gegner()
	_truppen(moving)
	_kessel(delta, moving)
	_einmalige(delta)
	for i in 3:
		lagen[i].visible_instance_count = voll[i]

func _bild(id: int, tempo := 11.0) -> int:
	return int(t * tempo + id * 3) % 8

func _gegner() -> void:
	var s := w.sim
	var klein := w.trick.klein
	var pfeffer := s.gewuerze[Karten.PFEFFER]
	var garen := s.meister == Karten.GAREN
	var honig := s.gewuerze[Karten.HONIG]
	var mehlig := s.gewuerze[Karten.STAERKE]
	var kandis := s.gewuerze[Karten.KANDIS]
	var schleim := stufe[Geschmack.SCHLEIMIG]
	var g_feuer: float = [0.78, 0.9, 1.0, 1.15][stufe[Geschmack.SCHARF]] * (1.18 if pfeffer else 1.0) * (1.15 if garen else 1.0) * stark * clampf(float(VIELE) / maxf(1.0, viel_feuer), 0.7, 1.0)
	var g_kleb: float = [0.8, 0.9, 1.05, 1.15][schleim] * stark * clampf(float(VIELE) / maxf(1.0, viel_kleb), 0.7, 1.0)
	viel_feuer = 0
	viel_kleb = 0
	brand.clear()
	heil.clear()
	for e in s.enemies:
		if kandis and e.hp >= e.max_hp:
			heil[e.id] = true
		var brennt := e.burn_t > 0.0
		var klebt := e.slow_t > 0.0
		var giftig := e.poison_t > 0.0
		if not (brennt or klebt or giftig or e.stun > 0.0) or e.emerge > 0.0:
			continue
		var sh: World.Show = w.shows.get(e.id)
		if sh == null or not sh.f.visible or not e.lit:
			continue
		var hoch := sh.mitte / 0.42 * 0.84 * sh.size # Höhe der Figur
		var fuss := sh.f.position if sh.boss else sh.feet
		if brennt:
			brand[e.id] = true
			viel_feuer += 1
			var q := minf(5.6, hoch * 2.1 * g_feuer) # an Riesen wird es nicht größer, sonst deckt es alles zu
			var p := fuss + w.trick.by * q * 0.38
			var spitz := 1.0 + 0.08 * sin(t * 9.0 + e.id)
			_setz(HINTEN, TEUFEL if stufe[Geschmack.SCHARF] == 3 else FLAMME, _bild(e.id), p, q, q * spitz, 0.0, float(e.id % 2))
			if pfeffer and not klein:
				_setz(HINTEN, PFEFFER, _bild(e.id, 8.0), p, q * 1.15, q * 1.15)
		if klebt and (schleim > 0 or honig):
			viel_kleb += 1
			var q := clampf(sh.wide * sh.size * 1.5 * g_kleb, 1.8, 5.6)
			_setz(BODEN, HONIG if honig else PFUETZE, _bild(e.id, 5.0), fuss, q, q * 0.55, 0.0, float(e.id % 2))
			if schleim >= 2 and not klein:
				_setz(HINTEN, FAEDEN, _bild(e.id, 6.0), fuss + w.trick.by * q * 0.3, q * 1.05, q * 0.95, 0.0, float(e.id % 2))
			if schleim >= 3:
				_setz(HINTEN, BLASEN, _bild(e.id, 8.0), fuss + w.trick.by * hoch * 0.65, hoch * 1.35, hoch * 1.35, 0.0, float(e.id % 2))
		elif giftig and garen:
			_setz(HINTEN, BLASEN, _bild(e.id, 8.0), fuss + w.trick.by * hoch * 0.65, hoch * 1.35, hoch * 1.35)
		if mehlig and (klebt or giftig):
			var q := clampf(sh.wide * sh.size * 1.7, 2.2, 7.0)
			_setz(BODEN, KLUMPEN, _bild(e.id, 4.0), fuss, q, q * 0.55)
		if e.stun > 0.0 and stufe[Geschmack.KNALLIG] >= 2:
			_setz(VORN, TAUMEL, _bild(e.id, 14.0), fuss + w.trick.by * (hoch + 0.1), 1.9, 1.9)

func _truppen(moving: bool) -> void:
	var s := w.sim
	var klein := w.trick.klein
	var herz := stufe[Geschmack.HERZHAFT]
	var spritz := stufe[Geschmack.SPRITZIG]
	var rettich := s.gewuerze[Karten.MEERRETTICH]
	var panade := s.gewuerze[Karten.PANIERMEHL]
	var kaffee := s.gewuerze[Karten.ESPRESSO]
	var pulver := s.gewuerze[Karten.BACKPULVER]
	for u in s.troops:
		var bits: int = schmeckt[u.kind] if u.kind < schmeckt.size() else 0
		if u.dead > 0.0 or u.gone or u.emerge > 0.0 or u.air > 0.0:
			leben.erase(u.id)
			continue
		var sh: World.Show = w.shows.get(u.id)
		if sh == null or not sh.f.visible:
			continue
		var breit := clampf(sh.wide * sh.size, 1.2, 3.6)
		if pulver and bits & 1 << Geschmack.KNALLIG:
			tote[u.id] = u.pos
		if u.kind == s.star and s.meister == Karten.HAUPTROLLE:
			_setz(BODEN, LICHT, _bild(0, 6.0), sh.feet, breit * 2.1, breit * 1.2)
		if bits & 1 << Geschmack.HERZHAFT:
			if herz >= 2:
				_setz(BODEN, KRUSTE, 0, sh.feet, breit * 1.5 * stark, breit * 0.84 * stark)
			if panade and not klein:
				_setz(HINTEN, KRUEMEL, _bild(u.id, 9.0), sh.feet + w.trick.by * sh.mitte * 2.2, breit * 1.25, breit * 1.25, 0.0, float(u.id % 2))
			if rettich and leben.get(u.id, 0.0) > u.hp + 0.01 and _darf():
				zeig(RETTICH, VORN, sh.feet + w.trick.by * sh.mitte * 2.0, 2.7, 0.35)
			leben[u.id] = u.hp
		if bits & 1 << Geschmack.SPRITZIG:
			if spritz >= 2 and s.rausch > 0.08 and moving and u.pos.distance_squared_to(u.prev) > 0.004:
				var q := breit * (0.95 + 0.9 * s.rausch) * stark
				_setz(HINTEN, SAUSE, _bild(u.id, 14.0), sh.f.position + w.trick.bx * (0.55 if sh.left else -0.55) * breit + w.trick.by * sh.mitte * 1.8, q, q, 0.0, 1.0 if sh.left else 0.0)
			if kaffee and not klein:
				_setz(HINTEN, DAMPF, _bild(u.id, 9.0), sh.f.position + w.trick.by * (sh.mitte * 3.2 * sh.size + 0.2), 1.6, 1.6)
	aufer.clear()
	for u in s.minions:
		if u.kind == Sim.DIENER:
			aufer[u.id] = true
			var sh: World.Show = w.shows.get(u.id)
			if sh == null or u.emerge > 0.0:
				continue
			if stufe[Geschmack.SPUKIG] >= 2: # seine Seele schaut ihm über die Schulter
				_setz(HINTEN, GEIST, [1, 2, 3, 4, 4, 3, 2, 1][_bild(u.id, 7.0)], sh.f.position + w.trick.by * (sh.mitte * 2.7 * sh.size) + w.trick.bx * (0.5 if sh.left else -0.5), 2.0 * stark, 2.0 * stark, 0.0, 1.0 if sh.left else 0.0)
			if stufe[Geschmack.SPUKIG] == 3:
				_setz(BODEN, SEELENRING, _bild(u.id, 9.0), sh.feet, clampf(sh.wide * 1.7, 3.0, 6.0) * stark, clampf(sh.wide * 0.95, 1.7, 3.4) * stark)
	if tote.size() > 60:
		tote.clear()

## Rund um den Kessel: Dampf in den Geschmäckern, Deckelwache und die Sache zur Meisterkarte.
func _kessel(delta: float, moving: bool) -> void:
	var s := w.sim
	var gr := w.shown_scale
	var klein := w.trick.klein
	duft -= delta
	if duft <= 0.0 and moving and not klein and not s.lid_on():
		var summe := 0
		for i in Geschmack.ANZAHL:
			summe += stufe[i]
		duft = 0.4
		for i in Geschmack.ANZAHL:
			duft_g = (duft_g + 1) % Geschmack.ANZAHL
			if stufe[duft_g] > 0:
				duft = maxf(0.35, 1.5 / summe)
				var z := zeig(TREFFER[duft_g], VORN, _rand(randf_range(-0.7, 0.7)), 0.7 + 0.3 * stufe[duft_g], 0.7, Vector3(0, 3.6, 0))
				if z != null and duft_g == Geschmack.SCHARF:
					z.form = HOPSER
					z.dreh = PI * 0.5
				break
	if stufe[Geschmack.HERZHAFT] == 3 and s._brave(s.kp) != null: # schützt nur, solange ein Herzhafter steht
		for i in 3:
			var a := t * 1.3 + TAU * i / 3.0
			var p := w.kpos + w.trick.bx * cos(a) * 3.7 * gr + w.trick.by * (1.9 + sin(a) * 0.9 + 0.15 * sin(t * 5.0 + i)) * gr
			var q := 2.0 * stark * (1.0 + 0.5 * wach_t)
			_setz(HINTEN if sin(a) > 0.0 else VORN, WACHE, _bild(i, 7.0), p, q, q, 0.25 * sin(t * 30.0) * wach_t * 3.0)
	if s.meister < 0:
		return
	if s.meister == Karten.GAREN:
		_setz(BODEN, GARGLUT, _bild(0, 10.0), w.kpos, 6.6 * gr, 3.9 * gr)
	var ding: int = DING[s.meister]
	var hup := absf(sin(w.kettle.beat * PI)) if moving else 0.0
	if s.meister == Karten.VERSTAERKER: # streut über dem Topf
		var k := fposmod(t * 0.35, 1.0)
		var kipp := smoothstep(0.55, 0.65, k) * (1.0 - smoothstep(0.92, 1.0, k))
		_setz(VORN, DINGE, ding, _rand(1.15) + Vector3(0, 1.2 + 0.2 * sin(t * 3.0) + 0.15 * sin(t * 40.0) * kipp, 0), 1.9, 1.9, 2.2 * kipp)
		return
	var n: int = {Karten.BUFFET: 3, Karten.PULVERFASS: 2}.get(s.meister, 1)
	var q := 1.9 if s.meister != Karten.FASTENKUR else minf(2.9, 1.5 + 0.12 * s.kept) # der Tellerstapel wächst mit jedem Auslassen
	var hin := -Vector2.from_angle(s.heading + 0.75) # hinterher, auf der anderen Seite als der Beschwörer
	for i in n:
		var p := w.kpos + World.v3(hin) * (3.6 + 1.7 * i + 0.8 * gr)
		w._shadow(p, q * 0.8)
		_setz(HINTEN, DINGE, ding, p + w.trick.by * (q * 0.42 + 0.45 * (hup if i % 2 == 0 else 1.0 - hup)), q * (1.06 - 0.12 * hup), q * (0.94 + 0.12 * hup), 0.1 * sin(w.kettle.beat * PI + i))

func _einmalige(delta: float) -> void:
	for i in range(zeichen.size() - 1, -1, -1):
		var z := zeichen[i]
		z.t += delta
		if z.t >= z.dur:
			zeichen.remove_at(i)
	for z in zeichen:
		if z.t < 0.0:
			continue
		var k := z.t / z.dur
		z.pos += z.vel * delta * (1.0 - k)
		var p := z.pos
		var dreh := z.dreh
		if z.zu != Vector3.INF:
			p = z.pos.lerp(z.zu, k) + w.trick.by * sin(k * PI) * z.bogen
			var v := (z.zu - z.pos) + w.trick.by * cos(k * PI) * PI * z.bogen
			if not z.steif:
				dreh = Vector2(v.dot(w.trick.bx), v.dot(w.trick.by)).angle()
		_setz(z.lage, z.form, int(t * 14.0) % 8 if z.schleife else mini(7, int(k * 8.0)), p, z.size, z.size * z.flach, dreh, z.spiegel)
