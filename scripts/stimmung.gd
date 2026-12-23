class_name Stimmung
## Tageszeit, Licht, Wetter und Land je Akt. Jeder Akt geht fließend von der ersten zur zweiten Zeile, während er läuft.
## Nur die Umgebung wird gefärbt, nie die Figuren. Nachts wird es blau statt schwarz, sonst gehen die schwarzen Gegner unter.

## ton: Farbe des Lichts. sonne: wohin Schatten fallen (rechts, vorn) je Meter Höhe. schatten: wie dunkel. land_a, land_b: andere Bodenfarben,
## land: wie viel davon. nass: Pfützen. regen, sand, funken: Wetter. lampen: Fenster und Laternen leuchten. blitz: es gewittert.
const LEER := {"ton": Color(1, 1, 1), "sonne": Vector2(0.5, -0.2), "schatten": 0.0, "dunst": Color(0.5, 0.565, 0.6), "dunst_viel": 0.34,
	"land_a": Color(0.3, 0.4, 0.4), "land_b": Color(0.4, 0.45, 0.4), "land": 0.0, "nass": 0.0, "nebel": 1.0, "lampen": 0.0,
	"regen": 0.0, "sand": 0.0, "funken": 0.0, "blitz": 0.0}

const AKTE := {
	"friedhof": [
		[ # Der alte Friedhof: vom späten Nachmittag in die Dämmerung, am Ende fallen die ersten Tropfen
			{"ton": Color(1.10, 1.02, 0.90), "sonne": Vector2(0.9, -0.25), "schatten": 0.30, "nebel": 0.5},
			{"ton": Color(0.96, 0.95, 1.05), "sonne": Vector2(1.7, -0.45), "schatten": 0.16, "lampen": 0.8, "regen": 0.22, "nass": 0.25}],
		[ # Das Moor: Regen, dann Gewitter
			{"ton": Color(0.92, 0.98, 1.0), "land_a": Color(0.245, 0.335, 0.325), "land_b": Color(0.365, 0.405, 0.290), "land": 0.8, "nass": 0.6,
				"regen": 0.6, "nebel": 1.5, "lampen": 1.0, "dunst": Color(0.46, 0.55, 0.56), "dunst_viel": 0.5},
			{"ton": Color(0.84, 0.92, 1.04), "land_a": Color(0.225, 0.315, 0.335), "land_b": Color(0.330, 0.390, 0.310), "land": 0.85, "nass": 1.0,
				"regen": 1.0, "blitz": 1.0, "nebel": 1.8, "lampen": 1.0, "dunst": Color(0.40, 0.48, 0.55), "dunst_viel": 0.55}],
		[ # Vor dem Spukschloss: klare Mondnacht
			{"ton": Color(0.94, 0.95, 1.08), "land_a": Color(0.320, 0.350, 0.440), "land_b": Color(0.440, 0.405, 0.450), "land": 0.8, "nass": 0.2,
				"sonne": Vector2(-1.1, 0.35), "schatten": 0.34, "lampen": 1.0, "funken": 0.4, "nebel": 0.7, "dunst": Color(0.38, 0.40, 0.54), "dunst_viel": 0.45},
			{"ton": Color(0.90, 0.91, 1.11), "land_a": Color(0.315, 0.325, 0.440), "land_b": Color(0.450, 0.390, 0.455), "land": 0.9,
				"sonne": Vector2(-1.5, 0.45), "schatten": 0.38, "lampen": 1.0, "funken": 1.0, "nebel": 1.2, "dunst": Color(0.40, 0.37, 0.53), "dunst_viel": 0.5}],
		[ # Zugabe: Morgenrot
			{"ton": Color(1.16, 0.98, 0.94), "land_a": Color(0.420, 0.440, 0.350), "land_b": Color(0.560, 0.490, 0.390), "land": 0.6,
				"sonne": Vector2(-1.9, -0.4), "schatten": 0.30, "nebel": 1.4, "dunst": Color(0.80, 0.62, 0.60), "dunst_viel": 0.45},
			{"ton": Color(1.12, 1.07, 0.96), "land_a": Color(0.390, 0.470, 0.330), "land_b": Color(0.560, 0.540, 0.360), "land": 0.6,
				"sonne": Vector2(-0.9, -0.3), "schatten": 0.30, "nebel": 0.4, "dunst": Color(0.72, 0.68, 0.60), "dunst_viel": 0.35}],
	],
	"western": [
		[ # Mittag, die Schatten werden länger
			{"ton": Color(1.05, 1.04, 0.98), "sonne": Vector2(0.25, -0.12), "schatten": 0.34, "dunst": Color(0.80, 0.68, 0.60), "dunst_viel": 0.4},
			{"ton": Color(1.06, 0.99, 0.91), "sonne": Vector2(1.1, -0.3), "schatten": 0.32, "sand": 0.3, "dunst": Color(0.84, 0.64, 0.50), "dunst_viel": 0.45}],
		[ # Geisterstadt: Abendrot und Sandsturm
			{"ton": Color(1.06, 0.95, 0.89), "land_a": Color(0.660, 0.470, 0.390), "land_b": Color(0.760, 0.570, 0.430), "land": 0.5, "sonne": Vector2(1.7, -0.4), "schatten": 0.36,
				"sand": 0.45, "lampen": 0.7, "dunst": Color(0.84, 0.50, 0.38), "dunst_viel": 0.5},
			{"ton": Color(1.00, 0.87, 0.90), "land_a": Color(0.610, 0.440, 0.420), "land_b": Color(0.720, 0.530, 0.450), "land": 0.6, "sonne": Vector2(2.3, -0.5), "schatten": 0.30,
				"sand": 1.0, "lampen": 1.0, "dunst": Color(0.72, 0.42, 0.42), "dunst_viel": 0.62}],
		[ # Silbermine: Mondnacht
			{"ton": Color(0.93, 0.94, 1.06), "land_a": Color(0.400, 0.405, 0.490), "land_b": Color(0.520, 0.500, 0.540), "land": 0.85, "sonne": Vector2(-1.0, 0.3), "schatten": 0.38,
				"lampen": 1.0, "funken": 0.4, "dunst": Color(0.36, 0.38, 0.60), "dunst_viel": 0.5},
			{"ton": Color(0.89, 0.92, 1.09), "land_a": Color(0.380, 0.400, 0.495), "land_b": Color(0.500, 0.490, 0.555), "land": 0.9, "sonne": Vector2(-1.4, 0.4), "schatten": 0.40,
				"lampen": 1.0, "funken": 1.0, "dunst": Color(0.32, 0.34, 0.58), "dunst_viel": 0.55}],
		[ # Zugabe: Sonnenaufgang
			{"ton": Color(1.10, 1.01, 1.02), "land_a": Color(0.700, 0.540, 0.520), "land_b": Color(0.800, 0.660, 0.560), "land": 0.75, "sonne": Vector2(-2.0, -0.4), "schatten": 0.32,
				"dunst": Color(0.92, 0.66, 0.62), "dunst_viel": 0.5},
			{"ton": Color(1.08, 1.02, 0.94), "sonne": Vector2(-0.8, -0.25), "schatten": 0.34, "dunst": Color(0.84, 0.70, 0.60), "dunst_viel": 0.4}],
	],
	"krimi": [ # Licht und Dunkel bleiben, wie die Regeln sie brauchen. Hier ändern sich nur Farbe und Nässe.
		[{"dunst_viel": 0.0}, {"dunst_viel": 0.0, "regen": 0.2, "nass": 0.2}],
		[{"dunst_viel": 0.0, "ton": Color(1.04, 0.96, 1.08), "regen": 0.8, "nass": 0.7}, {"dunst_viel": 0.0, "ton": Color(1.06, 0.94, 1.10), "regen": 1.0, "nass": 1.0}],
		[{"dunst_viel": 0.0, "ton": Color(0.92, 1.05, 1.04), "nass": 0.6, "regen": 0.0}, {"dunst_viel": 0.0, "ton": Color(0.88, 1.06, 1.06), "nass": 0.7}],
	],
}

## Akt n einer Welt an der Stelle p (0 bis 1). Nach dem Morgenrot der Zugabe geht die Reise von vorn los.
static func jetzt(welt: String, n: int, p: float) -> Dictionary:
	var akte: Array = AKTE[welt]
	var z: Array = akte[n if n < akte.size() else (n - akte.size() + 1) % 3]
	var o := {}
	for k: String in LEER:
		o[k] = lerp(z[0].get(k, LEER[k]), z[1].get(k, LEER[k]), p)
	return o

## Welche Gegend zu Akt n gehört: 0, 1 oder 2.
static func gegend(n: int) -> int:
	return n % 3
