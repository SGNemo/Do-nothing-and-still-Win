class_name Sim
extends RefCounted
## Komplette Spiellogik, ohne Grafik und ohne Engine-Physik.
## Fester Takt (TICK), eigener Zufall mit Seed: gleicher Seed + gleiche Käufe = gleiches Ergebnis.
## Die Darstellung liest nur Zustand und `events`, sie ändert hier nichts.

const TICK := 0.1
## Lebenspunkte aller Gegner. 1.0 = Prototyp-Level.
static var difficulty := 5.8
## Ein Abschnitt: zwei gewöhnliche Wellen, eine leichte mit Beute oder Hilfe, noch eine gewöhnliche,
## ein Höhepunkt, eine kurze Ruhe und dann der Boss. Drei Abschnitte bis zum Sieg, danach endlos.
const SECTION := 7
const WAVES := 21
static var EASE_IN := 500.0 # so lange kommen am Anfang weniger Gegner
static var GRACE := 400.0 # so lange trifft den Kessel am Anfang weniger Schaden
static var SCHON := 0.15 # mit diesem Anteil des Schadens fängt die Schonfrist an
## So viele Spielsekunden vergehen bei Tempo x1 in einer echten Sekunde. Alle Zeiten hier sind Spielsekunden.
const PACE := 2.2
const MAX_ENEMIES := 58
## Was man ganz herausgezoomt am Boden sieht, gemessen ab Bildmitte und mit Rand: nach vorn, nach hinten, seitlich vorn und hinten.
## Gilt immer, egal wie weit gerade herausgezoomt ist. Der Zoom darf nie ändern, wie ein Run ausgeht. Gehört zu World.ZOOM_WEIT.
const BILD: Array[float] = [29.0, 46.0, 40.0, 66.0]
static var ANLAUF := 9.0 # so lange läuft ein Trupp vom Bildrand bis dahin, wo er sich sammelt
const KETTLE_R := 1.9
const STOP_AT := 5.5 # so weit vor einem Ort bleibt der Kessel stehen
const WALK_SPEED := 1.25
static var SPAWN_MUL := 1.25
## Orte, an denen der Kessel eine Zeit lang stehen bleibt. Der Weg dorthin steht fest, er weicht nichts aus.
enum { ORT_NEST, ORT_GOLD, ORT_FRIEDHOF, ORT_UMZINGELT, ORT_BOSS }
const O_NAMES: Array[String] = ["Ein Nest!", "Goldener Wächter!", "Die Toten erwachen!", "Umzingelt!", ""]
const O_STAY: Array[float] = [34.0, 30.0, 20.0, 24.0, 9999.0] # höchstens so lange
## Begegnungen unterwegs
enum { RUDEL, KOLONNE, HINTERHALT, LAGER }

# --- Kessel ---
const STAGE_NAMES: Array[String] = ["glimmt", "brodelt", "kocht", "glüht"]
## Mit jedem Level-up wird der Kessel voller. Die Stufe gibt Panzerung und färbt die Welt ein.
static var STAGE_LEVEL: Array[int] = [0, 5, 12, 20]
# --- Diener: klein, kurzlebig, viele. Der Kessel spuckt alle M_EVERY Sekunden einen Schwall aus.
## Grundbesatzung sind Winzlinge, alles andere bringt man dem Kessel mit Karten bei.
enum { WINZLING, SPUCKER, BROCKEN, KRACHER }
const M_BURST: Array = [3, 0, 0, 0]
const F_HP: Array[float] = [0.75, 0.8, 4.0, 0.8]
static var F_DMG: Array[float] = [0.7, 1.4, 3.0, 7.0]
const F_SPEED: Array[float] = [3.6, 3.0, 2.3, 4.8]
const M_EVERY := 2.6
const M_LIFE := 10.0
static var M_HP := 26.0
static var M_DMG := 7.0
const MAX_MINIONS := 60
const MAX_RAISED := 14
const MAX_RAISED_CARD := 24 # mit Knochenmehl oder Geisterstunde
static var RAISE_CHANCE := 0.1 # so oft steht ein Besiegter für dich auf
static var K_ARMOR: Array[float] = [0.0, 0.3, 0.5, 0.6]
static var K_REGEN: Array[float] = [0.5, 1.5, 2.5, 3.5]
## Winzlinge und Auferstandene wachsen mit jedem Level-up nur ein kleines Stück mit.
static var K_GROW := 0.1
const K_HP := 1000.0

# --- Truppen ---
enum { SKELETT, SCHLEIM, IRRLICHT, GOLEM, KRAEHEN, GEIST, PILZ, FEUER, MOPS, HASE, KRAKE, HUHN,
	KNOCHEN, VULKAN, GEWITTER, RITTER, SPOREN, DRACHE, ABRISS, POLTER, STRUDEL, PHOENIX, DISCO, SCHIFF, DIENER, BLUBB }
const KINDS := 12 # normale Truppen, für die es Karten gibt
const ALL_KINDS := 24 # dazu zwölf geheime Mischungen. DIENER (Auferstandene) und BLUBB (aus dem Kessel) sind keine Karten.
const MAX_KINDS := 5
const T_NAMES: Array[String] = ["Skelett", "Bombenschleim", "Irrlicht", "Golem", "Krähen", "Geist", "Pilz", "Feuerteufel", "Rollmops", "Trommelhase", "Krake", "Suppenhuhn",
	"Knochenkoloss", "Vulkanschleim", "Gewitterschwarm", "Geisterritter", "Sporenbombe", "Drache",
	"Abrissbirne", "Poltergeist", "Strudel", "Phönix", "Discokugel", "Geisterschiff"]
## Zwei ausgerastete Truppen verschmelzen zu einer. Der Drache braucht zusätzlich einen glühenden Kessel.
const MIX: Array = [[SKELETT, GOLEM], [SCHLEIM, FEUER], [IRRLICHT, KRAEHEN], [GEIST, SKELETT], [PILZ, SCHLEIM], [FEUER, IRRLICHT],
	[MOPS, GOLEM], [HASE, GEIST], [KRAKE, PILZ], [HUHN, FEUER], [MOPS, HASE], [KRAKE, GEIST]]
const MIX_WEIGHT := 4.0
static var T_HP: Array[float] = [125.0, 40.0, 40.0, 430.0, 40.0, 40.0, 190.0, 90.0, 140.0, 110.0, 290.0, 70.0,
	500.0, 60.0, 60.0, 60.0, 60.0, 60.0, 500.0, 60.0, 400.0, 60.0, 400.0, 60.0]
static var T_DMG: Array[float] = [17.5, 31.0, 28.0, 73.0, 42.0, 20.0, 80.0, 19.5, 32.0, 20.0, 44.0, 41.0,
	32.0, 46.0, 15.0, 23.0, 30.0, 13.0, 30.0, 26.0, 18.0, 34.0, 20.0, 44.0]
const T_SPEED: Array[float] = [3.8, 3.2, 1.0, 1.9, 7.5, 4.2, 0.0, 4.6, 9.0, 3.0, 2.0, 4.4,
	2.2, 3.2, 7.0, 6.0, 3.2, 5.0, 6.0, 3.0, 2.0, 5.5, 6.5, 4.5, 2.6, 3.4]
## Fliegt oder schwebt: Gegner können es weder schlagen noch werden sie aufgehalten.
const FLYING: Array[bool] = [false, false, true, false, true, true, false, false, false, false, false, false,
	false, false, true, true, false, true, false, true, false, true, false, true, false, false]
const MAX_COUNT := 4
## So viele Figuren beschwört der Kessel je "+1" dieser Art.
const BODIES: Array[int] = [3, 2, 2, 1, 2, 2, 1, 2, 2, 1, 1, 2, 2, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1]
## So oft kann der Kessel eine Figur ausspucken, solange welche fehlen.
static var SUMMON_EVERY := 0.6
static var GEIST_HEAL := 3.5 # Leben für den Kessel je Gegner, den ein Geist holt
static var POWER := 1.4 # Schaden aller beschworenen Truppen
const MAX_LEVEL := 4
static var LEVEL_BONUS := 1.6 # so viel mehr Schaden und Leben je Stufe. Mehr davon belohnt, wer sich festlegt.
enum { KRAFT, TEMPO, ZAEH, GLUTHITZE }
const S_NAMES: Array[String] = ["Kraft", "Tempo", "Zähigkeit", "Hitze"]
const MAX_STAT := 5
## Nötige Werte [Kraft, Tempo, Zähigkeit] für Stufe 2, 3 und 4. Auf Stufe 4 rastet die Truppe aus.
const NEEDS: Array = [
	[[0, 0, 1], [1, 0, 2], [2, 0, 4]],
	[[1, 0, 0], [2, 1, 0], [4, 2, 0]],
	[[0, 1, 0], [0, 2, 1], [0, 4, 2]],
	[[0, 0, 1], [1, 0, 2], [2, 0, 4]],
	[[0, 1, 0], [1, 2, 0], [2, 4, 0]],
	[[0, 1, 0], [0, 2, 1], [0, 4, 2]],
	[[0, 0, 1], [1, 0, 2], [2, 0, 4]],
	[[1, 0, 0], [2, 1, 0], [4, 2, 0]],
	[[1, 0, 0], [2, 0, 1], [4, 0, 2]],
	[[0, 1, 0], [1, 2, 0], [2, 4, 0]],
	[[0, 0, 1], [0, 1, 2], [0, 2, 4]],
	[[1, 0, 0], [2, 1, 0], [4, 2, 0]]]

# --- Combos: was ab zwei, drei und vier Arten mit demselben Geschmack gilt. Texte: Geschmack.REGEL ---
static var COMBOS := 1.0 # 0 schaltet sie ab, zum Messen
static var SCHARF_BRAND := 0.12 # so viel vom Treffer brennt je Sekunde weiter
static var SCHARF_GLUT := 4.5 # Stufe 3: Feuer geht nicht mehr aus und brennt so viel stärker
static var KNALL_JEDER := 8 # Stufe 1: jeder wievielte Besiegte platzt
static var KNALL_TEIL := 0.6 # vom vollen Leben dessen, der platzt
static var KNALL_WEIT := 1.4 # Stufe 2: Knalle reichen weiter
static var KNALL_TAUMEL := 0.7 # und wer drinsteht, taumelt so lange
static var SPUK_CHANCE := 0.2 # Stufe 1: wer durch Spukige fällt, steht so viel öfter für dich auf
static var SPUK_KRAFT := 0.035 # Stufe 2: Auferstandene schlagen mit einem Teil des Lebens, das sie als Gegner hatten
static var SCHLEIM_ZEIT := 1.0 # Stufe 1: so lange bremst ein Treffer
static var SCHLEIM_MEHR := 1.3 # Stufe 2: Schaden an Gebremsten
static var SCHLEIM_GIFT := 0.036 # Stufe 3: Anteil vom Leben je Sekunde, den Gebremste verlieren, Bosse ein Zehntel davon
static var HERZ_LEBEN := 1.8 # Stufe 2: Leben der Herzhaften
static var HERZ_SCHUTZ := 0.5 # Stufe 3: Schaden am Kessel, solange ein Herzhafter steht
static var SPRITZ_JEDER := 5 # Stufe 1: jeder wievielte Treffer mehrfach zählt
static var SPRITZ_MAL := 2.0
static var SPRITZ_RAUSCH := 0.045 # Stufe 2: so viel schneller macht jeder Besiegte alle, klingt ab
static var SPRITZ_SPRUNG := 1.0 # Stufe 3: so stark trifft jeder Treffer noch einen zweiten

# --- Zusammenspiele zweier Truppen, siehe duo.gd ---
static var DUOS := 1.0 # 0 schaltet sie ab, zum Messen
static var KEGEL_WURF := 1.6 # Knochenwurf je Skelett, an dem ein Mops vorbeirollt
static var TANZ_HIEB := 1.1
static var HAUFEN_MAL := 2.5 # Knall gegen Gepackte
static var GRIFF := 6.0 # so lange gilt einer als gepackt
static var KETTE_MAL := 2.6 # Knall eines Schleims, den ein Ei gerufen hat
static var ABLEITER_TEIL := 0.8
static var STROM_LADUNG := 4 # so viele Blitze, bis der Golem sich entlädt
static var STROM_TEIL := 0.7
static var MOOS_GIFT := 0.6
static var MOOS_MAL := 1.8 # Golemschläge gegen Vergiftete
static var MOOS_HEILT := 0.04
static var FLUG_TEMPO := 0.7
static var FLUG_ZEIT := 1.3
static var FLUG_HACKT := 0.6 # so viel von einem Krähenhieb legen Auferstandene drauf
static var POST_MAL := 2.2 # statt 1.5 für Krähen gegen Vergiftete
static var GEISTER_CHANCE := 0.5
static var GEISTER_ZEIT := 4.0 # so lange läuft ein brennender Geist herum
static var GEISTER_KNALL := 16.0 # und so laut geht er, in Hieben des Feuerteufels
static var GEISTER_BRAND := 0.8
static var BALL_MAL := 1.7
static var EIER_MAL := 0.45 # Wurf eines Huhns auf jeden Trommelschlag

# --- Level-ups ---
const CARDS := 4
static var GAP_START := 36.0 # XP bis zum nächsten Level-up
static var GAP_STEP := 8.0
static var GAP_CURVE := 0.1
static var DUO_ZUG := 1.2 # so viel öfter liegt eine Truppe aus, die mit einer im Topf zusammenspielt
static var REZEPT_ART := 2.6 # so viel öfter liegt aus, was auf dem Merkzettel steht: Truppen
static var REZEPT_KARTE := 3.0 # und Gewürze, Tauschgeschäfte, Meisterkarten
const REDEALS := 3 # so oft darf man je Run neu ziehen, je besiegtem Boss einmal mehr
static var SKIP_XP := 0.06 # Auslassen: so viel mehr XP bis zum Ende des Runs
static var SKIP_UP := 0.0065 # und so viel zusätzlich je Level, sonst lohnt es sich nur ganz am Anfang
const LEVEL_WEIGHT := 2.0 # Stufenkarten kommen öfter, sobald die Werte passen

const NEW_WEIGHT := 2.0 # so viel zählen alle noch fremden Truppen zusammen

# --- Kisten ---
const RARITY: Array[String] = ["Gewöhnlich", "Selten", "Episch", "Legendär"]
const RARITY_CHANCE: Array[float] = [0.48, 0.32, 0.15, 0.05]
enum { ZAEHLER, UEBERKOCHEN, FLICKEN, KARTE5, LOEFFEL, NACHBEBEN, GLUT, DAMPF, SPAREN, RACHE, UNRUHE, SEELEN, STOPPUHR, BANANE, RABATT, POPCORN }
const FINDS: Array = [ # Name, Wirkung
	["Zählschädel", "Jeder 10. Tote gibt fünffach XP"],
	["Überkochen", "Jedes Level-up knallt es und acht Winzlinge kommen"],
	["Flicken", "Der Kessel zerbricht einmal nicht"],
	["Fünfter Finger", "Fünf Karten statt vier"],
	["Langer Löffel", "Zwei Winzlinge mehr je Schwall, und sie halten länger durch"],
	["Nachbeben", "Jeder Knall kommt noch einmal, halb so stark"],
	["Glut", "Winzlinge zünden Gegner an"],
	["Giftiger Dampf", "Wer am Kessel steht, wird vergiftet"],
	["Sparschwein", "Auslassen gibt doppelt so viel XP"],
	["Rache", "Wer den Kessel trifft, wird selbst getroffen"],
	["Unruhige Knochen", "Gefallene kommen viel schneller zurück"],
	["Seelenfänger", "Jeder tote Werfer heilt den Kessel"],
	["Stoppuhr", "Nach jedem Level-up stehen alle Gegner kurz still"],
	["Bananenschale", "Jeder dritte Gegner rutscht vor dem Kessel aus"],
	["Rabattheft", "Jede fünfte Karte, die du nimmst, zählt doppelt"],
	["Popcorn", "Jeder achte Tote platzt"]]

# --- Von außerhalb des Runs: Relikte und Kesselarten, siehe meta.gd. Ohne Angabe gilt nichts davon. ---
enum { R_KARTEN, R_NEU, R_HUNGER, R_BEREIT, R_GOLD, R_VORSPEISE, R_KNALL, R_ZOMBIE, R_BROCKEN, R_APPLAUS, R_BODEN, R_KISTE, R_KUR, R_SNACK, R_DRUCK,
	R_STAMM, R_ZWEIT, R_DOPPELT, R_DOMINO, R_PROBE } # ab R_STAMM: Regie, siehe regie.gd
enum { K_ALT, K_DRUCK, K_SUPPE, K_FONDUE }
# Schnellkochtopf: jede Karte +1 Druck, Auslassen lässt Dampf ab, über MAX_DRUCK knallt es.
const MAX_DRUCK := 3
static var DRUCK_WAIT: Array[float] = [1.0, 0.94, 0.86, 0.76] # Pause zwischen zwei Schwällen je Druck
static var DRUCK_HURT := 0.2 # so viel seines Lebens kostet ihn der Knall, umbringen kann er ihn nicht
static var DRUCK_BLAST := 14.0
# Suppentopf: nach dem Auslassen zählt die nächste Karte mehrfach.
const SUD: Array[int] = [1, 2, 4]
static var SUD_XP := 0.4
# Fonduetopf: viele Arten, wenige von jeder. Jede Art über FONDUE_AB macht alle stärker.
const FONDUE_KINDS := 7
const FONDUE_COUNT := 2
const FONDUE_AB := 3
static var FONDUE_UP := 0.05
static var FONDUE_AB_WERK := 0.5 # um so viel sind alle zuerst schwächer
# --- Schwierigkeitsstufen ("Vorstellungen"), jede behält die Regeln der vorigen. Namen und Texte: meta.gd ---
enum { V_NORMAL, V_TRUPPS, V_WACHEN, V_ZUGABE, V_ZENSUR, V_FINALE }
static var STUFE_HP := 0.09 # mehr Leben je Stufe
static var RELIKT_HP := 0.02 # so viel mehr Leben je Relikt über RELIKT_AB, sonst gewinnt mit allen Relikten auch, wer planlos wählt
static var RELIKT_AB := 5
static var STUFE_DMG := 0.04 # mehr Schaden je Stufe
static var STUFE_RATE := 1.1 # mehr Gegner ab V_TRUPPS. Sie bringen zusammen nicht mehr XP, sonst würde es leichter statt schwerer.
static var STUFE_BOSS := 0.1 # Bosse ab V_WACHEN noch einmal
static var WUT := 1.3 # Schaden der Bosse ab V_FINALE unter halbem Leben
static var ZUGABE := 7 # jeder wievielte Besiegte aufsteht
static var STUFE_RUHM := 0.25

# --- Gegner ---
enum { SCHLAEGER, WERFER, KOLOSS, BOSS, NEST, DECKEL, SCHLEMMER }
const E_NAMES: Array[String] = ["Schläger", "Werfer", "Kolosse", "Der Umrührer", "Nest", "Der Deckel", "Der Feinschmecker"]
const E_HP: Array[float] = [15.0, 11.5, 78.0, 0.0, 170.0, 0.0, 0.0] # Boss: siehe BOSS_HP
## Leben von Umrührer, Deckel und Feinschmecker. In der Endlosrunde kommen sie stärker wieder.
static var BOSS_HP: Array[float] = [8500.0, 36000.0, 44000.0]
static var FULL := 5.0 # so viele Truppen frisst der Feinschmecker, bis er satt ist
static var NAP := 8.0 # so lange döst er dann
static var E_DMG_UP := 0.4
static var FRUEH := 0.7 # so viel mehr Leben haben die Gegner der ersten Welle, bis zum Ende läuft es aus
static var HP_A := 0.9 # Zuwachs an Leben je Härtestufe
static var HP_B := 3.2
static var HP_C := 1.5
static var ENDLESS_HP := 1.35
static var ENDLESS_DMG := 1.2
static var E_DMG: Array[float] = [9.5, 2.8, 31.0, 60.0, 0.0, 42.0, 70.0]
const E_INTERVAL: Array[float] = [1.0, 2.2, 1.8, 2.0, 1.0, 2.0, 1.6]
const E_SPEED: Array[float] = [1.5, 1.3, 0.8, 1.3, 0.0, 2.6, 1.7]
const E_REACH: Array[float] = [0.6, 7.0, 0.9, 1.3, 0.0, 0.0, 1.3]
const E_SIZE: Array[float] = [0.48, 0.48, 0.85, 1.6, 1.3, 1.9, 1.7]
const E_ESS: Array[int] = [1, 2, 5, 0, 12, 0, 0]
## Wellenarten: Anteil Schläger, Werfer, Kolosse
enum { W_GEMISCHT, W_ANSTURM, W_WERFER, W_KOLOSSE, W_BOSS1, W_BOSS2, W_BOSS3, W_GOLD, W_TOTE, W_BRUT, W_RING, W_ALLES, W_RUHE, W_SCHNELL }
const W_NAMES: Array[String] = ["Gemischt", "Ansturm", "Werferhagel", "Kolosse", "Der Umrührer", "Der Deckel", "Der Feinschmecker",
	"Goldrausch", "Nacht der Toten", "Brutzeit", "Eingekesselt", "Alle auf einmal", "Verdächtig ruhig", "Eilige Gäste"]
const W_MIX: Array = [[0.82, 0.15, 0.03], [0.97, 0.03, 0.0], [0.4, 0.58, 0.02], [0.66, 0.06, 0.28], [0.75, 0.2, 0.05], [0.8, 0.1, 0.1], [0.75, 0.15, 0.1],
	[0.85, 0.15, 0.0], [0.9, 0.1, 0.0], [0.8, 0.15, 0.05], [0.8, 0.12, 0.08], [0.65, 0.2, 0.15], [0.9, 0.1, 0.0], [0.94, 0.06, 0.0]]
static var W_RATE: Array[float] = [0.95, 1.33, 0.95, 0.7, 0.55, 0.45, 0.6, 0.6, 0.85, 1.0, 1.0, 1.3, 0.25, 1.0]
## Dauer in Spielsekunden. Bosse: danach wird es enger, bis er besiegt ist.
static var W_LEN: Array[float] = [120.0, 120.0, 120.0, 120.0, 110.0, 110.0, 110.0, 85.0, 85.0, 105.0, 105.0, 110.0, 45.0, 120.0]
## In diesen Wellen steht fest, was am Wegrand wartet.
const W_PLACE: Dictionary = {W_GOLD: ORT_GOLD, W_TOTE: ORT_FRIEDHOF, W_BRUT: ORT_NEST, W_RING: ORT_UMZINGELT, W_RUHE: ORT_FRIEDHOF}
## So oft kommen in dieser Welle zusätzlich Trupps von allen Seiten.
const W_SIDES: Dictionary = {W_RING: 21.0, W_ALLES: 32.0}
static var LEAK := 4.0 # so stark zählt ein einzelner Treffer am Kessel
static var SOFT := 35.0 # je kleiner, desto langsamer bricht er im Gedränge zusammen
static var REST_REGEN := 4.0 # in der Ruhe vor dem Boss flickt sich der Kessel schneller

## Gruppe von Gegnern: streift umher, bis sie die Geduld verliert, dann greift sie auf ihre Art an.
class Pack:
	var pos: Vector2
	var start: Vector2
	var goal: Vector2
	var kind := 0 # RUDEL, KOLONNE, HINTERHALT, LAGER
	var style := 0 # 0 geradeaus, 1 einkreisen, 2 Sturmlauf
	var spin := 1.0
	var patience := 0.0
	var attack := false
	var kommt := 0.0 # Restzeit, bis er vom Bildrand da ist
	var fest := false # und dann an einem festen Ort steht, statt mit dem Kessel zu wandern
	var n := 0
	var size := 0
	var lost := 0

class Grave:
	var id: int
	var pos: Vector2
	var wake := 0.0 # wann der Kessel vorbeikam

class Cloud: # Giftwolke der Sporenbombe
	var id: int
	var pos: Vector2
	var r: float
	var ttl: float

class Egg: # vom Suppenhuhn, platzt unter dem ersten Gegner
	var id: int
	var pos: Vector2
	var ttl: float
	var hot := false # vom Phönix
	var reif := false # platzt sofort
	var gross := false # Riesenei, kullert zu den Gegnern
	var ziel: Unit

class Flame:
	var id: int
	var pos: Vector2
	var ttl: float

class Unit:
	var id: int
	var kind: int
	var pos: Vector2
	var prev: Vector2
	var hp: float
	var max_hp: float
	var cd := 0.0
	var dead := 0.0 # nur Truppen: Restzeit bis zur Rückkehr
	var target: Unit
	var gone := false
	var angle := 0.0
	var slot := 0 # wievielte Truppe ihrer Art
	var src := -1 # Diener: wem der Schaden zählt
	var pack: Pack
	var off := Vector2.ZERO # Platz in der Gruppe
	var lead: Unit # Diener: folgt diesem Anführer
	var goal := Vector2.ZERO
	var from := Vector2.ZERO
	var vel := Vector2.ZERO
	var air := 0.0 # Restzeit im Flug
	var air_t := 1.0
	var emerge := 0.0 # Restzeit beim Aufstehen aus dem Boden
	var anlauf := 0.0 # Restzeit, bis er vom Bildrand bei `wo` ist
	var wo := Vector2.ZERO
	var hold := 0.0
	var home := 0.0 # Pilz: Größe des Giftfelds
	var ttl := 0.0 # Diener: Restzeit
	var look := 0 # Auferstandene: war dieser Gegner. Diener: Art. Deckel: 0 läuft, 1 sitzt, 2 liegt. Feinschmecker: gefressen
	var chest := false
	# Zustände auf Gegnern
	var burn := 0.0
	var burn_t := 0.0
	var poison := 0.0
	var poison_t := 0.0
	var slow_t := 0.0
	var shove_t := 0.0 # wird gerade gestoßen oder gezogen, mit `vel`
	var stun := 0.0
	var slipped := false
	var frage := -1 # welche Frage er stellt, siehe fragen.gd
	var wert := 1.0 # Anteil an den üblichen XP
	var griff := 0.0 # bis dahin hat ihn eine Krake gepackt
	var skill := 0.0 # nur Truppen: wie voll der Skill ist, siehe skill.gd
	var sprung := 0 # Bombenschleim: wie oft er schon weitergehüpft ist
	var spuk := 0.0 # so lange steckt noch ein Geist in ihm
	var seele := false # und steht danach für dich auf
	var fall := 0.0 # fällt gerade aus den Krallen der Krähen, mit shove_t
	var awake := 0.0 # vorher wirft ihn kein Knall mehr um
	var encore := false # steht schon zum zweiten Mal hier, bringt keine XP mehr
	var boost := 0.0 # nur eigene: so lange feuert die Trommel noch an
	var done: Variant = null # Rollmops: wen er in dieser Runde schon umgeworfen hat
	var lit := true # steht im Licht, nur in Welt 3 von Belang
	var glow := 0.0 # so lange verrät ihn sein eigener Angriff
	# Skills der Kessel, siehe kesselkunst.gd. Alles Zeitpunkte, bis zu denen es gilt
	var dampf := 0.0 # verbrüht
	var satt := 0.0 # nur eigene: hatte Omas Nachschlag
	var faden := 0.0 # hängt am Käsefaden
	# nur im Versuch, siehe dammbruch.gd
	var hoehe := 5.0 # so hoch geht der Bogen, solange er fliegt
	var tot := false # fliegt noch, steht aber nicht mehr auf
	var glied := 0 # der wievielte in der Kette
	var umgerissen := 0
	var an: Unit # klebt an dieser Kugel
	var platz := 0 # und an welcher Stelle
	var von := 8 # Art der Truppe, die ihn geworfen hat
	var bombe := 0 # platzt beim Landen, der wievielte in der Reihe
	var bes := 0.0 # so lange kämpft er für dich
	var fackel := 0.0 # so lange rennt er brennend durch die Reihen
	var r_cd := 1.0 # nur Truppen: bis zum nächsten Ausraster, siehe rausch.gd
	var r_t := 0.0 # und so lange dauert der laufende noch
	var r_n := 0
	var r_teil := 0 # Mischung: welche Zutat als Nächstes ausrastet
	var zb := 0 # Zwischenboss, 0 = keiner, siehe zwischenboss.gd
	var blind := 0.0 # nur im Krimi: bis dahin leuchtet er vom Knall oder Blitz noch nach, siehe finster.gd
	var zs := 0 # und was er sich merkt: Größe oder Schalen, Uhr, Blickrichtung, der wievielte er ist
	var zt := 0.0
	var zw := 0.0
	var zn := 0
	# nur Bosse, siehe flucht.gd: was er gerade vorhat, wie lange noch, und wann der nächste große Angriff kommt
	var akt := 0
	var akt_t := 0.0
	var akt_cd := 5.0

class Hit:
	var t: float
	var target: Unit
	var pos: Vector2
	var dmg: float
	var radius: float
	var src: int
	var echo := false
	var duo := -1 # aus welchem Zusammenspiel er kommt
	var skill := -1 # oder aus dem Skill welcher Truppe

# Quellen für die Statistik
## 0 Kessel, dann die Truppen (Art + 1), Fundstücke, Mischungen
enum { SRC_KESSEL, SRC_SKELETT, SRC_SCHLEIM, SRC_IRRLICHT, SRC_GOLEM, SRC_KRAEHEN, SRC_GEIST, SRC_PILZ, SRC_FEUER, SRC_MOPS, SRC_HASE, SRC_KRAKE, SRC_HUHN, SRC_FUND, SRC_MIX }

var rng := RandomNumberGenerator.new()
var card_rng := RandomNumberGenerator.new()
var player_level := 0 # Anzahl bisheriger Level-ups
var offer: Array[String] = []
var next_at := 0.0 # XP, bei denen das nächste Level-up kommt
var last_at := 0.0
var taken := 0
var kept := 0
var level_times: Array[float] = []
var boss_times: Array[float] = [] # Ankunft und Ende jedes Bosses
var seed_value := 0
var tick := 0
var time := 0.0
var wave := 0
var wave_kinds: Array[int] = []
var fragen: Array[int] = [] # je Welle die Frage, die sie stellt, oder -1. Siehe fragen.gd
var frage_bag: Array[int] = []
var last_leit := -1
var praegung := -1 # stellt der Trupp, der gerade entsteht, eine Frage?
var wer := -1 # Frage des Gegners, der gerade handelt
var recent_frage: Array[float] = [0.0, 0.0, 0.0, 0.0] # Schaden am Kessel je Frage, klingt ab
var press := 0.0 # Andrang am Kessel, klingt in gut zehn Sekunden ab
var flip := false
var sides_cd := 0.0
var wave_left := 0.0
var paused := true
var over := false
var won := false
var xp_bonus := 0.0 # durch Auslassen verdient, gilt bis zum Ende des Runs
var summon_cd := 0.0
var summon_turn := 0
var hp := K_HP
var kettle_cd := 0.0
var count: Array[int] = [] # je Art, siehe _init
var duos: Array[bool] = [] # welche Zusammenspiele gerade gelten, siehe duo.gd. Nur _taste() schreibt hier.
var duo_dmg: Array[float] = [] # was sie an Schaden gebracht haben
var _duo_gezeigt: Array[float] = [] # nur für die Anzeige
var duo_jetzt := -1 # der Schaden gerade kommt von diesem Zusammenspiel
var skill_dmg: Array[float] = [] # was die Skills je Truppe an Schaden gebracht haben, siehe skill.gd
var skill_mal: Array[int] = [] # und wie oft sie kamen
var skill_jetzt := -1 # der Schaden gerade kommt von diesem Skill
var besessene: Array[Unit] = []
var zugabe_dran := 0
var aroma: Array[int] = [0, 0, 0, 0, 0, 0] # Arten je Geschmack, siehe geschmack.gd. Nur _taste() schreibt hier.
var zunge: Array[int] = [] # je Schadensquelle, siehe _tongue()
var treffer := 0 # Stufe 1 von Spritzig zählt mit
var rausch := 0.0 # Stufe 2 von Spritzig: so viel schneller sind gerade alle
var nachher := false # Brand, Gift und Folgetreffer lösen keine weiteren Combos aus
var prise: Array[int] = [0, 0, 0, 0, 0, 0] # zählt wie zusätzliche Arten, für Karten und Fundstücke. Danach _taste() aufrufen.
var level: Array[int] = []
var merged: Array[int] = [] # in einer Mischung aufgegangen
var mixes: Array[int] = []
var power: Array[float] = [] # Mischungen sind so stark wie alles, was in ihnen steckt
var clouds: Array[Cloud] = []
var eggs: Array[Egg] = []
var eggs_neu: Array[Egg] = [] # gelegt, während andere platzen
var in_eggs := false
var frozen := 0.0 # Fundstück "Stoppuhr"
var finds: Array[int] = []
var chests := 0
var top_stage := 0
var boil_cd := 0.0
var patched := false
var steal := 0.0
var stat: Array[int] = [0, 0, 0, 0]
var troops: Array[Unit] = []
var enemies: Array[Unit] = []
var minions: Array[Unit] = []
var packs: Array[Pack] = []
var flames: Array[Flame] = []
var golems: Array[Unit] = []
var ground := {}
var graves: Array[Grave] = []
var place := Vector2.ZERO # nächster Halt
var place_kind := -1
var bag: Array[int] = []
var halt := 0.0 # Restzeit am Ort, 0 = unterwegs
var prize: Unit # Nest oder Goldener, um den gekämpft wird
var pace_now := 1.0
var drive := 1.0 # Tempo nach Level, siehe schwung.gd: Musik, Gang und alles auf deiner Seite
var kp := Vector2.ZERO # wo der Kessel steht
var kp_prev := Vector2.ZERO
var heading := 0.0
# Flucht vor Bossen, siehe flucht.gd
var flucht := 0 # Flucht.GEHT, RENNT, KEUCHT oder SCHNAUFT
var puste := 1.0 # 0 bis 1
var flucht_t := 0.0 # so lange keucht er noch
var tempo := 0.0 # Meter je Spielsekunde
var schub := Vector2.ZERO # ein Stoß oder Sprung, klingt schnell ab
var arena := Vector2.ZERO # wo die Jagd begann
var dreh := 1.0 # in welche Richtung er im Kreis läuft
var squad := 0
var pack_size := 4
var next_kind := RUDEL
var hits: Array[Hit] = []
var boss: Unit
var bosses := 0 # so viele sind besiegt
var decision := false # nach einem Boss: aufhören oder weiter?
var stopped := false
var stolen := 0.0 # XP, die der Umrührer verschüttet hat
var spawn_acc := 0.0
var next_id := 1
var events: Array = []
var record_events := false
var nackt := false # der Kampf ohne Kino und ohne alles, was daran hängt, siehe dammbruch.gd
# Statistik
var hurt_by: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var recent_hurt: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var dealt: Array[float] = []
# Was von außerhalb gilt
var open_troops: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
var open_finds: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
var relics: Array[int] = []
var pot := K_ALT
var stufe := V_NORMAL
var druck := 0 # nur Schnellkochtopf
var sud := 0 # nur Suppentopf, wie oft es schon köchelt
var kunst_cd := 4.0 # bis zum nächsten Skill des Kessels, siehe kesselkunst.gd
var kunst_zahl := 0
var faden: Array[Unit] = [] # wer am Käsefaden hängt
var faden_bis := 0.0
var satt_art: Array[float] = [] # je Art, bis wann sie nach Omas Nachschlag härter zuschlägt
var am_faden := false # der Treffer kommt gerade über den Faden
var kinds_max := 0
var comeback: Array = [] # [Art, Ort] der Gegner, die gleich noch einmal aufstehen
var boss_mad := false
var max_hp := K_HP
var skipped_last := false
var redeals := REDEALS # so oft geht "neue Karten" noch
var pinned := "" # vorgemerkte Karte, liegt bei jedem Level-up wieder dabei
var rezept: Array[String] = [] # Merkzettel aus dem Kino: Karten eines früheren Runs, die jetzt öfter ausliegen
var neues := 3 # was schon im Angebot ist: 1 Gewürze, 2 dazu Tauschgeschäfte, 3 dazu Meisterkarten
var gewuerze: Array[bool] = [] # siehe karten.gd
var handel_: Array[bool] = []
var meister := -1
var meister_gezeigt := false # die sichere nach dem ersten Boss lag schon da
var star := -1 # Meisterkarte "Hauptrolle": diese Art
var extra_picks := 0 # so viele Karten gibt es bei diesem Level-up noch
var schmeckt_src: Array[int] = [] # je Schadensquelle, welche Geschmäcker darin stecken (Bits)
var in_blast := false # Schaden kommt gerade von einem Knall
var in_dot := false # oder von Feuer und Gift
var sorten := {} # so viele Karten jeder Sorte gehen gerade, gilt nur beim Austeilen
var vented := false
var fragen_log: Array = [] # je Welle: Frage, wie gut der Aufbau antwortet, Schaden am Kessel, Truppen. Nur zum Messen.
# Zähler für die Aufgaben, beeinflussen nichts
var skip_row := 0
var skip_best := 0
var eaten := 0
var mini_max := 0
var raised_max := 0
var blast_best := 0 # so viele auf einen Knall
var roll_best := 0 # so viele in einer Runde umgekegelt
var eggs_popped := 0
var crowd_max := 0
var boss_log: Array[Dictionary] = [] # je besiegtem Boss: welche Arten dabei waren und wie es dem Kessel ging
var spots := PackedVector2Array()
var crowd := PackedVector2Array()
var kills := 0
var earned := 0.0

func _init(s: int, with_events := false, load_out := {}) -> void:
	seed_value = s
	rng.seed = s
	record_events = with_events
	count.resize(ALL_KINDS)
	count[SKELETT] = 1
	for k in ALL_KINDS:
		level.append(1 if k < KINDS else MAX_LEVEL)
	satt_art.resize(ALL_KINDS)
	power.resize(MIX.size())
	duos.resize(Duo.ANZAHL)
	duo_dmg.resize(Duo.ANZAHL)
	skill_dmg.resize(KINDS)
	skill_mal.resize(KINDS)
	dealt.resize(SRC_MIX + 1)
	zunge.resize(SRC_MIX + 1)
	gewuerze.resize(Karten.GEWUERZE.size())
	handel_.resize(Karten.HANDEL.size())
	schmeckt_src.resize(SRC_MIX + 1)
	if load_out.has("troops"):
		open_troops.assign(load_out.troops)
		open_finds.assign(load_out.finds)
		relics.assign(load_out.relics)
		pot = int(load_out.get("pot", K_ALT))
		stufe = int(load_out.get("stufe", V_NORMAL))
		neues = int(load_out.get("karten", 3))
		rezept.assign(load_out.get("rezept", []))
		redeals += 2 if relic(R_NEU) else 0
		max_hp = K_HP * (1.1 if relic(R_BODEN) else 1.0)
		hp = max_hp
	_plan_waves()
	_notieren()
	wave_left = wave_len()
	card_rng.seed = s * 31 + 7
	spawn_acc = 3.0
	_add_troop(SKELETT)
	if relic(R_VORSPEISE):
		_add_body(SKELETT, MAX_COUNT * figuren(SKELETT))
	if relic(R_KISTE):
		_open_chest(kp)
	_offer()

func relic(r: int) -> bool:
	return relics.has(r)

func max_kinds() -> int:
	return (FONDUE_KINDS if pot == K_FONDUE else MAX_KINDS) + (1 if meister == Karten.BUFFET else 0) - (1 if handel(Karten.BESETZUNG) else 0)

func max_count() -> int:
	return FONDUE_COUNT if pot == K_FONDUE or meister == Karten.BUFFET else MAX_COUNT

func gewuerz(i: int) -> bool:
	return gewuerze[i]

func handel(i: int) -> bool:
	return handel_[i]

func hat_karte(id: String) -> bool:
	var i := num(id)
	return gewuerze[i] if id[0] == "g" else handel_[i] if id[0] == "p" else meister == i

## Die Art, in der am meisten steckt. Mischungen zählen als alles, was in ihnen ist.
func beste_art() -> int:
	var best := SKELETT
	var bw := -1.0
	for k in ALL_KINDS:
		var w := 0.0 if count[k] == 0 else (count[k] + 2.0 * level[k] if k < KINDS else 20.0 + power[k - KNOCHEN])
		if w > bw:
			bw = w
			best = k
	return best

## Was diese Art im Run geleistet hat, dazu ihr Anteil an Zusammenspielen. Für Auswertung und Merkzettel.
func gewicht(k: int) -> float:
	var w: float = dealt[k + 1] + count[k] * level[k]
	for i in Duo.ANZAHL:
		w += duo_dmg[i] * 0.5 if Duo.PAARE[i].has(k) else 0.0
	return w

## Fonduetopf: so viel stärker oder, unter null, schwächer sind alle. Eine Mischung zählt als ihre beiden Zutaten.
func variety() -> float:
	return FONDUE_UP * maxi(0, kinds() + mixes.size() - FONDUE_AB) - FONDUE_AB_WERK if pot == K_FONDUE else 0.0

## Suppentopf: so oft zählt die nächste Karte.
func card_times() -> int:
	return SUD[sud] if pot == K_SUPPE else 1

## So viel davon kommt bei dieser Karte wirklich an, der Rest passt nicht mehr hinein.
func card_gain(id: String) -> int:
	var i := num(id)
	var times := card_times()
	match id[0]:
		"t":
			return clampi(max_count() - count[i], 1, times)
		"s":
			return clampi(MAX_STAT - stat[i], 1, times)
		"l":
			var n := 1
			while n < times and level[i] + n < MAX_LEVEL and range(3).all(func(k: int) -> bool: return stat[k] >= NEEDS[i][level[i] + n - 1][k]):
				n += 1
			return n
	return 1

## Schnellkochtopf: Nimmt man jetzt eine Karte, knallt es.
func will_bang() -> bool:
	return pot == K_DRUCK and druck >= MAX_DRUCK

## So viel mehr hält ein Gegner auf dieser Stufe aus, Bosse etwas mehr.
func tough() -> float:
	return 1.0 + STUFE_HP * stufe + RELIKT_HP * maxi(0, relics.size() - RELIKT_AB) * relikt_haerte()

## Western und Krimi sind auch mit allen Relikten schwer genug und schalten das ab.
func relikt_haerte() -> float:
	return 1.0

func boss_mul() -> float:
	return tough() + (STUFE_BOSS if stufe >= V_WACHEN else 0.0)

## Legt den nächsten Abschnitt fest, siehe SECTION. Erst zwei andere Fragen, dann die Leitfrage bis zum Boss.
func _plan_waves() -> void:
	var part := wave_kinds.size() / SECTION
	var leit := _neue_leitfrage()
	var rest: Array[int] = []
	for q in Fragen.ANZAHL:
		if q != leit:
			rest.append(q)
	var a: int = rest.pop_at(rng.randi_range(0, 2))
	var b: int = rest[rng.randi_range(0, 1)]
	if part == 0: # der erste Run beginnt ohne Frage
		a = -1
	if part % 2 == 0: # abwechselnd, der Zufall bestimmt nur, womit es losgeht
		flip = rng.randf() < 0.5
	var first := flip == (part % 2 == 0)
	wave_kinds.append_array([Fragen.WELLE[a] if a >= 0 else W_GEMISCHT, Fragen.WELLE[b], W_GOLD if first else W_TOTE, Fragen.WELLE[leit],
		W_ALLES if part % 3 == 2 else (W_BRUT if first else W_RING), W_RUHE, W_BOSS1 + part % 3])
	fragen.append_array([a, b, -1, leit, leit, -1, leit])

## Jede Frage kommt einmal dran, bevor sich eine wiederholt.
func _neue_leitfrage() -> int:
	if frage_bag.is_empty():
		frage_bag = [0, 1, 2, 3]
		frage_bag.erase(last_leit)
	last_leit = frage_bag.pop_at(rng.randi_range(0, frage_bag.size() - 1))
	return last_leit

## Die Frage, auf die der laufende Abschnitt hinausläuft.
func leitfrage() -> int:
	return fragen[boss_wave()]

## Nummer der nächsten Bosswelle
func boss_wave() -> int:
	return mini(wave / SECTION * SECTION + SECTION - 1, fragen.size() - 1)

## Dauer der laufenden Welle.
func wave_len() -> float:
	return W_LEN[wave_kinds[wave]]

func is_boss_wave() -> bool:
	return wave_kinds[wave] >= W_BOSS1 and wave_kinds[wave] <= W_BOSS3

static func is_boss(k: int) -> bool:
	return k == BOSS or k == DECKEL or k == SCHLEMMER

## Ruhm nach Leistung, aufgeteilt für die Anzeige: Wellen, Bosse, Gegner, Bonus fürs rechtzeitige Aufhören, Zuschlag der Stufe.
## Eine Niederlage kostet nichts, ihr fehlt nur der Bonus.
func glory_parts(stopping := false) -> Array[int]:
	var out: Array[int] = [wave * 120 / WAVES, int([0, 100, 250, 500][mini(bosses, 3)]) + 200 * maxi(0, bosses - 3), kills / 20, 0, 0]
	if stopping and bosses < 3:
		out[3] = (out[0] + out[1] + out[2]) / 2
	out[4] = int((out[0] + out[1] + out[2] + out[3]) * STUFE_RUHM * stufe) # Zuschlag der späten Vorstellung
	return out

func glory(stopping := false) -> int:
	return glory_parts(stopping).reduce(func(x: int, y: int) -> int: return x + y)

func go_on() -> void:
	if decision:
		decision = false
		paused = false

func stop() -> void:
	if decision:
		decision = false
		stopped = true
		over = true
		won = true

## Der Spieler bricht ab. Zählt wie eine Niederlage, nach dem dritten Boss wie ein Sieg.
func give_up() -> void:
	if not over:
		decision = false
		over = true
		won = bosses >= 3

# ---------------------------------------------------------------- Käufe

func stage() -> int:
	for i in range(3, 0, -1):
		if player_level >= STAGE_LEVEL[i]:
			return i
	return 0

func _gap(n: int) -> float:
	return GAP_START + GAP_STEP * n + GAP_CURVE * n * n

## Was Auslassen dauerhaft an XP dazugibt.
func skip_gain() -> float:
	return snappedf(SKIP_XP + SKIP_UP * player_level, 0.01) * (2.0 if has(SPAREN) else 1.0) * (SUD_XP if pot == K_SUPPE else 1.0)

func _earn(x: float) -> float:
	var g := x * (1.0 + xp_bonus)
	earned += g
	return g

## Nummer einer Karte, "t10" ist 10
static func num(id: String) -> int:
	return int(id.substr(1))

## Karten: "t0".."t2" Einheit +1, "l0".."l2" Einheit eine Stufe höher, "s0".."s2" Wert +1.
func available(id: String) -> bool:
	var i := num(id)
	match id[0]:
		"t":
			return count[i] < max_count() if count[i] > 0 else kinds() < max_kinds() and not merged.has(i) and open_troops.has(i)
		"f":
			var a: int = MIX[i][0]
			var b: int = MIX[i][1]
			return count[a] > 0 and count[b] > 0 and raging(a) and raging(b) and (i != 5 or stage() == 3)
		"l":
			return count[i] > 0 and level[i] < MAX_LEVEL and ready(i)
		"g": # nur, wenn es überhaupt Truppen mit diesem Geschmack gibt
			return neues >= 1 and player_level >= Karten.G_AB and not gewuerze[i] and open_troops.any(Karten.schmeckt.bind(i / 2))
		"p":
			return neues >= 2 and player_level >= Karten.P_AB and not handel_[i] and _handel_geht(i)
		"m":
			return neues >= 3 and player_level >= Karten.M_AB and meister < 0 and not (i == Karten.GEISTERSTUNDE and handel(Karten.KUECHE)) \
				and not (i == Karten.BUFFET and pot == K_FONDUE)
	return stat[i] < MAX_STAT and not (i == TEMPO and meister == Karten.DICKSCHAEDEL)

## Manches schließt sich aus.
func _handel_geht(i: int) -> bool:
	match i:
		Karten.PERSONAL:
			return not handel(Karten.KUECHE) and meister != Karten.GEISTERSTUNDE
		Karten.KUECHE:
			return not handel(Karten.PERSONAL) and meister != Karten.GEISTERSTUNDE
		Karten.KOST:
			return not handel(Karten.GEPAECK)
		Karten.GEPAECK:
			return not handel(Karten.KOST)
		Karten.BESETZUNG: # der letzte freie Platz geht weg, eine Art aber nie
			return kinds() < max_kinds()
	return true

func has(find: int) -> bool:
	return finds.has(find)

func kinds() -> int:
	var n := 0
	for c in count:
		n += 1 if c > 0 else 0
	return n

func _weight(id: String) -> float:
	return _basis(id) * _zug(id)

## Was auf dem Merkzettel steht oder mit der Truppe zusammenspielt, liegt öfter aus.
func _zug(id: String) -> float:
	if rezept.has(id):
		return REZEPT_KARTE if Karten.eigen(id) else (REZEPT_ART if count[num(id)] == 0 else 1.0)
	return DUO_ZUG if id[0] == "t" and count[num(id)] == 0 and not Duo.neu(self, num(id)).is_empty() else 1.0

func _basis(id: String) -> float:
	if id[0] == "l":
		return LEVEL_WEIGHT
	if id[0] == "f":
		return MIX_WEIGHT
	if id[0] == "t" and count[num(id)] == 0:
		return NEW_WEIGHT / maxi(1, count.slice(0, KINDS).count(0) - merged.size() - (KINDS - open_troops.size()))
	match id[0]:
		"s":
			return Karten.S_GEWICHT if neues > 0 else 1.0
		"g":
			return Karten.G_GEWICHT / _so_viele("g", Karten.GEWUERZE.size())
		"p":
			return Karten.P_GEWICHT / _so_viele("p", Karten.HANDEL.size())
		"m":
			return Karten.M_GEWICHT / _so_viele("m", Karten.MEISTER.size())
	return 1.0

func _so_viele(sort: String, n: int) -> int:
	if not sorten.has(sort):
		sorten[sort] = maxi(1, range(n).filter(func(i: int) -> bool: return available("%s%d" % [sort, i])).size())
	return sorten[sort]

## Fehlende Werte für die nächste Stufe, [0, 0, 0] = bereit.
func missing(i: int) -> Array[int]:
	var m: Array[int] = [0, 0, 0]
	if level[i] < MAX_LEVEL:
		for k in 3:
			m[k] = maxi(0, NEEDS[i][level[i] - 1][k] - stat[k])
	return m

func ready(i: int) -> bool:
	return missing(i).max() == 0

func raging(i: int) -> bool:
	return level[i] >= MAX_LEVEL

static func all_cards() -> Array[String]:
	var out: Array[String] = []
	for i in KINDS:
		out.append("t%d" % i)
		out.append("l%d" % i)
	for i in 4:
		out.append("s%d" % i)
	for i in MIX.size():
		out.append("f%d" % i)
	out.append_array(Karten.alle())
	return out

## Was eine andere Welt anders macht, siehe western.gd.
func deck() -> Array[String]:
	return all_cards()

func wave_name(k: int) -> String:
	return W_NAMES[k]

## Wie heißt Welle w, und was rät man dagegen? Der neue Kampf weiß mehr als nur die Sorte.
func wave_title(w: int) -> String:
	return wave_name(wave_kinds[w])

func wave_rat(w: int) -> String:
	return wave_tip(wave_kinds[w])

func wave_tip(_k: int) -> String:
	return "" # Welt 1: siehe W_TEXT in hud.gd

func enemy_name(k: int) -> String:
	return E_NAMES[k]

func place_name(k: int) -> String:
	return O_NAMES[k]

## XP für einen besiegten Gegner.
func worth(k: int) -> int:
	return E_ESS[k]

func last_wave() -> int:
	return WAVES

## Kürzel der Welt für Spielstand und Aufgaben. Bosse in der Reihenfolge, in der sie kommen.
## Wo diese Art in dieser Welt kämpft, steht auf ihrer ersten Karte
func wo(_i: int) -> String:
	return ""

func welt() -> String:
	return "suppe"

func boss_kinds() -> Array[int]:
	return [BOSS, DECKEL, SCHLEMMER]

## Meldung und Ton zu einem Ereignis, das es nur in einer anderen Welt gibt.
func headline(_ev: Dictionary) -> Array:
	return []

func win_text() -> String:
	return "Geschafft! Alle drei Bosse sind weg." if bosses >= 3 else "Rechtzeitig aufgehört."

## Überschrift und Text einer Karte, die es nur dort gibt.
func extra_card(_id: String) -> Array:
	return ["", ""]

## Zusätzliche Zeile unter dem Zustand des Kessels.
func extra_line() -> String:
	return ""

## Level-up: hält an und zieht vier verschiedene Karten.
func _offer() -> void:
	player_level += 1
	level_times.append(time)
	drive = _drive()
	last_at = next_at
	next_at += _gap(player_level - 1)
	_deal()

## Andere Karten ziehen, begrenzt je Run. Die vorgemerkte bleibt liegen.
func can_redeal() -> bool:
	return redeals > 0 and paused and not over and not decision

func redeal() -> bool:
	if not can_redeal():
		return false
	redeals -= 1
	_deal()
	return true

## Eine Karte vormerken oder wieder loslassen. Sie nimmt beim nächsten Mal einer neuen den Platz weg.
func pin(id: String) -> bool:
	if not can_take(id):
		return false
	pinned = "" if pinned == id else id
	return true

func _hand_size() -> int:
	var n := CARDS + (1 if has(KARTE5) else 0) - (1 if pot == K_SUPPE else 0) - (1 if stufe >= V_ZENSUR else 0)
	if relic(R_KARTEN) and player_level <= 3 or relic(R_HUNGER) and skipped_last:
		n += 1
	if meister == Karten.FASTENKUR:
		n -= 1
	return clampi(n, 2, CARDS + 1)

func _deal() -> void:
	offer = []
	sorten.clear()
	var pool: Array[String] = []
	for id in deck():
		if available(id):
			pool.append(id)
	if pool.has(pinned):
		offer.append(pinned)
		pool.erase(pinned)
	else:
		pinned = ""
	if bosses > 0 and not meister_gezeigt: # nach dem ersten Boss liegt sicher eine Meisterkarte dabei
		_sure("m", pool)
	if relic(R_GOLD):
		_sure("f", pool)
	if relic(R_BEREIT):
		_sure("l", pool)
	while offer.size() < _hand_size() and not pool.is_empty():
		var sum := 0.0
		for id in pool:
			sum += _weight(id)
		var r := card_rng.randf() * sum
		var pick := pool.size() - 1
		for i in pool.size():
			r -= _weight(pool[i])
			if r < 0.0:
				pick = i
				break
		offer.append(pool[pick])
		pool.remove_at(pick)
	paused = not offer.is_empty()

## Legt eine Karte dieser Sorte fest ins Angebot, wenn es eine gibt.
func _sure(sort: String, pool: Array[String]) -> void:
	var c := pool.filter(func(id: String) -> bool: return id[0] == sort)
	if not c.is_empty() and offer.size() < _hand_size():
		var id: String = c[card_rng.randi_range(0, c.size() - 1)]
		offer.append(id)
		pool.erase(id)

func can_take(id: String) -> bool:
	return paused and not over and not decision and offer.has(id)

func take(id: String) -> bool:
	if not can_take(id):
		return false
	taken += 1
	skip_row = 0
	meister_gezeigt = bosses > 0
	if pinned == id:
		pinned = ""
	skipped_last = false
	var i := num(id)
	var times := card_times()
	sud = 0
	_learn(id[0], i)
	for n in times - 1:
		if id[0] != "f" and available(id): # was nicht mehr passt, verdampft
			_learn(id[0], i)
	if has(RABATT) and taken % 5 == 0 and id[0] != "f" and available(id):
		_learn(id[0], i)
	_refresh_hp()
	kinds_max = maxi(kinds_max, kinds())
	paused = false
	_boil()
	if will_bang():
		_bang()
	elif pot == K_DRUCK:
		druck += 1
	_noch_eine()
	return true

## Tauschgeschäft "Anschreiben lassen": gleich noch einmal wählen
func _noch_eine() -> void:
	if extra_picks > 0:
		extra_picks -= 1
		_deal()

## Schnellkochtopf: Es fliegt alles weg, auch ein Stück von ihm.
func _bang() -> void:
	druck = 0
	hp = maxf(minf(hp, max_hp * 0.05), hp - max_hp * DRUCK_HURT)
	_spots()
	_blast(kp, 9.0, M_DMG * _dps_grow() * DRUCK_BLAST, SRC_KESSEL)
	if not lid_on():
		_spit([8, 0, 0, 0])
	if record_events:
		events.append({"e": "vent"})

func _learn(sort: String, i: int) -> void:
	match sort:
		"t":
			count[i] += 1
			_add_troop(i)
		"l":
			level[i] += 1
			_encore(i)
		"s":
			stat[i] += 1
		"f":
			_fuse(i)
		"g":
			gewuerze[i] = true
		"p":
			handel_[i] = true
			match i:
				Karten.LIMIT:
					max_hp *= 0.7
					hp = minf(hp, max_hp)
				Karten.PUMP:
					xp_bonus -= 0.2
					extra_picks += 2
				Karten.LOCKSTOFF:
					xp_bonus += 0.15
		"m":
			meister = i
			if i == Karten.HAUPTROLLE:
				star = beste_art()
			_taste()
	_schmecken()

## Merkt sich, welche Geschmäcker in welchem Schaden stecken. Alle Mischungen teilen sich eine Quelle.
func _schmecken() -> void:
	schmeckt_src[SRC_MIX] = 0
	for k in ALL_KINDS:
		var bits := 0
		for g in 6:
			bits |= 1 << g if Karten.schmeckt(k, g) else 0
		if k < KINDS:
			schmeckt_src[k + 1] = bits
		elif count[k] > 0:
			schmeckt_src[SRC_MIX] |= bits

## Relikt "Applaus": Wer ausrastet, bringt gleich noch mehr von seiner Art mit.
func _encore(i: int) -> void:
	if relic(R_APPLAUS) and raging(i):
		count[i] += 1
		_add_troop(i)

## Beide Truppen springen in den Kessel, heraus kommt eine einzige, viel stärkere.
func _fuse(i: int) -> void:
	var might := 0.0
	var k := KNOCHEN + i
	for part: int in MIX[i]:
		might += count[part]
		star = k if star == part else star
		count[part] = 0
		merged.append(part)
		for u in troops:
			if u.kind == part:
				u.gone = true
	power[i] = might
	troops = _living(troops)
	count[k] = 1
	mixes.append(i)
	_add_troop(k)
	if record_events:
		events.append({"e": "fuse", "kind": k})

## Zählt die Geschmäcker neu. Eine Mischung schmeckt weiter nach allem, was in ihr steckt.
func _taste() -> void:
	var before := aroma.duplicate()
	aroma.assign(prise)
	for k in KINDS:
		if count[k] > 0 or merged.has(k):
			for g: int in Geschmack.VON[k]:
				aroma[g] += 1
	if meister == Karten.VERSTAERKER:
		for g in Geschmack.ANZAHL:
			aroma[g] += 1 if aroma[g] >= 2 else 0
	_tongue()
	for i in Duo.ANZAHL:
		var an := DUOS > 0.0 and dabei(Duo.PAARE[i][0]) and dabei(Duo.PAARE[i][1])
		if an and not duos[i] and record_events:
			events.append({"e": "duo", "i": i})
		duos[i] = an
	if record_events:
		for g in Geschmack.ANZAHL:
			if Geschmack.stufe(aroma[g]) > Geschmack.stufe(before[g]):
				events.append({"e": "combo", "g": g, "stufe": Geschmack.stufe(aroma[g])})

## Gehört diese Art zur Truppe, auch als Teil einer Mischung?
func dabei(k: int) -> bool:
	return count[k] > 0 or merged.has(k)

## Erreichte Stufe eines Geschmacks: 0, oder 1 bis 3 ab zwei, drei und vier Arten.
func combo(g: int) -> int:
	return Geschmack.stufe(aroma[g]) if COMBOS > 0.0 else 0

## Geschmäcker, die diese Karte weiterbringt: nur bei Arten, die noch nicht dabei sind.
func new_taste(id: String) -> Array:
	return Geschmack.VON[num(id)] if id[0] == "t" and count[num(id)] == 0 else []

## Welche wirksamen Geschmäcker in jeder Schadensquelle stecken, als Bits. Nur Arten mit erreichter Stufe.
func _tongue() -> void:
	zunge.fill(0)
	for k in KINDS:
		var bits := 0
		for g: int in Geschmack.VON[k]:
			if combo(g) > 0:
				bits |= 1 << g
		if count[k] > 0:
			zunge[SRC_SKELETT + k] = bits
		elif merged.has(k):
			zunge[SRC_MIX] |= bits

func _refresh_hp() -> void:
	for u in troops:
		var m := _troop_hp(u.kind)
		if m != u.max_hp:
			u.hp += m - u.max_hp
			u.max_hp = m

## Nichts nehmen: jetzt schwächer, dafür bis zum Ende des Runs mehr XP.
func keep() -> void:
	if paused and not over and not decision:
		kept += 1
		skip_row += 1
		skip_best = maxi(skip_best, skip_row)
		skipped_last = true
		if relic(R_KUR):
			hp = minf(max_hp, hp + max_hp * 0.1)
		xp_bonus += skip_gain()
		sud = mini(sud + 1, SUD.size() - 1)
		druck = maxi(0, druck - 2)
		meister_gezeigt = bosses > 0
		if meister == Karten.FASTENKUR:
			_refresh_hp()
		paused = false
		_boil()
		_noch_eine()

func _might(k: int) -> float:
	return 1.0 if k < KINDS else (0.9 if k == KNOCHEN else 0.6) + 0.4 * power[k - KNOCHEN]

func _troop_hp(k: int) -> float:
	return T_HP[k] * (1.0 + LEVEL_BONUS * (level[k] - 1)) * _might(k) * (1.0 + 0.25 * stat[ZAEH]) * (1.0 + variety()) * _all_up() * (2.0 if handel_[Karten.KOST] else 1.0) * (0.5 if handel_[Karten.GEPAECK] else 1.0) * (HERZ_LEBEN if combo(Geschmack.HERZHAFT) >= 2 and schmeckt(k, Geschmack.HERZHAFT) else 1.0)

func _troop_dmg(k: int) -> float:
	return T_DMG[k] * (1.0 + LEVEL_BONUS * (level[k] - 1)) * _might(k) * POWER * (1.0 + 0.2 * _kraft()) * (1.0 + variety()) * _all_up() * _dmg_up(k) * (Kesselkunst.satt(self) if satt_art[k] > time else 1.0)

func _kraft() -> int:
	return stat[KRAFT] + (stat[ZAEH] if meister == Karten.DICKSCHAEDEL else 0)

## Was Karten an Schaden und Leben aller Truppen ändern
func _all_up() -> float:
	var f := 1.0
	if handel_[Karten.PERSONAL]:
		f *= 1.3
	if handel_[Karten.BESETZUNG]:
		f *= 1.3
	if meister == Karten.BUFFET:
		f *= 1.0 + 0.06 * (kinds() + mixes.size())
	elif meister == Karten.FASTENKUR:
		f *= 1.0 + 0.05 * kept
	return f

func _dmg_up(k: int) -> float:
	var f := (1.4 if handel_[Karten.LIMIT] else 1.0) * (0.8 if handel_[Karten.KUECHE] else 1.0) * (0.8 if meister == Karten.VERSTAERKER else 1.0)
	if meister == Karten.HAUPTROLLE:
		f *= 2.0 if k == star else 0.5
	return f

## Der Gegenwert zur schnelleren Musik: Kessel, Beschwören und Truppen ziehen mit an. Gegner nicht.
func _drive() -> float:
	return Schwung.faktor(player_level)

func _haste() -> float:
	return drive * (1.0 + 0.15 * stat[TEMPO]) * (0.8 if handel_[Karten.KOST] else 1.0) * (1.0 + rausch)

func _respawn(base: float) -> float:
	return base * (0.4 if has(UNRUHE) else 1.0) * (0.33 if handel_[Karten.GEPAECK] else 1.0)

func _dps_grow() -> float:
	return (1.0 + K_GROW * (player_level - 1)) * (1.0 + 0.2 * _kraft())

## Der Kessel lernt eine Art oder bekommt mehr davon: Die Neuen springen sofort heraus.
func _add_troop(k: int) -> void:
	_taste()
	for i in figuren(k):
		_add_body(k, (count[k] - 1) * figuren(k) + i, i == 0)

func _add_body(k: int, slot: int, first := false) -> void:
	var u := Unit.new()
	u.id = next_id
	next_id += 1
	u.kind = k
	u.slot = slot
	u.angle = u.slot * 2.4 + k * 0.8
	u.max_hp = _troop_hp(k)
	troops.append(u)
	_arrive(u, first)

## So viele Figuren bringt eine Karte dieser Art
func figuren(k: int) -> int:
	return BODIES[k]

func art_name(k: int) -> String:
	return T_NAMES[k]

## So viele Figuren dieser Art gehören gerade zur Truppe, mit so vielen Karten.
func bodies(k: int, cards: int) -> int:
	return cards * figuren(k) + (1 if k == SKELETT and relic(R_VORSPEISE) and cards > 0 else 0)

func _arrive(u: Unit, first := false) -> void:
	u.hp = u.max_hp
	u.dead = 0.0
	u.target = null
	u.cd = 0.3
	u.home = 2.2
	u.sprung = 0
	u.hold = 0.0
	u.goal = _post(u)
	if u.kind in [SCHLEIM, VULKAN, SPOREN]:
		u.cd = 1.2 + 0.4 * u.slot
	elif u.kind == MOPS: # nicht alle auf einmal
		u.cd = 0.4 + 0.45 * (u.slot % 5)
	u.vel = (u.goal - kp).normalized() * T_SPEED[u.kind]
	_fling(u, kp, u.goal, 0.9)
	if record_events:
		events.append({"e": "hero" if first else "rise", "id": u.id, "pos": u.goal, "kind": u.kind, "from": kp})

## Wirft eine Figur im Bogen von a nach b. Solange sie fliegt, nimmt sie nicht am Kampf teil.
func _fling(u: Unit, a: Vector2, b: Vector2, dur: float) -> void:
	u.from = a
	u.goal = b
	u.air = dur
	u.air_t = dur
	u.pos = a
	u.prev = a

## Revier jeder Truppe, immer bezogen auf den Kessel.
func _post(u: Unit) -> Vector2:
	match u.kind:
		SKELETT: # Vorhut: die ersten gehen voraus oder an den Ort, die anderen sichern die Seiten und hinten
			var side := u.slot % 4
			if side == 0:
				var d := (boss.pos if flucht != Flucht.GEHT and boss != null and boss.lit else place) - kp
				if d.length() < 13.0:
					return kp + d.normalized().rotated(0.25 * (u.slot / 4)) * maxf(4.0, d.length() - 2.0)
				return kp + Vector2.from_angle(heading + 0.5 * sin(time * 0.3) + 0.3 * (u.slot / 4)) * 9.0
			return kp + Vector2.from_angle(heading + [0.0, 1.5, -1.5, PI][side] + 0.35 * (u.slot / 4) + 0.3 * sin(time * 0.21 + u.slot)) * (7.5 + 0.8 * (u.slot / 4))
		SCHLEIM, VULKAN, SPOREN:
			return kp + Vector2.from_angle(heading + PI + u.slot * 1.3 - 0.6) * 3.2
		GOLEM, KNOCHEN:
			if lid_on():
				return kp + Vector2.from_angle(u.slot * 1.6 + 0.8) * 2.5
			return u.goal if u.hold > 0.0 else _threat_point(5.5 + 1.2 * (u.slot % 2), u.slot * 1.7)
		KRAKE, STRUDEL:
			if lid_on():
				return kp + Vector2.from_angle(u.slot * 1.9 + 0.4) * 3.0
			return _threat_point(6.0 + 1.2 * (u.slot % 2), u.slot * 1.7)
		HASE:
			return _threat_point(3.6, u.slot * 1.3)
		PILZ:
			if lid_on():
				return kp + Vector2.from_angle(u.slot * 1.6) * 3.6
			return kp + Vector2.from_angle(heading + (0.55 if u.slot % 2 else -0.55) + rng.randf_range(-0.25, 0.25)) * (10.0 + 2.5 * (u.slot / 2))
	return kp + Vector2.from_angle(u.angle) * 4.5

## Punkt zwischen dem Kessel und dem größten Andrang.
func _threat_point(r: float, turn: float) -> Vector2:
	var sum := Vector2.ZERO
	for e in enemies:
		var d := e.pos - kp
		var l := d.length()
		if l < 18.0 and l > 0.1 and e.kind != NEST:
			sum += d / l * (18.0 - l) * (3.0 if e.kind == KOLOSS else 1.0)
	var a := sum.angle() + (turn if turn < 0.1 else (0.9 if int(turn * 10) % 2 else -0.9)) if sum.length() > 4.0 else heading + turn
	return kp + Vector2.from_angle(a) * r + Vector2.from_angle(heading) * WALK_SPEED * pace_now * drive * 5.0

# ---------------------------------------------------------------- Ablauf

func step() -> void:
	if paused or over:
		return
	tick += 1
	time += TICK
	for u in troops:
		u.prev = u.pos
	for u in minions:
		u.prev = u.pos
	for e in enemies:
		e.prev = e.pos
	kp_prev = kp
	if stufe >= V_ZUGABE:
		_late_show()
	_walk()
	_spawning()
	_packs()
	_our_turn()
	_hits()
	_eggs()
	_kettle()
	for u in troops:
		_troop(u)
	for u in minions:
		if not u.gone:
			_minion(u)
	Skill.takt(self)
	if tick % 5 == 0:
		_status()
	if tick % 2 == 0:
		_grid()
	golems.clear()
	for u in troops:
		if (u.kind == GOLEM or u.kind == KNOCHEN) and u.dead <= 0.0 and u.air <= 0.0:
			golems.append(u)
	_foes_turn()
	for e in enemies:
		if not e.gone:
			wer = e.frage
			_enemy(e)
	if over:
		return
	if tick % 3 == 0:
		_separate(enemies)
		_separate(minions)
	enemies = _living(enemies)
	minions = _living(minions)
	hp = minf(max_hp, hp + K_REGEN[stage()] * TICK * (REST_REGEN if wave_kinds[wave] == W_RUHE else 1.0))
	press *= 0.99
	rausch *= 0.98
	frozen -= TICK
	crowd_max = maxi(crowd_max, enemies.size())
	for i in recent_hurt.size():
		recent_hurt[i] *= 0.997
	for i in recent_frage.size():
		recent_frage[i] *= 0.997
	if boss != null and boss.gone:
		_boss_down()
		return
	wave_left -= TICK
	if wave_left <= 0.0 and boss == null:
		wave += 1
		_notieren()
		if wave >= wave_kinds.size() - 1:
			_plan_waves()
		wave_left = wave_len()
		sides_cd = 4.0
		if record_events:
			events.append({"e": "wave"})
		if is_boss_wave():
			_boss_place()
		elif W_PLACE.has(wave_kinds[wave]) and halt <= 0.0 and prize == null:
			_next_place()
	if earned >= next_at and not karte_wartet():
		_offer()

## Der neue Kampf lässt den großen Moment erst ausklingen, bevor Karten ihn verdecken.
func karte_wartet() -> bool:
	return false

## Ab hier handeln Kessel und Truppen. Welt 3 zeigt ihnen nur, was im Licht steht.
func _our_turn() -> void:
	_spots()

## Ab hier die Gegner.
func _foes_turn() -> void:
	pass

## Der Boss wartet an einem eigenen Ort, dort bleibt der Kessel bis zum Ende des Kampfs.
func _boss_place() -> void:
	var dir := Vector2.from_angle(heading)
	prize = null
	halt = 0.0
	place = kp + dir * 13.0
	place_kind = ORT_BOSS
	boss = _spawn([BOSS, DECKEL, SCHLEMMER][wave_kinds[wave] - 4], place + dir * 8.0)
	boss.max_hp = difficulty * BOSS_HP[wave_kinds[wave] - 4] * (1.0 + bosses / 3) * boss_mul()
	boss.hp = boss.max_hp
	_boss_guards()
	stolen = 0.0
	boss_times.append(time)

## Ab der Spätvorstellung kommt kein Boss mehr allein.
func _boss_guards() -> void:
	boss_mad = false
	if stufe >= V_WACHEN:
		var p := _new_pack(boss.pos, 1)
		p.patience = 6.0
		for i in 6:
			_spawn(KOLOSS if i < 2 else SCHLAEGER, p.pos, p)

## Zugabe und die Wut der Bosse, siehe V_ZUGABE und V_FINALE.
func _late_show() -> void:
	for c: Array in comeback:
		if enemies.size() < MAX_ENEMIES:
			var e := _spawn(c[0], c[1])
			e.max_hp *= 0.6
			e.hp = e.max_hp
			e.encore = true
	comeback.clear()
	if stufe >= V_FINALE and boss != null and not boss_mad and boss.hp < boss.max_hp * 0.5:
		boss_mad = true
		_from_sides(4)
		if record_events:
			events.append({"e": "mad", "kind": boss.kind})

func _boss_down() -> void:
	boss_log.append({"count": count.duplicate(), "merged": merged.duplicate(), "life": hp / max_hp})
	if relic(R_SNACK):
		hp = minf(max_hp, hp + max_hp * 0.25)
	bosses += 1
	redeals += 1
	boss_times.append(time)
	earned += stolen * 0.6 # das meiste kommt zurück
	_open_chest(boss.pos, 2)
	boss = null
	Flucht.ruhe(self)
	wave_left = 6.0
	halt = 3.0
	decision = true
	paused = true

## Sitzt der Deckel gerade auf dem Kessel?
func lid_on() -> bool:
	return boss != null and not boss.gone and boss.kind == DECKEL and boss.look == 1

## Räumt Gefallene weg und löst ihre Verweise, sonst halten sie sich gegenseitig im Speicher.
static func _living(list: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in list:
		if u.gone:
			u.target = null
			u.lead = null
		else:
			out.append(u)
	return out

## Der Kessel zieht in Schlangenlinien von Ort zu Ort, mal schneller, mal langsamer.
## Der Weg hängt nur vom Seed ab, nie von den Gegnern. Einzige Ausnahme: Vor Bossen läuft er weg, siehe flucht.gd.
func _walk() -> void:
	if boss == null:
		Flucht.ruhe(self)
	elif Flucht.AN and Flucht.lauf(self):
		return
	if place_kind < 0:
		_next_place()
	if halt > 0.0:
		halt -= TICK
		if prize != null and prize.gone: # erledigt, gleich geht es weiter
			prize = null
			halt = minf(halt, 3.0)
		if halt <= 0.0:
			prize = null
			_next_place()
	var d := place.distance_to(kp)
	var want := 0.0
	if halt <= 0.0:
		want = (1.0 + 0.45 * sin(time * 0.13 + seed_value))
		if d < STOP_AT + 3.0:
			want = minf(want, 0.35 + (d - STOP_AT) * 0.2)
	pace_now = move_toward(pace_now, want, 0.6 * TICK)
	if halt <= 0.0:
		var weave := 0.95 * sin(time * 0.23 + seed_value * 1.7) * clampf((d - 7.0) / 8.0, 0.0, 1.0)
		heading = rotate_toward(heading, (place - kp).angle() + weave, 0.5 * TICK)
		if d < STOP_AT:
			_arrive_at()
	kp += Vector2.from_angle(heading) * WALK_SPEED * pace_now * drive * TICK

## Jagt ihn der Boss gerade?
func _boss_wach() -> bool:
	return boss.emerge <= 0.0

## Eine Welt darf den Fluchtweg umbiegen.
func _fluchtweg(d: Vector2) -> Vector2:
	return d

func _next_place() -> void:
	var themed := W_PLACE.has(wave_kinds[wave])
	if themed:
		place_kind = W_PLACE[wave_kinds[wave]]
	else:
		if bag.is_empty():
			bag = [ORT_NEST, ORT_GOLD, ORT_FRIEDHOF, ORT_UMZINGELT]
		place_kind = bag.pop_at(rng.randi_range(0, bag.size() - 1)) if time > 1.0 else bag.pop_at(ORT_FRIEDHOF) # der erste Halt hilft dir
	# Neue Richtung: deutlich anders als bisher, aber nie genau zurück
	place = kp + Vector2.from_angle(heading + rng.randf_range(0.35, 1.7) * (1.0 if rng.randf() < 0.5 else -1.0)) * (rng.randf_range(14.0, 18.0) if themed else rng.randf_range(20.0, 30.0))
	match place_kind:
		ORT_NEST:
			prize = _spawn(NEST, place)
			prize.cd = 8.0
			_kommt(_guards(4), true)
		ORT_GOLD:
			var p := _guards(5 + int(_tier()))
			p.kind = LAGER
			var c := _spawn(SCHLAEGER, place, p)
			c.off = Vector2(1.2, 0.0)
			c.chest = true
			c.max_hp *= 7.0
			c.hp = c.max_hp
			prize = c
			_kommt(p, true)
			if record_events:
				events.append({"e": "camp", "pos": place})
		ORT_FRIEDHOF:
			var g := Grave.new()
			g.id = next_id
			next_id += 1
			g.pos = place
			graves.append(g)

func _guards(n: int) -> Pack:
	var p := _new_pack(place, rng.randi_range(0, 2))
	p.patience = 14.0
	for i in n:
		var e := _spawn(WERFER if i % 4 == 3 else SCHLAEGER, place, p)
		e.off = Vector2.from_angle(i * TAU / n) * 2.8
		e.pos = place + e.off
		e.prev = e.pos
	return p

func _arrive_at() -> void:
	halt = O_STAY[place_kind]
	if prize != null and prize.gone:
		prize = null
		halt = 3.0
	if record_events:
		events.append({"e": "place", "kind": place_kind})
	match place_kind:
		ORT_FRIEDHOF: # Der Kessel weckt die Toten, dafür kommen von zwei Seiten Gegner
			for g in graves:
				if g.wake <= 0.0 and g.pos == place:
					g.wake = time
					if record_events:
						events.append({"e": "grave", "pos": g.pos})
					for i in 5 + 2 * stage():
						_raise(g.pos + Vector2.from_angle(i * 2.4) * 0.75 * sqrt(i + 0.5), SCHLAEGER, SRC_KESSEL, i * 0.12)
			_from_sides(2)
		ORT_UMZINGELT:
			_from_sides(4)

## Kleine Trupps, gleichmäßig rings um den Kessel
func _from_sides(sides: int) -> void:
	var a := rng.randf() * TAU
	for i in sides:
		if enemies.size() + 4 > MAX_ENEMIES:
			return
		var p := _new_pack(kp + Vector2.from_angle(a + i * TAU / sides) * 14.0, i % 3)
		p.patience = 2.0 + i * 3.0
		for j in 3 + int(_tier() * 0.4):
			_spawn(SCHLAEGER if j % 4 != 3 else WERFER, p.pos, p)
		_kommt(p)

## Härte der Welle, 0 am Anfang bis 5 beim Boss.
func _tier() -> float:
	return wave * 5.0 / (WAVES - 1.0)

func _hp_grow() -> float:
	var t := _tier()
	return (1.0 + t * (HP_A + t * (HP_B + t * HP_C))) * (1.0 + FRUEH * maxf(0.0, 1.0 - t / 2.5)) * pow(ENDLESS_HP, _late())

## Wellen nach dem dritten Boss. Jede davon macht alles deutlich härter, damit auch der stärkste Run ein Ende findet.
func _late() -> int:
	return maxi(0, wave - WAVES + 1)

func _spawning() -> void:
	var k := wave_kinds[wave]
	var progress := 1.0 - maxf(wave_left, 0.0) / wave_len()
	var rate := (STUFE_RATE if stufe >= V_TRUPPS else 1.0) * (0.8 + 0.16 * _tier()) * W_RATE[k] * (0.7 + 0.6 * progress) * SPAWN_MUL
	rate *= clampf(0.62 + 0.38 * time / EASE_IN, 0.0, 1.0) # sanfter Einstieg
	if handel_[Karten.LOCKSTOFF]:
		rate *= 1.25
	if W_SIDES.has(k):
		sides_cd -= TICK
		if sides_cd <= 0.0:
			sides_cd = W_SIDES[k]
			_from_sides(4)
	elif boss != null:
		sides_cd -= TICK
		if sides_cd <= 0.0:
			sides_cd = Fragen.GEFOLGE
			_trupp(fragen[wave], pack_size)
	if is_boss_wave() and wave_left < 0.0: # Boss lebt noch: Es wird immer enger.
		rate *= 1.0 - wave_left / 60.0
	spawn_acc += rate * TICK
	if spawn_acc >= pack_size: # Gegner kommen in Begegnungen, nicht einzeln
		if enemies.size() + pack_size > MAX_ENEMIES:
			spawn_acc = pack_size
			return
		spawn_acc -= pack_size
		var q := fragen[wave]
		var pur := Fragen.WELLE.has(k) # sonst stellt nur ein Teil der Trupps die Frage
		_trupp(q if pur or rng.randf() < Fragen.ANTEIL else -1, pack_size)
		pack_size = rng.randi_range(3, 5) + int(_tier() * 0.6) + (2 if k == 1 else 0) + (2 if stufe >= V_TRUPPS else 0)
		if next_kind == HINTERHALT:
			pack_size += 4

## Ein Trupp, der eine Frage stellt (q >= 0) oder einfach zur laufenden Welle gehört.
func _trupp(q: int, n: int) -> void:
	var before := pack_size
	pack_size = n
	if q == Fragen.SCHWARM:
		pack_size = roundi(n * Fragen.SCHWARM_MAL)
	pack_size = mini(pack_size, MAX_ENEMIES - enemies.size())
	if pack_size > 0:
		praegung = q
		_encounter(Fragen.WELLE[q] if q >= 0 else wave_kinds[wave])
		praegung = -1
	pack_size = before

## Macht aus einem gewöhnlichen Gegner einen, der eine Frage stellt.
func _praegen(e: Unit, q: int) -> void:
	match q:
		Fragen.SCHWARM:
			if e.kind != SCHLAEGER:
				return
			e.max_hp *= Fragen.SCHWARM_HP
			e.wert = 1.0 / Fragen.SCHWARM_MAL # sonst machen mehr Gegner den Run leichter
		Fragen.PANZER:
			if e.kind == WERFER:
				return
			e.max_hp *= Fragen.PANZER_HP
		Fragen.FERN:
			if e.kind != WERFER:
				return
		Fragen.SCHNELL:
			if e.kind != SCHLAEGER:
				return
			e.max_hp *= Fragen.SCHNELL_HP
	e.frage = q
	e.max_hp *= lerpf(1.0, Fragen.ZAEH, clampf(time / 700.0, 0.2, 1.0)) # am Anfang fragen sie noch freundlich
	e.hp = e.max_hp

func _encounter(w: int) -> void:
	var mix: Array = W_MIX[w]
	var kind := next_kind
	next_kind = [RUDEL, RUDEL, KOLONNE, KOLONNE, HINTERHALT, LAGER][rng.randi_range(0, 5)] if time > 60.0 else RUDEL
	var p := _new_pack(_spot(), rng.randi_range(0, 2))
	p.kind = kind
	match kind:
		KOLONNE: # zieht in langer Reihe quer über den Weg
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var ahead := Vector2.from_angle(heading)
			p.pos = kp + ahead * 13.0 + ahead.orthogonal() * side * 14.0
			p.goal = p.pos - ahead.orthogonal() * side * 34.0
			p.patience = rng.randf_range(9.0, 18.0)
		HINTERHALT: # bricht rings um den Kessel aus dem Boden
			p.pos = kp + Vector2.from_angle(heading) * 2.5
			p.goal = p.pos
			p.patience = 2.0
			p.style = rng.randi_range(0, 1)
		LAGER: # sitzt um ein Feuer, bis jemand zu nahe kommt
			p.goal = p.pos
			p.patience = 40.0
	p.start = p.pos
	for i in pack_size:
		var r := rng.randf()
		var what := SCHLAEGER if r < mix[0] else (WERFER if r < mix[0] + mix[1] else KOLOSS)
		if what == KOLOSS and rng.randf() > time / 600.0: # am Anfang nur wenige Kolosse
			what = SCHLAEGER
		var e := _spawn(what, p.pos, p)
		match kind:
			KOLONNE:
				e.off = (p.pos - p.goal).normalized() * i * 1.25
			HINTERHALT:
				e.off = Vector2.from_angle(i * TAU / pack_size) * 9.5
				e.emerge = 1.6
			LAGER:
				e.off = Vector2.from_angle(i * TAU / pack_size) * (1.7 + 0.1 * pack_size)
		if kind != RUDEL:
			e.pos = p.pos + e.off
			e.prev = e.pos
	if kind != HINTERHALT:
		_kommt(p)
	elif record_events:
		events.append({"e": "alarm", "pos": p.pos})

## Wo etwas Neues auftaucht: die Hälfte voraus, der Rest irgendwo ringsum.
func _spot() -> Vector2:
	return kp + Vector2.from_angle(heading + rng.randf_range(-1.2, 1.2) + (0.0 if rng.randf() < 0.5 else rng.randf_range(1.2, TAU - 1.2))) * rng.randf_range(14.0, 24.0)

## Die Mitte des Bildes, wie sie die Kamera der Welt wählt.
func _bildmitte() -> Vector2:
	return kp + Vector2.from_angle(heading) * 2.5 + Vector2(0, -1.6) # etwas darüber, sonst steckt der Kopf des Kessels hinter den Meldungen

## Liegt der Ort auch ganz herausgezoomt außerhalb des Bildes?
func _draussen(p: Vector2) -> bool:
	var d := p - _bildmitte()
	return d.y > BILD[0] or d.y < -BILD[1] or absf(d.x) > remap(d.y, BILD[0], -BILD[1], BILD[2], BILD[3])

## Der Punkt am Rand des weitesten Bildes, vom Kessel aus in Richtung p.
func _am_rand(p: Vector2) -> Vector2:
	var o := kp - _bildmitte()
	var d := (p - kp).normalized() if p.distance_squared_to(kp) > 0.01 else Vector2.RIGHT
	var weit := 200.0
	if d.y > 0.0:
		weit = (BILD[0] - o.y) / d.y
	elif d.y < 0.0:
		weit = (BILD[1] + o.y) / -d.y
	var schraeg := (BILD[3] - BILD[2]) / (BILD[0] + BILD[1]) # je Meter nach hinten sieht man seitlich so viel mehr
	for seite: float in [-1.0, 1.0]:
		var zu := d.x * seite + d.y * schraeg
		if zu > 0.0:
			weit = minf(weit, (BILD[2] + schraeg * (BILD[0] - o.y) - o.x * seite) / zu)
	return kp + d * maxf(weit, 0.0)

## Der Trupp steht schon da, wo er sich sammeln soll. Hier wird er vor den Bildrand gesetzt und läuft von dort herein.
func _kommt(p: Pack, fest := false) -> void:
	var weg := _am_rand(p.pos) - p.pos
	var alle_da: Array[Unit] = enemies.filter(func(e: Unit) -> bool: return e.pack == p)
	for i in 30: # weiter hinaus, bis auch der Letzte der Reihe draußen steht
		if alle_da.all(func(e: Unit) -> bool: return _draussen(e.pos + weg)):
			break
		weg += weg.normalized()
	p.kommt = ANLAUF
	var ids := {}
	p.fest = fest
	for e in alle_da:
		ids[e.id] = true
		e.wo = e.pos
		e.anlauf = ANLAUF
		e.pos += weg
		e.prev = e.pos
		e.emerge = minf(e.emerge, 0.1) # aus dem Boden muss er dort nicht
	if record_events:
		events = events.filter(func(ev: Dictionary) -> bool: return ev.e != "emerge" or not ids.has(ev.id))

func _laeuft_an(e: Unit) -> void:
	if e.pack == null or not e.pack.fest:
		e.wo += kp - kp_prev
	var zeit := TICK * (0.6 if e.slow_t > 0.0 else 1.0)
	e.pos += (e.wo - e.pos) * minf(1.0, zeit / e.anlauf)
	e.anlauf -= zeit

func _new_pack(at: Vector2, style: int) -> Pack:
	var p := Pack.new()
	p.pos = at
	p.start = at
	p.goal = at
	p.style = style
	p.spin = 1.0 if rng.randf() < 0.5 else -1.0
	p.patience = rng.randf_range(2.0, 12.0)
	packs.append(p)
	return p

func _packs() -> void:
	for p in packs:
		if p.kommt > 0.0:
			p.kommt -= TICK
			if not p.fest:
				var mit := kp - kp_prev
				p.pos += mit
				p.start += mit
				p.goal += mit
			if p.kommt <= 0.0 and p.kind == LAGER and not p.fest and p.n > 0 and record_events:
				events.append({"e": "camp", "pos": p.pos})
			continue
		if p.attack:
			continue
		var d := p.pos.distance_to(kp)
		p.pos = p.pos.move_toward(p.goal, (1.35 if p.kind == KOLONNE else 0.95) * TICK)
		if p.kind != LAGER and p.kind != HINTERHALT and p.pos.distance_squared_to(p.goal) < 0.3:
			p.goal = p.start + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 6.0)
		if d < 16.0:
			p.patience -= TICK
		if p.patience <= 0.0 or (d < 6.5 and p.kind != HINTERHALT) or p.lost * 2 > p.size:
			p.attack = true
			if record_events and p.n > 0:
				events.append({"e": "alarm", "pos": p.pos})
	if tick % 20 == 0:
		packs = packs.filter(func(p: Pack) -> bool: return p.n > 0)
		graves = graves.filter(func(g: Grave) -> bool: return g.pos.distance_squared_to(kp) < 2500.0)
		for e in enemies: # Was weit zurückliegt, bleibt zurück
			if not is_boss(e.kind) and e != prize and e.anlauf <= 0.0 and e.pos.distance_squared_to(kp) > 44.0 * 44.0 and _draussen(e.pos):
				e.gone = true
				if e.pack != null:
					e.pack.n -= 1

func _spawn(k: int, at: Vector2, p: Pack = null) -> Unit:
	var e := Unit.new()
	e.id = next_id
	next_id += 1
	e.kind = k
	e.angle = rng.randf() * TAU
	if p != null:
		e.pack = p
		p.n += 1
		p.size += 1
		e.off = Vector2.from_angle(p.size * 2.4) * 0.95 * sqrt(p.size - 1.0)
	e.pos = at + e.off
	e.prev = e.pos
	e.emerge = 1.0 + rng.randf() * 0.5
	e.max_hp = difficulty * E_HP[k] * _hp_grow() * tough()
	e.hp = e.max_hp
	e.cd = rng.randf() * 0.5
	if praegung >= 0 and k <= KOLOSS:
		_praegen(e, praegung)
	elif is_boss(k):
		e.frage = fragen[wave]
	enemies.append(e)
	if record_events:
		events.append({"e": "emerge", "pos": e.pos, "kind": k, "id": e.id})
	return e

func _nearest(p: Vector2, r: float) -> Unit:
	var best := -1
	var bd := r * r
	for i in spots.size():
		var d := p.distance_squared_to(spots[i])
		if d < bd:
			bd = d
			best = i
	return enemies[best] if best >= 0 else null

## Standorte aller Gegner am Stück, das macht die Suche nach dem nächsten viel schneller.
## Wer weg ist, steht unendlich weit weg. In `spots` gilt das auch für alle, die noch aufstehen.
func _spots() -> void:
	var n := enemies.size()
	spots.resize(n)
	crowd.resize(n)
	for i in n:
		var e := enemies[i]
		e.slot = i
		crowd[i] = Vector2.INF if e.gone else e.pos
		spots[i] = Vector2.INF if e.gone or e.emerge > 0.0 else e.pos

func _crowd(p: Vector2, r: float) -> int:
	var n := 0
	var rr := r * r
	for at in crowd:
		if at.distance_squared_to(p) < rr:
			n += 1
	return n

## Gegner mit den meisten Nachbarn, höchstens r vom Punkt entfernt.
func _densest(p: Vector2, r: float, not_this: Unit = null) -> Unit:
	if lid_on():
		return boss
	var best: Unit = null
	var bs := 0.0
	var step_by := maxi(1, enemies.size() / 9)
	for i in range(tick % step_by, enemies.size(), step_by):
		var e := enemies[i]
		if e.gone or e == not_this or e.emerge > 0.0:
			continue
		var d := e.pos.distance_to(p)
		if d < r:
			var s := _crowd(e.pos, 2.8) + (1.0 - d / r)
			if s > bs:
				bs = s
				best = e
	return best if best != null else _nearest(p, r)

# ---------------------------------------------------------------- Kessel und Diener

## Der Kessel kämpft nicht selbst. Er spuckt laufend Winzlinge aus und beschwört Gefallene neu.
func _kettle() -> void:
	kettle_cd -= TICK
	summon_cd -= TICK
	if lid_on(): # Deckel drauf, nichts kommt heraus
		return
	Kesselkunst.takt(self)
	if summon_cd <= 0.0 and not troops.is_empty():
		for i in troops.size(): # reihum, damit keine Art zu kurz kommt
			var j := (summon_turn + i) % troops.size()
			if troops[j].dead > 0.0 and troops[j].dead <= 0.011:
				summon_turn = j + 1
				summon_cd = SUMMON_EVERY / (1.0 + 0.35 * stat[GLUTHITZE]) * _hurry() / drive * (0.5 if handel_[Karten.GEPAECK] else 1.0)
				_arrive(troops[j])
				break
	if kettle_cd > 0.0:
		return
	kettle_cd = M_EVERY / (1.0 + 0.15 * stat[GLUTHITZE]) * _hurry() / drive
	squad += 1
	_spit([(M_BURST[0] + (2 if has(LOEFFEL) else 0)) * (2 if handel_[Karten.KUECHE] else 1), 0, 1 if relic(R_BROCKEN) and squad % 6 == 0 else 0, 0])

## Der Schnellkochtopf spuckt unter Druck alles schneller aus.
func _hurry() -> float:
	return DRUCK_WAIT[druck] if pot == K_DRUCK else 1.0

func _spit(mix: Array) -> void:
	if handel_[Karten.PERSONAL] or meister == Karten.GEISTERSTUNDE: # keine Winzlinge mehr
		return
	# Abwechselnd: ein Schwall stürmt los, der nächste schließt sich einem Anführer an.
	var lead: Unit = null
	if squad % 2 == 0:
		var c: Array[Unit] = []
		for u in troops:
			if u.kind in [SKELETT, GOLEM, FEUER] and u.dead <= 0.0:
				c.append(u)
		if not c.is_empty():
			lead = c[(squad / 2) % c.size()]
	var tg: Unit = null
	if lead == null:
		if boss != null and halt > 0.0 and squad % 4 == 1:
			tg = boss
		elif halt > 0.0 and prize != null and not prize.gone and squad % 4 == 1:
			tg = prize
		else:
			tg = _densest(kp, 17.0) if squad % 4 == 1 else _nearest(kp, 17.0)
	var dir := heading + squad * 2.4
	if lead != null:
		dir = (lead.pos - kp).angle()
	elif tg != null:
		dir = (tg.pos - kp).angle()
	var n: int = mix.reduce(func(x: int, y: int) -> int: return x + y)
	var i := 0
	for form in 4:
		for j: int in mix[form]:
			if minions.size() >= MAX_MINIONS:
				return
			var u := _new_minion(BLUBB, SRC_KESSEL, form)
			u.ttl = M_LIFE * (1.6 if has(LOEFFEL) else 1.0) * rng.randf_range(0.85, 1.15) * (1.4 if form == BROCKEN else 1.0)
			u.lead = lead if form != KRACHER else null
			u.target = tg
			u.slot = i
			var spread := (i - (n - 1) * 0.5) * 0.28
			_fling(u, kp, kp + Vector2.from_angle(dir + spread) * rng.randf_range(3.2, 5.0), 0.55 + 0.05 * i)
			i += 1
	if record_events:
		events.append({"e": "spit", "n": n})

func _new_minion(k: int, src: int, form := WINZLING) -> Unit:
	var u := Unit.new()
	u.id = next_id
	next_id += 1
	u.kind = k
	u.src = src
	u.angle = rng.randf() * TAU
	u.look = form
	u.max_hp = M_HP * _dps_grow() * (1.8 if k == DIENER else F_HP[form])
	u.hp = u.max_hp
	minions.append(u)
	if k == BLUBB:
		var n := 0
		for m in minions:
			n += 1 if m.kind == BLUBB and not m.gone else 0
		mini_max = maxi(mini_max, n)
	return u

## Ein besiegter Gegner steht für den Kessel wieder auf.
func _raise(at: Vector2, look: int, src: int, wait := 0.0) -> void:
	var have := 0
	for u in minions:
		have += 1 if u.kind == DIENER else 0
	if have >= (MAX_RAISED_CARD if gewuerze[Karten.KNOCHENMEHL] or meister == Karten.GEISTERSTUNDE else MAX_RAISED):
		return
	raised_max = maxi(raised_max, have + 1)
	var u := _new_minion(DIENER, src)
	u.look = look
	u.pos = at
	u.prev = at
	u.goal = at
	u.ttl = (19.5 if relic(R_ZOMBIE) else 13.0) * (FLUG_ZEIT if duos[Duo.SEELENFLUG] else 1.0)
	u.emerge = 0.9 + wait
	if record_events:
		events.append({"e": "raise", "pos": at})

func _minion(u: Unit) -> void:
	if u.air > 0.0:
		_glide(u)
		return
	if u.kind != DIENER or combo(Geschmack.SPUKIG) < 3 or u.burn > 0.0: # auf Stufe 3 bleiben Auferstandene
		u.ttl -= TICK
	if u.ttl <= 0.0:
		if u.kind == BLUBB and relic(R_KNALL):
			_blast(u.pos, 1.8, M_DMG * _dps_grow() * 1.0, SRC_KESSEL)
		if u.kind == DIENER and u.burn > 0.0:
			duo_jetzt = Duo.GEISTERFEUER
			_blast(u.pos, 2.6, u.burn / GEISTER_BRAND * GEISTER_KNALL, SRC_FEUER)
			duo_jetzt = -1
		_pop(u)
		return
	if u.emerge > 0.0:
		u.emerge -= TICK
		return
	u.cd -= TICK
	if u.boost > 0.0:
		u.boost -= TICK
		u.cd -= TICK * _rhythm()
	var form := u.look if u.kind == BLUBB else -1
	var fliegt := u.kind == DIENER and duos[Duo.SEELENFLUG]
	if fliegt:
		u.cd -= TICK * FLUG_TEMPO
	var sp := (T_SPEED[u.kind] if form < 0 else F_SPEED[form]) * (1.0 + 0.5 * (_haste() - 1.0))
	var leading := u.lead != null and u.lead.dead <= 0.0
	if (tick + u.id) % 6 == 0 or u.target == null or u.target.gone:
		if leading: # Gefolge bleibt bei seinem Anführer und beißt nur, was nahe kommt
			u.target = _nearest(u.lead.pos, 4.2)
		elif u.kind == DIENER: # Auferstandene kämpfen erst dort, wo sie aufstehen, dann ziehen sie mit
			u.target = _nearest(u.pos, 6.0)
		elif u.target == null or u.target.gone:
			u.target = _nearest(u.pos, 9.0)
	var tg := u.target
	if tg != null and not tg.gone:
		var reach := E_SIZE[tg.kind] + (5.2 if form == SPUCKER else (1.0 if form == BROCKEN else 0.65))
		var to := tg.pos - u.pos
		if to.length_squared() > reach * reach:
			# Schwärme laufen in Schlangenlinien und von der Seite an
			var weave := sin(time * 2.2 + u.angle) * (0.75 if to.length() > 3.0 else 0.2)
			_go(u, u.pos + to.rotated(weave), sp)
		elif u.cd <= 0.0:
			u.cd = 1.3 if form == BROCKEN else (1.0 if form == SPUCKER else 0.8)
			var d := M_DMG * _dps_grow() * (1.8 if form < 0 else F_DMG[form])
			if form < 0 and combo(Geschmack.SPUKIG) >= 2:
				d += difficulty * E_HP[mini(u.look, KOLOSS)] * _hp_grow() * SPUK_KRAFT
			if form < 0 and gewuerze[Karten.MUSKAT]:
				d *= Karten.MUSKAT_MAL
			if record_events:
				events.append({"e": "swing", "id": u.id})
			if has(GLUT):
				_ignite(tg, d * 0.4)
			if fliegt:
				var mehr := (_troop_dmg(KRAEHEN) if count[KRAEHEN] > 0 else _troop_dmg(GEIST)) * FLUG_HACKT
				d += mehr
				_gut(Duo.SEELENFLUG, tg, d, mehr / d)
			if u.burn > 0.0 and form < 0:
				_ignite(tg, u.burn)
			match form:
				SPUCKER:
					_shoot(u.pos, tg, d, u.src, 0.35)
				BROCKEN: # Faustschlag auf alles vor ihm
					for e in enemies:
						if not e.gone and e.pos.distance_squared_to(tg.pos) < 3.2:
							_hurt(e, d, u.src)
				KRACHER:
					_blast(u.pos, 2.2, d, u.src)
					u.gone = true
				_:
					_hurt(tg, d, u.src)
		return
	if leading: # Ring um den Anführer
		var a := u.slot * 2.4 + time * 0.5
		_go(u, u.lead.pos + Vector2.from_angle(a) * (1.5 + 0.12 * u.slot), sp)
	elif u.kind == DIENER:
		_go(u, kp + Vector2.from_angle(u.angle + time * 0.2) * 7.5, sp * 0.8)
	else:
		# Nichts zu tun: ausschwärmen und vorauslaufen statt hinterher
		var a := heading + sin(u.angle * 3.0 + time * 0.35) * 1.5
		_go(u, kp + Vector2.from_angle(a) * (7.0 + 3.0 * sin(u.angle * 5.0)), sp)

func _pop(u: Unit) -> void:
	u.gone = true
	if record_events:
		events.append({"e": "pop", "pos": u.pos, "kind": u.kind})

func _glide(u: Unit) -> void:
	u.air -= TICK
	u.pos = u.from.lerp(u.goal, clampf(1.0 - u.air / u.air_t, 0.0, 1.0))

## Bewegen, um den Kessel herum statt hindurch.
func _go(u: Unit, to: Vector2, speed: float) -> void:
	u.pos = u.pos.move_toward(to, speed * TICK)
	var d := u.pos - kp
	var l := d.length()
	if l < KETTLE_R + 0.2 and l > 0.01:
		u.pos = kp + (d / l * (KETTLE_R + 0.2)).rotated(0.08)

# ---------------------------------------------------------------- Treffer

## Geschosse treffen immer ihr Ziel, nichts geht ins Leere.
func _shoot(from: Vector2, target: Unit, dmg: float, src: int, delay: float, radius := 0.0) -> void:
	var h := Hit.new()
	h.t = delay
	h.target = target
	h.dmg = dmg
	h.src = src
	h.radius = radius
	h.pos = target.pos
	hits.append(h)
	if record_events:
		events.append({"e": "shot", "from": from, "id": target.id, "to": target.pos, "src": src, "t": delay, "r": radius})

func _hits() -> void:
	if hits.is_empty():
		return
	var now := hits
	hits = []
	for h in now:
		h.t -= TICK
		if h.t > 0.0001:
			hits.append(h)
			continue
		duo_jetzt = h.duo
		skill_jetzt = h.skill
		if h.skill >= 0 and h.target.gone and h.radius == 0.0:
			var neu := _nearest(h.target.pos, 5.0)
			h.target = neu if neu != null else h.target
		if h.radius > 0.0:
			_blast(h.target.pos, h.radius, h.dmg, h.src, h.echo)
		elif not h.target.gone:
			if h.src == SRC_IRRLICHT and h.target.burn_t > 0.0:
				_spread_fire(h.target) # Blitz trägt Feuer weiter
			_hurt(h.target, h.dmg, h.src)
			if h.skill == KRAKE and Skill.gross(self, KRAKE):
				Skill.nebenmann(self, h.target, h.dmg)
		duo_jetzt = -1
		skill_jetzt = -1

func _hurt(e: Unit, dmg: float, src: int) -> void:
	if e.gone:
		return
	if e.frage >= 0: # siehe Fragen.wirkung, bei Bossen etwas schwächer
		var f := Fragen.wirkung(self, e.frage, src)
		dmg *= pow(f, Fragen.BOSS) if is_boss(e.kind) else f
	match e.kind:
		DECKEL: # sitzt er, prallen Diener ab. Liegt er benommen da, tut alles mehr weh.
			dmg *= (0.3 if src == SRC_KESSEL else 1.0) if e.look == 1 else (1.6 if e.look == 2 else 1.0)
		SCHLEMMER:
			if e.home > 0.0:
				dmg *= 1.6
	if e.akt == Flucht.BENOMMEN:
		dmg *= Flucht.OFFEN
	if e == boss:
		dmg *= Flucht.hitze(self)
	if src == SRC_KRAEHEN and e.poison_t > 0.0: # Krähen picken Vergiftete härter
		dmg *= 1.5
		if duos[Duo.GIFTPOST]:
			dmg *= POST_MAL / 1.5
			_gut(Duo.GIFTPOST, e, dmg, 1.0 - 1.0 / POST_MAL)
			_spread_poison(e)
	if in_blast and duos[Duo.HAUFEN] and e.griff > time:
		dmg *= HAUFEN_MAL
		_gut(Duo.HAUFEN, e, dmg, 1.0 - 1.0 / HAUFEN_MAL)
	if in_blast and e.dampf > time:
		dmg *= Kesselkunst.DAMPF_KNALL
	dmg = _season(e, dmg, src)
	if e.gone: # ein Folgetreffer war schneller
		return
	dmg *= _wuerzen(e, src)
	dealt[src] += minf(dmg, e.hp)
	if skill_jetzt >= 0:
		skill_dmg[skill_jetzt] += minf(dmg, e.hp)
	if duo_jetzt >= 0:
		duo_dmg[duo_jetzt] += minf(dmg, e.hp)
		_duo_zeigen(duo_jetzt, e)
	e.hp -= dmg
	if record_events:
		events.append({"e": "hurt", "id": e.id, "src": src, "skill": skill_jetzt})
	if e.hp <= 0.0:
		e.gone = true
		if e.slot < spots.size():
			spots[e.slot] = Vector2.INF
			crowd[e.slot] = Vector2.INF
		kills += 1
		var gain := (worth(e.kind) + (1 if src == SRC_SCHLEIM else 0)) * e.wert
		if has(ZAEHLER) and kills % 10 == 0:
			gain *= 5
		if stufe == V_NORMAL:
			_earn(gain)
		elif not e.encore:
			_earn(gain / STUFE_RATE)
		if e.pack != null:
			e.pack.n -= 1
			e.pack.lost += 1
		if record_events:
			events.append({"e": "die", "id": e.id, "pos": e.pos, "kind": e.kind, "gain": gain})
		_on_death(e, src)
		if stufe >= V_ZUGABE and kills % ZUGABE == 0 and (e.kind == SCHLAEGER or e.kind == WERFER) and not e.chest and not e.encore:
			comeback.append([e.kind, e.pos])
		if has(POPCORN) and kills % 8 == 0:
			_blast(e.pos, 2.2, M_DMG * _dps_grow() * 3.0, SRC_FUND)
	if e.faden > time and not am_faden and not in_blast and not in_dot:
		Kesselkunst.ziehen(self, e, dmg, src)

## Gewürze und Meisterkarten: Faktor für diesen Treffer, dazu was er am Gegner auslöst
func _wuerzen(e: Unit, src: int) -> float:
	var f := 1.0
	if gewuerze[Karten.STAERKE] and (e.slow_t > 0.0 or e.poison_t > 0.0):
		f *= Karten.STAERKE_MEHR
	if meister == Karten.PULVERFASS:
		f *= Karten.KNALL_MEHR if in_blast else 0.7
	elif meister == Karten.GAREN:
		f *= Karten.GAREN_MAL if in_dot else 0.65
	var bits := schmeckt_src[src]
	if in_dot or bits == 0:
		return f
	if gewuerze[Karten.KANDIS] and bits & 1 << Geschmack.SPRITZIG and e.hp >= e.max_hp:
		f *= Karten.KANDIS_MAL
	if gewuerze[Karten.CHILI] and bits & 1 << Geschmack.SCHARF and e.burn_t > 0.0:
		f *= Karten.CHILI_MEHR
	return f

## Was ein Tod auslöst: Kiste, Feuer, Gift, neue Diener.
func _on_death(e: Unit, src: int) -> void:
	_last_bite(e)
	if e.chest:
		_open_chest(e.pos)
	if e.kind == WERFER and has(SEELEN):
		hp = minf(max_hp, hp + 14.0)
	if e.burn_t > 0.0:
		if raging(FEUER) and count[FEUER] > 0:
			_blast(e.pos, 2.2, e.burn * 2.5, SRC_FEUER)
			for o in enemies:
				if not o.gone and o.pos.distance_squared_to(e.pos) < 4.8:
					_ignite(o, e.burn)
		_trigger_slimes(e.pos, 2.2) # Feuer zündet Bombenschleime
	if e.poison_t > 0.0 and count[PILZ] > 0 and (raging(PILZ) or e.frage == Fragen.SCHWARM): # im Schwarm steckt einer den anderen an
		var n := 0
		for o in enemies:
			if not o.gone and o.pos.distance_squared_to(e.pos) < 12.0:
				_poison(o, e.poison)
				n += 1
				if n >= 3:
					break
	if src == SRC_KRAEHEN: # Krähen scheuchen die Irrlichter auf
		for u in troops:
			if u.kind == IRRLICHT:
				u.cd = minf(u.cd, 0.1)
	if src == SRC_GEIST:
		hp = minf(max_hp, hp + GEIST_HEAL) # und flicken den Kessel
		for u in troops: # gestohlene Seelen heilen den Golem
			if u.kind == GOLEM and u.dead <= 0.0:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.12)
	if e.kind == NEST: # Aus einem zerstörten Nest kriecht gleich ein ganzer Trupp
		for i in 3:
			_raise(e.pos + Vector2.from_angle(i * 2.1), SCHLAEGER, SRC_KESSEL, i * 0.15)
	elif not is_boss(e.kind):
		var chance := RAISE_CHANCE
		if src == SRC_GEIST or src == SRC_MIX and count[RITTER] + count[POLTER] + count[SCHIFF] > 0:
			chance = 1.0 if raging(GEIST) else 0.5
		var feurig := duos[Duo.GEISTERFEUER] and e.burn_t > 0.0
		if feurig:
			chance += GEISTER_CHANCE
		if duos[Duo.SEELENFLUG] and src == SRC_KRAEHEN:
			chance += 0.25
		if zunge[src] & 1 << Geschmack.SPUKIG:
			chance += SPUK_CHANCE
		if gewuerze[Karten.KNOCHENMEHL] and schmeckt_src[src] & 1 << Geschmack.SPUKIG:
			chance = maxf(chance, Karten.AUFSTEHEN)
		if meister == Karten.GEISTERSTUNDE:
			chance = maxf(chance, Karten.STUNDE)
		if e.seele:
			chance = 1.0
		if rng.randf() < chance:
			_raise(e.pos, e.kind, SRC_GEIST if src == SRC_GEIST else SRC_KESSEL)
			if feurig and minions[-1].kind == DIENER and minions[-1].pos == e.pos:
				minions[-1].burn = _troop_dmg(FEUER) * GEISTER_BRAND
				minions[-1].ttl = GEISTER_ZEIT

func _ignite(e: Unit, dps: float) -> void:
	e.burn = maxf(e.burn, dps) if e.burn_t > 0.0 else dps
	e.burn_t = 4.0

func _poison(e: Unit, dps: float) -> void:
	e.poison = maxf(e.poison, dps) if e.poison_t > 0.0 else dps
	e.poison_t = 5.0

func _spread_fire(e: Unit) -> void:
	var n := 0
	for o in enemies:
		if not o.gone and o.burn_t <= 0.0 and o.pos.distance_squared_to(e.pos) < 9.0:
			_ignite(o, e.burn)
			n += 1
			if n >= 2:
				return

func _trigger_slimes(p: Vector2, r: float) -> void:
	for o in troops:
		if o.kind == SCHLEIM and o.dead <= 0.0 and o.pos.distance_squared_to(p) < r * r:
			_burst(o)

## Brennen, Gift, Bremse und Feuerspuren, alle halbe Sekunde.
func _status() -> void:
	var dt := TICK * 5.0
	var heat := SCHARF_GLUT if combo(Geschmack.SCHARF) == 3 else 1.0
	var acid := SCHLEIM_GIFT * dt if combo(Geschmack.SCHLEIMIG) == 3 else 0.0
	nachher = true
	var fire := _troop_dmg(FEUER)
	for f in flames:
		f.ttl -= dt
	flames = flames.filter(func(f: Flame) -> bool: return f.ttl > 0.0)
	for c in clouds:
		c.ttl -= dt
	clouds = clouds.filter(func(c: Cloud) -> bool: return c.ttl > 0.0)
	var fire_src := SRC_FEUER if count[FEUER] > 0 else (SRC_MIX if not mixes.is_empty() else SRC_FUND)
	var poison_src := SRC_PILZ if count[PILZ] > 0 else (SRC_MIX if not mixes.is_empty() else SRC_FUND)
	if count[FEUER] == 0: # Feuer aus einer Mischung
		fire = maxf(_troop_dmg(VULKAN) if count[VULKAN] else 0.0, _troop_dmg(DRACHE) * 2.0 if count[DRACHE] else 0.0) * 0.6
		fire = maxf(fire, _troop_dmg(PHOENIX) * 0.6 if count[PHOENIX] else 0.0)
	for e in enemies:
		if e.gone:
			continue
		e.slow_t -= dt
		for c in clouds:
			if c.pos.distance_squared_to(e.pos) < c.r * c.r:
				_poison(e, _troop_dmg(SPOREN) * 1.2)
				break
		if e.burn_t < 3.0:
			for f in flames:
				if f.pos.distance_squared_to(e.pos) < 1.7:
					_ignite(e, fire)
					break
		if has(DAMPF) and e.pos.distance_squared_to(kp) < 14.0:
			_poison(e, 9.0 * _dps_grow())
		in_dot = true
		if e.burn_t > 0.0:
			_hurt(e, e.burn * heat * dt * (Karten.PFEFFER_MAL if gewuerze[Karten.PFEFFER] else 1.0), fire_src)
			if heat == 1.0:
				e.burn_t -= dt
		if e.poison_t > 0.0 and not e.gone:
			_hurt(e, e.poison * dt, poison_src)
			e.poison_t -= dt
		if acid > 0.0 and e.slow_t > 0.0 and not e.gone:
			_hurt(e, e.max_hp * acid * (0.1 if is_boss(e.kind) or e.zb > 0 else 1.0), poison_src)
		in_dot = false
	nachher = false

## Fundstücke, die bei jedem Level-up wirken: "Stoppuhr" und "Überkochen"
func _boil() -> void:
	if has(STOPPUHR):
		frozen = 7.0
		if record_events:
			events.append({"e": "freeze"})
	if has(UEBERKOCHEN) and not lid_on():
		_spots()
		_blast(kp, 7.5, M_DMG * _dps_grow() * 10.0, SRC_FUND)
		_spit([8, 0, 0, 0])

func _open_chest(p: Vector2, at_least := 0) -> void:
	chests += 1
	var r := card_rng.randf()
	var rare := 0
	while rare < 3 and r >= RARITY_CHANCE[rare]:
		r -= RARITY_CHANCE[rare]
		rare += 1
	rare = maxi(rare, at_least)
	var lines: Array = [] # ["stufe", Art, Stufe], ["fund", Nummer] oder ["xp", Menge], die Anzeige macht Text daraus
	var up := rare == 3 or (rare == 2 and card_rng.randf() < 0.5)
	var find := rare == 3 or (rare == 2 and not up) or (rare == 1 and card_rng.randf() < 0.5)
	if up:
		var c: Array[int] = []
		for i in KINDS:
			if count[i] > 0 and level[i] < MAX_LEVEL:
				c.append(i)
		if c.is_empty():
			find = true
		else:
			var i := c[card_rng.randi_range(0, c.size() - 1)]
			level[i] += 1
			_refresh_hp()
			_encore(i)
			lines.append(["stufe", i, level[i]])
	var left: Array[int] = []
	for i in FINDS.size():
		if not finds.has(i) and open_finds.has(i):
			left.append(i)
	if find and not left.is_empty():
		var f := left[card_rng.randi_range(0, left.size() - 1)]
		finds.append(f)
		lines.append(["fund", f])
	if lines.is_empty():
		lines.append(["xp", int(_earn((12.0 + _gap(player_level) * 0.25) * (1.0 + rare)))])
	if record_events:
		events.append({"e": "chest", "pos": p, "rare": rare, "lines": lines})

func _blast(p: Vector2, r: float, dmg: float, src: int, echo := false) -> void:
	if gewuerze[Karten.BRAUSE]:
		r *= 1.33
	if has(NACHBEBEN) and not echo:
		var h := Hit.new()
		h.t = 0.8
		h.target = Unit.new()
		h.target.pos = p
		h.radius = r / (1.33 if gewuerze[Karten.BRAUSE] else 1.0) # kommt beim Echo noch einmal dazu
		h.dmg = dmg * 0.5
		h.src = src
		h.echo = true
		hits.append(h)
	var before := kills
	if pot == K_DRUCK and Kesselkunst.AN > 0.0:
		dmg *= 1.0 + Kesselkunst.DRUCK_KNALL * druck
	var big := combo(Geschmack.KNALLIG) >= 2
	if big:
		r *= KNALL_WEIT
	if record_events:
		events.append({"e": "blast", "pos": p, "r": r, "src": src, "skill": skill_jetzt})
	var was := [in_blast, in_dot] # ein Knall kann mitten im Brennen kommen
	in_dot = false
	for e in enemies:
		if not e.gone and p.distance_squared_to(e.pos) <= r * r:
			if big and time > e.awake and not is_boss(e.kind): # danach eine Weile standfest, sonst käme niemand mehr an
				e.awake = time + 4.0
				e.stun = maxf(e.stun, KNALL_TAUMEL)
			in_blast = true # jedes Mal neu, ein Tod kann selbst einen Knall auslösen
			_hurt(e, dmg, src)
	in_blast = was[0]
	in_dot = was[1]
	blast_best = maxi(blast_best, kills - before)


# ---------------------------------------------------------------- Truppen: jede mit eigener Rolle

func _troop(u: Unit) -> void:
	if u.dead > 0.0:
		u.dead = maxf(0.01, u.dead - TICK) # bei 0.01 wartet er darauf, dass der Kessel ihn wieder ausspuckt
		if u.kind == PILZ and u.home < 0.0 and u.dead <= 0.011: # nur umgezogen, kostet keine Beschwörung
			_arrive(u)
		return
	if u.air > 0.0:
		_glide(u)
		if u.air <= 0.0 and u.kind in [SCHLEIM, VULKAN, SPOREN] and u.hold > 0.0:
			_burst(u) # Sprung zu Ende
		return
	u.cd -= TICK
	if u.boost > 0.0:
		u.boost -= TICK
		u.cd -= TICK * _rhythm()
	if gewuerze[Karten.ESPRESSO] and Karten.schmeckt(u.kind, Geschmack.SPRITZIG):
		u.cd -= TICK * Karten.ESPRESSO_MEHR
	match u.kind:
		MOPS:
			_roller(u)
		HASE, POLTER:
			_drummer(u)
		KRAKE:
			_puller(u)
		HUHN:
			_hen(u)
		ABRISS, DISCO:
			_wrecker(u)
		STRUDEL:
			_whirl(u)
		PHOENIX:
			_phoenix(u)
		SCHIFF:
			_ship(u)
		SKELETT:
			_guard(u)
		SCHLEIM, VULKAN, SPOREN:
			_leaper(u)
		IRRLICHT:
			_wisp(u)
		GOLEM, KNOCHEN:
			_wall(u)
		KRAEHEN:
			_crows(u)
		GEWITTER:
			_storm(u)
		RITTER:
			_knight(u)
		DRACHE:
			_dragon(u)
		GEIST:
			_ghost(u)
		PILZ:
			_mushroom(u)
		FEUER:
			_runner(u)

func _swinging(u: Unit) -> void:
	if record_events:
		events.append({"e": "swing", "id": u.id})

## Skelett, die Wache: verteidigt den Umkreis seines Postens und kehrt immer dorthin zurück.
func _guard(u: Unit) -> void:
	var post := _post(u)
	if u.target == null or u.target.gone or (tick + u.id) % 5 == 0:
		u.target = boss if lid_on() else _nearest(post, 5.0)
	var tg := u.target
	if tg == null:
		_go(u, post, T_SPEED[SKELETT] * (0.6 if u.pos.distance_to(post) < 3.0 else 1.0))
		return
	var reach := E_SIZE[tg.kind] + 0.9
	if u.pos.distance_squared_to(tg.pos) > reach * reach:
		_go(u, tg.pos, T_SPEED[SKELETT] * _haste())
	elif u.cd <= 0.0:
		u.cd = 0.8 / _haste()
		_swinging(u)
		var n := 0
		for e in enemies: # Hieb trifft bis zu drei Gegner vor ihm
			if not e.gone and e.pos.distance_squared_to(u.pos) < (reach + 0.4) * (reach + 0.4):
				_hurt(e, _troop_dmg(SKELETT), SRC_SKELETT)
				n += 1
				if n >= 3:
					break
		Skill.kopfwurf(self, u, tg)

## Bombenschleim: wartet am Kessel und springt dann mitten in die dichteste Gruppe.
func _leaper(u: Unit) -> void:
	_go(u, _post(u), T_SPEED[SCHLEIM])
	u.hold = 0.0
	if u.cd <= 0.0:
		var t := _densest(kp, 14.0)
		if t == null:
			u.cd = 0.5
			return
		u.hold = 1.0
		_fling(u, u.pos, t.pos, 0.85)
		if record_events:
			events.append({"e": "leap", "to": t.pos})

## Irrlicht: zieht weite Schleifen und fängt ab, was dem Kessel am nächsten ist.
func _wisp(u: Unit) -> void:
	u.angle += T_SPEED[IRRLICHT] * _haste() * TICK * 0.4
	var r := 5.5 + 2.2 * sin(u.angle * 1.7 + u.slot)
	u.pos = u.pos.move_toward(kp + Vector2.from_angle(u.angle) * r, 6.0 * TICK)
	if u.cd > 0.0:
		return
	var t: Unit = null
	var bd := INF
	for e in enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 100.0:
			var d := e.pos.distance_squared_to(kp)
			if d < bd:
				bd = d
				t = e
	if t == null:
		return
	u.cd = 1.1 / _haste()
	var d := _troop_dmg(IRRLICHT)
	t.slow_t = 1.5 # der Blitz lähmt, was dem Kessel zu nahe kommt
	_shoot(u.pos, t, d, SRC_IRRLICHT, 0.2)
	var n := 0
	for e in enemies: # Blitz springt weiter, mit jeder zweiten Stufe einmal öfter, ausgerastet auf viele
		if e != t and not e.gone and e.pos.distance_squared_to(t.pos) < 16.0:
			_shoot(t.pos, e, d * 0.6, SRC_IRRLICHT, 0.3)
			n += 1
			if n >= (5 if raging(IRRLICHT) else 1 + (level[IRRLICHT] - 1) / 2):
				break
	if duos[Duo.ABLEITER]:
		_ableiten(t, d * ABLEITER_TEIL)
	if duos[Duo.STROM]:
		_laden()
	Skill.donner(self, u)

## Golem, die Mauer: stellt sich zwischen Kessel und Andrang, pflanzt sich auf und bleibt stehen.
func _wall(u: Unit) -> void:
	u.hold -= TICK
	if u.hold <= 0.0 or u.goal.distance_squared_to(kp) > 80.0 or (lid_on() and u.goal.distance_squared_to(kp) > 9.0):
		u.hold = 0.0
		u.goal = _post(u)
		u.hold = 11.0
	if u.pos.distance_squared_to(u.goal) > 0.2:
		_go(u, u.goal, T_SPEED[GOLEM] * _haste())
	if u.kind == GOLEM:
		Skill.retour(self, u)
	if u.cd > 0.0:
		return
	var any := false
	var big := u.kind == KNOCHEN
	var src := SRC_MIX if big else SRC_GOLEM
	for e in enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < (14.0 if big else 6.8):
			if not any:
				any = true
				u.cd = 1.4 / _haste()
				_swinging(u)
				if record_events:
					events.append({"e": "slam", "pos": u.pos, "r": 3.7 if big else 2.6})
				if big: # jeder Schlag schüttelt Skelette aus ihm heraus
					_raise(u.pos + Vector2.from_angle(rng.randf() * TAU) * 1.8, SCHLAEGER, SRC_MIX)
			var d := _troop_dmg(u.kind)
			if duos[Duo.MOOS]:
				if e.poison_t > 0.0:
					d *= MOOS_MAL
					_gut(Duo.MOOS, e, d, 1.0 - 1.0 / MOOS_MAL)
				_poison(e, _troop_dmg(PILZ) * MOOS_GIFT)
			_hurt(e, d, src)
	if any and duos[Duo.MOOS]:
		u.hp = minf(u.max_hp, u.hp + u.max_hp * MOOS_HEILT)

## Fliegende lenken wie Vögel: Sie schießen über ihr Ziel hinaus und kommen im Bogen zurück.
func _steer(u: Unit, to: Vector2, speed: float, turn_rate: float) -> void:
	var want := (to - u.pos).angle()
	var a := rotate_toward(u.vel.angle(), want, turn_rate * TICK)
	u.vel = Vector2.from_angle(a) * speed
	u.pos += u.vel * TICK

## Krähen, die Jäger: fliegen weit hinaus auf Werfer, Goldene und Nester.
func _crows(u: Unit) -> void:
	if u.target == null or u.target.gone or (tick + u.id) % 25 == 0:
		var best: Unit = null
		var bd := INF
		for e in enemies:
			if e.gone or e.emerge > 0.0:
				continue
			var d := e.pos.distance_squared_to(kp)
			if d > 440.0:
				continue
			d = e.pos.distance_squared_to(u.pos) * (0.12 if e.kind == WERFER or e.chest else 1.0) + (u.id * 37 + e.id) % 23
			if d < bd:
				bd = d
				best = e
		u.target = best
	var speed := T_SPEED[KRAEHEN] * (1.0 + 0.4 * (_haste() - 1.0))
	if u.target == null:
		_steer(u, kp + Vector2.from_angle(time * 0.5 + u.slot * 2.0) * 10.0, speed * 0.7, 2.0)
		return
	_steer(u, u.target.pos, speed, 2.6)
	if u.cd <= 0.0 and u.pos.distance_squared_to(u.target.pos) < 2.6:
		u.cd = 0.3 / _haste()
		var tg := u.target
		_swinging(u)
		var n := 0
		for e in enemies: # der Schwarm pickt im Vorbeifliegen bis zu drei Gegner
			if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 4.0:
				_hurt(e, _troop_dmg(KRAEHEN), SRC_KRAEHEN)
				n += 1
				if n >= 3:
					break
		Skill.fallobst(self, u)
		if raging(KRAEHEN):
			steal += 0.12
			if steal >= 1.0:
				steal -= 1.0
				_earn(1.0)
				if record_events:
					events.append({"e": "steal", "pos": tg.pos})

## Gewitterschwarm: eine Wolke aus Vögeln, unter der es ständig blitzt.
func _storm(u: Unit) -> void:
	var t := _densest(kp, 20.0)
	_steer(u, t.pos if t != null else kp + Vector2.from_angle(time * 0.5) * 9.0, T_SPEED[GEWITTER], 2.2)
	if u.cd > 0.0:
		return
	u.cd = 0.7 / _haste()
	var n := 0
	for e in enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 36.0:
			_shoot(u.pos, e, _troop_dmg(GEWITTER) * 1.3, SRC_MIX, 0.1)
			n += 1
			if n >= 7:
				return

## Geisterritter: reitet in weiten Bögen durch die Reihen, die Gefallenen folgen ihm.
func _knight(u: Unit) -> void:
	if u.target == null or u.target.gone or u.pos.distance_squared_to(u.target.pos) < 1.5:
		u.target = _densest(kp, 18.0, u.target)
	_steer(u, u.target.pos if u.target != null else kp + Vector2.from_angle(time * 0.4) * 8.0, T_SPEED[RITTER], 2.0)
	if u.cd > 0.0:
		return
	u.cd = 0.35 / _haste()
	for e in enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 6.5:
			e.slow_t = 2.0
			_hurt(e, _troop_dmg(RITTER), SRC_MIX)

## Drache: kreist weit um den Kessel und speit Feuer auf das, was unter ihm ist.
func _dragon(u: Unit) -> void:
	u.angle += 0.62 * TICK
	var t := boss if boss != null else _densest(kp, 16.0)
	_steer(u, kp + Vector2.from_angle(u.angle) * 9.5 if t == null else t.pos + Vector2.from_angle(u.angle * 1.5) * 4.0, T_SPEED[DRACHE], 1.7)
	if t == null or u.cd > 0.0 or t.pos.distance_squared_to(u.pos) > 64.0:
		return
	u.cd = 0.4 / _haste()
	var hit := t.pos
	if record_events:
		events.append({"e": "breath", "from": u.pos, "to": hit})
	_flame(hit + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)))
	for e in enemies:
		if not e.gone and e.pos.distance_squared_to(hit) < 5.0:
			_ignite(e, _troop_dmg(DRACHE))
			_hurt(e, _troop_dmg(DRACHE), SRC_MIX)

func _flame(p: Vector2) -> void:
	var f := Flame.new()
	f.pos = p
	f.ttl = 6.0
	f.id = next_id
	next_id += 1
	flames.append(f)

## Geist: gleitet in langen Bögen durch die Gruppen. Wer dabei stirbt, steht oft für dich wieder auf.
func _ghost(u: Unit) -> void:
	if u.target == null or u.target.gone or u.pos.distance_squared_to(u.target.pos) < 1.2:
		u.target = _densest(kp, 17.0, u.target)
	var to := u.target.pos if u.target != null else kp + Vector2.from_angle(time * 0.3 + u.slot * 2.0) * 7.0
	_steer(u, to, T_SPEED[GEIST] * (1.0 + 0.5 * (_haste() - 1.0)), 1.5)
	if u.cd <= 0.0:
		u.cd = 0.4 / _haste()
		var d := _troop_dmg(GEIST)
		var trifft := false
		for e in enemies:
			if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 3.2:
				e.slow_t = 2.0
				_hurt(e, d, SRC_GEIST)
				trifft = true
		if trifft:
			Skill.besessen(self, u)

## Pilz: steht fest, sein Feld wächst. Unterwegs wächst er weiter vorn neu, sobald der Kessel vorbei ist.
func _mushroom(u: Unit) -> void:
	u.home = minf(5.2, u.home + 0.16 * TICK)
	if lid_on() and u.pos.distance_squared_to(kp) > 25.0 or u.pos.distance_squared_to(kp) > 484.0 or u.pos.distance_squared_to(kp) > 169.0 and (u.pos - kp).dot(Vector2.from_angle(heading)) < 0.0:
		_pop(u)
		u.gone = false
		u.dead = 0.5
		u.home = -1.0
		return
	if u.cd <= 0.0:
		u.cd = 0.5
		var d := _troop_dmg(PILZ) * (0.7 + 0.3 * _haste())
		for e in enemies:
			if not e.gone and e.pos.distance_squared_to(u.pos) < u.home * u.home:
				_poison(e, d)
		Skill.hatschi(self, u, d)

## Feuerteufel: rennt Kreise um eine Gruppe und lässt eine brennende Spur liegen.
func _runner(u: Unit) -> void:
	u.hold -= TICK
	if u.hold <= 0.0 or u.target == null or u.target.gone:
		if u.hold <= 0.0 or u.target == null:
			u.hold = 5.0
		u.target = _densest(kp, 12.0)
	var center := u.target.pos if u.target != null else kp
	var r := 5.5 if u.target == null else (2.7 if lid_on() else 2.0)
	var d := u.pos - center
	var a := d.angle() + 0.6
	_go(u, center + Vector2.from_angle(a) * r, T_SPEED[FEUER] * _haste())
	if u.target != null and not u.target.gone:
		Skill.runde(self, u, center, angle_difference(d.angle(), (u.pos - center).angle()))
	if u.cd <= 0.0:
		u.cd = 0.35 / _haste()
		_flame(u.pos)
		if lid_on():
			_ignite(boss, _troop_dmg(FEUER))

# --- Rollmops, Trommelhase, Krake, Suppenhuhn

## Stößt oder zieht einen Gegner ein Stück weit. Bosse und Nester rührt das nicht.
func _shove(e: Unit, dir: Vector2, far: float, heavy := 0.4) -> void:
	if e.gone or e.kind == NEST or is_boss(e.kind):
		return
	e.vel = dir.normalized() * far * (heavy if e.kind == KOLOSS else 1.0) / 0.4
	e.shove_t = 0.4

## Nicht durch den Kessel hindurch
func _around(u: Unit, r: float) -> void:
	var d := u.pos - kp
	if d.length_squared() < r * r and d.length_squared() > 0.001:
		u.pos = kp + d.normalized() * r

## Rollmops, die Kegelkugel: rollt schnurgerade durch eine Gruppe, danach ist ihm kurz schwindlig.
## Jeder Umgeworfene macht den nächsten Stoß härter.
func _roller(u: Unit) -> void:
	if u.hold <= 0.0: # Pause: schwindlig, angreifbar
		if u.cd <= 0.0:
			var t := _densest(kp, 16.0)
			if t == null:
				_go(u, _post(u), 3.0)
			else:
				_roll_to(u, t.pos)
				u.look = 1 if raging(MOPS) else 0
		return
	u.hold -= TICK
	u.pos += u.vel * TICK
	_around(u, KETTLE_R + 0.5)
	var ball := duos[Duo.FEUERBALL]
	if ball:
		u.burn = _troop_dmg(FEUER) if count[FEUER] > 0 else _troop_dmg(MOPS) * 0.3
		u.burn_t = 1.0
		if (tick + u.id) % 5 == 0:
			_flame(u.pos)
	if duos[Duo.KEGELN]:
		_kegeln(u)
	if u.burn_t <= 0.0:
		for f in flames: # rollt er durchs Feuer, brennt er mit
			if f.pos.distance_squared_to(u.pos) < 1.4:
				u.burn = _troop_dmg(FEUER) if count[FEUER] > 0 else _troop_dmg(MOPS) * 0.3
				u.burn_t = 1.0
				break
	var n: Dictionary = u.done
	for e in enemies:
		if e.gone or e.emerge > 0.0 or n.has(e.id):
			continue
		var reach := E_SIZE[e.kind] + 0.9
		if e.pos.distance_squared_to(u.pos) < reach * reach:
			n[e.id] = true
			roll_best = maxi(roll_best, n.size())
			if u.burn_t > 0.0:
				_ignite(e, u.burn)
			_shove(e, u.vel.rotated(0.8 if u.vel.cross(e.pos - u.pos) > 0.0 else -0.8), 2.2)
			var d := _troop_dmg(MOPS) * (1.0 + 0.12 * mini(n.size() - 1, 10)) * (2.0 if is_boss(e.kind) or e.kind == NEST else 1.0)
			if ball:
				d *= BALL_MAL
				_gut(Duo.FEUERBALL, e, d, 1.0 - 1.0 / BALL_MAL)
			_hurt(e, d, SRC_MOPS)
	if u.hold > 0.0:
		return
	Skill.lawine(self, u, n.size())
	var next := _densest(kp, 16.0) if u.look > 0 else null
	if next != null: # ausgerastet prallt er ab und rollt gleich weiter
		u.look = 0
		_roll_to(u, next.pos)
	else:
		u.hold = 0.0
		u.cd = 1.3 / _haste()

func _roll_to(u: Unit, to: Vector2) -> void:
	var speed := T_SPEED[MOPS] * (1.0 + 0.4 * (_haste() - 1.0))
	var d := to - u.pos
	u.vel = (d if d.length_squared() > 0.1 else Vector2.from_angle(heading)).normalized() * speed
	u.vel = u.vel.rotated((u.slot % 3 - 1) * 0.12) # nebeneinander statt übereinander
	u.hold = (d.length() + 3.5 + 1.1 * (u.slot % 4)) / speed
	u.done = {}
	u.burn_t = 0.0
	_swinging(u)
	if record_events:
		events.append({"e": "roll", "id": u.id, "pos": u.pos})

## So viel schneller schlägt zu, wer eine Trommel hört
func _rhythm() -> float:
	return 0.2 + 0.06 * level[HASE] + 0.03 * maxi(0, count[HASE] - 1)

## Trommelhase, der Antreiber: Jeder Schlag macht alle in Hörweite schneller, ruft Gefallene zurück und schubst Gegner weg.
## Poltergeist: dasselbe viel lauter, dazu fliegt Geschirr.
func _drummer(u: Unit) -> void:
	var big := u.kind == POLTER
	u.hold -= TICK
	if big:
		u.angle += 0.35 * TICK
		_steer(u, kp + Vector2.from_angle(u.angle) * 6.0, T_SPEED[POLTER], 2.0)
	else:
		if u.hold <= 0.0:
			u.hold = 3.0
			u.goal = _post(u)
		_go(u, u.goal, T_SPEED[HASE] * _haste())
	if u.cd > 0.0:
		return
	u.cd = (1.5 if big else 1.7) / _haste()
	u.look += 1
	var roll := (big or raging(HASE)) and u.look % 4 == 0 # Trommelwirbel
	var r := 11.0 if big else 7.5
	_swinging(u)
	for o in troops:
		if o == u or o.gone:
			continue
		if o.dead > 0.1 and not (o.kind == PILZ and o.home < 0.0):
			o.dead = maxf(0.1, o.dead - 0.6)
		elif o.dead <= 0.0 and o.pos.distance_squared_to(u.pos) < r * r:
			o.boost = 2.4
			if roll and o.kind != HASE:
				o.cd = minf(o.cd, 0.0)
	for m in minions:
		if not m.gone and m.pos.distance_squared_to(u.pos) < r * r:
			m.boost = 2.4
	var near := 7.0 if big else (5.0 if roll else 3.8)
	if record_events:
		events.append({"e": "beat", "pos": u.pos, "r": near, "roll": roll, "kind": u.kind})
	for e in enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < near * near:
			_shove(e, e.pos - u.pos, 2.6 if roll else 1.2)
			_hurt(e, _troop_dmg(u.kind) * (1.6 if roll else 1.0), SRC_MIX if big else SRC_HASE)
	if duos[Duo.KNOCHENTANZ] or duos[Duo.EIERTANZ]:
		_mittanzen(u, r)
	if not big:
		Skill.zugabe(self, u, r)

## Krake, der Sammler: greift weit hinaus und zieht Gegner auf einen Haufen, auch Werfer. Dort treffen alle anderen besser.
func _puller(u: Unit) -> void:
	u.hold -= TICK
	if u.hold <= 0.0 or u.goal.distance_squared_to(kp) > 80.0 or (lid_on() and u.goal.distance_squared_to(kp) > 12.0):
		u.goal = _post(u)
		u.hold = 7.0
	if u.pos.distance_squared_to(u.goal) > 0.2:
		_go(u, u.goal, T_SPEED[KRAKE] * _haste())
	if u.cd > 0.0:
		return
	var rage := raging(KRAKE)
	var spot := u.pos + (u.pos - kp).normalized() * 1.8
	var from: Array[Vector2] = []
	var wen: Array[Unit] = []
	for e in enemies:
		if e.gone or e.emerge > 0.0 or e.pos.distance_squared_to(u.pos) > (100.0 if rage else 72.0):
			continue
		var d := e.pos.distance_to(spot)
		from.append(e.pos)
		wen.append(e)
		_shove(e, spot - e.pos, maxf(0.0, d - 0.9), 0.8)
		e.griff = time + GRIFF
		if rage: # ausgerastet drückt er so fest zu, dass ihnen schwindlig wird
			e.stun = 1.6
		_hurt(e, _troop_dmg(KRAKE) * (1.5 if is_boss(e.kind) else 1.0), SRC_KRAKE)
		if from.size() >= (12 if rage else 3 + level[KRAKE]):
			break
	if from.is_empty():
		return
	u.cd = 2.3 / _haste()
	_swinging(u)
	if record_events:
		events.append({"e": "pull", "pos": u.pos, "from": from})
	Skill.ohrfeigen(self, u, wen)
	if from.size() >= 3: # so ein Haufen lockt die Bombenschleime an
		for o in troops:
			if o.kind == SCHLEIM and o.dead <= 0.0:
				o.cd = minf(o.cd, 0.4)

## Suppenhuhn, die Minenlegerin: rennt um den Kessel und legt überall Eier. Unter Gegnern platzen sie,
## unberührt schlüpft irgendwann ein Winzling.
func _hen(u: Unit) -> void:
	u.angle += 0.5 * _haste() * TICK
	var r := 2.2 if lid_on() else 6.2 + 2.6 * sin(u.angle * 2.3 + u.slot)
	_go(u, kp + Vector2.from_angle(u.angle + u.slot * 1.9) * r, T_SPEED[HUHN] * (1.0 + 0.5 * (_haste() - 1.0)))
	if u.cd <= 0.0 and eggs.size() < 36:
		u.cd = 1.9 / _haste()
		_swinging(u)
		_lay(u.pos, false)
		eggs[-1].gross = Skill.riesenei(self, u)

func _lay(at: Vector2, hot: bool) -> void:
	var g := Egg.new()
	g.id = next_id
	next_id += 1
	g.pos = at
	g.ttl = 16.0
	g.hot = hot
	(eggs_neu if in_eggs else eggs).append(g)
	if record_events:
		events.append({"e": "egg", "pos": at, "hot": hot})

func _eggs() -> void:
	if eggs.is_empty():
		return
	var left: Array[Egg] = []
	in_eggs = true
	for g in eggs:
		g.ttl -= TICK
		if g.gross:
			Skill.kullern(self, g)
		if g.ttl <= 0.0:
			if g.hot:
				_crack(g)
			else:
				for i in 3 if g.gross else 1:
					_hatch(g.pos + Vector2.from_angle(i * 2.1) * 0.5 * i)
			continue
		if (tick + g.id) % 3 == 0:
			if g.pos.distance_squared_to(kp) > 900.0:
				continue
			var hit := g.reif or lid_on() and g.pos.distance_squared_to(kp) < 9.0
			if not hit:
				for i in spots.size():
					var reach := 0.75 + E_SIZE[enemies[i].kind]
					if spots[i].distance_squared_to(g.pos) < reach * reach:
						hit = true
						break
			if hit:
				_crack(g)
				continue
		left.append(g)
	left.append_array(eggs_neu)
	eggs_neu.clear()
	in_eggs = false
	eggs = left

func _crack(g: Egg) -> void:
	eggs_popped += 1
	if g.hot: # Phönix: Knall und Flammen
		_blast(g.pos, 3.0, _troop_dmg(PHOENIX), SRC_MIX)
		for i in 3:
			_flame(g.pos + Vector2.from_angle(i * TAU / 3.0) * 1.2)
		return
	var fried := false
	for f in flames: # im Feuer wird ein Spiegelei daraus
		if f.pos.distance_squared_to(g.pos) < 3.0:
			fried = true
			break
	if lid_on():
		_hurt(boss, _troop_dmg(HUHN), SRC_HUHN)
	if g.gross:
		Skill.ei_platzt(self, g, 1.5 if fried else 1.0)
	else:
		_blast(g.pos, 3.2 if fried else 2.4, _troop_dmg(HUHN) * (1.5 if fried else 1.0), SRC_HUHN)
	if raging(HUHN):
		_hatch(g.pos)
	if duos[Duo.KETTE]:
		_nachruecken(g.pos)

func _hatch(at: Vector2) -> void:
	if minions.size() >= MAX_MINIONS:
		return
	var u := _new_minion(BLUBB, SRC_HUHN)
	u.ttl = M_LIFE * (1.6 if has(LOEFFEL) else 1.0)
	u.pos = at
	u.prev = at
	u.goal = at
	u.emerge = 0.5
	if record_events:
		events.append({"e": "raise", "pos": at})

# --- und ihre geheimen Mischungen

## Zwei, die nie aufhören zu rollen. Abrissbirne: walzt alles platt. Discokugel: verschießt Lichtstrahlen, und wer sie sieht, muss tanzen.
func _wrecker(u: Unit) -> void:
	u.hold = 1.0 # rollt immer, nichts kann ihr wehtun
	if u.target == null or u.target.gone or u.pos.distance_squared_to(u.target.pos) < 2.5:
		u.target = _densest(kp, 17.0, u.target)
	_steer(u, u.target.pos if u.target != null else kp + Vector2.from_angle(time * 0.5) * 8.0, T_SPEED[u.kind], 2.4)
	_around(u, KETTLE_R + 1.3)
	if u.cd > 0.0:
		return
	var d := _troop_dmg(u.kind)
	if u.kind == ABRISS:
		u.cd = 0.4 / _haste()
		for e in enemies:
			if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 7.5 + E_SIZE[e.kind] * 3.0:
				_shove(e, u.vel.rotated(0.9 if u.vel.cross(e.pos - u.pos) > 0.0 else -0.9), 3.0, 0.7)
				_hurt(e, d, SRC_MIX)
		return
	u.cd = 0.5 / _haste()
	u.look += 1
	var party := u.look % 9 == 0
	if party and record_events:
		events.append({"e": "beat", "pos": u.pos, "r": 8.0, "roll": true, "kind": u.kind})
	for o in troops:
		if o != u and o.pos.distance_squared_to(u.pos) < 80.0:
			o.boost = 1.5
	var n := 0
	for e in enemies:
		if e.gone or e.emerge > 0.0 or e.pos.distance_squared_to(u.pos) > 70.0:
			continue
		if party and not is_boss(e.kind):
			e.stun = 2.2
		if n < 6:
			n += 1
			_shoot(u.pos, e, d, SRC_MIX, 0.1)

## Strudel: Krake im Wirbel. Saugt in Wellen alles an und vergiftet, was in der Mitte ankommt.
func _whirl(u: Unit) -> void:
	u.hold -= TICK
	if u.hold <= 0.0 or u.goal.distance_squared_to(kp) > 110.0 or (lid_on() and u.goal.distance_squared_to(kp) > 12.0):
		u.goal = _post(u)
		u.hold = 8.0
	if u.pos.distance_squared_to(u.goal) > 0.2:
		_go(u, u.goal, T_SPEED[STRUDEL])
	if u.cd > 0.0:
		return
	u.cd = 0.5
	u.look = (u.look + 1) % 11
	var d := _troop_dmg(STRUDEL) * (0.7 + 0.3 * _haste())
	for e in enemies:
		var l := e.pos.distance_squared_to(u.pos)
		if e.gone or e.emerge > 0.0 or l > 110.0:
			continue
		if u.look < 6 and l > 4.0: # sechs Züge saugen, fünf Luft holen
			_shove(e, (u.pos - e.pos).rotated(0.7), minf(1.6, sqrt(l) - 1.6), 0.8)
		if l < 20.0:
			_poison(e, d * 2.0)
			_hurt(e, d, SRC_MIX)

## Phönix: fliegt über die dichteste Gruppe und lässt brennende Eier fallen.
func _phoenix(u: Unit) -> void:
	if u.target == null or u.target.gone or u.pos.distance_squared_to(u.target.pos) < 2.0:
		u.target = _densest(kp, 18.0, u.target)
	_steer(u, u.target.pos if u.target != null else kp + Vector2.from_angle(time * 0.4) * 8.0, T_SPEED[PHOENIX], 1.9)
	if u.cd <= 0.0 and eggs.size() < 40 and _nearest(u.pos, 5.0) != null:
		u.cd = 0.75 / _haste()
		_swinging(u)
		_lay(u.pos, true)

## Geisterschiff: segelt in weiten Bahnen am Kessel vorbei und feuert nach beiden Seiten. Versenkte heuern an.
func _ship(u: Unit) -> void:
	var goal := kp + Vector2.from_angle(u.angle) * 9.0
	if u.pos.distance_squared_to(goal) < 6.0:
		u.angle += 2.3
	_steer(u, goal, T_SPEED[SCHIFF], 1.3)
	if u.cd > 0.0:
		return
	var n := 0
	var step_by := maxi(1, enemies.size() / 6)
	for i in range(tick % step_by, enemies.size(), step_by):
		var e := enemies[i]
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 150.0:
			_shoot(u.pos, e, _troop_dmg(SCHIFF), SRC_MIX, 0.4 + 0.08 * n, 2.1)
			n += 1
			if n >= 6:
				break
	if n > 0:
		u.cd = 1.5 / _haste()
		_swinging(u)

func _burst(u: Unit) -> void:
	u.dead = _respawn(4.0) / _haste()
	u.air = 0.0
	for o in troops: # Schleimpfützen düngen Pilze
		if o.kind == PILZ and o.dead <= 0.0 and o.pos.distance_squared_to(u.pos) < 16.0:
			o.home = minf(5.2, o.home + 0.4)
	if u.kind == VULKAN: # Krater mit einem Ring aus Feuer
		_blast(u.pos, 4.3, _troop_dmg(VULKAN), SRC_MIX)
		for i in 10:
			_flame(u.pos + Vector2.from_angle(i * TAU / 10.0) * (1.4 if i % 2 else 3.2))
		return
	if u.kind == SPOREN: # Knall, danach bleibt eine Giftwolke stehen
		_blast(u.pos, 3.6, _troop_dmg(SPOREN), SRC_MIX)
		var c := Cloud.new()
		c.id = next_id
		next_id += 1
		c.pos = u.pos
		c.r = 4.6
		c.ttl = 11.0
		clouds.append(c)
		return
	var d := _troop_dmg(SCHLEIM)
	if u.look == 9: # von einem Ei gerufen
		u.look = 0
		d *= KETTE_MAL
		duo_jetzt = Duo.KETTE
		_blast(u.pos, 3.2, d, SRC_SCHLEIM)
		duo_jetzt = -1
		for g in eggs: # und schon ist das nächste Ei dran
			if g.pos.distance_squared_to(u.pos) < 16.0:
				g.reif = true
	else:
		var n := Skill.drin(self, u.pos, 2.8)
		if u.sprung > 0: # weitergehüpft
			Skill._knall(self, u.pos, 2.5, d * Skill.HUPF_MAL, SCHLEIM)
		else:
			_blast(u.pos, 2.8, d, SRC_SCHLEIM)
		if Skill.huepft(self, u, n):
			return
	if raging(SCHLEIM): # drei Mini-Schleime fliegen zu weiteren Gegnern
		var n := 0
		for e in enemies:
			if not e.gone and e.pos.distance_squared_to(u.pos) < 64.0 and e.pos.distance_squared_to(u.pos) > 2.0:
				_shoot(u.pos, e, d * 0.6, SRC_SCHLEIM, 0.6, 1.8)
				n += 1
				if n >= 3:
					break

func _hurt_friend(u: Unit, dmg: float) -> void:
	if u.dead > 0.0 or u.gone or FLYING[u.kind] or u.kind == DIENER and duos[Duo.SEELENFLUG]:
		return
	if u.hold > 0.0 and u.kind in [MOPS, ABRISS, DISCO]: # im Rollen unverwundbar
		return
	if gewuerze[Karten.PANIERMEHL] and Karten.schmeckt(u.kind, Geschmack.HERZHAFT):
		dmg *= 0.5
	if u.satt > time:
		dmg *= Kesselkunst.SUPPE_SATT
	if u.kind == GOLEM:
		Skill.einstecken(u, dmg)
	u.hp -= dmg
	if u.hp > 0.0:
		return
	if gewuerze[Karten.BACKPULVER] and Karten.schmeckt(u.kind, Geschmack.KNALLIG):
		_blast(u.pos, 2.6, _troop_dmg(u.kind) * Karten.PLATZEN, u.kind + 1 if u.kind < KINDS else SRC_MIX)
	if u.kind == BLUBB or u.kind == DIENER:
		_pop(u)
		return
	match u.kind:
		SCHLEIM, VULKAN, SPOREN:
			_burst(u)
			return
		KNOCHEN: # zerfällt und setzt sich gleich wieder zusammen
			u.dead = 3.0
			_blast(u.pos, 4.0, _troop_dmg(KNOCHEN) * 2.0, SRC_MIX)
			for i in 4:
				_raise(u.pos + Vector2.from_angle(i * 1.6) * 1.5, SCHLAEGER, SRC_MIX, i * 0.1)
			return
		HASE, KRAKE, STRUDEL, MOPS, HUHN, ABRISS, DISCO:
			u.dead = _respawn(6.0)
			return
		PILZ, FEUER:
			u.dead = _respawn(6.0)
			if u.kind == FEUER:
				_trigger_slimes(u.pos, 2.4)
			return
		GOLEM:
			u.dead = _respawn(10.0) if not raging(GOLEM) else 3.0
			_blast(u.pos, 2.8, _troop_dmg(GOLEM) * 2.0, SRC_GOLEM)
			if raging(GOLEM): # drei Brocken fliegen los
				var n := 0
				for e in enemies:
					if not e.gone and e.pos.distance_squared_to(u.pos) < 90.0:
						_shoot(u.pos, e, _troop_dmg(GOLEM) * 1.5, SRC_GOLEM, 0.6, 2.2)
						n += 1
						if n >= 3:
							break
			for o in troops: # das Beben weckt zerfallene Skelette
				if o.kind == SKELETT and o.dead > 0.2:
					o.dead = 0.2
			return
	# Skelett zerfällt: Knochen treffen Gegner und lösen Bombenschleime aus.
	var rage := raging(SKELETT)
	u.dead = 1.5 if rage else _respawn(6.0)
	var r := 3.6 if rage else 2.4
	_blast(u.pos, r, _troop_dmg(SKELETT) * (2.0 if rage else 1.2), SRC_SKELETT)
	_trigger_slimes(u.pos, r)

# ---------------------------------------------------------------- Gegner

static func _cell(p: Vector2) -> int:
	return (int(floorf(p.x * 0.4)) + 4096) * 8192 + int(floorf(p.y * 0.4)) + 4096

## Bodentruppen nach Feldern sortiert, damit Gegner nicht jede einzelne prüfen müssen.
func _grid() -> void:
	ground.clear()
	for list: Array[Unit] in [troops, minions]:
		for u in list:
			if u.dead <= 0.0 and u.air <= 0.0 and not u.gone and not FLYING[u.kind]:
				var c := _cell(u.pos)
				if ground.has(c):
					ground[c].append(u)
				else:
					ground[c] = [u]

## Wer es eilig hat, rennt an Dienern vorbei (nur_truppen).
func _friend_near(p: Vector2, r: float, nur_truppen := false) -> Unit:
	var best: Unit = null
	var bd := r * r
	var c := _cell(p)
	for dx in [-8192, 0, 8192]:
		for dy in [-1, 0, 1]:
			var l: Variant = ground.get(c + dx + dy)
			if l == null:
				continue
			for u: Unit in l:
				var d := u.pos.distance_squared_to(p)
				if d < bd and u.dead <= 0.0 and not u.gone and not (nur_truppen and u.src >= 0):
					bd = d
					best = u
	return best

func _eile(e: Unit) -> float:
	return Fragen.TEMPO if e.frage == Fragen.SCHNELL and not is_boss(e.kind) else 1.0

## Lässt sich dieser Gegner von Truppen nicht aufhalten? Siehe dammbruch.gd
func _draengelt(_e: Unit) -> bool:
	return false

func _enemy(e: Unit) -> void:
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	var k := e.kind
	if e.shove_t > 0.0:
		e.shove_t -= TICK
		e.fall = maxf(0.0, e.fall - TICK) if e.shove_t > 0.0 else 0.0
		e.pos += e.vel * TICK
		_around(e, KETTLE_R + 0.6)
		return
	if e.stun > 0.0:
		e.stun -= TICK
		return
	if frozen > 0.0 and not is_boss(k):
		return
	if has(BANANE) and e.id % 3 == 0 and not e.slipped and k != NEST and not is_boss(k) and e.pos.distance_squared_to(kp) < 18.0:
		e.slipped = true
		e.stun = 2.0
		_shove(e, e.pos - kp, 3.0)
		if record_events:
			events.append({"e": "slip", "pos": e.pos})
		_hurt(e, M_DMG * _dps_grow() * 2.0, SRC_FUND)
		return
	if e.anlauf > 0.0:
		_laeuft_an(e)
		return
	var slow := e.slow_t > 0.0
	e.cd -= TICK * (0.65 if slow else 1.0)
	if k == NEST:
		if e.cd <= 0.0:
			e.cd = 6.5
			if enemies.size() < MAX_ENEMIES:
				if e.pack == null or e.pack.n <= 1 or e.pack.attack: # neue Brut sammelt sich ums Nest
					e.pack = _new_pack(e.pos, rng.randi_range(0, 2))
					e.pack.n = 1
				var b := _spawn(SCHLAEGER if rng.randf() < 0.8 else WERFER, e.pos, e.pack)
				b.pos = e.pos + Vector2.from_angle(rng.randf() * TAU) * 1.5
				b.prev = b.pos
		return
	if k == BOSS and Flucht.AN:
		Flucht.umruehrer(self, e)
		return
	if k == DECKEL:
		_lid(e)
		return
	if k == SCHLEMMER:
		_gourmet(e)
		return
	var sp := E_SPEED[k] * TICK * ((0.8 if k == BOSS else 0.5) if slow else 1.0) * _eile(e)
	var to_k := kp - e.pos
	var dist := to_k.length()
	var weit := Fragen.WURF if e.frage == Fragen.FERN and k == WERFER else E_REACH[k]
	var reach := E_REACH[k] + 0.7
	if k != WERFER:
		if (tick + e.id) % 4 == 0 or (e.target != null and (e.target.dead > 0.0 or e.target.gone)):
			e.target = null if _draengelt(e) else _friend_near(e.pos, reach + (1.6 if k != BOSS else 0.5), e.frage == Fragen.SCHNELL and k != BOSS and e.slow_t <= 0.0)
		if e.target != null: # Truppen und Diener halten den Gegner auf
			var d2 := e.target.pos.distance_squared_to(e.pos)
			if d2 < reach * reach:
				if e.cd <= 0.0:
					e.cd = E_INTERVAL[k]
					_swing(e, e.target.pos)
					_strike(e)
				if k != BOSS: # Den Boss hält niemand auf.
					return
			elif k != BOSS:
				e.pos = e.pos.move_toward(e.target.pos, sp)
				return
	for g in golems: # Der Golem zieht alle in seiner Nähe auf sich
		var d2 := g.pos.distance_squared_to(e.pos)
		if k == WERFER:
			if d2 < (weit + 2.5) * (weit + 2.5) and e.cd <= 0.0:
				e.cd = E_INTERVAL[k]
				_swing(e, g.pos)
				_hurt_friend(g, _enemy_dmg(e))
				return
		elif k != BOSS and d2 < 25.0 and not _draengelt(e):
			e.pos = e.pos.move_toward(g.pos, sp)
			return
	if e.pack != null and not e.pack.attack: # streift mit der Gruppe umher
		var at := e.pack.pos + e.off
		e.pos = e.pos.move_toward(at, sp * (0.8 if at.distance_squared_to(e.pos) < 4.0 else 1.2))
		return
	if dist > KETTLE_R + weit:
		var dir := to_k / dist
		if e.pack != null:
			match e.pack.style:
				1: # umkreist den Kessel und zieht den Kreis enger
					if dist > 4.5:
						dir = dir.rotated(e.pack.spin * 1.05)
						sp *= 1.25
				2: # kurzer Stillstand, dann Sturmlauf
					sp *= 0.25 if fmod(time + e.pack.size, 3.0) < 1.2 else 1.75
		e.pos += dir * sp
	else:
		if k == WERFER: # läuft beim Werfen seitlich weiter
			e.pos += to_k.orthogonal().normalized() * sp * (0.6 if e.id % 2 else -0.6)
			if dist < weit - 1.0:
				e.pos -= to_k / dist * sp * 0.5
		if e.cd <= 0.0:
			e.cd = E_INTERVAL[k]
			var brave := _brave(e.pos) if k == WERFER and combo(Geschmack.HERZHAFT) > 0 else null
			if brave != null:
				_swing(e, brave.pos)
				_hurt_friend(brave, _enemy_dmg(e))
				return
			_swing(e, kp)
			_hurt_kettle(k, _enemy_dmg(e))
			if k == BOSS:
				_ruehren()
			if has(RACHE) and not over:
				_hurt(e, M_DMG * _dps_grow() * 2.5, SRC_FUND)

## Der Umrührer schlägt XP aus dem Topf.
func _ruehren() -> void:
	var loot := minf(maxf(0.0, earned - last_at), 5.0 + _gap(player_level) * 0.08)
	earned -= loot
	stolen += loot
	if record_events:
		events.append({"e": "stir", "n": loot})

## Der Deckel springt auf den Kessel und bleibt sitzen, bis die Anführer ihn herunterprügeln.
func _lid(e: Unit) -> void:
	if e.air > 0.0:
		_glide(e)
		if e.air <= 0.0 and e.look == 0 and Flucht.AN:
			Flucht.deckel_landet(self, e)
		elif e.air <= 0.0 and e.look == 1:
			e.home = e.hp
			e.cd = 1.0
			if record_events:
				events.append({"e": "lid", "pos": kp})
		return
	match e.look:
		0:
			var d := e.pos.distance_to(kp)
			if Flucht.AN:
				Flucht.deckel(self, e)
			elif d > 5.0:
				e.pos = e.pos.move_toward(kp, E_SPEED[DECKEL] * TICK)
			else:
				e.look = 1
				_fling(e, e.pos, kp, 0.7)
		1:
			if e.cd <= 0.0:
				e.cd = E_INTERVAL[DECKEL]
				_swing(e, kp)
				_hurt_kettle(DECKEL, _enemy_dmg(e) * (Flucht.SITZ_WUCHT if Flucht.AN else 1.0))
			if e.home - e.hp > e.max_hp * 0.2:
				e.look = 2
				flucht_t = 0.0 # befreit, das gibt neuen Schwung
				e.hold = 7.0
				_fling(e, kp, kp + Vector2.from_angle(heading + rng.randf_range(-1.2, 1.2)) * 8.5, 0.9)
				_spots()
				_spit([10, 0, 0, 0]) # aufgestaut
				if record_events:
					events.append({"e": "lidoff"})
		2:
			e.hold -= TICK
			if e.hold <= 0.0:
				e.look = 0

## Der Feinschmecker frisst einen Anführer nach dem anderen und wird davon größer.
## Nach FULL Bissen ist er satt, rülpst alle wieder aus und döst. Das ist die Gelegenheit, ihm richtig wehzutun.
func _gourmet(e: Unit) -> void:
	if e.home > 0.0:
		e.home -= TICK
		return
	if Flucht.AN and Flucht.schlemmer(self, e):
		return
	e.hold -= TICK
	var prey: Unit = null
	var bd := Flucht.HUNGER if Flucht.AN else 260.0
	var wild := Flucht.hitze(self) > 1.0 # keine Geduld mehr zum Fressen, jetzt will er den Topf
	for u in troops:
		if not wild and u.dead <= 0.0 and u.air <= 0.0:
			var d := u.pos.distance_squared_to(e.pos)
			if d < bd:
				bd = d
				prey = u
	var goal := prey.pos if prey != null else kp
	if prey != null and bd < 4.4:
		if e.hold <= 0.0:
			e.hold = 2.5
			e.look += 1
			eaten += 1
			e.ttl += 2.5 if prey.kind in [GEIST, RITTER, POLTER, SCHIFF] else 1.0 # Geister liegen schwer im Magen
			e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.01)
			prey.dead = 12.0
			_swing(e, prey.pos)
			if record_events:
				events.append({"e": "eat", "pos": prey.pos, "kind": prey.kind})
			if e.ttl >= FULL:
				e.ttl = 0.0
				e.look = maxi(0, e.look - 4)
				e.home = NAP
				for u in troops:
					u.dead = minf(u.dead, 0.5)
				if record_events:
					events.append({"e": "burp", "pos": e.pos})
				return
	elif e.pos.distance_to(goal) > (KETTLE_R + 1.4 if prey == null else 0.5):
		var to := (goal - e.pos).normalized()
		if e.pos.distance_to(kp) < KETTLE_R + 1.6 and to.dot(kp - e.pos) > 0.0:
			to = to.rotated(1.4)
		e.pos += to * E_SPEED[SCHLEMMER] * (1.3 if Flucht.AN and prey == null else 1.0) * TICK * (0.85 if e.slow_t > 0.0 else 1.0)
	if e.cd <= 0.0:
		var n := 0
		for u in minions:
			if not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < 6.5:
				_hurt_friend(u, _enemy_dmg(e))
				n += 1
				if n >= 6:
					break
		if e.pos.distance_to(kp) < KETTLE_R + 2.0:
			_hurt_kettle(SCHLEMMER, _enemy_dmg(e) * (1.0 + 0.08 * e.look))
			n += 1
		if n > 0:
			e.cd = E_INTERVAL[SCHLEMMER]
			_swing(e, e.pos)

## Schläger treffen einen, Kolosse und der Boss alle in der Nähe.
func _strike(e: Unit) -> void:
	var d := _enemy_dmg(e)
	var tg := e.target
	_hurt_friend(tg, d)
	if gewuerze[Karten.MEERRETTICH] and Karten.schmeckt(tg.kind, Geschmack.HERZHAFT):
		_hurt(e, _troop_dmg(tg.kind) * Karten.DORNEN, tg.kind + 1 if tg.kind < KINDS else SRC_MIX)
	if e.kind == KOLOSS or e.kind == BOSS:
		var r := 1.6 if e.kind == KOLOSS else 3.2
		var n := 0
		for u in minions:
			if u != tg and not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(tg.pos) < r * r:
				_hurt_friend(u, d)
				n += 1
				if n >= (3 if e.kind == KOLOSS else 8):
					return

func _enemy_dmg(e: Unit) -> float:
	return E_DMG[e.kind] * (1.0 + 0.5 * (bosses / 3) if is_boss(e.kind) else (1.0 + E_DMG_UP * _tier()) * pow(ENDLESS_DMG, _late())) * (Fragen.FERN_DMG if e.frage == Fragen.FERN and e.kind == WERFER else 1.0) * (WUT if boss_mad and is_boss(e.kind) else 1.0) * (1.0 + STUFE_DMG * stufe) * (Karten.HONIG_SCHLAG if gewuerze[Karten.HONIG] and e.slow_t > 0.0 else 1.0)

func _swing(e: Unit, to: Vector2) -> void:
	if record_events:
		events.append({"e": "swing", "id": e.id})
		if e.kind == WERFER:
			events.append({"e": "throw", "from": e.pos, "to": to})

func _hurt_kettle(k: int, dmg: float) -> void:
	dmg *= (1.0 - K_ARMOR[stage()]) * minf(1.0, SCHON + (1.0 - SCHON) * time / GRACE) # Schonfrist am Anfang
	dmg *= _shield()
	if is_boss(k):
		dmg *= Flucht.hitze(self)
	if flucht == Flucht.KEUCHT and not lid_on():
		dmg *= Flucht.SCHWACH
	if lid_on() and k != DECKEL: # unter dem Deckel ist der Kessel auch ein wenig geschützt
		dmg *= 0.5
	if k != BOSS and k != DECKEL and k != SCHLEMMER:
		# Schon wenige Durchgekommene hinterlassen sichtbare Risse, dafür bricht der Kessel im Gedränge
		# nicht in Sekunden zusammen: So sieht man die Gefahr kommen und kann sich noch erholen.
		press += dmg
		dmg *= LEAK / (1.0 + press / SOFT)
	hurt_by[k] += dmg
	recent_hurt[k] += dmg
	_merken(k, dmg)
	hp -= dmg
	if record_events:
		events.append({"e": "kettle", "dmg": dmg, "kind": k})
	if relic(R_DRUCK) and not vented and hp > 0.0 and hp < max_hp / 3.0: # Relikt "Überdruck"
		vented = true
		_blast(kp, 8.5, M_DMG * _dps_grow() * 8.0, SRC_FUND)
		if not lid_on():
			_spit([10, 0, 0, 0])
		if record_events:
			events.append({"e": "vent"})
	if hp <= 0.0 and has(FLICKEN) and not patched:
		patched = true
		hp = max_hp * 0.4
		if record_events:
			events.append({"e": "patched"})
	if hp <= 0.0 and not over:
		hp = 0.0
		over = true
		won = bosses >= 3 # in der Endlosrunde ist der Sieg schon sicher


func _notieren() -> void:
	fragen_log.append([fragen[wave], Fragen.antwort(self, fragen[wave]) if fragen[wave] >= 0 else 0.0, 0.0, count.duplicate(), wave_kinds[wave]])

## Welche Frage hat dem Kessel zugesetzt? Für den Hinweis nach einer Niederlage.
func _merken(k: int, dmg: float) -> void:
	if not fragen_log.is_empty():
		fragen_log[-1][2] += dmg / max_hp
	if wer >= 0 and not is_boss(k):
		recent_frage[wer] += dmg

## Schiebt Figuren auseinander, die im selben Feld stehen.
func _separate(list: Array[Unit]) -> void:
	var cells := {}
	for a in list:
		if a.gone or a.air > 0.0 or a.emerge > 0.0:
			continue
		var c := _cell(a.pos)
		if not cells.has(c):
			cells[c] = [a]
			continue
		var here: Array = cells[c]
		for b: Unit in here:
			var d := a.pos - b.pos
			var need := E_SIZE[a.kind] + E_SIZE[b.kind] if a.src < 0 else 0.62
			var l := d.length_squared()
			if l < need * need and l > 0.0001:
				l = sqrt(l)
				var push := d / l * (need - l) * 0.5
				if a.kind != NEST and not is_boss(a.kind) or a.src >= 0:
					a.pos += push
				if b.kind != NEST and not is_boss(b.kind) or b.src >= 0:
					b.pos -= push
		here.append(a)

# ---------------------------------------------------------------- Combos

func schmeckt(k: int, g: int) -> bool:
	if k < KINDS:
		return Geschmack.VON[k].has(g)
	return k < ALL_KINDS and MIX[k - KNOCHEN].any(func(part: int) -> bool: return Geschmack.VON[part].has(g))

## Würzt einen Treffer, bevor er ankommt.
func _season(e: Unit, dmg: float, src: int) -> float:
	if e.slow_t > 0.0 and combo(Geschmack.SCHLEIMIG) >= 2:
		dmg *= SCHLEIM_MEHR
	var z := zunge[src]
	if z == 0:
		return dmg
	if z & 1 << Geschmack.SCHLEIMIG:
		e.slow_t = maxf(e.slow_t, SCHLEIM_ZEIT)
	if nachher:
		return dmg
	if z & 1 << Geschmack.SCHARF:
		_ignite(e, dmg * SCHARF_BRAND)
	if z & 1 << Geschmack.SPRITZIG:
		treffer += 1
		if treffer % SPRITZ_JEDER == 0:
			dmg *= SPRITZ_MAL
		if combo(Geschmack.SPRITZIG) == 3:
			_hop(e, dmg * SPRITZ_SPRUNG, src)
	return dmg

## Der Treffer springt auf den nächsten Nachbarn über.
func _hop(e: Unit, dmg: float, src: int) -> void:
	var best: Unit = null
	var bd := 9.0
	for o in enemies:
		if o != e and not o.gone and o.emerge <= 0.0:
			var d := o.pos.distance_squared_to(e.pos)
			if d < bd:
				bd = d
				best = o
	if best == null:
		return
	nachher = true
	_hurt(best, dmg, src)
	nachher = false

## Was die Combos aus einem Besiegten machen.
func _last_bite(e: Unit) -> void:
	if combo(Geschmack.SPRITZIG) >= 2:
		rausch = minf(0.5, rausch + SPRITZ_RAUSCH)
	if e.burn_t > 0.0 and combo(Geschmack.SCHARF) >= 2:
		_spread_fire(e)
	var k := combo(Geschmack.KNALLIG)
	if k > 0 and not is_boss(e.kind) and (kills % KNALL_JEDER == 0 or k == 3 and in_blast):
		var before := nachher
		nachher = true
		_blast(e.pos, 2.2, e.max_hp * KNALL_TEIL, SRC_FUND)
		nachher = before

## Solange ein Herzhafter steht, kommt weniger am Kessel an.
func _shield() -> float:
	return HERZ_SCHUTZ if combo(Geschmack.HERZHAFT) == 3 and _brave(kp) != null else 1.0

## Ein Herzhafter in Reichweite, der sich vor den Kessel wirft.
func _brave(from: Vector2) -> Unit:
	for u in troops:
		if u.dead <= 0.0 and u.air <= 0.0 and u.pos.distance_squared_to(from) < 144.0 and schmeckt(u.kind, Geschmack.HERZHAFT):
			return u
	return null

# ---------------------------------------------------------------- Zusammenspiele, siehe duo.gd

## Schreibt einem Zusammenspiel seinen Anteil an einem Treffer gut, nur für die Auswertung.
func _gut(i: int, e: Unit, dmg: float, anteil: float) -> void:
	duo_dmg[i] += minf(dmg, e.hp) * anteil
	_duo_zeigen(i, e)

## Ein Treffer, den es ohne das Zusammenspiel gar nicht gäbe
## Meldet der Anzeige höchstens viermal je Sekunde, wo ein Zusammenspiel gerade trifft
func _duo_zeigen(i: int, e: Unit) -> void:
	if not record_events:
		return
	if _duo_gezeigt.is_empty():
		_duo_gezeigt.resize(Duo.ANZAHL)
		_duo_gezeigt.fill(-1.0)
	if time - _duo_gezeigt[i] >= 0.25:
		_duo_gezeigt[i] = time
		events.append({"e": "duo_trifft", "i": i, "id": e.id, "pos": e.pos})

func _duo_hurt(i: int, e: Unit, dmg: float, src: int) -> void:
	duo_jetzt = i
	_hurt(e, dmg, src)
	duo_jetzt = -1

func _kegeln(u: Unit) -> void:
	for o in troops:
		if o.kind != SKELETT or o.dead > 0.0 or o.air > 0.0 or u.done.has(o.id) or o.pos.distance_squared_to(u.pos) > 6.0:
			continue
		u.done[o.id] = true
		var n := 0
		for e in enemies:
			if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(o.pos) < 49.0:
				if record_events:
					events.append({"e": "shot", "from": o.pos, "id": e.id, "to": e.pos, "src": SRC_SKELETT, "t": 0.2, "r": 0.0})
				_duo_hurt(Duo.KEGELN, e, _troop_dmg(SKELETT) * KEGEL_WURF, SRC_SKELETT)
				n += 1
				if n >= 4:
					break

func _mittanzen(u: Unit, r: float) -> void:
	for o in troops:
		if o.dead > 0.0 or o.air > 0.0 or o.pos.distance_squared_to(u.pos) > r * r * 1.7:
			continue
		if o.kind == HUHN and duos[Duo.EIERTANZ]:
			var ziel := _densest(o.pos, 13.0)
			if ziel != null:
				_shoot(o.pos, ziel, _troop_dmg(HUHN) * EIER_MAL, SRC_HUHN, 0.5, 2.4)
				hits[-1].duo = Duo.EIERTANZ
		elif o.kind == SKELETT and duos[Duo.KNOCHENTANZ]:
			_swinging(o)
			var n := 0
			for e in enemies:
				if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(o.pos) < 9.0:
					_duo_hurt(Duo.KNOCHENTANZ, e, _troop_dmg(SKELETT) * TANZ_HIEB, SRC_SKELETT)
					n += 1
					if n >= 5:
						break

func _ableiten(t: Unit, dmg: float) -> void:
	if t.griff <= time:
		return
	var n := 0
	for e in enemies:
		if e != t and not e.gone and e.griff > time and e.pos.distance_squared_to(t.pos) < 20.0:
			if record_events:
				events.append({"e": "shot", "from": t.pos, "id": e.id, "to": e.pos, "src": SRC_IRRLICHT, "t": 0.2, "r": 0.0})
			_duo_hurt(Duo.ABLEITER, e, dmg, SRC_IRRLICHT)
			n += 1
			if n >= 7:
				return

func _laden() -> void:
	for g in troops:
		if g.kind != GOLEM or g.dead > 0.0 or g.air > 0.0:
			continue
		g.look += 1
		if g.look < STROM_LADUNG:
			continue
		g.look = 0
		var n := 0
		for e in enemies:
			if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(g.pos) < 42.0:
				if record_events:
					events.append({"e": "shot", "from": g.pos, "id": e.id, "to": e.pos, "src": SRC_IRRLICHT, "t": 0.2, "r": 0.0})
				_duo_hurt(Duo.STROM, e, _troop_dmg(GOLEM) * STROM_TEIL, SRC_GOLEM)
				n += 1
				if n >= 6:
					break

func _spread_poison(e: Unit) -> void:
	var n := 0
	for o in enemies:
		if o != e and not o.gone and o.poison_t <= 1.0 and o.pos.distance_squared_to(e.pos) < 7.0:
			_poison(o, e.poison)
			n += 1
			if n >= 2:
				return

func _nachruecken(at: Vector2) -> void:
	for o in troops:
		if o.kind == SCHLEIM and o.dead > 0.0:
			o.dead = 0.0
			o.hp = o.max_hp
			o.cd = 1.0
			o.look = 9
			o.hold = 1.0
			_fling(o, kp, at, 0.6)
			if record_events:
				events.append({"e": "rise", "id": o.id, "pos": at, "kind": SCHLEIM, "from": kp})
			return

# ---------------------------------------------------------------- Auswertung

## Wer hat den Kessel in der letzten Minute zerstört, und was hat gefehlt?
func defeat_reason() -> Dictionary:
	var top := 0
	var sum := 0.0
	for i in recent_hurt.size():
		sum += recent_hurt[i]
		if recent_hurt[i] > recent_hurt[top]:
			top = i
	var share := int(round(100.0 * recent_hurt[top] / maxf(sum, 1.0)))
	var n := troops.size()
	var tip := ""
	match top:
		SCHLAEGER:
			tip = "Es kamen zu viele durch. Bombenschleime, Pilze oder ein Golem helfen gegen Gruppen, Hitze bringt Gefallene schneller zurück."
		WERFER:
			tip = "Werfer bleiben auf Abstand. Krähen, Irrlichter und springende Schleime erreichen sie, ein Golem lenkt sie ab."
		KOLOSS:
			tip = "Kolosse halten viel aus. Es fehlte Schaden: Stufen oder Kraft." if n > 8 else "Kolosse halten viel aus. Mehr Figuren hätten sie vor dem Kessel aufgehalten."
		BOSS:
			tip = "Er rührt dir XP aus dem Kessel, solange er steht. Hier fehlte Schaden: Stufen oder Kraft."
		DECKEL:
			tip = "Solange er auf dem Kessel sitzt, kommt nichts heraus. Zähe Truppen halten durch und prügeln ihn herunter."
		SCHLEMMER:
			tip = "Er frisst deine Truppen, eine nach der anderen. Dagegen helfen viele Figuren und Hitze, damit schnell Nachschub kommt."
	# Stellte vor allem eine Frage den Kessel vor Probleme, sagt der Hinweis, was gegen sie gefehlt hat.
	var q := recent_frage.find(recent_frage.max())
	var helfer: Array[int] = []
	if recent_frage[q] > 0.3 * maxf(sum, 1.0):
		var da := Fragen.antwort(self, q)
		tip = Fragen.FEHLT[q] if da < 3.0 else Fragen.SCHWACH[q]
		for k: int in Fragen.HILFT[q]:
			if da < 3.0 and count[k] == 0 and not merged.has(k) and open_troops.has(k):
				helfer.append(k)
	else:
		q = -1
	return {"kind": top, "share": share, "tip": tip, "frage": q, "helfer": helfer}

func fingerprint() -> String:
	var a: Array = [tick, xp_bonus, mixes, bosses, hp, kills, earned, dealt, hurt_by, won, finds, level, gewuerze, handel_, meister, duo_dmg, skill_dmg]
	for e in enemies:
		a.append(e.pos)
	return str(a).md5_text()
