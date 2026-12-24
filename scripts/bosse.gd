class_name Bosse
extends RefCounted
## Schauspiel der Bosse. Sucht in jedem Bild die passende gezeichnete Bewegung aus, die Regeln wissen nichts davon.
##
## Jede Bewegung gibt es in drei Fassungen: heil, angeschlagen ("laufen-2") und fast besiegt ("laufen-3").
## Neue Bosse: Bilder mit tools/werkstatt/bosse.py zeichnen, Besonderheiten in _lage() eintragen.

const VOR := 0.95 # so viele Spielsekunden vor dem Schlag holt ein Boss aus
const STUFEN: Array[float] = [0.66, 0.33] # Rest Leben, ab dem er mitgenommen aussieht
const EINMALIG := ["auftritt", "spott", "wut", "angriff", "getroffen"]

class Rolle: # was ein Boss gerade spielt
	var stufe := 0
	var akt := "" # läuft einmal durch und endet dann
	var t := 0.0 # Bilder seit Beginn
	var lage := "" # Dauerzustand im letzten Bild
	var lt := 0.0
	var da := false # der Auftritt ist gespielt
	var luft := false

var w: World
var rollen := {} # Show -> Rolle
var geladen := {} # Boss-Art -> vorbereitete Dateien
var bestellt := {} # Mischungen, die gerade im Hintergrund laden

func _init(world: World) -> void:
	w = world

func start() -> void:
	rollen.clear()
	geladen.clear()

static func ist(s: World.Show) -> bool:
	return s.boss

func rolle(s: World.Show) -> Rolle:
	if not rollen.has(s.z): # die Haltung wandert mit, wenn der Deckel sein Bild wechselt
		rollen[s.z] = Rolle.new()
	return rollen[s.z]

## Eine einmalige Bewegung von außen: Schlag, Zucken, Wut, Spott.
func tat(s: World.Show, akt: String) -> void:
	var r := rolle(s)
	if not s.f.sprite_frames.has_animation(akt):
		return
	if akt == "getroffen" and (r.akt != "" or s.z.holt or r.lage not in ["laufen", "warten", "zieht", "greift", "geblendet"]):
		return
	if akt == "angriff" and r.akt == "angriff" and r.t < 8.0: # erst ausschwingen
		return
	if akt == "spott" and r.akt in ["wut", "angriff"]:
		return
	r.akt = akt
	r.t = 0.0

## Was alle Bosse in dieser Welt gerade zeigen sollen
func alle(akt: String) -> void:
	for s: World.Show in w.shows.values():
		if ist(s) and not s.freund:
			tat(s, akt)

## Wohin gehört dieser Boss gerade? Und holt er schon aus (0 bis 1, darunter: nein)?
func _lage(s: World.Show, u: Sim.Unit, geht: bool) -> Array:
	var sim := w.sim
	var ruhe := "laufen" if geht else "warten"
	var bald := 1.0 - u.cd / VOR if u.cd < VOR and u.emerge <= 0.0 else -1.0
	var topf := u.pos.distance_to(sim.kp)
	if u.akt == Flucht.BENOMMEN and s.f.sprite_frames.has_animation("ko"):
		return ["ko", -1.0]
	match s.name.get_file():
		"boss-umruehrer":
			if u.akt == Flucht.ZIELT:
				return ["warten", 1.0 - u.akt_t / Flucht.STURM_ZIEL]
			if u.akt == Flucht.STUERMT:
				return ["sturm", -1.0]
			var nah := topf <= Sim.KETTLE_R + Sim.E_REACH[Sim.BOSS] + 0.6 or u.target != null and u.target.pos.distance_squared_to(u.pos) < 6.0
			return [ruhe, bald if nah else -1.0]
		"boss-deckel":
			return ["flug" if u.air > 0.0 else ruhe, -1.0]
		"boss-deckel-sitz":
			return ["warten", bald]
		"boss-deckel-benommen":
			return ["warten", -1.0]
		"boss-feinschmecker":
			if u.home > 0.0:
				return ["satt", -1.0]
			if u.akt == Flucht.ZIELT:
				return ["warten", 1.0 - u.akt_t]
			if u.akt == Flucht.SCHLUERFT:
				return ["schluerft", -1.0]
			if u.hold < VOR: # hat ein Opfer im Blick
				for t in sim.troops:
					if t.dead <= 0.0 and t.air <= 0.0 and t.pos.distance_squared_to(u.pos) < 12.0:
						return [ruhe, 1.0 - maxf(0.0, u.hold) / VOR]
			return [ruhe, bald if topf < Sim.KETTLE_R + 2.0 else -1.0]
		"boss-western-duellant":
			if u.home > 0.0:
				return ["liegt", -1.0]
			var duell: float = sim.get("duel") # steht in western.gd und volldampf.gd
			if duell > 0.0:
				return ["duell", 1.0 - duell / VOR if duell < VOR else -1.0]
			if u.akt == Flucht.ZIELT:
				return ["warten", clampf(1.0 - u.akt_t / Flucht.SCHUSS_ZIEL, 0.0, 1.0)]
			return [ruhe, bald if u.hold > 0.3 else -1.0]
		"boss-western-abkuppler":
			if u.look == 2 or u.air > 0.0:
				return ["benommen", -1.0]
			return ["zieht" if u.look == 3 else ruhe, bald if u.look == 3 or topf < Sim.KETTLE_R + 3.4 else -1.0]
		"boss-western-gegenzug":
			if u.air > 0.0:
				return ["flug", -1.0]
			for t in sim.troops:
				if t.dead <= 0.0 and t.air <= 0.0 and t.pos.distance_squared_to(u.pos) < 16.0:
					return [ruhe, bald]
			return [ruhe, -1.0]
		"boss-krimi-obermotte":
			if u.akt == Flucht.ZIELT:
				return ["warten", 1.0 - u.akt_t / Finster.STURZ_ZIEL]
			return ["sturz" if u.akt == Flucht.STUERMT else "laufen", -1.0]
		"boss-krimi-kommissar":
			return [ruhe, bald if topf < Sim.KETTLE_R + 3.0 else -1.0]
		"boss-krimi-schattenmann":
			if u.look == 2:
				return ["geblendet", -1.0]
			return ["greift" if u.look == 1 else ruhe, bald if u.look == 1 and topf < Sim.KETTLE_R + 2.6 else -1.0]
	return [ruhe, bald]

## In jedem Bild: Bewegung und Einzelbild setzen
func spiel(s: World.Show, u: Sim.Unit, delta: float, moving: bool, geht: bool) -> void:
	var r := rolle(s)
	var tempo := sqrt(clampf(w.pace / Sim.PACE, 0.5, 6.0)) if moving else 0.8
	var rest := u.hp / maxf(1.0, u.max_hp)
	var stufe := (1 if rest < STUFEN[0] else 0) + (1 if rest < STUFEN[1] else 0)
	if stufe > r.stufe: # es wird ernst: Wutanfall
		r.stufe = stufe
		if s.z.art == "":
			_wechsel(s, r)
	var l := _lage(s, u, geht)
	if l[0] != r.lage:
		if r.lage == "flug" and s.name.ends_with("gegenzug") and r.akt == "" and rest > STUFEN[1]:
			tat(s, "spott")
		if l[0] in ["satt", "liegt", "benommen", "geblendet", "flug", "duell", "sturm", "schluerft", "ko"]: # das geht vor
			r.akt = ""
		r.lage = l[0]
		r.lt = 0.0
	if not r.da and s.z.art == "":
		r.da = true
		if r.akt == "" and s.f.sprite_frames.has_animation("auftritt"):
			tat(s, "auftritt")
	r.lt += delta * tempo
	var holt: bool = l[1] >= 0.0 or s.z.schlag_in > 0.0
	s.z.holt = holt
	if r.akt != "":
		var a := _fassung(s, r.akt, r.stufe)
		r.t += delta * tempo * s.f.sprite_frames.get_animation_speed(a)
		var n := s.f.sprite_frames.get_frame_count(a)
		var weicht: bool = r.akt != "angriff" and holt and l[1] > 0.45 # der nächste Schlag wird immer angekündigt
		if r.t < n and not weicht and not (r.akt == "angriff" and holt and r.t > n * 0.5 and l[1] > 0.1):
			s.act = 0.1 if r.akt == "angriff" else 0.0
			_zeig(s.f, a, int(r.t))
			return
		r.akt = ""
	if holt:
		var a := _fassung(s, "ausholen", r.stufe)
		var n := s.f.sprite_frames.get_frame_count(a)
		var k: float = clampf(l[1] if l[1] >= 0.0 else 1.0, 0.0, 1.0)
		var b := int(k * 1.15 * (n - 1))
		s.act = 0.1
		_zeig(s.f, a, b if b < n - 4 else n - 4 + int(r.lt * 24.0) % 4) # oben angekommen zittert er vor Kraft
		return
	var a := _fassung(s, r.lage, r.stufe)
	if r.lage in ["laufen", "warten"]:
		if s.f.animation != a:
			s.f.animation = a
		w.trick.bild(s.f, u.id, r.lage == "laufen", s.z.eigen)
	else:
		_zeig(s.f, a, int(r.lt * s.f.sprite_frames.get_animation_speed(a)))

func _fassung(s: World.Show, akt: String, stufe: int) -> String:
	var sf := s.f.sprite_frames
	for i in range(stufe, 0, -1):
		if sf.has_animation("%s-%d" % [akt, i + 1]):
			return "%s-%d" % [akt, i + 1]
	return akt if sf.has_animation(akt) else "warten"

func _zeig(f: Statist, anim: String, k: int) -> void:
	if f.animation != anim:
		f.animation = anim
	f.speed_scale = 0.0
	k %= f.sprite_frames.get_frame_count(anim)
	if f.frame != k:
		f.frame = k

## Nächste Schadensstufe: ein Knall, ein paar Brocken, dann tobt er
func _wechsel(s: World.Show, r: Rolle) -> void:
	var mitte := s.feet + w.trick.by * s.mitte * s.size
	r.akt = ""
	tat(s, "wut")
	w._fx("explosion-gegner", mitte, 2.6)
	for i in 7:
		w._splat(mitte, [World.INK, Trick.FAHL][i % 2], 4.5, 0.8)
	w.trick.einschlag(mitte, 9.0)
	w.trick.stoss(Vector2.UP, 0.7)
	w.trick.halt(s.feet, 0.12)
	w.kettle.freu(1.2)

# ---------------------------------------------------------------- K.-o.

## Der Deckel fällt immer in seiner laufenden Gestalt um
func ko(s: World.Show) -> void:
	rollen.erase(s.z)
	if not s.f.sprite_frames.has_animation("ko"):
		if s.name.begins_with("figuren/boss-deckel"):
			var f := w.schar.neu("figuren/boss-deckel")
			f.schau(s.left)
			f.position = s.f.position
			s.f.queue_free()
			s.f = f
		else:
			return
	s.f.animation = "ko"
	s.f.speed_scale = 0.0

func ko_bild(s: World.Show, t: float) -> void:
	var sf := s.f.sprite_frames
	if t < 0.16 and sf.has_animation("getroffen-3"):
		_zeig(s.f, "getroffen-3", 0)
	elif sf.has_animation("ko"):
		_zeig(s.f, "ko", int(t * sf.get_animation_speed("ko")))

# ---------------------------------------------------------------- Vorladen

## Die Bilder eines Bosses sind groß. In der Welle davor werden sie nebenbei geladen, danach wieder vergessen.
func vorladen() -> void:
	var sim := w.sim
	if sim.wave + 1 < sim.wave_kinds.size():
		var nr := sim.wave_kinds[sim.wave + 1] - Sim.W_BOSS1
		var arten := sim.boss_kinds()
		if nr >= 0 and nr < arten.size() and not geladen.has(arten[nr]):
			for k: int in geladen:
				for n: String in geladen[k]:
					w.held.erase(n.get_file())
			geladen.clear()
			var u := Sim.Unit.new()
			u.kind = arten[nr]
			var n := w._name_of(u, true)
			var namen: Array = [n]
			if n == "figuren/boss-deckel":
				namen = World.LID.map(func(x: String) -> String: return "figuren/" + x)
			geladen[arten[nr]] = namen
			for x: String in namen:
				ResourceLoader.load_threaded_request("res://stil/%s.tres" % x)
	for k: int in geladen:
		for n: String in geladen[k]:
			var p := "res://stil/%s.tres" % n
			if not w.held.has(n.get_file()) and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
				w.held[n.get_file()] = ResourceLoader.load_threaded_get(p)
				w.zeig_kurz(w.held[n.get_file()])
	_mischungen()

## Stehen beide Zutaten auf dem Feld, kommt das Bild der Mischung schon im Hintergrund. Sonst hakt es genau im großen Moment.
func _mischungen() -> void:
	for i in Sim.MIX.size():
		var n: String = World.TROOP[Sim.KINDS + i]
		if w.held.has(n):
			continue
		var p := "res://stil/figuren/%s.tres" % n
		if bestellt.has(n):
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
				w.held[n] = ResourceLoader.load_threaded_get(p)
				w.zeig_kurz(w.held[n])
				bestellt.erase(n)
		elif w.sim.count[Sim.MIX[i][0]] > 0 and w.sim.count[Sim.MIX[i][1]] > 0:
			bestellt[n] = true
			ResourceLoader.load_threaded_request(p)
