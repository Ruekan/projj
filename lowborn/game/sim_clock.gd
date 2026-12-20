extends RefCounted
## Die alte Partie rechnet weiterhin mit 1 s/min. Aschenfurt verwendet 4 s/min.
const DAY := 1440
const WEEK := DAY*7
const FAST := 12
const PACE := 4
const STEP := 4 # Vier Entscheidungsgrenzen pro Spielminute.
const WALK := 66.0
const LOAD_FACTOR := 0.68


static func minutes(dt: float,seconds_per_minute: int,fast: bool) -> float:
	return dt*(FAST if fast else 1)/seconds_per_minute


static func pace(sneak: bool,sprint: bool) -> float:
	return 34.0 if sneak else (102.0 if sprint else WALK)


static func weekday(minute: int) -> int:
	return posmod(floori(float(minute)/DAY),7)+1


static func display(minute: int) -> String:
	var t := posmod(minute,DAY)
	return "%02d:%02d" % [t/60,t%60]
