class_name Trick
extends Node3D
## Inszenierung wie im alten Trickfilm: ausholen, dehnen, stauchen, Todes-Gags, Mischungen, Bosse, Finale.
## Reine Darstellung. Liest aus Sim und den Ereignissen, ändert dort nichts und benutzt auch nicht dessen Zufall.
##
## Neue Figur: läuft von allein mit. Wer mehr will, trägt sie in STIL ein, neue Schadensquellen in ZUCKEN und Reaktion.VON.

## Angriff je Bilddatei. Ohne Eintrag gilt "hieb".
## hieb: ausholen und nach vorn werfen. stampf: hochspringen und platschen. spuck: aufblasen und zurückprallen.
## sturz: von oben herabstoßen. biss: strecken und zuschnappen. knall: nichts, der Knall ist der Witz.
const STIL := {
	"golem": "stampf", "mix-knochenkoloss": "stampf", "gegner-koloss": "stampf", "auferstanden-koloss": "stampf", "diener-3-brocken": "stampf",
	"kraehen": "sturz", "mix-geisterritter": "sturz",
	"irrlicht": "spuck", "diener-2-spucker": "spuck", "gegner-tintenfass": "spuck", "auferstanden-tintenfass": "spuck", "mix-drache": "spuck",
	"gegner-western-revolver": "spuck", "gegner-western-reiter": "spuck", "gegner-western-gold": "spuck", "gegner-western-pulverfass": "knall", "auferstanden-western-pulverfass": "stampf",
	"boss-western-duellant": "spuck", "gegner-krimi-ganove": "spuck", "auferstanden-krimi-ganove": "spuck", "gegner-krimi-motte": "biss", "auferstanden-krimi-motte": "biss", "boss-western-abkuppler": "hieb",
	"trommelhase": "stampf", "suppenhuhn": "stampf", "krake": "spuck", "mix-poltergeist": "stampf", "mix-geisterschiff": "spuck",
	"diener-1-winzling": "biss", "boss-feinschmecker": "biss",
	"diener-4-kracher": "knall", "boss-deckel-sitz": "stampf",
}
## Kurzes Zucken eines Gegners, wenn reaktion.gd nichts Größeres spielt (Koloss, sehr viele zugleich). Ohne Eintrag: "stoss".
static var ZUCKEN := {
	Sim.SRC_GOLEM: "platt", Sim.SRC_GEIST: "schreck", Sim.SRC_IRRLICHT: "zappel", Sim.SRC_SCHLEIM: "huepf", Sim.SRC_FEUER: "huepf", Sim.SRC_FUND: "huepf",
	Sim.SRC_HASE: "huepf", Sim.SRC_HUHN: "huepf", Sim.SRC_KRAKE: "zappel",
}
## Auftritt und Ende der Bosse je Bilddatei. Ohne Eintrag: "fall" und "kreisel".
const BOSS_KOMMT := {"boss-umruehrer": "fall", "boss-deckel": "rollt", "boss-feinschmecker": "huepft", "boss-western-gegenzug": "", "boss-western-abkuppler": "", "boss-krimi-schattenmann": "", "boss-krimi-obermotte": "", "boss-krimi-kommissar": "", "boss-western-duellant": "fall"}
const BOSS_GEHT := {"boss-umruehrer": "kreisel", "boss-deckel": "scheppert", "boss-deckel-sitz": "scheppert", "boss-deckel-benommen": "scheppert", "boss-feinschmecker": "luftballon", "boss-western-abkuppler": "scheppert", "boss-krimi-schattenmann": "kreisel", "boss-krimi-obermotte": "luftballon", "boss-krimi-kommissar": "kreisel", "boss-western-duellant": "luftballon"}

const MAX_GAGS := 9 # so viele auffällige Tode zugleich, der Rest verpufft einfach
const MAX_GAGS_ALLTAG := 4 # ab so vielen verpufft, wen nicht der Aufbau des Spielers gefällt hat
const MAX_GAGS_KLEIN := 3 # im kleinen Fenster und bei Zeitraffer
const WITZ := 0.4 # so oft spielt ein Gegner seinen eigenen Abgang statt eines Gags der Waffe, die ihn trifft
const SCHNELL := 0.3 # kürzere Schläge (über 200 je Minute): gewippt wird nur auf jeden zweiten
const NAHKAMPF := [Sim.SRC_KESSEL, Sim.SRC_SKELETT, Sim.SRC_KRAEHEN, Sim.SRC_GEIST, Sim.SRC_MOPS, Sim.SRC_HASE, Sim.SRC_KRAKE]
const BOSS_ENDE := 2.7 # so lange dauert ein Bosstod, erst danach kommt die Frage
const TAUMEL := 1.6 # davon taumelt er, danach geht er auf seine Art
const BRAU := 1.15 # so lange brodelt eine Mischung im Kessel
const CREME := Color("fff6d8")
const STAUB := Color("e6dcc4")
const FAHL := Color("e9e5df")
enum { STERN, WOLKE, STRICHE, KLECKS, GLANZ, SCHEIN, PRUEGEL, SPRITZ, KRINGEL, RING, EINSCHLAG, PUFF } # Zeilen in stil/effekte/zeichen.png

class Zug: # Haltung einer Figur, alles federt in die Ruhelage zurück
	var stil := ""
	var q := 1.0 # Höhe: unter 1 gestaucht, über 1 gestreckt
	var qv := 0.0
	var tilt := 0.0 # Neigung, positiv gegen den Uhrzeigersinn
	var tv := 0.0
	var off := Vector2.ZERO # Versatz am Boden
	var ov := Vector2.ZERO
	var hop := 0.0 # Hüpfer
	var hv := 0.0
	var spin := 0.0 # Drehung um die Mitte
	var quer := 1.0 # Breite zusätzlich
	var seit := 9.0 # Spielsekunden seit dem letzten Schlag
	var holt := false # holt gerade aus
	var flog := false
	var held := false # neuer Anführer, landet mit Pauken und Trompeten
	var src := -1
	var tod := ""
	var maul := Vector3.ZERO # wer ihn frisst
	var seite := 1.0 # wohin es ihn schleudert
	var art := "" # Auftritt eines Bosses oder einer Mischung
	var at := 0.0
	var stufe := 0
	var wach := true
	# Takt: Die Regeln entscheiden sofort, gezeigt wird es zum nächsten Schlag
	var schlag_in := -1.0 # Sekunden bis zum gezeigten Schlag, unter 0: keiner steht an
	var treff_in := -1.0 # dasselbe für einen Treffer
	var wart := 0.0 # für den Tod
	var vorab := 0.0 # hat zum Schlag schon zugehauen, der nächste aus den Regeln ist damit gezeigt
	var geht := 0.0 # weich zwischen Stehen (0) und Laufen (1)
	var eigen := 0.0 # kleine Abweichung je Figur, sonst wirkt es wie Exerzieren
	var nach := Vector3.ZERO # Rückstand aus dem Einfrieren, wird gleich aufgeholt
	var eis := false
	var fest := Vector3.ZERO
	var ang: Angriff.Stand # nur deine Truppen, siehe angriff.gd

class Akt: # eine Figur, die nur noch gespielt wird
	var s: World.Show
	var art: String
	var t := 0.0
	var wart := 0.0 # so lange erstarrt er noch, bis der Schlag kommt
	var dur := 0.6
	var von: Vector3
	var zu := Vector3.ZERO
	var stufe := 0
	var schein: Marke

class Marke:
	var form: int
	var pos: Vector3
	var vel: Vector3
	var size: float
	var flach := 1.0
	var c: Color
	var t := 0.0
	var dur: float
	var dreh: float
	var z: float

var w: World
var akte: Array[Akt] = []
var marken: Array[Marke] = []
var flecken: Array[Marke] = []
var oben: MultiMesh
var oben_mt: ShaderMaterial
var topf_stark := 0.75
var unten: MultiMesh
var bx := Vector3.RIGHT # Achsen des Bildes, die Kamera dreht sich nie
var by := Vector3.UP
var bz := Vector3.BACK
var plan: Array = [] # [Restzeit, Aufruf]
var klein := false # kleines Fenster: weniger Trubel
var gags := 0
var frei := 6.0 # so viele Treffersterne dürfen gerade noch kommen
var topf_ruhe := 0.0
var angriff: Angriff # Schläge deiner Truppen
var knall := Vector2.INF: # letzter Knall, schleudert von sich weg
	set(p):
		knall = p
		knall_t = w.t
var knall_t := 0.0
var wipp := 0.0 # Wippen im Stand: eine Eins je Ruhepunkt
var schritt := 0.0 # Laufen: eine Eins je Schritt
var raster := 0.24 # Sekunden zwischen zwei Punkten, auf denen zugeschlagen wird
var raster_ort := 0.0 # wie weit es zum nächsten ist, 0 bis 1
var jetzt := false # in diesem Bild ist so ein Punkt
var frei_tempo := false # Zeitraffer: nicht auf den Takt warten
var halt_t := 0.0 # so lange stehen alle im Umkreis noch still
var halt_ort := Vector3.ZERO
var halt_r := 0.0
var halt_ruhe := 0.0
var ruck := Vector2.ZERO # Kamera: Auslenkung und Schwung, federt zurück
var ruck_v := Vector2.ZERO
var stoss_ruhe := 0.0
var bild_ruhe := 0.0
var fahrt_ort := Vector3.ZERO
var fahrt_nah := 0.0
var fahrt_t := 0.0
var fahrt_dur := 0.0
var fahrt_ruhe := 0.0

func _init(world: World) -> void:
	w = world
	angriff = Angriff.new(self)

## Nach dem Ausrichten der Kamera
func bereit() -> void:
	bx = w.cam.global_basis.x
	by = w.cam.global_basis.y
	bz = bx.cross(by)
	oben = _mm(110, World.P_DROP)
	unten = _mm(64, World.P_FIELD)

func _mm(n: int, prio: int) -> MultiMesh:
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/trick.gdshader")
	mt.render_priority = prio
	if prio == World.P_DROP:
		oben_mt = mt
	mt.set_shader_parameter("tafel", preload("res://stil/effekte/zeichen.png"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 40, 10000))
	add_child(mi)
	return mm

func start() -> void:
	for a in akte:
		a.s.f.queue_free()
	akte.clear()
	angriff.leer()
	marken.clear()
	flecken.clear()
	plan.clear()
	halt_t = 0.0
	ruck = Vector2.ZERO
	ruck_v = Vector2.ZERO
	fahrt_dur = 0.0
	w.dolly.position = Vector3.ZERO
	knall = Vector2.INF
	w.kettle.sorting_offset = 1.0
	# einmal winzig zeigen, damit der Shader nicht erst im Kampf übersetzt wird
	marke(STERN, World.v3(w.sim.kp, 0.1), 0.02, CREME, 0.2)
	klecks(World.v3(w.sim.kp), 0.02, World.INK, 0.2)

func spaeter(sek: float, was: Callable) -> void:
	plan.append([sek, was])

## Einmal je Bild nach dem Kessel, dessen Uhr gibt den Takt vor. Sie geht auch ohne Musik weiter.
func takt() -> void:
	var b := w.kettle.beat
	var d := w.kettle.beat_time
	wipp = b if d > SCHNELL else b * 0.5
	schritt = b
	frei_tempo = w.pace > Sim.PACE * 1.5
	var fein := 2.0 if d > SCHNELL else 1.0
	raster = d / fein
	var ort := fposmod(b * fein, 1.0)
	jetzt = ort < raster_ort - 0.5
	raster_ort = ort

## Sekunden bis zum nächsten Punkt im Takt. spielraum: Ist der letzte erst so kurz her, gilt er noch.
func rest(spielraum := 0.2) -> float:
	return 0.0 if frei_tempo or raster_ort < spielraum else (1.0 - raster_ort) * raster

## Wie lange wartet ein Treffer aus dieser Quelle? Explosionen und Blitze sind sofort zu sehen, darauf wartet niemand.
func rest_treffer(src: int, spielraum := 0.35) -> float:
	return rest(spielraum) if src in NAHKAMPF else 0.0

## Ein Schlag aus den Regeln
func will_schlagen(s: World.Show) -> void:
	var z := s.z
	if s.tr == Sim.MOPS or s.tr >= 0 and not angriff.will(s): # so schnell schaut niemand
		return
	z.seit = 0.0
	if z.vorab > 0.0:
		z.vorab = 0.0
	elif z.schlag_in < 0.0:
		z.schlag_in = 0.0 if stil(s) == "spuck" else rest() # Geschosse fliegen schon

## Ein Treffer aus den Regeln
func will_treffen(s: World.Show, src: int) -> void:
	s.z.src = src
	if s.z.treff_in < 0.0:
		s.z.treff_in = rest_treffer(src)

## Welches Bild zeigt diese Figur gerade? Ihr tiefster Punkt liegt auf dem Schlag, jede zweite beginnt mit dem anderen Bein.
func bild(f: Statist, id: int, geht: bool, eigen := 0.0) -> void:
	var b := f.jetzt
	if b.tief < 0:
		b.tief = _tiefstes(f.sprite_frames, f.animation, b.viele)
	var phase := (schritt * (2.0 if frei_tempo and w.kettle.beat_time > SCHNELL else 1.0) if geht else wipp) + eigen
	f.speed_scale = 0.0
	f.frame = posmod(b.tief + int(fposmod((phase + id % 2) * 0.5, 1.0) * b.viele + 0.5), b.viele)

func _tiefstes(sf: SpriteFrames, anim: String, n: int) -> int:
	var best := 0
	var top := -1.0
	for i in n / 2: # zwei Schritte je Umlauf, der erste genügt
		var a := sf.get_frame_texture(anim, i) as AtlasTexture
		var b := sf.get_frame_texture(anim, i + n / 2) as AtlasTexture
		if a != null and b != null and a.margin.position.y + b.margin.position.y > top:
			top = a.margin.position.y + b.margin.position.y
			best = i
	return best

# ---------------------------------------------------------------- Regie: Einfrieren, Kamerastoß, Heranfahren
# Alles nur im Bild. Regeln, Kessel und Musik laufen dabei weiter, deshalb verrutscht der Takt nicht.
# Jede Funktion bremst sich selbst, wer sie ruft, muss nichts drosseln.

## Alle Figuren im Umkreis stehen kurz still, danach holen sie weich auf. 0.08 für harte Treffer, 0.16 für das Ende eines Bosses.
func halt(wo: Vector3, sek: float, r := 7.0) -> void:
	if frei_tempo or halt_ruhe > (0.0 if sek < 0.12 else 2.8) or sek <= halt_t:
		return
	halt_t = minf(sek, 0.25)
	halt_ort = wo
	halt_r = r
	halt_ruhe = 3.5

## Federnder Stoß in Bildrichtung (x nach rechts, y nach oben), kraft 0 bis 1.
func stoss(richtung: Vector2, kraft: float) -> void:
	if frei_tempo or Film.ruhig or kraft < 0.3 and stoss_ruhe > 0.0:
		return
	stoss_ruhe = 0.6
	ruck_v += richtung.normalized() * kraft * (9.0 if klein else 17.0)
	ruck_v = ruck_v.limit_length(20.0)

## Kamera fährt heran und wieder zurück. Der Ort bleibt dabei an seiner Stelle im Bild. nah: 0.1 bis 0.2 der Strecke.
func fahrt(wo: Vector3, nah: float, sek: float) -> void:
	if frei_tempo or Film.ruhig or fahrt_ruhe > 0.0 and nah <= fahrt_nah:
		return
	if fahrt_dur > 0.0 and fahrt_t < fahrt_dur: # läuft noch eine, geht es von dort weiter
		fahrt_t = sek * 0.12
	else:
		fahrt_t = 0.0
	fahrt_ort = wo - w.rig.position
	fahrt_nah = clampf(nah, 0.0, 0.25)
	fahrt_dur = sek
	fahrt_ruhe = sek + 3.0

## Gezeichnetes Einschlagbild mit Tempostrichen rundherum, nur für ganz große Momente. groesse: Breite in Metern.
func einschlag(wo: Vector3, groesse: float) -> void:
	if bild_ruhe > 0.0:
		return
	bild_ruhe = 0.5
	marke(EINSCHLAG, wo, groesse, CREME, 0.36)
	marke(RING, wo, groesse * 0.8, World.INK, 0.42)

func steht(s: World.Show, u: Sim.Unit) -> bool:
	return halt_t > 0.0 and u.air <= 0.0 and s.z.art == "" and s.f.visible and s.feet.distance_to(halt_ort) < halt_r

## Eingefrorene Figur: Bild und Ort bleiben, nur Getroffene zittern auf jedem Filmbild. Der Takt der Schläge läuft weiter.
func starr(s: World.Show, delta: float) -> void:
	var z := s.z
	if not z.eis:
		z.eis = true
		z.fest = s.f.position
		s.f.speed_scale = 0.0
	if z.schlag_in > 0.0:
		z.schlag_in = maxf(0.001, z.schlag_in - delta)
	if z.treff_in > 0.0:
		z.treff_in = maxf(0.001, z.treff_in - delta)
	if s.flash > 0.0 or s.ouch > 1.2:
		s.f.position = z.fest + bx * (0.16 if int(w.t * 24.0) % 2 else -0.16)

## Wo steht die Figur im Bild? Nach dem Einfrieren gleitet sie in einem Augenblick an ihren richtigen Ort.
func aufholen(s: World.Show, p: Vector3, delta: float) -> Vector3:
	var z := s.z
	if z.eis:
		z.eis = false
		z.nach = s.feet - p
	if z.nach == Vector3.ZERO:
		return p
	z.nach *= exp(-14.0 * delta)
	if z.nach.length_squared() < 0.0004:
		z.nach = Vector3.ZERO
	return p + z.nach

func _kamera(delta: float) -> void:
	halt_t -= delta
	halt_ruhe -= delta
	fahrt_ruhe -= delta
	stoss_ruhe -= delta
	bild_ruhe -= delta
	var h := minf(delta, 0.05) * 0.5
	for i in 2:
		ruck_v += (ruck * -420.0 - ruck_v * 17.0) * h
		ruck += ruck_v * h
	if fahrt_dur <= 0.0:
		return
	fahrt_t += delta
	var k := fahrt_t / fahrt_dur
	if k >= 1.0:
		fahrt_dur = 0.0
		w.dolly.position = Vector3.ZERO
		return
	var ziel := (fahrt_ort - w.cam.position) * fahrt_nah * smoothstep(0.0, 0.22, k) * (1.0 - smoothstep(0.6, 1.0, k))
	w.dolly.position = w.dolly.position.lerp(ziel, 1.0 - exp(-18.0 * delta))

func laufen(delta: float) -> void:
	_kamera(delta)
	frei = minf(6.0, frei + delta * 14.0)
	topf_ruhe -= delta
	for i in range(plan.size() - 1, -1, -1):
		plan[i][0] -= delta
		if plan[i][0] <= 0.0:
			var was: Callable = plan[i][1]
			plan.remove_at(i)
			was.call()
	for i in range(akte.size() - 1, -1, -1):
		var a := akte[i]
		if a.wart > 0.0:
			a.wart -= delta
			if a.wart > 0.0:
				continue
			_beginnt(a)
		a.t += delta * (1.0 if a.art in ["topf", "kreisel", "scheppert", "luftballon"] else _tempo())
		if a.t >= a.dur:
			_schluss(a)
			a.s.f.queue_free()
			akte.remove_at(i)
		else:
			_spiel(a, a.t / a.dur, delta)
	gags = 0
	for a in akte:
		gags += 1 if a.art != "puff" else 0
	angriff.laufen(delta)
	_topf_frei()
	_zeichne(marken, oben, delta)
	_zeichne(flecken, unten, delta)

## Vor dem Bauch des Kessels werden Sterne und Staub durchsichtig, außer in großen Momenten.
func _topf_frei() -> void:
	var g := w.shown_scale
	var full := Vector2(w.get_viewport().get_visible_rect().size)
	var a := w.cam.unproject_position(w.kpos + by * 3.6 * g)
	var r := w.cam.unproject_position(w.kpos + by * 3.6 * g + bx * 1.9 * g).x - a.x
	topf_stark = move_toward(topf_stark, 0.0 if fahrt_dur > 0.0 or w.schau > 0.0 else 0.75, 0.08)
	oben_mt.set_shader_parameter("topf", Vector4(a.x / full.x, a.y / full.y, r / full.x, r / full.y))
	oben_mt.set_shader_parameter("frei", topf_stark)

func _tempo() -> float:
	return clampf(sqrt(w.pace / Sim.PACE), 0.8, 2.0)

# ---------------------------------------------------------------- Zeichen: Sterne, Wolken, Striche, Kleckse

func marke(form: int, pos: Vector3, size: float, c: Color, dur: float, vel := Vector3.ZERO, dreh := INF) -> Marke:
	if marken.size() >= oben.instance_count:
		return null
	var m := Marke.new()
	m.form = form
	m.pos = pos
	m.size = size * World.REST
	m.c = c
	m.dur = dur
	m.vel = vel
	m.dreh = randf() * TAU if dreh == INF else dreh
	m.z = randf()
	marken.append(m)
	return m

## Tintenfleck am Boden, verblasst bald
func klecks(pos: Vector3, size: float, c: Color, dur := 1.6) -> void:
	if flecken.size() >= unten.instance_count:
		flecken.pop_front()
	var m := Marke.new()
	m.form = KLECKS
	m.pos = Vector3(pos.x, 0.03, pos.z)
	m.size = size
	m.flach = 0.62
	m.c = c
	m.dur = dur
	m.z = randf()
	flecken.append(m)

## Staub spritzt nach beiden Seiten weg
func staub(pos: Vector3, size: float, n := 2) -> void:
	for i in n:
		var a := PI * (i + 0.5) / n
		var d := Vector3(cos(a), 0.0, -sin(a) * 0.4)
		marke(PUFF, pos + d * size * 0.7 + by * size * 0.3, size * randf_range(0.8, 1.15), STAUB, randf_range(0.4, 0.5), d * size * 3.0, 0.0)

## Druckwelle flach am Boden: ein Pinselring, der nach außen läuft und dünner wird
func welle(pos: Vector3, breite: float) -> void:
	var m := marke(RING, pos + by * 0.1, breite, World.INK, 0.36, Vector3.ZERO, 0.0)
	if m != null:
		m.flach = 0.55

## Ein Farbklecks platscht als Krone auf den Boden. Höchstens ein paar zugleich.
func platsch(pos: Vector3, size: float, c: Color) -> void:
	if klein or frei < 2.0:
		return
	frei -= 1.0
	marke(SPRITZ, pos + by * size * 0.3, size, c, 0.4, Vector3.ZERO, 0.0)

func _zeichne(list: Array[Marke], mm: MultiMesh, delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var m := list[i]
		m.t += delta
		if m.t >= m.dur:
			list.remove_at(i)
	for i in list.size():
		var m := list[i]
		var k := m.t / m.dur
		m.pos += m.vel * delta * (1.0 - k)
		var c := m.c
		if m.form == KLECKS:
			c.a *= 1.0 - smoothstep(0.55, 1.0, k)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(m.size, m.size * m.flach, 1.0)), m.pos))
		mm.set_instance_color(i, c)
		mm.set_instance_custom_data(i, Color(m.form, k, m.z, m.dreh))
	mm.visible_instance_count = list.size()

# ---------------------------------------------------------------- Haltung lebender Figuren

func _seite(s: World.Show) -> float:
	return -1.0 if s.left else 1.0

func stil(s: World.Show) -> String:
	if s.z.stil == "":
		s.z.stil = STIL.get(s.name.get_file(), "hieb")
	return s.z.stil

## Hat sie eigene Bilder fürs Ausholen, dann federt trick.gd nur noch leicht mit.
func _gezeichnet(s: World.Show) -> bool:
	return s.f.sprite_frames.has_animation("ausholen")

## In jedem Bild, bevor die Figur gezeichnet wird.
func fuehren(s: World.Show, u: Sim.Unit, enemy: bool, delta: float, moving: bool) -> void:
	var z := s.z
	var dt := minf(delta, 0.05)
	var flug := u.air > 0.0
	z.vorab -= delta
	if z.schlag_in >= 0.0:
		z.schlag_in -= delta
		if z.schlag_in <= 0.0:
			z.schlag_in = -1.0
			w._act(s, "angriff", 0.3)
			schlag(s)
	if z.treff_in >= 0.0:
		z.treff_in -= delta
		if z.treff_in <= 0.0:
			z.treff_in = -1.0
			w._getroffen(s)
	if flug != z.flog:
		z.flog = flug
		z.wach = true
		if flug:
			z.q = 1.35 # abstoßen
		else:
			_landen(s, u, enemy)
	if flug:
		var k := clampf(1.0 - u.air / u.air_t, 0.0, 1.0)
		var weg := u.goal.x - u.from.x
		z.spin = -signf(weg) * TAU * k * (2.0 if z.held or u.tot else 1.0) if absf(weg) > 0.4 and (not Bosse.ist(s) or s.name.ends_with("benommen")) else 0.0
		z.q = lerpf(z.q, 1.12, minf(1.0, dt * 12.0))
		return
	z.spin = 0.0
	if moving:
		z.seit += delta * w.pace
	# Ausholen: Wer eben geschlagen hat, schlägt gleich wieder zu.
	var gq := 1.0
	var gt := 0.0
	var go := Vector2.ZERO
	var gh := 0.0
	var truppe := Angriff.macht(u, enemy)
	if truppe:
		angriff.fuehre(s, u, delta, moving)
	var vor := 0.6 if enemy and Sim.is_boss(u.kind) else 0.3
	z.holt = false
	if truppe:
		if z.ang.k > 0.0:
			z.holt = true
			z.wach = true
			var h_ := angriff.haltung(s, _seite(s))
			gq = h_[0]
			gt = h_[1]
			go = h_[2]
			gh = h_[3]
		if jetzt and not frei_tempo and moving and z.schlag_in < 0.0 and z.ang.k > 0.45 and s.tr != Sim.IRRLICHT and s.tr != Sim.SCHLEIM and u.cd < raster * 0.6 * w.pace: # der Takt ist da, die Regeln folgen gleich
			z.vorab = raster
			z.holt = false
			w._act(s, "angriff", 0.3)
			schlag(s)
			return
	elif not enemy and u.kind in [Sim.VULKAN, Sim.SPOREN]:
		if u.cd < 0.6: # duckt sich vor dem Sprung
			z.wach = true
			gq = 0.62 + 0.05 * sin(w.t * 40.0)
	elif z.schlag_in > 0.0 or u.cd > 0.0 and u.cd < vor and z.seit < 2.6 and z.vorab <= 0.0 and u.emerge <= 0.0:
		z.holt = true
		z.wach = true
		var f := _seite(s)
		match stil(s) if not Bosse.ist(s) else "": # Bosse holen gezeichnet aus, siehe bosse.gd
			"hieb":
				gq = 0.78
				gt = 0.3 * f
				go = Vector2(-0.35 * f, 0)
			"stampf":
				gq = 1.2
				gh = 1.0
			"spuck":
				gq = 0.8
				z.quer = lerpf(z.quer, 1.3, minf(1.0, dt * 14.0))
				gt = 0.15 * f
			"sturz":
				gq = 0.85
				gt = 0.35 * f
				gh = 0.5
			"biss":
				gq = 0.75
				gt = 0.12 * f
		if _gezeichnet(s): # die Haltung steckt schon in der Zeichnung
			gq = lerpf(1.0, gq, 0.35)
			gt *= 0.25
			gh *= 0.6
		if jetzt and not frei_tempo and moving and z.schlag_in < 0.0 and u.cd < raster * 0.6 * w.pace: # der Takt ist da, die Regeln folgen gleich
			z.vorab = raster
			z.holt = false
			w._act(s, "angriff", 0.3)
			schlag(s)
			return
	if not z.wach:
		return
	z.quer = lerpf(z.quer, 1.0, minf(1.0, dt * 9.0))
	var h := dt * 0.5 * _tempo()
	var rutscht := go != Vector2.ZERO or z.off != Vector2.ZERO or z.ov != Vector2.ZERO
	for i in 2:
		z.qv += ((gq - z.q) * 420.0 - z.qv * 15.0) * h
		z.q = clampf(z.q + z.qv * h, 0.3, 1.75)
		z.tv += ((gt - z.tilt) * 300.0 - z.tv * 15.0) * h
		z.tilt = clampf(z.tilt + z.tv * h, -1.1, 1.1)
		if rutscht:
			z.ov += ((go - z.off) * 260.0 - z.ov * 20.0) * h
			z.off += z.ov * h
		if gh > 0.0:
			z.hop = lerpf(z.hop, gh, minf(1.0, h * 22.0))
			z.hv = 0.0
		elif z.hop > 0.0 or z.hv > 0.0:
			z.hv -= 46.0 * h
			z.hop += z.hv * h
			if z.hop <= 0.0: # aufgekommen
				z.qv = minf(z.qv, z.hv * 0.75)
				z.hop = 0.0
				z.hv = 0.0
	if rutscht and go == Vector2.ZERO and z.off.length_squared() < 0.000001 and z.ov.length_squared() < 0.0001:
		z.off = Vector2.ZERO
		z.ov = Vector2.ZERO
	z.wach = z.holt or absf(z.q - 1.0) + absf(z.tilt) + absf(z.off.x) + absf(z.off.y) + z.hop > 0.01 or absf(z.qv) + absf(z.tv) + absf(z.hv) > 0.05 or z.quer > 1.01

func _landen(s: World.Show, u: Sim.Unit, enemy: bool) -> void:
	var z := s.z
	z.q = 0.5
	z.qv = 0.0
	if s.tr == Sim.SCHLEIM and not enemy and angriff.will(s): # sein Schlag ist die Landung
		w._act(s, "angriff", 0.3)
		angriff.schlag(s, _seite(s))
		z.q = 0.6
	if z.held:
		z.held = false
		_pauken(s, World.kind_color(u.kind))
	elif enemy or u.kind < Sim.ALL_KINDS:
		staub(s.feet, 1.0)
	elif randf() < 0.2 and not klein:
		staub(s.feet, 0.6)

## Ein neuer Anführer kommt auf
func _pauken(s: World.Show, c: Color) -> void:
	s.z.q = 0.35
	var p := s.feet
	w._fx("auftritt-gruen", p + Vector3(0, 1.2, 0), 2.4)
	w._fx("bodenring-gruen", p + Vector3(0, 0.1, 0), 2.6)
	for i in 10:
		w._splat(p + Vector3(0, 0.8, 0), c, 2.4, 0.5)
	staub(p, 1.8, 4)
	beben(p, 7.0, 5.0)
	halt(p, 0.08, 5.0)
	einschlag(p + by * 1.2, 7.0)
	stoss(Vector2.DOWN, 0.4)

## Schlag einer lebenden Figur, ausgeholt hat sie schon
func schlag(s: World.Show) -> void:
	var z := s.z
	var f := _seite(s)
	z.seit = 0.0
	z.wach = true
	if s.tr >= 0:
		angriff.schlag(s, f)
		return
	if Bosse.ist(s): # die Wucht steckt in den Zeichnungen
		z.qv = -3.0
		z.ov = Vector2(5.0 * f, 0)
		if s.name.ends_with("umruehrer") or s.name.ends_with("sitz"):
			stoss(Vector2(f, -0.7), 0.4)
			staub(s.feet + bx * 4.0 * f, 1.6, 3)
		return
	match stil(s):
		"hieb":
			z.q = 1.12
			z.qv = 5.0
			z.tv = -11.0 * f
			z.ov = Vector2(9.0 * f, 0)
		"stampf":
			z.hop = 0.0
			z.q = 0.55
			z.qv = -2.0
			if s.wide > 1.3:
				staub(s.feet, 1.1)
		"spuck":
			z.q = 1.25
			z.tv = 7.0 * f
			z.ov = Vector2(-6.0 * f, 0)
		"sturz":
			z.q = 1.2
			z.tv = -12.0 * f
			z.hv = 0.0
		"biss":
			z.q = 1.2
			z.qv = -6.0
			z.tv = -7.0 * f
			z.ov = Vector2(8.0 * f, 0)
	if _gezeichnet(s):
		z.q = lerpf(1.0, z.q, 0.4)
		z.qv *= 0.4
		z.tv *= 0.3

## Ein Gegner wurde getroffen. Diener lösen bewusst keinen Stern aus, sonst wird es unruhig.
func treffer(s: World.Show, src: int, zuckt: bool) -> void:
	var z := s.z
	z.src = src
	var grund := w.wucht.treffer(s, zuckt)
	z.seite = signf(s.feet.x - (knall.x if knall != Vector2.INF and w.t - knall_t < 0.3 else w.kpos.x))
	if z.seite == 0.0:
		z.seite = 1.0
	if not zuckt or z.art != "":
		return
	z.wach = true
	var schwer := 0.35 if s.wide > 3.0 else 1.0 # Große wackeln nur
	match ZUCKEN.get(src, "stoss") if not w.reaktion.treffer(s, src) else "spielt":
		"spielt":
			pass
		"platt":
			z.q = lerpf(1.0, 0.38, schwer)
			z.qv = 0.0
		"schreck":
			z.hv = 6.0 * schwer
			z.q = lerpf(1.0, 1.45, schwer)
			if schwer == 1.0 and frei >= 3.0:
				frei -= 2.0
				marke(STRICHE, s.feet + by * 1.9, 3.4, World.INK, 0.35)
		"zappel":
			z.tv = 16.0 * schwer * (1.0 if randf() < 0.5 else -1.0)
			z.q = lerpf(1.0, 1.25, schwer)
		"huepf":
			z.hv = 8.0 * schwer
			z.tv = -8.0 * z.seite * schwer
		_:
			z.tv = -8.0 * z.seite * schwer
			z.qv = -5.0 * schwer
	if not klein and w.wuerze.treffer(s, src): # schmeckt nach etwas, dann statt des Sterns das
		return
	if src != Sim.SRC_KESSEL and src != Sim.SRC_IRRLICHT and src != Sim.SRC_PILZ and frei >= (1.0 if grund >= 0 else 3.0) and not klein:
		frei -= 1.0
		marke(STERN, s.feet + bx * randf_range(-0.4, 0.4) + by * randf_range(0.9, 1.6), 1.5, CREME if randf() < 0.5 else World.GOLD, 0.24)

## Alle Figuren im Umkreis hüpfen vor Schreck.
func beben(p: Vector3, r: float, wucht: float) -> void:
	w.kulisse.stoss(p, r * (1.0 if wucht >= 6.0 else 0.8))
	for s: World.Show in w.shows.values():
		var d := s.feet.distance_to(p)
		if d < r and s.z.hop <= 0.0 and s.z.art == "" and s.wide < 4.0:
			s.z.hv = wucht * (1.0 - 0.5 * d / r) * randf_range(0.8, 1.2)
			s.z.wach = true

## Stellt die Figur hin. hoch: Höhe über dem Boden, stauch: Vorgabe aus den Regeln (steigt aus dem Boden und so weiter).
func stelle(s: World.Show, p: Vector3, hoch: float, stauch: float, geht := false) -> void:
	var z := s.z
	var hub := 0.0 # Wippen: auf dem Schlag am tiefsten, dazwischen gestreckt
	var neig := 0.0
	z.geht = lerpf(z.geht, 1.0 if geht else 0.0, 0.15)
	if hoch < 3.0 and stauch == 1.0:
		var b := (wipp + z.eigen) * PI
		hub = (0.16 - 0.07 * z.geht) * (0.2 if s.boss else 0.6 if s.wide > 3.0 else 1.0) * (1.0 - hoch / 3.0) * (1.6 * absf(sin(b)) - 1.0)
		neig = (0.02 if s.boss else 0.09) * (1.0 - z.geht) * cos(b) * (1.0 if z.eigen > 0.0 else -1.0)
	var q := z.q * (1.0 + hub)
	var breit := minf(1.6, 1.0 / sqrt(q)) * z.quer
	if stauch != 1.0:
		breit *= minf(1.25, 1.0 / sqrt(stauch)) * minf(1.0, 0.25 + stauch * 2.5)
	if z.spin == 0.0: # der Normalfall, gleich hier statt über _setz
		var a := z.tilt + neig
		var c := cos(a)
		var n := sin(a)
		var f := s.f
		f.x = (bx * c + by * n) * (s.size * breit)
		f.y = (by * c - bx * n) * (s.size * stauch * q)
		f.position = Vector3(p.x + z.off.x, p.y + hoch + z.hop, p.z + z.off.y)
		return
	_setz(s.f, p + Vector3(z.off.x, hoch + z.hop, z.off.y), s.size * breit, s.size * stauch * q, z.tilt + neig, z.spin, s.mitte)

## Bild gerade zur Kamera, geneigt um den Fuß und gedreht um die Mitte
func _setz(f: Statist, p: Vector3, sx: float, sy: float, tilt := 0.0, spin := 0.0, mitte := 1.0) -> void:
	var a := tilt + spin
	var x := bx
	var y := by
	if a != 0.0:
		x = bx * cos(a) + by * sin(a)
		y = by * cos(a) - bx * sin(a)
	if spin != 0.0:
		p += (by - y) * mitte * sy
	f.x = x * sx
	f.y = y * sy
	f.position = p

# ---------------------------------------------------------------- Abgänge

## Wie stirbt dieser Gegner?
func todesart(s: World.Show, kind: int) -> void:
	if Sim.is_boss(kind):
		s.z.tod = BOSS_GEHT.get(s.name.get_file(), "kreisel")
		return
	if s.z.src < 0 or gags >= (MAX_GAGS_KLEIN if klein or w.pace > 5.0 else MAX_GAGS if w.wucht.gebaut(s.id) else MAX_GAGS_ALLTAG):
		s.z.tod = "puff"
	else:
		s.z.tod = w.reaktion.todesart(s, s.z.src, kind == Sim.KOLOSS)
		if randf() < w.reaktion.witz(s, s.z.src) and s.f.sprite_frames.has_animation("witz"): # sein eigener Abgang
			s.z.tod = "witz"
	if s.z.tod != "puff":
		gags += 1

## Übernimmt eine Figur, die es in den Regeln nicht mehr gibt. false: niemand wollte sie.
func abgang(s: World.Show, art: String) -> bool:
	if art == "" or not s.f.visible:
		return false
	if art == "puff" and (akte.size() >= World.MAX_CORPSES or not s.f.sprite_frames.has_animation("sterben")):
		return false
	var a := Akt.new()
	a.s = s
	a.art = art
	a.von = s.feet
	a.dur = {"puff": 12.0 / maxf(1.0, s.f.sprite_frames.get_animation_speed("sterben")) / 1.3 if art == "puff" else 1.0, "weg": 0.85, "platt": 0.75, "strom": 0.7, "asche": 0.7,
		"geklaut": 0.9, "schreck": 0.6, "ballon": 1.1, "seele": 0.85, "bissen": 0.35, "witz": 1.3, "versinken": 0.35, "topf": 0.55,
		"kreisel": BOSS_ENDE, "scheppert": BOSS_ENDE, "luftballon": BOSS_ENDE}.get(art, Reaktion.EIGENE.get(art, 0.6))
	s.z.spin = 0.0
	a.wart = s.z.wart
	akte.append(a)
	if a.wart <= 0.0:
		_beginnt(a)
	return true

func _beginnt(a: Akt) -> void:
	var s := a.s
	s.f.modulate = Color.WHITE if a.art != "puff" else w.reaktion.ton(s)
	s.f.speed_scale = 1.3
	var ruhe := "ko" if s.f.sprite_frames.has_animation("ko") and not a.art in Reaktion.STEIF else "getroffen" # alle viere von sich
	w._play(s.f, a.art if a.art == "witz" else "sterben" if a.art == "puff" else ("laufen" if a.art in ["topf", "versinken"] or a.art in Reaktion.LAEUFT or a.art == "geklaut" and ruhe != "ko" else ruhe))
	if a.art == "witz":
		s.f.speed_scale = 0.0 # das Bild folgt der Uhr des Abgangs
	elif a.art == "puff":
		s.z.q = 0.6
	elif a.art in ["kreisel", "scheppert", "luftballon"]:
		w.schau = BOSS_ENDE + 0.35
		var m := a.von + by * s.mitte * s.size # der letzte Treffer sitzt
		w._fx("explosion-gegner", m, 3.4)
		einschlag(m, 14.0)
		w.shake = maxf(w.shake, 1.0)
		w.bosse.ko(s)
		halt(a.von, 0.16, 14.0)
		stoss(Vector2(-_seite(s), 0.6), 1.0)
		fahrt(m, 0.16, BOSS_ENDE + 0.5)
		w.kettle.freu(4.0)

func _spiel(a: Akt, k: float, delta: float) -> void:
	var s := a.s
	var f := s.f
	var g := s.size
	var p := a.von
	var d := s.z.seite
	var schatten := 0.0
	match a.art:
		"puff":
			s.z.q = lerpf(s.z.q, 1.0, minf(1.0, delta * 14.0))
			_setz(f, p, g / sqrt(s.z.q), g * s.z.q)
		"witz": # alles steckt in den Zeichnungen
			f.frame = mini(int(k * f.sprite_frames.get_frame_count("witz")), f.sprite_frames.get_frame_count("witz") - 1)
			_setz(f, p, g, g)
			schatten = 1.0 - smoothstep(0.85, 1.0, k)
		"weg": # fliegt sich überschlagend davon, oben blitzt es
			var q := 1.0 - 0.8 * k * k
			_setz(f, p + bx * d * 11.0 * k + by * (17.0 * k - 6.0 * k * k), g * q, g * q, 0.0, -d * 15.0 * k, s.mitte)
			schatten = 1.0 - k
		"platt": # Pfannkuchen
			var q := 0.13 + 0.05 * maxf(0.0, sin(k * 25.0)) * (1.0 - k)
			_setz(f, p, g * lerpf(1.7, 1.45, k) * (1.0 if s.wide < 3.0 else 0.75), g * q)
			schatten = 1.5
		"strom", "asche": # wird rußschwarz und zerbröselt
			var hell := a.art == "strom" and int(a.t * 11.0) % 2 == 1 and k < 0.5
			f.modulate = Color(1.7, 1.7, 1.5) if hell else Color(0.1, 0.08, 0.1)
			if a.art == "strom" and k < 0.62 and not s.freund:
				f.modulate = w.reaktion.strom(a.t, p + by * s.mitte * g, 2.0 * s.mitte * g)
			var q := 1.0 - 0.95 * smoothstep(0.62, 1.0, k)
			var x := sin(a.t * 70.0) * 0.14 * (1.0 - smoothstep(0.3, 0.6, k)) if a.art == "strom" else 0.0
			_setz(f, p + bx * x, g * (1.0 + 0.25 * (1.0 - q)), g * q * (1.12 if hell else 1.0))
			schatten = 1.0
		"geklaut": # wird am Schlafittchen davongetragen
			var q := 1.0 - 0.5 * k * k
			_setz(f, p + bx * d * 6.0 * k * k + by * 15.0 * k * k, g * q, g * q * 1.15, 0.35 * sin(a.t * 22.0))
			schatten = 1.0 - k
		"schreck": # wird lang und dünn und löst sich auf
			_setz(f, p + by * 1.2 * k, g * maxf(0.02, 1.0 - k * k), g * lerpf(1.25, 2.0, k))
			f.modulate = Color(1.5, 1.5, 1.6, 1.0 - 0.7 * k)
		"ballon": # bläht sich auf und zischt ab
			f.modulate = Color(1.15, 0.85, 1.25)
			if k < 0.45:
				var q := 1.0 + 0.5 * sin(k / 0.45 * PI * 0.5) + 0.04 * sin(a.t * 60.0)
				_setz(f, p, g * q * 1.15, g * q)
				schatten = q
			else:
				var j := (k - 0.45) / 0.55
				if a.stufe == 0:
					a.stufe = 1
					marke(WOLKE, p + by * 0.5, 1.3, STAUB, 0.4)
				var q := lerpf(1.45, 0.2, j)
				_setz(f, p + bx * (d * 8.0 * j + 2.2 * sin(j * 13.0)) + by * (9.0 * j + 1.6 * sin(j * 17.0)), g * q, g * q, 0.0, sin(j * 13.0) * 2.0 - d * 5.0 * j, s.mitte)
		"seele": # Truppe schwebt mit Heiligenschein heim in den Kessel
			var zu := w.kpos + Vector3(0, 4.2 * w.shown_scale, 0)
			var j := k * k * (3.0 - 2.0 * k)
			var q := g * lerpf(0.85, 0.3, k)
			var at := p.lerp(zu, j) + by * sin(k * PI) * 2.6 + bx * sin(a.t * 9.0) * 0.3
			f.modulate = Color(1.35, 1.35, 1.35, 0.6)
			_setz(f, at, q, q * 1.1, 0.12 * sin(a.t * 9.0))
			if a.stufe == 0:
				a.stufe = 1
				a.schein = marke(SCHEIN, at, 1.0, World.GOLD, a.dur, Vector3.ZERO, 0.0)
			if a.schein != null:
				a.schein.pos = at + by * (2.0 * s.mitte * q + 0.25)
				a.schein.size = 1.7 * q
		"bissen": # wird eingesaugt
			var q := lerpf(1.0, 0.2, k)
			_setz(f, p.lerp(a.zu, k * k), g * q, g * lerpf(1.6, 0.4, k), 0.0, -d * 4.0 * k, s.mitte)
		"versinken": # Pilz taucht ab
			_setz(f, p, g * (1.0 + 0.3 * k), g * maxf(0.03, 1.0 - k))
		"topf": # Kopfsprung in den Kessel
			var zu := w.kpos + Vector3(0, 4.6 * w.shown_scale, 0)
			var q := g * lerpf(1.0, 0.55, k * k)
			_setz(f, p.lerp(zu, k) + by * sin(k * PI) * 5.0, q * 0.9, q * 1.15, 0.0, -signf(zu.x - p.x + 0.01) * TAU * k, s.mitte)
			schatten = 1.0 - k
		_:
			schatten = _bosstod(a, k) if not Reaktion.EIGENE.has(a.art) else w.reaktion.spiel(a, k)
	if schatten > 0.0:
		w._shadow(p, s.wide * g * schatten)

func _schluss(a: Akt) -> void:
	var p := a.s.f.position
	if Reaktion.EIGENE.has(a.art):
		w.reaktion.schluss(a)
		return
	match a.art:
		"weg", "ballon", "geklaut":
			if not klein:
				marke(GLANZ, p, 2.2, CREME, 0.32, Vector3.ZERO, 0.0)
		"platt":
			marke(WOLKE, p + by * 0.3, 1.7 * a.s.size, FAHL, 0.4)
		"strom", "asche":
			marke(WOLKE, p + by * 0.3, 1.3 * a.s.size, Color("6a646c"), 0.45)
			if not klein:
				marke(KRINGEL, p + by * 1.1, 1.7 * a.s.size, FAHL, 0.75, by * 0.8, 0.0)
		"seele", "topf":
			w.kick = maxf(w.kick, 0.8 if a.art == "seele" else 1.6)
			for i in (2 if a.art == "seele" else 7):
				w._splat(p, w.brew, 2.0, 0.5)

# ---------------------------------------------------------------- Bosse

## Bosse und frische Mischungen kommen nicht einfach, sie treten auf. Gibt zurück, ob die Figur schon zu sehen ist.
func auftritt(s: World.Show, p: Vector3, delta: float) -> bool:
	var z := s.z
	z.wach = true
	if z.art == "mischung": # erst wenn der Kessel ausgebrodelt hat
		z.at += delta
		if z.at < BRAU:
			return false
		var k := (z.at - BRAU) / 0.75
		if k >= 1.0:
			z.art = ""
			z.held = false
			z.flog = false
			z.spin = 0.0
			z.off = Vector2.ZERO
			z.hop = 0.0
			_pauken(s, World.GOLD)
			return true
		var weg := (w.kpos - p) * (1.0 - k)
		z.off = Vector2(weg.x, weg.z)
		z.hop = lerpf(4.0 * w.shown_scale, 0.0, k) + sin(k * PI) * 9.0
		z.spin = TAU * 2.0 * k * (1.0 if weg.x > 0.0 else -1.0)
		z.q = 1.2
		return true
	if z.at == 0.0 and not w.cam.is_position_in_frustum(p + Vector3(0, 1, 0)) and z.seit < 13.0 + 9.0 * Sim.PACE:
		z.seit += delta * w.pace # wartet hinter den Kulissen
		return false
	if z.at == 0.0 and Bosse.ist(s):
		w.kettle.schreck(2.2)
	z.at += delta * _tempo()
	var rechts := 1.0 if p.x >= w.kpos.x else -1.0
	match z.art:
		"rollt": # kommt wie ein Geldstück hereingerollt
			var k := minf(1.0, z.at / 1.0)
			var fern := 20.0 * (1.0 - k) * (1.0 - k)
			z.off = Vector2(rechts * fern, 0)
			z.spin = rechts * -fern / 2.4
			z.q = 1.0
			if k >= 1.0:
				z.art = ""
				z.spin = 0.0
				z.tv = rechts * 14.0
				z.q = 0.7
				_wumms(s, p, 0.6)
		"huepft": # ein Ball mit Appetit
			var k := minf(1.0, z.at / 1.35)
			var b := k * 3.0
			z.off = Vector2(rechts * 15.0 * (1.0 - k), 0)
			z.hop = absf(sin(b * PI)) * 6.0 * (1.0 - 0.6 * k)
			var boden := 1.0 - absf(sin(b * PI))
			z.q = 1.12 - 0.6 * pow(boden, 4.0)
			if int(b) > z.stufe: # jeder Aufprall
				z.stufe = int(b)
				_wumms(s, p + Vector3(z.off.x, 0, 0), 0.35)
			if k >= 1.0:
				z.art = ""
				z.hop = 0.0
				z.q = 0.5
		_: # fällt vom Himmel, der Schatten ist schon da
			var k := minf(1.0, z.at / 0.8)
			z.hop = 34.0 * (1.0 - k * k)
			z.q = 1.35
			if k >= 1.0:
				z.art = ""
				z.hop = 0.0
				z.q = 0.35
				z.qv = 0.0
				_wumms(s, p, 1.0)
	return true

func _wumms(s: World.Show, p: Vector3, wucht: float) -> void:
	staub(p, 3.0 * wucht + 0.8, 5)
	klecks(p, 8.0 * wucht, World.INK, 2.2)
	beben(p, 30.0, 9.0 * wucht)
	w.shake = maxf(w.shake, 0.9 * wucht)
	stoss(Vector2.DOWN, wucht)
	if wucht >= 0.6:
		w._fx("welle-gegner", p + Vector3(0, 0.6, 0), 3.2 * wucht)
		s.z.wach = true

## Erst taumeln alle Bosse mit Sternen um den Kopf, dann geht jeder auf seine Art. Gibt die Größe des Schattens zurück.
func _bosstod(a: Akt, k: float) -> float:
	var s := a.s
	var f := s.f
	var g := s.size
	var p := a.von
	w.bosse.ko_bild(s, a.t)
	if int(a.t * 7.0) != a.stufe and a.t < TAUMEL:
		a.stufe = int(a.t * 7.0)
		var wo := p + by * s.mitte * g + bx * randf_range(-1.8, 1.8) + by * randf_range(-1.2, 1.2)
		marke(STERN, wo, randf_range(2.0, 3.2), CREME if a.stufe % 2 else World.GOLD, 0.3)
		w.shake = maxf(w.shake, 0.18)
	if a.t < TAUMEL: # erst steif vom Treffer, dann torkelt er immer weiter aus
		var j := maxf(0.0, a.t - 0.16)
		var stoss := maxf(0.0, 1.0 - a.t / 0.16)
		_setz(f, p + bx * sin(j * 5.0) * 0.5 * j, g * (1.0 + 0.18 * stoss), g * (1.0 - 0.18 * stoss), 0.1 * sin(j * 5.0 - 0.6) * j)
		return 1.0
	var j := (a.t - TAUMEL) / (a.dur - TAUMEL)
	match a.art:
		"luftballon": # Luft raus, einmal im Kreis herum und zurück
			var q := lerpf(1.45, 0.2, j)
			_setz(f, p + bx * sin(j * TAU) * 9.0 + by * (7.0 * sin(j * PI) + 1.5 * sin(j * 19.0) * (1.0 - j)), g * q, g * q, 0.0, sin(j * 8.5 + 1.0) * 2.4, s.mitte)
			if randf() < 0.5:
				marke(WOLKE, f.position + by * s.mitte * g * q, 1.6 * q, STAUB, 0.35)
			return 0.0
		"scheppert": # kippelt wie ein Geldstück aus, immer schneller, immer flacher
			var c := pow(j, 1.6) * 60.0
			var q := lerpf(0.75, 0.1, j)
			_setz(f, p, g * 1.1, g * (q + 0.1 * (1.0 - j) * sin(c)), 0.32 * (1.0 - j) * cos(c))
			return 1.2
	# dreht sich ein wie ein Korkenzieher
	var dreh := cos(j * j * 46.0)
	_setz(f, p + by * 1.5 * j, g * (dreh if absf(dreh) > 0.12 else 0.12) * lerpf(1.0, 0.45, j), g * lerpf(1.0, 1.6, j))
	return 1.0 - 0.5 * j

## Der Boss ist weg: alles platzt in Farbe, deine Seite jubelt.
func boss_weg(p: Vector3) -> void:
	w._fx("explosion-gegner", p + Vector3(0, 1.0, 0), 4.0)
	klecks(p, 7.5, World.INK, 2.6)
	staub(p, 3.0, 5)
	for i in 30:
		w._splat(p + Vector3(0, 1.4, 0), World.DROPS[i % 5], 5.0, 0.8)
	w.shake = maxf(w.shake, 0.9)
	jubel()

func jubel() -> void:
	for id: int in w.shows:
		var s: World.Show = w.shows[id]
		if s.freund and s.f.visible:
			s.z.wach = true
			s.z.hv = randf_range(6.0, 10.0)

# ---------------------------------------------------------------- Mischung

## Beide Truppen hechten in den Kessel, darin fliegen die Fetzen, dann schießt das Ergebnis heraus.
func mischen(teile: Array) -> void:
	var namen: Array = teile.map(func(k: int) -> String: return "figuren/" + World.TROOP[k])
	for s: World.Show in w.shows.values():
		if s.freund and s.name in namen:
			s.z.tod = "topf"
	var mitte := func() -> Vector3: return w.kpos + Vector3(0, 5.0 * w.shown_scale, 0)
	spaeter(0.4, func() -> void:
		var m := marke(PRUEGEL, mitte.call(), 6.5, STAUB, BRAU - 0.4, Vector3.ZERO, 0.0)
		if m != null:
			m.vel = Vector3(0, 0.6, 0))
	for i in 5:
		spaeter(0.45 + i * 0.14, func() -> void:
			w.kick += 1.0
			w.shake = maxf(w.shake, 0.25)
			var c: Vector3 = mitte.call()
			marke(STERN, c + bx * randf_range(-2.6, 2.6) + by * randf_range(-0.6, 2.2), 1.6, World.DROPS[i], 0.28)
			w._splat(c, World.DROPS[i], 4.0, 0.6))
	fahrt(mitte.call(), 0.13, BRAU + 0.9)
	spaeter(BRAU, func() -> void:
		var c: Vector3 = mitte.call()
		einschlag(c, 13.0)
		stoss(Vector2.UP, 1.0)
		w._fx("explosion-gold", c, 4.0)
		w._fx("kraft-gold", c, 4.5)
		for i in 20:
			w._splat(c, World.DROPS[i % 5], 5.0, 0.8)
		w.kick += 2.0
		w.shake = 0.8)

# ---------------------------------------------------------------- Kessel und Finale

func kessel_getroffen(dmg: float) -> void:
	if topf_ruhe <= 0.0 and dmg > 4.0:
		topf_ruhe = 0.4
		w.kettle.jolt(clampf(dmg * 0.02, 0.15, 0.8))
		w.kettle.weh(clampf(0.3 + dmg * 0.01, 0.35, 0.9))

## Schlussbild. Gewonnen: Alle hüpfen, Konfetti. Verloren: Er läuft aus. Danach schließt sich die Blende um den Kessel (main.gd).
func finale(gewonnen: bool) -> void:
	w.kettle.sorting_offset = 60.0 # der Star steht vorn
	var oben_ := func() -> Vector3: return w.kpos + Vector3(0, 4.0 * w.shown_scale, 0)
	if gewonnen:
		w.schau = 2.6
		w.kettle.freu(9.0)
		w.helfer.jubeln(9.0)
		fahrt(oben_.call() - Vector3(0, 1.6, 0), 0.16, 4.5)
		for i in 5:
			spaeter(0.1 + i * 0.45, func() -> void:
				jubel()
				w.kettle.jolt(1.3)
				for j in 9:
					w._splat(oben_.call(), World.DROPS[j % 5], 7.0, 0.8))
		return
	w.schau = 1.9
	w.kettle.aus = true
	w.helfer.ducken(9.0)
	fahrt(oben_.call() - Vector3(0, 1.6, 0), 0.2, 3.6)
	for i in 6:
		spaeter(i * 0.16, func() -> void:
			w.kettle.jolt(1.6 - i * 0.2)
			marke(STERN, oben_.call() + bx * randf_range(-1.6, 1.6) - by * randf_range(0.0, 2.0), 2.2, FAHL, 0.3)
			for j in 5:
				w._splat(oben_.call() - Vector3(0, 1.0, 0), w.brew, 3.0, 0.9)
			w.shake = maxf(w.shake, 0.5))
	for s: World.Show in w.shows.values(): # die Gegner freuen sich, deine Truppen klappen um
		s.z.wach = true
		if s.freund:
			s.z.tv = 9.0 * _seite(s)
			s.z.qv = -9.0
		else:
			s.z.hv = randf_range(5.0, 9.0)
