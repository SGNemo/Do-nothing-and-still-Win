class_name Programm
extends HBoxContainer
## Oben links im Level-up: Der laufende Abschnitt als Filmstreifen: ein Bild je Welle, mit dem Hut der Gegner, die etwas Besonderes verlangen.
## Ganz rechts der Boss mit der Leitfrage. Die nächste Welle ist hell, vergangene sind blass.

const BILD := 34.0

func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE

func zeig(sim: Sim) -> void:
	Ui.clear(self)
	var film := Requisite.Streifen.new()
	add_child(film)
	var h := Ui.line(film, 5)
	var ende := sim.boss_wave()
	for w in range(maxi(0, ende - Sim.SECTION + 1), ende + 1):
		var f := Requisite.Filmbild.new()
		f.hell = w == sim.wave + 1
		f.custom_minimum_size = Vector2(BILD + 12.0, BILD + 8.0)
		if w <= sim.wave:
			f.modulate = Color(1, 1, 1, 0.35 if w < sim.wave else 0.7)
		h.add_child(f)
		var in_ := Ui.line(f, -6)
		in_.alignment = BoxContainer.ALIGNMENT_CENTER
		var q := sim.fragen[w]
		if w == ende:
			in_.add_child(Icon.make(Ui.BOSS_PIC[boss_bild(sim, sim.wave_kinds[w] - Sim.W_BOSS1)], BILD))
		elif q < 0:
			in_.add_child(Icon.make(_ohne(sim, w), BILD * (0.7 if _ohne(sim, w)[0] != "@" else 1.0)))
		if q >= 0:
			in_.add_child(Icon.make("q%d" % q, BILD))
		Erklaerung.an(f, Erklaerung.welle.bind(sim, w), Vector2.DOWN)

static func boss_bild(sim: Sim, nr: int) -> int:
	if sim is Finster:
		return [7, 8, 6][nr % 3]
	return clampi((3 if sim.welt() == "western" else 6 if sim is Krimi else 0) + nr, 0, Ui.BOSS_PIC.size() - 1)

## Wellen ohne Frage: Beute, Hilfe, Ruhe oder gemischt
static func _ohne(sim: Sim, w: int) -> String:
	var k := sim.wave_kinds[w]
	var d := sim as Dammbruch
	if d != null and d.art(w) == Dammbruch.ZWISCHENBOSS:
		return "@" + Zwischenboss.DATEI[Zwischenboss.welcher(d, w)]
	if d != null and d.art(w) == Dammbruch.MAUER:
		return "wand"
	return {Sim.W_GOLD: "kiste", Sim.W_TOTE: "t0", Sim.W_RUHE: "kessel"}.get(k, "s0")
