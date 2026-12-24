class_name Titel
extends Control
## Zwischentitel und Bossvorstellungen. Nur Darstellung.
## Zwischentitel: eine Tafel fällt an zwei Seilen ins Bild, der Kampf läuft weiter.
## Bossvorstellung: ein Filmstreifen mit dem Boss in groß. So lange steht das Spiel (`haelt`), die Musik läuft weiter.
## Beim ersten Mal ausführlich, danach kurz. Ein Klick kürzt ab. Gezeichnet wird auf 1280 x 720, `feld` passt das ans Fenster an.

const LANG := 2.7 # Sekunden für einen Boss, den man noch nicht kennt
const KURZ := 1.5
const TAFEL := Vector2(2.6, 1.5) # Zwischentitel: mit Spruch, ohne
const PAPIER := Color("f6ebd2")
const INK := Color("1a1218")
## Sprüche unter dem Namen einer besonderen Welle, je Welt
const SPRUCH: Array = [
	{Sim.W_GOLD: "Wo Gold steht, steht auch jemand davor.", Sim.W_TOTE: "Frisch ausgebuddelt und bester Laune.", Sim.W_BRUT: "Da klopft etwas von innen.",
		Sim.W_RING: "Ausgerechnet der Kessel.", Sim.W_ALLES: "Wer hat die denn alle eingeladen?", Sim.W_RUHE: "Hörst du das? Eben."},
	{Sim.W_GOLD: "Festhalten, was nicht festgenagelt ist.", Sim.W_RING: "Links Ärger, rechts auch.", Sim.W_ALLES: "Platz nehmen. Oder in Deckung gehen.", Sim.W_RUHE: "Fünf Minuten für die Kehle."},
	{Sim.W_GOLD: "Ein Schloss. Keine Zeugen.", Sim.W_RING: "Kommen Sie mit erhobenen Henkeln heraus!", Sim.W_ALLES: "Heute hat niemand ein Alibi.", Sim.W_RUHE: "Selbst die Motten flüstern."}]
## Bilder dazu, sonst der Hut der Frage
const BILD: Array = [
	{Sim.W_GEMISCHT: "#figuren/gegner-tintenteufel", Sim.W_GOLD: "kiste", Sim.W_TOTE: "#figuren/auferstanden-tintenteufel", Sim.W_BRUT: "#figuren/gegner-fliegeauge", Sim.W_RING: "#figuren/gegner-tintenfass", Sim.W_ALLES: "#figuren/gegner-koloss"},
	{Sim.W_GEMISCHT: "#figuren/gegner-western-kaktus", Sim.W_GOLD: "kiste", Sim.W_RING: "#figuren/gegner-western-reiter", Sim.W_ALLES: "#figuren/gegner-western-pulverfass"},
	{Sim.W_GEMISCHT: "#figuren/gegner-krimi-langfinger", Sim.W_GOLD: "kiste", Sim.W_RING: "#figuren/gegner-krimi-ganove", Sim.W_ALLES: "#figuren/gegner-krimi-motte"}]
## Reihenfolge wie Ui.BOSS_PIC: [Spruch, Farbe]
const ROLLE: Array = [
	["Rührt gern. Fragt nie.", Color("cf6a4c")], ["Hält dicht. Vor allem dich.", Color("5f86a6")], ["Kommt hungrig. Geht nie.", Color("93588f")],
	["Zieht um zwölf. Isst um eins.", Color("dc9440")], ["Nimmt gern das letzte Stück. Vom Zug.", Color("6a9a6c")], ["Hat Vorfahrt. Findet er.", Color("b5533f")],
	["Niemand hat ihn je gesehen. Ungünstig.", Color("4d5688")],
	["Isst nur Helles. Nie satt.", Color("a8874a")], ["Verhaftet erst. Fragt später.", Color("5b7a74")]]
## Titel des zweiten und dritten Akts und der Zugaben, je Welt
const AKT: Array = [
	["Gewitter im Moor", "Mitternacht vor dem Schloss", "Es wird ja doch noch hell."],
	["Sandsturm in der Geisterstadt", "Nacht an der Silbermine", "Neuer Morgen, neuer Ärger."],
	["Regen im Kinoviertel", "Nebel am Hafen", "Der Fall wird neu aufgerollt."]]

static var oft := {} # was seit dem Start des Spiels schon zu sehen war

var haelt := false
var hud: Hud
var feld := Control.new()
var schleier := ColorRect.new()
var tafel: Requisite.Tafel
var bilder: Array[Icon] = []
var name_: Label
var spruch: Label
var streifen := Streifen.new()
var star := Star.new()
var kopf: Label
var boss_name: Label
var rolle: Label
var tw: Tween
var btw: Tween

func _init(h: Hud) -> void:
	hud = h

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Ui.theme()
	schleier.color = Color(0.1, 0.07, 0.09, 0.5)
	schleier.set_anchors_preset(PRESET_FULL_RECT)
	schleier.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(schleier)
	feld.size = Vector2(1280, 720)
	feld.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(feld)
	resized.connect(_passen)
	# Boss
	feld.add_child(streifen)
	feld.add_child(star)
	var v := Ui.rows(feld, 4)
	v.position = Vector2(620, 262)
	v.size = Vector2(600, 200)
	v.rotation = Streifen.SCHIEF
	v.name = "worte"
	kopf = Ui.shadow(Ui.title(v, "", 30, PAPIER), 9)
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name = Ui.shadow(Ui.title(v, "", 84, PAPIER), 14)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rolle = Ui.shadow(Ui.block(v, "", 24, PAPIER, 600), 9)
	_boss_weg()
	# Zwischentitel
	tafel = Requisite.Tafel.new(Vector4(30, 12, 30, 14))
	tafel.farbe = Color("2a2026")
	tafel.zier = Color("e6c987")
	tafel.hohl = true
	tafel.rad = 13.0
	tafel.schnur = 60.0
	feld.add_child(tafel)
	var h := Ui.line(tafel, 14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	bilder.append(Icon.make("kiste", 74))
	h.add_child(bilder[0])
	var w := Ui.rows(h, -2)
	w.size_flags_vertical = SIZE_SHRINK_CENTER
	name_ = Ui.title(w, "", 40, PAPIER)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spruch = Ui.label(w, "", 19, Color("e6c987"))
	spruch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bilder.append(Icon.make("kiste", 74))
	h.add_child(bilder[1])
	bilder[1].offset_transform_enabled = true # schaut nach innen
	bilder[1].offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	bilder[1].offset_transform_scale = Vector2(-1, 1)
	tafel.hide()
	_passen()

func _passen() -> void:
	var k := minf(size.x / 1280.0, size.y / 720.0)
	feld.scale = Vector2.ONE * k
	feld.position = (size - feld.size * k) * 0.5

func weg() -> void:
	for t: Tween in [tw, btw]:
		if t != null:
			t.kill()
	tafel.hide()
	_boss_weg()

static func welt(sim: Sim) -> int:
	return 1 if sim.welt() == "western" else 2 if sim.welt() == "krimi" else 0

# ---------------------------------------------------------------- Zwischentitel

## Neue Welle. Besondere bekommen beim ersten Mal einen Spruch, die übrigen nur Namen und Hut.
func welle(sim: Sim, tempo := 1.0) -> void:
	var danach: int = sim.wave_kinds[sim.wave + 1] if sim.wave + 1 < sim.wave_kinds.size() else -1
	if danach >= Sim.W_BOSS1 and danach <= Sim.W_BOSS3: # die großen Bilder schon jetzt holen, nicht erst beim Auftritt
		star.lade(Programm.boss_bild(sim, danach - Sim.W_BOSS1))
	var k := sim.wave_kinds[sim.wave]
	var was := "%d %d" % [welt(sim), k]
	var text: String = SPRUCH[welt(sim)].get(k, "")
	var neu: bool = text != "" and not oft.has(was)
	oft[was] = true
	if sim is Dammbruch and not sim.nackt and sim.art(sim.wave) == Dammbruch.MAUER: # jedes Mal: Reicht es?
		text = Kraftprobe.satz(sim)
		neu = true
	name_.text = sim.wave_name(k)
	spruch.text = text
	spruch.visible = neu
	var q := sim.fragen[sim.wave]
	var pic: String = "q%d" % q if q >= 0 and not SPRUCH[welt(sim)].has(k) else BILD[welt(sim)].get(k, "@topf-" + Meta.POTS[sim.pot].id)
	for i in bilder:
		i.kind = pic
		i.queue_redraw()
	tafel.modulate.a = 1.0
	tafel.show()
	tafel.reset_size()
	var gross := 1.0 if neu and not (sim is Dammbruch and sim.art(sim.wave) == Dammbruch.MAUER) else 0.88 if neu else 0.8
	if hud.klein.visible:
		gross *= 1.75
	tafel.scale = Vector2.ONE * gross
	tafel.pivot_offset = Vector2(tafel.size.x * 0.5, 0.0)
	tafel.position.x = 640.0 - tafel.size.x * 0.5
	var unten := 16.0 # dort, wo sonst das Schild mit der Welle hängt, das weicht so lange. Darunter läuft der Kessel
	tafel.position.y = -tafel.size.y * gross - 30.0
	tafel.rotation = 0.05
	if tw != null:
		tw.kill()
	tw = create_tween()
	tw.tween_property(tafel, "position:y", unten, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(tafel, "rotation", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval((TAFEL.x if neu else TAFEL.y) / tempo - 0.55)
	tw.tween_property(tafel, "position:y", -tafel.size.y * gross - 30.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(tafel.hide)

## Während der Kartenwahl wartet die Tafel, sonst hinge sie hinter den Karten und niemand läse sie.
func warte(an: bool) -> void:
	if tw == null or not tw.is_valid() or not tafel.visible or an == (tafel.modulate.a == 0.0):
		return
	tafel.modulate.a = 0.0 if an else 1.0
	if an:
		tw.pause()
	else:
		tw.play()

## Hängt gerade eine Tafel da? Dann ist das Schild mit der Welle nicht zu sehen.
func besetzt() -> bool:
	return tafel.visible

# ---------------------------------------------------------------- Bossvorstellung

func boss(sim: Sim, bekannt: bool, tempo := 1.0) -> void:
	if tw != null:
		tw.kill()
	tafel.hide()
	var nr := Programm.boss_bild(sim, sim.wave_kinds[sim.wave] - Sim.W_BOSS1)
	var dauer := (KURZ if bekannt or oft.has("boss%d" % nr) else LANG) / tempo
	oft["boss%d" % nr] = true
	streifen.farbe = ROLLE[nr][1]
	star.lade(nr)
	kopf.text = ["Es tritt auf:", "Und jetzt:", "Zum großen Finale:"][sim.bosses] if sim.bosses < 3 else "Auf vielfachen Wunsch:"
	if sim.welt() == "krimi" and sim.bosses == 2:
		kopf.text = "Der Hauptverdächtige:"
	boss_name.text = sim.wave_name(sim.wave_kinds[sim.wave])
	Requisite.passend(boss_name, 84, 590.0)
	rolle.text = ROLLE[nr][0]
	kopf.visible = not hud.klein.visible
	rolle.add_theme_font_size_override("font_size", 38 if hud.klein.visible else 24)
	haelt = true
	mouse_filter = MOUSE_FILTER_IGNORE if hud.klein.visible else MOUSE_FILTER_STOP
	schleier.show()
	streifen.show()
	star.show()
	var worte: Control = kopf.get_parent()
	worte.show()
	worte.pivot_offset = Vector2(300, 100)
	kopf.modulate.a = 0.0
	boss_name.modulate.a = 0.0
	rolle.modulate.a = 0.0
	schleier.modulate.a = 0.0
	streifen.weit = 0.0
	star.position = Vector2(-420, Star.BODEN)
	star.scale = Vector2.ONE
	star.pose = 0
	star.strahl = -1.0
	worte.position.x = 620.0
	if btw != null:
		btw.kill()
	btw = create_tween()
	btw.tween_property(schleier, "modulate:a", 1.0, 0.12)
	btw.parallel().tween_property(streifen, "weit", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	btw.parallel().tween_property(star, "position:x", Star.ORT, 0.34).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	btw.parallel().tween_property(star, "scale", Vector2(1.16, 0.86), 0.1).set_delay(0.3)
	btw.tween_property(star, "scale", Vector2.ONE, 0.1)
	btw.parallel().tween_property(kopf, "modulate:a", 1.0, 0.06)
	btw.tween_callback(func() -> void: # jetzt legt er los, und der Name knallt ins Bild
		star.pose = 1
		star.strahl = 0.0
		boss_name.modulate.a = 1.0
		Requisite.plopp(boss_name, Vector2(1.7, 1.7), 0.45)
		Requisite.plopp(star, Vector2(0.86, 1.2), 0.5)
		star.pivot_offset = Vector2.ZERO)
	btw.tween_interval(0.22)
	btw.tween_property(rolle, "modulate:a", 1.0, 0.08)
	btw.tween_interval(maxf(0.2, dauer - 1.18))
	btw.tween_callback(_boss_ab)

func _boss_ab() -> void:
	if btw != null:
		btw.kill()
	btw = create_tween()
	btw.tween_property(star, "position:x", 1700.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	btw.parallel().tween_property(kopf.get_parent(), "position:x", 1500.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	btw.parallel().tween_property(streifen, "weit", 2.0, 0.2).set_delay(0.12)
	btw.parallel().tween_property(schleier, "modulate:a", 0.0, 0.2).set_delay(0.1)
	btw.tween_callback(_boss_weg)

func _boss_weg() -> void:
	haelt = false
	mouse_filter = MOUSE_FILTER_IGNORE
	for c: CanvasItem in [schleier, streifen, star, kopf.get_parent()]:
		c.hide()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		kurz()

func kurz() -> void:
	if haelt and star.pose == 1:
		mouse_filter = MOUSE_FILTER_IGNORE
		_boss_ab()

## Schräger Filmstreifen quer durchs Bild, dahinter Strahlen. weit: 0 noch nicht da, 1 ganz da, 2 wieder weg
class Streifen extends Control:
	const SCHIEF := -0.05
	const HALB := 150.0
	const RAND := 34.0
	var farbe := Color("cf6a4c")
	var weit := 0.0:
		set(v):
			weit = v
			queue_redraw()
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		position = Vector2(640, 372)
		rotation = SCHIEF
		add_to_group(Requisite.LEBT)
	func _draw() -> void:
		var a := lerpf(-1700.0, 1700.0, clampf(weit - 1.0, 0.0, 1.0))
		var b := lerpf(-1700.0, 1700.0, clampf(weit, 0.0, 1.0))
		if b - a < 4.0:
			return
		var feld_ := Rect2(a, -HALB, b - a, HALB * 2.0)
		Requisite.kasten(Rect2(a, -HALB - RAND + 8.0, b - a, HALB * 2.0 + RAND * 2.0), Color(INK, 0.4)) # Schlagschatten
		Requisite.kasten(feld_.grow_individual(0, RAND, 0, RAND), INK)
		Requisite.kasten(feld_, farbe)
		var m := Vector2(-330, 60)
		for i in 14:
			var g := TAU * i / 14.0 + (Requisite.bild % 4) * 0.02
			var keil := PackedVector2Array([m, m + Vector2.from_angle(g) * 2600.0, m + Vector2.from_angle(g + TAU / 28.0) * 2600.0])
			Requisite.schnitt(Requisite.ecken(feld_), keil, farbe.lightened(0.17))
		Requisite.kasten(Rect2(a, HALB - 26.0, b - a, 26.0), farbe.darkened(0.28)) # Boden
		for y: float in [-HALB, HALB]:
			Requisite.strecke(Vector2(a, y), Vector2(b, y), PAPIER, 3.0)
		var x := floorf(a / 44.0) * 44.0 + (Requisite.bild % 2) * 22.0
		while x < b - 20.0: # die Lochung läuft ruckweise durch
			if x > a:
				for y: float in [-HALB - RAND + 9.0, HALB + 9.0]:
					Requisite.flaeche(Requisite.eckig(Rect2(x, y, 22, 16), 4.0), PAPIER.darkened(0.08))
			x += 44.0
		Requisite.raus(self)

## Der Boss in groß, zwei Zeichnungen. Fußpunkt ist position.
class Star extends Control:
	const ORT := 330.0
	const BODEN := 560.0
	const HOCH := 430.0
	var bild: Array[Texture2D] = []
	var strahl := -1.0 # Sekunden seit dem Knall
	var pose := 0:
		set(v):
			pose = v
			queue_redraw()
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func lade(nr: int) -> void:
		bild.assign([Titel.gross(nr, 0), Titel.gross(nr, 1)])
		queue_redraw()
	func _process(delta: float) -> void:
		if strahl >= 0.0 and visible:
			strahl += delta
			queue_redraw()
	func _draw() -> void:
		if bild.is_empty():
			return
		var x := floorf(strahl * 24.0) / 9.0
		if strahl >= 0.0 and x < 1.0: # Striche rundherum im Moment, in dem er loslegt
			var m := Vector2(0, -HOCH * 0.52)
			for i in 16:
				var r := Vector2.from_angle(TAU * i / 16.0 + 0.12)
				var a := HOCH * lerpf(0.5, 0.72, x)
				Requisite.linie(PackedVector2Array([m + r * a, m + r * (a + 90.0 * (1.0 - x))]), PAPIER, 13.0 * (1.0 - x) + 1.0)
			Requisite.raus(self)
		var t := bild[pose]
		var g := t.get_size() * HOCH / t.get_height()
		draw_texture_rect(t, Rect2(Vector2(-g.x * 0.5, -g.y), g), false)

static func gross(nr: int, pose: int) -> Texture2D:
	return load("res://stil/titel/%s-%d.png" % [Ui.BOSS_PIC[nr].substr(1), pose + 1])

# ---------------------------------------------------------------- Akt-Karte in der Blende

## Überschrift und Unterzeile für den Abschnitt nach so vielen Bossen
static func akt_text(sim: Sim) -> Array[String]:
	var n := sim.bosses
	var ts := TranslationServer
	var titel: String = ts.translate(["Erster Akt", "Zweiter Akt", "Dritter Akt", "Zugabe!"][n]) if n <= 3 else ts.translate("Zugabe Nummer %d") % (n - 2)
	return [titel, ts.translate(AKT[welt(sim)][clampi(n - 1, 0, 2)] if n <= 3 else "Das Publikum will mehr.")]

## Wer am Ende des Akts wartet, nur als Schatten mit Fragezeichen im Raum
class Schatten extends Control:
	var bild: Texture2D
	func _init(nr: int) -> void:
		bild = Titel.gross(nr, 0)
		custom_minimum_size = Vector2(250, 210)
		size_flags_horizontal = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
		clip_contents = true
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _draw() -> void:
		var m := size * Vector2(0.5, 0.56)
		Requisite.flaeche(Requisite.oval(m, Vector2.ONE * 103.0, 72), Color("e6c987"))
		Requisite.flaeche(Requisite.oval(m, Vector2.ONE * 96.0, 72), Color("f0e2bf"))
		Requisite.raus(self)
		var g := bild.get_size() * 185.0 / bild.get_height()
		draw_texture_rect(bild, Rect2(m + Vector2(-g.x * 0.5, 96.0 - g.y), g), false, Color(0.1, 0.07, 0.09))

static func schatten(sim: Sim) -> Control:
	return Schatten.new(Programm.boss_bild(sim, sim.bosses % 3))
