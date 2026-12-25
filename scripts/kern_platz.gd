class_name KernPlatz
extends Platz
## Im Versuch darf es dicht sein: niemand rückt auseinander, das spart bei Hunderten die meiste Zeit.

func rechne(_delta: float) -> void:
	w.kettle.sorting_offset = 2.6
