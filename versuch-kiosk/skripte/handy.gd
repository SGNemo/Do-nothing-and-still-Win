class_name Handy
extends Control
## Das Handy unten rechts ist die ganze Anzeige: Es zeigt, was wen auslöst, und meldet sich mit einer Wahl.
## Es hält das Spiel nie an.

const NAME: Array[String] = ["Gewitter-App", "Silvesterrakete", "Kopfhörer", "Mähroboter", "Taschenlampe"]
const NEU: Array[String] = ["Blitze springen von Zombie zu Zombie.", "Explodiert dort, wo es eng wird.", "Der Bass drückt alle weg.", "Zwei Mäher drehen Runden um dich.", "Ein Strahl geht durch alle durch."]
const WER: Array[String] = ["Blitz-Tote", "Raketen-Tote", "Bass-Tote", "Mäher-Tote", "Strahl-Tote"]
const TUT: Array[String] = ["schickt Blitze weiter.", "explodiert.", "wummert los.", "wird zum Mähroboter.", "schießt einen Strahl ab."]
const MEHR: Array[String] = ["Blitze springen zweimal öfter.", "Explosionen werden viel größer.", "Die Bässe reichen viel weiter.", "Überall ein Mähroboter mehr.", "Überall ein Strahl mehr."]
const GRUSS: Array[String] = ["Nimm noch was mit!", "Und?", "Bist du bald da?", "Was dauert da so lange?", "Hörst du das auch?", "Bring Milch mit!", "Ist was draußen?", "Fast da, oder?"]

var s: Sim
var schrift: FontVariation; var fett: FontVariation
var z: Texture2D; var becher := 100.0
var auf := 0.0; var beben := 0.0; var warte := 0.0
var maus := -1; var taste := 0
var karten: Array[Rect2] = []
var gedrueckt := -1; var druck := 0.0; var letzte: Array = []
var kreis_puls := 0.0
var angezeigt := 0.0
var uhrzeit := 0.0
var pause := false
var knoepfe := {}            # Name -> Fläche
var klang: Klang
var rekord := 0
signal befehl(name: String)

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	schrift = _schrift(500); fett = _schrift(650); z = load("res://bild/zeichen.png")

func _schrift(w: int) -> FontVariation:
	var f := FontVariation.new(); f.base_font = load("res://bild/fredoka.ttf"); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}; return f

func text_karte(c: Dictionary) -> String:
	match c.art:
		"neu": return NEU[c.a]
		"mehr": return MEHR[c.a]
	var k: int = c.a * 5 + c.b
	var n: int = Sim.JEDER[c.b]
	if s.pfeile.has(k): n = maxi(1, s.pfeile[k][0] / 2)
	return ("Jeder %d. %s " % [n, WER[c.a]] if n > 1 else "Jeder %s " % WER[c.a]) + TUT[c.b]

func titel_karte(c: Dictionary) -> String:
	if c.art == "neu": return NAME[c.a]
	if c.art == "mehr": return NAME[c.a]
	return ""

func waehle(k: int) -> void:
	if k < 0 or k >= s.angebot.size() or gedrueckt >= 0 or auf < .5: return
	gedrueckt = k; druck = 0.0; _ton("tipp", -10.0)

func _process(d: float) -> void:
	uhrzeit += d
	if s == null: return
	var will := 1.0 if not s.angebot.is_empty() else 0.0
	if will > 0.0 and letzte != s.angebot: letzte = s.angebot; beben = 1.0; warte = 0.0; _ton("summen", -20.0)
	warte += d
	if warte > 9.0: warte = 0.0; beben = .6
	beben = maxf(0.0, beben - d * 1.5)
	auf = move_toward(auf, will, d * 4.0)
	becher = lerpf(becher, s.kaffee, 1.0 - exp(-d * 6.0))
	angezeigt = lerpf(angezeigt, s.tote, 1.0 - exp(-d * 9.0))
	kreis_puls = maxf(0.0, kreis_puls - d * .35)
	if gedrueckt >= 0:
		druck += d * 5.0
		if druck >= 1.0:
			var vor := _kreise(); s.nimm(gedrueckt); gedrueckt = -1
			if _kreise() > vor: kreis_puls = 1.0; _ton("kreis", -9.0)
	var m := get_local_mouse_position(); maus = -1
	for i in karten.size():
		if karten[i].has_point(m): maus = i
	queue_redraw()

func _kreise() -> int:
	var n := 0
	for k in s.pfeile: n += 1 if s.pfeile[k][3] else 0
	return n

func neu(sim: Sim) -> void:
	s = sim; letzte = []; becher = 100.0; angezeigt = 0.0; auf = 0.0; gedrueckt = -1; kreis_puls = 0.0

func _ton(n: String, db: float) -> void:
	if klang: klang.eins(n, db)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for n in knoepfe:
			if knoepfe[n].has_point(e.position): _ton("tipp", -10.0); befehl.emit(n); return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in karten.size():
			if karten[i].has_point(e.position): waehle(i)
	if e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_1 and e.keycode <= KEY_3: waehle(e.keycode - KEY_1)

# ---- Zeichenhilfen
func _k(r: Rect2, c: Color, rund: float, rand := 0.0, rc := Color.BLACK, schatten := 0.0) -> void:
	var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(int(rund)); b.corner_detail = 10
	if rand > 0.0: b.set_border_width_all(int(rand)); b.border_color = rc
	if schatten > 0.0: b.shadow_color = Color(0, 0, .04, .45); b.shadow_size = int(schatten); b.shadow_offset = Vector2(0, schatten * .35)
	draw_style_box(b, r)
func _t(p: Vector2, t: String, g: int, c: Color, f: Font = null, a := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(f if f else schrift, p, t, a, w, g, c)
func _z(p: Vector2, i: int, g: float, c := Color.WHITE) -> void:
	draw_texture_rect_region(z, Rect2(p - Vector2(g, g) * .5, Vector2(g, g)), Rect2(i * 128, 0, 128, 128), c)
func _pfeil(a: Vector2, b: Vector2, c: Color, w: float) -> void:
	var r := (b - a).normalized(); var sp := b - r * w * 2.2
	draw_line(a, sp, c, w, true); draw_colored_polygon(PackedVector2Array([b, sp + r.orthogonal() * w * 1.7, sp - r.orthogonal() * w * 1.7]), c)

func _draw() -> void:
	if s == null: return
	var gr := get_viewport_rect().size
	knoepfe.clear()
	_weg(gr); _becher(Vector2(92, gr.y - 92))
	if s.ende == 0: _telefon(gr)
	if s.zeit < 9.0 and s.ende == 0: _titel(gr)
	if s.nachher > 1.6: _schluss(gr, clampf((s.nachher - 1.6) * 2.0, 0, 1))
	if pause: _pause(gr)

func _weg(gr: Vector2) -> void:
	var l := 640.0; var x := gr.x * .5 - l * .5; var y := 44.0; var a := clampf(s.weg / Sim.WEG, 0, 1)
	_k(Rect2(x - 26, y - 25, l + 118, 50), Color(.05, .06, .14, .72), 25)
	draw_line(Vector2(x, y), Vector2(x + l, y), Color(.32, .36, .55), 6, true)
	draw_line(Vector2(x, y), Vector2(x + l * a, y), Color(1, .80, .36), 6, true)
	for i in Sim.WAHLEN.size():
		var p := Vector2(x + l * Sim.WAHLEN[i] / Sim.WEG, y); draw_circle(p, 6, Color(1, .80, .36) if s.gewaehlt > i else Color(.45, .50, .72), true, -1, true)
	var kopf := Vector2(x + l * a, y); draw_circle(kopf, 15, Color(.055, .06, .13), true, -1, true); draw_circle(kopf, 11, Color(1, .72, .16), true, -1, true)
	_t(Vector2(x + l + 14, y + 9), "Kiosk", 25, Color(1, .62, .74), fett)
	_t(Vector2(40, 54), _zahl(int(round(angezeigt))), 34, Color(1, 1, 1, .92), fett)
	_t(Vector2(40, 80), "Zombies erledigt" if s.tote != 1 else "Zombie erledigt", 19, Color(.72, .78, 1, .85))

func _zahl(n: int) -> String:
	var t := str(n); var r := ""
	while t.length() > 3: r = "." + t.right(3) + r; t = t.left(t.length() - 3)
	return t + r

func _becher(p: Vector2) -> void:
	# Kaffee ist sein Leben: Wer ihn anrempelt, verschüttet ihn
	var rot := clampf(1.0 - becher / 30.0, 0, 1); var w := sin(uhrzeit * 22.0) * 3.0 if s.angreifer > 0 else 0.0
	draw_set_transform(p + Vector2(w, 0), w * .02, Vector2.ONE * 1.12)
	var aus := Color(.055, .06, .13)
	draw_colored_polygon(PackedVector2Array([Vector2(-41, -46), Vector2(41, -46), Vector2(32, 56), Vector2(-32, 56)]), aus)
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -40), Vector2(34, -40), Vector2(26, 50), Vector2(-26, 50)]), Color(.97, .96, .92).lerp(Color(1, .6, .55), rot * (.5 + .5 * sin(uhrzeit * 7.0))))
	var h := 84.0 * becher / 100.0; var y := 48.0 - h; var b := lerpf(24.0, 33.0, h / 90.0)
	if h > 7.0: draw_colored_polygon(PackedVector2Array([Vector2(-b, y), Vector2(-b * .3, y + sin(uhrzeit * 3.0) * 2.0), Vector2(b * .4, y - sin(uhrzeit * 3.0) * 2.0), Vector2(b, y), Vector2(24, 48), Vector2(-24, 48)]), Color(.50, .30, .18))
	_k(Rect2(-46, -58, 92, 17), Color(.27, .24, .32), 6, 4, aus)
	draw_set_transform(Vector2.ZERO)
	_t(p + Vector2(62, 14), "Kaffee", 21, Color(.80, .84, 1, .9))

func _telefon(gr: Vector2) -> void:
	var e := 1.0 - pow(1.0 - auf, 3.0)
	var g := Vector2(lerpf(272, 470, e), lerpf(318, 772, e))
	var p := gr - g - Vector2(34, 30) + Vector2(sin(uhrzeit * 55.0) * 6.0 * beben, 0)
	_k(Rect2(p, g), Color(.08, .09, .17), 40, 5, Color(.24, .27, .42), 22)
	var i := Rect2(p + Vector2(15, 15), g - Vector2(30, 30))
	_k(i, Color(.115, .13, .25), 28)
	_k(Rect2(p.x + g.x * .5 - 36, p.y + 21, 72, 8), Color(.06, .07, .13), 4)
	var nh := minf(g.y - 40, lerpf(262, 214, e))
	_netz(Vector2(p.x + g.x * .5, p.y + 40 + nh * .5), nh * .36 * Vector2(.92 + .6 * e, 1.0), lerpf(58, 54, e))
	karten.clear()
	if e < .6 or s.angebot.is_empty(): return
	var al := (e - .6) / .4
	var y := p.y + 262
	var tipp := false
	for c in s.angebot: tipp = tipp or (c.art == "pfeil" and s.kreis_mit(c.a, c.b) and _kreise() == 0)
	if tipp: _t(Vector2(i.position.x + 18, y), "Im Kreis zündet alles viermal so oft!", 22, Color(1, .82, .4, al), fett)
	else: _t(Vector2(i.position.x + 18, y), "Mia: " + GRUSS[mini(s.gewaehlt, 7)], 22, Color(.70, .76, 1, al), schrift)
	y += 16
	for k in s.angebot.size():
		var r := Rect2(i.position.x + 12, y + k * 152, i.size.x - 24, 142)
		karten.append(r); _karte(r, s.angebot[k], k, al)

func _karte(r: Rect2, c: Dictionary, nr: int, al: float) -> void:
	var f := Bild.FARBE[c.b if c.art == "pfeil" else c.a]; var an := maus == nr
	var zu: bool = c.art == "pfeil" and s.kreis_mit(c.a, c.b) and not s.im_kreis(c.a, c.b)
	if gedrueckt == nr: r = r.grow(-6.0 * sin(druck * PI))
	elif gedrueckt >= 0: al *= 1.0 - druck
	if zu: _k(r.grow(5), Color(1, .80, .30, (.35 + .25 * sin(uhrzeit * 4.0)) * al), 24)
	_k(r, Color(.20, .225, .40, al).lerp(Color(.29, .32, .55, al), 1.0 if an else 0.0), 20, 3.0, Color(f.r, f.g, f.b, al * (1.0 if an else .55)))
	var w := Color(1, 1, 1, al); var m := r.position + Vector2(56, 46)
	if c.art == "pfeil":
		_z(m, c.a, 66, w); _pfeil(m + Vector2(42, 0), m + Vector2(82, 0), Color(1, .9, .7, al), 7); _z(m + Vector2(124, 0), c.b, 66, w)
		if zu: _marke(r, "Kreis!", Color(1, .80, .30, al))
		elif s.hat[c.b] == 0: _marke(r, "neu", Color(.55, .85, 1, al))
		elif s.pfeile.has(c.a * 5 + c.b): _marke(r, "öfter", Color(.7, 1, .65, al))
	else:
		_z(m, c.a, 72, w); _t(m + Vector2(48, 11), titel_karte(c), 29, w, fett)
		if c.art == "mehr": _marke(r, "stärker", Color(.7, 1, .65, al))
	var t := text_karte(c)
	draw_multiline_string(schrift, r.position + Vector2(20, 104), t, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34, 22, 2, Color(.90, .93, 1, al))
	_t(r.position + Vector2(r.size.x - 26, r.size.y - 12), str(nr + 1), 18, Color(.6, .66, .9, al * .8), fett)

func _marke(r: Rect2, t: String, c: Color) -> void:
	var b := fett.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 24
	_k(Rect2(r.end.x - b - 12, r.position.y + 12, b, 30), c, 15); _t(Vector2(r.end.x - b, r.position.y + 34), t, 20, Color(.07, .08, .16, c.a), fett)

func _netz(m: Vector2, r: Vector2, g: float) -> void:
	# Wer löst wen aus? Pfeile im geschlossenen Kreis leuchten
	var o: Array[Vector2] = []
	for i in 5: o.append(m + Vector2(sin(TAU * i / 5.0) * r.x * 1.12, -cos(TAU * i / 5.0) * r.y + 8))
	if s.genommen.is_empty(): _t(m + Vector2(-200, 10), "Was nimmst du mit?" if auf > .5 else "", 32, Color(.85, .9, 1), fett, HORIZONTAL_ALIGNMENT_CENTER, 400); return
	for k in s.pfeile:
		var a := o[k / 5]; var b := o[k % 5]; var zu: bool = s.pfeile[k][3]; var q := (b - a).normalized(); var sei := q.orthogonal() * (7.0 if s.pfeile.has((k % 5) * 5 + k / 5) else 0.0)
		a += q * g * .56 + sei; b -= q * g * .56 - sei
		var c := Color(1, .80, .34) if zu else Color(.42, .48, .72)
		if zu:
			draw_line(a, b, Color(1, .7, .2, .16 + .3 * kreis_puls), 18, true)
		_pfeil(a, b, c, 5.0 if zu else 4.0)
		if zu:
			for j in 2: draw_circle(a.lerp(b, fmod(uhrzeit * 1.4 + j * .5, 1.0)), 5.0, Color(1, 1, .85), true, -1, true)
	for i in 5:
		var da: bool = s.hat[i] > 0
		draw_circle(o[i], g * .56, Color(.19, .215, .38) if da else Color(.14, .16, .29), true, -1, true)
		_z(o[i], i, g * .86, Color.WHITE if da else Color(.25, .3, .5, .35))
		for j in s.hat[i] - 1: draw_circle(o[i] + Vector2((j - (s.hat[i] - 2) * .5) * 11, g * .56), 4.5, Bild.FARBE[i], true, -1, true)

func _titel(gr: Vector2) -> void:
	var a := clampf(s.zeit * 1.2, 0, 1) * clampf((9.0 - s.zeit) * .8, 0, 1)
	_t(Vector2(0, 205), "Nur kurz zum Kiosk", 84, Color(1, .97, .9, a), fett, HORIZONTAL_ALIGNMENT_CENTER, gr.x)
	_t(Vector2(0, 254), "Er läuft allein. Du entscheidest nur, was er dabeihat.", 29, Color(.78, .84, 1, a), schrift, HORIZONTAL_ALIGNMENT_CENTER, gr.x)

func _knopf(r: Rect2, name: String, t: String, a := 1.0, gold := true) -> void:
	knoepfe[name] = r; var an := r.has_point(get_local_mouse_position())
	_k(r, (Color(1, .80, .34, a) if gold else Color(.24, .27, .46, a)).lightened(.15 if an else 0.0), 18)
	_t(Vector2(r.position.x, r.position.y + r.size.y * .5 + 10), t, 28, Color(.08, .09, .18, a) if gold else Color(.92, .95, 1, a), fett, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func _schluss(gr: Vector2, a: float) -> void:
	var g := Vector2(1040, 440); var p := Vector2((gr.x - g.x) * .5, gr.y - g.y - 40 + (1.0 - a) * 50)
	_k(Rect2(p, g), Color(.085, .10, .20, .93 * a), 34, 4, Color(.27, .31, .50, a), 24)
	var da := s.ende == 1
	_t(p + Vector2(48, 78), "Angekommen!" if da else "Kaffee leer.", 54, Color(1, .82, .4, a) if da else Color(1, .62, .55, a), fett)
	_t(p + Vector2(48, 122), "Mia: „Ach, hat sich erledigt. Wir haben noch Milch.“" if da else "Die wollten nur den Kaffee. Er geht wieder heim.", 24, Color(.76, .82, 1, a))
	_t(p + Vector2(48, 212), _zahl(s.tote), 60, Color(1, 1, 1, a), fett)
	_t(p + Vector2(50, 244), "Zombies erledigt" + (", dein Rekord" if s.tote >= rekord else "   ·   Rekord " + _zahl(rekord)), 23, Color(.72, .78, 1, a))
	var w := int(s.weg / Sim.WEG * 100.0)
	_t(p + Vector2(50, 292), "%d %% vom Weg geschafft" % w if not da else "Der ganze Weg, %d %% Kaffee übrig" % int(s.kaffee), 23, Color(.72, .78, 1, a))
	_knopf(Rect2(p + Vector2(48, 334), Vector2(270, 66)), "neu", "Noch mal", a)
	if a >= 1.0: _netz(p + Vector2(800, 218), Vector2(140, 130), 74)

func _pause(gr: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, gr), Color(.02, .03, .08, .6))
	var p := gr * .5 - Vector2(210, 235)
	_k(Rect2(p, Vector2(420, 470)), Color(.085, .10, .20, .97), 34, 4, Color(.27, .31, .50), 24)
	_t(p + Vector2(0, 66), "Pause", 44, Color(1, .97, .9), fett, HORIZONTAL_ALIGNMENT_CENTER, 420)
	var i := 0
	for k in [["weiter", "Weiter"], ["neu", "Neuer Spaziergang"], ["ton", "Ton: aus" if klang and klang.stumm else "Ton: an"], ["fenster", "Vollbild oder Fenster"], ["ende", "Beenden"]]:
		_knopf(Rect2(p + Vector2(40, 96 + i * 71), Vector2(340, 60)), k[0], k[1], 1.0, i == 0); i += 1
