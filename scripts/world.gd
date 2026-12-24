class_name World
extends Node3D
## Darstellung im Look alter Zeichentrickfilme. Liest nur aus Sim, Bilder und Regeln liegen in res://stil.
## Eigene Truppen sind bunt, Gegner schwarz-weiß. Ein Run beginnt ganz grau, der Kessel färbt mit jedem Level mehr ein (farbfleck).

const STAGE_COLOR: Array[Color] = [Color("5d8f5a"), Color("79d24e"), Color("d8ec3e"), Color("fff6b0")]
const TOPF := 1.3 # Kessel gegenüber der Zeichnung, nur im Bild
const REST := 0.82 # Truppen, Gegner und Knalle gegenüber der Zeichnung, nur im Bild
const STAGE_SCALE: Array[float] = [0.86 * TOPF, 0.95 * TOPF, 1.06 * TOPF, 1.18 * TOPF]
const TROOP_COLOR: Array[Color] = [Color("fff0b4"), Color("cdee2e"), Color("24e0f0"), Color("f09a44"), Color("3f6bff"), Color("ffbfe0"), Color("f0402c"), Color("ffd21e"),
	Color("1b8296"), Color("a9d8ff"), Color("ff4fa8"), Color("b8703a")]
const RARE_COLOR: Array[Color] = [Color("e9e5df"), Color("24c0f0"), Color("ff5fae"), Color("ffc21e")]
const DROPS: Array[Color] = [Color("ffd21e"), Color("24e0f0"), Color("ff5fae"), Color("74e048"), Color("ff8a2e")]
const GOLD := Color("ffc21e")
const INK := Color("1a1218")
const HOF := Color(1.0, 0.95, 0.81, 0.5)

const TROOP: Array[String] = ["skelett", "bombenschleim", "irrlicht", "golem", "kraehen", "geist", "pilz", "feuerteufel", "rollmops", "trommelhase", "krake", "suppenhuhn",
	"mix-knochenkoloss", "mix-vulkanschleim", "mix-gewitterschwarm", "mix-geisterritter", "mix-sporenbombe", "mix-drache",
	"mix-abrissbirne", "mix-poltergeist", "mix-strudel", "mix-phoenix", "mix-discokugel", "mix-geisterschiff"]
const SERVANT: Array[String] = ["diener-1-winzling", "diener-2-spucker", "diener-3-brocken", "diener-4-kracher"]
const ENEMY: Array[String] = ["gegner-tintenteufel", "gegner-tintenfass", "gegner-koloss", "boss-umruehrer", "", "boss-deckel", "boss-feinschmecker"]
const RISEN: Array[String] = ["auferstanden-tintenteufel", "auferstanden-tintenfass", "auferstanden-koloss"]
const LID: Array[String] = ["boss-deckel", "boss-deckel-sitz", "boss-deckel-benommen"]

const H := 2.4 # Höhe des Skeletts in Metern, alle anderen Größen hängen daran
const UNITS := H / 112.0 # Meter je Bildpunkt
const MAX_FX := 40
const MAX_CORPSES := 40
# Reihenfolge beim Zeichnen, von unten nach oben
enum { P_FIELD = -5, P_SHADOW = -4, P_RING = -3, P_SCENE = -2, P_FIGURE = 0, P_DROP = 5 }

class Show: # was zu einer Figur auf dem Bildschirm gehört
	var f: Statist
	var id := 0
	var tr := -1 # welche deiner zwölf Truppen, siehe angriff.gd
	var art := -1 # daran erkennt _place schnell, ob es noch dieselbe Zeichnung ist
	var name: String:
		set(n):
			name = n
			boss = n.begins_with("figuren/boss-") or n.begins_with("figuren/zwischen-")
	var boss := false
	var size := 0.1
	var left := false
	var act := 0.0 # so lange läuft noch ein Schlag oder Zucken
	var flash := 0.0
	var ouch := 0.0
	var ruhe := randf_range(1.5, 9.0) # so lange noch bis zu den nächsten Faxen
	var feet := Vector3.ZERO
	var wide := 1.0
	var mitte := 1.0 # halbe Höhe der Zeichnung in Metern
	var freund := false
	var hof: Sprite3D # heller Hof hinter einem Boss
	var platz := Vector2.ZERO # rückt im Gedränge zur Seite, siehe platz.gd
	var trieb := Vector2.ZERO # so schnell rückt sie gerade, Meter je Sekunde
	var schub := Vector2.ZERO # so viel davon kam in diesem Bild dazu
	var z := Trick.Zug.new() # Haltung, siehe trick.gd
	var tracht: Rang.Tracht # Hüte, siehe rang.gd
	var da := 0 # Nummer des Bilds, in dem es sie zuletzt gab
	var gleitet := false # darf das nächste Bild einfach mitgleiten
	var hut := 0 # Hut ihrer Frage, 0: keiner
	var ruht := false # in diesem Bild nur mitgeglitten, siehe _gleiten
	var rueck := 0.0 # so viel Zeit fehlt der Haltung deshalb noch
	var wo := Vector2.ZERO # Ort in den Regeln beim letzten Bild
	var weit := Vector3.ZERO # so weit ist sie seit der letzten Haltung geglitten
	var glitt := Vector2.ZERO # davon durchs Ausweichen, siehe platz.gd
	var huthoch := 0.0
	var hutstauch := 1.0
	var rea: Reaktion.Stand # nur Gegner, denen etwas passiert ist, siehe reaktion.gd

class Drop:
	var from: Vector3
	var to: Vector3 # INF: fliegt zum Kessel
	var color: Color
	var size: float
	var arc: float
	var t := 0.0
	var dur: float

var sim: Sim
var shows := {} # id -> Show
var trick := Trick.new(self) # Inszenierung: Haltung, Gags, Auftritte
var bosse := Bosse.new(self) # Schauspiel der Bosse
var rang := Rang.new(self) # Hüte je Stufe und Strahlenkranz
var platz := Platz.new(self) # Abstände im Getümmel
var schar := Schar.new(self) # zeichnet alle Figuren im Getümmel zusammen
var skills := Skillbild.new(self) # Auftritte der Truppen-Skills
var wuerze := Wuerze.new(self) # Geschmäcker, Gewürze und Meisterkarten im Kampf
var kunstbild := Kunstbild.new(self) # Skills der Kessel
var jagdbild := Jagdbild.new(self) # Flucht vor den Bossen und ihre Warnzeichen
var reaktion := Reaktion.new(self) # wie Gegner auf Treffer reagieren
var gespann := Gespann.new(self) # gemeinsame Momente der Zusammenspiele
var wucht := Wucht.new(self) # Rangfolge: Ketten des Aufbaus, Entladungen, Treffer auf den Kessel
var schau := 0.0 # so lange läuft noch ein Bosstod oder Schlussbild, erst danach kommt eine Tafel
var drops: Array[Drop] = []
var unit_root := Node3D.new()
var fx_root := Node3D.new()
var rig := Node3D.new() # Kamera und Boden wandern mit dem Kessel
var dolly := Node3D.new() # für das Heranfahren in großen Momenten, siehe Trick.fahrt
const CAM := Vector3(0, 38, 28)
## Zoom: 1 ist normal, kleiner ist näher. Reine Ansicht. Wer weiter hinaus will, muss Sim.BILD mitziehen, sonst erscheinen Gegner im Bild.
const ZOOM_NAH := 0.6
const ZOOM_WEIT := 1.4
const KLEIN := 0.68 # im kleinen Fenster geht die Kamera näher heran, damit man den Kessel erkennt
var zoom_ziel := 1.0
var zoom := 1.0
var nah := 1.0 # Startoption für Clips
var cam := Camera3D.new()
var kettle := Kessel.new()
var summoner: Statist
var schein: Sprite3D # heller Hof hinter dem Bauch des Kessels, hebt ihn von der Horde ab
var kulisse: Umgebung # Boden und Landschaft
var helfer: Beschwoerer # was der Beschwörer gerade treibt
var gaeste: Array[Color] = [] # Fonduetopf: die Farbe jeder Art, die er gelernt hat
var gaeste_bei := -1
var akt_t := 0.0
var ansicht := Vector2(0, -1)
var film := Film.new()
var rolle_endet := false # die Zeichen für den nahenden Boss waren schon zu sehen
var farbe_t := -1.0 # Sekunden seit der ersten Karte, -1: noch alles grau
var shadow_mm: MultiMesh
var ring_mm: MultiMesh
var field_mm: MultiMesh
var flame_mm: MultiMesh
var drop_mm: MultiMesh
var egg_mm: Array[MultiMesh] = [] # Eier vom Suppenhuhn, daneben die brennenden
var shadows := 0
var hut_mm: Array[MultiMesh] = []
var hute: Array[int] = [0, 0, 0]
var rings := 0
var fields := 0
var sites := {} # Friedhöfe und Lagerfeuer
var heroes := {} # Kennungen neuer Anführer, die gleich zum ersten Mal zu sehen sind
var held := {} # geladene Bosse und Mischungen
var kpos := Vector3.ZERO # Kessel im Bild, zwischen zwei Schritten geglättet
var shake := 0.0
var t := 0.0
var kick := 0.0
var last_kick := 0.0
var shown_scale := STAGE_SCALE[0]
var color_r := 0.0 # Radius der bunten Fläche
var farb_level := 0
var farb_schwapp := 0.0
var brew := STAGE_COLOR[0]
var pace := 1.0 # Spielsekunden je echter Sekunde
var walk := 0.0
var keep: Array[Resource] = [] # Effekte und Orte, immer geladen
var seen := {}
var fresh: Array[String] = []
var gezeigt: Array[MultiMesh] = [] # was dafür gerade einen Punkt zeigt
var bildnr := 0
var warm := 0 # so viele Bilder lang wird noch vorgewärmt
var bolt_mat := StandardMaterial3D.new()
var film_layer: CanvasLayer

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6a6763")
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(rig)
	cam.fov = 40.5
	cam.position = CAM
	rig.add_child(dolly)
	dolly.add_child(cam)
	cam.look_at(Vector3(0, 0, 0.6))
	add_child(unit_root)
	add_child(fx_root)
	add_child(trick)
	trick.bereit()
	add_child(schar)
	add_child(wuerze)
	wuerze.bereit()
	add_child(kunstbild)
	kunstbild.bereit()
	add_child(jagdbild)
	jagdbild.bereit()
	add_child(reaktion)
	reaktion.bereit()
	add_child(skills)
	skills.bereit()
	add_child(gespann)
	gespann.bereit()
	add_child(wucht)
	kulisse = Umgebung.new(_kulisse(), cam.basis)
	add_child(kulisse)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/schatten.gdshader")
	sm.set_shader_parameter("bild", load("res://stil/landschaft/schatten.png"))
	sm.render_priority = P_SHADOW
	shadow_mm = _multi(flat, sm, 260, false)
	ring_mm = _multi(flat, _flat_mat(0, P_RING), 40, true)
	field_mm = _multi(flat, _flat_mat(1, P_FIELD), 24, true)
	var fq := QuadMesh.new()
	fq.size = Vector2(1.0, 1.15)
	fq.center_offset = Vector3(0, 0.5, 0)
	flame_mm = _multi(fq, _flat_mat(2, P_SCENE), 160, false)
	for i in range(1, 4):
		var hq := QuadMesh.new()
		hq.size = Vector2.ONE
		hq.center_offset = Vector3(0, 0.12, 0)
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.albedo_texture = load("res://stil/hut/frage-%d.png" % i)
		hm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hm.no_depth_test = true
		hm.render_priority = P_SCENE + 1
		hut_mm.append(_multi(hq, hm, 64, false))
	for n: String in ["ei", "ei-feuer"]:
		egg_mm.append(_egg_mesh(load("res://stil/landschaft/%s.png" % n)))
	drop_mm = _multi(QuadMesh.new(), _flat_mat(3, P_DROP), 220, true)
	# Ein Material für alle Blitze. Stirbt das letzte, wirft Godot den Shader weg und übersetzt ihn beim nächsten Blitz neu.
	bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_mat.vertex_color_use_as_albedo = true
	bolt_mat.vertex_color_is_srgb = true
	bolt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bolt_mat.no_depth_test = true
	bolt_mat.render_priority = P_DROP
	add_child(kettle)
	schein = _schein(5.6)
	schein.basis = cam.basis
	schein.sorting_use_aabb_center = false
	schein.sorting_offset = 0.9 # gleich hinter dem Kessel
	add_child(schein)
	summoner = schar.neu("figuren/beschwoerer", self)
	summoner.x *= REST
	summoner.y *= REST
	helfer = Beschwoerer.new(self, summoner)
	var layer := CanvasLayer.new() # Filmrand und Korn, liegt unter der Anzeige
	layer.layer = 0
	film.spielfeld = true # nimmt dem Spielfeld auch die Farbe
	film.mat.set_shader_parameter("papier", load("res://stil/kulissen/papier.png"))
	film.mat.set_shader_parameter("truppen", 1.0)
	layer.add_child(film)
	add_child(layer)
	film_layer = layer
	for n in SERVANT + ENEMY.slice(0, 3) + ["gegner-waechter"] + RISEN + TROOP.slice(0, Sim.KINDS): # alles, was ständig gebraucht wird
		held[n] = load("res://stil/figuren/%s.tres" % n)
	# Ohne gehaltene Referenz lädt Godot ein Bild bei jedem Auftritt neu von der Platte.
	for f in ResourceLoader.list_directory("res://stil/effekte"):
		if f.ends_with(".tres"):
			keep.append(load("res://stil/effekte/" + f))
	for n: String in ["kiste", "ort-friedhof", "ort-lagerfeuer", "ort-nest"]:
		keep.append(load("res://stil/orte/%s.tres" % n))
	keep.append(load("res://stil/lobster.ttf"))
	keep.append(load("res://scripts/landschaft.gdshader"))

# ---------------------------------------------------------------- Bausteine

static func graufilter() -> ColorRect:
	var c := ColorRect.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/grau.gdshader")
	m.set_shader_parameter("papier", load("res://stil/kulissen/papier.png"))
	c.material = m
	return c

static func kind_color(k: int) -> Color:
	return TROOP_COLOR[k] if k < Sim.KINDS else GOLD

func _figure(n: String) -> Figur:
	if not seen.has(n): # für die Messung: was taucht zum ersten Mal auf?
		seen[n] = true
		fresh.append(n)
	var f := Figur.neu(n, H)
	f.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	f.billboard = BaseMaterial3D.BILLBOARD_DISABLED # die Kamera dreht sich nie, so kann sich eine Figur auch neigen
	f.basis = cam.basis
	return f

func _multi(m: Mesh, mt: Material, n: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = m
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 20, 10000))
	add_child(mi)
	return mm

func _flat_mat(form: int, prio: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/tusche.gdshader" if form < 2 else "res://scripts/tusche_stehend.gdshader")
	m.set_shader_parameter("form", form)
	m.render_priority = prio
	return m

func _schein(breit: float) -> Sprite3D:
	var g := Gradient.new()
	g.offsets = [0.0, 0.62, 1.0]
	g.colors = [Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)]
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	tx.width = 128
	tx.height = 128
	var s := Sprite3D.new()
	s.texture = tx
	s.pixel_size = breit / 128.0
	s.shaded = false
	s.no_depth_test = true
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	return s

func _egg_mesh(tx: Texture2D) -> MultiMesh:
	var q := QuadMesh.new()
	q.size = tx.get_size() * UNITS * 1.4
	q.center_offset = Vector3(0, q.size.y * 0.3, 0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tx
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.render_priority = P_SCENE + 1
	return _multi(q, m, 48, false)

func _shadow(p: Vector3, wide: float) -> void:
	if shadows < shadow_mm.instance_count:
		shadow_mm.set_instance_transform(shadows, Transform3D(Vector3(wide, 0, 0), Vector3.UP, Vector3(0, 0, wide * 0.62), Vector3(p.x, 0.03, p.z)))
		shadows += 1

func _ring_at(p: Vector3, r: float, c: Color) -> void:
	if rings < ring_mm.instance_count:
		ring_mm.set_instance_transform(rings, Transform3D(Basis.from_scale(Vector3(r * 2.0, 1, r * 2.0)), Vector3(p.x, 0.04, p.z)))
		ring_mm.set_instance_color(rings, c)
		rings += 1

func _field_at(p: Vector3, r: float, c: Color) -> void:
	if fields < field_mm.instance_count:
		field_mm.set_instance_transform(fields, Transform3D(Basis.from_scale(Vector3(r * 2.0, 1, r * 2.0)), Vector3(p.x, 0.02, p.z)))
		field_mm.set_instance_color(fields, c)
		fields += 1

## Wer sich im Gedränge nicht verrücken lässt: Bosse, Nester und wer selbst einen Kreis am Boden hat.
func sitzt_fest(u: Sim.Unit, enemy: bool) -> bool:
	return Sim.is_boss(u.kind) or u.kind == Sim.NEST if enemy else u.kind == Sim.PILZ or u.kind == Sim.STRUDEL

## Gewöhnliche Gegner sind matter als deine Truppen. Bosse, Nester und das goldene Schloss behalten ihr Licht und stechen heraus.
func _feindkleid(s: Show, u: Sim.Unit) -> void:
	if not (u.chest or u.kind == Sim.NEST or Sim.is_boss(u.kind)):
		s.f.matt = 0.92 if u.kind == Sim.KOLOSS else 0.78

## Was außer der Horde noch zwischen den Figuren steht, siehe schar.gd
func fremde() -> Array[Node]:
	var out: Array[Node] = [kettle, schein, summoner.echt]
	out.append_array(fx_root.get_children())
	for f in unit_root.get_children():
		out.append(f)
		out.append_array(f.get_children()) # der helle Hof eines Bosses
	return out

## Was eine andere Welt anders zeichnet, siehe western_welt.gd: welche Kulisse aus umgebung.gd.
func _kulisse() -> String:
	return "friedhof"

## Der wievielte Akt gerade läuft: so viele Bosse sind besiegt.
func _akt() -> int:
	return sim.bosses

## Wie weit der Akt ist, 0 bis 1.
func _akt_verlauf() -> float:
	return (sim.wave + 1.0 - clampf(sim.wave_left / sim.wave_len(), 0.0, 1.0)) / Sim.SECTION - kulisse.akt

## Die neue Umgebung steht mit einem Schlag da. main.gd ruft das auf, während die Blende zu ist.
func neuer_akt(n: int) -> void:
	kulisse.beginne(n, kpos)

func _akt_folgen(delta: float, moving: bool) -> void:
	if ansicht.y >= 0.0: # nur zum Ansehen, Startoption akt=2,0.5
		kulisse.verlauf = ansicht.y
		if kulisse.akt != int(ansicht.x):
			neuer_akt(int(ansicht.x))
		color_r = GANZ_BUNT * ZOOM_WEIT if ansicht.y > 0.0 else color_r
		return
	kulisse.verlauf = clampf(_akt_verlauf(), 0.0, 1.0)
	akt_t = akt_t + delta if moving and kulisse.akt != _akt() else 0.0
	if akt_t > 1.0: # ohne Blende, etwa wenn ein Automat spielt
		neuer_akt(_akt())

## Wohin die Kamera vom Kessel aus blickt.
func _ahead() -> Vector3:
	return v3(sim._bildmitte() - sim.kp)

# ---------------------------------------------------------------- Ablauf

func start(s: Sim) -> void:
	sim = s
	kettle.reset(Meta.POTS[s.pot].bild, s.heading)
	gaeste_bei = -1
	helfer.start()
	for c in unit_root.get_children() + fx_root.get_children():
		c.queue_free()
	shows.clear()
	trick.start()
	wuerze.start()
	kunstbild.start()
	jagdbild.start()
	reaktion.start()
	skills.start()
	gespann.start()
	wucht.start()
	bosse.start()
	rang.start(s)
	schar.start()
	schau = 0.0
	drops.clear()
	heroes.clear()
	for k: Variant in sites:
		sites[k].queue_free()
	sites.clear()
	for n: String in held.keys():
		if n.begins_with("boss") or n.begins_with("mix"):
			held.erase(n)
	kpos = Vector3.ZERO
	rig.position = Vector3.ZERO
	akt_t = 0.0
	kulisse.beginne(_akt(), v3(sim.kp))
	shown_scale = STAGE_SCALE[0]
	color_r = 0.0
	farb_level = s.player_level
	farb_schwapp = 0.0
	farbe_t = -1.0
	film.kraft = 1.0
	warm = 3
	_warm_up()

## Beim ersten Zeichnen übersetzt der Grafiktreiber Shader und lädt Bilder hoch, mitten im Kampf ist das ein Hänger.
## Deshalb alles einmal winzig zeigen, solange der Run gerade beginnt.
func _warm_up() -> void:
	var at := v3(sim.kp, 0.1)
	for r in keep:
		if r is SpriteFrames:
			zeig_kurz(r)
	for n: String in held:
		zeig_kurz(held[n])
	var hut := rang.probe()
	fx_root.add_child(hut)
	hut.position = at
	_later(hut, 0.15)
	var site := _figure("orte/ort-lagerfeuer")
	site.pixel_size = 0.0003
	site.material_override = _site_mat(site)
	fx_root.add_child(site)
	site.position = at
	_later(site, 0.15)
	_bolt(at, at + Vector3(0.2, 0, 0))
	_shout(at, 0.0004)

## Zeigt ein frisch geladenes Bild kurz und unsichtbar klein, damit es schon in der Grafikkarte liegt, wenn es gebraucht wird.
func zeig_kurz(r: SpriteFrames) -> void:
	var f := AnimatedSprite3D.new()
	f.sprite_frames = r
	f.animation = r.get_animation_names()[0]
	f.pixel_size = 0.0003
	f.basis = cam.basis
	f.no_depth_test = true
	f.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fx_root.add_child(f)
	f.position = v3(sim.kp, 0.1)
	_later(f, 0.15)

## Regen, Kränze, Eier, Hüte: Was noch leer ist, zeigt für ein Bild einen unsichtbar kleinen Punkt.
func _punkte() -> void:
	for mi: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		var mm := mi.multimesh
		if mm.visible_instance_count == 0:
			mm.set_instance_transform(0, Transform3D(cam.global_basis.scaled(Vector3.ONE * 0.001), kpos))
			mm.visible_instance_count = 1
			gezeigt.append(mm)

## Für den Messlauf: einzelne Teile weglassen, siehe messung.gd.
func probe(what: String) -> void:
	film_layer.visible = what != "ohne Filmkorn"
	kulisse.flur.visible = what != "ohne Boden"
	unit_root.visible = what != "ohne Figuren"
	schar.visible = unit_root.visible

static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

## alpha: Anteil zwischen den letzten zwei Simulationsschritten; moving: läuft das Spiel gerade?
func draw(delta: float, alpha: float, moving: bool) -> void:
	if sim == null:
		return
	t += delta
	for mm in gezeigt:
		mm.visible_instance_count = 0
	gezeigt.clear()
	shadows = 0
	hute.fill(0)
	rings = 0
	fields = 0
	kpos = v3(sim.kp_prev.lerp(sim.kp, alpha))
	var ahead := _ahead() + Vector3(0, 0, -6.0 * maxf(0.0, 1.0 - zoom)) # ganz nah rückt der Kessel tiefer, sonst steckt sein Kopf hinter der Wellentafel
	_zoomen(delta)
	rig.position = rig.position.lerp(kpos + ahead, 1.0 if rig.position.distance_to(kpos + ahead) > 30.0 else minf(1.0, delta * 3.0))
	var uhr := Time.get_ticks_usec()
	_draw_sites()
	_draw_kettle(delta, moving)
	uhr = Messung.teil("Kessel", uhr)
	trick.takt()
	bosse.vorladen()
	uhr = Messung.teil("Sonst", uhr)
	platz.rechne(delta)
	uhr = Messung.teil("Platz", uhr)
	var jedes := clampi(int(1.0 / (HALTUNGEN * maxf(delta, 0.0001)) + 0.01), 1, 4) if moving and trick.halt_t <= 0.0 else 1 # auf 144 Hz jedes dritte Bild, auf 60 Hz jedes
	bildnr += 1
	for list: Array in [sim.troops, sim.minions, sim.enemies]:
		var feind := is_same(list, sim.enemies)
		for u: Sim.Unit in list:
			var s: Show = shows.get(u.id)
			if s == null:
				_place(u, feind, delta, alpha, moving)
				shows[u.id].da = bildnr
				continue
			s.da = bildnr
			if jedes > 1 and s.gleitet and (u.id + bildnr) % jedes != 0:
				_gleiten(u, s, delta, alpha)
			elif s.ruht:
				s.ruht = false
				_place(u, feind, delta + s.rueck, alpha, moving)
				s.rueck = 0.0
				s.glitt = Vector2.ZERO
				s.weit = Vector3.ZERO
			else:
				_place(u, feind, delta, alpha, moving)
	for id: int in shows.keys():
		var s: Show = shows[id]
		if s.da != bildnr:
			_farewell(s)
			shows.erase(id)
	uhr = Messung.teil("Figuren", uhr)
	trick.laufen(delta)
	reaktion.laufen(delta)
	uhr = Messung.teil("Trick", uhr)
	rang.lauf(delta)
	uhr = Messung.teil("Hüte", uhr)
	wuerze.laufen(delta, moving)
	kunstbild.laufen(delta if moving else 0.0)
	jagdbild.laufen(delta, alpha, moving)
	skills.laufen(delta, moving)
	uhr = Messung.teil("Geschmack", uhr)
	gespann.laufen(delta, moving)
	uhr = Messung.teil("Gespanne", uhr)
	wucht.laufen(delta, moving)
	uhr = Messung.teil("Wucht", uhr)
	schau = maxf(0.0, schau - delta)
	_draw_ground_marks()
	_draw_drops(delta)
	shadow_mm.visible_instance_count = shadows
	for i in 3:
		hut_mm[i].visible_instance_count = hute[i]
	if warm > 0:
		warm -= 1
		var dot := Transform3D(Basis.from_scale(Vector3.ONE * 0.1), kpos)
		_ring_at(kpos, 0.1, GOLD)
		_field_at(kpos, 0.1, GOLD)
		flame_mm.set_instance_transform(maxi(0, flame_mm.visible_instance_count - 1), dot)
		flame_mm.visible_instance_count = maxi(1, flame_mm.visible_instance_count)
		drop_mm.set_instance_transform(drops.size(), dot)
		drop_mm.visible_instance_count = drops.size() + 1
	ring_mm.visible_instance_count = rings
	field_mm.visible_instance_count = fields
	if warm > 0:
		_punkte()
	_draw_colour(delta)
	film.kraft = move_toward(film.kraft, 1.0 if farbe_t < DROP_T else 0.6, delta * 0.5)
	film.voll = move_toward(film.voll, smoothstep(20.0, 80.0, sim.enemies.size() + (sim.troops.size() + sim.minions.size()) * 0.4), delta * 0.4)
	var boss_naht := sim.boss == null and sim.wave_left < 5.0 and sim.wave + 1 < sim.wave_kinds.size() and sim.wave_kinds[sim.wave + 1] in [Sim.W_BOSS1, Sim.W_BOSS2, Sim.W_BOSS3]
	if boss_naht and not rolle_endet:
		film.rollenwechsel()
	rolle_endet = boss_naht
	film.lauf(delta)
	Messung.teil("Sonst", uhr)
	shake = 0.0 if Film.ruhig else maxf(0.0, shake - delta * 1.6)
	cam.h_offset = (sin(t * 47.0) * shake * shake * 0.35 + trick.ruck.x + film.wackeln.x * 35.0) * zoom
	cam.v_offset = (cos(t * 39.0) * shake * shake * 0.35 + trick.ruck.y + film.wackeln.y * 35.0) * zoom
	uhr = Time.get_ticks_usec()
	schar.zeichne(delta)
	Messung.teil("Zeichnen", uhr)

# ---------------------------------------------------------------- Farbe kommt in die Welt

const DROP_T := 1.1 # so lange fällt der erste Farbtropfen
const BURST_T := 1.5 # so lange läuft der erste Klecks nach

## Die erste Karte bringt die Farbe. sofort: der Run lief schon, nichts vorspielen.
func bring_colour(sofort := false) -> void:
	if farbe_t < 0.0:
		farbe_t = 99.0 if sofort else 0.0
		if not sofort:
			trick.fahrt(kpos + Vector3(0, 3.0, 0), 0.12, DROP_T + 0.9)

func _draw_colour(delta: float) -> void:
	if farbe_t < 0.0 or farbe_t > 90.0:
		return
	var before := farbe_t
	farbe_t += delta
	if before < DROP_T and farbe_t >= DROP_T: # Platsch
		kettle.jolt(2.4)
		shake = 0.8
		trick.einschlag(kpos + Vector3(0, 3.6, 0), 15.0)
		trick.stoss(Vector2.DOWN, 1.0)
		_fx("explosion-gold", kpos + Vector3(0, 3.6, 0), 3.2)
		for i in 34:
			_splat(kpos + Vector3(0, 3.8 * shown_scale, 0), DROPS[i % 5], 6.0, 1.0)
	elif farbe_t < DROP_T:
		var at := drop_mm.visible_instance_count
		drop_mm.visible_instance_count = at + 1
		drop_mm.set_instance_transform(at, Transform3D(Basis.from_scale(Vector3.ONE * 2.2), _drop_pos()))
		drop_mm.set_instance_color(at, DROPS[int(farbe_t * 20.0) % 5])
	if farbe_t > DROP_T + BURST_T + 0.5:
		farbe_t = 99.0

func _drop_pos() -> Vector3:
	var q := clampf(farbe_t / DROP_T, 0.0, 1.0)
	return kpos + Vector3(0, lerpf(24.0, 3.6 * shown_scale, q * q), 0)

const GANZ_BUNT := 46.0 # Radius, ab dem kein Grau mehr im Bild ist, bei normalem Zoom

## Alles noch schwarz-weiß?
func farblos() -> bool:
	return farbe_t < DROP_T

## Ist schon das ganze Bild bunt?
func ganz_bunt() -> bool:
	return color_r >= GANZ_BUNT * maxf(1.0, abstand())

## Sagt dem Graufilter (scripts/grau.gdshaderinc), wo der Farbfleck liegt.
func farbfleck(m: ShaderMaterial) -> void:
	var full := Vector2(get_viewport().get_visible_rect().size)
	var b := cam.global_basis
	m.set_shader_parameter("radius", color_r)
	m.set_shader_parameter("kessel", Vector2(kpos.x, kpos.z))
	m.set_shader_parameter("hoch", 4.6 * shown_scale)
	m.set_shader_parameter("kam", cam.global_position + b.x * cam.h_offset + b.y * cam.v_offset)
	m.set_shader_parameter("kam_x", b.x)
	m.set_shader_parameter("kam_y", b.y)
	m.set_shader_parameter("kam_z", b.z)
	m.set_shader_parameter("weite", tan(deg_to_rad(cam.fov) * 0.5))
	m.set_shader_parameter("seite", full.x / full.y)
	var tr := Vector3.ZERO
	if farbe_t >= 0.0 and farbe_t < DROP_T:
		var c := cam.unproject_position(_drop_pos()) / full
		tr = Vector3(c.x, c.y, 0.05)
	m.set_shader_parameter("tropfen", tr)

## Verdeckt dieser Teil der Anzeige gerade Gegner? Fragt die Anzeige, siehe Hud.durchscheinen.
func dahinter(_feld: Rect2) -> bool:
	return false

## So weit steht die Kamera gerade weg, 1 ist normal. Sehr breite Monitore sehen seitlich mehr, dort endet der Zoom früher.
func abstand() -> float:
	var full := get_viewport().get_visible_rect().size
	return minf(zoom * (KLEIN if trick.klein else 1.0), maxf(1.0, ZOOM_WEIT * (16.0 / 9.0) / maxf(0.1, full.x / full.y))) * nah

func _zoomen(delta: float) -> void:
	zoom = zoom_ziel if absf(zoom - zoom_ziel) < 0.001 else lerpf(zoom, zoom_ziel, 1.0 - exp(-9.0 * delta))
	cam.position = CAM * abstand()
	kulisse.set("zoom", abstand()) # die Umrisse vorn bleiben so an ihrer Stelle im Bild

## Kleines Fenster an oder aus. ziel: die Stufe, die dort zuletzt eingestellt war.
func near(on: bool, ziel := 1.0) -> void:
	zoom_ziel = clampf(ziel, ZOOM_NAH, ZOOM_WEIT)
	zoom = zoom_ziel
	trick.klein = on
	_zoomen(0.0)
	film.klein = on
	kulisse.klein(on)

## Radius der bunten Fläche am Boden: erst ein Klecks um den Kessel, mit jedem Level mehr, gegen Ende des Runs die ganze Welt.
func _ground_goal() -> float:
	if farblos():
		return 0.0
	var l := maxf(0.0, sim.player_level - 1) * _farb_tempo()
	return 3.0 + 0.55 * l + 0.032 * l * l

## Kürzere Filme färben schneller, damit auch sie bunt enden.
func _farb_tempo() -> float:
	return 1.0

func _farewell(s: Show) -> void:
	if not trick.abgang(s, s.z.tod if s.z.tod != "" else "puff"):
		s.f.queue_free()

## Welche Zeichnung gehört zu dieser Figur?
func _name_of(u: Sim.Unit, enemy: bool) -> String:
	if enemy:
		if u.kind == Sim.NEST:
			return "orte/ort-nest"
		if u.kind == Sim.DECKEL:
			return "figuren/" + LID[u.look]
		return "figuren/" + ("gegner-waechter" if u.chest else ENEMY[u.kind])
	if u.kind == Sim.BLUBB:
		return "figuren/" + SERVANT[u.look]
	if u.kind == Sim.DIENER:
		return "figuren/" + RISEN[clampi(u.look, 0, 2)]
	return "figuren/" + TROOP[u.kind]

const HALTUNGEN := 48.0 # so oft je Sekunde rechnet jede Figur mindestens ihre Haltung, dazwischen gleitet sie nur mit

## Das günstige Bild dazwischen: Die Figur wandert genau mit den Regeln mit, Haltung und Zeichnung bleiben.
## Wer springt, fällt, auftritt oder gerade eine Reaktion spielt, bekommt weiter jedes Bild, siehe das Ende von _place.
func _gleiten(u: Sim.Unit, s: Show, delta: float, alpha: float) -> void:
	var wo := u.prev.lerp(u.pos, alpha)
	var schub := s.trieb * delta
	s.platz += schub
	s.glitt += schub
	var d := Vector3(wo.x - s.wo.x + schub.x, 0.0, wo.y - s.wo.y + schub.y)
	s.wo = wo
	s.weit += d
	s.f.position += d
	s.ruht = true
	s.rueck += delta
	var p := s.feet + s.weit
	_shadow(p, 1.1 * REST if s.wide < 1.3 else s.wide * minf(s.size, 1.2))
	if s.hut > 0:
		_hut(s.hut, Vector3(p.x, p.y + s.huthoch, p.z), s, s.hutstauch)
	elif s.freund and u.kind >= Sim.PILZ and u.kind < Sim.ALL_KINDS:
		_marks(u, p, true)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	var s: Show = shows.get(u.id)
	var wo := u.prev.lerp(u.pos, alpha)
	var p := Vector3(wo.x, 0.0, wo.y)
	var art := u.kind | u.look << 8 | (1 << 30 if u.chest else 0)
	var n := s.name if s != null and s.art == art else _name_of(u, enemy)
	if s != null:
		s.art = art
	if s == null or s.name != n:
		var old := s
		s = Show.new()
		s.name = n
		s.art = art
		s.f = schar.neu(n)
		s.id = u.id
		s.f.samen = u.id & 63
		s.feet = p
		s.wide = maxf(1.1, float(s.f.masse.get("breit", s.f.masse.bild[0])) * s.f.pixel_size * 0.55) # Bilder mit Platz für Wischer sind breiter als die Figur
		s.mitte = float(s.f.masse.get("hoch", s.f.masse.fuss[1])) * s.f.pixel_size * 0.42
		s.freund = not enemy
		if enemy:
			_feindkleid(s, u)
			if Sim.is_boss(u.kind): # Bosse stehen im Rampenlicht wie der Kessel
				s.hof = _schein(s.mitte * 3.4)
				s.hof.offset.y = s.mitte / s.hof.pixel_size
				s.hof.sorting_offset = -0.4
				s.hof.modulate = HOF
				s.f.echt.add_child(s.hof)
		s.z.eigen = (fposmod(u.id * 0.618, 1.0) - 0.5) * 0.12
		if s.f.echt != null:
			held[n.get_file()] = s.f.sprite_frames
		s.f.frame = u.id % maxi(1, s.f.sprite_frames.get_frame_count(s.f.animation))
		if old != null:
			s.size = old.size
			s.platz = old.platz
			s.z = old.z
			s.rea = old.rea
			s.z.stil = ""
			old.f.queue_free()
		elif enemy and Sim.is_boss(u.kind):
			s.z.art = Trick.BOSS_KOMMT.get(n.get_file(), "fall")
			s.z.seit = 9.0
			s.size = REST
		elif not enemy and u.kind >= Sim.KINDS and u.kind < Sim.ALL_KINDS and u.air > 0.0:
			s.z.art = "mischung"
		s.z.held = heroes.erase(u.id)
		shows[u.id] = s
	s.wo = wo
	var f := s.f
	if not enemy and u.dead > 0.0:
		if f.visible:
			_fallen(u, s)
			f.visible = false
			s.gleitet = false
			s.size = 0.1
			s.z.art = ""
			s.z.tod = ""
		return
	if trick.halt_t > 0.0 and trick.steht(s, u): # großer Moment, gleich geht es weiter
		trick.starr(s, delta)
		s.gleitet = false
		_marks(u, s.feet, not enemy and u.kind < Sim.ALL_KINDS)
		_shadow(s.feet, 1.1 * REST if s.wide < 1.3 else s.wide * minf(s.size, 1.2))
		return
	var schub := s.trieb * minf(delta - s.rueck, 0.05)
	s.platz += schub
	s.schub = schub + s.glitt
	p.x += s.platz.x
	p.z += s.platz.y
	if enemy:
		p += reaktion.lauf(s, u, delta)
	if s.z.eis or s.z.nach != Vector3.ZERO:
		p = trick.aufholen(s, p, delta)
	trick.fuehren(s, u, enemy, delta, moving)
	var da := s.z.art == "" or trick.auftritt(s, p, delta)
	if f.visible != da:
		f.visible = da
	var goal := 1.0
	var leader := not enemy and u.kind < Sim.ALL_KINDS
	if leader:
		goal = 0.94 + 0.05 * sim.level[u.kind]
		if u.kind == Sim.MOPS and u.hold > 0.0 and u.done != null: # Lawine: wächst mit jedem, den er umwirft
			goal += minf(0.6, 0.07 * u.done.size())
	elif not enemy and u.kind == Sim.BLUBB:
		goal = clampf(u.ttl / 1.2 + 0.25, 0.25, 1.0)
	elif enemy and u.frage == Fragen.SCHWARM and not Sim.is_boss(u.kind): # viele Kleine
		goal = 0.74
	elif enemy and u.kind == Sim.SCHLEMMER:
		goal = 1.0 + minf(0.6, 0.06 * u.look)
	goal *= TOPF if enemy and u.kind == Sim.DECKEL and u.look == 1 else REST # der Deckel sitzt auf dem Kessel und muss passen
	s.size = lerpf(s.size, goal, minf(1.0, delta * 9.0))
	var step := Vector3(p.x - s.feet.x - s.schub.x, p.y - s.feet.y, p.z - s.feet.z - s.schub.y) # Ausweichen allein dreht niemanden um
	s.feet = p
	var walking := moving and (step.length() > 0.24 * delta or s.schub.length() > 1.2 * delta) # je Sekunde gerechnet, sonst hängt es von der Bildrate ab
	# Blickrichtung: beim Laufen dahin, wo es hingeht, sonst zum Ziel. Kleine Schwankungen drehen niemanden um.
	var look := step.x / maxf(delta, 0.001) * 0.67 if walking else 0.0
	if s.act > 0.0 or not walking:
		if u.akt == Flucht.ZIELT or u.akt == Flucht.SCHLUERFT:
			look = kpos.x - p.x
		elif u.target != null and not u.target.gone:
			look = u.target.pos.x - u.pos.x
		elif enemy:
			look = kpos.x - p.x
	if absf(look) > 0.35 and s.left != (look < 0.0):
		s.left = look < 0.0
		f.schau(s.left)
	# Höhe über dem Boden
	var y := 0.0
	var squash := 1.0
	if u.air > 0.0:
		var k := clampf(1.0 - (u.air - alpha * Sim.TICK) / u.air_t, 0.0, 1.0)
		if not enemy and u.kind == Sim.BLUBB:
			y = lerpf(2.9 * shown_scale, 0.0, k) + sin(k * PI) * 3.0
		else:
			y = sin(k * PI) * (u.hoehe if not s.name.ends_with("gegenzug") else 0.6) # der Gegenzug schlittert
	elif not enemy and u.kind < Sim.DIENER and Sim.FLYING[u.kind]:
		y = 0.5 + sin(t * 2.5 + u.id) * 0.2
	if enemy and u.fall > 0.0: # aus den Krallen der Krähen
		y = sin(clampf(1.0 - (u.fall - alpha * Sim.TICK) / Skill.FALL_ZEIT, 0.0, 1.0) * PI) * 4.5
	if u.emerge > 0.0 and u.zb == 0: # steigt aus dem Boden
		squash = clampf(1.0 - u.emerge / 0.9, 0.05, 1.0)
		s.z.q = 1.25 # schießt dann über und federt zurück
		s.z.wach = true
	if enemy and u.kind == Sim.DECKEL and u.look == 1 and u.air <= 0.0: # sitzt oben auf dem Kessel und wackelt
		p = kettle.top()
		f.sorting_offset = 3.0
	elif not da: # wartet noch auf seinen Auftritt
		pass
	elif s.wide < 1.3:
		_shadow(p, 1.1 * REST)
	else:
		_shadow(p, s.wide * minf(s.size, 1.2))
	if s.rea != null:
		reaktion.haltung(s, u, delta)
	trick.stelle(s, p, y, squash, walking)
	# Bewegung
	s.act = maxf(0.0, s.act - delta)
	s.ouch = maxf(0.0, s.ouch - delta)
	if not enemy and u.kind == Sim.BLUBB and u.air <= 0.0 and u.cd > 0.55 and s.act <= 0.0:
		_act(s, "angriff", 0.35)
	var fr := f.sprite_frames
	if enemy and Bosse.ist(s):
		bosse.spiel(s, u, delta, moving, walking)
	elif s.act > 0.0:
		f.speed_scale = (sqrt(pace) if moving else 0.6) * 1.4
	elif u.air > 0.0 and fr.has_animation("flug"):
		_play(f, "flug")
		f.speed_scale = 1.0
	elif (s.z.holt or s.z.schlag_in > 0.0) and s.tr >= 0:
		trick.angriff.hol_bild(s)
	elif (s.z.holt or s.z.schlag_in > 0.0) and fr.has_animation("ausholen"): # zittert vor Spannung, bis der Schlag kommt
		_play(f, "ausholen")
		f.speed_scale = sqrt(pace) if moving else 0.6
	elif (s.z.holt or s.z.schlag_in > 0.0) and f.sprite_frames.has_animation("angriff"): # ausgeholt, wartet auf den Schlag
		_play(f, "angriff")
		f.speed_scale = 0.0
		f.frame = 3
	elif walking or not _faxen(s, delta):
		_play(f, &"laufen" if walking else &"warten")
		trick.bild(f, u.id, walking, s.z.eigen)
	if s.tr >= 0:
		trick.angriff.spur(s, delta)
	# Treffer und Zustände
	s.flash = maxf(0.0, s.flash - delta)
	var c := Color.WHITE
	if s.flash > 0.0:
		c = Color(1.7, 1.7, 1.7)
	elif enemy:
		if u.spuk > 0.0:
			c = Color(1.35, 0.95, 1.2)
		elif u.burn_t > 0.0:
			c = Color(1.15, 0.95, 0.7)
		elif u.poison_t > 0.0:
			c = Color(1.0, 0.86, 1.12)
		elif u.slow_t > 0.0:
			c = Color(0.7, 1.0, 1.25)
	if s.rea != null:
		c *= s.rea.ton
	c = _ton(s, u, enemy, c)
	if f.modulate != c:
		f.modulate = c
	var z := s.z
	s.gleitet = da and not s.boss and u.air <= 0.0 and u.emerge <= 0.0 and s.flash <= 0.0 and z.hop <= 0.0 and z.hv <= 0.0 and z.spin == 0.0 and z.art == "" and not z.eis and z.ov.length_squared() < 0.04 and z.nach == Vector3.ZERO \
			and (not enemy or u.fall <= 0.0 and (s.rea == null or s.rea.art < 0 and s.rea.weg == Vector2.ZERO)) # was schnell ausschlägt, ruckelt sonst
	s.hut = 0
	if enemy and u.frage > Fragen.SCHWARM and da and u.lit and not s.boss: # im Dunkeln verrät kein Hut etwas
		s.hut = u.frage
		s.huthoch = y
		s.hutstauch = squash
		_hut(u.frage, p + Vector3(0, y, 0), s, squash)
	if leader and da:
		_marks(u, p, leader)

## Was die Welt am Farbton einer Figur ändert, siehe krimi_welt.gd
func _ton(_s: Show, _u: Sim.Unit, _enemy: bool, c: Color) -> Color:
	return c

## Gegner tragen den Hut ihrer Frage, dieselben Bilder stehen in der Vorschau und auf den Karten.
func _hut(q: int, p: Vector3, s: Show, squash: float) -> void:
	var m := hut_mm[q - 1]
	if hute[q - 1] >= m.instance_count:
		return
	var g := clampf(s.wide * 0.62, 0.8, 2.0) * s.size
	var b := cam.global_basis
	var kopf := p + b.y * (s.mitte / 0.42 * s.size * squash * 0.68)
	m.set_instance_transform(hute[q - 1], Transform3D(b.scaled(Vector3.ONE * g), kopf))
	hute[q - 1] += 1

## Was einer Truppe am Boden folgt: Ring und Kreise
func _marks(u: Sim.Unit, p: Vector3, leader: bool) -> void:
	if leader and u.air <= 0.0:
		if u.kind >= Sim.KINDS: # nur Mischungen stehen auf einem Ring, Ausgerastete haben ihren Kranz
			_ring_at(p, 1.1 + 0.08 * sin(t * 5.0), GOLD)
		if u.kind == Sim.PILZ:
			_field_at(p, u.home, Color("e06ad0"))
		elif u.kind == Sim.STRUDEL:
			_field_at(p, 4.6 + 0.3 * sin(t * 4.0), Color("3fd0c8"))

## Eine deiner Truppen ist gefallen: Je nachdem, warum, schwebt sie heim in den Kessel, wird verschluckt oder taucht ab.
func _fallen(u: Sim.Unit, s: Show) -> void:
	var art := s.z.tod
	if art == "":
		if u.kind == Sim.PILZ and u.home < 0.0:
			art = "versinken"
		elif u.kind in [Sim.SCHLEIM, Sim.VULKAN, Sim.SPOREN]:
			return # geplatzt, der Knall ist schon zu sehen
		else:
			art = "seele"
	var g := Show.new() # der Geist ist eine eigene Figur, die echte kommt gleich zurück
	g.name = s.name
	g.f = schar.neu(s.name)
	g.f.samen = s.f.samen
	g.feet = s.feet
	g.size = s.size
	g.wide = s.wide
	g.mitte = s.mitte
	g.left = s.left
	g.f.schau(s.left)
	rang.erben(g, u.kind)
	trick.abgang(g, art)
	if art == "bissen":
		trick.akte[-1].zu = s.z.maul

func _play(f: Statist, anim: StringName) -> void:
	if f.animation != anim and f.gang.has(anim):
		f.play(anim)

## Schlag oder Zucken. Beginnt kurz vor dem Treffer, weil die Regeln schon entschieden haben.
func _act(s: Show, anim: String, dur: float) -> void:
	if Bosse.ist(s):
		bosse.tat(s, anim)
		return
	if not s.f.sprite_frames.has_animation(anim):
		return
	var fr := s.f.sprite_frames
	var neu := anim == "angriff" and fr.has_animation("ausholen") # beginnt mit dem Wischbild, das Ausholen lief schon
	var zeigt: StringName = trick.angriff.bild(s, anim)
	s.act = maxf(dur, fr.get_frame_count(zeigt) / fr.get_animation_speed(zeigt) / 1.4 / sqrt(maxf(pace, 1.0))) if neu else dur
	s.f.play(zeigt)
	s.f.frame = 6 if anim == "angriff" and not neu else 0

## Wer eine Weile herumsteht, macht ab und zu Faxen. Reine Darstellung, deshalb eigener Zufall. true: spielt gerade
func _faxen(s: Show, delta: float) -> bool:
	var f := s.f
	if f.animation == &"faxen":
		return f.is_playing()
	s.ruhe -= delta
	if s.ruhe > 0.0 or not f.sprite_frames.has_animation(&"faxen"):
		return false
	s.ruhe = randf_range(5.0, 12.0)
	f.play("faxen")
	f.speed_scale = 1.0
	return true

## Ein Treffer wird sichtbar, siehe trick.gd
func _getroffen(s: Show) -> void:
	s.flash = 0.07 if wucht.gebaut(s.id) and s.ouch <= 1.2 else s.flash # Alltägliches blitzt nicht, sonst flackert die ganze Horde
	trick.treffer(s, s.z.src, s.ouch <= 0.0)
	if s.act <= 0.0 and s.ouch <= 0.0:
		s.ouch = 1.6
		_act(s, "getroffen", 0.28)

## Manche Ereignisse zeigt das Spiel erst zum nächsten Schlag der Musik. So viele Sekunden sind es noch.
func wartet(ev: Dictionary) -> float:
	match ev.e:
		"kettle", "beat":
			ev.warten = trick.rest()
		"die":
			var s: Show = shows.get(ev.id)
			ev.warten = trick.rest_treffer(s.z.src, 0.2) if s != null and not Sim.is_boss(ev.kind) else 0.0
	return ev.get("warten", 0.0)

func _spaeter(ev: Dictionary) -> bool:
	var d: float = ev.get("warten", 0.0)
	if d > 0.0:
		ev.warten = 0.0
		trick.spaeter(d, play.bind(ev))
	return d > 0.0

## Wer stirbt, lässt die Farbe zurück: die von dem, der ihn gefällt hat. Was die Diener des Kessels schaffen, bleibt leise.
func _platzt(ev: Dictionary, s: Show) -> void:
	var big: bool = ev.kind >= Sim.KOLOSS
	var grund: int = ev.get("grund", Wucht.KEINER)
	var laut := big or grund >= 0
	var c := wucht.farbe(grund)
	if s != null and laut and s.z.tod != "geklaut" and randf() < 0.5:
		trick.platsch(s.feet, 1.9 if not big else 3.6, c)
	if s != null and s.z.tod != "geklaut" and (big or randf() < (0.5 if laut else 0.25)):
		trick.klecks(s.feet, 2.6 if not big else 5.0, INK)
	for i in (10 if big else 5 if laut else 1): # die Farbe kommt zurück
		_splat(v3(ev.pos, 0.8), c if not Sim.is_boss(ev.kind) else DROPS[i % 5], 1.0 if not big else 2.2, 0.4 if not big else 0.6)
	if not Sim.is_boss(ev.kind):
		_drop(v3(ev.pos, 0.8), Vector3.INF, c, (0.45 if laut else 0.34) + 0.05 * ev.gain, 1.5, 3.0)
	if big:
		_fx("explosion-gegner", v3(ev.pos, 1.0), 1.4 if not Sim.is_boss(ev.kind) else 4.0)
		trick.stoss(Vector2(signf(ev.pos.x - kpos.x), 0.5), 0.3 if not Sim.is_boss(ev.kind) else 0.8)

func _draw_sites() -> void:
	for g in sim.graves:
		if not sites.has(g.id):
			_site(g.id, "orte/ort-friedhof", v3(g.pos))
	for k: Variant in sites.keys():
		var n: Node3D = sites[k]
		if n.position.distance_to(kpos) > 52.0 * ZOOM_WEIT:
			n.queue_free()
			sites.erase(k)
		else:
			var m: ShaderMaterial = (n as Figur).material_override
			m.set_shader_parameter("kessel", kpos)

func _site(k: Variant, n: String, p: Vector3) -> void:
	var f := _figure(n)
	f.sorting_offset = -3.0
	add_child(f)
	f.position = p
	f.material_override = _site_mat(f)
	sites[k] = f

func _site_mat(f: Figur) -> ShaderMaterial:
	var m := ShaderMaterial.new() # außerhalb der bunten Fläche grau
	m.shader = load("res://scripts/landschaft.gdshader")
	m.set_shader_parameter("radius", 1.0e6) # grau macht es der Filter, siehe farbfleck
	m.set_shader_parameter("bild", (f.sprite_frames.get_frame_texture(f.animation, 0) as AtlasTexture).atlas)
	m.render_priority = P_SCENE
	return m

## Fonduetopf: je Art eine Gabel im Topf. Eine Mischung zählt wie in den Regeln als ihre beiden Zutaten.
func _gaeste() -> Array[Color]:
	if gaeste_bei != sim.taken:
		gaeste_bei = sim.taken
		gaeste = []
		if sim.pot == Sim.K_FONDUE:
			for i in Sim.KINDS:
				if sim.count[i] > 0:
					gaeste.append(TROOP_COLOR[i])
			for i in sim.mixes.size():
				gaeste.append(GOLD)
	return gaeste

func _draw_kettle(delta: float, moving: bool) -> void:
	var s := sim.stage()
	shown_scale = lerpf(shown_scale, STAGE_SCALE[s], minf(1.0, delta * 4.0))
	if sim.player_level > farb_level: # beim Aufstieg schwappt sie kurz über
		farb_schwapp = 1.0
	farb_level = sim.player_level
	farb_schwapp = maxf(0.0, farb_schwapp - delta * 0.9)
	color_r = lerpf(color_r, _ground_goal() * (1.0 + 0.22 * farb_schwapp), minf(1.0, delta * 3.0))
	film.grau = not ganz_bunt()
	if film.grau:
		farbfleck(film.mat)
	else:
		film.mat.set_shader_parameter("radius", 1000.0) # der Filter spart sich dann das Entfärben
	brew = brew.lerp(STAGE_COLOR[s], minf(1.0, delta * 3.0))
	kick = maxf(0.0, kick - delta * 6.0)
	if kick > last_kick:
		kettle.jolt(minf(1.6, kick - last_kick))
	last_kick = kick
	kettle.leben = sim.hp / sim.max_hp
	kettle.saft = brew
	kettle.last = sim.lid_on()
	kettle.wesen.regel(sim.druck, sim.sud, _gaeste(), sim.taken)
	jagdbild.regel()
	var blick := jagdbild.blick()
	kettle.update(delta, kpos, blick, s, shown_scale, cam.global_basis)
	schein.scale = Vector3.ONE * shown_scale
	schein.position = kpos
	schein.offset.y = 3.5 * 128.0 / 5.6
	schein.modulate = Color(HOF.lerp(brew, 0.25), HOF.a)
	schein.visible = not kettle.aus
	var face := cos(blick)
	if absf(face) > 0.25 and summoner.flip_h != (face < 0.0):
		summoner.schau(face < 0.0)
	var life := sim.hp / sim.max_hp
	var danger := clampf((0.45 - life) / 0.3, 0.0, 1.0) * (0.55 + 0.45 * sin(t * 7.0))
	kettle.tint = Color.WHITE.lerp(Color(1.5, 0.55, 0.5), danger)
	_shadow(kpos, 4.6 * shown_scale)
	if moving:
		walk += delta * pace * (2.4 * sim.pace_now + 0.25)
	helfer.lauf(delta, moving)
	summoner.position = kpos + v3(Vector2.from_angle(sim.heading + PI - 0.5)) * (2.2 + 1.2 * shown_scale - helfer.nah)
	_shadow(summoner.position, 1.6)
	kulisse.boden.set_shader_parameter("gc", Vector3(brew.r, brew.g, brew.b))
	kulisse.boden.set_shader_parameter("glow", 0.4 + 0.35 * s)
	_akt_folgen(delta, moving)
	var uhr := Time.get_ticks_usec()
	kulisse.lauf(delta, kpos, rig.position, kettle.takt)
	kulisse.getier.wache(shows, kpos)
	Messung.teil("Kulisse (im Kessel)", uhr)

## Giftwolken und Feuerspuren
func _draw_ground_marks() -> void:
	for cl in sim.clouds:
		_field_at(v3(cl.pos), cl.r * minf(1.0, cl.ttl * 0.7), Color("e06ad0"))
	var laid: Array[int] = [0, 0]
	for g in sim.eggs:
		if g.gross: # zeichnet skillbild.gd
			continue
		var k := 1 if g.hot else 0
		if laid[k] < egg_mm[k].instance_count:
			var wob := 1.0 + 0.09 * sin(t * (22.0 if g.ttl < 2.5 else 3.0) + g.id) # kurz vor dem Schlüpfen zittert es
			var grow := minf(1.0, (16.0 - g.ttl) * 3.0 + 0.3)
			egg_mm[k].set_instance_transform(laid[k], Transform3D(Basis.from_scale(Vector3(grow / wob, grow * wob, 1.0)), v3(g.pos)))
			_shadow(v3(g.pos), 0.6)
			laid[k] += 1
	for k in 2:
		egg_mm[k].visible_instance_count = laid[k]
	var n := 0
	for f in sim.flames:
		if n < flame_mm.instance_count:
			var q := minf(1.0, f.ttl * 0.5) * (0.95 + 0.2 * sin(t * 12.0 + f.id))
			flame_mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(q, q, q)), v3(f.pos)))
			n += 1
	flame_mm.visible_instance_count = n

## Beute hüpft hoch, bleibt kurz in der Luft und saust dann in den Kessel.
func _drop_at(d: Drop, q: float) -> Vector3:
	if d.to == Vector3.INF:
		var k := pow(q, 2.2)
		return d.from.lerp(kpos + Vector3(0, 4.0 * shown_scale, 0), k) + Vector3(0, sin(pow(q, 0.7) * PI) * d.arc, 0)
	return d.from.lerp(d.to, q) + Vector3(0, sin(q * PI) * d.arc, 0)

func _draw_drops(delta: float) -> void:
	var n := 0
	for i in range(drops.size() - 1, -1, -1):
		var d := drops[i]
		d.t += delta * pace / d.dur
		if d.t >= 1.0:
			drops.remove_at(i)
			if d.to == Vector3.INF: # im Kessel angekommen
				if trick.frei > 4.0 and not trick.klein:
					trick.frei -= 1.0
					trick.marke(Trick.GLANZ, kpos + Vector3(randf_range(-0.8, 0.8), 4.0 * shown_scale + 0.4, 0), 1.3, d.color, 0.28, Vector3.ZERO, 0.0)
			elif d.size > 0.55 and d.to.y < 0.2 and randf() < 0.3:
				trick.klecks(d.to, d.size * 1.7, d.color, 1.0)
			continue
		var p := _drop_at(d, d.t)
		var v := (_drop_at(d, d.t + 0.02) - p) / (0.02 * d.dur)
		var im := Vector2(v.dot(trick.bx), v.dot(trick.by)) # Flug im Bild: Tropfen ziehen sich in die Länge
		var lang := clampf(0.85 + im.length() * 0.055, 1.0, 2.3)
		var a := im.angle()
		var g := d.size * minf(1.0, (1.0 - d.t) * 4.0 + 0.35) / sqrt(lang)
		drop_mm.set_instance_transform(n, Transform3D(Basis(Vector3(cos(a), sin(a), 0) * g * lang, Vector3(-sin(a), cos(a), 0) * g, Vector3(0, 0, 1)), p))
		drop_mm.set_instance_color(n, d.color)
		n += 1
	drop_mm.visible_instance_count = n

# ---------------------------------------------------------------- Effekte

func play(ev: Dictionary) -> void:
	if ev.get("warten", 0.0) <= 0.0 or ev.e == "die": # was wartet, kommt gleich noch einmal
		wucht.ereignis(ev)
		wuerze.ereignis(ev)
		kunstbild.ereignis(ev)
		jagdbild.ereignis(ev)
		skills.ereignis(ev)
		gespann.ereignis(ev)
	match ev.e:
		"shot":
			if ev.src == Sim.SRC_IRRLICHT:
				_bolt(v3(ev.from, 1.9), v3(ev.to, 0.8))
				_fx("blitztreffer-tuerkis", v3(ev.to, 0.8), 0.7)
			elif ev.src == Sim.SRC_MIX and ev.r > 0.0: # Kanonenkugel
				_drop(v3(ev.from, 2.0), v3(ev.to, 0.5), Color("5a6478"), 1.0, ev.t, 2.4)
			elif ev.src == Sim.SRC_MIX:
				_bolt(v3(ev.from, 2.6), v3(ev.to, 0.6))
				_fx("blitztreffer-tuerkis", v3(ev.to, 0.8), 1.0)
			elif ev.src == Sim.SRC_KESSEL: # Spucker
				_drop(v3(ev.from, 0.9), v3(ev.to, 0.7), Color("2ee6b0"), 0.5, ev.t, 1.0)
			elif not gespann.wirft: # sonst fliegt schon etwas Eigenes
				_drop(v3(ev.from, 1.2), v3(ev.to, 0.7), kind_color(clampi(ev.src - 1, 0, Sim.KINDS)), 0.85, ev.t, 1.4)
		"throw":
			_drop(v3(ev.from, 1.8), v3(ev.to, 2.2), Color("3a343c"), 0.65, 0.5, 2.5)
		"swing":
			var s: Show = shows.get(ev.id)
			if s != null:
				trick.will_schlagen(s)
		"hurt":
			var s: Show = shows.get(ev.id)
			if s != null:
				reaktion.skill(ev)
				trick.will_treffen(s, ev.src)
		"die":
			var s: Show = shows.get(ev.id)
			if s != null:
				trick.todesart(s, ev.kind)
				if Sim.is_boss(ev.kind): # der Rest kommt, wenn er ausgetaumelt hat
					helfer.jubeln(3.0)
					trick.spaeter(Trick.BOSS_ENDE, trick.boss_weg.bind(s.feet))
					return
				s.z.wart = ev.get("warten", 0.0)
				if ev.kind == Sim.KOLOSS and s.z.wart <= 0.0 and s.f.visible: # der Große steht erst noch einen Augenblick da
					trick.halt(s.feet, 0.08, 4.5)
					if trick.halt_t > 0.0:
						s.z.wart = trick.halt_t
						trick.einschlag(s.feet + trick.by * s.mitte, 6.5)
				if s.z.wart > 0.0: # die Farbe spritzt mit dem Schlag
					trick.spaeter(s.z.wart, _platzt.bind(ev, s))
					return
			_platzt(ev, s)
		"blast":
			var big := maxf(0.7, ev.r * 0.5)
			var rauch := 0 # knallt es überall, bleiben die Wolken kleiner, sonst sieht man die Horde nicht mehr
			for f in fx_root.get_children():
				rauch += 1 if f.has_meta("rauch") else 0
			big *= clampf(1.12 - 0.08 * rauch, 0.6, 1.0) * (0.62 if wuerze.knallt else 0.75 if ev.src == Sim.SRC_KESSEL else 1.0)
			trick.knall = ev.pos
			var gold: bool = ev.src in [Sim.SRC_FEUER, Sim.SRC_FUND, Sim.SRC_MIX]
			_fx("explosion-gold" if gold else "explosion-gruen", v3(ev.pos, 0.6), big)
			if ev.src in [Sim.SRC_SCHLEIM, Sim.SRC_GOLEM, Sim.SRC_FEUER, Sim.SRC_FUND]:
				trick.stoss(Vector2.UP, 0.1 + 0.03 * ev.r)
				trick.klecks(v3(ev.pos), ev.r * 1.3, INK if gold else Color("9fbf2e"), 1.3)
			if big > 1.4:
				trick.marke(Trick.RING, v3(ev.pos, 0.6), big * 5.0, INK, 0.4)
		"chest":
			if (sim.decision or sim.over) and not ev.has("spaet"): # Beute eines Bosses, erst wenn er umgefallen ist
				ev.spaet = true
				trick.spaeter(Trick.BOSS_ENDE + 0.1, play.bind(ev))
				return
			_fx("kraft-gold", v3(ev.pos, 1.0), 1.4 + 0.4 * ev.rare)
			var box := _figure("orte/kiste")
			fx_root.add_child(box)
			box.position = v3(ev.pos)
			_later(box, 1.4)
			for i in 8:
				_splat(v3(ev.pos, 1.0), RARE_COLOR[ev.rare], 2.2, 0.5)
			trick.stoss(Vector2.UP, 0.2 + 0.15 * ev.rare)
			for i in 1 + ev.rare: # es funkelt nach
				trick.spaeter(0.35 + 0.16 * i, trick.marke.bind(Trick.GLANZ, v3(ev.pos, randf_range(0.8, 3.0)) + Vector3(randf_range(-1.3, 1.3), 0, 0), 1.8, RARE_COLOR[ev.rare], 0.4, Vector3.ZERO, 0.0))
		"spit":
			kick = 1.0
			for i in 3:
				_splat(kpos + Vector3(0, 4.2 * shown_scale, 0), brew, 2.6, 0.45)
		"hero": # neuer Anführer, die Landung spielt trick.gd
			if ev.kind < Sim.KINDS:
				heroes[ev.id] = true
				helfer.einmal("angriff")
				kick = 2.0
		"rise": # wieder aus dem Kessel
			kick = maxf(kick, 0.6)
			_splat(kpos + Vector3(0, 4.2 * shown_scale, 0), kind_color(ev.kind), 2.0, 0.5)
		"raise":
			_fx("auftritt-gruen", v3(ev.pos, 0.9), 0.9)
		"combo": # der Kessel schäumt in dieser Farbe über
			_fx("bodenring-gruen", kpos + Vector3(0, 0.2, 0), 1.5 + 0.5 * ev.stufe)
			for i in 4 + 3 * ev.stufe:
				_splat(kpos + Vector3(0, 4.2 * shown_scale, 0), Geschmack.COLOR[ev.g], 3.2, 0.7)
		"grave":
			_fx("bodenring-gruen", v3(ev.pos, 0.2), 3.0)
			shake = maxf(shake, 0.35)
		"emerge":
			if ev.kind >= Sim.KOLOSS or randf() < 0.35:
				_fx("auftritt-gegner", v3(ev.pos, 0.7), 0.7 if ev.kind < Sim.KOLOSS else 1.8)
		"vent":
			helfer.ducken(1.8)
		"pop":
			for i in 2:
				_splat(v3(ev.pos, 0.4), brew if ev.kind == Sim.BLUBB else DROPS[1], 0.7, 0.3)
		"fuse":
			helfer.jubeln(2.4)
			trick.mischen(Sim.MIX[ev.kind - Sim.KINDS])
		"stir":
			for i in 4:
				_splat(kpos + Vector3(0, 4.0 * shown_scale, 0), brew, 4.0, 0.7)
			shake = maxf(shake, 0.5)
		"lid":
			_fx("welle-gegner", kpos + Vector3(0, 1.0, 0), 3.0)
			kettle.jolt(3.0)
			helfer.ducken(1.6)
			trick.staub(kpos, 3.0, 5)
			trick.beben(kpos, 16.0, 7.0)
			trick.halt(kpos, 0.12, 14.0)
			trick.einschlag(kpos + Vector3(0, 4.0, 0), 12.0)
			trick.stoss(Vector2.DOWN, 0.9)
		"lidoff":
			kettle.freu(1.6)
			helfer.jubeln(1.8)
			_fx("explosion-gruen", kpos + Vector3(0, 4.0, 0), 3.0)
			for i in 14:
				_splat(kpos + Vector3(0, 4, 0), brew, 4.0, 0.6)
			kick = 2.5
			trick.einschlag(kpos + Vector3(0, 4.0, 0), 11.0)
			trick.stoss(Vector2.UP, 0.8)
		"eat":
			for u in sim.troops:
				if u.kind == ev.kind and u.dead > 0.0 and u.pos == ev.pos and shows.has(u.id):
					shows[u.id].z.tod = "bissen"
					shows[u.id].z.maul = v3(sim.boss.pos, 1.6) if sim.boss != null else v3(ev.pos)
			_fx("treffer-gegner", v3(ev.pos, 1.0), 2.4)
			for i in 10:
				_splat(v3(ev.pos, 1.0), kind_color(ev.kind), 1.8, 0.5)
			shake = maxf(shake, 0.5)
		"burp":
			_fx("explosion-gruen", v3(ev.pos, 1.5), 3.2)
			for i in 14:
				_splat(v3(ev.pos, 1.5), brew, 4.0, 0.6)
			shake = maxf(shake, 0.7)
		"breath":
			for i in 3:
				_drop(v3(ev.from, 3.0), v3(ev.to, 0.4) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)), DROPS[4] if i % 2 else DROPS[0], 1.0, 0.6 + 0.12 * i, 0.3)
		"slam":
			trick.welle(v3(ev.pos), ev.r * 2.0)
			trick.staub(v3(ev.pos), minf(1.9, ev.r * 0.5), 4)
			trick.beben(v3(ev.pos), ev.r + 0.8, 5.0)
			trick.stoss(Vector2.DOWN, 0.15)
		"alarm":
			_shout(v3(ev.pos, 3.0))
		"camp":
			_site("lager%s" % ev.pos, "orte/ort-lagerfeuer", v3(ev.pos))
		"steal":
			_drop(v3(ev.pos, 1.2), Vector3.INF, Color("ffbfe0"), 0.55, 1.2, 2.0)
		"patched":
			_fx("kraft-gold", kpos + Vector3(0, 3.0, 0), 3.5)
			shake = 0.8
		"kettle":
			if _spaeter(ev):
				return
			trick.kessel_getroffen(ev.dmg)
			wucht.topf(ev)
			if ev.dmg > 20.0:
				helfer.ducken(0.9)
				shake = maxf(shake, 0.25 if not Sim.is_boss(ev.kind) else 0.9)
		"roll": # Rollmops nimmt Anlauf
			for i in 4:
				_splat(v3(ev.pos, 0.3), Color("cdbfa8"), 1.4, 0.45)
		"beat": # Trommelschlag
			if _spaeter(ev):
				return
			trick.welle(v3(ev.pos), ev.r * (2.0 if ev.roll else 1.5)) # kommt dauernd, deshalb nur ein dünner Pinselring
			for i in (8 if ev.roll else 3):
				_splat(v3(ev.pos, 2.0), DROPS[i % 5], ev.r * 0.6, 0.4)
			if ev.roll:
				shake = maxf(shake, 0.1)
		"pull": # Fangarme
			for from: Vector2 in ev.from:
				_arm(v3(ev.pos, 1.6), v3(from, 0.7), Color("ff4fa8"))
		"egg":
			_splat(v3(ev.pos, 0.5), Color("fff6e0") if not ev.hot else DROPS[0], 0.6, 0.3)
		"slip": # Bananenschale
			for i in 3:
				_splat(v3(ev.pos, 0.3), Color("ffe23c"), 1.6, 0.5)
		"freeze": # Stoppuhr
			_fx("welle-gruen", kpos + Vector3(0, 1.0, 0), 4.0)

## Dicker Strich mit Tuscherand. Beide Farben in einer Fläche, sonst liegt manchmal die Tusche oben.
func _strich(im: ImmediateMesh, pts: Array[Vector3], dick: Array[float], side: Vector3, lagen: Array) -> void:
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for l: Array in lagen:
		im.surface_set_color(l[1])
		for i in pts.size() - 1:
			var a: Vector3 = side * l[0] * dick[i]
			var b: Vector3 = side * l[0] * dick[i + 1]
			for p: Vector3 in [pts[i] - a, pts[i] + a, pts[i + 1] - b, pts[i + 1] - b, pts[i] + a, pts[i + 1] + b]:
				im.surface_add_vertex(p)
	im.surface_end()

## Fangarm: dicker gebogener Schlauch mit Tuscherand
func _arm(from: Vector3, to: Vector3, c: Color) -> void:
	if fx_root.get_child_count() >= MAX_FX or from.distance_to(to) < 0.5:
		return
	var im := ImmediateMesh.new()
	var side := (to - from).cross(cam.global_basis.z).normalized()
	var pts: Array[Vector3] = []
	var dick: Array[float] = []
	for i in 11:
		var q := i / 10.0
		pts.append(from.lerp(to, q) + side * sin(q * TAU) * 0.35 + Vector3(0, sin(q * PI) * 0.8, 0))
		dick.append(1.0 - 0.45 * q)
	_strich(im, pts, dick, side, [[0.3, INK], [0.19, c]])
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = bolt_mat
	fx_root.add_child(mi)
	_later(mi, 0.16)

func _later(n: Node, sec: float) -> void:
	var tw := n.create_tween()
	tw.tween_interval(sec)
	tw.tween_callback(n.queue_free)

## Reihenfolge der Effekte: Der erste Knall liegt vor den Figuren, jeder weitere am selben Fleck dahinter. Vor dem Bauch des Kessels bleibt es frei.
func _vorn(pos: Vector3, size: float, n: String) -> float:
	if trick.fahrt_dur > 0.0 or size < 1.5: # großer Moment oder kleiner Funke
		return 2.0
	var tief := cam.global_basis.z
	var topf := kpos + Vector3(0, 3.4 * shown_scale, 0)
	var weg := pos - topf
	if Vector2(weg.dot(trick.bx), weg.dot(trick.by)).length() < 1.6 * shown_scale + size * 0.8:
		return minf(2.0, (kpos - pos).dot(tief) + 0.7)
	if n.begins_with("explosion") or n.begins_with("welle"):
		for f in fx_root.get_children():
			if f is Figur and f.has_meta("gross") and f.position.distance_to(pos) < 3.5:
				return -2.5
	return 2.0

## Gezeichneter Effekt, läuft einmal durch.
func _fx(n: String, pos: Vector3, size: float) -> void:
	if size >= 1.3 and (n.begins_with("explosion") or n.begins_with("welle")): # die Umgebung spürt den Knall
		kulisse.stoss(pos, 4.0 + 2.4 * size)
	if fx_root.get_child_count() >= MAX_FX:
		return
	var f := _figure("effekte/" + n)
	f.basis = cam.basis.scaled(Vector3.ONE * size * REST)
	f.sorting_offset = _vorn(pos, size, n)
	f.flip_h = randf() < 0.5 # sonst sieht jeder Knall gleich aus
	f.speed_scale = sqrt(pace)
	if n.begins_with("explosion"):
		f.set_meta("rauch", true)
	if size >= 1.5 and (n.begins_with("explosion") or n.begins_with("welle")):
		f.set_meta("gross", true)
	fx_root.add_child(f)
	f.position = pos
	var still := trick.halt_t if pos.distance_to(trick.halt_ort) < trick.halt_r else 0.0
	if still > 0.0: # das Einschlagbild bleibt so lange stehen wie die Figuren
		f.frame = 1
		f.speed_scale = 0.0
		f.create_tween().tween_property(f, "speed_scale", sqrt(pace), 0.0).set_delay(still)
	_later(f, still + f.sprite_frames.get_frame_count("spielen") / f.sprite_frames.get_animation_speed("spielen") / sqrt(pace))

func _drop(from: Vector3, to: Vector3, c: Color, size: float, dur: float, arc: float) -> void:
	if drops.size() >= drop_mm.instance_count:
		return
	var d := Drop.new()
	d.from = from
	d.to = to
	d.color = c
	d.size = size
	d.dur = maxf(0.05, dur)
	d.arc = arc
	drops.append(d)

## Farbspritzer, landet ein Stück weiter auf dem Boden.
func _splat(pos: Vector3, c: Color, far: float, size: float) -> void:
	var a := randf() * TAU
	var to := pos + Vector3(cos(a), 0, sin(a)) * randf_range(0.6, 1.4) * far
	to.y = 0.1
	_drop(pos, to, c, size * randf_range(0.7, 1.3), randf_range(0.9, 1.5), randf_range(0.8, 1.8) * sqrt(far))

## Ausrufezeichen: Diese Gruppe hat genug gesehen und greift an.
func _shout(pos: Vector3, pixel := 0.012) -> void:
	var l := Label3D.new()
	l.text = "!"
	l.font = load("res://stil/lobster.ttf")
	l.pixel_size = pixel
	l.font_size = 160
	l.outline_size = 44
	l.modulate = Color("ff2f1e")
	l.outline_modulate = Color("f6ebd2")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 7
	l.outline_render_priority = 6
	l.position = pos
	fx_root.add_child(l)
	var tw := l.create_tween().set_speed_scale(pace)
	tw.tween_property(l, "position:y", pos.y + 1.0, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

## Gezackter Blitz mit Tuscherand
func _bolt(from: Vector3, to: Vector3) -> void:
	if fx_root.get_child_count() >= MAX_FX or from.distance_to(to) < 0.1:
		return
	var im := ImmediateMesh.new()
	var side := (to - from).cross(cam.global_basis.z).normalized()
	var pts: Array[Vector3] = [from]
	for i in range(1, 5):
		pts.append(from.lerp(to, i / 5.0) + side * (0.45 if i % 2 else -0.45))
	pts.append(to)
	_strich(im, pts, [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], side, [[0.24, INK], [0.12, Color("9ff4ff")]])
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = bolt_mat
	fx_root.add_child(mi)
	_later(mi, 0.12)
