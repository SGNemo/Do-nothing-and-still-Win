class_name Dammbruch
extends Sim
## Der Kampf: erst Not, dann Dammbruch. Was Kessel, Karten, Relikte und Vorstellungen daran ändern, steht in zutaten.gd.
## Ohne all das, nur mit Truppen und Werten (nackt): exe mit dem Merkmal "dammbruch" oder Startoption dammbruch=1.
##
## 1. Gegner kommen als Sturm: Sie stellen sich rundherum auf und rennen dann gemeinsam los. Wer dicht am Kessel steht, hält ihn fest.
## 2. Truppen treffen mit Wucht: Ab Stufe 2 fliegt davon, wer fällt, und reißt um, wen er trifft. Je Stufe eine Reihe mehr.
## 3. Kipppunkt: Rastet eine Truppe aus (Stufe 4), bricht der Damm. Danach tut sie etwas Neues, jede auf ihre Art, siehe rausch.gd.
## 4. Eskalation: Karten, die zu ausgerasteten Truppen passen, zählen in `ausbau` und machen sie stärker, ohne Deckel.
##    Mehrere ausgerastete Truppen lösen sich gegenseitig aus (Rausch.funke).
## 5. Mauern: In jedem Akt eine. `haerte` steigt über den Run, wer zu wenig ausbaut, wirft irgendwann niemanden mehr um.
## In der Not kocht der Kessel schneller: Dann liegt mitten im Sturm eine Karte aus.
##
## Andere Welten erben hiervon und überschreiben sturm(), sturm_zahl(), mauern(), bosse(), _reihe() und _boss_kommt().

enum { NORMAL, MAUER, BOSSKAMPF, ZWISCHENBOSS }
## Je Sturm: Gegner je Schub, Leben, Seiten, Kolosse, Werfer, Schübe, Härte. Drei Akte zu sieben, der sechste ist die Mauer, der siebte der Boss.
static var STURM: Array = [
	[14, 1.1, 1, 0, 0, 1, 1.0],
	[24, 1.6, 2, 0, 0, 1, 1.0],
	[30, 2.2, 2, 1, 0, 2, 1.0],
	[38, 2.8, 3, 2, 0, 2, 1.0],
	[48, 3.4, 3, 3, 0, 2, 1.0],
	[110, 4.0, 4, 5, 0, 1, 1.0],
	[40, 4.0, 3, 2, 0, 1, 1.1],
	[70, 4.4, 4, 4, 4, 2, 1.15],
	[80, 4.8, 3, 8, 0, 2, 1.25],
	[90, 5.2, 6, 5, 6, 2, 1.35],
	[90, 5.6, 2, 14, 0, 2, 1.45],
	[100, 6.0, 4, 8, 8, 2, 1.6],
	[170, 6.5, 5, 16, 8, 2, 2.4],
	[60, 6.5, 4, 4, 4, 1, 1.8],
	[110, 7.0, 6, 8, 8, 2, 1.95],
	[120, 7.5, 3, 18, 0, 2, 2.1],
	[130, 8.0, 6, 10, 12, 2, 2.4],
	[130, 8.5, 2, 24, 0, 2, 2.6],
	[140, 9.0, 5, 14, 12, 2, 2.9],
	[250, 10.0, 6, 26, 14, 2, 4.4],
	[80, 10.0, 4, 8, 8, 1, 3.2]]
static var BOSS_LEBEN: Array[float] = [16000.0, 150000.0, 230000.0]
## Was auf der Karte steht, wenn sie kippt
const AUSRASTER: Array[String] = ["Kreiselt durch die Reihen, Gefallene stehen für dich auf", "Wer davonfliegt, platzt gleich mit", "Der Blitz springt durch die ganze Horde", "Jeder Schlag lässt den Boden beben",
	"Wird zur Windhose und wirbelt alle hoch", "Fährt in Gegner, die dann für dich kämpfen", "Überall sprießen Pilze, die alle hochwerfen", "Zündet Gegner an, die durch die eigenen Reihen rennen",
	"Rollt alles auf, bis die Kugel platzt", "Beim Trommelschlag hüpft die ganze Horde", "Packt einen Haufen und klatscht ihn auf den Boden", "Aus dem Riesenei stürmen Küken durch alles durch"]
static var WEITWEG := 17.0 # so weit vom Kessel stellen sie sich auf
static var RENNT := 1.7 # so viel schneller laufen sie im Sturm
static var HAUT := 0.7 # Schaden am Kessel
static var ENG_AB := 3.0 # so viele dicht am Kessel spürt er
static var ENG_VOLL := 13.0 # und bei so vielen kommt er nicht mehr vom Fleck
static var STANDFEST := 0.6 # unter so viel Wucht gegen die Härte bleiben sie einfach stehen
static var BOSS_SCHLAG := 0.12 # so viel vom Leben nimmt ein Bosstreffer höchstens
static var AUFATMEN := 0.25 # so viel Leben gibt es zurück, wenn eine Mauer bricht
static var NOT_ZEIT := 3.0 # so lange Not, bis eine Karte kommt
static var WURF: Array[float] = [0.0, 0.0, 4.0, 5.5, 8.5] # so weit fliegt ein Umgekegelter je Stufe
static var KUGEL_ZEIT := 4.4
static var KUGEL_TEMPO := 7.0
const KUGEL_VOLL := 12 # so viele kleben höchstens an der Kugel, je Karte danach mehr
const KUGEL_MEHR := 7
const SCHLAG_WEIT := 2.0 # so nah muss einer vorbeifliegen, damit ihn deine Leute zurückschlagen
const SCHLAG_PAUSE := 1.3 # Spielsekunden, je Figur
const FURCHT := 5.5 # so weit um eine große Kugel rennen alle davon
const FLUG_MAX := 60
const HALTEN := 2 # hält er die Mauer so oft ohne Ausraster, ist er durch. Die nächste ist dicker.
static var GEDULD := 45.0 # Spielsekunden, danach werden die Gegner eines Schubs wütend, damit kein Kampf hängt
static var ZORN := 25.0 # und nach so vielen weiteren tut alles doppelt so weh
static var RAENGE: Array[float] = [10.0, 24.0] # ab so viel Ausbau dreht eine Ausgerastete noch einmal auf
static var RANG_WUCHT := 0.12 # so viel mehr Wucht je Rang
static var RANG_TEMPO := 0.25 # und so viel öfter rastet sie aus
const WILDER := 1.5 # so viel zählt ein Aufstieg nach dem Kipppunkt

enum { SAMMELN, STURMLAUF, LUFT }
var lage := LUFT
var uhr := 0.0 # Spielsekunden in dieser Lage
var gross := 0 # so viele waren es im laufenden Sturm
var kipp := false
var kipp_t := 0.0
var ringer := 0 # diese Art hat ihn ausgelöst
var ring := -1.0 # Radius der Welle beim Dammbruch
var ladung: Array[int] = [] # diese Arten halten den Schlag zurück, bis die Horde dicht steht, siehe _spannen
var lade_t := 0.0
var knall_vor := 0 # so viele waren vor dem Knall schon geflogen, zum Messen
var spannung := 0.0 # 0 bis 1: wie dicht sie schon steht
var herde: Array[Vector2] = [] # von hier fegt der Knall los
var ring_ruhe := 6.0
var nachhall := 0.0 # so lange nach dem Knall kommt keine Kartenwahl
var enge := 0.0 # 0 frei, 1 eingekeilt
var angst := 0.0 # so lange steckt er schon in der Not
var notkarten := 0
var roller: Unit # wer gerade kegelt
var geworfen := 0
var mauer := 0 # so oft ist er schon an der Mauer hängen geblieben, sie wird jedes Mal dicker
var rang: Array[int] = [] # je Art: wie oft sie nach dem Ausrasten noch einmal aufgedreht hat
var ausbau: Array[float] = [] # je Art: passende Karten nach ihrem Kipppunkt
var schub_nr := 0 # der wievielte Schub dieses Sturms
var haerte := 1.0
var ringe: Array = [] # laufende Beben, siehe rausch.gd
var knaller: Array = []
var pilze: Array = []
var eier: Array = []
var kueken: Array = []
var fackeln := 0
var varianten: Array[int] = [] # je Art: 0 Original, 1 oder 2, siehe variante.gd
var spaeter: Array = [] # was die Varianten angestoßen haben und gleich einschlägt
var wuerfe: Array = []
var pfuetzen: Array = []
var seelen := 0
var funke_ab := {} # Art -> ab wann sie wieder auslöst
var funken := 0 # nur zum Messen
var gerade: Unit # welche Truppe gerade dran ist
var lieb := -1 # nur für Automaten: diese Truppe zuerst
var brueche: Array = [] # nur zum Messen: [Sturm, Zeit, Art]
var schlag_ab := {} # id -> ab wann er wieder zurückschlagen darf
var zurueck := 0 # nur zum Messen
var kette_best := 0
var kugeln: Array[int] = [] # nur zum Messen: so viele klebten beim Platzen
## Zwischenbosse, siehe zwischenboss.gd
var zwischen: Array[Unit] = [] # wer gerade auf dem Feld ist, der Pudding auch in Stücken
var zwischen_folge: Array[int] = []
var zwischen_nr := 0
var zwischen_art := 0
var zwischen_seit := 0.0
var zwischen_ende := 0.0
var zwischen_log: Array = [] # nur zum Messen: [Art, der wievielte, Dauer, Leben des Kessels]
var zeig_zb := 0 # nur zum Ansehen: immer dieser
var begraben: Array[Unit] = []
var gewachsen := 0
## Relikte der Regie, siehe regie.gd
var zuletzt := "" # Karte davor
var mal := 1
var probe := -1 # diese Truppe tobt gerade nur zur Probe
var probe_t := 0.0
var probe_ab := 0 # erst ab diesem Akt wieder
var domino_ruhe := 0.0
var dominos := 0 # nur zum Messen
var protokoll: Array = [] # nur zum Messen: [Zeit, Ereignis, Zahl]
var vorrat := 0.0 # angesparte Karten aus zusätzlicher XP
var stoss_ab := 0.0 # ab wann ein Knall des Kessels wieder wirft
var in_kiste := false
var tief := 0 # so viele Knalle stecken gerade ineinander
var nachknall: Array = []
var mischt := false # gerade schlägt eine Mischung zu, die kennt nur die Originale

func _init(s: int, with_events := false, load_out := {}) -> void:
	nackt = load_out.has("versuch")
	Kesselkunst.AN = 0.0 if nackt else 1.0
	COMBOS = Kesselkunst.AN
	DUOS = Kesselkunst.AN
	Skill.AN = Kesselkunst.AN # bis zum Kipppunkt, danach gibt es die Ausraster
	ANLAUF = 9.0
	STAGE_LEVEL.assign([0, 5, 12, 20] if nackt else [0, 4, 9, 15]) # hier gibt es weniger Level als früher
	FRUEH = 0.0 # wie stark die ersten Stürme sind, steht in STURM
	ausbau.resize(ALL_KINDS)
	ausbau.fill(0.0)
	rang.resize(ALL_KINDS)
	rang.fill(0)
	varianten.resize(ALL_KINDS)
	varianten.fill(0)
	var wahl: Array = load_out.get("varianten", [])
	for k in mini(KINDS, wahl.size()):
		varianten[k] = clampi(int(wahl[k]), 0, 2)
	zwischen_folge = Zwischenboss.folge(s)
	super(s, with_events, load_out)
	place = Vector2(100000, 0)
	place_kind = ORT_BOSS
	wave_left = 100.0

# --- Was eine Welt überschreiben kann

func sturm(w: int) -> Array:
	return STURM[mini(w, STURM.size() - 1)]

## In dieser Spalte steht in sturm() das Leben, davor und dahinter die Zahl der Gegner
func leben_spalte() -> int:
	return 1

func sturm_zahl() -> int:
	return STURM.size()

func mauern() -> Array[int]:
	return [5, 12, 19]

func bosse() -> Array[int]:
	return [6, 13, 20]

## Stürme mit einem Zwischenboss
func zwischenbosse() -> Array[int]:
	return [2, 4, 9, 11, 16, 18]

func hat_zwischenboss(w: int) -> bool: # nach dem letzten Akt geht es im selben Takt weiter
	return w in zwischenbosse() or w >= sturm_zahl() and Zwischenboss.nummer(w) >= 0 and not zwischenbosse().is_empty()

func art(w: int) -> int:
	if hat_zwischenboss(w) and Zwischenboss.AN > 0.0:
		return ZWISCHENBOSS
	w = falte(w)
	return MAUER if w in mauern() else BOSSKAMPF if w in bosse() else NORMAL

## Endlos: Nach dem letzten Sturm kommt der letzte Akt immer wieder.
func falte(w: int) -> int:
	return w if w < sturm_zahl() else sturm_zahl() - SECTION + (w - sturm_zahl()) % SECTION

func _plan_waves() -> void:
	while wave_kinds.size() < maxi(sturm_zahl(), wave) + 2 + SECTION: # nur für die Anzeige, was kommt, steht in sturm()
		var w := wave_kinds.size()
		match art(w):
			BOSSKAMPF:
				wave_kinds.append(W_BOSS1 + bosse().find(falte(w)))
			MAUER:
				wave_kinds.append(W_ALLES)
			ZWISCHENBOSS:
				wave_kinds.append(W_GEMISCHT)
			_:
				wave_kinds.append(_sorte(sturm(falte(w))))
		fragen.append(-1)

func _sorte(s: Array) -> int:
	return W_KOLOSSE if s[3] > 0.12 * s[0] else W_WERFER if s[4] > 0.06 * s[0] else W_ANSTURM

func boss_wave() -> int:
	for w in range(wave, wave + SECTION):
		if art(w) == BOSSKAMPF:
			return w
	return wave

func last_wave() -> int:
	return sturm_zahl()

func wave_len() -> float: # nur für die Leiste oben
	return 100.0

func wave_name(k: int) -> String:
	if k >= W_BOSS1 and k <= W_BOSS3:
		return super(k)
	if k == W_ALLES:
		return "Die Mauer"
	if k == W_GEMISCHT:
		return "Ein Zwischenboss" if zwischen.is_empty() or art(wave) != ZWISCHENBOSS else Zwischenboss.NAMEN[zwischen_art]
	return super(k) if not nackt else "Der Damm ist gebrochen" if kipp else "Sie werden immer mehr"

func wave_tip(k: int) -> String:
	return "da kommt nur ein starker Aufbau durch" if k == W_ALLES else "hat einen Trick und bringt eine Kiste mit" if k == W_GEMISCHT else ""

func wave_title(w: int) -> String:
	return super(w) if art(w) != ZWISCHENBOSS or nackt else Zwischenboss.NAMEN[Zwischenboss.welcher(self, w)]

func wave_rat(w: int) -> String:
	return super(w) if art(w) != ZWISCHENBOSS or nackt else Zwischenboss.TRICK[Zwischenboss.welcher(self, w)]

func win_text() -> String:
	return "Alle weggefegt!" if nackt or bosses >= 3 else super()

func _next_place() -> void:
	pass

func _tier() -> float: # die Härte steht in STURM
	return 0.0

func _drive() -> float:
	return 1.15 if kipp else 1.0

# ---------------------------------------------------------------- Karten

func deck() -> Array[String]:
	var out: Array[String] = []
	for k in KINDS:
		out.append("t%d" % k)
		out.append("l%d" % k)
	out.append_array(["s0", "s1", "s2"])
	if not nackt:
		for i in MIX.size():
			out.append("f%d" % i)
		out.append_array(Karten.alle())
	return out

## Welche zwei Werte eine Truppe braucht, der wichtigere zuerst
func braucht(k: int) -> Array[int]:
	return Variante.werte(k, varianten[k])

func missing(i: int) -> Array[int]:
	var m: Array[int] = [0, 0, 0]
	if i >= KINDS or level[i] >= MAX_LEVEL:
		return m
	var b := braucht(i)
	m[b[0]] = maxi(0, level[i] - 1 - stat[b[0]])
	if level[i] == 3:
		m[b[1]] = maxi(0, 1 - stat[b[1]])
	return m

func _basis(id: String) -> float:
	return super(id) * (Zutaten.FONDUE_NEU if pot == K_FONDUE and id[0] == "t" and count[num(id)] == 0 and not nackt else 1.0)

## Nach dem Kipppunkt gibt es für sie kein Ende: Stufen und Werte gehen immer weiter.
func available(id: String) -> bool:
	var i := num(id)
	if id[0] == "l" and count[i] > 0 and raging(i):
		return true
	if id[0] == "s" and kipp:
		return true
	if id == "t8" and count[MOPS] >= 2: # vier Kugeln reichen, mehr sieht man nicht mehr einzeln
		return false
	return super(id)

## So sehr hilft diese Karte einer Truppe. 0: gar nicht.
func hilft(id: String, k: int) -> float:
	var i := num(id)
	match id[0]:
		"l":
			return 3.0 if i == k and count[k] > 0 else 0.0
		"t":
			return 0.0 if i != k else 4.0 if count[k] == 0 else 1.0 if raging(k) else 0.5
		"s":
			if raging(k):
				return 1.5 if i == braucht(k)[0] else 0.7 if i == braucht(k)[1] else 0.0
			return 2.0 if missing(k)[i] > 0 else 0.4 if i in braucht(k) else 0.0
	return Zutaten.hilft(self, id, k)

## Die Truppe, die am weitesten ist, das Skelett vom Anfang zählt erst ab Stufe 2
func liebling() -> int:
	var best := -1
	var bw := 0.0
	for k in KINDS:
		if count[k] == 0 or raging(k) or k == SKELETT and level[k] < 2:
			continue
		var w: float = level[k] * 2.0 + count[k] - missing(k).max() * 0.5
		if w > bw:
			bw = w
			best = k
	return best

## Wer sich festlegt, findet immer einen nächsten Schritt.
func _deal() -> void:
	super()
	Regie.erste_wahl(self)
	var k := liebling()
	if k < 0:
		for i in KINDS:
			if count[i] > 0 and raging(i) and (k < 0 or ausbau[i] > ausbau[k]):
				k = i
	if k < 0 or offer.any(func(id: String) -> bool: return hilft(id, k) >= 1.0):
		return
	var gut := deck().filter(func(id: String) -> bool: return available(id) and hilft(id, k) >= 1.0)
	if not gut.is_empty():
		offer[card_rng.randi_range(0, offer.size() - 1)] = gut[card_rng.randi_range(0, gut.size() - 1)]

## Für Automaten: legt sich auf eine Truppe fest, dann auf eine zweite, die dieselben Werte braucht. false: nichts passt.
func nimm() -> bool:
	if lieb < 0:
		lieb = seed_value % KINDS
	var ziel := lieb
	if count[lieb] == 0 and not offer.has("t%d" % lieb): # liegt sie nicht aus, nimm eine, die da ist
		for id in offer:
			if id[0] == "t" and count[num(id)] == 0 and time < 5.0:
				lieb = num(id)
				ziel = lieb
				break
	if raging(lieb):
		for k in KINDS:
			if k != lieb and braucht(k)[0] == braucht(lieb)[0] and count[k] > 0 and not raging(k):
				ziel = k
	var best := ""
	var bw := 0.0
	for id in offer:
		var w: float = hilft(id, ziel) + 0.8 * hilft(id, lieb)
		if raging(lieb) and id[0] == "t" and count[num(id)] == 0 and braucht(num(id))[0] == braucht(lieb)[0] and ziel == lieb:
			w += 3.0
		w += 0.1 if id[0] == "s" else 0.0
		if w > bw:
			bw = w
			best = id
	return best != "" and take(best)

## Zum Ansehen: Diese Truppen sind schon ausgerastet, es geht mit Sturm w weiter.
func zeig_rausch(arten: Array, w: int) -> void:
	for a: String in arten:
		var k := int(a)
		for i in 2:
			count[k] += 1
			_add_troop(k)
		level[k] = MAX_LEVEL
		ausbau[k] = maxf(0.0, w - 6)
		_kippen(k)
	lieb = int(arten[0])
	taken = w + 3
	wave = w
	while player_level < w + 3:
		player_level += 1
	ladung.clear()

func _learn(sort: String, i: int) -> void:
	var vorher := raging(i) if sort in ["l", "t"] else false
	if sort == "l" and vorher: # noch wilder
		ausbau[i] += WILDER
	else:
		super(sort, i)
	if sort == "t" and vorher:
		ausbau[i] += 1.0
	if sort == "t" and not nackt: # Verwandte und Neue im Topf stecken die Ausgerasteten an, sonst lohnt sich nur eine Truppe
		for k in KINDS:
			if k != i and dabei(k) and raging(k):
				ausbau[k] += (Zutaten.VERWANDT if Geschmack.VON[k].any(func(g: int) -> bool: return Geschmack.VON[i].has(g)) else 0.0) + (Zutaten.NEULING if count[i] <= 1 else 0.0)
	if sort == "s":
		for k in KINDS:
			if dabei(k) and raging(k):
				ausbau[k] += 1.0 if i == braucht(k)[0] else 0.5 if i == braucht(k)[1] else 0.0
	if sort == "g": # ein Gewürz zählt für alle, die danach schmecken
		for k in KINDS:
			if dabei(k) and raging(k) and Karten.schmeckt(k, i / 2):
				ausbau[k] += Zutaten.GEWUERZ_AUSBAU
	if record_events:
		events.append({"e": "staerker", "sort": sort, "i": i})
	if sort == "l" and raging(i) and not vorher:
		_kippen(i)
	for k in KINDS:
		if not nackt and rang[k] < RAENGE.size() and ausbau[k] >= RAENGE[rang[k]] and super.raging(k):
			_aufdrehen(k)

## So hart trifft ihr Ausraster, ohne Deckel
func wucht(k: int) -> float:
	return (1.0 + (0.16 * ausbau[k] if nackt else 0.2 * pow(ausbau[k], 0.85))) * (1.0 + RANG_WUCHT * rang[k]) * (Rausch.STARK[k] if varianten[k] == 0 else float(Variante.von(k, varianten[k]).stark)) * (1.0 if nackt else Zutaten.wucht(self, k))

## Tobt diese Truppe gerade auf die Art ihrer Variante?
func eigen(k: int) -> bool:
	return varianten[k] > 0 and raging(k)

## Zur Probe tobt eine Truppe auch einmal kurz. Beim Kartenwählen zählt das nicht.
func raging(i: int) -> bool:
	return super(i) or i == probe and not paused

func card_gain(id: String) -> int:
	mal = 2 if Regie.doppelt(self, id) else 1
	var i := num(id)
	var n := 1
	if card_times() > 1:
		if id[0] == "l" and not super.raging(i):
			level[i] += 1
			n = 2 if level[i] < MAX_LEVEL and available(id) else 1
			level[i] -= 1
		else:
			n = card_times() if id[0] == "l" or id[0] == "s" and kipp else super(id)
	mal = 1
	return n

func card_times() -> int:
	return super() * mal

func take(id: String) -> bool:
	if not can_take(id):
		return false
	mal = 2 if Regie.doppelt(self, id) else 1
	var ok := super(id)
	zuletzt = "" if mal > 1 else id # jedes zweite Mal
	mal = 1
	return ok

func _hand_size() -> int:
	return maxi(2, super() - (1 if relic(R_DOPPELT) else 0))

func figuren(k: int) -> int:
	var v := Variante.von(k, varianten[k])
	return v.figuren if v.get("figuren", 0) > 0 else super(k)

func art_name(k: int) -> String:
	return Variante.titel(k, varianten[k])

func _troop_hp(k: int) -> float:
	return super(k) * float(Variante.von(k, varianten[k]).get("leib", 1.0))

func _troop_dmg(k: int) -> float:
	return super(k) * float(Variante.von(k, varianten[k]).get("leib", 1.0))

## Für die Karte: Um so viel Prozent wächst [Wucht, Reichweite], wenn eine Ausgerastete noch einmal aufsteigt
func wilder(k: int) -> Array[int]:
	var alt := [wucht(k), mass(k)]
	ausbau[k] += WILDER
	var neu := [wucht(k), mass(k)]
	ausbau[k] -= WILDER
	return [roundi((neu[0] / alt[0] - 1.0) * 100.0), roundi((neu[1] / alt[1] - 1.0) * 100.0)]

## Und so weit reicht er. Wächst langsamer, sonst füllt er bald das ganze Bild.
func mass(k: int) -> float:
	return minf(2.4 + 0.3 * rang[k], 1.0 + 0.09 * ausbau[k])

## Tut diese Figur gerade etwas, das es nur nach dem Kipppunkt gibt?
func rast(u: Unit) -> bool:
	return u.kind < KINDS and u.dead <= 0.0 and (u.r_t > 0.0 or u.kind == MOPS and raging(MOPS) and u.hold > 0.0)

## Die XP-Leiste zeigt, wie viel vom Sturm geschafft ist. Gewählt wird danach oder mitten in der Not.
func _earn(x: float) -> float:
	if in_kiste:
		vorrat += Zutaten.KISTE_XP * x / (12.0 + _gap(player_level) * 0.25)
	return x

## Hier fallen viel mehr als früher, der Ruhm soll trotzdem vor allem aus Wellen und Bossen kommen.
func glory_parts(stopping := false) -> Array[int]:
	var war := kills
	kills /= 3
	var out := super(stopping)
	kills = war
	return out

func _haste() -> float:
	return super() * (1.0 + Zutaten.DRUCK_TEMPO * druck if pot == K_DRUCK else 1.0)

func _dps_grow() -> float: # Winzlinge und Fundstücke halten mit den Stürmen halbwegs mit
	return super() * (1.0 if nackt else 1.0 + 0.1 * wave)

func _blast(p: Vector2, r: float, dmg: float, src: int, echo := false) -> void:
	if tief >= 6 and not nackt: # knallt es wegen eines Knalls wegen eines Knalls, geht es im nächsten Augenblick weiter
		if nachknall.size() < 60:
			nachknall.append([p, r, dmg, src, echo])
		return
	tief += 1
	super(p, r, dmg, src, echo)
	tief -= 1
	if src == SRC_KESSEL or src == SRC_FUND:
		Zutaten.stoss(self, p, r)

## Eine Kiste kann eine Truppe zum Ausrasten bringen, dann bricht auch hier der Damm.
func _open_chest(p: Vector2, at_least := 0) -> void:
	var vorher := range(KINDS).map(raging)
	in_kiste = true
	super(p, at_least)
	in_kiste = false
	for k in KINDS:
		if count[k] > 0 and raging(k) and not vorher[k]:
			_kippen(k)

# ---------------------------------------------------------------- Stürme

func step() -> void:
	if paused or over:
		return
	roller = null
	gerade = null
	fackeln = 0
	for e in enemies:
		fackeln += 1 if e.fackel > 0.0 else 0
	if not nachknall.is_empty():
		var jetzt := nachknall
		nachknall = []
		for b: Array in jetzt:
			_blast(b[0], b[1], b[2], b[3], b[4])
	super()
	if over or paused:
		return
	wave_left = 100.0
	uhr += TICK
	_eng()
	Rausch.welt(self)
	Variante.welt(self)
	Regie.probe(self)
	if kipp:
		kipp_t += TICK
		_welle()
	var da := 0
	for e in enemies:
		da += 0 if e.gone or e.tot or riese(e) else 1
	var was := art(wave)
	if ring > 0.0 or karte_wartet():
		return
	match lage:
		SAMMELN:
			if uhr > ANLAUF + (1.8 if not kipp else 0.4):
				_los()
		STURMLAUF:
			var schuebe: int = Zutaten.zeile(self, wave)[5]
			var fertig := (schub_nr - da / maxf(1.0, gross)) / schuebe
			if was == BOSSKAMPF:
				fertig = 1.0 - boss.hp / boss.max_hp if boss != null else 1.0
			elif was == ZWISCHENBOSS:
				fertig = 1.0 - Zwischenboss.rest(self) if not zwischen.is_empty() else 1.0
			fertig = clampf(fertig, 0.0, 1.0)
			wave_left = 100.0 - fertig * 99.0
			earned = maxf(earned, last_at + (next_at - last_at) * minf(0.96, fertig))
			if was == MAUER:
				angst += TICK * enge
				if angst > NOT_ZEIT and notkarten < 4 and da > 8:
					angst = 0.0
					notkarten += 1
					_notiz("Notkarte", da)
					_karte()
					return
			if was == BOSSKAMPF:
				if boss == null:
					if da <= gross * 0.4:
						_geschafft()
				elif da <= gross * 0.35:
					_nachschub()
			elif was == ZWISCHENBOSS: # vorbei ist es, wenn er liegt
				if zwischen.is_empty(): # erst darf er zu Ende umfallen
					if da <= gross * 0.5 and time - zwischen_ende > 4.6:
						_geschafft()
				elif da <= gross * 0.12:
					_nachschub()
			elif da <= gross * (0.4 if kipp else 0.12) or uhr > 60.0 and was == NORMAL:
				if schub_nr < schuebe:
					_nachschub()
					if not nackt and was == NORMAL and schub_nr == schuebe / 2 and schuebe > 3: # lange Stürme bringen mittendrin eine Karte
						_karte()
						return
				elif da <= gross * (0.0 if nackt and wave == sturm_zahl() - 1 else 1.0):
					if was == MAUER and not kipp and mauer < HALTEN - 1: # gehalten, obwohl nichts gekippt ist: Er kommt gleich noch einmal
						mauer += 1
						if record_events:
							events.append({"e": "mauer_steht"})
						schub_nr = 0
						_nachschub()
						_karte()
					else:
						_geschafft()
		LUFT:
			if uhr > (1.0 if wave == 0 or kipp or schub_nr > 0 else 2.5):
				_aufstellen()

func _nachschub() -> void:
	lage = LUFT
	uhr = 0.0

func _karte() -> void:
	earned = next_at
	_offer()

func _geschafft() -> void:
	_notiz("geschafft", int(hp / max_hp * 100.0))
	if art(wave) == MAUER:
		hp = minf(max_hp, hp + max_hp * AUFATMEN)
		if record_events:
			events.append({"e": "mauer_faellt"})
	mauer = 0
	if nackt and wave >= sturm_zahl() - 1:
		over = true
		won = true
		return
	wave += 1
	schub_nr = 0
	notkarten = 0
	angst = 0.0
	lage = LUFT
	uhr = 0.0
	wave_left = 100.0
	_plan_waves()
	if record_events:
		events.append({"e": "wave"})
	var mehr := Zutaten.anschreiben(self)
	if mehr >= 0:
		extra_picks += mehr
		_karte()

func _notiz(was: String, n := 0) -> void:
	protokoll.append([snappedf(time, 0.1), was, n, wave, kills])

func _aufstellen() -> void:
	var s := Zutaten.zeile(self, wave)
	if art(wave) == MAUER and not kipp:
		s[0] = int(s[0] * (1.0 + 0.5 * (mauer if nackt else mini(mauer, 4))))
		s[1] *= (1.0 + 0.4 * mauer) * zorn()
		s[3] += 3 * (mauer if nackt else mini(mauer, 4))
	haerte = s[6]
	if art(wave) == ZWISCHENBOSS: # er bringt nur ein kleines Gefolge mit
		s[0] = int(s[0] * Zwischenboss.GEFOLGE)
		s[3] = 0
		if schub_nr == 0:
			gewachsen = 0
			Zwischenboss.kommt(self)
	gross = 0
	for e in enemies:
		gross += 0 if e.gone or riese(e) else 1
	if schub_nr == 0 and art(wave) == BOSSKAMPF and boss == null:
		_boss_kommt()
	if not nackt:
		s[0] = int(s[0] * (1.0 + Zutaten.SCHUB_MEHR * schub_nr))
	schub_nr += 1
	lage = SAMMELN
	uhr = 0.0
	_notiz("kommt", s[0])
	var a := heading + rng.randf_range(-0.5, 0.5)
	var seiten: int = s[2]
	var teil := func(n: int, i: int) -> int: return n / seiten + (1 if i < n % seiten else 0)
	for i in seiten:
		_reihe(a + i * TAU / seiten, teil.call(s[0], i), teil.call(s[3], i), teil.call(s[4], i), s[1])
		gross += teil.call(s[0], i)

func _boss_kommt() -> void:
	var nr := bosse().find(falte(wave))
	place = kp + Vector2.from_angle(heading) * 13.0
	place_kind = ORT_BOSS
	boss = _spawn(boss_kinds()[nr], place + Vector2.from_angle(heading) * 8.0)
	boss.max_hp = BOSS_LEBEN[nr] * boss_mal()
	boss.hp = boss.max_hp
	_boss_guards()
	stolen = 0.0
	boss_times.append(time)

func boss_mal() -> float:
	return 1.0 if nackt else boss_mul() * Zutaten.AKT_BOSS[mini(bosses, 2)] * pow(Zutaten.ENDLOS_BOSS, maxi(0, bosses - 2))

## Wachen und Verstärkung kommen hier wie ein kleiner Sturm.
func _boss_guards() -> void:
	boss_mad = false
	if stufe >= V_WACHEN:
		_reihe(heading, 8 + bosses * 4, 2, 0, Zutaten.zeile(self, wave)[1])

func _from_sides(sides: int) -> void:
	var a := rng.randf() * TAU
	for i in sides:
		_reihe(a + i * TAU / sides, 6 + bosses * 3, 1, 1, Zutaten.zeile(self, wave)[1])
		packs[-1].attack = lage == STURMLAUF

func _boss_down() -> void:
	boss_log.append({"count": count.duplicate(), "merged": merged.duplicate(), "life": hp / max_hp})
	bosses += 1
	redeals += 1
	boss_times.append(time)
	hp = minf(max_hp, hp + max_hp * (0.3 + (0.25 if relic(R_SNACK) else 0.0)))
	if not nackt:
		_open_chest(boss.pos, 2)
		decision = true # aufhören oder weiter?
		paused = true
	_notiz("Boss weg", int(boss_times[-1] - boss_times[-2]))
	boss = null
	Flucht.ruhe(self)
	extra_picks += 1 # nach dem Boss darf man zweimal wählen
	place = Vector2(100000, 0)
	for e in enemies: # ohne ihn haben die anderen keine Lust mehr
		if frei(e):
			werfen(e, e.pos - kp, rng.randf_range(4.0, 9.0), true, 0, e.von)

## Eine Schar an einer Seite: breite Reihen im Bogen um den Kessel
func _reihe(a: float, n: int, dicke: int, werfer: int, leben: float) -> void:
	var dir := Vector2.from_angle(a)
	var p := _new_pack(kp + dir * WEITWEG, 0)
	p.patience = 10000.0
	var breit := clampi(roundi(sqrt(n) * 1.7), 4, 11)
	for i in n:
		var e := _spawn(KOLOSS if i < dicke else WERFER if i >= n - werfer else SCHLAEGER, p.pos, p)
		e.max_hp *= leben
		e.hp = e.max_hp
		e.frage = -1
		var r := WEITWEG + i / breit * 1.35
		var j := (i % breit - (mini(breit, n) - 1) * 0.5) * 1.15 + (0.5 if i / breit % 2 else 0.0)
		e.off = Vector2.from_angle(a + j / WEITWEG) * (r + rng.randf_range(-0.25, 0.25)) - dir * WEITWEG
		e.pos = p.pos + e.off
		e.prev = e.pos
	_kommt(p)

func _los() -> void:
	lage = STURMLAUF
	uhr = 0.0
	angst = 0.0
	_notiz("los", gross)
	for p in packs:
		if not p.attack:
			p.attack = true
			if record_events and p.n > 0:
				events.append({"e": "alarm", "pos": p.pos})

func _spawning() -> void:
	pass

func _packs() -> void: # wer sich aufgestellt hat, wandert mit, bis es losgeht
	super()
	for p in packs:
		if not p.attack and p.kommt <= 0.0:
			p.pos += kp - kp_prev
			p.goal = p.pos

func _eile(e: Unit) -> float:
	return (RENNT if e.pack != null and e.pack.attack else 1.0) * (1.25 if e.kind == KOLOSS else 1.0)

## Wer drängelt, läuft an deinen Leuten vorbei. Aufhalten kann ihn nur, wer ihn umwirft oder erledigt.
func _draengelt(e: Unit) -> bool:
	return not nackt and e.kind != WERFER and (e.id * 37) % 100 < Zutaten.DRAENGLER[clampi(wave / 7, 0, 2)] * 100.0

# ---------------------------------------------------------------- Not: eingekeilt

func _eng() -> void:
	var n := 0.0
	var druck := Vector2.ZERO
	for e in enemies:
		var d := kp - e.pos
		if e.air <= 0.0 and e.an == null and not e.gone and d.length_squared() < 20.0:
			n += 1.0 if e.kind != KOLOSS else 3.0
			druck += d.normalized()
	enge = lerpf(enge, clampf((n - ENG_AB) / (ENG_VOLL - ENG_AB), 0.0, 1.0), 0.06)
	kp += druck.limit_length(4.0) * 0.12 * TICK # sie schieben ihn herum
	if kipp and art(wave) != MAUER:
		return
	for list: Array[Unit] in [troops, minions]: # und drängen deine Leute an ihn heran
		for u in list:
			if u.dead > 0.0 or u.air > 0.0 or u.gone or FLYING[u.kind] or u.kind == MOPS and u.hold > 0.0:
				continue
			var weg := Vector2.ZERO
			for e in enemies:
				var d := u.pos - e.pos
				if e.air <= 0.0 and d.length_squared() < 2.9:
					weg += d.normalized()
			if weg.length_squared() > 0.5:
				u.pos += weg.limit_length(4.0) * (0.25 if u.kind == GOLEM else 0.55) * TICK
				_around(u, KETTLE_R + 0.4)

func _walk() -> void:
	super()
	kp = kp_prev.lerp(kp, 1.0 - enge)

## Kein Patt: Wer die Mauer immer wieder nur aushält, geht irgendwann unter.
func zorn() -> float:
	return 1.0 + maxf(0.0, uhr - GEDULD) / ZORN if lage == STURMLAUF and art(wave) in [NORMAL, MAUER] else 1.0

func _enemy_dmg(e: Unit) -> float:
	return super(e) * zorn()

func _hurt_kettle(k: int, dmg: float) -> void:
	dmg *= HAUT / minf(1.0, SCHON + (1.0 - SCHON) * time / GRACE) # keine Schonfrist
	var l := hp / max_hp
	if nachhall > 2.4:
		return
	if is_boss(k): # ein Boss tut weh, aber nie mit einem einzigen Schlag das Ende
		super(k, minf(dmg * 0.8, max_hp * BOSS_SCHLAG))
		return
	if kipp:
		dmg *= 0.6 * haerte * (clampf((l - 0.02) / 0.2, 0.0, 1.0) if not nackt and art(wave) in [NORMAL, ZWISCHENBOSS] and zorn() <= 1.0 else 1.0) * (1.0 if notkarten >= 4 or art(wave) != MAUER else clampf((l - 0.05) / 0.2, 0.0, 1.0))
	elif wave < mauern()[0] and (wave < 3 or zwischen.is_empty()): # die ersten Stürme tun weh, beenden aber keinen Versuch
		dmg *= 0.6 * clampf((l - 0.25) / 0.4, 0.0, 1.0)
	elif nackt or wave < 7: # solange noch eine Karte aus der Not kommen kann, geht es knapp aus
		dmg *= 1.9 * (clampf((l - 0.1) / 0.25, 0.0, 1.0) if notkarten < (4 if nackt else 3) and zorn() <= 1.0 else 1.0)
	else: # danach entscheidet es sich an den Mauern und Bossen, dazwischen geht es knapp aus
		dmg *= 1.9 * (clampf((l - 0.02) / 0.2, 0.0, 1.0) if art(wave) in [NORMAL, ZWISCHENBOSS] and zorn() <= 1.0 else 1.0)
	var vorher := hp
	super(k, dmg)
	if not nackt:
		hp -= maxf(0.0, vorher - hp) * (Zutaten.AKT_WEH[clampi(wave / 7, 0, 2)] - 1.0)

# ---------------------------------------------------------------- Wucht: wer getroffen wird, fliegt

## Wirft einen Gegner im Bogen. tot: Er steht nicht mehr auf. glied: der wievielte in der Kette.
func werfen(e: Unit, dir: Vector2, weit: float, tot: bool, glied: int, von := MOPS) -> void:
	if riese(e):
		return
	if e.gone or e.air > 0.0 or e.an != null or e.emerge > 0.0 and e.anlauf <= 0.0:
		return
	if e.kind == KOLOSS:
		weit *= 0.6
	e.tot = tot
	e.von = von
	e.bombe = 0
	e.bes = 0.0
	e.fackel = 0.0
	e.glied = glied
	e.umgerissen = 0
	e.anlauf = 0.0
	e.shove_t = 0.0
	e.hoehe = clampf(weit * (0.5 if tot else 0.33), 0.7, 6.0)
	geworfen += 1
	kette_best = maxi(kette_best, glied)
	_fling(e, e.pos, e.pos + dir.normalized() * weit, clampf(weit / 6.5, 0.55, 1.5))
	if e.slot < mini(spots.size(), enemies.size()) and enemies[e.slot] == e:
		spots[e.slot] = Vector2.INF
	if record_events:
		events.append({"e": "wurf", "id": e.id, "pos": e.pos, "glied": glied, "tot": tot, "von": von})

## Zu groß, um geworfen, gepackt oder besessen zu werden: Boss, Nest, Zwischenboss
func riese(e: Unit) -> bool:
	return is_boss(e.kind) or e.kind == NEST or e.zb > 0

## Alle, gegen die ein Fliegender kracht, ohne sie umzuwerfen
func brocken() -> Array[Unit]:
	return zwischen + ([boss] if boss != null else []) as Array[Unit]

## Steht er da und kann getroffen werden?
func frei(e: Unit) -> bool:
	return not e.gone and e.air <= 0.0 and e.an == null and (e.emerge <= 0.0 or e.anlauf > 0.0)

## Hier knallt oder blitzt es gerade. Im Krimi macht das Licht, siehe finster.gd.
func aufleuchten(_p: Vector2, _r: float, _t: float) -> void:
	pass

func neue_id() -> int:
	next_id += 1
	return next_id - 1

## Ein Treffer der ausgerasteten Truppe k: Je mehr Wucht gegen die Härte des Sturms, desto eher ist Schluss. true: Er steht nicht mehr auf.
func umhauen(e: Unit, k: int, dir: Vector2, weit: float, glied: int, voll := 1.0) -> bool:
	if e.gone or e.air > 0.0:
		return false
	var teil := voll * wucht(k) / haerte
	if e.dampf > time and Karten.knallt(k):
		teil *= Zutaten.DAMPF_WUCHT
	if e.faden > time and not am_faden:
		Zutaten.ziehen(self, e, k, weit, glied, voll)
	if riese(e):
		_boss_treffer(e, k, teil)
		return false
	if e.kind == KOLOSS:
		teil *= 0.7
	var fest := teil < STANDFEST # wer hinterherhinkt, wirft sie nicht einmal mehr um
	if teil < 1.0:
		teil *= teil
	var tot := teil >= 1.0 or e.hp <= e.max_hp * teil
	if not tot:
		e.von = k
		_schaden(e, e.max_hp * teil)
		if e.gone:
			return true
		if fest:
			return false
	werfen(e, dir, weit * (1.0 if tot else 0.6), tot, glied, k)
	return tot

## Bosse fliegen nicht, aber jeder, der gegen sie kracht, tut ihnen weh.
func _boss_treffer(e: Unit, k: int, teil: float) -> void:
	_hurt(e, Rausch.EINZEL[k] * minf(e.max_hp * (0.04 if e.zb > 0 else 0.02), 160.0 * teil * haerte), k + 1)

func kleben(e: Unit, u: Unit, platz: int) -> void:
	e.an = u
	e.tot = true
	e.anlauf = 0.0
	e.shove_t = 0.0
	e.platz = platz
	if record_events:
		events.append({"e": "klebt", "id": e.id, "pos": e.pos})

## Ein Besiegter steht als Kämpfer für dich auf. Mehr als im normalen Run, die Armee soll man sehen.
func armee(p: Vector2, look: int) -> void:
	var n := 0
	for u in minions:
		n += 1 if u.kind == DIENER else 0
	if n >= 16 + int(3.0 * maxf(ausbau[SKELETT], ausbau[GEIST])):
		return
	raised_max = maxi(raised_max, n + 1)
	var u := _new_minion(DIENER, SRC_SKELETT if count[SKELETT] > 0 and raging(SKELETT) else SRC_GEIST)
	u.max_hp *= wave + 1.0
	u.hp = u.max_hp
	u.look = mini(look, KOLOSS)
	u.pos = p
	u.prev = p
	u.goal = p
	u.ttl = 18.0 if relic(R_ZOMBIE) else 12.0
	u.emerge = 0.6
	if record_events:
		events.append({"e": "raise", "pos": p})

func erledigt(e: Unit, k: int) -> void:
	e.von = k
	_aus(e, "fladen")

func _enemy(e: Unit) -> void:
	if e.an != null:
		if e.an.gone or e.an.dead > 0.0:
			e.an = null
			e.tot = false
		else:
			e.pos = e.an.pos
		return
	if e.air > 0.0 and e.zb == 0:
		_fliegt(e)
		return
	if e.zb > 0:
		if e.air > 0.0: # ein Stück Pudding im Flug
			_glide(e)
		else:
			Zwischenboss.takt(self, e)
		return
	if e.bes > 0.0:
		Rausch.besessen(self, e)
		return
	if e.fackel > 0.0:
		Rausch.brennt(self, e)
		return
	if kipp and _rennt_weg(e):
		return
	if wave >= 7 and _draengelt(e):
		e.stun = 0.0
		e.shove_t = 0.0
	super(e)

func _troop(u: Unit) -> void:
	gerade = u
	if u.kind < KINDS and raging(u.kind):
		u.skill = -99.0
		u.r_cd -= TICK * RANG_TEMPO * rang[u.kind]
	if not (u.kind < KINDS and u.dead <= 0.0 and u.air <= 0.0 and raging(u.kind) and u.kind != MOPS and Rausch.takt(self, u) or u.kind >= KNOCHEN and u.kind < DIENER and u.dead <= 0.0 and u.air <= 0.0 and Zutaten.mischung(self, u)):
		super(u)
	gerade = null
	if u.dead > 0.0:
		u.r_t = 0.0

func _burst(u: Unit) -> void:
	super(u)
	if raging(SCHLEIM) and u.kind == SCHLEIM:
		u.dead *= 0.6
		if varianten[SCHLEIM] > 0:
			Variante.burst(self, u)
		else:
			knaller.append([u.pos, 0])

func _on_death(e: Unit, src: int) -> void:
	if e.zb > 0:
		Zwischenboss.faellt(self, e)
		return
	super(e, src)
	Variante.gefallen(self, e)
	if (varianten[PILZ] == 0 or count[PILZ] == 0) and e.poison_t > 0.0 and raging(PILZ) and dabei(PILZ) and rng.randf() < 0.3:
		Rausch.ableger(self, e.pos, e.pos)

## Nichts wie weg von der großen Kugel
func _rennt_weg(e: Unit) -> bool:
	if e.kind != SCHLAEGER or e.emerge > 0.0 or e.anlauf > 0.0 or e.stun > 0.0 or e.shove_t > 0.0:
		return false
	for u in troops:
		if not rast(u) or u.kind == KRAKE:
			continue
		var weg := e.pos - u.pos
		var r := FURCHT + (kugel_r(0) if u.kind == MOPS else mass(u.kind) - 1.0)
		if weg.length_squared() < r * r and u.vel.dot(weg) >= 0.0:
			e.pos += (weg.normalized() + Vector2.from_angle(e.id * 2.4 + time * 6.0) * 0.5) * 3.6 * TICK
			_around(e, KETTLE_R + 0.6)
			e.target = null
			return true
	return false

func _fliegt(e: Unit) -> void:
	_glide(e)
	_around(e, KETTLE_R + 0.6)
	var k := 1.0 - e.air / e.air_t
	var tief := e.hoehe * sin(clampf(k, 0.0, 1.0) * PI) < 1.9
	if k > 0.5 and tief and level[e.von] >= 2 and _zurueckschlagen(e):
		return
	var wild := raging(e.von)
	var satt := (4 if e.kind == KOLOSS else 2) if wild else 1
	for g in brocken():
		if tief and g.air <= 0.0 and g.pos.distance_squared_to(e.pos) < 4.0 and e.umgerissen < 9:
			e.umgerissen = 9
			_boss_treffer(g, e.von, 1.0 if wild else 0.4)
			if record_events:
				events.append({"e": "kracht", "pos": e.pos, "glied": e.glied + 1, "a": e.id, "b": g.id})
			break
	if tief and e.umgerissen < satt and k > 0.08:
		var r := 1.1 + (0.5 if e.kind == KOLOSS else 0.0)
		for o in enemies:
			if o != e and o.zb == 0 and not o.gone and o.air <= 0.0 and o.an == null and o.emerge <= 0.0 and o.pos.distance_squared_to(e.pos) < r * r:
				_kracht(e, o)
				if e.umgerissen >= satt:
					break
	if e.air > 0.0:
		return
	if e.bombe > 0 and knaller.size() < 12:
		knaller.append([e.pos, e.bombe])
	if wild:
		_anstossen(e)
	if e.tot:
		_aus(e, "fladen")
	else: # rappelt sich gleich wieder auf
		e.stun = 1.1
		_schaden(e, e.max_hp * 0.12)

func _anstossen(e: Unit) -> void:
	for k in KINDS:
		if k == e.von or not dabei(k) or not raging(k) or funke_ab.get(k, 0.0) >= time:
			continue
		var duo := Zutaten.partner(self, e.von, k)
		if rng.randf() < Rausch.FUNKE * (Zutaten.DUO_FUNKE if duo >= 0 else 1.0):
			funke_ab[k] = time + 0.35
			if duo >= 0:
				_gut(duo, e, e.max_hp, 1.0)
			funken += 1
			Rausch.funke(self, k, e.pos, e.glied + 1)
			return

## Fliegt einer tief an deinen Leuten vorbei, geht er zurück in die Horde, und die Kette fängt von vorn an.
func _zurueckschlagen(e: Unit) -> bool:
	for u in troops:
		if u.kind != SKELETT and u.kind != GOLEM or u.dead > 0.0 or u.air > 0.0 or schlag_ab.get(u.id, 0.0) > time:
			continue
		if u.pos.distance_squared_to(e.pos) > SCHLAG_WEIT * SCHLAG_WEIT:
			continue
		var t := _densest(u.pos, 14.0)
		if t == null:
			return false
		schlag_ab[u.id] = time + SCHLAG_PAUSE / _haste()
		zurueck += 1
		_swinging(u)
		var glied := e.glied + 1
		e.air = 0.0
		var hin := t.pos - u.pos
		werfen(e, hin, clampf(hin.length() + 1.5, 3.0, 13.0 if kipp else 6.0), e.tot or kipp, glied, e.von)
		if record_events:
			events.append({"e": "zurueck", "id": u.id, "opfer": e.id, "pos": e.pos})
		return true
	return false

## Zwei krachen ineinander: Der eine fällt, der andere fliegt weiter.
func _kracht(e: Unit, o: Unit) -> void:
	e.umgerissen += 1
	Regie.domino(self, e)
	var wild := raging(e.von)
	var flug := e.goal - e.from
	var dir := flug.normalized().lerp((o.pos - e.pos).normalized(), 0.45)
	var weit := flug.length() * (0.86 if wild else 0.7)
	if record_events:
		events.append({"e": "kracht", "pos": (e.pos + o.pos) * 0.5, "glied": e.glied + 1, "a": e.id, "b": o.id})
	if wild:
		if weit > 2.4:
			umhauen(o, e.von, dir.rotated(rng.randf_range(-0.35, 0.35)), weit, e.glied + 1)
		else:
			umhauen(o, e.von, dir, 1.4, e.glied + 1)
	else:
		var hieb := _troop_dmg(e.von) * 0.7
		if e.glied + 1 < level[e.von]:
			werfen(o, dir, weit, hieb >= o.hp, e.glied + 1, e.von)
			if not o.tot:
				_schaden(o, hieb)
		else:
			o.stun = 0.8
			o.von = e.von
			_shove(o, dir, 1.0)
			_schaden(o, hieb)
	# der Fliegende plumpst herunter
	if e.umgerissen >= (2 if wild else 1) and e.kind != KOLOSS:
		_fling(e, e.pos, e.pos + dir * 0.9, 0.4)
		e.hoehe = 0.6

func _schaden(e: Unit, dmg: float) -> void:
	if e.zb > 0:
		_hurt(e, dmg, e.von + 1)
		return
	super._hurt(e, dmg, e.von + 1)

## Das Ende eines Gegners, art sagt dem Bild, wie es aussieht.
func _aus(e: Unit, art_: String) -> void:
	if e.gone:
		return
	if record_events:
		events.append({"e": "ende", "id": e.id, "art": art_})
	e.air = 0.0
	super._hurt(e, e.max_hp * 100.0, e.von + 1)

func _hurt(e: Unit, dmg: float, src: int) -> void:
	if e.gone or e.air > 0.0 or e.an != null:
		return
	if e.zb > 0:
		dmg = Zwischenboss.treffer(self, e, dmg, src)
		if dmg <= 0.0:
			return
	if riese(e) or in_dot or src < 1 or src > KINDS:
		super(e, dmg, src)
		return
	var k := src - 1
	if src == SRC_MOPS and roller != null and level[MOPS] >= 2:
		var tot := dmg >= e.hp
		if not tot:
			super(e, dmg, src)
			if e.gone:
				return
		var quer := 0.55 if roller.vel.cross(e.pos - roller.pos) > 0.0 else -0.55
		werfen(e, roller.vel.rotated(quer), WURF[level[MOPS]], tot, 0)
		return
	if src == SRC_GOLEM: # seine Faust macht platt oder schleudert weg
		var weg := e.pos - (gerade.pos if gerade != null else kp)
		if dmg >= e.hp and level[GOLEM] < 3:
			e.von = GOLEM
			_aus(e, "fladen")
			return
		if dmg < e.hp:
			super(e, dmg, src)
		if not e.gone:
			werfen(e, weg, 3.2 if level[GOLEM] < MAX_LEVEL else 6.0, dmg >= e.hp, 0, GOLEM)
		return
	if level[k] >= 2 and dmg >= e.hp: # wer fällt, fliegt und reißt andere um
		werfen(e, e.pos - (gerade.pos if gerade != null else kp), WURF[level[k]] * 0.62 * rng.randf_range(0.8, 1.2), true, 0, k)
		return
	super(e, dmg, src)

func _spots() -> void:
	super()
	for i in enemies.size():
		if enemies[i].air > 0.0 or enemies[i].an != null or enemies[i].bes > 0.0:
			spots[i] = Vector2.INF
			crowd[i] = Vector2.INF

func _separate(list: Array[Unit]) -> void:
	super(list.filter(func(u: Unit) -> bool: return u.an == null))

# ---------------------------------------------------------------- Kipppunkt

const LADE_NAH := 8.0 # wer so nah am Kessel ist, zählt als Gedränge
const LADE_AB := Vector2(10.0, 26.0) # so viele müssen es mindestens sein, und mehr braucht es nie
const LADE_KURZ := 2.4
const LADE_LANG := 14.0 # länger hält sie den Schlag nicht zurück (Spielsekunden)

func _kippen(k: int) -> void:
	probe = -1 if probe == k else probe
	brueche.append([wave + 1, snappedf(time, 1.0), k])
	kipp = true
	drive = _drive()
	ANLAUF = 6.5
	Regie.nachruecken(self, k)
	_notiz("KIPPT " + T_NAMES[k], int(hp / max_hp * 100.0))
	if record_events:
		events.append({"e": "kippt", "kind": k, "rang": 0})
	probe_los(k)
	_spannen(k)

## Wer lange genug an ihr weiterbaut, erlebt den Dammbruch noch einmal: eine Figur mehr, stärker, öfter, größer.
func _aufdrehen(k: int) -> void:
	rang[k] += 1
	count[k] += 1
	_add_troop(k)
	_notiz("DREHT AUF " + T_NAMES[k], rang[k])
	if record_events:
		events.append({"e": "aufdrehen", "kind": k, "rang": rang[k]})
	probe_los(k)
	_spannen(k)

## Der Kampf hält nie an. Die Truppe spannt sich nur an und schlägt zu, wenn es sich lohnt: sobald die Horde dicht um den Kessel steht.
func _spannen(k: int) -> void:
	if ladung.is_empty():
		lade_t = 0.0
		spannung = 0.0
	if not k in ladung:
		ladung.append(k)

func _gespannt() -> void:
	lade_t += TICK
	for u in troops:
		if u.kind in ladung:
			u.cd = maxf(u.cd, 0.3)
			u.r_cd = maxf(u.r_cd, 0.3)
	var nah := 0
	var alle := 0
	for e in enemies:
		if e.gone or e.tot or riese(e):
			continue
		alle += 1
		nah += 1 if e.pos.distance_squared_to(kp) < LADE_NAH * LADE_NAH else 0
	var genug := clampf(alle * 0.45, LADE_AB.x, LADE_AB.y) * remap(clampf(lade_t, LADE_KURZ, LADE_LANG), LADE_KURZ, LADE_LANG, 1.0, 0.3) # je länger sie wartet, desto weniger reicht
	spannung = lerpf(spannung, clampf(nah / genug, 0.0, 1.0), 0.15)
	if lade_t < LADE_KURZ: # man soll das Ausholen sehen
		return
	if nah >= genug or lade_t > LADE_LANG or hp < max_hp * 0.35 and nah > 3:
		_zuenden()

func _zuenden() -> void:
	herde.clear()
	for u in troops:
		if u.kind in ladung and u.dead <= 0.0:
			herde.append(u.pos)
			u.cd = 0.0
			u.r_cd = 0.0
	if herde.is_empty():
		herde.append(kp)
	ringer = ladung[-1]
	_notiz("KNALL", int(lade_t * 10.0))
	if record_events:
		events.append({"e": "dammbruch", "arten": ladung.duplicate()})
	ladung.clear()
	knall_vor = geworfen
	ring = 0.8
	nachhall = 3.2

## Ab jetzt schlägt sie auf ihre wilde Art zu
func probe_los(k: int) -> void:
	for u in troops:
		if u.kind == k:
			_arrive(u)
			u.cd = 0.5 + 0.5 * u.slot
			u.r_cd = 1.6 + 0.4 * u.slot
			u.hold = 0.0

func karte_wartet() -> bool:
	return nachhall > 0.0

## Vom Kessel aus fegt es alle weg, die ihn bedrängen. Wer nah ist, reißt die dahinter mit.
func _welle() -> void:
	nachhall -= TICK
	if not ladung.is_empty():
		_gespannt()
	ring_ruhe -= TICK
	if ring < 0.0:
		if enge > 0.7 and ring_ruhe <= 0.0 and art(wave) != MAUER and ladung.is_empty(): # wer ihn jetzt noch einkeilt, fliegt
			ring = KETTLE_R
			herde.clear()
			ring_ruhe = 9.0
			_notiz("noch einmal", enemies.size())
			if record_events:
				events.append({"e": "druck", "pos": kp})
		return
	ring += (18.0 if not herde.is_empty() else 15.0) * TICK
	var knall := not herde.is_empty()
	for e in enemies:
		var von := kp
		var d := e.pos.distance_to(kp)
		for p in herde:
			if e.pos.distance_to(p) < d:
				von = p
				d = e.pos.distance_to(p)
		if d < ring and frei(e) and not riese(e):
			werfen(e, (e.pos - von).rotated(rng.randf_range(-0.25, 0.25)), rng.randf_range(9.0, 15.0) if knall else rng.randf_range(6.5, 10.0), d < 6.5, 0, ringer)
	if ring > (13.5 if knall else 11.0):
		if knall:
			_notiz("GEFLOGEN", geworfen - knall_vor)
		ring = -1.0

func _roller(u: Unit) -> void:
	roller = u
	if raging(MOPS):
		if varianten[MOPS] > 0:
			Variante.roller(self, u)
		else:
			_kugel(u)
	else:
		super(u)
	roller = null

func geklebt(u: Unit) -> Array[Unit]:
	return enemies.filter(func(e: Unit) -> bool: return e.an == u and not e.gone)

func kugel_r(n: int) -> float:
	return (1.7 + 0.07 * n) * (1.0 + 0.13 * ausbau[MOPS])

## Nach dem Kipppunkt: Er rollt durch die ganze Horde, wer kleben bleibt, macht die Kugel größer, die anderen fliegen. Am Ende platzt sie auseinander.
func _kugel(u: Unit) -> void:
	if u.hold <= 0.0:
		if u.cd > 0.0:
			return
		var t := _densest(kp, 17.0)
		if t == null:
			_go(u, _post(u), 4.0)
			return
		u.hold = KUGEL_ZEIT
		u.vel = (t.pos - u.pos).normalized() * KUGEL_TEMPO
		u.done = {}
		u.burn_t = 0.0
		_swinging(u)
		if record_events:
			events.append({"e": "roll", "id": u.id, "pos": u.pos})
		return
	u.hold -= TICK
	if (tick + u.id) % 4 == 0 or u.target == null or u.target.gone or u.target.air > 0.0 or u.target.an != null:
		u.target = _dichteste(u)
	if u.target != null:
		var a := rotate_toward(u.vel.angle(), (u.target.pos - u.pos).angle(), 3.2 * TICK)
		u.vel = Vector2.from_angle(a) * KUGEL_TEMPO
	u.pos += u.vel * TICK
	_around(u, KETTLE_R + 1.4)
	var dran := geklebt(u)
	var r := kugel_r(dran.size())
	var gezaehlt: Dictionary = u.done
	for e in enemies:
		if e.gone or e.air > 0.0 or e.an != null or e.emerge > 0.0:
			continue
		var reich := r + E_SIZE[e.kind] * 0.7
		if e.pos.distance_squared_to(u.pos) > reich * reich:
			continue
		gezaehlt[e.id] = true
		if e.kind != KOLOSS and not riese(e) and wucht(MOPS) >= haerte * 0.8 and dran.size() < KUGEL_VOLL + KUGEL_MEHR * int(ausbau[MOPS]) and gezaehlt.size() % 4 != 0:
			e.an = u
			e.tot = true
			e.anlauf = 0.0
			e.shove_t = 0.0
			e.platz = dran.size()
			dran.append(e)
			if record_events:
				events.append({"e": "klebt", "id": e.id, "pos": e.pos})
		else:
			var quer := 0.8 if u.vel.cross(e.pos - u.pos) > 0.0 else -0.8
			umhauen(e, MOPS, u.vel.rotated(quer * rng.randf_range(0.5, 1.2)), rng.randf_range(0.8, 1.2) * WURF[4], 0)
	roll_best = maxi(roll_best, gezaehlt.size())
	for e in dran:
		e.pos = u.pos
	if u.hold > 0.0:
		return
	u.hold = 0.0
	u.cd = 1.1 / _haste()
	kugeln.append(dran.size())
	if record_events:
		events.append({"e": "birst", "pos": u.pos, "n": dran.size(), "kind": MOPS})
	for i in dran.size():
		var e := dran[i]
		e.an = null
		umhauen(e, MOPS, Vector2.from_angle(i * TAU / dran.size() + rng.randf() * 0.4), rng.randf_range(5.5, 9.0), 0, 1.6)

## Wohin es sich zu rollen lohnt: nah und voll, lieber nach vorn als zurück
func _dichteste(u: Unit) -> Unit:
	var best: Unit = null
	var bs := 0.0
	for i in spots.size():
		if spots[i] == Vector2.INF or i % 2 != tick % 2:
			continue
		var d := spots[i].distance_to(u.pos)
		var dk := spots[i].distance_to(kp)
		if d > 24.0 or dk > 17.0: # im Bild bleiben
			continue
		var s := (_crowd(spots[i], 3.0) + 1.0) / (4.0 + d) * (1.4 if u.vel.dot(spots[i] - u.pos) > 0.0 else 0.8) / (1.0 + dk * dk * 0.008)
		if s > bs:
			bs = s
			best = enemies[i]
	return best

## Warum es an der Mauer nicht weiterging
func defeat_reason() -> Dictionary:
	var r := super()
	r.frage = -1
	r.helfer = []
	if not kipp:
		r.tip = "Lauter Einzelkämpfer. Bring eine Truppe bis zum Ausrasten, dann bricht die Mauer."
	else:
		r.tip = "Die Horde wurde härter, deine Bande nicht. Karten, die zu ausgerasteten Truppen passen, machen sie immer wilder."
	return r
