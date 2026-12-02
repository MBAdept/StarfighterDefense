class_name StationData
extends RefCounted
## Zustand einer Raumstation (Tanken/Reparieren).

var id := 0
var name := ""
var orbit_radius := 160.0
var angle := 0.0
var angular_speed := 0.0
var integrity := 100.0          ## [FREI] sinkt, solange Fighter unverteidigt angreifen
var destroyed := false
var attacker := -1              ## Schwadron-ID des Angreifers (-1 = keiner)
var destroyed_at := -1.0        ## Strategiezeit der Zerstörung (Wiederaufbau: die zuerst zerstörte)
var shop := false               ## [Vorgabe 0.15.0] Shop-Station: nur Einkaufen (kein Tanken, keine Reparatur)
var occupied := false           ## [Vorgabe 0.14.2] besetzt: Integrität 0, die Fighter des Angreifers halten die Station


func map_pos() -> Vector2:
	return Vector2(cos(angle), sin(angle)) * orbit_radius
