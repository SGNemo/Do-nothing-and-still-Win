class_name Einstellungen
extends VBoxContainer
## Das Einstellungsfenster, im Kino und in der Pause dasselbe. Kennt nur Namen und Werte: `lies` holt einen Wert, `setz` ändert ihn,
## beides steht in main.gd (einstellung, einstellen). Neue Zeile: hier unten in _init und dort je ein Fall.

const BREIT := 470.0 # rechte Spalte
const GRIFF := """<svg xmlns="http://www.w3.org/2000/svg" width="32" height="34"><ellipse cx="17" cy="19" rx="14" ry="14" fill="#1a1218" opacity="0.35"/><ellipse cx="15.5" cy="16" rx="13" ry="13.4" fill="#%s" stroke="#1a1218" stroke-width="3.6"/></svg>"""

var lies: Callable
var setz: Callable
var erster: Control # hier beginnt die Tastatur

func _init(l: Callable, s: Callable) -> void:
	lies = l
	setz = s
	add_theme_constant_override("separation", 2 if Ui.gross else 5)
	_schalter("ton", "Ton", ["An", "Aus"], [true, false])
	_regler("musik", "Musik")
	_regler("geraeusche", "Geräusche")
	_regler("filmklang", "Filmklang")
	add_child(Strich.new())
	_schalter("filmlook", "Alter Film", ["Aus", "Leicht", "Mittel", "Stark"], [0, 1, 2, 3])
	_schalter("ruhig", "Bild wackelt", ["Normal", "Weniger"], [false, true])
	_schalter("schrift", "Schrift", ["Normal", "Größer"], [false, true])
	_schalter("vollbild", "Anzeige", ["Vollbild", "Fenster"], [true, false])
	_schalter("klein", "Kleines Fenster", ["S", "M", "L"], [0, 1, 2])
	add_child(Strich.new())
	_schalter("sprache", "Sprache", Texte.LANGS.values(), Texte.LANGS.keys())

## Gestrichelte Linie zwischen den Gruppen
class Strich extends Control:
	func _init() -> void:
		custom_minimum_size.y = 9
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, size.y * 0.5), Vector2(minf(x + 9.0, size.x), size.y * 0.5), Color(Ui.INK, 0.3), 2.0, true)
			x += 16.0

func _zeile(text: String) -> HBoxContainer:
	var h := Ui.line(self, 12)
	var l := Ui.title(h, text, 25, Ui.INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r := Ui.line(h, 8)
	r.custom_minimum_size = Vector2(BREIT, 40)
	return r

## Eine Reihe Knöpfe, der gültige ist dunkel. So sieht man die Wahl auch ganz ohne Farbe.
func _schalter(was: String, text: String, namen: Array, werte: Array) -> void:
	var r := _zeile(text)
	var knoepfe: Array[Button] = []
	for i in namen.size():
		var b := Ui.button(r, namen[i], 18, func() -> void:
			setz.call(was, werte[i])
			for k in knoepfe.size():
				_faerben(knoepfe[k], lies.call(was) == werte[k]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 40
		if was == "sprache":
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		knoepfe.append(b)
		_faerben(b, lies.call(was) == werte[i])
		if erster == null:
			erster = b

static func _faerben(b: Button, an: bool) -> void:
	Ui.paint(b, Ui.PANEL if an else Color("fffaf0"), Color("4a3a42") if an else Ui.GOLD)
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, Color("ffe9a0") if an else Ui.INK)

func _regler(was: String, text: String) -> void:
	var r := _zeile(text)
	var s := HSlider.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 34
	s.max_value = 100
	s.step = 5
	s.value = lies.call(was)
	s.add_theme_stylebox_override("slider", Ui.box(Ui.PANEL, Ui.INK, 8, 8))
	for st: String in ["grabber_area", "grabber_area_highlight"]:
		s.add_theme_stylebox_override(st, Ui.box(Ui.GOLD, Ui.INK, 8, 8))
	s.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for st: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(st, DPITexture.create_from_string(GRIFF % ("ffc93a" if st == "grabber_highlight" else "fffaf0")))
	r.add_child(s)
	var z := Ui.title(r, str(int(s.value)), 24, Ui.INK)
	z.custom_minimum_size.x = 48
	z.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	z.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(x: float) -> void:
		z.text = str(int(x))
		setz.call(was, int(x)))
