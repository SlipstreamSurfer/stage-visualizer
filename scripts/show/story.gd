class_name ShowStory
extends RefCounted
# The story, as a lighting designer keeps it in their head: which chapter of the track plays (intro, groove, break,
# build, drop, peak, outro), where the eight-bar phrase is, how much tension the music holds, and how much of the
# rig the night has earned. The first drop of a night is not its biggest moment: every drop earns a little more.
#
# Phrases are counted from the last real boundary in the music: a new chapter re-anchors the grid at its bar line,
# so cues change where the track changes and not on a count that drifted away from it.

const PHRASE := 32.0          # beats: eight bars
const NIGHT_START := 0.35
const NIGHT_REST := 0.45      # where the night settles between drops

var chapter := "intro"
var chapter_from := 0.0       # the beat it began
var phrase := 0               # phrases since the chapter began
var phrase_from := 0.0        # the beat the phrase began
var new_phrase := false       # this frame: a phrase began (also true on a new chapter)
var new_chapter := false      # this frame: a chapter began
var was := ""                 # the chapter before
var tension := 0.15           # 0..1
var night := NIGHT_START      # 0..1
var drops := 0
var grooves := 0              # phrases of groove and peak since the last break: a long groove grows
var build := 0.0
var teased := false           # the last drop was a tease: the kick came back for a moment and the break went on
var confirmed := true         # the drop has held for four bars: only then does it count for the night

const HOLD := 16.0            # beats a drop must hold to be a drop

var _beat := -1.0

func reset(beat: float) -> void:
	chapter = "intro"
	was = ""
	chapter_from = _bar(beat)
	phrase_from = chapter_from
	phrase = 0
	grooves = 0
	tension = 0.15
	_beat = beat
	new_chapter = true   # the start is a chapter of its own
	new_phrase = true

# section: the music's part (music.gd), dropped: the drop landed on this frame.
func update(dt: float, beat: float, section: String, build_now: float, dropped: bool) -> void:
	new_phrase = false
	new_chapter = false
	build = build_now
	if _beat < 0.0 or beat < _beat - 8.0: reset(beat)   # the start, or the track jumped back
	_beat = beat
	var want: String = {"intro": "intro", "groove": "groove", "build": "build", "break": "break", "peak": "peak", "outro": "outro"}.get(section, "groove")
	if chapter == "drop" and not confirmed and beat - chapter_from >= HOLD:
		confirmed = true
		drops += 1
		night = minf(1.0, night + 0.2)
	if dropped:
		_begin("drop", floorf(beat + 0.5))   # on the beat itself
		confirmed = false
		teased = false
	elif chapter == "drop" and not confirmed and want in ["break", "build"]:
		# a tease: the kick came back for a bar or two inside a long break; the break goes on where it was
		teased = true
		_begin(want, _bar(beat))
	elif chapter == "drop":
		if beat - chapter_from >= PHRASE or want in ["break", "build", "outro", "intro"]:
			_begin("peak" if want in ["peak", "groove"] else want, chapter_from + PHRASE if want in ["peak", "groove"] else _bar(beat))
	elif want != chapter:
		# the music moved on: the drop's afterglow, a groove after a peak, a break: a new chapter on the bar line
		_begin(want, _bar(beat))
	var n := floori((beat - phrase_from) / PHRASE)
	if n >= 1:
		phrase += 1
		phrase_from += PHRASE * n
		new_phrase = true
		if chapter in ["groove", "peak"]: grooves += 1
	# the night: every drop earns more of the rig, and it settles back slowly between them
	night = move_toward(night, NIGHT_REST, dt / 2400.0)
	var target := _tension()
	var rate := 6.0 if target > tension else 1.5
	if chapter == "drop": tension = 1.0
	else: tension = move_toward(tension, target, dt * rate * absf(target - tension) + dt * 0.01)

func _begin(name: String, at: float) -> void:
	if name in ["break", "build"] and not chapter in ["break", "build", "drop"]: grooves = 0
	if not name in ["break", "build"]: teased = false
	was = chapter
	chapter = name
	chapter_from = at
	phrase_from = at
	phrase = 0
	new_chapter = true
	new_phrase = true

func _tension() -> float:
	match chapter:
		"intro": return 0.15 + 0.06 * minf(phrase, 3.0)
		"groove": return 0.35 + 0.07 * minf(grooves, 4.0)
		"break": return 0.12 + 0.12 * build
		"build": return 0.3 + 0.7 * build
		"peak": return 0.9 - 0.06 * minf(phrase, 3.0)
		"outro": return maxf(0.1, 0.3 - 0.06 * phrase)
	return 1.0

# How far the phrase has come, 0..1.
func progress(beat: float) -> float:
	return clampf((beat - phrase_from) / PHRASE, 0.0, 1.0)

# Beats until the next phrase line.
func ahead(beat: float) -> float:
	return phrase_from + PHRASE - beat

# How many groups a look may use now: the tension of the music, limited by what the night has earned.
func size() -> int:
	match chapter:
		"intro", "outro": return 1
		"break": return 1 if build < 0.5 else 2
		"build": return 2
		"drop": return 2 + roundi(night * 4.0)
	return clampi(2 + roundi(tension * night * 3.0), 2, 5)

static func _bar(beat: float) -> float:
	return roundf(beat / 4.0) * 4.0

func describe() -> String:
	return "%s · phrase %d · tension %d%% · night %d%%" % [chapter, phrase + 1, roundi(tension * 100.0), roundi(night * 100.0)]
