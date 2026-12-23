class_name Geschmack
## Sichtbare Combos im Run: Jede Truppe hat zwei von sechs Geschmäckern. Gezählt werden Arten, nicht Figuren.
## Ab zwei, drei und vier Arten mit demselben Geschmack ändert sich eine Regel, die Regeln selbst stehen in sim.gd.
## Jedes Paar gibt es nur einmal. Drei Paare fehlen, sie passen nicht zusammen:
## Scharf und Herzhaft, Knallig und Spukig, Schleimig und Spritzig.

enum { SCHARF, KNALLIG, SPUKIG, SCHLEIMIG, HERZHAFT, SPRITZIG }
const ANZAHL := 6
const NAMES: Array[String] = ["Scharf", "Knallig", "Spukig", "Schleimig", "Herzhaft", "Spritzig"]
const COLOR: Array[Color] = [Color("e8402c"), Color("ff5fae"), Color("8f6bd8"), Color("5fb83a"), Color("c07a38"), Color("ffc93a")]
## Reihenfolge wie die Truppen in sim.gd
const VON: Array = [
	[SPUKIG, HERZHAFT], # Skelett
	[KNALLIG, SCHLEIMIG], # Bombenschleim
	[SCHARF, SPUKIG], # Irrlicht
	[KNALLIG, HERZHAFT], # Golem
	[SPUKIG, SPRITZIG], # Krähen
	[SPUKIG, SCHLEIMIG], # Geist
	[SCHLEIMIG, HERZHAFT], # Pilz
	[SCHARF, KNALLIG], # Feuerteufel
	[HERZHAFT, SPRITZIG], # Rollmops
	[SCHARF, SPRITZIG], # Trommelhase
	[SCHARF, SCHLEIMIG], # Krake
	[KNALLIG, SPRITZIG]] # Suppenhuhn
const MAX_STUFE := 3
## Was ab Stufe 1, 2 und 3 gilt, jede behält die vorigen. Werte: sim.gd, "Combos"
const REGEL: Array = [
	["Scharfe Treffer zünden an", "Feuer springt über, wenn einer fällt", "Feuer geht nie mehr aus"],
	["Jeder sechste Besiegte platzt", "Jeder Knall wirft alle um", "Kettenreaktion: Wer im Knall fällt, platzt auch"],
	["Spukige holen Besiegte auf deine Seite", "Auferstandene schlagen viel härter zu", "Auferstandene bleiben für immer"],
	["Schleimige Treffer bremsen", "Gebremste stecken mehr ein", "Gebremste verlieren ständig Leben"],
	["Herzhafte fangen Würfe für den Kessel ab", "Herzhafte halten viel mehr aus", "Halber Schaden am Kessel, solange ein Herzhafter steht"],
	["Jeder vierte spritzige Treffer sitzt doppelt", "Jeder Besiegte macht alle kurz schneller", "Spritzige Treffer springen auf einen Zweiten über"]]

## Alle drei Regeln eines Geschmacks untereinander, für den Hinweis unter der Maus
static func erklaert(g: int, arten: int) -> String:
	var ts := TranslationServer
	var out: Array[String] = [ts.translate(NAMES[g])]
	for s in MAX_STUFE:
		out.append("%s %d: %s" % ["►" if arten >= s + 2 else "   ", s + 2, ts.translate(REGEL[g][s])])
	return "\n".join(out)

## Stufe 0 bis 3 bei so vielen Arten
static func stufe(arten: int) -> int:
	return clampi(arten - 1, 0, MAX_STUFE)
