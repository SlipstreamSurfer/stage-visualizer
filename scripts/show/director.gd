class_name ShowDirector
extends ShowMusic
# The director plays the rig. It reads the music (music.gd), keeps the story of the night (story.gd), lets the
# designer choose one cue at a time (designer.gd) and plays that cue on every fixture: the heads, washes, bars, the
# stage set, the trusses and the room. Between two cues it crossfades the way a lighting desk does.
# Moods per genre give each kind of music its colours, its pace, its strobes and its drop.

const L := preload("res://scripts/show/looks.gd")

# The genres here (Beatport's) and SV's moods.
const MOOD_OF := {
	"140-deep-dubstep-grime": "deepdubstep", "afro-house": "afro", "amapiano": "amapiano", "ambient-experimental": "ambient",
	"bass-club": "bassclub", "bass-house": "basshouse", "brazilian-funk": "brazilianfunk", "breaks-breakbeat-uk-bass": "breaks",
	"dance-pop": "dancepop", "deep-house": "deephouse", "dj-tools": "djtools", "downtempo": "downtempo", "drum-and-bass": "dnb",
	"dubstep": "dubstep", "electro": "electro", "electronica": "electronica", "funky-house": "funky",
	"hard-dance-hardcore-neo-rave": "harddance", "hard-techno": "hard", "house": "house", "indie-dance": "indiedance",
	"jackin-house": "jackin", "mainstage": "mainstage", "melodic-house-techno": "melodic", "minimal-deep-tech": "minimal",
	"nu-disco-disco": "nudisco", "organic-house": "organic", "progressive-house": "progressive", "psy-trance": "psytrance",
	"tech-house": "techhouse", "techno-peak-time-driving": "techno", "techno-raw-deep-hypnotic": "raw",
	"trance-main-floor": "trance", "trance-raw-deep-hypnotic": "trancedeep", "trap-future-bass": "trap", "uk-garage-bassline": "ukg",
}

# A mood is how a kind of music is lit: its colours, how fast things move, whether there are strobes, what a drop
# does. Every mood starts from BASE and overrides what makes it different.
const SETTLE := 3.0
const LATE := 10.0
const BASE := {
	"family": "House", "flow": false,
	"decay": 8.0, "speed": 0.9, "strobes": true, "strobeAt": 0.6, "strobeRate": 1.0,
	"level": 1.0, "haze": 1.0, "breathe": 0.0, "warm": 0.0, "wash": 0.0,
	"sceneKicks": 64, "sceneMin": 24.0, "paletteHold": 240.0,
	"drop": 1.0, "blinder": 1.0,
}
const CALM := {"strobes": false, "blinder": 0.3}
const MOODS := {
	"house": {"palettes": [[0xff7a1a, 0xff2a6a, 0x2a8aff, 0xffd02a], [0xff3a8a, 0x8a3aff, 0x2ad0ff, 0xff8a2a]], "decay": 6.0, "speed": 0.6, "strobeAt": 0.75},
	"deephouse": {"calm": true, "palettes": [[0x2a40d0, 0x8a30c0], [0xff9a40, 0xc03a50], [0x1890a0, 0x3a40c0]], "decay": 3.5, "speed": 0.3, "breathe": 0.45, "level": 0.8, "haze": 1.1},
	"techhouse": {"palettes": [[0xffffff, 0xff3a1a, 0xffb020, 0x2a6aff], [0x20e0a0, 0xffffff, 0xff2a8a, 0xffffff]], "decay": 9.0, "speed": 0.8},
	"funky": {"calm": true, "palettes": [[0xff2a8a, 0xffd02a, 0x2ad0ff, 0x8aff2a], [0xff7a1a, 0xff2a6a, 0xffe02a, 0x2a8aff]], "decay": 6.0, "speed": 0.7, "breathe": 0.3, "blinder": 0.7},
	"jackin": {"palettes": [[0xffb020, 0xff2a3a, 0x2a6aff, 0xffffff], [0xff3a8a, 0xffd02a, 0x2ad0ff, 0xffffff]], "decay": 8.0, "speed": 0.75, "strobeAt": 0.7},
	"afro": {"calm": true, "palettes": [[0xff8a20, 0xc8401a, 0x20a060, 0xd03a8a], [0xffb040, 0x8a3a1a, 0x1a8a8a, 0xff5a30]], "decay": 4.0, "speed": 0.45, "breathe": 0.5, "blinder": 0.5},
	"amapiano": {"calm": true, "palettes": [[0xffb030, 0x8a30c0, 0xff5a8a, 0x30a0c0], [0xff8a20, 0xc02a70, 0xffd060, 0x5a30c0]], "decay": 3.2, "speed": 0.35, "breathe": 0.5},
	"organic": {"palettes": [[0xffa040, 0xff5a3c, 0x2fd0b0, 0xd070ff]], "decay": 2.6, "speed": 0.3, "strobes": false, "breathe": 0.6, "haze": 0.8, "blinder": 0.6},
	"melodic": {"palettes": [[0x2a5aff, 0x20c0d0], [0xff9a30, 0xff3a6a], [0x8a40ff, 0x2a8aff], [0xffffff, 0x40a0ff]], "decay": 5.0, "speed": 0.45, "strobeAt": 0.8, "breathe": 0.3, "haze": 1.2, "sceneKicks": 128, "sceneMin": 40.0},
	"progressive": {"palettes": [[0x3a50ff, 0xc040ff], [0x20b0e0, 0xffc040], [0xff4a8a, 0x5a40ff], [0xffffff, 0x30c0c0]], "decay": 5.5, "speed": 0.5, "strobeAt": 0.75, "breathe": 0.2, "haze": 1.15, "sceneKicks": 128, "sceneMin": 36.0},
	"minimal": {"palettes": [[0xffffff, 0x2a6aff], [0xffffff, 0xff3a1a], [0x20e0c0, 0xffffff]], "decay": 9.0, "speed": 0.35, "level": 0.75, "strobeAt": 0.8, "sceneKicks": 128},
	"nudisco": {"calm": true, "palettes": [[0xff3aa0, 0xffc030, 0x30d0ff, 0xa040ff], [0xff5a30, 0xff30a0, 0xffe040, 0x40a0ff]], "decay": 5.0, "speed": 0.6, "breathe": 0.4, "blinder": 0.6},
	"indiedance": {"palettes": [[0xe02030, 0x7030d0], [0x20c0d0, 0xe02070], [0xffffff, 0xe02030]], "decay": 6.0, "speed": 0.5, "strobeAt": 0.8, "level": 0.9, "haze": 1.2},
	"dancepop": {"palettes": [[0xff3aa0, 0x30a0ff, 0xffe040, 0xffffff], [0xa040ff, 0xff5a30, 0x30e0d0, 0xffffff]], "decay": 7.0, "speed": 0.8},
	"mainstage": {"palettes": [[0xffffff, 0xff2a1a, 0x2a6aff, 0xffd020], [0xffffff, 0xff2a8a, 0x20d0ff, 0xff2a8a], [0xffa030, 0xffffff, 0x2a6aff, 0xffffff]], "decay": 9.0, "speed": 1.1, "level": 1.1, "strobeRate": 1.2, "strobeAt": 0.5},
	"electronica": {"calm": true, "palettes": [[0x20c0d0, 0xff5a3a], [0x8a40ff, 0xffe0a0], [0xffffff, 0x2a5aff]], "decay": 4.0, "speed": 0.35, "breathe": 0.5, "haze": 1.2, "sceneMin": 40.0},
	"downtempo": {"calm": true, "palettes": [[0xff9a40, 0x30a0a0], [0xa050d0, 0xff7a50], [0x3060c0, 0xffc070]], "decay": 2.4, "speed": 0.2, "breathe": 0.7, "level": 0.75, "blinder": 0.2, "sceneMin": 60.0},
	"djtools": {"palettes": [[0xffffff, 0x3a6bff], [0xffffff, 0xffa030]], "decay": 8.0, "speed": 0.6, "strobes": false},
	"techno": {"family": "Techno", "palettes": [[0xffffff, 0xff2a1a, 0x3a6bff, 0xff2a1a], [0xffffff, 0x3a6bff, 0x20d0ff, 0x3a6bff], [0xffa030, 0xffffff, 0xff2a1a, 0xffffff]]},
	"raw": {"family": "Techno", "palettes": [[0xffffff, 0x8fb4ff, 0xffffff, 0xb01810], [0xffffff, 0xb01810], [0xffffff, 0xffb060]], "decay": 10.0, "speed": 0.5, "haze": 1.1, "paletteHold": 360.0, "sceneKicks": 32, "sceneMin": 12.0},
	"electro": {"family": "Techno", "palettes": [[0x20e0ff, 0xff2030, 0xffffff, 0x20e0ff], [0xffffff, 0x3050ff, 0xff2030, 0xffffff]], "decay": 10.0, "speed": 0.9},
	"hard": {"family": "Hard", "palettes": [[0xff1a10, 0xffffff], [0xffffff, 0x3a6bff], [0xff1a10, 0xff7a10], [0xc020ff, 0xffffff]], "decay": 11.0, "speed": 1.4, "level": 1.1, "sceneMin": 20.0, "strobeRate": 1.4, "strobeAt": 0.4, "paletteHold": 180.0},
	"harddance": {"family": "Hard", "palettes": [[0xff1a10, 0xffffff, 0x60ff20, 0xffffff], [0xffffff, 0xff20a0, 0x2060ff, 0xff20a0], [0xffe020, 0xff1a10]], "decay": 14.0, "speed": 1.6, "level": 1.15, "sceneMin": 18.0, "strobeRate": 1.6, "strobeAt": 0.35, "paletteHold": 150.0},
	"trance": {"family": "Trance", "palettes": [[0x2a6aff, 0xffffff, 0x20d0ff, 0xff2ad0], [0xffd020, 0xffffff, 0xff2a8a, 0x8a3aff]], "decay": 7.0, "speed": 1.0, "strobeAt": 0.5, "haze": 1.2},
	"trancedeep": {"family": "Trance", "palettes": [[0x2040e0, 0x7030d0], [0x10a0b0, 0x2040c0], [0xc02a80, 0x4030c0]], "decay": 6.0, "speed": 0.55, "strobes": false, "breathe": 0.2, "level": 0.8, "haze": 1.3, "sceneKicks": 128, "blinder": 0.4},
	"psytrance": {"family": "Trance", "palettes": [[0x30ff60, 0xa020ff, 0xff2ad0, 0xff8a10], [0x20ffd0, 0xff20a0, 0xe0ff20, 0x7020ff]], "decay": 12.0, "speed": 1.3, "strobeRate": 1.3, "sceneMin": 20.0, "haze": 1.2},
	"dnb": {"family": "Bass", "palettes": [[0xffffff, 0x2aff6a, 0x2a6aff, 0xff2a1a], [0xff8a10, 0xffffff, 0x20d0ff, 0xffffff]], "decay": 13.0, "speed": 1.4, "strobeRate": 1.5, "strobeAt": 0.45},
	"dubstep": {"family": "Bass", "palettes": [[0x40ff30, 0x8020e0, 0xffffff, 0xe02020], [0x20c0ff, 0xff2080, 0xffffff, 0x8020e0]], "decay": 6.0, "speed": 0.9, "strobeRate": 0.8, "level": 1.05},
	"deepdubstep": {"family": "Bass", "palettes": [[0xc01818, 0x1830c0], [0x1830c0, 0x6a20b0], [0xffffff, 0xc01818]], "decay": 4.5, "speed": 0.35, "strobeAt": 0.85, "level": 0.65, "haze": 1.3, "blinder": 0.4},
	"basshouse": {"family": "Bass", "palettes": [[0xff2a8a, 0x20e0ff, 0xffffff, 0xe0ff20], [0xffffff, 0xff3a1a, 0x8a3aff, 0xffffff]], "decay": 10.0, "speed": 1.0},
	"bassclub": {"family": "Bass", "palettes": [[0xff3a1a, 0x20e0ff, 0xe0ff20, 0xa030ff], [0xffffff, 0xff2a8a, 0x20e0a0, 0xffffff]], "decay": 10.0, "speed": 1.0, "strobeAt": 0.55},
	"breaks": {"family": "Bass", "palettes": [[0x20d0e0, 0xff7a1a, 0xffffff, 0x20d0e0], [0xffffff, 0x8a3aff, 0x30ff80, 0xffffff]], "decay": 9.0, "speed": 0.9},
	"ukg": {"family": "Bass", "palettes": [[0x9030e0, 0xff3aa0, 0x3060ff, 0xffffff], [0x30d0c0, 0x9030e0, 0xffc040, 0xff3aa0]], "decay": 8.0, "speed": 0.8, "strobeAt": 0.7},
	"trap": {"family": "Bass", "palettes": [[0xff3aa0, 0x30e0ff, 0xa040ff, 0xffffff], [0xffe040, 0xff3a3a, 0x30a0ff, 0xffffff]], "decay": 5.5, "speed": 0.8},
	"brazilianfunk": {"family": "Open format", "palettes": [[0x20c050, 0xffe030, 0x2060ff, 0xff3aa0], [0xffffff, 0x20c050, 0xffe030, 0xffffff]], "decay": 9.0, "speed": 0.9},
	"ambient": {"family": "Concert & ambient", "flow": true, "calm": true, "palettes": [[0x1840c0, 0x10a0a0], [0x6a30c0, 0x2050c0], [0x10a070, 0x1a4a90], [0xc06a30, 0x7a2a50]], "speed": 0.12, "breathe": 0.8, "level": 0.7, "haze": 1.4, "wash": 0.3, "sceneMin": 70.0, "paletteHold": 200.0},
}
const WARM := Color(1.0, 0.78, 0.56)

# Techno (Raw / Deep / Hypnotic) plays three or four colours at a time that belong together, not two:
# cold steel and red for the raw, blues and violets for the deep, ice and cyan for the hypnotic, a warm one now and then.
const RAW_DEEP := "techno-raw-deep-hypnotic"

const RAW_DEEP_PALETTES := [
	[0xdfe8ff, 0x3a6bff, 0x2040e0, 0xb01810],
	[0xb01810, 0xffa030, 0xffffff, 0x5020a0],
	[0x10a0b0, 0x2040e0, 0x7030d0, 0xdff0ff],
	[0xc02a80, 0x4030c0, 0x20d0ff],
	[0xff7a1a, 0x2a40d0, 0xffffff, 0x10a0a0],
	[0x20d0ff, 0xffffff, 0x3a40e0, 0xff2a8a],
	[0x20c080, 0x1a4a90, 0xdff0ff, 0x7030d0],
	[0xffb060, 0xb01810, 0x5a30c0],
	[0xffffff, 0x20d0ff, 0x1a4a90],
	[0xc02a80, 0xff7a1a, 0x4030c0, 0xffffff],
	[0x10a0b0, 0xffb060, 0x2040e0],
	[0x7030d0, 0x20c080, 0xdff0ff, 0x2a40d0],
	[0xb01810, 0x5a30c0, 0x20d0ff],
	[0xffa030, 0x2a40d0, 0xdff0ff, 0xb01810],
	[0x1a4a90, 0x20d0ff, 0xc02a80, 0xffffff],
	[0xff2a1a, 0xffffff, 0x3a6bff, 0x7030d0],
]

var mood: Dictionary = {}
var mood_key := ""
var status := ""
var head_name := ""
var truss_name := ""
var row_look := "curtain"
var _moods := {}
var _pools := {}
var _pool: Array = []
var _heads: Array = []       # every moving head (L.Head)
var _washes: Array = []
var _listen: Listen
var _rb: Rekordbox
var _t := 0.0
# the signals, as SV's signals.js keeps them
var _kick := 0.0
var _accent := 0.0
var _sdrop := 0.0
var _lift := 0.0
var _hype := 0.0
var _energy := 0.0
var _bass := 0.0
var _mid := 0.0
var _treble := 0.0
var _activity := 0.0
var _m_section := "intro"
var _phase_was := ""
var _break_at := 0.0
var _grooved := false
var _last_kick_t := -10.0
var _new_track_flag := false
var _flow := {}
# the show's own state
var story := ShowStory.new()
var designer := ShowDesigner.new()
var _palette := 0
var _palette_at := 0.0
var _motion := 0.0
var _chase := 0.0
var _strobe_clock := 0.0
var _present := 1.0
var _bar_level: Array = []
var _wash_level := 0.15
var _wash_colours: Array = []
var _track_at := -1.0
var _track_settle := SETTLE
var _told := false
var colours_in_use: Array = [Color.WHITE, Color.WHITE]   # the colours the cue burns now
var flash := 0.0
var blind := 0.0
var visual_master := 0.0
var _screen_focus := 0.0
# The groove: what the parts of the track do, each with its own place in the rig (see _groove).
var groove := {"clap": 0.0, "hats": 0.0, "body": 0.0, "bass": 0.0, "claps": 0, "hat_count": 0, "bodies": 0, "leads": 0}
var _dot_flash := 0.0
var _dot_seen := 0
var _dot_pick := 0
var _grid_step := -1
# The DJ's own buttons (keys or a controller), on top of the automatic show: blackout and strobe and blinder while
# held; looks counts presses of "next look".
var manual := {"blackout": false, "strobe": false, "blinder": false, "looks": 0}
var _looks_seen := 0

func update(dt: float, listen: Listen, rb: Rekordbox) -> void:
	_listen = listen
	_rb = rb
	super.update(dt, listen, rb)

func _new_track(t: String) -> void:
	super._new_track(t)
	_new_track_flag = true

static func _hex(h: int) -> Color:
	return Color8(h >> 16 & 255, h >> 8 & 255, h & 255)

static func _vivid(c: Color) -> Color:
	var k := 1.0 / maxf(maxf(c.r, c.g), maxf(c.b, 0.05))
	return Color(c.r * k, c.g * k, c.b * k)

func _mood(key: String) -> Dictionary:
	if _moods.has(key): return _moods[key]
	var m := BASE.duplicate()
	var own: Dictionary = MOODS[key]
	if own.get("calm", false): m.merge(CALM, true)
	m.merge(own, true)
	var pals := []
	for p in own.palettes: pals.append(p.map(func(h): return _hex(h)))
	m.palettes = pals
	_moods[key] = m
	return m

# The palettes a kind of music takes its tracks' colours from: its own, taking turns with those of every other kind
# of club music, as colours belong to no one genre (what the rig does with them does). Music to listen to keeps its own.
func _palette_pool(key: String) -> Array:
	if _pools.has(key): return _pools[key]
	var own: Array = _mood(key).palettes
	var pool := []
	if _mood(key).flow: pool = own
	else:
		var seen := {}
		for p in own: seen[str(p)] = true
		var others := []
		for k in MOODS:
			if k == key or _mood(k).flow: continue
			for p in _mood(k).palettes:
				if not seen.has(str(p)):
					seen[str(p)] = true
					others.append(p)
		var from := 0
		for c in key.to_utf8_buffer(): from += c
		for i in maxi(own.size(), others.size()):
			if i < own.size(): pool.append(own[i])
			if i < others.size(): pool.append(others[(i + from) % others.size()])
	_pools[key] = pool
	return pool

func _multi() -> bool:
	return genre == RAW_DEEP


# --- the signals ---

# What the music does now, in the words of SV's signals.js and listen.js, from the listening or from rekordbox.
func _signals(dt: float) -> Dictionary:
	var l := _listen
	var heard := l != null and l.source != "none" and l.section != ""
	var told := _rb != null and _rb.live()
	var ev := {"kick": 0.0, "kickGap": 0.0, "drop": false, "from": "", "lift": false, "silent": false, "newTrack": false}
	# the parts of a track
	var phase := "break" if section in ["break", "build"] else "groove"
	var sec: String = {"intro": "intro", "groove": "groove", "build": "break", "break": "break", "peak": "peak", "outro": "low"}.get(section, "groove")
	if heard and not told:
		phase = "break" if l.phase == "break" else "groove"
		sec = "break" if phase == "break" else l.section
	if sec != _m_section:
		ev.from = _m_section
		_m_section = sec
	if phase == "break" and _phase_was != "break": _break_at = _t
	_phase_was = phase
	if sec in ["groove", "peak"]: _grooved = true
	# the bands; rekordbox alone has none, so they are made from its beat
	var b := 0.0
	var m := 0.0
	var tr := 0.0
	if l != null and l.source != "none":
		b = l.bass
		m = minf(1.0, l.mid)
		tr = l.treble
		_accent = l.accent
	elif told:
		var pulse := exp(-since_kick * 6.0) if phase != "break" else 0.0
		b = 0.15 + 0.7 * pulse
		m = 0.45
		tr = 0.3
		_accent = 0.0
	_bass = b
	_mid = m
	_treble = tr
	var e := b * 0.5 + m * 0.3 + tr * 0.2
	_energy += (e - _energy) * (1.0 - exp(-dt / (0.07 if e > _energy else 0.35)))
	# how much music there is
	var playing := told and int(_rb.value("transport/playing", 1)) == 1
	var act := 1.0 if playing else clampf(energy * 5.0, 0.0, 1.0)
	if l != null and l.ev_silent: act = 0.0
	_activity += (act - _activity) * (1.0 - exp(-dt / 0.5))
	# events
	var k := kick
	if told and phase == "break" and not (heard and l.kick): k = false   # rekordbox counts beats; a break has no kick
	if dropped: k = true
	if k:
		ev.kick = clampf(0.55 + b * 0.6, 0.5, 1.0)
		ev.kickGap = _t - _last_kick_t
		_last_kick_t = _t
		_kick = ev.kick
	if dropped:
		ev.drop = true
		_sdrop = 1.0
		_hype = 1.0
	if l != null:
		if l.ev_lift:
			ev.lift = true
			_lift = 1.0
			_hype = maxf(_hype, 0.4)
		if l.ev_back: _lift = maxf(_lift, 0.5)
		if l.ev_silent: ev.silent = true
	if _new_track_flag:
		_new_track_flag = false
		ev.newTrack = true
	_kick *= exp(-dt * float(mood.decay))
	_sdrop *= exp(-dt * 1.6)
	_lift *= exp(-dt * 1.2)
	_hype *= exp(-dt * 0.22)
	return {"phase": phase, "section": sec, "build": build, "riser": (l.riser if heard and not told else build), "activity": _activity,
		"bpm": bpm, "ev": ev, "kick": _kick, "accent": _accent, "drop": _sdrop, "lift": _lift, "hype": maxf(_hype, l.hype if heard else 0.0),
		"energy": _energy, "bass": _bass, "mid": _mid, "treble": _treble, "phase_clock": beat, "beats": floorf(beat), "sinceBreak": _t - _break_at}

# Music with no beat to count (ambient): the show follows how loud and how full it is.
func _flowing(sig: Dictionary, dt: float) -> Dictionary:
	if _flow.is_empty(): _flow = {"fast": 0.0, "lo": 1.0, "hi": 0.0, "tier": "low", "pulse": 0.0, "lift": 0.0, "clock": 0.0, "prev": 0.0, "since": 0.0}
	var F := _flow
	var e: float = 0.0 if sig.activity < 0.05 else sig.energy
	F.fast += (e - F.fast) * minf(1.0, dt * 5.0)
	F.hi = maxf(maxf(F.hi - dt * 0.004, F.fast), 0.08)
	F.lo = minf(F.lo + dt * 0.004, F.fast)
	var rel := clampf((F.fast - F.lo) / maxf(0.05, F.hi - F.lo), 0.0, 1.0)
	var tier := "peak" if rel > (0.6 if F.tier == "peak" else 0.75) else "groove" if rel > (0.35 if F.tier == "low" else 0.22) else "low"
	var ev := {"kick": 0.0, "kickGap": 0.0, "drop": false, "from": "", "lift": false, "silent": sig.ev.silent, "newTrack": sig.ev.newTrack}
	F.since += dt
	if tier != F.tier and F.since > 6.0:
		ev.from = F.tier
		ev.lift = tier == "peak"
		F.tier = tier
		F.since = 0.0
	var rising := maxf(0.0, (F.fast - F.prev) / maxf(dt, 0.001))
	F.prev = F.fast
	F.pulse = maxf(maxf(F.pulse * exp(-dt * 2.5), minf(1.0, rising * 1.2)), sig.accent * 0.6)
	if ev.lift: F.lift = 1.0
	F.lift *= exp(-dt * 0.8)
	F.clock += dt * (0.5 + rel * 0.5)
	return {"phase": "groove", "section": F.tier, "build": 0.0, "riser": 0.0, "activity": sig.activity, "bpm": sig.bpm, "ev": ev,
		"kick": F.pulse * 0.5, "accent": sig.accent, "drop": 0.0, "lift": F.lift, "hype": 0.35 if F.tier == "peak" else 0.0,
		"energy": 0.25 + rel * 0.6, "bass": sig.bass, "mid": sig.mid, "treble": sig.treble, "phase_clock": F.clock, "beats": floorf(F.clock), "sinceBreak": 0.0}


# Where a beam may be aimed: inside the hall.
static func _inside(v: Vector3) -> Vector3:
	return Vector3(clampf(v.x, -24.0, 24.0), clampf(v.y, 0.0, 14.5), clampf(v.z, -36.0, 35.0))

var _style_cache := {}
var _calm_music := false
var _breaking := false
var _bar_keys: Array = []
var _bar_cols: Array = []
var _dots := {}
var _pumping := false

func _style() -> Dictionary:
	if _multi(): return L.RAW_DEEP_STYLE
	if not _style_cache.has(mood_key): _style_cache[mood_key] = L.style_of(mood_key, mood.family)
	return _style_cache[mood_key]

func _mood_key() -> String:
	if MOOD_OF.has(genre): return MOOD_OF[genre]
	if bpm > 160.0: return "dnb"
	if bpm > 145.0: return "harddance"
	return "techno"

func _set_mood(key: String) -> void:
	mood = _mood(key)
	mood_key = key
	_pool = RAW_DEEP_PALETTES.map(func(p): return p.map(func(h): return _hex(h))) if _multi() else _palette_pool(key)
	_flow = {}

# --- the rig, as the show sees it ---

func _cast() -> void:
	var count := {}
	for f in rig.fixtures:
		if f.kind == Rig.WASH:
			_washes.append(f)
			continue
		var h := L.Head.new()
		h.fx = f
		h.u = f.u
		h.xn = f.xn
		h.row = f.truss if f.group == "hall" and f.truss >= 0 else f.row
		h.hanging = f.up.y < -0.5
		h.role = "overhead" if f.group in ["hall", "rear", "side"] else "row" if f.group == "front" else "stage"
		h.slot = count.get(f.group, 0)
		count[f.group] = h.slot + 1
		h.rp = randf() * 2.0 - 1.0
		h.rt = randf()
		h.level = 0.0
		_heads.append(h)
	_bar_level.resize(rig.battens.size())
	_bar_level.fill(0.0)

# --- aiming ---

static func _toward(p: Vector3, t: Vector3) -> Vector2:
	var d := t - p
	return Vector2(atan2(d.x, d.z), atan2(Vector2(d.x, d.z).length(), -d.y))

static func _dir(a: Vector2) -> Vector3:
	return Vector3(sin(a.y) * sin(a.x), -cos(a.y), sin(a.y) * cos(a.x))

# The clocks a cue's figures move by. Heads move in steps that land on the beat, never on a clock of their own;
# only music without a beat (ambient) flows.
func _clocks(c: Dictionary, grid: float, bld: float) -> Dictionary:
	if c.is_empty(): return {}
	if mood.flow: return {"m": _motion, "spin": _motion * 0.6, "phase": grid, "build": bld, "hangar_look": int(c.get("n", 0)) % 3}
	var steps: float = c.steps
	var n := floorf(grid / steps)
	var phase := (n + smoothstep(0.0, 0.2, grid / steps - n)) * steps
	return {"m": float(c.m) + phase * 0.25, "spin": float(c.m) + phase * 0.2, "phase": phase, "build": bld, "hangar_look": int(c.get("n", 0)) % 3}

# A cue as one frame needs it: worked out once a frame, not once per head.
class CueFrame:
	var c: Dictionary
	var groups: Dictionary
	var lead := ""
	var look: Array
	var hall_cue := false
	var stage := ""
	var stage_group := ""
	var motion := "still"
	var steps := 2.0
	var mirror := 1.0
	var d := 0.0
	var e := 0.0
	var build := false
	var route := "hold"
	var rate := 1.0
	var row := "curtain"
	var spread := "mono"
	var colours: Array
	var zoom := 1.0
	var beam_zoom := 1.0
	var beam_gobo := 0.0
	var k: Dictionary

func _frame_of(c: Dictionary, grid: float, bld: float) -> CueFrame:
	var cf := CueFrame.new()
	if c.is_empty(): return cf
	cf.c = c
	cf.groups = c.groups
	cf.lead = c.lead
	cf.look = L.HEAD_LOOKS[c.look if c.look != "" else "floor"]
	cf.hall_cue = c.groups.has("hall")
	cf.stage = c.stage
	cf.stage_group = ShowFigures.STAGE.get(c.stage, "")
	cf.motion = c.motion_now
	cf.steps = c.steps
	cf.mirror = c.mirror
	cf.d = c.d
	cf.e = c.e
	cf.build = c.build
	cf.route = c.route_now
	cf.row = c.row
	cf.spread = c.spread
	cf.colours = c.colours
	var ch: String = c.chapter
	cf.rate = 0.5 if _calm_music else 2.0 if ch == "peak" and cf.d >= 0.5 and not safe else 1.0
	if cf.build: cf.rate = 1.0 + (1.0 if bld > 0.5 else 0.0) + (2.0 if bld > 0.8 and not safe else 0.0)
	var quiet := ch in ["intro", "break", "build", "outro"]
	cf.zoom = 1.35 if quiet else 0.75 if ch in ["peak", "drop"] else 0.9
	if cf.build: cf.zoom *= 1.0 - bld * 0.5
	var beam: Array = L.BEAMS.get(c.beam, L.BEAMS.normal)
	cf.beam_zoom = beam[0]
	cf.beam_gobo = beam[1] if beam[1] >= 0.0 else 0.0 if quiet else 0.7
	cf.k = _clocks(c, grid, bld)
	return cf

# What a cue asks of one head, into _o_*: aim, level, rhythm, colour, zoom, gobo. A head the cue does not use is
# dark and stays where it is.
var _o_aim := Vector2.ZERO
var _o_lv := 0.0
var _o_rhythm := 1.0
var _o_col := Color.WHITE
var _o_zoom := 1.0
var _o_gobo := 0.0

func _render(cf: CueFrame, h: L.Head, s: Dictionary, grid: float, bld: float) -> void:
	var f: Rig.Fixture = h.fx
	var g := f.group
	var lv: float = cf.groups.get(g, 0.0)
	if lv > 0.0 and cf.stage != "" and (g == "back" or g == "roof") and not ShowFigures.stage_on(cf.stage, g, f.row): lv = 0.0
	if lv <= 0.0:
		_o_aim = h.aim
		_o_lv = 0.0
		_o_rhythm = 1.0
		_o_col = h.color
		_o_zoom = f.zoom
		_o_gobo = f.gobo
		return
	var p := f.pos
	var k := cf.k
	var lead := g == cf.lead
	var target: Vector3
	var steps := cf.motion
	match g:
		"front": target = L.row_aim(cf.row, h, p, k)
		"hall":
			target = L.move(cf.look[3], L.position(cf.look[2], h, p, k, s), h, p, k)
			if cf.look[3] != "still": steps = "still"
		"rear", "side":
			if cf.hall_cue: target = L.move(cf.look[3], L.position(cf.look[2], h, p, k, s), h, p, k)
			else: target = ShowFigures.stage_target("", g, f.row, f.mount, h.xn, h.u, cf.d, cf.e, cf.mirror)
		_:
			var own := cf.stage_group == g or (g == "delay" and cf.stage == "held_rake")
			target = ShowFigures.stage_target(cf.stage if own else "", g, f.row, f.mount, h.xn, h.u, cf.d, cf.e, cf.mirror)
	if cf.build: target = target.lerp(Vector3(target.x * 0.6, 13.5, target.z), bld * 0.6)   # a build lifts and gathers
	_o_aim = _toward(p, _inside(target))
	if g != "front" and steps != "still" and not cf.build:
		_o_aim += ShowFigures.step(steps, h.slot, h.row, h.u, h.xn, grid, cf.steps, 0.0 if safe and steps == "scissors" else 1.0, cf.mirror)
	# the rhythm: the lead plays its route, the support breathes with the kick, a build accelerates
	var rhythm := 1.0
	if cf.build: rhythm = ShowFigures.pump(grid * cf.rate) if lead else 0.6 + 0.4 * ShowFigures.pump(grid * cf.rate)
	elif _breaking: rhythm = 0.8 + 0.2 * sin(grid * TAU / 16.0 + h.u * 2.0)
	elif lead: rhythm = ShowFigures.chase(cf.route, g, h.row if g != "back" else f.row, h.u, grid, cf.rate, cf.mirror)
	elif cf.route != "hold" and _pumping: rhythm = 0.55 + 0.45 * ShowFigures.pump(grid)
	if g == "front" and not lead: lv *= 0.6 if h.slot % 2 == 0 else 0.0   # a supporting row keeps the sightline
	_o_lv = lv
	_o_rhythm = rhythm
	var col := _hue(cf, h, grid)
	if cf.build: col = col.lerp(Color.WHITE, bld * 0.35)
	_o_col = col
	var z := cf.zoom
	var gobo := 0.0
	if g == "front": z *= 0.45   # keep space to see the booth and the rear rig
	elif h.role == "overhead" and cf.hall_cue:
		z *= cf.beam_zoom
		gobo = cf.beam_gobo
	elif g == "back" and f.kind == Rig.BEAM and lead: z *= 0.75   # tight beams draw the planes
	if f.kind == Rig.SPOT: gobo = 1.0
	_o_zoom = z
	_o_gobo = gobo

# A head's colour in a cue: the cue's colours spread over the rig the way its look asks.
func _hue(cf: CueFrame, h: L.Head, grid: float) -> Color:
	var cols: Array = cf.colours
	var n := cols.size()
	var out: Color
	if n == 1 or cf.spread == "mono": out = cols[0]
	elif n > 2:
		var phrase := floori(grid / 32.0)
		var side := 0 if h.fx.mount.x < 0.0 else 1
		match cf.spread:
			"alternate": out = cols[(h.slot + phrase) % n]
			"trusses": out = cols[h.row % n]
			"depth":
				var at := L.depth(h.fx.mount) * (n - 1)
				var i := mini(floori(at), n - 1)
				out = cols[i].lerp(cols[mini(i + 1, n - 1)], at - i)
			_: out = cols[(phrase + side) % n]
	else:
		var share := L.colour(cf.spread, h, grid)
		out = (cols[0] as Color).lerp(cols[1], share.x).lerp(Color.WHITE, share.y)
	if mood.warm > 0.0: out = out.lerp(WARM, mood.warm)
	return _vivid(out)

# --- every frame ---

func _direct(dt: float) -> void:
	_t += dt
	if _heads.is_empty(): _cast()
	var key := _mood_key()
	if key != mood_key or _pool.is_empty() or (_multi() != (_pool.size() == RAW_DEEP_PALETTES.size())): _set_mood(key)
	var sig := _signals(dt)
	if _rb != null and _rb.live(): _told = true
	elif _listen != null: _told = _listen.title != ""
	if sig.ev.newTrack:
		_track_at = _t
		_track_settle = SETTLE
	if mood.flow: sig = _flowing(sig, dt)
	var ev: Dictionary = sig.ev
	var grid: float = sig.phase_clock

	# ----- the track: its colours, once it has settled -----
	if _track_at >= 0.0 and _t - _track_at >= (_track_settle if ev.kick > 0.0 else LATE):
		_palette += 1
		_palette_at = _t
		_track_at = -1.0
	if ev.silent and not _told and _t - _palette_at > 60.0:
		_palette += 1
		_palette_at = _t
	if ev.kick > 0.0:
		# the bars answer the kick in a figure of their own; it changes with the cue
		var n := rig.battens.size()
		var pattern := int(designer.cue.get("n", 0)) % 4
		var middle := (n - 1) / 2.0
		var b := floori(grid)
		for i in n:
			var on := true
			match pattern:
				1: on = i % 2 == b % 2
				2: on = absf(i - middle) < (b % 4 + 1) * n / 8.0
				3: on = i % 4 == b % 4
			if on: _bar_level[i] = ev.kick
	_groove(dt, grid, story.chapter in ["break", "build"])

	# ----- the story and the cue -----
	var part: String = section
	if mood.flow: part = {"low": "intro", "groove": "groove", "peak": "peak"}.get(sig.section, "groove")
	story.update(dt, grid, part, build, dropped and not mood.flow)
	if story.new_phrase:
		for h: L.Head in _heads:
			h.rp = randf() * 2.0 - 1.0
			h.rt = randf()
	if int(manual.looks) != _looks_seen:
		_looks_seen = int(manual.looks)
		designer.next_look()
	var style := _style()
	_calm_music = float(style.pace) >= 1.4
	var multi := _multi()
	var pal: Array = _pool[_palette % _pool.size()]
	var seen_coming := countin if next_phrase.to_lower().begins_with("chorus") else -1.0
	designer.update(grid, story, {"style": style, "family": str(mood.family), "pal": pal, "multi": multi, "safe": safe,
		"flow": mood.flow, "faders": tune.groups, "life": float(tune.look), "identity": "%s:%s" % [genre, title],
		"t": _t, "pace": float(style.pace) / maxf(0.25, float(tune.pace)), "countin": seen_coming})
	var c: Dictionary = designer.cue
	var pc: Dictionary = designer.prev
	var mixing: bool = designer.fade < 1.0 and not pc.is_empty()
	var fk := smoothstep(0.0, 1.0, designer.fade)
	var ch := story.chapter
	var brk := ch in ["break", "build"]
	var bld := clampf(story.build, 0.0, 1.0) if brk else 0.0
	var dropk := clampf(sig.drop, 0.0, 1.0)

	# ----- master, strobes and blinders -----
	var act: float = sig.activity
	var present_want: float = ((0.6 + 0.4 * act) if act > 0.03 else 0.3) if mood.flow else act
	_present += (present_want - _present) * ((1.0 - exp(-dt / 1.5)) if mood.flow else 1.0)
	var held: bool = manual.strobe or manual.blinder
	var master: float = 0.0 if manual.blackout else maxf(_present, 1.0 if held else 0.0) * float(mood.level) * float(tune.master) * (1.0 - blackout)
	visual_master = master
	_screen_focus = lerpf(_screen_focus, 1.0 if c.get("screen", false) else 0.0, 1.0 - exp(-dt / 2.0))
	if mood.flow: _motion += dt * float(mood.speed) * (0.35 + sig.energy) * act
	_chase += dt * (4.0 + bld * 14.0)
	var strobe_rate: float = (6.0 + bld * 12.0 if brk and not manual.strobe else 14.0) * mood.strobeRate
	if safe: strobe_rate = minf(strobe_rate, 6.0)
	_strobe_clock += dt * strobe_rate
	# the night earns its strobes: never in the first build, a burst on a drop
	var earned: bool = not safe and mood.strobes and float(tune.strobe) > 0.0 and story.night >= 0.5
	var strobing: bool = manual.strobe or (earned and ((ch == "build" and sig.riser > mood.strobeAt) or (ch == "drop" and grid - story.chapter_from < 2.0)))
	flash = 1.0 if strobing and floori(_strobe_clock) % 2 == 0 else 0.0
	blind = maxf(1.0 if manual.blinder else 0.0, pow(dropk, 1.5) * mood.blinder * story.night)
	var strobe_k := 1.0 if manual.strobe else minf(1.0, float(tune.strobe))
	rig.strobe = flash * master * strobe_k
	rig.blinder = blind * master

	# ----- the moving heads -----
	var s := {"beat": floori(grid), "section": _m_section, "build": bld, "energy": sig.energy, "drop": dropk, "stage": Rig.TRUSS_Z[0] - 8.0}
	var f_now := _frame_of(c, grid, bld)
	var f_was := _frame_of(pc, grid, bld) if mixing else null
	var f_drop := _frame_of(designer.drop_cue, grid, 0.0) if not designer.drop_cue.is_empty() else null
	_breaking = story.chapter == "break"
	_pumping = story.tension > 0.4 and not safe
	# how hard the rig is driven: the story's tension, the music's energy, and the kick for a lead that burns
	var drive: float = (0.2 + 0.45 * bld + 0.1 * sig.mid) if brk else 0.35 + 0.4 * story.tension + 0.15 * sig.energy
	var e_kick: float = sig.kick * (0.18 if safe else 1.0)
	var e_level: float = 1.0 - exp(-dt / 0.35)
	var e_aim: float = 1.0 - exp(-dt / 0.4)
	var e_moving: float = 1.0 - exp(-dt / 0.1)
	var e_settle: float = 1.0 - exp(-dt / 0.7)
	var e_colour: float = 1.0 - exp(-dt / (0.08 if fk >= 1.0 and ch == "drop" else 0.6))
	var burning: bool = c.route_now == "hold" and not brk
	var snap: bool = ch == "drop" and fk >= 1.0
	var focus_k: float = _screen_focus * (1.0 - dropk)
	for h: L.Head in _heads:
		var f: Rig.Fixture = h.fx
		if not h.aimed:
			h.aim = _toward(f.pos, f.pos + f.dir)
			h.aimed = true
		_render(f_now, h, s, grid, bld)
		var aim := _o_aim
		var lv := _o_lv
		var rhythm := _o_rhythm
		var col := _o_col
		var zoom := _o_zoom
		var gobo := _o_gobo
		if mixing:
			# a crossfade, as on a desk: a head that leaves fades where it is, one that comes in is already in place,
			# one that plays in both travels from the old figure to the new
			_render(f_was, h, s, grid, bld)
			if lv <= 0.0:
				aim = _o_aim
				col = _o_col
			elif _o_lv > 0.0:
				aim = _o_aim.lerp(aim, fk)
				col = _o_col.lerp(col, fk)
			rhythm = lerpf(_o_rhythm, rhythm, fk)
			zoom = lerpf(_o_zoom, zoom, fk)
			gobo = lerpf(_o_gobo, gobo, fk)
			lv = lerpf(_o_lv, lv, fk)
		elif lv <= 0.0 and f_drop != null:
			_render(f_drop, h, s, grid, 0.0)   # dark now: wait in place for the drop
			if _o_lv > 0.0:
				aim = _o_aim
				col = _o_col
		# the motors: a head that has far to go travels in the dark
		var pan_gap: float = atan2(sin(aim.x - h.aim.x), cos(aim.x - h.aim.x))
		var gap: float = Vector2(pan_gap, aim.y - h.aim.y).length()
		var moving: bool = gap > 0.45 and h.level > 0.05 and dropk < 0.5
		if moving and _t - h.move_at > 1.0: h.move_at = _t
		var travelling: bool = _t - h.move_at < 1.0 and gap > 0.15
		h.move_level += ((0.15 if travelling else 1.0) - h.move_level) * (e_moving if travelling else e_settle)
		h.aim.x += pan_gap * e_aim
		h.aim.y += (aim.y - h.aim.y) * e_aim
		f.target = f.pos + _dir(h.aim) * 30.0
		h.level += (lv - h.level) * (1.0 if snap else e_level)
		var accent: float = (0.75 + 0.5 * e_kick) if burning and f.group == c.lead else 1.0
		var I: float = h.level * rhythm * drive * accent + (dropk * 0.5 if lv > 0.0 else 0.0)
		I *= h.move_level + (1.0 - h.move_level) * dropk
		I *= 1.0 - focus_k * (0.6 if h.role != "overhead" else 0.3)
		f.level = _lamp(I * master) * float(GROUP_LEVEL.get(f.group, 1.0)) * float(tune.groups.get(f.group, 1.0))
		if not h.colored:
			h.color = col
			h.colored = true
		h.color = h.color.lerp(col, e_colour)
		f.color = h.color
		f.zoom = zoom
		f.gobo = gobo
		f.spin = 0.06 if gobo > 0.0 else 0.0   # turns per beat: the gobos turn with the tempo

	# ----- washes: the colour under the beams, never flashing with the kick -----
	var cols: Array = c.colours
	var wash_target: float = {"intro": 0.14, "groove": 0.22, "break": 0.3 + 0.25 * bld, "build": 0.3 + 0.25 * bld, "drop": 0.35, "peak": 0.28, "outro": 0.12}.get(ch, 0.22)
	wash_target = (wash_target + mood.breathe * sig.mid * 0.2) * float(style.get("wash", 1.0)) * (0.6 if multi and not brk else 1.0)
	_wash_level += (wash_target - _wash_level) * (1.0 - exp(-dt / 1.6))
	if _wash_colours.size() != _washes.size():
		_wash_colours.resize(_washes.size())
		_wash_colours.fill(cols[0])
	var e_wash: float = 1.0 - exp(-dt / 1.5)
	var next_pal: Array = _pool[(_palette + 1) % _pool.size()]
	for i in _washes.size():
		var f: Rig.Fixture = _washes[i]
		var p := f.pos
		match f.group:
			"roof": f.target = Vector3(f.mount.x * 0.5, Hall.DECK, -31.5)   # the stage and the DJ
			"rear": f.target = Vector3(p.x, 0.0, p.z - 10.0)
			_: f.target = Vector3(p.x, 0.0, p.z + 3.0)
		f.zoom = 1.0
		f.gobo = 0.0
		f.level = _lamp((maxf(_wash_level, mood.wash) + dropk * 0.3 + sig.lift * 0.1) * master) * float(tune.groups.get("wash", 1.0))
		f.level *= 1.0 - _screen_focus * 0.5 * (1.0 - dropk)
		var want: Color = cols[(i + 1) % cols.size()] if cols.size() > 1 else cols[0]
		if incoming != "": want = want.lerp(next_pal[i % next_pal.size()], 0.7 * mix)   # a mix: the next track's colour arrives in the washes first
		if mood.warm > 0.0: want = want.lerp(WARM, mood.warm)
		_wash_colours[i] = (_wash_colours[i] as Color).lerp(want, e_wash)
		f.color = _wash_colours[i]

	# ----- bars: the kick in a figure, the hats ticking along, a build racing, a drop burning -----
	if _bar_keys.size() != rig.battens.size():
		_bar_keys.resize(rig.battens.size())
		_bar_keys.fill("")
	var bars_k: float = {"intro": 0.25, "groove": 0.55, "break": 0.3, "build": 0.6, "drop": 1.0, "peak": 0.85, "outro": 0.25}.get(ch, 0.5)
	var bar_colour: Color = h_colour(cols, 0)
	for i in rig.battens.size():
		var bt: Rig.Batten = rig.battens[i]
		_bar_level[i] = _bar_level[i] * exp(-dt * mood.decay)
		var breathe: float = (0.25 + mood.breathe) * sig.mid * (0.5 + 0.5 * sin(_t * 0.8 + i * 0.6)) if mood.breathe > 0.0 or brk else 0.0
		var run: float = bld * pow(0.5 + 0.5 * sin(bt.u * 5.0 + maxi(bt.truss, 0) + _chase), 4.0) if brk else 0.0
		var hit: float = sig.accent * (0.5 if i % 2 == floori(grid) % 2 else 0.1)
		var kick_bar: float = 0.0 if brk else _bar_level[i]
		bt.level = _lamp(maxf(maxf(maxf(kick_bar, breathe), maxf(run, hit)) * bars_k, maxf(dropk, sig.lift * 0.45)) * master) * float(tune.groups.get("batten", 1.0))
		bt.color = h_colour(cols, i)
		# the bar's pixels change with the cue, every four bars, or with the colours: not every frame
		var bar_key := "%d:%d:%s" % [int(c.n), floori(grid / 16.0), safe]
		if _bar_keys[i] != bar_key or _bar_cols != cols:
			_bar_keys[i] = bar_key
			var bar_pattern := BarPixels.pattern_for(int(c.n), i, bt.group, safe)
			bt.pixel_levels = BarPixels.levels(bar_pattern, floori(grid / 16.0))
			var odd := bar_pattern in ["odd", "even"]
			for pixel in Rig.Batten.PIXELS:
				bt.pixel_colors[pixel] = h_colour(cols, i + 1) if odd and pixel % 2 == 0 else bt.color
		# hats tick along the bars: a quarter of them at a time, walking on with every hat
		if ch in ["groove", "peak"] and posmod(i + int(groove.hat_count), 4) == 0:
			bt.level = maxf(bt.level, _lamp(groove.hats * 0.4 * master) * float(tune.groups.get("batten", 1.0)))
		if safe and not manual.strobe:
			var glow: float = (0.04 + sig.mid * 0.08) * (0.8 + 0.2 * sin(grid * TAU / 32.0 + bt.u))
			bt.level = _lamp(glow * master) * float(tune.groups.get("batten", 1.0))
		bt.chase = fposmod(grid / (8.0 if safe else 4.0) * (-1.0 if i % 2 else 1.0) + bt.u, 1.0)
		bt.chase_amount = 0.0
		bt.strobe = flash * strobe_k * master * float(tune.groups.get("batten", 1.0))

	_bar_cols = cols
	# ----- the stage set: rings swell on the kick; tubes and frames play the cue's figure on the beat; in a quiet
	# moment the tubes flash on the melody; a break fills the tubes with the build; a drop lights it all -----
	rig.piece_color = bar_colour
	rig.frame_color = bar_colour.lerp(Color.WHITE, 0.35)
	var pieces: float = float(tune.groups.get("batten", 1.0))
	var kick_k: float = sig.kick * (0.3 if safe else 1.0)
	var swell: float = bld * 0.25 if brk else kick_k * story.tension
	for i in rig.ring_at.size():
		rig.ring_levels[i] = _lamp((0.05 + swell * 0.9 + dropk * 0.4) * master) * pieces
	var melodic: bool = brk or sig.energy < 0.45
	if int(groove.leads) != _dot_seen:
		_dot_seen = int(groove.leads)
		if melodic:
			_dot_flash = 1.0
			_dot_pick += 1
			_dots.clear()   # two in three tubes answer the melody, a different two each time
			for part_i in rig.set_part:
				if part_i < Rig.FRAME and not _dots.has(part_i): _dots[part_i] = posmod(hash("%d:%d" % [part_i, _dot_pick]), 3) != 0
	_dot_flash *= exp(-dt * (4.0 if safe else 8.0))
	var tubes: String = c.tubes if c.tubes != "" else ShowSet.tube_mode(int(c.n))
	var frames: String = c.frames if c.frames != "" else ShowSet.frame_mode(int(c.n))
	for i in rig.set_pixels.size():
		var part_i: int = rig.set_part[i]
		var place: float = rig.set_place[i]
		var v: float
		if part_i >= Rig.FRAME:
			v = ShowSet.frame(frames, part_i - Rig.FRAME, place, grid, kick_k) if not brk else 0.06 + 0.25 * bld
		elif brk: v = 1.0 if place <= bld else ShowSet.DIM
		else: v = ShowSet.tube(tubes, part_i, place, grid, kick_k)
		if melodic and part_i < Rig.FRAME and _dots.get(part_i, false): v = maxf(v, _dot_flash)
		if safe: v = minf(v, 0.4)
		rig.set_levels[i] = _lamp((v * 0.8 * (0.5 + 0.5 * story.tension) + dropk * 0.4) * master) * pieces

	# ----- the trusses on their winches: a formation for minutes; a break sinks them with the build -----
	for i in rig.trusses.size():
		var v := i / float(rig.trusses.size() - 1)
		var base := L.truss_drop(int(c.truss), v, i)
		var want := base
		if brk and _grooved: want = minf(L.DEEPEST, base + bld * 2.0 + maxf(0.0, sin(v * TAU - bld * PI)) * bld)
		rig.truss_targets[i] = want
		rig.truss_rolls[i] = 0.0 if brk else L.truss_roll(int(c.truss), i)

	# ----- the room: how much of all this lands on walls, floor and crowd, and in what colour -----
	rig.room_color = (cols[0] as Color).lerp(Color.WHITE, maxf(flash, blind * 0.7))
	rig.room_level = (1.5 + sig.energy * 7.0 + sig.kick * 14.0 * story.tension + bld * 6.0 + sig.lift * 14.0 + flash * 100.0 + blind * 50.0) * master
	head_name = L.HEAD_LOOKS[c.look][0] if c.look != "" else ""
	truss_name = L.TRUSS_LOOKS[int(c.truss)]
	row_look = c.row
	hall_look = [head_name, truss_name, L.ROW_LOOKS[row_look][0]]
	status = ("build-up" if bld > 0.45 else "break") if brk else ch
	colours_in_use = cols.duplicate()
	_shown = [cols[0], cols[1] if cols.size() > 1 else cols[0]]

static func h_colour(cols: Array, i: int) -> Color:
	return cols[posmod(i, cols.size())]

# The rig's lamps are linear up to 1. A soft knee keeps the order of things (calm, groove, drop) and lets the
# quieter levels read as light.
static func _lamp(I: float) -> float:
	return 1.0 - exp(-maxf(I, 0.0) * 3.5)

# The parts of the track as the show plays them: claps, hats, the bass, a lead coming in. Without sound to analyse
# (rekordbox alone), the beat grid gives a clap on two and four and a hat on every off-beat.
func _groove(dt: float, grid: float, brk: bool) -> void:
	var p: ListenParts = _listen.parts if _listen != null and _listen.source != "none" else null
	var heard := p != null and (p.present[4] > 0.05 or p.present[5] > 0.05)
	for k in ["clap", "hats", "body"]: groove[k] *= exp(-dt * 14.0)
	if heard:
		groove.clap = maxf(groove.clap, p.hit[4])
		groove.hats = maxf(groove.hats, p.hit[5])
		groove.body = maxf(groove.body, p.hit[2])
		groove.claps = p.hits[4]
		groove.hat_count = p.hits[5]
		groove.bodies = p.hits[2]
		groove.leads = p.hits[3]
		groove.bass = p.level[1] * p.present[1]
	elif not brk and _activity > 0.3:
		var step := floori(grid * 2.0)
		if step != _grid_step:
			_grid_step = step
			if step % 2 == 1:
				groove.hats = 0.8
				groove.hat_count += 1
			elif posmod(step / 2, 2) == 1:
				groove.clap = 1.0
				groove.claps += 1
		groove.bass = 0.5
	if brk: groove.bass = 0.0

# How the beam groups weigh against each other (the live faders' groups multiply this).
const GROUP_LEVEL := {"hall": 1.0, "front": 1.0, "back": 0.9, "rear": 0.85, "side": 0.85, "delay": 0.85, "roof": 0.8}

func scene_text() -> String:
	return "%s · %s · %s · trusses %s" % [story.describe(), designer.describe(), mood.get("family", ""), truss_name]
