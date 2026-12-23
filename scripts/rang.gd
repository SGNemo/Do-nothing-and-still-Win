class_name Rang
## Je höher die Stufe einer Truppe, desto prächtiger ihr Hut. Ausgerastete stehen auf einem Strahlenkranz.
## Reine Darstellung: Hüte sind Kinder der Figur und machen deshalb alles mit, was trick.gd mit ihr anstellt.
## Bilder und Kopfstellen: stil/rang, gezeichnet und vermessen von tools/werkstatt/figuren/rang.py.

const FALL := 7.5 # aus dieser Höhe fällt ein neuer Hut, in Metern
const SCHWERE := 34.0
const NACH_TAKT := 0.07 # so viel später bekommt der Nächste seinen Hut

class Hut:
	var b: Sprite3D
	var frisch := true
	var y := 0.0 # Höhe über dem Fuß in Metern, vor der Größe der Figur
	var v := 0.0
	var kopf := 0.0 # wo der Kopf im letzten Bild war
	var kv := 0.0
	var x := 0.0
	var dreh := 0.0 # wackelt dem Kopf hinterher
	var dv := 0.0
	var q := 1.0 # gestaucht
	var qv := 0.0
	var faellt := false
	var gross := 1.0

class Tracht: # alles, was eine Figur trägt
	var art: String
	var stufe := 0
	var hute: Array[Hut] = []
	var gross := 0.0 # Kranz am Boden
	var gv := 0.0
	var wart := -1.0 # so lange noch, bis der neue Hut kommt
	var neu := 0
	var anim := ""
	var stellen: Array = []

var tafel: Texture2D
static var maske: Dictionary # Name -> [Ausschnitt, Aufsetzpunkt]
static var koepfe: Dictionary # Truppe -> Bewegung -> je Bild PackedFloat32Array (x, y, Neigung je Kopf)

var w: World
var auftritt := {} # Arten, deren großer Auftritt noch aussteht
var zuletzt: Array[int] = []
var boden: MultiMesh # die Strahlenkränze, ein Zeichenaufruf für alle
var kraenze := 0

func _init(world: World) -> void:
	w = world

func laden() -> void:
	if tafel != null:
		return
	tafel = load("res://stil/rang/huete.png")
	if not maske.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://stil/rang/rang.json"))
	for k: String in d.huete:
		var a: Array = d.huete[k]
		maske[k] = [Rect2(a[0], a[1], a[2], a[3]), Vector2(a[4], a[5])]
	for n: String in d.kopf:
		koepfe[n] = {}
		for anim: String in d.kopf[n]:
			var je: Array[PackedFloat32Array] = []
			for bild: Array in d.kopf[n][anim]:
				var p := PackedFloat32Array()
				for h: Array in bild:
					p.append_array([h[0], h[1], h[2]])
				je.append(p)
			koepfe[n][anim] = je

func start(sim: Sim) -> void:
	laden()
	if boden == null:
		var r: Rect2 = maske.kranz[0]
		var flach := PlaneMesh.new()
		flach.size = Vector2.ONE
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = tafel
		m.albedo_color = Color(0.80, 0.70, 0.52) # matter als die Figuren
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.uv1_scale = Vector3(r.size.x / tafel.get_width(), r.size.y / tafel.get_height(), 1.0)
		m.uv1_offset = Vector3(r.position.x / tafel.get_width(), r.position.y / tafel.get_height(), 0.0)
		m.no_depth_test = true
		m.render_priority = World.P_RING
		boden = w._multi(flach, m, 48, false)
	auftritt.clear()
	zuletzt.assign(sim.level)

## Zum Vorwärmen: einmal winzig zeigen
func probe() -> Sprite3D:
	return _bild("kranz", 0.0003)

func _bild(n: String, pixel: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tafel
	s.region_enabled = true
	s.region_rect = maske[n][0]
	s.centered = false
	s.shaded = false
	s.no_depth_test = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.pixel_size = pixel
	s.sorting_use_aabb_center = false
	s.set_meta("punkt", maske[n][1])
	_wende(s, false)
	return s

static func _wende(s: Sprite3D, links: bool) -> void:
	var p: Vector2 = s.get_meta("punkt")
	var g := s.region_rect.size
	s.flip_h = links
	s.offset = Vector2(-(g.x - p.x) if links else -p.x, -(g.y - p.y))

## In jedem Bild, nachdem alle Figuren stehen
func lauf(delta: float) -> void:
	var sim := w.sim
	for k in Sim.KINDS:
		if sim.level[k] > zuletzt[k] and sim.level[k] >= Sim.MAX_LEVEL:
			auftritt[k] = true
		zuletzt[k] = sim.level[k]
	kraenze = 0
	var nr := 0
	for u in sim.troops:
		var s: World.Show = w.shows.get(u.id)
		if s == null or u.kind >= Sim.KINDS:
			continue
		_trag(s, sim.level[u.kind], u, nr, delta)
		nr += 1
	boden.visible_instance_count = kraenze
	for a in w.trick.akte: # auch auf dem Weg zurück in den Kessel behält man den Hut auf
		if a.s.tracht != null:
			_folge(a.s.tracht, a.s, delta)

## Der Geist einer gefallenen Truppe bekommt dieselben Sachen.
func erben(g: World.Show, art: int) -> void:
	if art >= Sim.KINDS or w.sim.level[art] < 2:
		return
	var t := _tracht(g)
	_zieh_an(t, g, w.sim.level[art], false)

func _tracht(s: World.Show) -> Tracht:
	var t := Tracht.new()
	t.art = s.name.get_file()
	s.tracht = t
	return t

func _trag(s: World.Show, stufe: int, u: Sim.Unit, nr: int, delta: float) -> void:
	var t := s.tracht
	if t == null:
		t = _tracht(s)
		_zieh_an(t, s, stufe, false)
	if u.dead > 0.0:
		if stufe != t.stufe:
			_zieh_an(t, s, stufe, false)
		return
	if stufe != t.stufe and t.wart < 0.0:
		if u.air > 0.0 or w.trick.frei_tempo:
			_zieh_an(t, s, stufe, false)
		else:
			t.wart = 0.12 + nr * NACH_TAKT
	if t.wart >= 0.0:
		t.wart -= delta
		if t.wart < 0.0:
			_wechsel(t, s, stufe)
	_folge(t, s, delta)
	if t.stufe >= 4 and u.air <= 0.0:
		_kranz(t, s, minf(delta, 0.05))

## Neue Sachen an. fallend: Sie kommen von oben.
func _zieh_an(t: Tracht, s: World.Show, stufe: int, fallend: bool) -> void:
	for h in t.hute:
		h.b.queue_free()
	t.hute.clear()
	t.stufe = stufe
	t.anim = ""
	if stufe < 2 or not koepfe.has(t.art):
		return
	stufe = mini(stufe, 4)
	var n: int = koepfe[t.art]["warten"][0].size() / 3
	for i in n:
		var st := stufe if i == 0 else stufe - 1 # im Schwarm trägt der Anführer den größten
		if st < 2:
			continue
		var h := Hut.new()
		h.b = _bild("%s-%d" % [t.art, st], s.f.pixel_size)
		h.gross = 0.85 if st == 4 else 1.0
		s.f.add_child(h.b)
		h.faellt = fallend
		h.y = FALL + 0.5 * i
		t.hute.append(h)
	t.gross = 0.0 if fallend else 1.0

## Der alte Hut fliegt in hohem Bogen davon, der neue fällt vom Himmel.
func _wechsel(t: Tracht, s: World.Show, stufe: int) -> void:
	for h in t.hute:
		_weg(h, s)
	t.hute.clear()
	_zieh_an(t, s, stufe, true)
	s.z.hv = maxf(s.z.hv, 5.0) # hüpft vor Freude
	s.z.wach = true

func _weg(h: Hut, s: World.Show) -> void:
	var b := h.b
	b.reparent(w.fx_root)
	b.sorting_offset = 2.0
	var von := b.position
	var seite := 1.0 if s.left else -1.0
	var basis := b.basis
	var tw := b.create_tween().set_speed_scale(w.trick._tempo())
	tw.tween_method(func(k: float) -> void:
		b.position = von + w.trick.bx * seite * 5.0 * k + w.trick.by * (9.0 * k - 13.0 * k * k)
		b.basis = Basis(w.trick.bx.cross(w.trick.by), -seite * 9.0 * k) * basis.scaled(Vector3.ONE * (1.0 - 0.5 * k)), 0.0, 1.0, 0.75)
	tw.tween_callback(b.queue_free)

func _folge(t: Tracht, s: World.Show, delta: float) -> void:
	if t.stufe < 2 or not koepfe.has(t.art):
		return
	var f := s.f
	if t.anim != String(f.animation):
		t.anim = f.animation
		t.stellen = koepfe[t.art].get(t.anim, [])
	var p: PackedFloat32Array = t.stellen[f.frame] if f.frame < t.stellen.size() else PackedFloat32Array()
	var px := f.pixel_size
	var dt := minf(delta, 0.05)
	var f_links := -1.0 if f.flip_h else 1.0
	for i in t.hute.size():
		var h := t.hute[i]
		h.b.visible = p.size() > i * 3
		if not h.b.visible: # löst sich gerade in eine Wolke auf
			continue
		h.b.modulate = f.modulate
		if h.b.flip_h != f.flip_h:
			_wende(h.b, f.flip_h)
		_haengt(h, Vector2(p[i * 3] * px * f_links, p[i * 3 + 1] * px), dt)
		if h.faellt and h.v == 0.0 and h.y == h.kopf:
			h.faellt = false
			_sitzt(t, s, i)
		var a := p[i * 3 + 2] * f_links + h.dreh
		var c := cos(a)
		var sn := sin(a)
		var breit := h.gross / sqrt(h.q)
		h.b.transform = Transform3D(Vector3(c, sn, 0) * breit, Vector3(-sn, c, 0) * h.q * h.gross, Vector3(0, 0, 1), Vector3(h.x, h.y, 0))
		_reihe(h.b, f, 0.02 + 0.01 * i)
## Godot zeichnet nach dem Abstand zur Kamera, und der ist oben am Kopf ein anderer als in der Mitte der Figur.
## So liegt ein Teil trotzdem immer knapp vor (oder mit vor < 0 hinter) seiner Figur, und nie über einer, die weiter vorn steht.
func _reihe(b: Sprite3D, f: Figur, vor: float) -> void:
	var auge := w.cam.global_position
	var mitte := f.global_transform * f.get_aabb().get_center() if f.sorting_use_aabb_center else f.global_position
	b.sorting_offset = auge.distance_to(b.global_position) - auge.distance_to(mitte) + f.sorting_offset + vor

## Wie auf einem alten Filmplakat, dreht sich langsam unter den Füßen. Liegt am Boden, damit er niemanden verdeckt.
func _kranz(t: Tracht, s: World.Show, dt: float) -> void:
	if t.hute.is_empty() or not t.hute[0].faellt: # springt auf, sobald der Hut sitzt
		t.gv += ((1.0 - t.gross) * 260.0 - t.gv * 13.0) * dt
		t.gross = clampf(t.gross + t.gv * dt, 0.0, 1.7)
	if kraenze >= boden.instance_count or t.gross < 0.02 or s.f.position.y - s.z.hop > 0.7: # wer auf einem Wagen steht, hat unter sich keinen Boden
		return
	var g := t.gross * clampf(s.wide * 1.7, 2.8, 3.8) * (1.0 + 0.05 * absf(sin(w.trick.wipp * PI)))
	boden.set_instance_transform(kraenze, Transform3D(Basis(Vector3.UP, w.t * 0.35).scaled(Vector3.ONE * g), Vector3(s.feet.x, 0.045, s.feet.z)))
	kraenze += 1

## Der Hut liegt nur auf: Er hebt ab, wenn der Kopf schnell nach unten geht, und schwingt nach.
func _haengt(h: Hut, ziel: Vector2, dt: float) -> void:
	if dt <= 0.0:
		return
	if h.frisch:
		h.frisch = false
		if not h.faellt:
			h.y = ziel.y
		h.kopf = ziel.y
		h.x = ziel.x
	h.kv = lerpf(h.kv, clampf((ziel.y - h.kopf) / dt, -8.0, 8.0), 0.35)
	h.kopf = ziel.y
	h.dv += (-(ziel.x - h.x) * 24.0 - h.dreh * 190.0 * dt - h.dv * 11.0 * dt)
	h.dreh = clampf(h.dreh + h.dv * dt, -0.2, 0.2)
	h.x = ziel.x
	h.v -= SCHWERE * dt
	h.y += h.v * dt
	if h.y <= h.kopf:
		if h.v < -4.0:
			h.qv -= minf(14.0, -h.v)
		h.y = h.kopf
		h.v = 0.0 if h.faellt else clampf(h.kv * 0.6, 0.0, 2.4)
	elif not h.faellt and h.y > h.kopf + 0.14:
		h.y = h.kopf + 0.14
		h.v = minf(h.v, 0.0)
	h.qv += ((1.0 - h.q) * 420.0 - h.qv * 16.0) * dt
	h.q = clampf(h.q + h.qv * dt, 0.45, 1.4)

## Plopp, der neue Hut sitzt.
func _sitzt(t: Tracht, s: World.Show, i: int) -> void:
	var tr := w.trick
	var oben := s.feet + tr.by * s.mitte * 2.2
	s.z.q = 0.6 if t.stufe < 4 else 0.42
	s.z.qv = 0.0
	s.z.wach = true
	if i > 0:
		return
	var kind := World.TROOP.find(t.art)
	if t.stufe < 4:
		tr.marke(Trick.GLANZ, oben, 2.4, Trick.CREME, 0.32, Vector3.ZERO, 0.0)
		for k in 4:
			w._splat(oben, World.kind_color(kind), 1.6, 0.45)
		tr.staub(s.feet, 0.9)
		return
	s.z.hv = 10.0
	for k in 9: # Konfetti
		w._splat(oben, World.DROPS[k % 5], 2.8, 0.55)
	tr.staub(s.feet, 1.5, 4)
	if auftritt.erase(kind):
		_grosser_auftritt(s, oben)

## Einmal je Art und Run: Diese Truppe rastet aus.
func _grosser_auftritt(s: World.Show, oben: Vector3) -> void:
	var tr := w.trick
	tr.beben(s.feet, 11.0, 6.0)
	tr.einschlag(s.feet + tr.by * s.mitte * 1.5, 11.0)
	tr.halt(s.feet, 0.16, 6.0)
	tr.fahrt(s.feet + tr.by * s.mitte, 0.14, 1.5)
	tr.stoss(Vector2.DOWN, 0.7)
	w._fx("kraft-gold", s.feet + Vector3(0, 1.0, 0), 2.6)
	w.kettle.freu(1.6)
	var plakat := _bild("kranz", s.f.pixel_size) # für einen Augenblick geht hinter ihm die Sonne auf
	s.f.add_child(plakat)
	var mitte := Vector3(0, s.mitte * 1.4, 0)
	var tw := plakat.create_tween().set_speed_scale(tr._tempo())
	tw.tween_method(func(k: float) -> void:
		var g := 1.9 * minf(1.0, k * 7.0) * (1.0 - smoothstep(0.75, 1.0, k)) + 0.01
		plakat.transform = Transform3D(Basis(Vector3(0, 0, 1), k * 1.6).scaled(Vector3.ONE * g), mitte)
		_reihe(plakat, s.f, -0.02), 0.0, 1.0, 1.3)
	tw.tween_callback(plakat.queue_free)
	for i in 16:
		w._splat(oben, World.DROPS[i % 5], 4.5, 0.65)
	for i in 5: # es funkelt nach
		tr.spaeter(0.25 + 0.14 * i, tr.marke.bind(Trick.GLANZ, oben + tr.bx * randf_range(-2.0, 2.0) + tr.by * randf_range(-1.5, 1.5), 2.2, World.GOLD, 0.4, Vector3.ZERO, 0.0))
