class_name ShowFigures
extends RefCounted
# The vocabulary of the stage, without a clock of its own: figures for the towers behind the DJ, the stage roof's
# spots and the delay towers, the rhythms that travel through a group on the beat, and the steps heads take on the
# beat. The designer (designer.gd) chooses from it; the director plays what it chose.
#
# Stage figures read on their own, with the hall beams and the stage row switched off and the washes low.

# name: the group that carries it
const STAGE := {
	"crossing_planes": "back",   # two fans from the towers cross slowly over the crowd
	"held_rake": "back",         # an asymmetric rake, held
	"opening_columns": "back",   # upright columns that open in width, then lean down into the hall
	"roof_cross": "roof",        # the roof spots weave: neighbours lean opposite ways, reaching out into the hall
	"roof_fan": "roof",          # a mirrored fan from the roof that widens and reaches further
}

# How light travels through a group on the beat. "hold" is no rhythm: the group burns.
const ROUTES := ["across", "centre", "ladder", "alternate", "pingpong", "fill", "bounce", "split", "pump", "sparkle"]
const CALM_ROUTES := ["hold", "fill", "centre", "pump"]

# How heads move on the beat: in steps, never on a clock of their own. Each step lands on the beat.
const MOTIONS := ["still", "scissors", "nod", "fan", "ladder", "wave"]

# The rhythm of a group: its light travels between its fixtures on the beat. rate 1 plays quarters, 2 eighths,
# 4 sixteenths. Returns 0..1 for a fixture at u (0..1 along its group) in row.
static func chase(route: String, group: String, row: int, u: float, grid: float, rate: float, mirror: float) -> float:
	if route == "hold": return 1.0
	var step := floori(grid * rate)
	if mirror < 0.0: step = -step
	var station := clampi(floori(u * 8.0), 0, 7)
	var on := false
	match route:
		"across": on = posmod(station - step, 4) == 0                       # two lights travel across, half a rig apart
		"centre": on = mini(3, floori(absf(u - 0.5) * 8.0)) == posmod(step, 4)   # rings from the middle out
		"ladder": on = (row if group == "back" else mini(3, floori(u * 4.0))) == posmod(step, 4)   # bottom to top
		"alternate": on = posmod(station + step, 2) == 0                    # odd and even trade places
		"pingpong":
			var at := posmod(step, 14)
			on = station == (at if at < 8 else 14 - at)
		"fill": on = station <= posmod(step, 8)                             # one by one on until all burn, then again
		"pump": return pump(grid * rate)                                    # the sidechain of the track, in light
		"sparkle":
			var tick := floori(grid * 4.0)
			on = posmod(hash("%d:%d:%d" % [tick, station, row]), 4) == 0
			if on: return 1.0 - smoothstep(0.0, 0.25, fposmod(grid * 4.0, 1.0)) * 0.8
		"bounce":
			var at := posmod(step, 6)
			on = mini(station, 7 - station) == (at if at < 4 else 6 - at)
		"split": on = (u < 0.5) == (posmod(step, 2) == 0)                    # left and right trade places on the beat
	if not on: return 0.12   # the figure stays readable between the hits
	return 1.0 - smoothstep(0.6, 0.98, fposmod(grid * rate, 1.0)) * 0.7

# Dark on the kick, swelling back up before the next one.
static func pump(grid: float) -> float:
	return 0.25 + 0.75 * smoothstep(0.05, 0.55, fposmod(grid, 1.0))

# A head's move on the beat, as [pan, tilt] in radians on top of its figure. beats: how long a step lasts.
# size: how far the steps reach (0 holds still). The move lands in the first fifth of the step.
static func step(motion: String, index: int, row: int, u: float, xn: float, grid: float, beats: float, size: float, mirror: float) -> Vector2:
	if size <= 0.0 or motion == "still": return Vector2.ZERO
	var n := floori(grid / beats)
	var land := smoothstep(0.0, 0.2, fposmod(grid / beats, 1.0))
	return _step_at(motion, n - 1, index, row, u, xn, mirror).lerp(_step_at(motion, n, index, row, u, xn, mirror), land) * size

static func _step_at(motion: String, n: int, index: int, row: int, u: float, xn: float, mirror: float) -> Vector2:
	var side := 1.0 if posmod(n, 2) == 0 else -1.0
	match motion:
		"scissors": return Vector2(0.22 * side * (1.0 if index % 2 == 0 else -1.0) * mirror, 0.0)
		"nod": return Vector2(0.0, 0.16 * side)
		"fan": return Vector2(0.3 * xn * side, 0.0)
		"ladder": return Vector2(0.0, (float(posmod(n + row + floori(u * 4.0), 4)) - 1.5) * 0.1)
		"wave": return Vector2(sin((float(n) + u * 4.0) * PI * 0.5) * 0.24 * mirror, 0.0)
	return Vector2.ZERO

# Where a stage head aims in a figure, as a point in the hall. d: how far the figure has developed (0..1),
# e: how far it is ending. A group that supports or holds gets a calm figure of its own ("" as figure).
static func stage_target(figure: String, group: String, row: int, mount: Vector3, xn: float, u: float, d: float, e: float, mirror: float) -> Vector3:
	var side := -1.0 if mount.x < 0.0 else 1.0
	match group:
		"back":
			if row == 3: return Vector3(_lane(mount.x + mirror * (u - 0.5) * 16.0 * d), 12.0, 18.0)   # the spot on top: high
			var height := 6.0 + row * 3.0   # above the crowd: from the DJ's eyes low beams pile up on the horizon
			match figure:
				"crossing_planes":
					var swing := (1.0 if side < 0 else -1.0) * lerpf(3.0, 9.0, d) * (1.0 - e * 0.6)
					return Vector3(_lane(mount.x * 1.6 + swing), height + d * 1.5, 26.0)
				"held_rake":
					var lean := mirror * lerpf(4.0, 13.0, d) * (1.0 - e * 0.5)
					return Vector3(_lane(mount.x * 1.4 + lean), 5.0 + u * 5.0 + row * 2.0, 22.0 - u * 6.0)
				"opening_columns":
					var wide := lerpf(1.1, 2.0, smoothstep(0.0, 0.5, d))
					var reach := smoothstep(0.4, 1.0, d) * (1.0 - e * 0.5)
					return Vector3(_lane(mount.x * wide), lerpf(14.0, 7.0 + row * 2.5, reach), lerpf(mount.z + 9.0 + row * 2.0, 24.0, reach))
			return Vector3(_lane(mount.x * 1.6), 7.0 + row * 2.5, 30.0)   # a calm fan to the back of the hall
		"roof":
			match figure:
				"roof_cross":
					var lean := (1.0 if roundi(u * 11.0) % 2 == 0 else -1.0) * mirror * lerpf(2.5, 6.0, d)
					return Vector3(mount.x * 1.15 + lean, 0.0, lerpf(-24.0, 4.0, d * (1.0 - e)))
				"roof_fan":
					var width := lerpf(10.0, 22.0, d) * (1.0 - e * 0.4)
					return Vector3(xn * width + mirror * d * 3.0, 0.0, lerpf(-24.0, 14.0, d * (1.0 - e * 0.6)) - absf(xn) * 4.0)
			return Vector3(xn * 13.0, 0.0, -24.0 + absf(xn) * 6.0)   # the deck and the front of the crowd
		"delay":
			var fan := (u - 0.5) * 10.0
			if figure == "held_rake": return Vector3(mount.x * 0.8 + fan + mirror * 5.0 * d, 14.0, mount.z - 14.0)
			return Vector3(mount.x + fan, 14.5, mount.z - 6.0 + (u - 0.5) * 8.0)   # nearly upright
		"rear":
			return Vector3(_lane(mount.x * 1.3 + mirror * d * 4.0), 6.0, -18.0)   # towards the stage, above the crowd
		"side":
			return Vector3(-side * 6.0, mount.y + 1.5, mount.z + (u - 0.5) * 4.0 + mirror * d * 3.0)   # parallel lines across
	return Vector3.INF

# Across the hall without piling up at a wall: a soft limit keeps every head's order and some of its spacing.
static func _lane(x: float) -> float:
	return 23.0 * tanh(x / 23.0)

# Whether a stage head takes part: making room for a sightline is a choice, not a flash.
static func stage_on(figure: String, group: String, row: int) -> bool:
	if figure == "roof_fan" and group == "back": return row >= 2   # only the upper heads; the booth stays clear
	if figure == "roof_cross" and group == "back": return row != 0
	return true
