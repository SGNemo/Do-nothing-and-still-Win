class_name Ui
extends RefCounted
## Gemeinsame Bausteine für Kino, Ergebnis und Anzeige im Run.

const GOLD := Color("ffc93a")
const PALE := Color("f9f0dc")
const DIM := Color("cdbfa8")
const INK := Color("1a1218")
const PANEL := Color("2a2026")
const PAPER := Color("f6ebd2")
const PAPER_DIM := Color("7a675c")
const RED := Color("c8413e")
const LOBSTER: FontFile = preload("res://stil/lobster.ttf") # Überschriften
const TEXT: FontFile = preload("res://stil/fraunces.ttf") # alles andere
## Größere Schrift (Einstellungen, Startoption schrift=1). Kleine Schrift wächst um 4, ab 36 bleibt alles, wie es ist.
static var gross := false

## Bilder der Relikte, Reihenfolge wie Sim.R_...
const RELIC_PIC: Array[String] = ["r0", "r1", "r2", "r3", "r4", "r5", "r6", "r7", "r8", "r9", "r10", "r11", "r12", "r13", "r14", "r15", "r16", "r17", "r18", "r19"]
const BOSS_PIC: Array[String] = ["@boss-umruehrer", "@boss-deckel", "@boss-feinschmecker",
	"@boss-western-duellant", "@boss-western-abkuppler", "@boss-western-gegenzug", "@boss-krimi-schattenmann", "@boss-krimi-obermotte", "@boss-krimi-kommissar"]
const BOSS_NAME: Array[String] = ["Der Umrührer", "Der Deckel", "Der Feinschmecker", "Der Duellant", "Der Abkuppler", "Der Gegenzug", "Der Schattenmann", "Die Obermotte", "Der Kommissar"]

## Gezeichnete Fläche, siehe tusche.gd. Form: blatt, karte, ticket, band, stern, blase
static func box(c: Color, border: Color, r: int, pad: int, form := "blatt") -> Tusche:
	return Tusche.neu(form, c, border, r, pad)

## So groß ist Schrift n gerade. Für alles, was selbst zeichnet oder Text ausmisst: get_string_size(…, Ui.punkt(16))
static func punkt(n: int) -> int:
	return n + clampi(roundi((36 - n) * 0.25), 0, 4) if gross else n

## Schriftgröße setzen, die beim Umstellen mitwächst. label, title, block und button tun das von selbst.
static func schrift(c: Control, n: int) -> void:
	c.set_meta("schrift", n)
	c.add_theme_font_size_override("font_size", punkt(n))

## Nach dem Umstellen: alles unter n auf die neue Größe. Wer mehr tun muss, hat eine Methode neue_schrift().
static func nachziehen(n: Node) -> void:
	if n is Control:
		if n.theme != null and n.theme.has_meta("spiel"):
			n.theme.default_font_size = punkt(18)
		if n.has_meta("schrift_breit"):
			Requisite.passend(n, n.get_meta("schrift"), n.get_meta("schrift_breit"))
		elif n.has_meta("schrift"):
			schrift(n, n.get_meta("schrift"))
	for c in n.get_children():
		nachziehen(c)
	if n.has_method("neue_schrift"):
		n.call("neue_schrift")

static func theme() -> Theme:
	var th := Theme.new()
	var text: FontFile = TEXT
	text.fallbacks = [ThemeDB.fallback_font] # für Zeichen, die Fraunces nicht hat
	th.default_font = TEXT
	th.default_font_size = punkt(18)
	th.set_meta("spiel", true) # siehe nachziehen
	th.set_color("font_color", "Label", PALE)
	th.set_stylebox("panel", "PanelContainer", box(PANEL, INK, 16, 16))
	button_look(th, PAPER)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(st, "Button", INK)
	th.set_color("font_disabled_color", "Button", Color("5c5048"))
	var bar := box(PANEL, INK, 8, 0)
	bar.wurf = Vector2.ZERO
	th.set_stylebox("background", "ProgressBar", bar)
	# Kurze Erklärungen an der Maus: ein kleiner Zettel
	th.set_stylebox("panel", "TooltipPanel", box(PAPER, INK, 8, 8))
	th.set_color("font_color", "TooltipLabel", INK)
	return th

static func button_look(th: Theme, c: Color) -> void:
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		th.set_stylebox(st, "Button", _state(box(c, INK, 10, 8), st, GOLD))

static func _state(s: Tusche, st: String, hover: Color) -> Tusche:
	match st:
		"hover":
			return s.in_farbe(hover)
		"pressed": # eingedrückt: kein Schlagschatten mehr
			var p := s.in_farbe(hover.darkened(0.12))
			p.wurf = Vector2.ZERO
			return p
		"disabled":
			var d := s.in_farbe(Color("b9ab92"))
			d.wurf = Vector2.ZERO
			return d
	return s

## Eigene Farbe und Form für einen Knopf. Ohne hover wird er beim Überfahren heller.
static func paint(b: Button, c: Color, hover := Color.WHITE, r := 10, border := INK, form := "blatt") -> void:
	look(b, box(c, border, r, 8, form), hover if hover != Color.WHITE else c.lightened(0.35))

static func look(b: Button, s: Tusche, hover: Color) -> void:
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, _state(s, st, hover))
	b.add_theme_stylebox_override("disabled", s)

static func label(p: Node, text := "", size := 18, c := PALE) -> Label:
	var l := Label.new()
	l.text = text
	schrift(l, size)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l

static func title(p: Node, text := "", size := 34, c := PALE) -> Label:
	var l := label(p, text, size, c)
	l.add_theme_font_override("font", LOBSTER)
	return l

## Umbrechender Text, mittig oder links
static func block(p: Node, text: String, size: int, c: Color, wide := 0.0, center := true) -> Label:
	var l := label(p, text, size, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func shadow(l: Label, size := 8) -> Label:
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", size)
	return l

static func rows(p: Node, sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	return v

static func line(p: Node, sep := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	return h

static func button(p: Node, text: String, size: int, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	schrift(b, size)
	b.pressed.connect(f)
	p.add_child(b)
	Feder.an(b)
	return b

static func push(p: Node) -> void: # schiebt alles danach an den Rand
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)

static func clear(p: Node) -> void:
	for c in p.get_children():
		p.remove_child(c)
		c.queue_free()

# ---------------------------------------------------------------- Belohnungen

static func reward_pic(lohn: Array) -> String:
	match lohn[0]:
		"truppe":
			return "t%d" % lohn[1]
		"fund":
			return "u%d" % lohn[1]
		"kessel":
			return "@topf-" + Meta.POTS[lohn[1]].id
	return "@z-ruhm"

static func reward_text(lohn: Array) -> String:
	var ts := TranslationServer
	match lohn[0]:
		"truppe":
			return ts.translate("Neue Truppe: %s") % ts.translate(Sim.T_NAMES[lohn[1]])
		"fund":
			return ts.translate("Neues Fundstück: %s") % ts.translate(Sim.FINDS[lohn[1]][0])
		"kessel":
			return ts.translate("Neuer Kessel: %s") % ts.translate(Meta.POTS[lohn[1]].name)
	return ts.translate("%d Ruhm") % lohn[1]

static func task_text(t: Dictionary) -> String:
	var s := str(TranslationServer.translate(t.text))
	return s % t.ziel if t.has("ziel") else s

static func book_pic(chapter: int, i: int) -> String:
	return ["t%d" % i, "f%d" % i, "u%d" % (i % Sim.FINDS.size()), BOSS_PIC[i % BOSS_PIC.size()], "d%d" % (i % Duo.ANZAHL)][chapter]

static func book_name(chapter: int, i: int) -> String:
	return [Sim.T_NAMES[i % Sim.KINDS], Sim.T_NAMES[Sim.KNOCHEN + i % Sim.MIX.size()], Sim.FINDS[i % Sim.FINDS.size()][0], BOSS_NAME[i % BOSS_NAME.size()], Duo.NAMES[i % Duo.ANZAHL]][chapter]
