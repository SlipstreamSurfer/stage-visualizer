class_name ShowDesigner
extends RefCounted
# The lighting designer's choices. One cue at a time: a complete look that says which group leads, which support,
# where they aim, how the light travels through them on the beat, which colours they burn and how the cue comes in.
# Nothing else in the show chooses. A cue changes only on a phrase line or a new chapter of the track, and it lives
# like a passage of music: it is stated, it develops, it varies, and then it hands over to the next one.
#
#   intro    one group, low, one colour: the room is set
#   groove   a lead and its support, developing phrase by phrase; a new lead every few phrases
#   break    the rig steps back to one soft figure in one colour; the build keeps it and tightens it
#   drop     a new, bigger cue on the beat itself, prepared in the dark during the build
#   peak     the groove again, bigger, as much of the rig as the night has earned
#   outro    back to one group, fading towards the next track

const L := preload("res://scripts/show/looks.gd")
const LEADS := ["hall", "back", "roof", "front"]
# Who supports a lead, in order of preference: groups that frame it rather than fight it.
const SUPPORT := {
	"hall": ["back", "rear", "front", "side", "delay"],
	"back": ["roof", "hall", "delay", "front", "rear"],
	"roof": ["back", "hall", "delay", "side"],
	"front": ["hall", "back", "rear", "delay"],
}
# How much each kind of music likes a group to lead.
const PREFER := {
	"Techno": {"hall": 3, "back": 3, "roof": 2, "front": 2},
	"Hard": {"hall": 3, "front": 3, "back": 2, "roof": 1},
	"Trance": {"hall": 3, "roof": 2, "back": 2, "front": 2},
	"Bass": {"hall": 2, "front": 3, "back": 2, "roof": 1},
	"House": {"hall": 3, "front": 2, "roof": 2, "back": 1},
}
const BACK_FIGURES := ["crossing_planes", "held_rake", "opening_columns"]
const ROOF_FIGURES := ["roof_cross", "roof_fan"]
const SOFT_LOOKS := ["softCurtains", "curtains", "rakeStage", "sky", "ribbon", "tunnel", "softFans", "walls"]

var cue := {}
var prev := {}
var fade := 1.0          # 0..1: how far the change to the cue has come
var fade_beats := 0.0
var fade_from := 0.0
var count := 0           # cues so far
var drop_cue := {}       # prepared during a build, so the heads can be in place before the drop
var changed := false     # this frame a new cue began

var _rng := RandomNumberGenerator.new()
var _identity := ""
var _track_cues := 0
var _recent_leads: Array = []
var _recent_looks: Array = []
var _last_drop_lead := ""
var _forced := 0
var _forced_seen := 0
var _truss := 0
var _truss_at := -1000.0
var _pal: Array = []
var _quiet := {}         # the last break's cue: after a tease the break goes on in it

# ctx: style, family, pal (the track's colours), multi, safe, flow, faders, life (the look fader), identity, t (seconds),
# pace (the style's pace), countin (beats to a drop rekordbox can see coming, else -1)
func update(beat: float, story: ShowStory, ctx: Dictionary) -> void:
	changed = false
	if ctx.identity != _identity:
		var first := _identity == ""
		_identity = ctx.identity
		_rng.seed = hash(_identity + ":designer")
		_track_cues = 0
		if not first and not story.new_chapter: _start(_groove_cue(story, ctx), beat, 4.0)
	if not cue.is_empty() and ctx.pal != _pal:
		# the track's colours arrived (a new track settles after its first kicks): the cue takes them, gliding
		cue.colours = _colours(ctx, cue.colours.size() == 1, int(cue.get("offset", 0)))
	_pal = ctx.pal
	if cue.is_empty():
		_start(_chapter_cue(story, ctx), beat, 0.0)
	elif story.new_chapter:
		if story.teased and story.was == "drop" and not _quiet.is_empty():
			var back := _quiet.duplicate(true)
			back.build = story.chapter == "build"
			_start(back, beat, 1.0)
			_finish(beat, story)
			return
		match story.chapter:
			"drop": _start(drop_cue if not drop_cue.is_empty() else _drop_cue(story, ctx), beat, 0.0)
			"build":
				if story.was == "break": cue.build = true   # the build plays the break's figure, tighter and tighter
				else: _start(_break_cue(story, ctx, true), beat, 2.0)
			"peak":
				if story.was == "drop": _develop(story, ctx)   # the drop's cue carries on into the peak
				else: _start(_groove_cue(story, ctx), beat, _fade(ctx))
			_: _start(_chapter_cue(story, ctx), beat, 8.0 if story.chapter == "outro" else 4.0 if story.chapter == "break" else _fade(ctx))
	elif _forced != _forced_seen and fposmod(beat, 1.0) < 0.5:
		_forced_seen = _forced
		_start(_chapter_cue(story, ctx), floorf(beat), 2.0)
	elif story.new_phrase and story.chapter in ["intro", "groove", "peak", "outro"]:
		if story.chapter in ["groove", "peak"] and int(cue.phase) + 1 >= int(cue.life): _start(_groove_cue(story, ctx), beat, _fade(ctx))
		else: _develop(story, ctx)
	elif story.new_phrase and story.chapter == "break" and story.build >= 0.5 and cue.groups.size() < 2:
		_develop(story, ctx)
	# a drop that can be seen coming is prepared: the heads it needs move there in the dark
	if story.chapter == "build" and drop_cue.is_empty() and (story.build >= 0.75 or (ctx.countin >= 0.0 and ctx.countin <= 8.0)):
		drop_cue = _drop_cue(story, ctx)
	elif not story.chapter in ["build", "break"]: drop_cue = {}
	_finish(beat, story)

func _finish(beat: float, story: ShowStory) -> void:
	fade = 1.0 if fade_beats <= 0.0 else clampf((beat - fade_from) / fade_beats, 0.0, 1.0)
	cue.d = clampf((beat - float(cue.from)) / (float(cue.life) * ShowStory.PHRASE), 0.0, 1.0)
	cue.e = smoothstep(0.85, 1.0, cue.d) if story.chapter in ["groove", "peak"] else 0.0
	if not prev.is_empty():
		prev.d = clampf((beat - float(prev.from)) / (float(prev.life) * ShowStory.PHRASE), 0.0, 1.0)

func next_look() -> void:
	_forced += 1

func _start(c: Dictionary, beat: float, beats: float) -> void:
	prev = cue
	cue = c
	cue.from = beat
	count += 1
	_track_cues += 1
	cue.n = count
	fade_from = beat
	fade_beats = beats if not prev.is_empty() else 0.0
	fade = 0.0 if fade_beats > 0.0 else 1.0
	changed = true
	_recent_leads.push_front(c.lead)
	if _recent_leads.size() > 3: _recent_leads.resize(3)
	if c.look != "":
		_recent_looks.push_front(c.look)
		if _recent_looks.size() > 4: _recent_looks.resize(4)
	if c.chapter == "drop":
		_last_drop_lead = c.lead
		drop_cue = {}
	if c.chapter in ["break", "build"]: _quiet = c

# How long a crossfade between two cues in the groove lasts: a slow kind of music takes longer.
func _fade(ctx: Dictionary) -> float:
	return 4.0 if float(ctx.pace) >= 1.4 or ctx.safe else 2.0

# Phrase by phrase: stated, developed, varied.
func _develop(story: ShowStory, ctx: Dictionary) -> void:
	cue.phase = int(cue.phase) + 1
	match int(cue.phase):
		1:
			cue.route_now = cue.route
			cue.motion_now = cue.motion
			for g in cue.groups:
				if g != cue.lead: cue.groups[g] = maxf(cue.groups[g], 0.7)
		2:
			cue.mirror = -float(cue.mirror)
			if story.chapter == "peak": cue.steps = 1.0
			_add_support(cue, story.size(), ctx)
		_:
			_add_support(cue, story.size(), ctx)
	if story.chapter in ["intro", "outro"]:
		cue.groups[cue.lead] = clampf(float(cue.groups[cue.lead]) + (0.15 if story.chapter == "intro" else -0.15), 0.3, 1.0)

func _chapter_cue(story: ShowStory, ctx: Dictionary) -> Dictionary:
	match story.chapter:
		"intro", "outro": return _quiet_cue(story, ctx)
		"break": return _break_cue(story, ctx, false)
		"build": return _break_cue(story, ctx, true)
		"drop": return _drop_cue(story, ctx)
	return _groove_cue(story, ctx)

func _base(story: ShowStory, lead: String) -> Dictionary:
	return {"lead": lead, "groups": {lead: 1.0}, "look": "", "stage": "", "row": "curtain", "mirror": 1.0 if _rng.randf() < 0.5 else -1.0,
		"route": "hold", "route_now": "hold", "motion": "still", "motion_now": "still", "steps": 2.0, "spread": "mono", "colours": [],
		"beam": "normal", "phase": 0, "life": 1, "chapter": story.chapter, "build": false, "screen": false, "d": 0.0, "e": 0.0,
		"m": _rng.randf() * TAU, "tubes": "", "frames": "", "truss": _truss}

# A lead group that is up on the desk, that the kind of music likes, and that did not just lead.
func _pick_lead(ctx: Dictionary, avoid: Array) -> String:
	var prefer: Dictionary = PREFER.get(ctx.family, PREFER.House)
	var options := []
	for g in LEADS:
		if float(ctx.faders.get(g, 1.0)) < 0.3: continue
		for _i in int(prefer.get(g, 1)): options.append(g)
	if options.is_empty(): return "hall"
	var fresh := options.filter(func(g): return not g in avoid)
	if fresh.is_empty(): fresh = options
	return fresh[_rng.randi_range(0, fresh.size() - 1)]

func _pick_look(ctx: Dictionary, tier: String, only: Array = []) -> String:
	var style: Dictionary = ctx.style
	var list := []
	for key in style.looks:
		if L.HEAD_LOOKS.has(key) and tier in L.HEAD_LOOKS[key][1] and (only.is_empty() or key in only): list.append(key)
	if list.is_empty():
		for key in (only if not only.is_empty() else L.head_tier(tier)):
			if L.HEAD_LOOKS.has(key): list.append(key)
	var fresh := list.filter(func(k): return not k in _recent_looks)
	if fresh.is_empty(): fresh = list
	return fresh[_rng.randi_range(0, fresh.size() - 1)]

func _pick_row(ctx: Dictionary, tier: String) -> String:
	var tier_rows := L.row_tier(tier)
	var own: Array = ctx.style.get("row", []).filter(func(r): return r in tier_rows)
	if own.is_empty(): own = tier_rows
	return own[_rng.randi_range(0, own.size() - 1)]

func _add_support(c: Dictionary, size: int, ctx: Dictionary) -> void:
	for g in SUPPORT.get(c.lead, []):
		if c.groups.size() >= size: return
		if c.groups.has(g) or float(ctx.faders.get(g, 1.0)) < 0.3: continue
		c.groups[g] = 0.5 if int(c.phase) == 0 else 0.7

# The track's colours, a new pair for each cue: the first cue of a track plays its first colour.
func _colours(ctx: Dictionary, mono: bool, offset := 0) -> Array:
	var pal: Array = ctx.pal
	var n := pal.size()
	var k := _track_cues + offset
	if mono: return [pal[k % n]]
	if ctx.multi: return range(n).map(func(i): return pal[(k + i) % n])
	return [pal[k % n], pal[(k + 1) % n]]

func _groove_cue(story: ShowStory, ctx: Dictionary) -> Dictionary:
	var lead := _pick_lead(ctx, _recent_leads.slice(0, 2))
	var c := _base(story, lead)
	var tier := "big" if story.chapter in ["peak", "drop"] else "mid"
	c.look = _pick_look(ctx, tier)
	c.row = _pick_row(ctx, tier)
	match lead:
		"back": c.stage = BACK_FIGURES[_rng.randi_range(0, BACK_FIGURES.size() - 1)]
		"roof": c.stage = ROOF_FIGURES[_rng.randi_range(0, ROOF_FIGURES.size() - 1)]
	var calm: bool = float(ctx.pace) >= 1.4 or ctx.safe or ctx.flow
	c.route = ["hold", "fill", "centre"][_rng.randi_range(0, 2)] if calm else ShowFigures.ROUTES[_rng.randi_range(0, ShowFigures.ROUTES.size() - 1)]
	if ctx.safe and c.route == "sparkle": c.route = "fill"
	c.route_now = "hold" if calm else ShowFigures.CALM_ROUTES[_rng.randi_range(0, ShowFigures.CALM_ROUTES.size() - 1)]
	c.motion = "still" if ctx.flow else ShowFigures.MOTIONS[_rng.randi_range(1 if not calm else 0, ShowFigures.MOTIONS.size() - 1)]
	c.steps = 4.0 if calm else 2.0
	c.life = clampi(roundi(3.0 * sqrt(float(ctx.pace)) * float(ctx.life)), 2, 5)
	var mono: bool = ctx.multi and _rng.randf() < 0.2
	c.colours = _colours(ctx, mono)
	c.spread = "mono" if mono else L.HEAD_LOOKS[c.look][5] if lead == "hall" else ("sides" if _rng.randf() < 0.5 else "alternate")
	c.beam = L.HEAD_LOOKS[c.look][6]
	c.tubes = ShowSet.tube_mode(count)
	c.frames = ShowSet.frame_mode(count)
	c.truss = _formation(ctx, tier)
	_add_support(c, story.size(), ctx)
	return c

func _quiet_cue(story: ShowStory, ctx: Dictionary) -> Dictionary:
	var lead := "hall" if float(ctx.faders.get("hall", 1.0)) >= 0.3 else "back"
	if _rng.randf() < 0.4 and float(ctx.faders.get("back", 1.0)) >= 0.3: lead = "back"
	var c := _base(story, lead)
	c.groups[lead] = 0.5 if story.chapter == "intro" else 0.8
	c.look = _pick_look(ctx, "calm", SOFT_LOOKS)
	c.stage = "opening_columns" if lead == "back" else ""
	c.beam = "wide"
	c.colours = _colours(ctx, true)
	c.life = 99
	c.tubes = "rise"
	c.frames = "orbit"
	c.truss = _formation(ctx, "calm")
	return c

func _break_cue(story: ShowStory, ctx: Dictionary, building: bool) -> Dictionary:
	var lead := "hall" if _rng.randf() < 0.65 or float(ctx.faders.get("roof", 1.0)) < 0.3 else "roof"
	if float(ctx.faders.get(lead, 1.0)) < 0.3: lead = "back"
	var c := _base(story, lead)
	c.groups[lead] = 0.45
	c.look = _pick_look(ctx, "calm", SOFT_LOOKS)
	c.stage = "roof_fan" if lead == "roof" else ""
	c.beam = "wide"
	c.offset = 1
	c.colours = _colours(ctx, true, 1)   # the track's other colour
	c.life = 99
	c.build = building
	c.screen = _rng.randf() < 0.4
	c.tubes = "rise"
	c.frames = "nest"
	return c

# The drop: a lead that did not have the last drop, and as much of the rig as the night has earned, at once.
func _drop_cue(story: ShowStory, ctx: Dictionary) -> Dictionary:
	var lead := _pick_lead(ctx, [_last_drop_lead])
	var c := _base(story, lead)
	c.chapter = "drop"
	c.look = _pick_look(ctx, "big")
	c.row = ["sunburst", "vee", "fan"][story.drops % 3]
	match lead:
		"back": c.stage = BACK_FIGURES[_rng.randi_range(0, BACK_FIGURES.size() - 1)]
		"roof": c.stage = ROOF_FIGURES[_rng.randi_range(0, ROOF_FIGURES.size() - 1)]
	c.route = ShowFigures.ROUTES[_rng.randi_range(0, ShowFigures.ROUTES.size() - 2)] if not ctx.safe else "fill"
	c.route_now = "hold"   # the first phrase of a drop burns; the rhythm comes with the next one
	c.motion = ShowFigures.MOTIONS[_rng.randi_range(1, ShowFigures.MOTIONS.size() - 1)] if not ctx.flow else "still"
	c.motion_now = c.motion
	c.steps = 2.0
	c.life = clampi(roundi(3.0 * sqrt(float(ctx.pace)) * float(ctx.life)), 2, 5)
	c.colours = _colours(ctx, false)
	c.spread = L.HEAD_LOOKS[c.look][5] if lead == "hall" else "sides"
	c.beam = L.HEAD_LOOKS[c.look][6]
	c.tubes = "pulse"
	c.frames = "beat"
	c.truss = _formation(ctx, "big")
	var size := 2 + roundi(story.night * 4.0)
	for g in SUPPORT.get(lead, []):
		if c.groups.size() >= size: break
		if float(ctx.faders.get(g, 1.0)) >= 0.3: c.groups[g] = 0.8
	return c

# The trusses hold a formation for minutes; a new one only with a new cue once the old one has had its time.
func _formation(ctx: Dictionary, tier: String) -> int:
	var hold := 120.0 * float(ctx.pace)
	if float(ctx.t) - _truss_at < hold and _truss_at > -1000.0: return _truss
	var options := []
	for i in L.TRUSS_LOOKS.size():
		if tier in L.truss_tiers(i) and L.TRUSS_LOOKS[i] in ctx.style.trusses and i != _truss: options.append(i)
	if options.is_empty(): return _truss
	_truss = options[_rng.randi_range(0, options.size() - 1)]
	_truss_at = float(ctx.t)
	return _truss

func describe() -> String:
	if cue.is_empty(): return ""
	var support: Array = cue.groups.keys().filter(func(g): return g != cue.lead)
	var figure: String = cue.stage.replace("_", " ") if cue.stage != "" else L.HEAD_LOOKS[cue.look][0] if cue.look != "" else ""
	return "%s leads%s · %s · %s · %s" % [cue.lead, (" with " + ", ".join(support)) if not support.is_empty() else "", figure, cue.route_now, cue.motion_now]
