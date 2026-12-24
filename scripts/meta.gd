class_name Meta
extends RefCounted
## Alles, was zwischen den Runs zählt: Aufgaben, Relikte, Kesselarten, Rezeptbuch.
## Die Kürzel ("id") stehen im Spielstand und dürfen sich nie ändern, Texte und Zahlen schon.

const START_TROOPS: Array[int] = [Sim.SKELETT, Sim.SCHLEIM, Sim.IRRLICHT, Sim.GOLEM, Sim.MOPS] # zwei Paare davon spielen zusammen
const START_FINDS: Array[int] = [Sim.ZAEHLER, Sim.FLICKEN, Sim.LOEFFEL, Sim.GLUT, Sim.SPAREN, Sim.RACHE]

const T_IDS: Array[String] = ["skelett", "schleim", "irrlicht", "golem", "kraehen", "geist", "pilz", "feuer", "mops", "hase", "krake", "huhn"]
const M_IDS: Array[String] = ["knochen", "vulkan", "gewitter", "ritter", "sporen", "drache", "abriss", "polter", "strudel", "phoenix", "disco", "schiff"]
const F_IDS: Array[String] = ["zaehler", "ueberkochen", "flicken", "finger", "loeffel", "nachbeben", "glut", "dampf", "sparschwein", "rache", "unruhe", "seelen", "stoppuhr", "banane", "rabatt", "popcorn"]
const B_IDS: Array[String] = ["umruehrer", "deckel", "feinschmecker", "duellant", "abkuppler", "gegenzug", "schattenmann"]
const BOSS_KINDS: Array[int] = [Sim.BOSS, Sim.DECKEL, Sim.SCHLEMMER]

# ---------------------------------------------------------------- Aufgaben

const ARTEN: Array[String] = ["Weit kommen", "Ausprobieren", "Alberner Quatsch", "Western"]
## lohn: ["truppe", Nummer], ["fund", Nummer], ["kessel", Nummer] oder ["ruhm", Menge]
const TASKS: Array[Dictionary] = [
	{"id": "premiere", "art": 0, "name": "Vorpremiere", "text": "Beende einen Run, egal wie.", "lohn": ["truppe", Sim.KRAEHEN]},
	{"id": "umruehrer", "art": 0, "name": "Den Löffel abgeben", "text": "Besiege den Umrührer.", "lohn": ["truppe", Sim.PILZ]},
	{"id": "gluehen", "art": 0, "name": "Bis zum Rand", "text": "Bring den Kessel zum Glühen.", "lohn": ["truppe", Sim.GEIST]},
	{"id": "deckel", "art": 0, "name": "Topf sucht Deckel", "text": "Besiege den Deckel.", "lohn": ["truppe", Sim.FEUER]},
	{"id": "feinschmecker", "art": 0, "name": "Nachtisch", "text": "Besiege den Feinschmecker.", "lohn": ["kessel", Sim.K_DRUCK]},
	{"id": "masse", "art": 0, "name": "Massenszene", "text": "Besiege insgesamt 10.000 Gegner.", "lohn": ["fund", Sim.UEBERKOCHEN]},
	{"id": "happyend", "art": 0, "name": "Happy End", "text": "Gewinne drei Runs.", "lohn": ["ruhm", 300]},
	{"id": "ueberlaenge", "art": 0, "name": "Überlänge", "text": "Spiel nach dem dritten Boss noch %d Wellen weiter.", "ziel": 3, "lohn": ["fund", Sim.NACHBEBEN]},
	{"id": "stammkunde", "art": 0, "name": "Stammplatz", "text": "Beende zehn Runs.", "lohn": ["fund", Sim.RABATT]},
	{"id": "vollhaus", "art": 0, "name": "Ausverkauft", "text": "Hab %d Gegner gleichzeitig auf der Bühne.", "ziel": 45, "lohn": ["truppe", Sim.KRAKE]},
	{"id": "nachteule", "art": 0, "name": "Nachteule", "text": "Gewinne eine Mitternachtsvorstellung.", "lohn": ["ruhm", 400]},
	{"id": "abspann", "art": 0, "name": "Bis zum Abspann", "text": "Gewinne die Letzte Vorstellung.", "lohn": ["ruhm", 800]},
	{"id": "takt", "art": 1, "name": "Taktgefühl", "text": "Bring Tempo auf vier.", "lohn": ["truppe", Sim.HASE]},
	{"id": "kurzfilm", "art": 1, "name": "Kurzfilm", "text": "Besiege den Umrührer in %d Sekunden (bei Tempo x1).", "ziel": 20, "lohn": ["fund", Sim.STOPPUHR]},
	{"id": "knochenjob", "art": 1, "name": "Knochenjob", "text": "Besiege den Umrührer nur mit Skeletten.", "lohn": ["fund", Sim.UNRUHE]},
	{"id": "diaet", "art": 1, "name": "Nulldiät", "text": "Nimm in einem Run zehnmal nichts.", "lohn": ["kessel", Sim.K_SUPPE]},
	{"id": "ensemble", "art": 1, "name": "Ensemble", "text": "Besiege einen Boss mit fünf verschiedenen Arten.", "lohn": ["kessel", Sim.K_FONDUE]},
	{"id": "geheimrezept", "art": 1, "name": "Geheimrezept", "text": "Entdecke eine geheime Mischung.", "lohn": ["fund", Sim.DAMPF]},
	{"id": "kammerspiel", "art": 1, "name": "Kammerspiel", "text": "Besiege den Deckel mit höchstens zwei Arten.", "lohn": ["fund", Sim.KARTE5]},
	{"id": "steinlos", "art": 1, "name": "Steinlos glücklich", "text": "Gewinne einen Run ganz ohne Golem.", "lohn": ["fund", Sim.SEELEN]},
	{"id": "abgang", "art": 1, "name": "Rechtzeitiger Abgang", "text": "Hör nach dem ersten oder zweiten Boss freiwillig auf.", "lohn": ["ruhm", 100]},
	{"id": "dreifach", "art": 1, "name": "Drei auf einmal", "text": "Lass drei Arten in einem Run ausrasten.", "lohn": ["ruhm", 200]},
	{"id": "topfgucker", "art": 1, "name": "Topfgucker", "text": "Gewinne mit jedem der vier Kessel.", "lohn": ["ruhm", 400]},
	{"id": "buffet", "art": 1, "name": "Buffet", "text": "Hab im Fonduetopf sieben Arten gleichzeitig.", "lohn": ["ruhm", 200]},
	{"id": "sieben", "art": 2, "name": "Sieben auf einen Streich", "text": "Besiege sieben Gegner mit einem einzigen Knall.", "lohn": ["ruhm", 200]},
	{"id": "ostern", "art": 2, "name": "Wer war zuerst da?", "text": "Öffne in einem Run %d Kisten.", "ziel": 6, "lohn": ["truppe", Sim.HUHN]},
	{"id": "slapstick", "art": 2, "name": "Slapstick", "text": "Kegle mit einem Rollmops %d Gegner auf einmal um.", "ziel": 10, "lohn": ["fund", Sim.BANANE]},
	{"id": "eiersalat", "art": 2, "name": "Eiersalat", "text": "Lass in einem Run %d Eier platzen.", "ziel": 100, "lohn": ["fund", Sim.POPCORN]},
	{"id": "flop", "art": 2, "name": "Kassenflop", "text": "Verliere, bevor der erste Boss kommt.", "lohn": ["ruhm", 50]},
	{"id": "hosentasche", "art": 2, "name": "Hände in den Taschen", "text": "Nimm fünfmal hintereinander nichts.", "lohn": ["ruhm", 100]},
	{"id": "muskel", "art": 2, "name": "Muskelkater", "text": "Bring Kraft auf fünf.", "lohn": ["ruhm", 100]},
	{"id": "geburtstag", "art": 2, "name": "Kindergeburtstag", "text": "Hab %d Winzlinge gleichzeitig auf der Bühne.", "ziel": 24, "lohn": ["ruhm", 150]},
	{"id": "klassentreffen", "art": 2, "name": "Klassentreffen", "text": "Hab %d Auferstandene gleichzeitig auf der Bühne.", "ziel": 12, "lohn": ["ruhm", 150]},
	{"id": "pfand", "art": 2, "name": "Pfandsammler", "text": "Öffne in einem Run %d Kisten.", "ziel": 10, "lohn": ["ruhm", 150]},
	{"id": "menue", "art": 2, "name": "Zehn-Gänge-Menü", "text": "Lass den Feinschmecker in einem Run zehn Truppen fressen.", "lohn": ["ruhm", 150]},
	{"id": "tropfen", "art": 2, "name": "Halb so wild", "text": "Besiege einen Boss, während der Kessel unter 50 % hält.", "lohn": ["ruhm", 200]},
	{"id": "duellant", "art": 3, "name": "Zwölf Uhr mittags", "text": "Besiege den Duellanten.", "lohn": ["ruhm", 150]},
	{"id": "abkuppler", "art": 3, "name": "Fest verbunden", "text": "Besiege den Abkuppler.", "lohn": ["ruhm", 250]},
	{"id": "gegenzug", "art": 3, "name": "Gegenverkehr", "text": "Besiege den Gegenzug.", "lohn": ["ruhm", 400]},
	{"id": "schatten", "art": 3, "name": "Schneller als sein Schatten", "text": "Gewinne in einem Run %d Duelle.", "ziel": 3, "lohn": ["ruhm", 150]},
	{"id": "kurzzug", "art": 3, "name": "Kurzer Zug", "text": "Besiege den Abkuppler mit höchstens zwei Waggons.", "lohn": ["ruhm", 200]},
	{"id": "goldgrube", "art": 3, "name": "Goldgrube", "text": "Schnapp dir in einem Run %d Goldreiter.", "ziel": 5, "lohn": ["ruhm", 200]},
	{"id": "feuerwerk", "art": 3, "name": "Feuerwerk", "text": "Jag in einem Run %d Pulverfässer hoch, bevor sie ankommen.", "ziel": 50, "lohn": ["ruhm", 150]},
	{"id": "vorfahrt", "art": 3, "name": "Vorfahrt", "text": "Besiege den Gegenzug, ohne dass er dich einmal rammt.", "lohn": ["ruhm", 300]}]

## Diese Aufgaben zählen nur in Welt 1, die mit "art" 3 nur im Western. Alles andere zählt überall.
const ONLY_SOUP: Array[String] = ["umruehrer", "deckel", "feinschmecker", "kurzfilm", "knochenjob", "kammerspiel", "menue"]

static func task(id: String) -> Dictionary:
	for t in TASKS:
		if t.id == id:
			return t
	return {}

## Wie weit ist eine Aufgabe? [geschafft, nötig]. Zählt aus dem Run und, wo nötig, aus allen Runs davor.
## Alles hier kann im Lauf eines Runs nur steigen, deshalb darf man jederzeit fragen.
static func progress(id: String, sim: Sim, zahlen: Dictionary) -> Array[int]:
	var runs := int(zahlen.get("runs", 0))
	if sim == null: # im Kino: nur was über mehrere Runs zählt
		match id:
			"masse":
				return [mini(10000, int(zahlen.get("gegner", 0))), 10000]
			"happyend":
				return [mini(3, int(zahlen.get("siege", 0))), 3]
			"stammkunde":
				return [mini(10, runs), 10]
			"topfgucker":
				return [zahlen.get("stempel", {}).size(), POTS.size()]
		return [0, 1]
	var west: Variant = sim # Western oder Volldampf, beide zählen unter denselben Namen
	if sim.welt() != ("western" if task(id).art == 3 else "suppe" if ONLY_SOUP.has(id) else sim.welt()):
		return [0, 1]
	match id:
		"duellant", "abkuppler", "gegenzug":
			return [mini(1, sim.bosses / (B_IDS.find(id) - 2)), 1]
		"schatten":
			return [mini(3, west.duels[0]), 3]
		"kurzzug":
			return [1 if west.boss_wagons.size() > 1 and west.boss_wagons[1] <= 2 else 0, 1]
		"goldgrube":
			return [mini(5, west.gold_got), 5]
		"feuerwerk":
			return [mini(50, west.booms), 50]
		"vorfahrt":
			return [1 if sim.bosses >= 3 and west.first_crashes == 0 else 0, 1]
		"premiere":
			return [1 if sim.over or runs > 0 else 0, 1]
		"umruehrer", "deckel", "feinschmecker":
			return [mini(1, sim.bosses / (1 + B_IDS.find(id))), 1]
		"stammkunde":
			return [mini(10, runs + (1 if sim.over else 0)), 10]
		"vollhaus":
			return [mini(45, sim.crowd_max), 45]
		"takt":
			return [mini(4, sim.stat[Sim.TEMPO]), 4]
		"kurzfilm":
			return [1 if sim.boss_times.size() > 1 and sim.boss_times[1] - sim.boss_times[0] <= 20.0 * Sim.PACE else 0, 1]
		"sieben":
			return [mini(7, sim.blast_best), 7]
		"ostern":
			return [mini(6, sim.chests), 6]
		"slapstick":
			return [mini(10, sim.roll_best), 10]
		"eiersalat":
			return [mini(100, sim.eggs_popped), 100]
		"gluehen":
			return [mini(sim.player_level, Sim.STAGE_LEVEL[3]), Sim.STAGE_LEVEL[3]]
		"nachteule":
			return [1 if sim.bosses >= 3 and sim.stufe >= Sim.V_ZUGABE else 0, 1]
		"abspann":
			return [1 if sim.bosses >= 3 and sim.stufe >= Sim.V_FINALE else 0, 1]
		"topfgucker":
			var won: Dictionary = zahlen.get("stempel", {})
			return [won.size() + (1 if sim.bosses >= 3 and not won.has(POTS[sim.pot].id) else 0), POTS.size()]
		"buffet":
			return [mini(7, sim.kinds_max) if sim.pot == Sim.K_FONDUE else 0, 7]
		"masse":
			return [mini(10000, int(zahlen.get("gegner", 0)) + sim.kills), 10000]
		"happyend":
			return [mini(3, int(zahlen.get("siege", 0)) + (1 if sim.bosses >= 3 else 0)), 3]
		"ueberlaenge":
			return [clampi(sim.wave - Sim.WAVES, 0, 3), 3]
		"knochenjob":
			return [1 if sim.boss_log.size() > 0 and _kinds(sim.boss_log[0]) == [Sim.SKELETT] else 0, 1]
		"diaet":
			return [mini(10, sim.kept), 10]
		"ensemble":
			var best := 0
			for b in sim.boss_log:
				best = maxi(best, _kinds(b).size())
			return [mini(5, best), 5]
		"geheimrezept":
			return [mini(1, sim.mixes.size()), 1]
		"kammerspiel":
			return [1 if sim.boss_log.size() > 1 and _kinds(sim.boss_log[1]).size() <= 2 else 0, 1]
		"steinlos":
			return [1 if sim.boss_log.size() > 2 and not _kinds(sim.boss_log[2]).has(Sim.GOLEM) else 0, 1]
		"abgang":
			return [1 if sim.stopped and sim.bosses < 3 else 0, 1]
		"dreifach":
			var n := 0
			for i in Sim.KINDS:
				n += 1 if sim.raging(i) and (sim.count[i] > 0 or sim.merged.has(i)) else 0
			return [mini(3, n), 3]
		"flop":
			return [1 if sim.over and sim.hp <= 0.0 and sim.bosses == 0 and sim.boss == null and not sim.won else 0, 1]
		"hosentasche":
			return [mini(5, sim.skip_best), 5]
		"muskel":
			return [sim.stat[Sim.KRAFT], Sim.MAX_STAT]
		"geburtstag":
			return [mini(24, sim.mini_max), 24]
		"klassentreffen":
			return [mini(12, sim.raised_max), 12]
		"pfand":
			return [mini(10, sim.chests), 10]
		"menue":
			return [mini(10, sim.eaten), 10]
		"tropfen":
			for b in sim.boss_log:
				if b.life < 0.5:
					return [1, 1]
	return [0, 1]

## Truppenarten, die bei einem Boss dabei waren. Mischungen zählen als ihre beiden Zutaten.
static func _kinds(entry: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in Sim.KINDS:
		if entry.count[i] > 0 or entry.merged.has(i):
			out.append(i)
	return out

# ---------------------------------------------------------------- Relikte

## Drei Äste zu je fünf. "braucht": eins davon muss man haben.
const BRANCHES: Array[String] = ["Drehbuch", "Besetzung", "Requisite", "Regie"]
const REGIE := 15 # ab hier der vierte Ast: teuer, und jedes Relikt ändert eine Regel
const COST_REGIE: Array[int] = [800, 1500, 1500, 2500, 4000]
const COST: Array[int] = [60, 250, 400, 900, 1600]
const NEED: Array = [[], [0], [0], [1, 2], [3]]
const RELICS: Array[Dictionary] = [ # Reihenfolge wie Sim.R_...
	{"id": "karten", "name": "Große Speisekarte", "text": "Die ersten drei Level-ups zeigen eine Karte mehr."},
	{"id": "neu", "name": "Klappe, die zweite!", "text": "Du darfst pro Run zweimal öfter neue Karten ziehen."},
	{"id": "hunger", "name": "Appetit holen", "text": "Nach dem Auslassen zeigt das nächste Level-up eine Karte mehr."},
	{"id": "bereit", "name": "Souffleuse", "text": "Ist eine Art bereit für die nächste Stufe, liegt so eine Karte immer dabei."},
	{"id": "gold", "name": "Goldener Riecher", "text": "Kann etwas verschmelzen, liegt die goldene Karte immer dabei."},
	{"id": "vorspeise", "name": "Vorspeise", "text": "Du startest mit einem Skelett mehr."},
	{"id": "knall", "name": "Knallerbsen", "text": "Winzlinge verschwinden nicht mehr einfach, sie platzen."},
	{"id": "zombie", "name": "Zugabe!", "text": "Auferstandene bleiben um die Hälfte länger."},
	{"id": "brocken", "name": "Stuntdouble", "text": "In jedem sechsten Schwall steckt ein Brocken."},
	{"id": "applaus", "name": "Applaus", "text": "Rastet eine Art aus, springt sofort noch mehr davon heraus."},
	{"id": "boden", "name": "Dicker Boden", "text": "Der Kessel hält 10 % mehr aus."},
	{"id": "kiste", "name": "Requisitenkiste", "text": "Jeder Run beginnt mit einer Kiste."},
	{"id": "kur", "name": "Kräutertee", "text": "Nichts nehmen heilt den Kessel um 10 %."},
	{"id": "snack", "name": "Pausensnack", "text": "Jeder besiegte Boss heilt den Kessel um ein Viertel."},
	{"id": "druck", "name": "Überdruck", "text": "Fällt der Kessel zum ersten Mal unter ein Drittel, knallt es gewaltig."},
	{"id": "stamm", "name": "Stammbesetzung", "text": "Dein erstes Level-up zeigt nur Truppen, zuerst die mit neuer Rolle."},
	{"id": "zweit", "name": "Zweitbesetzung", "text": "Rastet eine Truppe aus, steigt die nächste gleich eine Stufe auf."},
	{"id": "doppelt", "name": "Doppelt hält besser", "text": "Dieselbe Karte zweimal nacheinander: Die zweite zählt doppelt. Dafür liegt eine Karte weniger aus."},
	{"id": "domino", "name": "Dominoeffekt", "text": "Reißt eine Kette viele Gegner mit, geht sie am anderen Ende der Horde von vorn los."},
	{"id": "probe", "name": "Generalprobe", "text": "Steht es schlecht, rastet deine beste Truppe kurz zur Probe aus. Einmal je Akt."}]

static func relic_index(id: String) -> int:
	for i in RELICS.size():
		if RELICS[i].id == id:
			return i
	return -1

static func cost(i: int) -> int:
	return COST[i % 5] if i < REGIE else COST_REGIE[i - REGIE]

## Darf dieses Relikt an den Baum, wenn man die anderen schon hat? Der Preis zählt hier nicht.
static func reachable(i: int, have: Array[int]) -> bool:
	var need: Array = NEED[i % 5]
	if need.is_empty():
		return true
	for n: int in need:
		if have.has(i - i % 5 + n):
			return true
	return false

## Alles, was ohne Verbindung zur Wurzel in der Luft hängt, fällt weg.
static func supported(have: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for i in RELICS.size(): # Wurzeln stehen immer vor dem, was auf ihnen wächst
		if have.has(i) and reachable(i, out):
			out.append(i)
	return out

# ---------------------------------------------------------------- Kessel

const POTS: Array[Dictionary] = [ # Reihenfolge wie Sim.K_...
	{"id": "alt", "name": "Der alte Kessel", "text": "Kann alles ein bisschen. Vor allem laufen und treten: Wer ihm zu nahe kommt, fliegt. Der Tritt wirkt wie dein stärkster Geschmack.", "bild": "kessel", "farbe": "7d6bb0",
		"fuer": "Für den Anfang", "gut": ["Tritt weg, was ihm zu nahe kommt", "Der Tritt hat deinen stärksten Geschmack"], "schlecht": []},
	{"id": "druck", "name": "Schnellkochtopf", "text": "Jede Karte macht Druck: Er spuckt schneller und verbrüht Gegner, die dann jeder Knall härter trifft. Die vierte Karte kostet ihn ein Fünftel Leben. Nichts nehmen lässt Dampf ab.", "bild": "kessel-druck", "farbe": "d98a3a",
		"fuer": "Für viele Knalle", "gut": ["Jede Karte macht ihn schneller", "Verbrüht Gegner, dann trifft jeder Knall härter"], "schlecht": ["Vier Karten am Stück kosten ein Fünftel Leben"]},
	{"id": "suppe", "name": "Omas Suppentopf", "text": "Einmal nichts nehmen: Die nächste Karte zählt doppelt, zweimal: vierfach. Nur drei Karten, weniger XP. Oma füttert deine Truppen stark, am besten wenige Arten.", "bild": "kessel-suppe", "farbe": "4f9a8f",
		"fuer": "Für Geduldige", "gut": ["Nichts nehmen, und die nächste Karte zählt doppelt", "Macht wenige Arten besonders stark"], "schlecht": ["Nur drei Karten, weniger XP"]},
	{"id": "fondue", "name": "Fonduetopf", "text": "Platz für sieben Arten, aber jede höchstens zweimal. Erst sind alle schwächer, ab der vierten Art stärker. Käsefäden verbinden Gegner: Ein Schlag trifft alle daran mit.", "bild": "kessel-fondue", "farbe": "5f7fc0",
		"fuer": "Für bunte Truppen", "gut": ["Platz für sieben Arten, ab der vierten stärker", "Käsefäden: Ein Schlag trifft alle daran"], "schlecht": ["Jede Art nur zweimal, anfangs schwächer"]}]

# ---------------------------------------------------------------- Vorstellungen

const STUFEN: Array[Dictionary] = [ # Reihenfolge wie Sim.V_...
	{"name": "Nachmittagsvorstellung", "text": "Das normale Programm."},
	{"name": "Abendvorstellung", "text": "Es kommen mehr Gegner, und in größeren Trupps."},
	{"name": "Spätvorstellung", "text": "Kein Boss kommt mehr allein, und jeder hält mehr aus."},
	{"name": "Mitternachtsvorstellung", "text": "Jeder siebte Besiegte gibt eine Zugabe und steht noch einmal auf."},
	{"name": "Zensierte Fassung", "text": "Bei jedem Level-up fehlt eine Karte."},
	{"name": "Letzte Vorstellung", "text": "Unter halbem Leben schlägt jeder Boss härter zu und ruft Verstärkung."}]

static func pot_index(id: String) -> int:
	for i in POTS.size():
		if POTS[i].id == id:
			return i
	return 0

# ---------------------------------------------------------------- Rezeptbuch

const T_JOKE: Array[String] = [
	"Trägt Unterhosen, weil Hosen rutschen.",
	"Will niemandem wehtun. Kann aber nicht anders.",
	"Fuchtelt gern. Hat selten einen Plan.",
	"Kommt langsam. Geht gar nicht mehr.",
	"Schreiben auf alles, was glänzt, eine Rechnung.",
	"Erschrickt vor dem eigenen Bettlaken.",
	"Steht. Riecht. Wächst.",
	"Hat den Rauchmelder schon dreimal gefressen.",
	"Der Pulli war mal größer. Er auch.",
	"Kennt genau ein Lied. Das aber laut.",
	"Acht Arme, keine Manieren.",
	"Weiß genau, was mit Hühnern in Kesseln passiert."]
const M_JOKE: Array[String] = [
	"Zwei Freunde, ein Wirbelsäulenproblem.",
	"Bitte nicht umarmen. Bitte.",
	"Wetterbericht: Vögel, örtlich Strom.",
	"Das Pferd ist zu Hause geblieben.",
	"Gesundheit! Und jetzt alle raus hier.",
	"Behauptet, es sei Sodbrennen.",
	"Kommt vorbei. Durch die Wand.",
	"Wer räumt jetzt den Abwasch auf?",
	"Schmeckt nicht nach Apfel.",
	"War vorhin noch Suppe.",
	"Nüchtern hat ihn noch keiner gesehen.",
	"Die Segel wurden bei 60 Grad gewaschen."]
## Hinweise, ohne die Lösung zu verraten
const M_HINT: Array[String] = [
	"Wer nur aus Knochen besteht, braucht manchmal etwas Festes im Rücken.",
	"Etwas Glibberiges sollte man nie zu nah ans Feuer stellen.",
	"Was flattert, zieht Blitze an.",
	"Selbst ein Gespenst hätte gern jemanden mit Schwert dabei.",
	"Was knallt, verteilt auch, was stinkt.",
	"Heiß trifft hell. Und der Kessel muss glühen.",
	"Was rollt, wird mit ein paar Felsen nicht besser aufzuhalten.",
	"Wer lange genug Lärm macht, weckt auch, was spukt.",
	"Acht Arme rühren gut. Mit der falschen Zutat wird es giftig.",
	"Wer Eier legt, sollte nicht zündeln. Eigentlich.",
	"Rund und laut: Mehr braucht es nicht für eine Party.",
	"Jede Seefahrt braucht viele Arme und ein altes Bettlaken."]
const F_JOKE: Array[String] = [
	"Er kann nur bis zehn. Das aber gut.",
	"Wer putzt das jetzt weg?",
	"Hält. Fragt nicht, womit.",
	"Woher der kommt, will niemand wissen.",
	"Für alle, die nie an den Boden kommen.",
	"Der Knall hat sich verschluckt.",
	"Kleine Hände, große Streichhölzer.",
	"Riecht nach Kohl. Ist kein Kohl.",
	"Oink.",
	"Der Kessel vergisst nie. Er ist aus Eisen.",
	"Können nicht schlafen, wollen nicht liegen.",
	"Schmeckt wie Kaugummi, sagt der Geist.",
	"Geht zweimal am Tag richtig.",
	"Der älteste Witz der Welt. Funktioniert.",
	"Noch vier Stempel bis zur Bratpfanne.",
	"Zu jedem Kampf gehört ein Snack."]
const B_JOKE: Array[String] = [
	"Drei Sterne, null Taktgefühl.",
	"Passt auf jeden Topf. Leider.",
	"Hat den Kellner gefressen. Dann die Rechnung.",
	"Schießt schneller, als er denkt. Das ist keine Kunst.",
	"Sammelt Waggons. Hat zu Hause kein Gleis.",
	"Hat Vorfahrt. Sagt er.",
	"Hat ein Alibi. Es war dunkel."]
const B_HINT: Array[String] = [
	"Jemand kommt mit einem sehr großen Löffel.",
	"Irgendwo klappert etwas Rundes.",
	"Ganz weit hinten knurrt ein Magen.",
	"In der Wüste zählt jemand rückwärts von zwölf.",
	"Hinter dem letzten Waggon quietscht etwas.",
	"Auf deinem Gleis ist noch jemand unterwegs.",
	"Da draußen dreht jemand die Laternen aus."]

# ---------------------------------------------------------------- Welten

const WORLDS: Array[Dictionary] = [
	{"id": "suppe", "genre": "Grusel", "name": "Nacht der lebenden Zutaten", "text": "Der Kessel zieht durch den Wald. Alles, was krabbelt, will an die Suppe."},
	{"id": "western", "genre": "Western", "name": "Zwölf Uhr Mittagessen", "text": "Der Kessel zieht einen Zug durch die Wüste. Jeder Waggon hat Plätze für deine Truppen, und jeder will verteidigt sein."},
	{"id": "krimi", "genre": "Krimi", "name": "Tote löffeln keine Suppe", "text": "Probevorstellung, kurz und mit einem Boss: Es ist Nacht. Deine Truppen treffen nur, was im Licht steht. Laternen helfen, Motten fressen sie."}]

## Jede Welt hat eigene Regeln. Welche läuft, steht in der Ausrüstung des Runs ("welt").
static func new_sim(s: int, with_events := false, load_out := {}) -> Sim:
	if load_out.has("versuch"):
		if load_out.get("welt", "") == "western":
			return Volldampf.new(s, with_events, load_out)
		return Dammbruch.new(s, with_events, load_out)
	match load_out.get("welt", ""):
		"western":
			return Western.new(s, with_events, load_out)
		"krimi":
			return Krimi.new(s, with_events, load_out)
	return Sim.new(s, with_events, load_out)

static func world_index(id: String) -> int:
	for i in WORLDS.size():
		if WORLDS[i].id == id:
			return i
	return 0

const BOOK: Array[String] = ["Truppen", "Mischungen", "Fundstücke", "Bosse", "Zusammenspiel"]
const BOOK_SIZE: Array[int] = [12, 12, 16, 7, Duo.ANZAHL]
const BOOK_KEYS: Array[String] = ["truppen", "mischungen", "fundstuecke", "bosse", "zusammenspiele"]
const BOOK_IDS: Array = [T_IDS, M_IDS, F_IDS, B_IDS, Duo.IDS]

static func book_total() -> int:
	return BOOK_SIZE.reduce(func(a: int, b: int) -> int: return a + b)

## Welche Aufgabe schaltet das frei? Leer = von Anfang an dabei.
static func unlocked_by(sort: String, i: int) -> Dictionary:
	for t in TASKS:
		if t.lohn[0] == sort and int(t.lohn[1]) == i:
			return t
	return {}

## Was in diesem Run ins Rezeptbuch gehört: [Kapitel, Nummer]
static func met(sim: Sim) -> Array:
	var out: Array = []
	for i in Sim.KINDS:
		if sim.count[i] > 0 or sim.merged.has(i):
			out.append([0, i])
	for m in sim.mixes:
		out.append([1, m])
	for f in sim.finds:
		out.append([2, f])
	for i in Duo.ANZAHL: # erst, wenn es wirklich etwas bewirkt hat
		if sim.duo_dmg[i] > 0.0:
			out.append([4, i])
	for b in mini(3, sim.bosses):
		out.append([3, b + (3 if sim.welt() == "western" else 6 if sim is Krimi else 0)])
	return out
