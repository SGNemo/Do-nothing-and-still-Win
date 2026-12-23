class_name Beschwoerer
extends RefCounted
## Was der Beschwörer neben dem Kessel treibt: Er rennt in Panik, wedelt Luft zu, duckt sich, jubelt, wirft Zutaten nach,
## liest im Rezeptbuch und nascht. Reine Darstellung. Bilder: tools/werkstatt/figuren/zauberer.py

const EINMAL: Array[String] = ["angriff", "faxen", "wirft", "kostet", "stolpert"]
const NAH := {"wedelt": 0.75, "kostet": 0.6, "wirft": 0.3, "duckt": -0.7} # so viel rückt er an den Kessel heran, in Metern
# Was er tut, wenn nichts los ist, je Kessel anders. Bei Oma wird genascht, neben dem Schnellkochtopf döst niemand.
const MUSSE: Array = [["liest", "faxen", "kostet"], ["liest", "liest", "wedelt"], ["kostet", "liest", "kostet", "faxen"], ["kostet", "faxen", "liest"]]

var w: World
var f: Statist
var nah := 0.0
var duck := 0.0
var jubel := 0.0
var duck_ruhe := 0.0
var musse := 4.0 # so lange noch, bis ihm im Stehen langweilig wird
var tut := "" # was er gerade aus Langeweile tut
var tut_t := 0.0
var letzte := -1
var stolpern := 15.0
var karten := -1

func _init(welt: World, figur: Statist) -> void:
	w = welt
	f = figur

func start() -> void:
	nah = 0.0
	duck = 0.0
	jubel = 0.0
	tut = ""
	karten = -1
	stolpern = randf_range(10.0, 20.0)
	_schleife("warten")

func ducken(sek: float) -> void:
	if sek > 1.2 or duck_ruhe <= 0.0: # kleine Treffer kommen dauernd
		duck = maxf(duck, sek)
		duck_ruhe = 4.0
		jubel = 0.0

func jubeln(sek: float) -> void:
	jubel = maxf(jubel, sek)
	duck = 0.0

func einmal(was: String) -> void:
	if duck <= 0.0 and jubel <= 0.0:
		f.speed_scale = 0.8 if was == "faxen" else 1.0
		f.play(was)

func _schleife(was: String) -> void:
	if f.animation != was or not f.is_playing():
		f.play(was)
	f.speed_scale = 1.0

func lauf(delta: float, moving: bool) -> void:
	_waehlen(delta, moving)
	nah = lerpf(nah, NAH.get(String(f.animation), 0.0), minf(1.0, delta * 4.0))

func _waehlen(delta: float, moving: bool) -> void:
	var sim := w.sim
	var geht := moving and sim.pace_now > 0.15
	duck = maxf(0.0, duck - delta)
	jubel = maxf(0.0, jubel - delta)
	duck_ruhe -= delta
	if sim.taken != karten: # eine Karte ging in den Kessel, er wirft gleich etwas hinterher
		if karten >= 0:
			einmal("wirft")
		karten = sim.taken
	var brenzlig := sim.hp < sim.max_hp * 0.35 or sim.will_bang()
	if duck > 0.0 and not geht:
		return _schleife("duckt")
	if jubel > 0.0:
		return _schleife("jubelt")
	if String(f.animation) in EINMAL and f.is_playing() and (f.animation in ["angriff", "wirft"] or geht == (f.animation == &"stolpert")):
		return
	if geht:
		tut = ""
		musse = randf_range(1.5, 4.0)
		if brenzlig or duck > 0.0:
			w._play(f, "rennt")
			w.trick.bild(f, "beschwoerer", 0, true)
			return
		stolpern -= delta
		if stolpern <= 0.0:
			stolpern = randf_range(16.0, 32.0)
			return einmal("stolpert")
		w._play(f, "laufen")
		w.trick.bild(f, "beschwoerer", 0, true)
		return
	if brenzlig or sim.druck == 2:
		return _schleife("wedelt")
	if tut != "":
		tut_t -= delta
		if tut_t > 0.0:
			return _schleife(tut)
		tut = ""
	musse -= delta
	if musse <= 0.0:
		musse = randf_range(3.0, 7.0)
		var liste: Array = MUSSE[sim.pot]
		letzte = (letzte + 1 + randi() % (liste.size() - 1)) % liste.size()
		var was: String = liste[letzte]
		if was in EINMAL:
			return einmal(was)
		tut = was
		tut_t = randf_range(3.5, 6.5)
		return _schleife(was)
	w._play(f, "warten")
	w.trick.bild(f, "beschwoerer", 0, false)
