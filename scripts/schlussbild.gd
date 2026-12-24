class_name Schlussbild
extends Control
## Letztes Bild eines Runs: der Kessel auf der Bühne. Nach einem Sieg verbeugt er sich mit allen, die mitgespielt haben,
## nach einer Niederlage liegt er im Scheinwerfer, und wer ihn erledigt hat, feiert. Danach legt sich die Auswertung darüber.
## Nur Darstellung. Der Kessel ist derselbe wie im Spiel (kessel.gd), in einem eigenen kleinen 3D-Bild.

const LANG := Vector2(3.8, 3.2) # Sekunden bis zur Auswertung: Sieg, Niederlage
const NOCHMAL := 0.6 # schon in dieser Sitzung gesehen: so viel davon
const INK := Color("1a1218")
const SAMT := Color("b3283a")
const BUEHNE := 520.0 # Vorderkante der Rückwand
const SIEG: Array[String] = ["Ende gut, Topf voll!", "Ab in den Sonnenuntergang!", "Der Topf war es nicht!"]
const FRUEH := "Für heute ist Feierabend!"
const AUS: Array = [["Ausgelöffelt.", "Angebrannt.", "Suppe alle."], ["Abgedampft.", "Endstation.", "Suppe alle."], ["Licht aus.", "Fall ungelöst.", "Suppe alle."]]
const HIMMEL: Array[Color] = [Color("7c6bb0"), Color("ec9a55"), Color("46558f")]

static var gesehen := 0

var world: World
var sim: Sim
var hud: Hud
var sieg := false
var rest := 0.0 # Sekunden, bis die Auswertung kommen darf
var t := 0.0
var feld := Control.new()
var kessel: Kessel
var kamera: Camera3D
var fenster3d: SubViewport
var kesselbild: TextureRect
var truppe: Array[Puppe] = []
var schnipsel: Schnipsel
var schlag := 0
var schrift: Label

func _init(h: Hud) -> void:
	hud = h

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Ui.theme()
	hide()
	set_process(false)
	resized.connect(_passen)

func _passen() -> void:
	var k := minf(size.x / 1280.0, size.y / 720.0)
	feld.scale = Vector2.ONE * k
	feld.position = (size - feld.size * k) * 0.5

func fertig() -> bool:
	return rest <= 0.0

func open(w: World) -> void:
	zu()
	world = w
	sim = w.sim
	sieg = sim.won
	t = 0.0
	schlag = 0
	rest = (LANG.x if sieg else LANG.y) * (NOCHMAL if gesehen > 1 else 1.0)
	gesehen += 1
	modulate = Color.WHITE
	feld = Control.new()
	feld.size = Vector2(1280, 720)
	feld.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(feld)
	_passen()
	var welt := Titel.welt(sim)
	feld.add_child(Rueckwand.new(HIMMEL[welt], sieg, w.brew))
	if sieg:
		_ensemble()
	else:
		_schurken()
	_kessel_auf_die_buehne()
	feld.add_child(Vorhang.new(sieg))
	schnipsel = Schnipsel.new(sieg, w.brew)
	feld.add_child(schnipsel)
	var kopf := Ui.shadow(Ui.title(feld, "", 74, Color("fff3d0") if sieg else Color("e9e5df")), 14)
	var texte: Array = [sim.win_text()] if sieg and sim is Dammbruch else [SIEG[welt]] if sieg and sim.bosses >= mini(3, sim.boss_kinds().size() if not sim is Krimi else 1) else [FRUEH] if sieg else AUS[welt]
	kopf.text = texte[randi() % texte.size()]
	Requisite.passend(kopf, 74, 900.0)
	kopf.add_child(Requisite.Band.new(SAMT if sieg else Color("4a434c")))
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	schrift = kopf
	kopf.position = Vector2(140, 34)
	kopf.size = Vector2(1000, 100)
	kopf.modulate.a = 0.0
	var tw := kopf.create_tween()
	tw.tween_interval(0.6) # wenn die Blende offen ist
	tw.tween_callback(func() -> void:
		kopf.modulate.a = 1.0
		Requisite.plopp(kopf, Vector2(1.6, 0.4), 0.7))
	show()
	mouse_filter = MOUSE_FILTER_IGNORE if hud.klein.visible else MOUSE_FILTER_STOP
	set_process(true)

## Um ihn geht die Blende auf
func topf_mitte() -> Vector2:
	return feld.get_global_transform_with_canvas() * Vector2(640, 470)

## Die Auswertung kommt: das Bild bleibt dunkler dahinter stehen.
func dahinter() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(0.45, 0.4, 0.45), 0.3)
	if is_instance_valid(schrift): # die Tafel hat ihre eigene Schlagzeile
		tw.parallel().tween_property(schrift, "modulate:a", 0.0, 0.2)

func zu() -> void:
	set_process(false)
	hide()
	truppe.clear()
	kessel = null
	if feld.get_parent() == self:
		feld.queue_free()
		remove_child(feld)
	feld = Control.new()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		kurz()

func kurz() -> void:
	if visible and t > 0.4:
		rest = 0.0

func _process(delta: float) -> void:
	t += delta
	rest -= delta
	if kessel == null:
		return
	kessel.takt = world.kettle.takt
	kessel.beat_goal = world.kettle.beat_goal
	kessel.update(delta, Vector3.ZERO, 0.6, sim.stage(), 1.0, kamera.basis)
	var b := int(kessel.beat)
	if b != schlag: # alles wippt im Takt der Musik
		schlag = b
		for i in truppe.size():
			if (i + b) % 2 == 0:
				truppe[i].hupf(9.0 if sieg else 16.0)
		if sieg and b % 4 == 0:
			kessel.jolt(1.1)

func _kessel_auf_die_buehne() -> void:
	fenster3d = SubViewport.new()
	fenster3d.own_world_3d = true
	fenster3d.transparent_bg = true
	fenster3d.size = Vector2i(720, 720)
	fenster3d.msaa_3d = Viewport.MSAA_4X
	fenster3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	feld.add_child(fenster3d)
	kamera = Camera3D.new()
	kamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	kamera.size = 9.0
	kamera.basis = world.cam.global_basis.orthonormalized()
	kamera.position = kamera.basis.z * 30.0 + kamera.basis.y * 3.4
	fenster3d.add_child(kamera)
	kessel = Kessel.new()
	fenster3d.add_child(kessel)
	kessel.reset(Meta.POTS[sim.pot].bild, 0.6)
	kessel.tiefst = world.kettle.tiefst
	kessel.saft = world.brew
	kessel.beat = world.kettle.beat
	kessel.leben = maxf(0.0, sim.hp / sim.max_hp) if sieg else 0.0
	if sieg:
		kessel.freu(60.0)
	else:
		kessel.aus = true
	kesselbild = TextureRect.new()
	kesselbild.texture = fenster3d.get_texture()
	kesselbild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kesselbild.mouse_filter = MOUSE_FILTER_IGNORE
	kesselbild.size = Vector2.ONE * 500.0
	kesselbild.position = Vector2(390, 152)
	feld.add_child(kesselbild)
	kesselbild.pivot_offset = Vector2(250, 430)
	if sieg:
		Requisite.plopp(kesselbild, Vector2(0.7, 1.3), 0.8)
		kesselbild.pivot_offset = Vector2(250, 430)
	else: # kippt langsam zur Seite
		var tw := kesselbild.create_tween()
		tw.tween_property(kesselbild, "rotation", 0.2, 1.4).set_delay(0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Alle Arten aus dem Topf, links und rechts, die stärksten innen
func _ensemble() -> void:
	var arten: Array[int] = []
	for i in Sim.ALL_KINDS:
		if sim.count[i] > 0:
			arten.append(i)
	arten.sort_custom(func(a: int, b: int) -> bool: return _rang(a) > _rang(b))
	if arten.is_empty():
		return
	var je := ceili(arten.size() / 2.0)
	var weit := minf(125.0, 335.0 / je)
	for n in arten.size():
		var links := n % 2 == 0
		var x := 640.0 + (-1.0 if links else 1.0) * (178.0 + weit * 0.5 + weit * (n / 2))
		var p := _puppe("figuren/" + World.TROOP[arten[n]], Vector2(x, 604.0 + 26.0 * (n / 2 % 2)), 1.15, not links, 0.35 + 0.1 * n)
		if hud.klein.visible: # zu klein zum Lesen
			continue
		var l := Ui.shadow(Ui.title(p, Sim.T_NAMES[arten[n]], 20, Color("fff3d0")), 7)
		Requisite.passend(l, 20, weit - 6.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(weit, 26)
		l.position = Vector2(-weit * 0.5, 6)

func _rang(i: int) -> int:
	return 100 + i if i >= Sim.KINDS else sim.level[i] * 10 + sim.count[i]

## Wer den Kessel erledigt hat, tanzt um ihn herum. War es ein Boss, lacht er groß im Bild.
func _schurken() -> void:
	var r: Dictionary = sim.defeat_reason()
	var u := Sim.Unit.new()
	u.kind = r.kind if r.kind != Sim.NEST else Sim.SCHLAEGER
	if Sim.is_boss(u.kind):
		var star := Titel.Star.new()
		star.lade(Programm.boss_bild(sim, sim.boss_kinds().find(u.kind)))
		star.pose = 1
		star.position = Vector2(1500, 610)
		star.scale = Vector2(-0.95, 0.95)
		feld.add_child(star)
		star.create_tween().tween_property(star, "position:x", 1010.0, 0.5).set_delay(0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		u.kind = Sim.SCHLAEGER
	var n := world._name_of(u, true)
	var orte: Array[Vector2] = [Vector2(400, 618), Vector2(290, 588), Vector2(195, 628), Vector2(890, 618), Vector2(1000, 588), Vector2(1095, 628)]
	for i in (3 if feld.get_child(-1) is Titel.Star else 6):
		_puppe(n, orte[i], 1.35, i >= 3, 0.5 + 0.12 * i)

func _puppe(n: String, wo: Vector2, gross: float, links: bool, warte: float) -> Puppe:
	var p := Puppe.new(n, gross, links)
	p.position = wo
	feld.add_child(p)
	truppe.append(p)
	p.auftritt(warte)
	return p

# ---------------------------------------------------------------- Teile der Bühne

## Eine Figur aus dem Spiel, flach auf der Bühne. Fußpunkt ist position.
class Puppe extends Control:
	var f := AnimatedSprite2D.new()
	var maß := 1.0
	func _init(n: String, gross: float, links: bool) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		if Figur.liste.is_empty():
			Figur.liste = JSON.parse_string(FileAccess.get_file_as_string("res://stil/uebersicht.json"))
		var m: Dictionary = Figur.liste[n]
		maß = gross * float(m.get("faktor", 1.0))
		f.sprite_frames = load("res://stil/%s.tres" % n)
		f.centered = false
		f.flip_h = links
		var fx: float = m.fuss[0]
		f.offset = Vector2(-(m.bild[0] - fx) if links else -fx, -float(m.fuss[1]))
		f.scale = Vector2.ONE * maß
		f.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(f)
		f.play("warten" if f.sprite_frames.has_animation("warten") else f.sprite_frames.get_animation_names()[0])
		f.frame = randi() % 6
	func _draw() -> void: # Schatten
		Requisite.flaeche(Requisite.oval(Vector2.ZERO, Vector2(46, 10) * maß), Color(INK, 0.35))
		Requisite.raus(self)
	func auftritt(warte: float) -> void:
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(warte)
		tw.tween_property(self, "modulate:a", 1.0, 0.04)
		tw.tween_callback(hupf.bind(46.0))
	func hupf(hoch: float) -> void:
		if modulate.a < 1.0:
			return
		var tw := create_tween()
		f.scale = Vector2(1.12, 0.88) * maß
		tw.tween_property(f, "position:y", -hoch, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(f, "scale", Vector2(0.94, 1.08) * maß, 0.1)
		tw.tween_property(f, "position:y", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(f, "scale", Vector2.ONE * maß, 0.08)

## Rückwand mit Strahlen oder Scheinwerfer, davor der Bretterboden
class Rueckwand extends Control:
	var himmel: Color
	var sieg: bool
	var sud: Color
	func _init(c: Color, s: bool, suppe: Color) -> void:
		sud = suppe
		himmel = c if s else c.lerp(Color("2a262e"), 0.8)
		sieg = s
		mouse_filter = MOUSE_FILTER_IGNORE
		if s:
			add_to_group(Requisite.LEBT)
	func _draw() -> void:
		var alles := Rect2(-900, -400, 3080, BUEHNE + 400.0)
		Requisite.kasten(alles, himmel)
		var m := Vector2(640, 330)
		if sieg:
			var n := 16
			for i in n:
				var g := TAU * i / n + Requisite.bild * 0.012
				Requisite.schnitt(Requisite.ecken(alles), PackedVector2Array([m, m + Vector2.from_angle(g) * 2400.0, m + Vector2.from_angle(g + PI / n) * 2400.0]), himmel.lightened(0.2))
			for i in 3:
				Requisite.flaeche(Requisite.oval(m, Vector2.ONE * (262.0 - i * 34.0), 90), [himmel.lightened(0.32), Color("ffe9a8"), Color("fff6d4")][i])
		var holz := Color("a8713f") if sieg else Color("5a4a48")
		Requisite.kasten(Rect2(-900, BUEHNE, 3080, 700), holz)
		for i in 7: # Bretter laufen auf die Mitte zu
			var x := (i - 3) * 150.0
			Requisite.strecke(Vector2(640 + x, BUEHNE), Vector2(640 + x * 2.1, 1000), holz.darkened(0.28), 3.0)
		for s: float in [-1.0, 1.0]:
			for i in 5:
				var x := s * (600.0 + i * 150.0)
				Requisite.strecke(Vector2(640 + x, BUEHNE), Vector2(640 + x * 2.1, 1000), holz.darkened(0.28), 3.0)
		Requisite.strecke(Vector2(-900, BUEHNE), Vector2(2180, BUEHNE), INK, 5.0)
		if not sieg: # Lichtkegel von oben
			var licht := Color("f3e6bd")
			Requisite.flaeche(PackedVector2Array([Vector2(596, -400), Vector2(684, -400), Vector2(930, 606), Vector2(350, 606)]), Color(licht, 0.16))
			Requisite.flaeche(Requisite.oval(Vector2(640, 606), Vector2(290, 52), 40), Color(licht, 0.45))
			var rand := []
			for i in 11:
				var q := Vector2(700, 618) + Vector2.from_angle(TAU * i / 11.0) * Vector2(170, 25) * (1.0 + 0.24 * Requisite.unruhe(i, 4))
				rand.append_array([q.x, q.y])
			Requisite.form(Requisite.weich(rand, Vector2.ONE), sud, 3.0, 2, 0.14)
		else:
			Requisite.flaeche(Requisite.oval(Vector2(640, 600), Vector2(150, 24), 32), Color(INK, 0.35))
		Requisite.raus(self)

## Samtvorhang an den Seiten und oben, dazu die Rampenlichter
class Vorhang extends Control:
	var sieg: bool
	func _init(s: bool) -> void:
		sieg = s
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := SAMT if sieg else SAMT.lerp(Color("3a343c"), 0.72)
		for s: float in [-1.0, 1.0]:
			var p := PackedVector2Array()
			for q: Vector2 in [Vector2(1500, -60), Vector2(500, -60), Vector2(545, 170), Vector2(618, 300), Vector2(578, 420), Vector2(592, 660), Vector2(1500, 660)]:
				p.append(Vector2(640 + s * q.x, q.y))
			var rund := PackedVector2Array([p[0], p[1]])
			for i in range(1, 5):
				for k in 8:
					rund.append(p[i].cubic_interpolate(p[i + 1], p[i - 1], p[mini(i + 2, 5)], (k + 1) / 8.0))
			rund.append(p[6])
			if s > 0.0:
				rund.reverse()
			Requisite.form(rund, c, 4.0, 3, 0.0)
			for i in 6: # Falten
				var x := 584.0 + i * 60.0 + i * i * 9.0
				Requisite.linie(PackedVector2Array([Vector2(640 + s * x, -50), Vector2(640 + s * (x + 22), 180), Vector2(640 + s * (x + 44), 300), Vector2(640 + s * (x + 16), 430), Vector2(640 + s * (x + 20), 655)]), c.darkened(0.3), 6.0)
			Requisite.form(Requisite.eckig(Rect2(640 + s * 618 - 26, 288, 52, 24), 8.0), Color("ffc93a") if sieg else Color("8c8478"), 3.0, 1)
		var bogen := PackedVector2Array([Vector2(-900, -300), Vector2(2180, -300)])
		for i in 15: # Schabracke
			var x := 2180.0 - i * 220.0
			for k in 9:
				var u := k / 8.0
				bogen.append(Vector2(x - u * 220.0, 14.0 + sin(u * PI) * 40.0))
		Requisite.form(bogen, c.lightened(0.06), 4.0, 5, 0.12)
		for i in 9: # Rampenlichter
			var m := Vector2(80 + i * 140, 700)
			if sieg:
				Requisite.punkt(m + Vector2(0, -12), 30.0, Color(1.0, 0.9, 0.5, 0.25))
			Requisite.form(Requisite.oval(m, Vector2(34, 24)), Color("ffd76a") if sieg else Color("6a625e"), 3.0, i)
			Requisite.form(PackedVector2Array([m + Vector2(-44, 4), m + Vector2(44, 4), m + Vector2(36, 60), m + Vector2(-36, 60)]), Color("5a4634"), 3.0, i)
		Requisite.raus(self)

## Sieg: Konfetti und Blumen aus dem Publikum. Niederlage: Tropfen von der Decke.
class Schnipsel extends Control:
	var sieg: bool
	var farbe: Color
	var t := 0.0
	var bild := -1
	func _init(s: bool, c: Color) -> void:
		sieg = s
		farbe = c
		mouse_filter = MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		t += delta
		if int(t * 24.0) != bild:
			bild = int(t * 24.0)
			queue_redraw()
	func _draw() -> void:
		for i in (64 if sieg else 7):
			var a := Requisite.unruhe(i, 1)
			var b := Requisite.unruhe(i, 2)
			if sieg:
				var weg := t * (120.0 + 50.0 * b) - (b + 1.0) * 330.0
				if weg < 0.0:
					continue
				var p := Vector2(640 + a * 760.0 + sin(t * 2.0 + i) * 24.0, fposmod(weg, 800.0) - 40.0)
				Requisite.lage = Transform2D(t * (2.0 + a) + i, p)
				Requisite.kasten(Rect2(-7, -4 * absf(cos(t * 5.0 + i)) - 1.0, 14, 8 * absf(cos(t * 5.0 + i)) + 2.0), World.DROPS[i % 5])
			else:
				var u := fposmod(t * 0.55 + (a + 1.0) * 0.5, 1.0)
				var p := Vector2(700 + b * 130.0, lerpf(60.0, 612.0, u * u))
				Requisite.flaeche(Requisite.oval(p, Vector2(4.5, 9.0), 12), farbe)
		Requisite.lage = Transform2D.IDENTITY
		Requisite.raus(self)
