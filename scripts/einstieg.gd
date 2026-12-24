class_name Einstieg
extends Control
## Einstieg für neue Spieler: Was im ersten Run und im Kino erst später auftaucht, und kurze Tipps des Kessels.
## Reine Darstellung, die Sim weiß davon nichts. Jeder Tipp kommt genau einmal, gemerkt unter "gesehen" im Spielstand.
## Wer schon drei Runs hatte, als es das hier noch nicht gab, sieht keine Tipps (siehe Save._clean).
## Geheime Mischungen kommen hier nie vor, auch nicht als Andeutung.

## Im allerersten Run ab diesem Level zu sehen, danach immer
const AB := {"auslassen": 3, "combo": 2, "neuziehen": 4, "merken": 5, "zeichen": 4, "wellen": 4, "klein": 6}
const HALT := 7.5 # so lange bleibt ein Tipp im Kampf stehen
const PAUSE := 4.0 # und so lange ist danach Ruhe

const TEXT := {
	# Bei den Karten
	"karte": "Such dir eine Zutat aus. Sie wirkt bis zum Ende. Kämpfen tun wir dann ganz allein.",
	"leiste": "Besiegte Gegner füllen die goldene Leiste. Ist die Welle geschafft, darfst du wieder wählen.",
	"auslassen": "Nichts dabei? Dann nimm nichts. Ab jetzt sammelst du mehr XP, dafür gibt es bald eine Karte extra. Ab und zu lohnt sich das, ständig nicht.",
	"zeichen": "Die kleinen Zeichen verraten, welche Werte eine Art noch braucht, um aufzusteigen.",
	"combo": "Jede Art hat zwei Geschmäcker. Ab zwei Arten mit demselben gibt es eine Combo, mit drei und vier wird sie besser.",
	"gold": "Eine gelbe Karte! Damit steigt eine Art auf. Auf Stufe 4 rastet sie aus, und dann bricht der Damm.",
	"fragen": "Oben siehst du, was kommt. Trägt eine Karte denselben Hut, trifft sie genau diese Gegner doppelt.",
	"gewuerz": "Ein Gewürz! Es hilft nur bestimmten Truppen. Wem, siehst du unten auf der Karte.",
	"handel": "Ein Tauschgeschäft. Oben steht, was du bekommst, rot darunter, was es kostet.",
	"meister": "Eine Meisterkarte! Davon gibt es nur eine pro Run, und sie ändert den ganzen Plan.",
	"neuziehen": "Nur Murks dabei? Hier gibt es andere Karten. Aber nur ein paar Mal pro Run.",
	"merken": "Mit der Nadel merkst du dir eine Karte. Sie liegt dann beim nächsten Mal wieder da.",
	"klein": "Hast du nebenbei zu tun? Dieser Knopf schiebt mich in die Ecke. Ich melde mich, wenn es Karten gibt.",
	"ruhm": "Ruhm gibst du später im Kino aus. Den gibt es auch, wenn ich zerbreche.",
	# Im Kampf
	"zusehen": "Fertig! Jetzt lehn dich zurück und schau zu.",
	"kiste": "Kisten gehen von allein auf. Was drin ist, gilt sofort.",
	"voll": "Blubb! Ich werde voller. Jetzt halte ich mehr aus.",
	"knapp": "Autsch! Zerbreche ich, ist der Film vorbei. Ein bisschen flicke ich mich selbst.",
	# Im Kino
	"k-relikte": "Dein erster Ruhm! Auf der Leinwand gibt es dafür Relikte. Die helfen in jedem Run.",
	"k-aufgaben": "Die Plakate sind Aufgaben. Dafür gibt es neue Truppen und mehr.",
	"k-buch": "Das Rezeptbuch merkt sich, wen du getroffen hast.",
	"k-kessel": "Ein neuer Kessel ist da! Rechts kannst du ihn aussuchen. Er hat eigene Regeln.",
	"k-stufe": "Gewonnen! Jetzt gibt es eine härtere Vorstellung, mit mehr Ruhm."}

var hud: Hud
var save: Save # leer: keine Tipps, nichts versteckt
var tafel := PanelContainer.new()
var text: Label
var hand := Hand.new()
var jetzt := "" # dieser Tipp steht gerade da
var im_kampf := false
var rest := 0.0 # im Kampf: so lange noch, danach Ruhe bis -PAUSE
var gewaehlt := false # in diesem Run schon eine Karte genommen

## Weißer Handschuh, der auf etwas zeigt und dabei wippt
class Hand extends Control:
	var ziel: Control
	var rand := Vector2.LEFT # von dieser Seite zeigt er hin
	var stelle := 0.5 # wo an dieser Seite, 0 bis 1
	var t := 0.0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func zeig(auf: Control, von := Vector2.LEFT, wo := 0.5) -> void:
		ziel = auf
		rand = von
		stelle = wo
		rotation = (-von).angle()
		visible = auf != null
		if visible:
			_process(0.0)
	func _process(delta: float) -> void:
		if not is_instance_valid(ziel) or not ziel.is_visible_in_tree():
			modulate.a = 0.0
			return
		modulate.a = 1.0
		t += delta
		var r := Rect2(ziel.global_position, ziel.size * ziel.get_global_transform().get_scale())
		var p := r.position + r.size * (Vector2(0.0 if rand.x < 0.0 else 1.0, stelle) if rand.x != 0.0 else Vector2(stelle, 0.0 if rand.y < 0.0 else 1.0))
		if rand == Vector2.UP and ziel is Requisite.Karte: # im Bild der Karte, darüber hängt das Levelschild
			p.y += 82.0
		global_position = p + rand * (6.0 + 9.0 * absf(sin(t * 3.6)))
		global_position.x = maxf(global_position.x, 84.0 + 9.0 * absf(sin(t * 3.6)) * rand.x) if rand == Vector2.LEFT else global_position.x # ganz im Bild, auch am linken Rand
	func _strich(a: Vector2, b: Vector2, w: float, c: Color) -> void:
		draw_line(a, b, c, w, true)
		draw_circle(a, w * 0.5, c, true, -1.0, true)
		draw_circle(b, w * 0.5, c, true, -1.0, true)
	func _draw() -> void: # Fingerspitze im Nullpunkt, der Rest liegt links davon
		for durch in 2:
			var c := Ui.INK if durch == 0 else Color("fffdf6")
			var w := 7.0 if durch == 0 else 0.0
			_strich(Vector2(-7, 0), Vector2(-30, 1), 13.0 + w, c)
			_strich(Vector2(-36, 6), Vector2(-46, 8), 28.0 + w, c)
			_strich(Vector2(-27, 11), Vector2(-34, 11), 11.0 + w, c)
			_strich(Vector2(-28, 20), Vector2(-36, 20), 10.0 + w, c)
			_strich(Vector2(-34, -11), Vector2(-26, -15), 11.0 + w, c)
			_strich(Vector2(-62, -6), Vector2(-62, 22), 11.0 + w, Ui.INK if durch == 0 else Ui.GOLD)
		draw_line(Vector2(-23, 5.5), Vector2(-33, 6), Ui.INK, 2.0, true)
		draw_line(Vector2(-23, 15.5), Vector2(-34, 15.5), Ui.INK, 2.0, true)

# ---------------------------------------------------------------- Regeln

static func erster_run(s: Save) -> bool:
	return s != null and int(s.data.zahlen.runs) == 0

## Was im Run schon angeboten wird: im ersten nur Gewürze, im zweiten dazu Tauschgeschäfte, ab dem dritten auch Meisterkarten.
static func kartensorten(s: Save) -> int:
	return mini(3, 1 + int(s.data.zahlen.runs))

## Was im Kino schon zu sehen ist. Hängt nur an Zahlen im Spielstand, ältere Stände sehen also alles.
static func im_kino(s: Save, was: String) -> bool:
	var runs := int(s.data.zahlen.runs)
	match was:
		"aufgaben", "relikte":
			return runs >= 1
		"buch":
			return runs >= 2
		"kessel":
			return runs >= 3 or _neuer_kessel(s) or int(s.data.stufe_frei) > 0
		"filme":
			return s.world_open(1)
	return true

static func _neuer_kessel(s: Save) -> bool:
	return range(1, Meta.POTS.size()).any(func(i: int) -> bool: return s.pot_open(i))

## Worauf der Kessel im Kino als Nächstes zeigt, leer: auf nichts
static func kino_tipp(s: Save) -> String:
	if erster_run(s):
		return ""
	var geht := {
		"k-relikte": s.relics().is_empty() and s.glory_free() >= Meta.cost(0),
		"k-aufgaben": true,
		"k-buch": im_kino(s, "buch"),
		"k-kessel": _neuer_kessel(s),
		"k-stufe": int(s.data.stufe_frei) > 0}
	for id: String in geht:
		if geht[id] and not s.data.gesehen.has(id):
			return id
	return ""

static func merken(s: Save, id: String) -> void:
	if id != "" and not s.data.gesehen.has(id):
		s.data.gesehen.append(id)
		s.store()

## Ist das im laufenden Run schon zu sehen? Gilt auch für das kleine Fenster.
func zeigt(was: String) -> bool:
	if hud.sim.nackt: # im Versuch zählt nur der Kampf
		return was in ["neuziehen", "klein"] or was == "auslassen" and not hud.sim.offer.any(hud.sim.can_take)
	if not erster_run(save) or hud.sim == null or hud.sim.player_level >= AB[was]:
		return true
	return was == "auslassen" and not hud.sim.offer.any(hud.sim.can_take) # niemand darf festsitzen

# ---------------------------------------------------------------- Tipps im Run

func _init(h: Hud) -> void:
	hud = h

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	tafel.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, Ui.INK, 18, 5))
	tafel.mouse_filter = MOUSE_FILTER_IGNORE
	tafel.set_anchors_preset(PRESET_CENTER_BOTTOM)
	tafel.grow_horizontal = GROW_DIRECTION_BOTH
	tafel.grow_vertical = GROW_DIRECTION_BEGIN
	tafel.z_index = 2 # über Sprüngen wie „Stufe 2!“
	add_child(tafel)
	var h := Ui.line(tafel, 10)
	h.add_child(Icon.make("@topf-alt", 40))
	text = Ui.label(h, "", 17, Ui.INK)
	text.size_flags_vertical = SIZE_SHRINK_CENTER
	add_child(hand)
	weg()

func start(s: Save) -> void:
	save = s
	gewaehlt = false
	rest = -PAUSE
	weg()

func weg() -> void:
	jetzt = ""
	tafel.hide()
	hud.dazu.modulate.a = 1.0
	hand.zeig(null)

func _neu(id: String) -> bool:
	return save != null and not hud.klein.visible and not save.data.gesehen.has(id)

func _zeig(id: String, auf: Control = null, von := Vector2.LEFT, wo := 0.5) -> void:
	jetzt = id
	im_kampf = not hud.sim.paused
	text.text = TEXT[id]
	tafel.show()
	tafel.reset_size()
	tafel.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 148 if id == "leiste" else 122) # zwischen den Knöpfen der Kartenwahl und dem Filmstreifen
	tafel.pivot_offset = tafel.size * 0.5
	tafel.scale = Vector2(1.15, 0.7) # platscht kurz auf wie alles hier
	create_tween().tween_property(tafel, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	hud.dazu.modulate.a = 1.0 if im_kampf else 0.0 # dort steht jetzt der Tipp
	hand.zeig(auf, von, wo)
	merken(save, id)

## Beim Level-up: höchstens ein Tipp
func karten() -> void:
	weg()
	var l := hud.sim.player_level
	if _neu("karte"):
		_zeig("karte")
	elif _neu("leiste") and l >= 2:
		_zeig("leiste", hud.xp_bar, Vector2.UP, 0.12)
	elif _neu("combo") and l >= AB.combo and _karte(_macht_combo) != null:
		_zeig("combo") # der Aufkleber „Combo“ zeigt selbst, welche Karte gemeint ist
	elif _neu("auslassen") and l >= AB.auslassen:
		_zeig("auslassen", hud.keep_btn)
	elif _neu("gold") and _karte(func(id: String) -> bool: return id[0] == "l") != null:
		_zeig("gold", _karte(func(id: String) -> bool: return id[0] == "l"), Vector2.UP, 0.13)
	elif _neu("zeichen") and l >= AB.zeichen and _karte(_hat_zeichen) != null:
		_zeig("zeichen", hud.unit_row) # dort stehen sie auch, und die Hand verdeckt nichts
	elif _neu("fragen") and l >= AB.wellen + 1 and _karte(_hat_hut) != null:
		_zeig("fragen", hud.programm, Vector2.DOWN)
	elif _neu("meister") and _sorte("m") != null:
		_zeig("meister", _sorte("m"), Vector2.UP, 0.13)
	elif _neu("handel") and _sorte("p") != null:
		_zeig("handel", _sorte("p"), Vector2.UP, 0.13)
	elif _neu("gewuerz") and _sorte("g") != null:
		_zeig("gewuerz", _sorte("g"), Vector2.UP, 0.13)
	elif _neu("neuziehen") and l >= AB.neuziehen:
		_zeig("neuziehen", hud.redeal_btn, Vector2.RIGHT)
	elif _neu("merken") and l >= AB.merken:
		_zeig("merken", hud.card_row.get_child(-1).get_node("Nadel"), Vector2.RIGHT)
	elif _neu("klein") and l >= AB.klein:
		_zeig("klein", hud.small_btn, Vector2.DOWN)

func _macht_combo(id: String) -> bool:
	return not Hud.combo_hits(hud.sim, hud.sim.new_taste(id)).is_empty()

func _hat_zeichen(id: String) -> bool:
	return id[0] == "t" and hud.sim.missing(Sim.num(id)).max() > 0

func _hat_hut(id: String) -> bool:
	return Fragen.gesucht(hud.sim, id) > 0.0

func _sorte(s: String) -> Control:
	return _karte(func(id: String) -> bool: return id[0] == s)

func _karte(passt: Callable) -> Control:
	for i in hud.sim.offer.size():
		if passt.call(hud.sim.offer[i]):
			return hud.card_row.get_child(i)
	return null

func boss_frage() -> void:
	weg()
	if _neu("ruhm"):
		_zeig("ruhm") # ohne Handschuh, er soll niemanden zum Aufhören drängen

func genommen(etwas: bool) -> void:
	weg()
	gewaehlt = gewaehlt or etwas
	rest = -PAUSE + 2.6 # erst platscht die Farbe

func draw(delta: float) -> void:
	var s := hud.sim
	if save == null or s.paused or s.over:
		if s.over and jetzt != "":
			weg()
		return
	rest -= delta
	if jetzt != "":
		if rest <= 0.0:
			weg()
		return
	if rest > -PAUSE:
		return
	if _neu("zusehen") and gewaehlt:
		_im_kampf("zusehen")
	elif _neu("knapp") and s.hp < s.max_hp * 0.5:
		_im_kampf("knapp", hud.hp_bar, Vector2.RIGHT)
	elif _neu("kiste") and s.chests > 0:
		_im_kampf("kiste")
	elif _neu("voll") and s.stage() > 0:
		_im_kampf("voll", hud.stage_label, Vector2.RIGHT)

func _im_kampf(id: String, auf: Control = null, von := Vector2.LEFT) -> void:
	_zeig(id, auf, von)
	rest = HALT
