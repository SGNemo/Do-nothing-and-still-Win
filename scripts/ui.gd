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
const LOBSTER: FontFile = preload("res://stil/lobster.ttf")
## Bilder der Relikte, Reihenfolge wie Sim.R_...
const RELIC_PIC: Array[String] = ["@z-karten", "@z-neu", "@z-hunger", "@z-bereit", "@z-gold",
	"t0", "#figuren/diener-1-winzling", "#figuren/auferstanden-tintenteufel", "#figuren/diener-3-brocken", "@z-applaus",
	"@z-boden", "kiste", "@z-kur", "@z-snack", "@z-druck"]
const BOSS_PIC: Array[String] = ["#figuren/boss-umruehrer", "#figuren/boss-deckel", "#figuren/boss-feinschmecker",
	"#figuren/boss-western-duellant", "#figuren/boss-western-abkuppler", "#figuren/boss-western-gegenzug", "#figuren/boss-krimi-schattenmann"]
const BOSS_NAME: Array[String] = ["Der Umrührer", "Der Deckel", "Der Feinschmecker", "Der Duellant", "Der Abkuppler", "Der Gegenzug", "Der Schattenmann"]

static func box(c: Color, border: Color, r: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s

static func theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 18
	th.set_color("font_color", "Label", PALE)
	th.set_stylebox("panel", "PanelContainer", box(Color(PANEL, 0.97), PAPER, 16, 16))
	button_look(th, PAPER)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(st, "Button", INK)
	th.set_color("font_disabled_color", "Button", Color("5c5048"))
	th.set_stylebox("background", "ProgressBar", box(Color(PANEL, 0.95), INK, 8, 0))
	return th

static func button_look(th: Theme, c: Color) -> void:
	th.set_stylebox("normal", "Button", box(c, INK, 10, 8))
	th.set_stylebox("hover", "Button", box(GOLD, INK, 10, 8))
	th.set_stylebox("pressed", "Button", box(GOLD.darkened(0.2), INK, 10, 8))
	th.set_stylebox("disabled", "Button", box(Color("a89c8a"), INK, 10, 8))

static func paint(b: Button, c: Color, hover := Color.WHITE, r := 10, border := INK) -> void:
	b.add_theme_stylebox_override("normal", box(c, border, r, 8))
	b.add_theme_stylebox_override("hover", box(hover if hover != Color.WHITE else c.lightened(0.35), GOLD, r, 8))
	b.add_theme_stylebox_override("pressed", box(c.darkened(0.1), GOLD, r, 8))
	b.add_theme_stylebox_override("disabled", box(c, border, r, 8))

static func label(p: Node, text := "", size := 18, c := PALE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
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
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(f)
	p.add_child(b)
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
			return "kiste"
		"kessel":
			return "@topf-" + Meta.POTS[lohn[1]].id
	return "@z-ruhm"

static func reward_text(lohn: Array) -> String:
	var ts := TranslationServer
	match lohn[0]:
		"truppe":
			return ts.translate("Neue Art: %s") % ts.translate(Sim.T_NAMES[lohn[1]])
		"fund":
			return ts.translate("Neues Fundstück: %s") % ts.translate(Sim.FINDS[lohn[1]][0])
		"kessel":
			return ts.translate("Neuer Kessel: %s") % ts.translate(Meta.POTS[lohn[1]].name)
	return ts.translate("%d Ruhm") % lohn[1]

static func task_text(t: Dictionary) -> String:
	var s := str(TranslationServer.translate(t.text))
	return s % t.ziel if t.has("ziel") else s

static func book_pic(chapter: int, i: int) -> String:
	return ["t%d" % i, "f%d" % i, "kiste", BOSS_PIC[i % BOSS_PIC.size()]][chapter]

static func book_name(chapter: int, i: int) -> String:
	return [Sim.T_NAMES[i % Sim.KINDS], Sim.T_NAMES[Sim.KNOCHEN + i % Sim.MIX.size()], Sim.FINDS[i][0], BOSS_NAME[i % BOSS_NAME.size()]][chapter]
