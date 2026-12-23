class_name Duo
## Zusammenspiele: Zwei Truppen, die gemeinsam mehr können als jede für sich. Jede Truppe hat genau zwei Partner.
## Das Spiel verrät ein Zusammenspiel erst, wenn man es einmal erlebt hat. Wirkung und Stärken: sim.gd, "Zusammenspiele".
## Nie dieselben Paare wie die geheimen Mischungen (Sim.MIX) nehmen.

enum { KEGELN, KNOCHENTANZ, HAUFEN, KETTE, ABLEITER, STROM, MOOS, SEELENFLUG, GIFTPOST, GEISTERFEUER, FEUERBALL, EIERTANZ }
const ANZAHL := 12
## Kürzel für den Spielstand, nie ändern
const IDS: Array[String] = ["kegeln", "knochentanz", "haufen", "kette", "ableiter", "strom", "moos", "seelenflug", "giftpost", "geisterfeuer", "feuerball", "eiertanz"]
const PAARE: Array = [[Sim.SKELETT, Sim.MOPS], [Sim.SKELETT, Sim.HASE], [Sim.SCHLEIM, Sim.KRAKE], [Sim.SCHLEIM, Sim.HUHN],
	[Sim.IRRLICHT, Sim.KRAKE], [Sim.IRRLICHT, Sim.GOLEM], [Sim.GOLEM, Sim.PILZ], [Sim.KRAEHEN, Sim.GEIST],
	[Sim.KRAEHEN, Sim.PILZ], [Sim.GEIST, Sim.FEUER], [Sim.FEUER, Sim.MOPS], [Sim.HASE, Sim.HUHN]]
const NAMES: Array[String] = ["Alle neune", "Knochentanz", "Dicker Haufen", "Kettenreaktion", "Blitzableiter", "Unter Strom",
	"Moos angesetzt", "Seelenflug", "Giftpost", "Geisterfeuer", "Feuerball", "Eiertanz"]
const TEXT: Array[String] = [
	"Rollt der Mops an Skeletten vorbei, fliegen Knochen",
	"Bei jedem Trommelschlag schlagen alle Skelette zu",
	"Was die Krake packt, trifft jeder Knall doppelt",
	"Platzt ein Ei, springt ein Schleim hinterher und zündet weitere",
	"Blitze springen durch alles, was die Krake gepackt hat",
	"Blitze laden den Golem auf, bis er sich entlädt",
	"Golemschläge vergiften und treffen Vergiftete viel härter",
	"Auferstandene fliegen und hacken wie Krähen",
	"Krähen treffen Vergiftete doppelt und tragen Gift weiter",
	"Wer brennend fällt, steht auf und geht mit einem Knall",
	"Der Mops brennt, trifft härter und legt Feuer",
	"Bei jedem Trommelschlag wirft jedes Huhn ein Ei"]

## Zusammenspiele, die diese Art mit einer Truppe im Topf neu ergäbe
static func neu(s: Sim, k: int) -> Array[int]:
	var out: Array[int] = []
	for i in ANZAHL:
		if PAARE[i].has(k) and not s.duos[i] and s.dabei(PAARE[i][0] if PAARE[i][1] == k else PAARE[i][1]) and not s.dabei(k):
			out.append(i)
	return out
