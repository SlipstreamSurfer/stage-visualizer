extends SceneTree
# A controlled set with two breaks and two drops, in seven genres: the rig plays, the cues move on, and the story
# holds (the break steps back, the drop goes beyond the groove).
var options := {}
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1] if pair.size() > 1 else "1"
	call_deferred("_run")

func _run() -> void:
	for name in ["sv_beat", "sv_energy", "sv_hands", "sv_haze", "sv_phones"]:
		RenderingServer.global_shader_parameter_add(name, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	var rig := Rig.new()
	root.add_child(rig)
	rig.build()
	var hall := Hall.new()
	hall.stage_screen = Node3D.new()
	hall.add_child(hall.stage_screen)
	var listen := Listen.new()
	var rb := Rekordbox.new()
	var results := {}
	var failed := false
	var raw_genre := "techno-raw-deep-hypnotic"
	for genre in ["techno-peak-time-driving", raw_genre, "minimal-deep-tech", "hard-techno", "house", "melodic-house-techno", "trance-main-floor"]:
		seed(37)
		var show := Show.new(rig, hall, {"genre": genre, "seed": 37})
		var total := 0.0
		var measured := 0
		var minimum := 1.0
		var dark_beats := 0.0
		var longest_rest := 0.0
		var cues := {}
		var leads := {}
		var lit_by_group := {}
		var part_sum := {"groove": 0.0, "break": 0.0, "drop": 0.0}
		var part_n := {"groove": 0, "break": 0, "drop": 0}
		var wash_sum := 0.0
		var wash_n := 0
		var most_hues := 0
		var previous := ""
		for n in 2400:
			var b := n * 128.0 / 600.0
			var breaking := (b >= 144.0 and b < 176.0) or (b >= 432.0 and b < 464.0)
			listen.beat = b
			listen.bpm = 128.0
			listen.latency = 0.0
			listen.source = "fixture"
			listen.title = "Choreography test"
			listen.section = "intro" if b < 16.0 else "break" if breaking else "peak" if b >= 176.0 else "groove"
			listen.phase = "break" if breaking else "groove"
			listen.build = clampf((b - (160.0 if b < 432.0 else 448.0)) / 16.0, 0.0, 1.0) if breaking else 0.0
			listen.ev_drop = previous == "break" and listen.section == "peak"
			listen.track_changed = n == 0
			listen.energy = 0.85 if not breaking else 0.3
			listen.since_kick = fposmod(b, 1.0) if not breaking else 10.0
			listen.kick = not breaking and int(floorf(b)) != int(floorf(b - 128.0 / 600.0))
			previous = listen.section
			show.update(0.1, listen, rb)
			cues[show.designer.count] = true
			leads[show.designer.cue.lead] = true
			var count := 0
			var wanted: Array = show.colours_in_use.map(func(c): return ShowDirector._vivid(c))
			var burning := {}
			for fixture in rig.fixtures:
				if fixture.level > 0.05: lit_by_group[fixture.group] = true
				if fixture.level > 0.003: count += 1
				# which of the cue's colours burn on a head right now (a gradient between two does not count as a third)
				if fixture.level > 0.05:
					for i in wanted.size():
						var c: Color = wanted[i]
						if absf(fixture.color.r - c.r) + absf(fixture.color.g - c.g) + absf(fixture.color.b - c.b) < 0.35: burning[i] = true
			for batten in rig.battens:
				if maxf(batten.level, batten.strobe) > 0.003: count += 1
			var light := 0.0
			for fixture in rig.fixtures:
				if fixture.kind != Rig.WASH: light += fixture.level   # the beams and spots; a colour bath in a break is no step forward
			var ratio := float(count) / (rig.fixtures.size() + rig.battens.size())
			# the story's parts: the groove before the first break, the break itself, the first phrase after a drop
			var part := "groove" if b >= 48.0 and b < 144.0 else "break" if breaking and listen.build < 0.3 else "drop" if (b >= 176.0 and b < 200.0) or (b >= 464.0 and b < 488.0) else ""
			if part != "":
				part_sum[part] += light
				part_n[part] += 1
			if not breaking and b > 40.0:
				for fixture in rig.fixtures:
					if fixture.kind == Rig.WASH:
						wash_sum += fixture.level
						wash_n += 1
			if b > 40.0: most_hues = maxi(most_hues, burning.size())
			total += ratio
			minimum = minf(minimum, ratio)
			dark_beats = dark_beats + 128.0 / 600.0 if count == 0 and not breaking else 0.0
			longest_rest = maxf(longest_rest, dark_beats)
			measured += 1
		var mean := {}
		for k in part_sum: mean[k] = part_sum[k] / maxf(1.0, part_n[k])
		var result := {"mean_lit": total / measured, "min_lit": minimum, "cues": cues.size(), "leads": leads.size(),
			"groups_lit": lit_by_group.keys(), "longest_rest_beats": longest_rest, "groove_light": mean.groove,
			"break_light": mean["break"], "drop_light": mean.drop, "wash_mean": wash_sum / maxf(1.0, wash_n), "most_hues": most_hues}
		results[genre] = result
		print(genre, " ", JSON.stringify(result))
		# a show, not an empty room: the rig plays while the music does, and it moves on through several cues and leads
		if result.longest_rest_beats > 4.0 or result.cues < 5 or result.leads < 3:
			printerr("Presence/variation contract failed: ", genre)
			failed = true
		# a story: the break steps back from the groove, the drop goes beyond it
		if not (result.break_light < result.groove_light and result.drop_light > result.groove_light * 1.15):
			printerr("Story contract failed (break < groove < drop): ", genre)
			failed = true
		# every part of the stage gets its turn
		for g in ["hall", "back", "roof", "front"]:
			if not g in result.groups_lit:
				printerr("A group never lights: ", genre, " ", g)
				failed = true
		# Raw / Deep / Hypnotic burns three or more colours at once, with washes that are not a room lamp
		if genre == raw_genre and (result.most_hues < 3 or result.wash_mean > 0.75 * results["techno-peak-time-driving"].wash_mean):
			printerr("Raw / Deep / Hypnotic colour or wash contract failed: ", JSON.stringify(result))
			failed = true
		# every other genre plays a pair of colours at a time
		if genre != raw_genre and result.most_hues > 2:
			printerr("Another genre changed its colours: ", genre, " ", JSON.stringify(result))
			failed = true
	var path: String = options.get("output", "res://local/choreography.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(results, "  "))
	file.close()
	rig.free()
	hall.free()
	listen.free()
	rb.free()
	quit(1 if failed else 0)
