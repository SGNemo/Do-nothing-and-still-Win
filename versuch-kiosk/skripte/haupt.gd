extends Node2D
## Startoptionen nach "--" (nur zum Prüfen und Filmen):
## ab=Sekunden vorspulen, karten=n1,p13,m1 (n neu, p Pfeil, m mehr), saat=1, bot=klug|blind, bis=Sekunden, foto=pfad, ui=0, zaeh=1, hand=1 (nach dem Vorspulen nicht mehr wählen)
var s: Sim
var b: Bild
var h := Handy.new()
var k := Klang.new()
var rest := 0.0
var lief := 0.0
var tempo := 1
var o := {ab = "0", karten = "", saat = "", bis = "0", bot = "", ui = "1", foto = "", gross = "1", zaeh = "", hand = "", zeiten = ""}
var messung := Vector3.ZERO
const Bots = preload("res://werkzeug/bots.gd")

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("="); if t.size() == 2: o[t[0]] = t[1]
	add_child(k)
	var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl); cl.add_child(h); h.klang = k; h.visible = o.ui == "1"; h.befehl.connect(_befehl)
	var c := ConfigFile.new(); if c.load("user://stand.cfg") == OK: h.rekord = c.get_value("stand", "rekord", 0)
	_neu()

func _neu() -> void:
	if b: b.queue_free()
	rest = 0.0
	s = Sim.new(int(o.saat) if o.saat != "" else randi()); s.laut = false; s.zaeh = o.zaeh != ""
	while s.weg < float(o.ab) and s.ende == 0: s.tick(); _bot()
	s.laut = true; b = Bild.new(); add_child(b); move_child(b, 0); b.aufbauen(s); b.gross = float(o.gross); b.sichtweite *= b.gross
	for i in Sim.SCHEIBEN: s.tick(); b.schritt()
	h.neu(s)

func _bot() -> void:
	if s.angebot.is_empty(): return
	if o.karten != "":
		var l: PackedStringArray = o.karten.split(",")
		if s.gewaehlt < l.size():
			var c := l[s.gewaehlt]; s.angebot = [{art = {n = "neu", m = "mehr", p = "pfeil"}[c[0]], a = int(c[1]), b = int(c[2]) if c.length() > 2 else 0}]; s.nimm(0)
	elif o.bot != "": s.nimm(Bots.waehle(s, o.bot))

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if h.pause: return
	lief += delta; rest += delta * tempo
	while rest >= Sim.DT:
		rest -= Sim.DT
		var vorher := s.ende
		var t0 := Time.get_ticks_usec(); s.tick(); var t1 := Time.get_ticks_usec()
		k.schritt(s.ereignisse, s.ereignisse.size() / 6.0); b.schritt()
		if o.zeiten != "": messung += Vector3((t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0, 1)
		if vorher == 0 and s.ende != 0: _schluss()
		if o.hand == "": _bot()
	b.bild(rest, delta * tempo); k.licht(s.licht, delta, s.ende >= 0)
	if float(o.bis) > 0.0 and lief >= float(o.bis):
		if o.foto != "": get_viewport().get_texture().get_image().save_png(o.foto)
		if o.zeiten != "": print("Regeln %.2f ms, Bild vorbereiten %.2f ms je Schritt (30 je Sekunde), Zombies %d" % [messung.x / messung.z, messung.y / messung.z, s.n])
		get_tree().quit()

func _schluss() -> void:
	k.eins("da" if s.ende == 1 else "leer", -9.0)
	if s.tote > h.rekord:
		h.rekord = s.tote; var c := ConfigFile.new(); c.set_value("stand", "rekord", s.tote); c.save("user://stand.cfg")

func _befehl(n: String) -> void:
	match n:
		"weiter": h.pause = false
		"neu": h.pause = false; o.ab = "0"; _neu()
		"ton": k.umschalten()
		"fenster": _fenster()
		"ende": get_tree().quit()

func _fenster() -> void:
	var w := get_window(); w.mode = Window.MODE_WINDOWED if w.mode != Window.MODE_WINDOWED else Window.MODE_FULLSCREEN

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo: return
	match e.keycode:
		KEY_ESCAPE, KEY_SPACE: h.pause = not h.pause
		KEY_M: k.umschalten()
		KEY_T: tempo = 2 if tempo == 1 else 1
		KEY_F11, KEY_F: _fenster()
		KEY_ENTER: if s.ende != 0: _befehl("neu")
