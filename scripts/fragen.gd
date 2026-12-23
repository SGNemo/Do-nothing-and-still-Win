class_name Fragen
## Was eine Welle vom Aufbau verlangt. Vier Fragen, jede hat mehrere gute Antworten, auch in der Startausrüstung.
## Jeder Abschnitt hat eine Leitfrage: Sie prägt seine vierte Welle, den Höhepunkt und das Gefolge des Bosses.
## Man sieht sie vom ersten Augenblick des Abschnitts an. Gestellt werden die Fragen in sim.gd (`praegung`, `_praegen`).

enum { SCHWARM, PANZER, FERN, SCHNELL }
const ANZAHL := 4
const NAMES: Array[String] = ["Schwarm", "Gepanzerte", "Fernkämpfer", "Schnelle"]
const COLOR: Array[Color] = [Color("e07ab8"), Color("8f9bb0"), Color("e8703c"), Color("3fb8c8")]
## Ein Satz zur Vorschau
const TEXT: Array[String] = ["Sehr viele Kleine. Triff mehrere auf einmal.", "Hartes Blech. Knall, Blitz, Feuer und Gift gehen durch.",
	"Sie werfen von weit weg. Geh zu ihnen hin oder lenk sie ab.", "Sie rennen an Winzlingen vorbei. Halte sie auf oder brems sie."]
## Nach einer Niederlage
const FEHLT: Array[String] = ["Gefehlt hat etwas, das viele auf einmal trifft.", "Gefehlt hat etwas, das durch Blech geht.",
	"Gefehlt hat jemand, der Werfer in der Ferne erreicht oder ablenkt.", "Gefehlt hat jemand, der Schnelle aufhält oder bremst."]
const SCHWACH: Array[String] = ["Deine Antwort auf den Schwarm war noch zu schwach: mehr Stufen, mehr Figuren.", "Deine Antwort auf Gepanzerte war noch zu schwach: mehr Stufen, mehr Figuren.",
	"Deine Antwort auf Fernkämpfer war noch zu schwach: mehr Stufen, mehr Figuren.", "Deine Antwort auf Schnelle war noch zu schwach: mehr Stufen, mehr Figuren."]
## Truppen, die gut darauf antworten: Sie treffen diese Gegner doppelt, siehe `wirkung`. Jede Truppe kann genau zwei Fragen,
## jede Frage hat sechs Antworten, zwei davon in der Startausrüstung.
const HILFT: Array = [
	[Sim.SKELETT, Sim.SCHLEIM, Sim.PILZ, Sim.FEUER, Sim.MOPS, Sim.HUHN],
	[Sim.SCHLEIM, Sim.IRRLICHT, Sim.GEIST, Sim.PILZ, Sim.FEUER, Sim.HASE],
	[Sim.IRRLICHT, Sim.GOLEM, Sim.KRAEHEN, Sim.GEIST, Sim.KRAKE, Sim.HUHN],
	[Sim.SKELETT, Sim.GOLEM, Sim.KRAEHEN, Sim.MOPS, Sim.HASE, Sim.KRAKE]]
## Geschmäcker, die gut darauf antworten
const WUERZE: Array = [[Geschmack.KNALLIG, Geschmack.SCHARF], [Geschmack.SCHARF, Geschmack.SCHLEIMIG],
	[Geschmack.HERZHAFT, Geschmack.SPUKIG], [Geschmack.SCHLEIMIG, Geschmack.SPRITZIG]]
## Welche Wellenart eine Frage stellt
const WELLE: Array[int] = [Sim.W_ANSTURM, Sim.W_KOLOSSE, Sim.W_WERFER, Sim.W_SCHNELL]

# --- Stärken ---
static var GUT := 2.0 # Schaden einer Truppe, die passt
static var FALSCH := 0.35 # Schaden einer Truppe, die nicht passt
static var WINZIG := 0.25 # Schaden der Winzlinge und Auferstandenen
static var SONST := 1.2 # Mischungen und Fundstücke
static var ZAEH := 1.8 # so viel mehr Leben haben Gegner, die eine Frage stellen: Ein bisschen Antwort reicht nicht
static var BOSS := 0.75 # so stark gilt die Frage bei Bossen, 0 gar nicht, 1 voll
static var WUERZIG := 0.15 # je Stufe eines passenden Geschmacks so viel mehr für alle
static var TROMMEL := 0.08 # je Trommelhase so viel mehr für alle, wenn er passt: Er trifft selbst kaum
static var ANTEIL := 0.6 # so viele Trupps im Höhepunkt stellen die Leitfrage
static var GEFOLGE := 22.0 # beim Boss kommt so oft ein Trupp, der die Leitfrage stellt
static var SCHWARM_MAL := 2.2 # so viel mehr Figuren je Trupp
static var SCHWARM_HP := 0.5
static var PANZER_HP := 1.0
static var WURF := 10.5 # Wurfweite der Fernkämpfer, sonst 7
static var FERN_DMG := 1.05
static var TEMPO := 2.0
static var SCHNELL_HP := 0.8

## So stark trifft diese Quelle einen Gegner, der die Frage stellt.
static func wirkung(sim: Sim, frage: int, src: int) -> float:
	var f := SONST
	if src == Sim.SRC_KESSEL:
		f = WINZIG
	elif src <= Sim.KINDS:
		f = GUT if HILFT[frage].has(src - 1) else FALSCH
	for g: int in WUERZE[frage]:
		f += WUERZIG * sim.combo(g)
	if HILFT[frage].has(Sim.HASE):
		f += TROMMEL * sim.count[Sim.HASE]
	return f

## Wie gut antwortet diese Karte auf die Frage? 0 gar nicht, 1 gut. Mischungen bleiben geheim und zählen nie.
static func hilft(sim: Sim, id: String, frage: int) -> float:
	if frage < 0 or id[0] != "t" and id[0] != "l":
		return 0.0
	var k := Sim.num(id)
	return 1.0 if HILFT[frage].has(k) and (id[0] == "l" or sim.count[k] < sim.max_count()) else 0.0

## Die Fragen, die gerade zählen: die Leitfrage und die nächste Welle, die eine stellt.
static func offen(sim: Sim) -> Array[int]:
	var out: Array[int] = []
	for w in range(sim.wave + (0 if sim.paused and sim.boss != null else 1), sim.fragen.size()):
		if sim.fragen[w] >= 0:
			out.append(sim.fragen[w])
			break
	if not out.has(sim.leitfrage()):
		out.append(sim.leitfrage())
	return out

## So gut passt die Karte zu dem, was kommt, 0 bis 1. Die Leitfrage zählt voll, die nächste Welle halb.
static func gesucht(sim: Sim, id: String) -> float:
	var best := 0.0
	for q in offen(sim):
		best = maxf(best, hilft(sim, id, q) * (1.0 if q == sim.leitfrage() else 0.5))
	return best

## Wie gut ist der Aufbau gerade auf die Frage vorbereitet? Ab 3 ordentlich.
static func antwort(sim: Sim, frage: int) -> float:
	var sum := 0.0
	for k: int in HILFT[frage]:
		sum += sim.count[k] * 0.5 * sim.level[k]
	for i in sim.mixes.size():
		sum += 3.0
	for g: int in WUERZE[frage]:
		sum += 0.5 * sim.combo(g)
	return sum
