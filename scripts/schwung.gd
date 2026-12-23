class_name Schwung
## Wie weit sich ein Run gesteigert hat. Musik, Kesselgang und Kampf lesen alle hier, damit sie zusammenpassen.
## Gemessen (16 Läufe der Bots): Boss 1 um Level 12, Boss 2 um Level 20, Boss 3 um Level 27.

const LEVEL: Array[int] = [0, 8, 15, 22] # ab diesem Level (Sim.player_level) gilt die Stufe
const FAKTOR: Array[float] = [1.0, 1.05, 1.1, 1.15] # so viel schneller als Stufe 1

## 0 bis 3
static func stufe(level: int) -> int:
	var s := 0
	while s < LEVEL.size() - 1 and level >= LEVEL[s + 1]:
		s += 1
	return s

static func faktor(level: int) -> float:
	return FAKTOR[stufe(level)]
