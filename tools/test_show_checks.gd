extends SceneTree
# Prove the checker rejects deliberately wrong outputs, not only a good replay.
func _initialize() -> void:
	_visual_cues()
	_story()
	_designer()
	for name in ["sv_beat", "sv_energy", "sv_hands", "sv_haze", "sv_phones"]:
		RenderingServer.global_shader_parameter_add(name, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	var rig := Rig.new()
	var hall := Hall.new()
	var listen := Listen.new()
	var rb := Rekordbox.new()
	seed(19)
	var show := Show.new(rig, hall)
	show.source = "fixture"
	show.title = "Test"
	show.bpm = 120.0
	var good := ShowChecks.new()
	listen.ev_drop = true
	show.section = "peak"
	show.dropped = true
	good.before(listen, rb)
	good.observe(0.05, show, rb)
	assert(good.report().passed and good.report().matched_drops == 1)
	var late := ShowChecks.new()
	show.dropped = false
	late.before(listen, rb)
	late.observe(0.05, show, rb)
	assert(not late.report().passed and late.failures[0].rule == "drop_timing")
	listen.ev_drop = false
	var dark := ShowChecks.new()
	rig.fixtures.append(Rig.Fixture.new())
	show.section = "groove"
	for n in 50: dark.observe(0.1, show, rb)
	assert(not dark.report().passed and dark.failures[0].rule == "dark")
	rig.fixtures.clear()
	var jitter := ShowChecks.new()
	for section in ["groove", "break", "groove"]:
		show.section = section
		jitter.observe(0.1, show, rb)
		if jitter.section_changes == 1: jitter.observe(10.0, show, rb)
	assert(not jitter.report().passed and jitter.failures[0].rule == "section_jitter")
	var repeated := ShowChecks.new()
	for look in [["A"], ["B"], ["A"], ["B"]]:
		show.hall_look = look
		repeated.observe(0.1, show, rb)
	assert(not repeated.report().passed and repeated.report().failures[-1].rule == "variation")
	listen.section = "groove"
	listen.phase = "groove"
	listen.bpm = 128.0
	show.genre = "house"
	show.update(0.1, listen, rb)
	assert(show.mood_key == "house")
	show.genre = "techno-raw-deep-hypnotic"
	show.update(0.1, listen, rb)
	assert(show.mood_key == "raw")
	show.genre = "hard-techno"
	show.update(0.1, listen, rb)
	assert(show.mood_key == "hard")
	rig.free()

	hall.free()
	listen.free()
	rb.free()
	print("show checks: good drop accepted; wrong outputs rejected; a dark room is caught; genre changes the mood at once")
	quit()

func _visual_cues() -> void:
	var visuals := StageVisuals.new()
	var seen := {}
	var red := [Color.RED]
	for n in 3200:
		visuals.update(0.1, n * 0.2, "groove", 0.7, red, 1.0, false, true)
		seen[visuals.current] = true
	assert(seen.size() == 6, "The screen repeats without visiting all six scenes")
	assert(visuals.color.is_equal_approx(Color.RED) and visuals.accent.is_equal_approx(Color.RED), "Monochrome cues must stay monochrome")
	visuals.update(0.1, 650.0, "groove", 0.7, red, 0.0, false, true)
	assert(visuals.level == 0.0, "A blackout must close the screen on the same frame")
	for n in 100: visuals.update(0.1, 651.0 + n * 0.2, "break", 0.3, red, 1.0, true, true)
	assert(visuals.current == 3 and visuals.pulse == 0.0 and visuals.level < 0.23, "Breaks must settle into a quiet orbit")
	visuals.update(0.1, 680.0, "groove", 0.7, red, 1.0, false, false)
	assert(visuals.level == 0.0, "A disabled screen must remain dark")
	# The same show at a different rendering frame rate keeps its movement.
	var slow := StageVisuals.new()
	var fast := StageVisuals.new()
	for n in 100: slow.update(0.1, n * 0.2, "groove", 0.7, red, 1.0, false, true)
	for n in 200: fast.update(0.05, n * 0.1, "groove", 0.7, red, 1.0, false, true)
	assert(absf(slow.motion - fast.motion) < 0.001, "Visual movement must not depend on frame rate")

# The story: phrases count from the music's real boundaries, a build raises the tension, a break lets it go, and
# every drop earns the night more of the rig.
func _story() -> void:
	var story := ShowStory.new()
	var at := {"beat": 0.0}   # lambdas capture by value: the clock lives in a dictionary
	var play := func(section: String, beats: float, build := 0.0) -> void:
		var end: float = at.beat + beats
		while at.beat < end:
			at.beat += 0.1
			story.update(0.05, at.beat, section, build, false)
	play.call("intro", 60.0)
	assert(story.chapter == "intro" and story.phrase == 1, "An intro of 60 beats is in its second phrase")
	play.call("groove", 40.0)   # the groove began on beat 60: its phrase line is 60 + 32
	assert(story.chapter == "groove" and story.phrase == 1 and absf(story.phrase_from - 92.0) < 0.2, "Phrases count from the groove's first bar")
	var grooving := story.tension
	play.call("break", 16.0)
	assert(story.tension < grooving, "A break lets the tension go")
	play.call("build", 16.0, 0.9)
	assert(story.tension > 0.8, "A build raises the tension")
	var small := story.size()
	var beat: float = at.beat + 0.1
	story.update(0.05, beat, "peak", 0.0, true)
	assert(story.chapter == "drop" and story.tension == 1.0 and story.new_chapter, "The drop lands on its frame")
	var first := story.size()
	for n in 2:
		beat += 64.0
		story.update(0.05, beat, "peak", 0.0, true)
	assert(story.size() > first and first > small, "Every drop earns more of the rig")
	beat += 1.0
	story.update(0.05, beat, "peak", 0.0, false)
	beat += 40.0
	story.update(0.05, beat, "peak", 0.0, false)
	assert(story.chapter == "peak", "After a phrase the drop becomes the peak")
	# a tease: the kick comes back for a bar or two inside a long break; the break goes on and the night earns nothing
	var tease := ShowStory.new()
	var tb := 0.0
	for n in 400:
		tb += 0.1
		tease.update(0.05, tb, "break", 0.0, false)
	var night_before := tease.night
	tb += 0.1
	tease.update(0.05, tb, "peak", 0.0, true)
	for n in 60:
		tb += 0.1
		tease.update(0.05, tb, "peak", 0.0, false)
	tease.update(0.05, tb + 0.1, "break", 0.0, false)
	assert(tease.chapter == "break" and tease.teased and tease.drops == 0 and tease.night < night_before + 0.05, "A tease is not a drop")

# The designer: one cue at a time, changed only on a phrase line or a new chapter, a drop on its beat, never the
# same lead twice in a row in the groove, never more groups than the story allows.
func _designer() -> void:
	for gentle in [false, true]:
		var story := ShowStory.new()
		var designer := ShowDesigner.new()
		var style := ShowLooks.style_of("techno", "Techno")
		var ctx := {"style": style, "family": "Techno", "pal": [Color.RED, Color.WHITE, Color.BLUE], "multi": false, "safe": gentle,
			"flow": false, "faders": {}, "life": 1.0, "identity": "techno:Test", "t": 0.0, "pace": float(style.pace), "countin": -1.0}
		var beat := 0.0
		var leads: Array = []
		var cues := 0
		for n in 24000:
			beat += 0.1
			ctx.t = n * 0.05
			var bar := fposmod(beat / 4.0, 176.0)
			var section := "intro" if bar < 16.0 else "groove" if bar < 64.0 else "break" if bar < 72.0 else "build" if bar < 80.0 else "peak" if bar < 144.0 else "groove"
			var dropped := section == "peak" and fposmod((beat - 0.1) / 4.0, 176.0) < 80.0
			story.update(0.05, beat, section, clampf((bar - 72.0) / 8.0, 0.0, 1.0) if section == "build" else 0.0, dropped)
			designer.update(beat, story, ctx)
			if designer.changed:
				cues += 1
				assert(story.new_phrase or story.new_chapter, "A cue changes only on a phrase line or a new chapter")
				assert(designer.cue.groups.size() <= maxi(story.size(), 1) or story.chapter == "drop", "A cue uses no more groups than the story allows")
				if story.chapter == "drop": assert(designer.fade == 1.0, "A drop is on its beat, not a crossfade")
				if story.chapter in ["groove", "peak"] and not leads.is_empty() and designer.prev.get("chapter", "") in ["groove", "peak"]:
					assert(designer.cue.lead != leads.back(), "The groove hands over to another lead")
				leads.append(designer.cue.lead)
				if gentle: assert(designer.cue.route != "sparkle", "Gentle mode plays no sparkle")
		assert(cues >= 12, "A long set plays many cues")
		var kinds := {}
		for l in leads: kinds[l] = true
		assert(kinds.size() >= 3, "Different groups take the lead")
