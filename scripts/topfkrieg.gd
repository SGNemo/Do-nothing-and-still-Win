class_name Topfkrieg
extends Kern
## Versuch "Zwei Töpfe": Dein Topf steht links, ein roter rechts. Beide spucken Leute aus, die sterben können, und dazwischen schiebt sich eine Front.
##
## Wer tot ist, ist weg. Es kommt aber immer der Nächste aus dem Topf, solange seine Zutat darin ist.
## Der Topf hat PLAETZE Zutaten, jede kocht für sich und spuckt alle paar Sekunden ihre Portion aus. Karten ändern den Topf, nie die Leute auf dem Feld.
## Gewonnen ist eine Etappe, wenn der rote Topf zerspringt. Verloren ist der Run, wenn deiner leer ist.
## Jeder Topf hat Herzen: deiner HERZEN für den ganzen Run, der rote drei je Etappe. Ist eines weg, kocht der Topf über:
## Alle davor fliegen zurück, und er spuckt alles auf einmal. So wogt die Front hin und her, statt einmal durchzulaufen.
##
## Aus kern.gd kommen Karten-Ablauf, Flug und alles, was Bild und Anzeige lesen. Start: topfkrieg.tscn, Merkmal "topfkrieg".

const HERZEN := 5
const HERZ := 60.0 # Leben je Herz deines Topfs
const SEINE := 3
const PLAETZE := 6
const WEIT := 25.0 # Abstand der beiden Töpfe
const BREIT := 6.5 # so weit nach oben und unten geht das Feld
const MAX_EIGEN := 150
const MAX_FEIND := 190
const ZUTATEN: Array[int] = [SKELETT, GOLEM, SCHLEIM, FEUER, IRRLICHT, KRAEHEN, MOPS, HASE, HUHN, GEIST]
## Stück je Portion, Leben, haut so viel weg, Pause, reicht so weit, Meter je Sekunde, kocht so lange. Alles in Spielsekunden.
static var WERTE := {
	SKELETT: [4, 3, 1, 0.9, 1.3, 4.2, 6.0],
	GOLEM: [1, 26, 4, 1.7, 1.9, 2.7, 8.0],
	SCHLEIM: [3, 3, 5, 9.0, 1.3, 4.8, 7.0],
	FEUER: [2, 3, 2, 1.6, 6.5, 3.6, 8.0],
	IRRLICHT: [2, 2, 1, 1.5, 7.5, 3.8, 7.5],
	KRAEHEN: [3, 3, 2, 0.9, 1.3, 7.0, 7.5],
	MOPS: [1, 14, 2, 0.0, 1.5, 8.5, 7.5],
	HASE: [1, 5, 0, 1.0, 5.0, 3.4, 9.0],
	HUHN: [1, 6, 0, 1.6, 5.0, 3.4, 9.0],
	GEIST: [2, 8, 3, 1.1, 1.4, 3.8, 8.0]}
static var GEGNER := { # Leben, haut so viel weg, Pause, reicht so weit, Meter je Sekunde
	SCHLAEGER: [2, 1, 1.0, 1.3, 3.8],
	WERFER: [3, 2, 1.9, 8.0, 3.2],
	KOLOSS: [26, 4, 2.0, 2.0, 2.3],
	BOSS: [700, 9, 2.2, 3.4, 1.5],
	SCHLEMMER: [2500, 14, 2.0, 3.6, 1.6]}
const FLAECHE := {GOLEM: 2.2, FEUER: 1.6, SCHLEIM: 2.6} # trifft alle so weit herum
## Art, Kleine, Werfer, Große je Schub, alle so viele Sekunden, Leben des roten Topfs, Boss
static var ETAPPEN: Array = [
	[STURM_, 5, 0, 0, 5.0, 60, -1],
	[STURM_, 10, 0, 0, 4.4, 200, -1],
	[STURM_, 11, 1, 0, 4.4, 330, -1],
	[STURM_, 12, 1, 1, 4.4, 600, -1],
	[BOSS_, 11, 2, 0, 4.2, 800, BOSS],
	[STURM_, 21, 0, 0, 4.2, 1000, -1],
	[STURM_, 20, 7, 0, 4.0, 1600, -1],
	[STURM_, 15, 2, 2, 4.0, 1350, -1],
	[STURM_, 24, 4, 2, 4.0, 1600, -1],
	[BOSS_, 22, 4, 2, 4.0, 1650, SCHLEMMER]]
static var BRUEHT := [3.0, 4.6, 3.0] # jeder Topf verbrüht alle so viele Sekunden, wer so nah ist, mit so viel
static var PANZER := 0.45 # Leben des roten Topfs mal so viel
static var WIRD_WILDER := 0.008 # um so viel je Sekunde kocht der rote Topf schneller, damit nichts ewig steht
static var WUETIG := 0.4 # und hauen je Etappe so viel mehr weg
static var ZAEHER := 0.8 # Gegner halten je Etappe so viel mehr aus
static var SPAET := 0.25 # und ab dem fünften Topf obendrauf, dann sind die Gerichte fertig
static var MENGE := 1.6 # alle Schübe mal so groß
static var WACHE := 0.6 # so viele große Schübe stehen beim Start einer Etappe schon da

static var NOT_HITZE := Vector2(1.7, 1.35) # so viel schneller, wenn die Front ganz bei ihm steht: deiner, der rote
static var WELLE: Array[float] = [0.4, 0.6, 2.6] # die Schübe schwellen an, jeder dritte ist ein großer

const KUNST := { # Kunststück je Zutat: Name, was es macht
	SKELETT: ["Aufstehmännchen", "Jedes Skelett steht einmal wieder auf."],
	GOLEM: ["Bröselgolem", "Stirbt er, werden vier Skelette aus ihm."],
	SCHLEIM: ["Große Sauerei", "Ihr Knall reicht viel weiter."],
	FEUER: ["Letzte Glut", "Stirbt er, geht er in Flammen auf und nimmt alle rundum mit."],
	IRRLICHT: ["Kettenblitz", "Der Blitz springt auf zehn statt vier."],
	KRAEHEN: ["Beutezug", "Jede erlegte Beute macht sie ganz gesund."],
	MOPS: ["Dicke Rolle", "Er rollt doppelt so weit, bevor er platt ist."],
	HASE: ["Küchenmusik", "Solange einer trommelt, kocht auch der Topf schneller."],
	HUHN: ["Letzte Suppe", "Fällt es, sind alle rundum wieder ganz gesund."],
	GEIST: ["Doppelspuk", "Er nimmt zwei Gegner mit auf deine Seite."]}
const WAS := { # was er macht, ein Satz
	SKELETT: "Rennt vor und haut drauf.",
	GOLEM: "Hält die Front. Seine Faust trifft mehrere.",
	SCHLEIM: "Rennt hinein und platzt.",
	FEUER: "Wirft Feuer von hinten.",
	IRRLICHT: "Sein Blitz springt auf vier Gegner.",
	KRAEHEN: "Fliegen über alle weg und holen sich die Werfer.",
	MOPS: "Rollt mitten durch, bis er platt ist.",
	HASE: "Trommelt. Wer in der Nähe ist, haut schneller.",
	HUHN: "Heilt alle in der Nähe.",
	GEIST: "Stirbt er, kämpft sein Mörder für dich."}
const HEISSER := 0.17
enum { FEUER_AN, SCHMAUS, RACHE_, BRUEHE, KELLE, ABSCHIED }
const TOPFKARTE: Array = [ # Name, was sie macht, wie oft es sie gibt
	["Mehr Feuer", "Der ganze Topf kocht ein Sechstel schneller.", 2],
	["Leichenschmaus", "Jeder deiner Toten lässt den Topf ein Stück schneller fertig werden.", 2],
	["Rache", "Stirbt einer, hauen alle neben ihm doppelt so schnell.", 1],
	["Dicke Brühe", "Alle halten ein Drittel mehr aus.", 2],
	["Volle Kelle", "Jede vierte Portion kommt doppelt.", 1],
	["Letzter Gruß", "Wer stirbt, reißt den neben sich mit.", 2]]

## Fünf Gerichte. Jede Zutat gehört zu genau einem, jede Stufe und jedes Kunststück zählt eins. Bei BRAUCHT kippt der ganze Topf in die nächste Form.
## So hat jeder Build ein Ziel, das man vom ersten Mal an auf der Karte sieht, und am Ende sieht der Kampf bei jedem anders aus.
enum {BEIN, BRAND, WETTER, WALZE, GEISTER}
const BRAUCHT := [3, 7, 11]
const GERICHT: Array = [ # Name, Zutaten, Farbe, was es auf jeder Stufe tut, Name der Endform
	["Knochenbrühe", [SKELETT, GOLEM], Color("f3e6bd"), ["Jeder sechste Umgehauene steht als dein Skelett auf.", "Jeder dritte Umgehauene steht als dein Skelett auf.", "Jeder Umgehauene steht als dein Skelett auf."], "Armee der Knochen"],
	["Feuertopf", [FEUER, SCHLEIM], Color("ff7a2e"), ["Wo es knallt, brennt der Boden weiter.", "Der Boden brennt doppelt so weit.", "Eine Feuerwand steht quer vor deinen Leuten."], "Feuerwand"],
	["Donnerwetter", [IRRLICHT, KRAEHEN], Color("5fd8f5"), ["Alle paar Sekunden schlägt ein Blitz ein.", "Es blitzt doppelt so oft.", "Ein Gewitter hängt über den Gegnern und hört nicht mehr auf."], "Dauergewitter"],
	["Kugelhagel", [MOPS, HASE], Color("e8a54a"), ["Ab und zu rollen drei Möpse nebeneinander los.", "Fünf Möpse rollen nebeneinander los.", "Neun Möpse nebeneinander walzen das ganze Feld platt."], "Mopswalze"],
	["Geistersuppe", [GEIST, HUHN], Color("c9a2f2"), ["Jeder vierte deiner Toten kommt als Geist zurück.", "Zwei von fünf deiner Toten kommen als Geist zurück.", "Drei von fünf deiner Toten kommen als Geist zurück."], "Geisterheer"]]
static var STEHT_AUF := [0.0, 0.167, 0.334, 1.0]
static var SPUKT := [0.0, 0.25, 0.4, 0.6]
static var BRENNT_R := [0.0, 1.5, 2.6, 2.8]
static var BRENNT_W := 0.6 # je halbe Sekunde, wächst mit der Etappe
static var WAND_W := 1.2
static var DONNER := [99.0, 3.4, 1.7, 0.55] # Pause zwischen zwei Einschlägen
static var DONNER_W := 4.6
static var MUMM := [3.6, 1.9, 2.1, 1.9, 2.2] # so viel mehr hauen die Leute eines fertigen Gerichts weg
static var REIHE := [0, 3, 5, 9]
static var WALZE_W := 2.8
static var REIHE_T := [99.0, 11.0, 10.0, 7.5]

class Mann extends Sim.Unit:
	var eigen := false
	var weh := 1.0
	var takt := 1.0
	var ran := 1.3
	var tempo := 4.0
	var gehaut := -9.0 # wann zuletzt, für das Bild
	var getroffen := -9.0
	var wild := 0.0 # bis dahin doppelt so schnell
	var auf := false # stand schon einmal wieder auf
	var spur := 0.0 # seine Bahn, damit sie nicht alle auf einer Linie laufen
	var schon := {} # Rollmops: wen er schon hatte
	var seite := false # übergelaufen
	var weg_t := 0.0
	var reihe := false # Rollmops aus einer Walze: rollt stur geradeaus

class Zutat:
	var id := 0
	var kind := 0
	var stufe := 1
	var t := 0.0 # so viel fehlt noch
	var n := 0 # wie oft schon

var topf: Array[Zutat] = []
var kunst := {} # Art -> true
var extra: Array[int] = []
var gp := Vector2.ZERO # der rote Topf
var gp_hp := 70.0
var gp_max := 70.0
var schub_t := 2.0
var schub_n := 0
var schuesse: Array = [] # von, nach, t, dauer, weh, fläche, eigen, kind
var front := 0.35 # 0: an deinem Topf, 1: an seinem
var tiefst := 1.0 # so weit hinten stand sie in dieser Etappe, für die Schlusstafel
var zu := [0.0, 0.0] # solange ist ein Topf nach dem Überkochen unverwundbar: deiner, der rote
var zug := 0.0 # solange läuft dein Topf zur nächsten Etappe
var tote := 0
var geholt := 0 # übergelaufene
var ueber_n := 0
var knapp := 1.0 # niedrigstes Leben
var wahl_art := {} # nur zum Messen
var form: Array[int] = [0, 0, 0, 0, 0] # je Gericht die Stufe, 0 bis 3
var brennt: Array = [] # Ort, Weite, bis wann
var brenn_t := 0.0
var donner_t := 2.0
var reihe_t := 2.0
var steht := 0.0 # zählt Umgehauene, bis wieder einer aufsteht
var spukt := 0.0

func _init(s: int, with_events := false, _load := {}) -> void:
	PLAN = []
	for e: Array in ETAPPEN:
		PLAN.append([e[0], e[1], e[3], 0, 1, 0.0, 1.0])
	extra.resize(TOPFKARTE.size())
	extra.fill(0)
	KARTE_BEI = [16, 50, 110, 200, 330, 500, 720, 1000, 1350, 1800, 2350, 3000, 3700, 4500]
	super(s, with_events, _load)
	stufe_.fill(0)
	troops.clear()
	count.fill(0)
	heading = 0.0
	max_hp = HERZEN * HERZ
	hp = max_hp
	_rein(SKELETT)
	_etappe()
	_offer()

## Truppen und Gegner zählen ihre Arten beide ab 0, deshalb nie nur nach kind fragen.
static func chef(e: Unit) -> bool:
	return not (e as Mann).eigen and is_boss(e.kind)

static func fremd(e: Unit, k: int) -> bool:
	return e.kind == k and (not (e as Mann).eigen or (e as Mann).seite)

func _dazu(_k: int) -> void:
	pass

func _neuer_sturm() -> void:
	pass

func raging(_i: int) -> bool:
	return false

func mass(_k: int) -> float:
	return 1.0

func hitze() -> int:
	return 3 if wave >= 6 else 2 if wave >= 2 else 1

func sturm_name(w: int) -> String:
	return "Etappe" if PLAN[w][0] == STURM_ else "Der Boss"

func _bildmitte() -> Vector2:
	return kp + Vector2(WEIT * 0.5, -2.2)

# ---------------------------------------------------------------- Dein Topf

func _rein(k: int) -> Zutat:
	var z := Zutat.new()
	z.id = next_id
	next_id += 1
	z.kind = k
	z.t = 1.0
	topf.append(z)
	count[k] = 1
	return z

func hat(k: int) -> bool:
	return topf.any(func(z: Zutat) -> bool: return z.kind == k)

func zutat(id: int) -> Zutat:
	for z in topf:
		if z.id == id:
			return z
	return null

static func gericht_von(k: int) -> int:
	for g in GERICHT.size():
		if k in GERICHT[g][1]:
			return g
	return -1

## Zu welchem Gericht eine Karte gehört, -1 für den ganzen Topf
func gericht(id: String) -> int:
	return -1 if id[0] == "t" else gericht_von(zutat(num(id)).kind if id[0] == "s" else num(id))

func punkte(g: int) -> int:
	var n := 0
	for z in topf:
		if gericht_von(z.kind) == g:
			n += z.stufe
	for k: int in kunst:
		if gericht_von(k) == g and hat(k):
			n += 1
	return n

## Das Gericht mit den meisten Punkten
func haupt() -> int:
	var b := 0
	for g in GERICHT.size():
		if punkte(g) > punkte(b):
			b = g
	return b

func _formen() -> void:
	for g in GERICHT.size():
		var n := punkte(g)
		var neu := BRAUCHT.filter(func(q: int) -> bool: return n >= q).size()
		if neu > form[g] and record_events:
			events.append({"e": "form", "g": g, "stufe": neu})
		if neu > form[g]: # sofort zeigen, was es kann
			donner_t = 0.4
			reihe_t = 0.6
		form[g] = neu

## So hieße der Topf auf der Speisekarte
func topfname() -> String:
	var a := haupt()
	if form[a] == 0:
		return "Eintopf"
	var n: String = GERICHT[a][4] if form[a] == 3 else GERICHT[a][0]
	var b := -1
	for g in GERICHT.size():
		if g != a and form[g] > 0 and (b < 0 or punkte(g) > punkte(b)):
			b = g
	return n + (" und " + GERICHT[b][4] if form[b] == 3 else " mit etwas " + GERICHT[b][0]) if b >= 0 else n

func wand_x() -> float:
	return kp.x + 3.6 + front * (WEIT - 4.0)

func _brennt_an(wo: Vector2) -> void:
	if form[BRAND] > 0:
		brennt.append([wo, BRENNT_R[form[BRAND]], time + 3.0])
		if brennt.size() > 16:
			brennt.pop_front()

func _gerichte() -> void:
	if form[BRAND] > 0:
		brennt = brennt.filter(func(b: Array) -> bool: return b[2] > time)
		brenn_t -= TICK
		if brenn_t <= 0.0:
			brenn_t = 0.5
			for e: Mann in enemies:
				if e.air > 0.0 or e.gone:
					continue
				if form[BRAND] == 3 and absf(e.pos.x - wand_x()) < 1.3:
					_verletze(e, WAND_W * (1.0 + ZAEHER * wave), null, e.pos - Vector2(1, 0), 2.0)
					continue
				for b: Array in brennt:
					if e.pos.distance_squared_to(b[0]) < b[1] * b[1]:
						_verletze(e, BRENNT_W * (1.0 + ZAEHER * wave), null, b[0], 1.5)
						break
	if form[WETTER] > 0:
		donner_t -= TICK
		if donner_t <= 0.0:
			donner_t = DONNER[form[WETTER]] * rng.randf_range(0.7, 1.3)
			var da: Array[Unit] = enemies.filter(func(e: Unit) -> bool: return e.air <= 0.0 and not e.gone)
			if not da.is_empty():
				var wo := da[rng.randi_range(0, da.size() - 1)].pos
				_rundum(wo, 1.9, DONNER_W * (1.0 + ZAEHER * wave), null, enemies)
				if record_events:
					events.append({"e": "donner", "pos": wo})
	if form[WALZE] > 0:
		reihe_t -= TICK
		if reihe_t <= 0.0:
			reihe_t = REIHE_T[form[WALZE]]
			var n: int = REIHE[form[WALZE]]
			for i in n:
				var u := _huepf(MOPS, i, n)
				u.reihe = true
				u.weh *= WALZE_W
				u.spur = (i - (n - 1) * 0.5) * (2.0 * BREIT / 9.0)
				_sprung(u, kp + Vector2(4.0, u.spur), 0.9)
			if record_events:
				events.append({"e": "walze", "n": n})

## So viele kommen je Portion heraus
static func stueck(k: int, st: int) -> int:
	return maxi(st, ceili(WERTE[k][0] * (1.0 + 0.5 * (st - 1))))

func haelt(k: int) -> int:
	return roundi(WERTE[k][1] * (1.0 + 0.34 * extra[BRUEHE]) * (2.0 if k == MOPS and kunst.has(MOPS) else 1.0))

## So schnell brennt das Feuer. Je näher die Front an einem Topf ist, desto heißer kocht er, das gilt für beide.
func feuer() -> float:
	var f := (1.0 + HEISSER * extra[FEUER_AN]) * lerpf(lerpf(NOT_HITZE.x, 1.0, _muede()), 1.0, smoothstep(0.0, 0.5, front))
	if kunst.has(HASE):
		f *= 1.0 + minf(0.45, 0.15 * troops.filter(func(u: Unit) -> bool: return u.kind == HASE).size())
	return f

## Steht es lange unentschieden, hilft den Töpfen nichts mehr, wer hinten liegt. So kippt jede Etappe irgendwann.
func _muede() -> float:
	return smoothstep(80.0, 170.0, sturm_t)

func dauer(k: int) -> float:
	return WERTE[k][6] / (1.0 + HEISSER * extra[FEUER_AN])

func _kochen() -> void:
	var f := feuer() * TICK
	for z in topf:
		z.t -= f
		if z.t <= 0.0 and troops.size() < MAX_EIGEN:
			z.t += WERTE[z.kind][6]
			_portion(z)

func _portion(z: Zutat) -> void:
	z.n += 1
	var n := stueck(z.kind, z.stufe)
	if extra[KELLE] > 0 and z.n % (4 if extra[KELLE] == 1 else 2) == 0:
		n *= 2
	for i in n:
		_huepf(z.kind, i, n)
	if record_events:
		events.append({"e": "spuckt", "eigen": true, "n": n, "kind": z.kind, "id": z.id})

func _huepf(k: int, i: int, n: int) -> Mann:
	var w: Array = WERTE[k]
	var u := _mann(k, kp, true)
	u.max_hp = haelt(k)
	u.weh = w[2] * (1.0 + MUMM[gericht_von(k)] * form[gericht_von(k)] / 3.0)
	u.takt = w[3]
	u.ran = w[4]
	u.tempo = w[5]
	u.hp = u.max_hp
	u.spur = clampf((i - (n - 1) * 0.5) * 1.5 + rng.randf_range(-4.5, 4.5), -BREIT, BREIT)
	_sprung(u, kp + Vector2(rng.randf_range(3.0, 4.6), u.spur * 0.6), 0.65 + 0.04 * i)
	troops.append(u)
	return u

func _mann(k: int, wo: Vector2, eigen: bool) -> Mann:
	var u := Mann.new()
	u.id = next_id
	next_id += 1
	u.kind = k
	u.eigen = eigen
	u.pos = wo
	u.prev = wo
	u.cd = rng.randf() * 0.4
	u.src = k if eigen else -1
	return u

func _sprung(u: Mann, wohin: Vector2, sek: float) -> void:
	u.from = u.pos
	u.goal = wohin
	u.air = sek
	u.air_t = sek
	u.hoehe = 4.6

# ---------------------------------------------------------------- Der rote Topf

func _etappe() -> void:
	var e: Array = ETAPPEN[wave]
	gp = kp + Vector2(WEIT, 0)
	gp_max = e[5] * PANZER
	gp_hp = gp_max
	schub_t = 1.2
	schub_n = 0
	sturm_t = 0.0
	zu = [0.0, 0.0]
	front = 0.35
	tiefst = 1.0
	for z in topf:
		z.t = minf(z.t, 0.8 + 0.35 * topf.find(z))
	if e[6] >= 0:
		boss = _gegner(e[6], 0, 1)
		boss.goal = gp + Vector2(-4.5, 0)
		boss_times.append(time)
	for i in roundi(e[1] * WACHE * 2.0): # seine Wache steht schon vor dem Topf
		var u := _gegner(WERFER if i < e[2] * 2 else SCHLAEGER, i, 1)
		u.goal = gp + Vector2(-rng.randf_range(4.0, 8.0), rng.randf_range(-BREIT, BREIT))

func _schub() -> void:
	var e: Array = ETAPPEN[wave]
	schub_n += 1
	schub_t = e[4] / (1.0 + WIRD_WILDER * sturm_t) / lerpf(1.0, lerpf(NOT_HITZE.y, 1.0, _muede()), smoothstep(0.5, 1.0, front))
	var g: float = WELLE[schub_n % 3]
	_spucke(roundi(e[1] * g), roundi(e[2] * g), e[3] if schub_n % 3 == 2 else 0)

func _spucke(klein: int, werfer: int, gross_: int) -> void:
	klein = roundi(klein * MENGE)
	var n := klein + werfer + gross_
	for i in n:
		if enemies.size() >= MAX_FEIND:
			break
		_gegner(KOLOSS if i < gross_ else WERFER if i < gross_ + werfer else SCHLAEGER, i, n)
	if record_events:
		events.append({"e": "spuckt", "eigen": false, "n": n})

func _gegner(k: int, i: int, n: int) -> Mann:
	var w: Array = GEGNER[k]
	var u := _mann(k, gp, false)
	u.max_hp = w[0] if is_boss(k) else roundi(w[0] * (1.0 + ZAEHER * wave + SPAET * maxf(0.0, wave - 3.0) ** 2))
	u.weh = w[1] * (1.0 + WUETIG * wave)
	u.takt = w[2]
	u.ran = w[3]
	u.tempo = w[4]
	u.hp = u.max_hp
	u.spur = clampf((i - (n - 1) * 0.5) * 0.9, -5.0, 5.0) + rng.randf_range(-1.5, 1.5)
	_sprung(u, gp + Vector2(rng.randf_range(-4.8, -3.0), u.spur * 0.6), 0.65 + 0.02 * i)
	enemies.append(u)
	return u

# ---------------------------------------------------------------- Ablauf

func step() -> void:
	if paused or over:
		return
	tick += 1
	time += TICK
	for u in troops:
		u.prev = u.pos
	for e in enemies:
		e.prev = e.pos
	kp_prev = kp
	if zug > 0.0:
		_ziehen()
		return
	sturm_t += TICK
	_kochen()
	_gerichte()
	schub_t -= TICK
	if schub_t <= 0.0:
		_schub()
	for eigen: bool in [true, false]:
		_verbrueht(eigen)
	for u: Mann in troops:
		_lebt(u, enemies)
	for u: Mann in enemies:
		_lebt(u, troops)
	_fliegen()
	if tick % 3 == 0:
		_separate(troops)
		_separate(enemies)
	_ueberlaufen()
	troops = _uebrig(troops)
	enemies = _uebrig(enemies)
	crowd_max = maxi(crowd_max, enemies.size() + troops.size())
	_front()
	knapp = minf(knapp, hp / max_hp)
	if hp <= 0.0:
		hp = 0.0
		over = true
		return
	zu[0] -= TICK
	zu[1] -= TICK
	if gp_hp <= 0.0:
		_zersprungen()
	elif umgehauen >= _ziel(karten): # Umgehauene füllen den Topf: Wer feststeckt, bekommt trotzdem neue Karten
		karten += 1
		_offer()

func herzen() -> int:
	return ceili(hp / HERZ - 0.001)

func seine_herzen() -> int:
	return ceili(gp_hp * SEINE / gp_max - 0.001)

## Schaden an einem Topf. Fällt dabei ein Herz, kocht er über, und solange kann ihm keiner etwas.
func _topf_weh(schwarz: bool, n: float, von: Vector2) -> void:
	if zu[1 if schwarz else 0] > 0.0:
		return
	if record_events:
		events.append({"e": "topf_weh", "schwarz": schwarz, "dmg": n, "pos": von, "wo": gp if schwarz else kp})
	if schwarz:
		var vorher := seine_herzen()
		gp_hp -= n
		if gp_hp > 0.0 and seine_herzen() < vorher:
			gp_hp = seine_herzen() * gp_max / SEINE
			var e: Array = ETAPPEN[wave]
			_ueberkochen(false)
			_spucke(roundi(e[1] * 2.0), roundi(e[2] * 1.5), e[3])
	else:
		var vorher := herzen()
		hp -= n
		if hp > 0.0 and herzen() < vorher:
			hp = herzen() * HERZ
			_ueberkochen(true)
			ueber_n += 1
			for z in topf:
				_portion(z)

## Not und Dammbruch: Alles vor dem Topf fliegt zurück, die Schwachen bleiben liegen.
func _ueberkochen(eigen: bool) -> void:
	zu[0 if eigen else 1] = 4.0
	var wo := kp if eigen else gp
	for e: Mann in enemies if eigen else troops:
		var d := e.pos.distance_to(wo)
		if d > 11.0 * (1.0 - 0.6 * _muede()) or e.air > 0.0 or e.gone or chef(e):
			continue
		_verletze(e, 5.0 + wave, null, wo, 9.0)
		if not e.tot and not e.gone:
			_fling(e, e.pos, Vector2(wo.x + (13.0 if eigen else -13.0) + rng.randf_range(-2.0, 2.0), e.pos.y), 1.0)
			e.air_t = e.air
	if record_events:
		events.append({"e": "kocht_ueber", "eigen": eigen, "pos": wo})

## Beide Töpfe wehren sich selbst: Wer zu nah steht, bekommt heiße Brühe ab.
var brueh_t := [1.0, 1.0]
func _verbrueht(eigen: bool) -> void:
	var i := 0 if eigen else 1
	brueh_t[i] -= TICK
	if brueh_t[i] > 0.0:
		return
	var wo := kp if eigen else gp
	var nah := 0
	for e: Mann in enemies if eigen else troops:
		if e.air <= 0.0 and not e.gone and e.pos.distance_to(wo) < BRUEHT[1]:
			nah += 1
	if nah < 2:
		return
	brueh_t[i] = BRUEHT[0]
	_rundum(wo, BRUEHT[1], BRUEHT[2] + 0.5 * wave, null, enemies if eigen else troops)
	if record_events:
		events.append({"e": "brueht", "eigen": eigen, "pos": wo, "r": BRUEHT[1]})

func _uebrig(l: Array[Unit]) -> Array[Unit]:
	return l.filter(func(u: Unit) -> bool: return not u.gone)

func _zersprungen() -> void:
	verlauf.append([snappedf(sturm_t, 1.0), wave + 1, "Topf zersprungen", "Leben %d" % roundi(hp / max_hp * 100.0), "Tote %d" % tote, "Front ab %.2f" % tiefst, topf.map(func(z: Zutat) -> String: return "%s%d" % [T_NAMES[z.kind].left(4), z.stufe])])
	if record_events:
		events.append({"e": "zersprungen", "pos": gp})
	for e: Mann in enemies:
		if not e.gone and not e.tot:
			_stirbt(e, gp, rng.randf_range(4.0, 9.0), false)
	boss = null
	schuesse.clear()
	if wave >= ETAPPEN.size() - 1:
		won = true
		over = true
		return
	hp = minf(max_hp, (herzen() + 1) * HERZ)
	wave += 1
	zug = 3.4
	_offer()

## Dein Topf geht weiter nach rechts, seine Leute kommen mit, und von dort kommt der nächste schwarze.
func _ziehen() -> void:
	zug -= TICK
	var v := Vector2(6.5, 0) * TICK
	kp += v
	pace_now = 1.0
	for u: Mann in troops:
		if u.air > 0.0:
			_segeln(u)
		else:
			u.pos = u.pos.move_toward(kp + Vector2(4.0 + 0.25 * (u.id % 9), u.spur * 0.8), 11.0 * TICK)
	for e in enemies:
		if e.air > 0.0:
			_segeln(e)
	troops = _uebrig(troops)
	enemies = _uebrig(enemies)
	if zug <= 0.0:
		pace_now = 0.0
		_etappe()
		if record_events:
			events.append({"e": "wave"})

## Wo sich beide begegnen: die Mitte zwischen deinen Vordersten und seinen Vordersten.
func _front() -> void:
	var a: Array[float] = []
	for u: Mann in troops:
		if u.air <= 0.0 and not u.tot and u.kind != KRAEHEN and u.kind != MOPS:
			a.append(-u.pos.x)
	var b: Array[float] = []
	for u in enemies:
		if u.air <= 0.0 and not u.tot:
			b.append(u.pos.x)
	a.sort()
	b.sort()
	var x := -a[mini(2, a.size() - 1)] if not a.is_empty() else kp.x + 2.0
	var y := b[mini(2, b.size() - 1)] if not b.is_empty() else gp.x - 2.0
	front = lerpf(front, clampf((0.5 * (x + y) - kp.x - 2.0) / (WEIT - 4.0), 0.0, 1.0), 0.02)
	tiefst = minf(tiefst, front)
	enge = lerpf(enge, clampf(1.0 - front * 3.0, 0.0, 1.0), 0.05)

# ---------------------------------------------------------------- Jeder für sich

func _lebt(u: Mann, feinde: Array[Unit]) -> void:
	if u.gone:
		return
	if u.air > 0.0:
		_segeln(u)
		return
	if u.stun > 0.0:
		u.stun -= TICK
		return
	u.cd -= TICK * (2.0 if u.wild > time else 1.0)
	var vor := 1.0 if u.eigen and not u.seite or u.seite else -1.0
	var ihr := gp if vor > 0.0 else kp
	if (tick + u.id) % 6 == 0 or u.target == null or u.target.gone or u.target.air > 0.0:
		u.target = _gegner_von(u, feinde)
	if u.eigen and not u.seite:
		match u.kind:
			MOPS:
				_rollt(u)
				return
			HASE, HUHN:
				_hilft(u)
				return
	var t := u.target
	if t == null and u.kind == KRAEHEN and u.eigen and not u.seite: # kein Futter da: Sie kreisen über der Front
		_schreitet(u, Vector2(kp.x + 2.0 + front * (WEIT - 4.0) + 2.0 * sin(time * 2.0 + u.id), kp.y + u.spur))
		return
	var topf_nah := absf(u.pos.x - ihr.x) < u.ran + KETTLE_R + 0.6 and absf(u.pos.y - ihr.y) < u.ran + 2.4
	if t != null:
		var d := u.pos.distance_to(t.pos)
		var ran := u.ran + (1.2 if chef(t) else 0.5 if fremd(t, KOLOSS) or t.eigen and t.kind == GOLEM else 0.0)
		if d <= ran:
			if u.cd <= 0.0:
				_haut(u, t, feinde)
			return
		if not topf_nah or d < ran + 2.0:
			_schreitet(u, t.pos)
			return
	if topf_nah:
		if u.cd <= 0.0:
			_haut_topf(u, vor > 0.0)
		return
	var rest := absf(ihr.x - u.pos.x)
	_schreitet(u, Vector2(ihr.x - vor * maxf(0.0, rest - 4.0), ihr.y + u.spur * clampf(rest / 7.0, 0.3, 1.0))) # erst auf seine Bahn, dann vor

func _schreitet(u: Mann, wohin: Vector2) -> void:
	u.vel = (wohin - u.pos).normalized()
	u.pos += u.vel * u.tempo * TICK
	u.pos.y = clampf(u.pos.y, kp.y - BREIT, kp.y + BREIT)

func _gegner_von(u: Mann, feinde: Array[Unit]) -> Unit:
	var best: Unit = null
	var sicht := maxf(7.0, u.ran + 1.0)
	var bd := sicht * sicht
	var jagt := u.kind == KRAEHEN and u.eigen and not u.seite
	for e: Mann in feinde:
		if e.gone or e.air > 0.0:
			continue
		if e.kind == KRAEHEN and e.eigen and not fremd(u, WERFER): # die fliegen, die holt nur ein Werfer herunter
			continue
		var d := e.pos.distance_squared_to(u.pos)
		if jagt:
			d = d * 0.2 if fremd(e, WERFER) else d * 1.6
		if d < bd:
			bd = d
			best = e
	return best

func _haut(u: Mann, t: Unit, feinde: Array[Unit]) -> void:
	u.cd = u.takt * rng.randf_range(0.9, 1.1)
	u.gehaut = time
	if chef(u):
		_swing(u, t.pos)
	if u.eigen and not u.seite:
		match u.kind:
			FEUER:
				_wirft(u, t.pos, FLAECHE[FEUER])
				return
			IRRLICHT:
				_blitzt(u, t, feinde)
				return
			SCHLEIM:
				u.hp = 0.0
				_stirbt(u, u.pos, 0.0, true)
				return
	elif fremd(u, WERFER):
		_wirft(u, t.pos, 0.0, t)
		return
	var fl: float = FLAECHE.get(u.kind, 0.0) if u.eigen and not u.seite else 2.2 if fremd(u, KOLOSS) else 3.2 if chef(u) else 0.0
	if fl > 0.0:
		_rundum(t.pos, fl, u.weh, u, feinde)
		if record_events:
			events.append({"e": "wumms", "pos": t.pos, "r": fl, "eigen": u.eigen, "kind": u.kind})
	else:
		_verletze(t, u.weh, u, u.pos, 3.5)

func _haut_topf(u: Mann, schwarz: bool) -> void:
	u.cd = maxf(0.8, u.takt)
	u.gehaut = time
	var w := maxf(1.0, u.weh)
	if u.kind == SCHLEIM and u.eigen and not u.seite:
		u.hp = 0.0
		_stirbt(u, u.pos, 0.0, true)
	_topf_weh(schwarz, w, u.pos)

func _wirft(u: Mann, wohin: Vector2, flaeche: float, t: Unit = null) -> void:
	var d := 0.25 + 0.06 * u.pos.distance_to(wohin)
	schuesse.append([u.pos, wohin, 0.0, d, u.weh, flaeche, u.eigen, u.kind, t])

func _fliegen() -> void:
	for s: Array in schuesse:
		s[2] += TICK
		if s[2] < s[3]:
			continue
		var ziele := enemies if s[6] else troops
		if s[5] > 0.0:
			_rundum(s[1], s[5], s[4], null, ziele)
			_brennt_an(s[1])
			if record_events:
				events.append({"e": "brennt", "pos": s[1], "r": s[5]})
		elif s[8] != null and not s[8].gone and s[8].air <= 0.0 and s[8].pos.distance_to(s[1]) < 2.0:
			_verletze(s[8], s[4], null, s[0], 3.5)
	schuesse = schuesse.filter(func(s: Array) -> bool: return s[2] < s[3])

func _blitzt(u: Mann, t: Unit, feinde: Array[Unit]) -> void:
	var orte := PackedVector2Array([u.pos])
	var von := t
	var schon := {}
	for i in 10 if kunst.has(IRRLICHT) else 4:
		if von == null:
			break
		schon[von.id] = true
		orte.append(von.pos)
		_verletze(von, u.weh + (1.0 if wave > 4 else 0.0), u, u.pos, 3.0)
		var naechst: Unit = null
		var bd := 3.2 * 3.2
		for e in feinde:
			if not e.gone and e.air <= 0.0 and not schon.has(e.id):
				var d := e.pos.distance_squared_to(orte[-1])
				if d < bd:
					bd = d
					naechst = e
		von = naechst
	if record_events:
		events.append({"e": "blitzt", "orte": orte})

func _rollt(u: Mann) -> void:
	u.vel = Vector2.RIGHT
	u.pos.x += u.tempo * TICK
	if not u.reihe:
		u.pos.y = move_toward(u.pos.y, u.target.pos.y if u.target != null and u.target.pos.x > u.pos.x else kp.y + u.spur * 0.5, 2.5 * TICK)
	for e: Mann in enemies:
		if e.gone or e.air > 0.0 or u.schon.has(e.id) or e.pos.distance_squared_to(u.pos) > (6.0 if chef(e) else 2.6):
			continue
		u.schon[e.id] = true
		_verletze(e, u.weh * (1.0 + 0.3 * wave), u, u.pos - Vector2(1, 0), 5.5)
		u.hp -= 1.0 if e.kind == SCHLAEGER else 2.0 if e.kind == WERFER else 6.0
	if u.pos.x > gp.x - 2.4:
		_topf_weh(true, maxf(2.0, u.hp * 0.5), u.pos)
		u.hp = 0.0
	if u.hp <= 0.0:
		_stirbt(u, u.pos + Vector2(1, 0), 3.0, true)

## Trommelhase und Suppenhuhn gehen hinter den anderen her.
func _hilft(u: Mann) -> void:
	var vorn := kp.x + 2.0 + front * (WEIT - 4.0) - 3.5
	if absf(u.pos.x - vorn) > 0.8:
		_schreitet(u, Vector2(vorn, kp.y + u.spur * 0.6))
	if u.cd > 0.0:
		return
	u.cd = u.takt
	u.gehaut = time
	var geheilt := 0
	for f: Mann in troops:
		if f == u or f.air > 0.0 or f.pos.distance_squared_to(u.pos) > u.ran * u.ran:
			continue
		if u.kind == HASE:
			f.wild = maxf(f.wild, time + 1.3)
		elif f.hp < f.max_hp and geheilt < 6:
			f.hp = minf(f.max_hp, f.hp + 1.0 + f.max_hp * 0.08)
			geheilt += 1
	if record_events:
		events.append({"e": "hilft", "kind": u.kind, "id": u.id, "pos": u.pos, "r": u.ran})

# ---------------------------------------------------------------- Treffen und sterben

func _rundum(wo: Vector2, r: float, weh: float, u: Mann, feinde: Array[Unit]) -> void:
	for e: Mann in feinde:
		if not e.gone and e.air <= 0.0 and e.pos.distance_squared_to(wo) < (r + (1.4 if chef(e) else 0.4 if fremd(e, KOLOSS) else 0.0)) ** 2:
			_verletze(e, weh, u, wo - Vector2(0.6 if u != null and u.eigen else -0.6, 0), 4.5)

func _verletze(e: Mann, n: float, u: Mann, von: Vector2, weit: float) -> void:
	if e.gone or e.air > 0.0 or e.tot:
		return
	e.hp -= n
	e.getroffen = time
	if e.hp > 0.0:
		return
	if u != null and u.kind == KRAEHEN and u.eigen and kunst.has(KRAEHEN):
		u.hp = u.max_hp
	_stirbt(e, von, weit, u == null or u.pos.distance_to(e.pos) > 3.0)

func _stirbt(e: Mann, von: Vector2, weit: float, _fern: bool) -> void:
	if e.tot or e.gone:
		return
	if e.eigen and e.kind == SKELETT and kunst.has(SKELETT) and not e.auf and not e.seite:
		e.auf = true
		e.hp = e.max_hp
		e.stun = 1.1
		if record_events:
			events.append({"e": "steht_auf", "pos": e.pos, "id": e.id})
		return
	e.tot = true
	if chef(e):
		e.gone = true
		boss = null
		if record_events:
			events.append({"e": "die", "id": e.id, "pos": e.pos, "kind": e.kind, "gain": 0})
		return
	if e.eigen:
		tote += 1
		_todesfolgen(e)
	else:
		umgehauen += 1
		steht += STEHT_AUF[form[BEIN]]
		if steht >= 1.0 and zug <= 0.0 and gp_hp > 0.0:
			steht -= 1.0
			_kommt_wieder(SKELETT, e.pos)
	var dir := e.pos - von
	dir = (dir.normalized() if dir.length_squared() > 0.01 else Vector2(-1 if e.eigen else 1, 0)).rotated(rng.randf_range(-0.5, 0.5))
	if e.kind == SCHLEIM and e.eigen and not e.seite:
		e.gone = true
		return
	e.hoehe = clampf(weit * 0.6, 1.2, 4.0)
	_fling(e, e.pos, e.pos + dir * maxf(1.0, weit), clampf(weit / 6.0, 0.55, 1.1))
	e.air_t = e.air

var _laeufer: Array[Mann] = [] # wechseln am Ende des Schritts die Seite

## Einer steht dort auf, wo gerade jemand fiel. Er selbst löst das nicht noch einmal aus.
func _kommt_wieder(k: int, wo: Vector2) -> void:
	if troops.size() >= MAX_EIGEN:
		return
	var u := _huepf(k, 0, 1)
	u.pos = wo
	u.prev = wo
	u.auf = true
	_sprung(u, wo + Vector2(rng.randf_range(-0.6, 0.6), 0), 0.5)
	u.hoehe = 1.2
	if record_events:
		events.append({"e": "kommt_wieder", "kind": k, "pos": wo})

func _todesfolgen(e: Mann) -> void:
	if e.seite:
		return
	if not (e.kind == GEIST and e.auf):
		spukt += SPUKT[form[GEISTER]]
		if spukt >= 1.0:
			spukt -= 1.0
			_kommt_wieder(GEIST, e.pos)
	if extra[SCHMAUS] > 0:
		for z in topf:
			z.t -= 0.025 * extra[SCHMAUS]
	if extra[RACHE_] > 0:
		for f: Mann in troops:
			if f.pos.distance_squared_to(e.pos) < 9.0:
				f.wild = maxf(f.wild, time + 2.0)
	match e.kind:
		SCHLEIM:
			var r: float = FLAECHE[SCHLEIM] * (1.6 if kunst.has(SCHLEIM) else 1.0)
			_rundum(e.pos, r, e.weh * (1.0 + 0.15 * wave), null, enemies)
			_brennt_an(e.pos)
			if record_events:
				events.append({"e": "platzt", "pos": e.pos, "r": r})
		FEUER:
			if kunst.has(FEUER):
				_rundum(e.pos, 2.8, 4.0 + 0.5 * wave, null, enemies)
				if record_events:
					events.append({"e": "brennt", "pos": e.pos, "r": 2.8})
		GOLEM:
			if kunst.has(GOLEM):
				for i in 4:
					var q := _huepf(SKELETT, i, 4)
					q.pos = e.pos
					q.prev = e.pos
					_sprung(q, e.pos + Vector2.from_angle(i * 1.6) * 1.5, 0.5)
		HUHN:
			if kunst.has(HUHN):
				for f: Mann in troops:
					if f.pos.distance_squared_to(e.pos) < 49.0 and not f.tot:
						f.hp = f.max_hp
				if record_events:
					events.append({"e": "hilft", "kind": HUHN, "id": e.id, "pos": e.pos, "r": 7.0})
		GEIST:
			_verhext(e, 2 if kunst.has(GEIST) else 1)
	if extra[ABSCHIED] > 0:
		var t := _gegner_von(e, enemies)
		if t != null and t.pos.distance_to(e.pos) < 2.6:
			_verletze(t, 1.0 * extra[ABSCHIED] + 0.25 * wave, null, e.pos, 3.0)
			if record_events:
				events.append({"e": "gruss", "von": e.pos, "pos": t.pos})

func _verhext(g: Mann, n: int) -> void:
	for i in n:
		var best: Mann = null
		var bd := 25.0
		for e: Mann in enemies:
			if not e.gone and not e.tot and e.air <= 0.0 and not chef(e) and not e in _laeufer:
				var d := e.pos.distance_squared_to(g.pos) - (8.0 if e.kind == KOLOSS else 0.0)
				if d < bd:
					bd = d
					best = e
		if best != null:
			_laeufer.append(best)

func _ueberlaufen() -> void:
	for e in _laeufer:
		if e.tot or e.gone:
			continue
		enemies.erase(e)
		e.eigen = true
		e.seite = true
		e.hp = e.max_hp
		e.target = null
		e.src = e.kind
		troops.append(e)
		geholt += 1
		if record_events:
			events.append({"e": "verhext", "pos": e.pos, "id": e.id})
	_laeufer.clear()

## Der Flug eines Toten endet flach auf dem Boden, der eines Neuen auf den Füßen.
func _segeln(e: Unit) -> void:
	_glide(e)
	if e.air <= 0.0 and e.tot:
		e.gone = true

# ---------------------------------------------------------------- Karten: r Zutat hinein, s größere Portion, a Kunststück, t der ganze Topf

func _offer() -> void:
	player_level += 1
	level_times.append(time)
	var je: Array = [[], [], [], [], [], []] # je Gericht, zuletzt der ganze Topf
	for k in ZUTATEN:
		if topf.filter(func(z: Zutat) -> bool: return z.kind == k).size() < 2 and _lohnt_neu(k):
			je[gericht_von(k)].append("r%d" % k)
		if hat(k) and not kunst.has(k):
			je[gericht_von(k)].append("a%d" % k)
	for z in topf:
		if z.stufe < 4:
			je[gericht_von(z.kind)].append("s%d" % z.id)
	for i in TOPFKARTE.size():
		if extra[i] < TOPFKARTE[i][2]:
			je[5].append("t%d" % i)
	for l: Array in je:
		_wuerfeln(l)
	var wahl: Array[String] = []
	var folge: Array = [0, 1, 2, 3, 4]
	_wuerfeln(folge)
	if taken == 0: # drei verschiedene Richtungen, jede mit ihrer ersten Zutat
		folge.erase(BEIN)
		folge = [BEIN] + folge
		for g: int in folge.slice(0, 3):
			wahl.append("r%d" % GERICHT[g][1][0])
	else: # eine Karte führt immer den stärksten Topf weiter, eine ist eine andere Richtung, die dritte ist offen
		folge.sort_custom(func(x: int, y: int) -> bool: return punkte(x) > punkte(y))
		var zweit: int = folge[1] if card_rng.randf() < 0.6 else folge[card_rng.randi_range(2, 4)]
		var dritt: int = 5 if card_rng.randf() < 0.3 else folge[card_rng.randi_range(0, 4)]
		for g: int in [folge[0], zweit, dritt] + folge + [5]:
			if wahl.size() < 3 and not je[g].is_empty():
				wahl.append(je[g].pop_front())
	_wuerfeln(wahl)
	offer.assign(wahl)
	paused = true

## Ist der Topf voll, darf eine neue Zutat nie etwas aus dem eigenen Gericht verdrängen, das wäre keine Hilfe.
func _lohnt_neu(k: int) -> bool:
	var w := fliegt_raus()
	return w == null or gericht_von(w.kind) != gericht_von(k)

func _wuerfeln(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := card_rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t

## Ist der Topf voll, muss für eine neue Zutat eine heraus, und zwar aus dem schwächsten Gericht. Die Karte sagt, welche.
func fliegt_raus() -> Zutat:
	if topf.size() < PLAETZE:
		return null
	var z := topf[0]
	for q in topf:
		var a := punkte(gericht_von(q.kind)) * 10 + q.stufe
		if a < punkte(gericht_von(z.kind)) * 10 + z.stufe:
			z = q
	return z

func take(id: String) -> bool:
	if not can_take(id):
		return false
	var k := num(id)
	taken += 1
	paused = false
	match id[0]:
		"r":
			var weg := fliegt_raus()
			if weg != null:
				topf.erase(weg)
			var z := _rein(k)
			if taken == 1: # die erste Wahl soll man gleich sehen
				z.stufe = 2
		"s":
			zutat(k).stufe += 1
		"a":
			kunst[k] = true
		"t":
			extra[k] += 1
	_formen()
	wahl_art[id[0]] = wahl_art.get(id[0], 0) + 1
	verlauf.append([snappedf(sturm_t, 1.0), wave + 1, id, offer, roundi(hp / max_hp * 100.0)])
	if record_events:
		events.append({"e": "karte", "was": id})
	return true

# ---------------------------------------------------------------- Ende und Automaten

func tipp() -> String:
	if won:
		return ""
	if form[haupt()] < 2:
		return "Kein Gericht wurde richtig fertig. Bleib länger bei einem, dann kippt es in seine nächste Form."
	if topf.size() < 4:
		return "In deinem Topf waren nur %d Zutaten. Jede mehr spuckt zusätzlich ihre eigenen Leute." % topf.size()
	if ETAPPEN[wave][2] > 2 and not hat(KRAEHEN):
		return "Die Werfer standen ungestört hinten. Krähen fliegen über alle weg und holen sie sich."
	if ETAPPEN[wave][3] > 0 and not hat(GEIST) and not hat(SCHLEIM):
		return "Die Großen haben deine Leute zerlegt. Bombenschleime tun ihnen weh, und ein Geist holt sie auf deine Seite."
	return "Deine Leute sterben sowieso. Mach etwas daraus, zum Beispiel mit Letzter Gruß oder Leichenschmaus."

## wie: g0 bis g4 (ein Gericht, danach das zweitstärkste), breit (nie zweimal dasselbe), blind, neu (nur Zutaten), satt (nur Portionen), topf (nur Karten für den ganzen Topf), klug
func automat(wie: String, zufall: RandomNumberGenerator) -> void:
	var wahl: String = offer[zufall.randi_range(0, offer.size() - 1)]
	if wie != "blind":
		var bw := -INF
		var kommt: Array = ETAPPEN[wave]
		for id in offer:
			var k := num(id)
			var w := zufall.randf() * 0.5
			if wie[0] == "g" and wie.length() == 2:
				var g := gericht(id)
				if g == int(wie[1]):
					w += 12.0 if punkte(g) < BRAUCHT[2] else 5.0 # erst das Ziel, dann alles andere
				elif g >= 0:
					w += 4.0 + (punkte(g) if punkte(g) < BRAUCHT[2] else 0) * 0.5
				else:
					w += 4.5
				if id[0] == "r" and taken < 6:
					w += 1.0
			match wie:
				"breit":
					w += 9.0 - (punkte(gericht(id)) if gericht(id) >= 0 else 3)
				"neu":
					w += 9.0 if id[0] == "r" else 0.0
				"satt":
					w += 9.0 if id[0] == "s" else 0.0
				"topf":
					w += 9.0 if id[0] == "t" else 0.0
				"klug":
					match id[0]:
						"r":
							w += 9.0 if topf.size() < 4 else 6.0 if topf.size() < PLAETZE else 2.0
							if kommt[2] > 1 and k == KRAEHEN or kommt[3] > 0 and k in [GEIST, SCHLEIM] or kommt[1] > 12 and k in [FEUER, IRRLICHT, MOPS]:
								w += 2.0
							if hat(k):
								w -= 1.5
							if k in [HASE, HUHN] and (topf.size() < 3 or hat(k)):
								w -= 4.0
						"s":
							w += 6.5 if not zutat(k).kind in [HASE, HUHN] else 2.0
						"a":
							w += 4.0 + topf.filter(func(z: Zutat) -> bool: return z.kind == k).size() * 1.5
						"t":
							w += [7.0, 5.0, 5.0, 6.0, 5.0, 5.0][k]
			if w > bw:
				bw = w
				wahl = id
	take(wahl)
