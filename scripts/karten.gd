class_name Karten
extends RefCounted
## Gewürze ("g"), Tauschgeschäfte ("p") und Meisterkarten ("m"): Texte, Zahlen und zu wem sie passen.
## Was sie im Kampf tun, steht in sim.gd, zu finden über gewuerz(), handel() und meister.

enum { CHILI, PFEFFER, BRAUSE, BACKPULVER, KNOCHENMEHL, MUSKAT, STAERKE, HONIG, PANIERMEHL, MEERRETTICH, ESPRESSO, KANDIS }
## Name, Wirkung. Nummer / 2 ist der Geschmack.
const GEWUERZE: Array = [
	["Chili", "Scharfe Truppen treffen Brennende doppelt so hart"],
	["Pfeffer", "Feuer brennt dreimal so stark"],
	["Brausepulver", "Jeder Knall reicht ein Drittel weiter"],
	["Backpulver", "Knallige Truppen platzen, wenn sie fallen"],
	["Knochenmehl", "Wen spukige Truppen erledigen, der steht oft für dich auf"],
	["Muskat", "Auferstandene schlagen dreimal so hart zu"],
	["Speisestärke", "Wer gebremst oder vergiftet ist, steckt 50 % mehr ein"],
	["Honig", "Wer gebremst ist, schlägt nur halb so hart zu"],
	["Paniermehl", "Herzhafte Truppen stecken nur die Hälfte ein"],
	["Meerrettich", "Wer herzhafte Truppen schlägt, tut sich selbst weh"],
	["Espresso", "Spritzige Truppen handeln 60 % schneller"],
	["Kandis", "Spritzige Truppen treffen Unverletzte vierfach"]]

enum { LIMIT, KOST, GEPAECK, PERSONAL, KUECHE, PUMP, BESETZUNG, LOCKSTOFF }
## Name, was man bekommt, was es kostet
const HANDEL: Array = [
	["Dünner Boden", "Alle: +40 % Schaden", "Der Kessel hält 30 % weniger aus"],
	["Schwere Kost", "Alle: doppelt so viel Leben", "Alle: 20 % langsamer"],
	["Leichtgepäck", "Gefallene kommen dreimal so schnell zurück", "Alle: halb so viel Leben"],
	["Personal entlassen", "Alle: +30 % Schaden und Leben", "Keine Winzlinge mehr aus dem Kessel"],
	["Großküche", "Doppelt so viele Winzlinge", "Alle: 20 % weniger Schaden"],
	["Anschreiben lassen", "Nimm sofort noch zwei Karten", "20 % weniger XP bis zum Ende"],
	["Kleine Besetzung", "Alle: +30 % Schaden und Leben", "Ein Platz weniger für neue Arten"],
	["Duftnote", "15 % mehr XP bis zum Ende", "Ein Viertel mehr Gegner"]]

enum { HAUPTROLLE, BUFFET, GEISTERSTUNDE, PULVERFASS, GAREN, DICKSCHAEDEL, FASTENKUR, VERSTAERKER }
const MEISTER: Array = [
	["Hauptrolle", "%s: doppelter Schaden", "Alle anderen: halber Schaden"],
	["Großes Buffet", "Ein Platz mehr, und jede Art macht alle 6 % stärker", "Höchstens zwei Karten je Art"],
	["Geisterstunde", "Jeder zweite Besiegte steht für dich auf", "Keine Winzlinge mehr aus dem Kessel"],
	["Pulverfass", "Jeder Knall: +130 % Schaden", "Alles andere: 30 % weniger"],
	["Langsam garen", "Feuer und Gift wirken vierfach", "Alles andere: 35 % weniger"],
	["Dickschädel", "Zähigkeit zählt auch als Kraft", "Tempo-Karten gibt es nicht mehr"],
	["Fastenkur", "Jedes Auslassen macht alle Truppen 5 % stärker", "Eine Karte weniger zur Wahl"],
	["Geschmacksverstärker", "Ab zwei Arten zählt jeder Geschmack eine mehr", "Alle: 20 % weniger Schaden"]]

# --- Stellschrauben ---
static var G_AB := 2 # ab diesem Level im Angebot
static var P_AB := 4
static var M_AB := 8
static var G_GEWICHT := 3.0 # so viel zählen alle Gewürze zusammen, eine Truppenkarte zählt 1
static var P_GEWICHT := 1.6
static var M_GEWICHT := 0.4 # dazu liegt nach dem ersten Boss sicher eine dabei
static var S_GEWICHT := 0.7 # Zahlenkarten passen immer, dafür sind sie seltener
static var CHILI_MEHR := 2.0 # gegen Brennende
static var HONIG_SCHLAG := 0.5 # so hart schlagen Gebremste noch
static var KANDIS_MAL := 4.0 # gegen Unverletzte
static var AUFSTEHEN := 0.6
static var STAERKE_MEHR := 1.5
static var DORNEN := 1.6
static var PFEFFER_MAL := 3.0
static var MUSKAT_MAL := 3.0
static var PLATZEN := 3.0 # Backpulver, in Hieben der Truppe
static var KNALL_MEHR := 2.3 # Pulverfass
static var GAREN_MAL := 4.0
static var STUNDE := 0.5 # so oft steht in der Geisterstunde einer auf
static var ESPRESSO_MEHR := 0.6

## Hat diese Art den Geschmack? Mischungen schmecken nach beiden Zutaten.
static func schmeckt(k: int, g: int) -> bool:
	if k < Sim.KINDS:
		return g in Geschmack.VON[k]
	if k < Sim.KNOCHEN + Sim.MIX.size():
		return Sim.MIX[k - Sim.KNOCHEN].any(func(t: int) -> bool: return g in Geschmack.VON[t])
	return false


static func alle() -> Array[String]:
	var out: Array[String] = []
	for i in GEWUERZE.size():
		out.append("g%d" % i)
	for i in HANDEL.size():
		out.append("p%d" % i)
	for i in MEISTER.size():
		out.append("m%d" % i)
	return out

static func eigen(id: String) -> bool:
	return id[0] in ["g", "p", "m"]

## Name, Gutes, Haken (bei Gewürzen leer)
static func texte(s: Sim, id: String) -> Array[String]:
	var ts := TranslationServer
	var i := Sim.num(id)
	var t: Array = {"g": GEWUERZE, "p": HANDEL, "m": MEISTER}[id[0]][i]
	var gut: String = ts.translate(t[1])
	if id == "m%d" % HAUPTROLLE:
		gut = gut % ts.translate(Sim.T_NAMES[s.star if s.star >= 0 else s.beste_art()])
	return [t[0], gut, ts.translate(t[2]) if t.size() > 2 else ""]

# ---------------------------------------------------------------- Zu wem passt das?

## Arten im Topf, denen diese Karte wirklich etwas bringt. Für die Bilder auf der Karte und für die Automaten.
static func wer(s: Sim, id: String) -> Array[int]:
	var out: Array[int] = []
	for k in Sim.ALL_KINDS:
		if s.count[k] > 0 and _hilft(s, id, k):
			out.append(k)
	return out

static func brennt(s: Sim, k: int) -> bool:
	return k in [Sim.FEUER, Sim.VULKAN, Sim.DRACHE, Sim.PHOENIX] or s.combo(Geschmack.SCHARF) > 0 and schmeckt(k, Geschmack.SCHARF)

static func knallt(k: int) -> bool:
	return k in [Sim.SCHLEIM, Sim.HUHN, Sim.VULKAN, Sim.SPOREN, Sim.PHOENIX, Sim.SCHIFF]

static func weckt(s: Sim, k: int) -> bool:
	return k in [Sim.GEIST, Sim.RITTER, Sim.POLTER, Sim.SCHIFF] or s.gewuerz(KNOCHENMEHL) and schmeckt(k, Geschmack.SPUKIG)

static func bremst(s: Sim, k: int) -> bool:
	return k in [Sim.IRRLICHT, Sim.GEIST, Sim.PILZ, Sim.RITTER, Sim.SPOREN, Sim.STRUDEL] or s.combo(Geschmack.SCHLEIMIG) > 0 and schmeckt(k, Geschmack.SCHLEIMIG)

static func _hilft(s: Sim, id: String, k: int) -> bool:
	var i := Sim.num(id)
	if id[0] == "g":
		match i:
			PFEFFER:
				return brennt(s, k)
			BRAUSE:
				return knallt(k)
			MUSKAT:
				return weckt(s, k)
			STAERKE, HONIG:
				return bremst(s, k)
			BACKPULVER, PANIERMEHL, MEERRETTICH: # wer fliegt, wird nicht getroffen
				return schmeckt(k, i / 2) and not Sim.FLYING[k]
		return schmeckt(k, i / 2)
	if id[0] == "p":
		return i in [KOST, GEPAECK] and not Sim.FLYING[k]
	match i:
		HAUPTROLLE:
			return k == s.beste_art()
		GEISTERSTUNDE:
			return schmeckt(k, Geschmack.SPUKIG)
		PULVERFASS:
			return knallt(k)
		GAREN:
			return brennt(s, k) or k in [Sim.PILZ, Sim.SPOREN, Sim.STRUDEL]
	return false

## Anteil der Truppe, dem die Karte hilft, 0 bis 1
static func anteil(s: Sim, id: String) -> float:
	var gut := 0.0
	var ganz := 0.0
	for k in Sim.ALL_KINDS:
		if s.count[k] > 0:
			var w := float(s.count[k] * s.level[k]) * (3.0 if k >= Sim.KINDS else 1.0)
			ganz += w
			gut += w if _hilft(s, id, k) else 0.0
	return gut / maxf(1.0, ganz)

## Wie gut passt die Karte gerade, 0 (schadet eher) bis 1 (genau richtig)? Faustregeln für die Automaten.
static func passt(s: Sim, id: String) -> float:
	var a := anteil(s, id)
	if id[0] == "g":
		if Sim.num(id) == CHILI and not range(Sim.ALL_KINDS).any(func(k: int) -> bool: return s.count[k] > 0 and brennt(s, k)):
			return 0.0 # nichts brennt
		return minf(1.0, a * 1.4)
	if id[0] == "p":
		match Sim.num(id):
			LIMIT:
				return 0.7 if s.hp > s.max_hp * 0.85 else 0.2
			KOST:
				return a * 0.8
			GEPAECK:
				return 0.8 if knallt(s.beste_art()) else 0.2
			PERSONAL:
				return 0.3 if s.player_level < 8 else 0.8
			KUECHE:
				return 0.6 if s.player_level < 6 else 0.1
			PUMP:
				return 0.7 if s.player_level > 14 else 0.4
			BESETZUNG:
				return 0.2 if s.kinds() < 3 else 0.9
			LOCKSTOFF:
				return 0.5 if s.hp > s.max_hp * 0.9 else 0.1
	match Sim.num(id):
		HAUPTROLLE:
			return a if a > 0.4 else 0.0
		BUFFET:
			return 0.2 * s.kinds()
		GEISTERSTUNDE:
			return a
		DICKSCHAEDEL:
			return 0.2 * s.stat[Sim.ZAEH]
		FASTENKUR:
			return 0.15 * s.kept
		VERSTAERKER:
			return 0.3 * range(Geschmack.ANZAHL).filter(func(g: int) -> bool: return s.aroma[g] in [2, 3]).size()
	return minf(1.0, a * 1.3)
