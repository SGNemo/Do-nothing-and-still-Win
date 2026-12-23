class_name Platz
extends RefCounted
## Macht das Getümmel lesbar: Figuren rücken im Bild ein Stück auseinander, Freund und Feind etwas mehr als Gleiche,
## und niemand steht vor oder direkt hinter dem Kessel. Nur im Bild, die Orte in den Regeln bleiben, wie sie sind.
## Der Versatz steht in Show.platz (Meter am Boden) und wird in world.gd zum Ort der Figur addiert.

const WEIT := 1.9 # weiter weicht im Gedränge niemand aus
const TOPF_WEIT := 3.0 # rund um den Kessel darf es mehr sein
const ZELLE := 2.4
const TIEF := 0.62 # nach oben und unten im Bild reicht weniger Abstand, man sieht ja noch den Kopf
const TAKT := 40.0
const FRONT := 1.25 # so viel mehr Abstand halten Freund und Feind

const HALB: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0)] # die andere Hälfte schaut zurück

var w: World
var ort := PackedVector2Array() # wahrer Ort
var bild := PackedVector2Array() # wo sie im Bild stehen
var breit := PackedFloat32Array()
var seite := PackedByteArray()
var fest := PackedByteArray() # 1: schiebt andere, rückt aber selbst nicht
var nummer := PackedInt32Array()
var druck := PackedVector2Array()
var uhr := 1.0

func _init(world: World) -> void:
	w = world

## Vor dem Zeichnen, rechnet aber höchstens TAKT-mal je Sekunde. Dazwischen rutscht jeder mit Show.trieb weiter. Neue Figuren kommen ab ihrem zweiten Bild dazu.
func rechne(delta: float) -> void:
	uhr += delta
	if uhr < 1.0 / TAKT:
		return
	delta = uhr
	uhr = 0.0
	ort.clear()
	bild.clear()
	breit.clear()
	seite.clear()
	fest.clear()
	nummer.clear()
	var boss_nah := false
	for list: Array in [w.sim.troops, w.sim.minions, w.sim.enemies]:
		var feind := is_same(list, w.sim.enemies)
		for u: Sim.Unit in list:
			var s: World.Show = w.shows.get(u.id)
			if s == null:
				continue
			if u.dead > 0.0 or u.air > 0.0 or feind and u.kind == Sim.DECKEL and u.look == 1:
				s.trieb = Vector2.ZERO
				continue
			var starr := w.sitzt_fest(u, feind)
			if s.boss and u.pos.distance_squared_to(w.sim.kp) < 100.0:
				boss_nah = true
			if starr:
				s.platz = Vector2.ZERO
				s.trieb = Vector2.ZERO
			ort.append(u.pos)
			bild.append(u.pos + s.platz)
			breit.append(s.wide * 0.5 * s.size * (0.8 if not feind and u.kind == Sim.BLUBB else 1.0))
			seite.append(1 if feind else 0)
			fest.append(1 if starr else 0)
			nummer.append(u.id)
	# Hohe Hüte dicht davor verschwinden hinter dem Kessel. Nur Bosse dürfen nach ihm greifen.
	if w.kettle.sorting_offset < 10.0: # im Schlussbild steht er ohnehin ganz vorn
		w.kettle.sorting_offset = 1.0 if boss_nah else 2.6
	var n := ort.size()
	druck.resize(n)
	druck.fill(Vector2.ZERO)
	_paare(n)
	var dt := minf(delta, 0.05)
	for i in n:
		if fest[i] == 1:
			continue
		var s: World.Show = w.shows[nummer[i]]
		var p := s.platz * (1.0 - 1.6 * dt) + (druck[i] * minf(9.0 * dt, 0.25)).limit_length(5.0 * dt)
		var grenze := WEIT
		var weg := _vom_topf(bild[i], breit[i], _hoch(s))
		if weg != 0.0:
			p.x += clampf(weg * 6.0, -7.0, 7.0) * dt
			grenze = TOPF_WEIT
		elif p.length_squared() > WEIT * WEIT: # kommt vom Kessel zurück, nicht springen
			grenze = maxf(WEIT, s.platz.length() - 2.0 * dt)
		s.trieb = (p.limit_length(grenze) - s.platz) / dt

## Nachbarn schieben sich gegenseitig weg. Raster, damit auch eine volle Horde billig bleibt.
func _paare(n: int) -> void:
	var kopf := {}
	var naechster := PackedInt32Array()
	naechster.resize(n)
	var gross: Array[int] = []
	for i in n:
		if breit[i] > ZELLE * 0.6: # Bosse passen in keine Zelle
			gross.append(i)
			continue
		var c := Vector2i((bild[i] / ZELLE).floor())
		naechster[i] = kopf.get(c, -1)
		kopf[c] = i
	for c: Vector2i in kopf: # jedes Paar kommt genau einmal dran
		var nachbarn: Array[int] = []
		for d in HALB:
			var j: int = kopf.get(c + d, -1)
			while j >= 0:
				nachbarn.append(j)
				j = naechster[j]
		var i: int = kopf[c]
		while i >= 0:
			for j in nachbarn:
				_schieb(i, j)
			var j := naechster[i]
			while j >= 0:
				_schieb(i, j)
				j = naechster[j]
			i = naechster[i]
	for g in gross:
		for j in n:
			if j != g and (breit[j] <= ZELLE * 0.6 or j > g):
				_schieb(j, g)

func _schieb(i: int, j: int) -> void:
	var d := bild[i] - bild[j]
	var r := breit[i] + breit[j]
	if absf(d.x) >= r * FRONT: # die meisten scheiden hier schon aus
		return
	if seite[i] != seite[j]:
		r *= FRONT
	d.y /= TIEF
	var q := d.length_squared()
	if q >= r * r:
		return
	var l := sqrt(q)
	if l < 0.05: # genau aufeinander: jeder in eine andere Richtung
		d = Vector2.from_angle(nummer[i] * 2.4)
		l = 1.0
		q = 0.0
	var k := d * ((r - (l if q > 0.0 else 0.0)) / l)
	k.y *= TIEF
	if fest[j] == 1:
		druck[i] += k
	elif fest[i] == 1:
		druck[j] -= k
	else:
		druck[i] += k * 0.5
		druck[j] -= k * 0.5

## Höhe samt Hüten, in Metern
func _hoch(s: World.Show) -> float:
	var h := s.mitte / 0.42
	if s.tracht != null:
		for hut in s.tracht.hute:
			if not hut.faellt:
				h = maxf(h, hut.y + hut.b.region_rect.size.y * hut.b.pixel_size)
	return h * s.size

## Wie weit zur Seite muss jemand, damit der Kessel frei steht? Dahinter und davor zählt der Bauch, dicht davor auch die Beine.
## Wer hoch ist, verdeckt den Bauch auch noch von weiter vorn: 0.8 Meter im Bild je Meter am Boden.
func _vom_topf(p: Vector2, r: float, hoch: float) -> float:
	var d := p - Vector2(w.kpos.x, w.kpos.z)
	var g := w.shown_scale
	if d.y > maxf(1.5 * g, (hoch - 2.5 * g) / 0.8) or d.y < -5.4 * g:
		return 0.0
	var halb := (1.7 if d.y < -1.2 * g else 1.35) * g + r * 0.8
	if absf(d.x) >= halb:
		return 0.0
	return (halb - absf(d.x)) * (1.0 if d.x >= 0.0 else -1.0)
