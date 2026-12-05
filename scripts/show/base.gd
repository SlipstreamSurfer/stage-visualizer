class_name ShowBase
extends RefCounted
# The show's state and the live faders. The show is built in layers, each extending the one before:
#   base -> genres -> music (reading the music, rekordbox, decks, mixes) -> director (moods, the story, the designer's
#   cues played on the rig; story.gd, designer.gd, looks.gd, figures.gd) -> show.gd (the screen and the crowd).

const PALETTES := [
	[Color(1.0, 1.0, 1.0), Color(0.15, 0.35, 1.0)],
	[Color(1.0, 0.06, 0.04), Color(1.0, 0.95, 0.9)],
	[Color(0.85, 0.1, 1.0), Color(0.1, 0.8, 1.0)],
	[Color(1.0, 0.5, 0.08), Color(1.0, 0.95, 0.85)],
	[Color(0.3, 0.1, 1.0), Color(1.0, 0.15, 0.5)],
	[Color(0.1, 1.0, 0.35), Color(1.0, 1.0, 1.0)],
	[Color(0.05, 0.6, 1.0), Color(1.0, 0.1, 0.25)],
]

var rig: Rig

var hall: Hall

var section := "intro"

var build := 0.0

var drop := 0.0

var dropped := false

var _drop_open := false

var blackout := 0.0

var energy := 0.0

var beat := 0.0

var bpm := 125.0

var kick := false

var since_kick := 99.0

var source := ""

var title := ""

var phrase := ""

var next_phrase := ""

var countin := -1.0

var forced := ""

var hall_look: Array = ["", "", ""]   # the heads' look, the trusses' formation, the stage row's look

var palette: Array = PALETTES[0]

var incoming := ""         # with rekordbox: the track on another deck that is playing too (a mix), "" when none

var mix := 0.0             # 0..1, how far that mix is

var _incoming_palette: Array = []

var _mix_from := 0.0

var playing := {}         # with rekordbox: which decks play now ("1".."4" -> true), judged by their clock moving

var _deck_seen := {}      # deck -> [its last time/beat values, when they last moved]

var _rb_clock := 0.0

var _both_from := -1.0    # when a second deck began to play alongside the followed one

var _deck_phrase := {}    # deck -> its phrase last frame, to see a new phrase begin

var _phrase_turn := false # this frame a new phrase began on the followed deck (rekordbox): looks change here

var _last_phrase := ""

var _outgoing := ""       # the track that just gave up the master; it may play on while it is mixed out

var _shown: Array = []     # the colours on the rig now: they glide towards the track's (and, in a mix, the next one's)

var _log := false

var _events: Array = []   # [time, what] of the last few things that happened, for the screen

# Live tuning (local/live.json, read every second while the show runs): a lighting designer's faders, so the show can
# be shaped while someone plays. Missing keys keep their default.
var tune := {"master": 1.0, "pace": 1.0, "strobe": 1.0, "hit": 1.0, "look": 1.0, "beam": 1.0, "haze": 1.0, "groups": {}}

var safe := false         # gentle strobes: never more than three flashes a second (for people sensitive to flashing light)

var genre := "auto"        # an id from GENRE_ORDER; "auto" goes by the tempo

var _break_from := 0.0

var _peak_until := 0.0

var _rb_beat := 0.0

var _rb_whole := -1

var _hands := 0.0

var _phones := 0.0       # phones up in the crowd, 0..1 (sv_phones)

var _drop_beat := -100.0

var _section_from := 0.0  # where the part began; parts the show judges itself hold for eight bars at least

# What happened: kept for the screen (and printed with --log).
func note(what: String) -> void:
	_events.push_front([Time.get_ticks_msec() / 1000.0, what])
	if _events.size() > 3: _events.pop_back()
	if _log: print("show: ", what)

func last_event() -> String:
	if _events.is_empty(): return "nothing yet"
	var now := Time.get_ticks_msec() / 1000.0
	return "  ·  ".join(_events.map(func(e): return "%s %ds ago" % [e[1], roundi(now - e[0])]))

func colours_now() -> Array:
	return _shown if not _shown.is_empty() else palette

# Read local/live.json: the faders. Called about once a second.
func read_tune(path: String) -> void:
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		for k in data: tune[k] = data[k]
		if not (tune.groups is Dictionary): tune.groups = {}

# Filled in by the layers above.
func _light(_dt: float) -> void:
	pass
