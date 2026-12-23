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

## Stufe 0 bis 3 bei so vielen Arten
static func stufe(arten: int) -> int:
	return clampi(arten - 1, 0, MAX_STUFE)

## So viele Arten braucht diese Stufe.
static func braucht(s: int) -> int:
	return s + 1
