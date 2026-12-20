//RMH EDITED - snow particles removed

/datum/particle_weather/snow_gentle
	name = "Gentle Snow"
	desc = "Gentle Snow, la la description."
	//RMH EDITED START
	weather_icon_state = "snow"
	weather_visual_color = "#ffffff"
	weather_scroll_x = -512
	weather_scroll_y = -512
	weather_scroll_time = 64
	weather_alpha_min = 105
	weather_alpha_max = 225
	weather_tile_count = 4
	//RMH EDITED END

	scale_vol_with_severity = TRUE
	weather_sounds = /datum/looping_sound/snow

	minSeverity = 1
	maxSeverity = 10
	maxSeverityChange = 5
	severitySteps = 5
	immunity_type = TRAIT_SNOWSTORM_IMMUNE
	probability = 1
	target_trait = PARTICLEWEATHER_SNOW
	weather_special_effect = /datum/weather_effect/snow/gentle //RMH EDITED
	forecast_tag = "snow"

	temperature_modification = -10


//Makes you a little chilly
/datum/particle_weather/snow_gentle/weather_act(mob/living/L)
	L.snow_shiver = world.time + 7 SECONDS


/datum/particle_weather/snow_storm
	name = "Snow Storm"
	desc = "Snow Storm, la la description."
	//RMH EDITED START
	weather_icon_state = "snow_storm"
	weather_visual_color = "#ffffff"
	weather_scroll_x = -512
	weather_scroll_y = -512
	weather_scroll_time = 36
	weather_alpha_min = 130
	weather_alpha_max = 245
	weather_tile_count = 4
	//RMH EDITED END

	scale_vol_with_severity = TRUE
	weather_sounds = /datum/looping_sound/snow

	minSeverity = 40
	maxSeverity = 100

	weather_duration_lower = 4 MINUTES
	weather_duration_upper = 10 MINUTES

	maxSeverityChange = 50
	severitySteps = 50
	immunity_type = TRAIT_SNOWSTORM_IMMUNE
	probability = 1
	target_trait = PARTICLEWEATHER_SNOW
	weather_special_effect = /datum/weather_effect/snow
	forecast_tag = "snow"

	temperature_modification = -15

/datum/weather_effect/snow
	name = "snow effect"
	probability = 40

/datum/weather_effect/snow/effect_affect(turf/target_turf)
	if(isgroundlessturf(target_turf))
		return // snow cannot accumulate here
	//RMH EDITED START
	if(!target_turf.snow && !target_turf.is_weather_exposed())
		return // a full pile next to a roof does not spill under it
	if(target_turf.temperature_modification > 0)
		return // a heat source melts it
	if(!target_turf.snow)
		start_drift(target_turf)
	else
		target_turf.snow.weathered(src)
	//RMH EDITED END

//Makes you a lot little chilly
/mob/living/var/snow_shiver

/datum/particle_weather/snow_storm/weather_act(mob/living/L)
	L.snow_shiver = world.time + 10 SECONDS

/particles/fog
	icon = 'icons/effects/particles/smoke.dmi'
	icon_state = list("chill_1" = 2, "chill_2" = 2, "chill_3" = 1)

/particles/fog/breath
	count = 1
	spawning = 1
	lifespan = 1 SECONDS
	fade = 0.5 SECONDS
	grow = 0.05
	spin = 2
	color = "#fcffff77"

/turf
	var/obj/structure/snow/snow

/turf/proc/apply_weather_effect(datum/weather_effect/effect)
	SIGNAL_HANDLER
	if(!effect)
		return

	if(is_blocked_turf(TRUE))
		return

	effect.effect_affect(src)

/obj/structure/snow
	name = "snow"
	desc = "A big pile of snow."
	icon = 'modular_rmh/icons/effects/snow.dmi' //RMH EDITED
	icon_state = MAP_SWITCH("blank", "snow_1")
	var/icon_prefix = "snow"
	anchored = TRUE
	density = FALSE
	plane = GAME_PLANE
	layer = TABLE_LAYER - 0.1
	var/bleed_layer = 0
	var/progression = 0
	var/turf/snowed_turf
	var/list/snows_connections = list(list("0", "0", "0", "0"), list("0", "0", "0", "0"), list("0", "0", "0", "0"))
	var/list/diged = list("2" = 0, "1" = 0, "8" = 0, "4" = 0)

/obj/structure/snow/Initialize(mapload, bleed_layers)
	. = ..()
	bleed_layer = bleed_layers
	if(!bleed_layer)
		bleed_layer = rand(1, 3)

	//RegisterSignal(src, COMSIG_ATOM_TURF_CHANGE, PROC_REF(update_visuals_effects))

	START_PROCESSING(SSslowobj, src)
	//RMH EDITED START
	SSParticleWeather.snow_pile_count++
	// A random start spreads the melting of piles laid in one storm over several processes.
	progression = rand(0, bleed_layer * 40) * 0.1
	update_slowdown()
	if(SSParticleWeather.placing_drift)
		// The drift refreshes its piles and their neighbours once it is laid.
		snowed_turf = get_turf(src)
		snowed_turf.snow = src
	else
		update_corners(TRUE)
		update_appearance(UPDATE_OVERLAYS)
	snowed_turf?.update_snow_bulges(TRUE)
	//RMH EDITED END

/obj/structure/snow/Destroy(force)
	STOP_PROCESSING(SSslowobj, src)
	SSParticleWeather.snow_pile_count-- //RMH EDITED
	var/turf/old_turf = get_turf(src) //RMH EDITED - the parent moves us to nullspace
	//RMH EDITED START - another pile may hold the turf by now
	if(snowed_turf?.snow == src)
		snowed_turf.snow = null
	//RMH EDITED END
	snowed_turf = null

	. = ..()

	for(var/obj/structure/snow/bordered_snow in orange(old_turf, 1)) //RMH EDITED
		if(!bordered_snow)
			continue
		if(bordered_snow == src)
			continue
		bordered_snow.update_corners(ignored = src)
		bordered_snow.update_appearance(UPDATE_OVERLAYS)
	old_turf?.update_snow_bulges() //RMH EDITED


/obj/structure/snow/process()
	//RMH EDITED START
	// Appearance changes only through changing_layer(), when the depth changes.
	var/melt_damage = get_melt_damage()
	if(melt_damage)
		damage_act(melt_damage)
	else if(has_tracks)
		try_refill_tracks()
	//RMH EDITED END

/obj/structure/snow/proc/get_slowdown()
	//RMH EDITED START
	if(crossings >= SNOW_PACKED_CROSSINGS)
		return 0
	//RMH EDITED END
	return 1.5 * bleed_layer

//RMH EDITED - update_visuals_effects() is gone: deep snow no longer hides the legs of whoever stands in it.

/obj/structure/snow/proc/update_corners(propagate = FALSE, obj/structure/ignored)
	var/list/snow_dirs = list(list(), list(), list())
	var/turf/turf = get_turf(src)
	if(!turf)
		return
	if(turf != snowed_turf)
		if(snowed_turf)
			snowed_turf.snow = null
		snowed_turf = turf
		snowed_turf.snow = src

	for(var/obj/structure/snow/bordered_snow in orange(src, 1))
		if(!bordered_snow)
			continue
		if(ignored == bordered_snow)
			continue

		if(propagate)
			bordered_snow.update_corners()
			bordered_snow.update_appearance(UPDATE_OVERLAYS)

		var/direction = get_dir(src, bordered_snow)
		for(var/deep = 1 to length(snow_dirs))
			if(deep > bleed_layer)
				continue

			if(deep > bordered_snow.bleed_layer)
				continue

			snow_dirs[deep] += direction

	for(var/deep = 1 to length(snow_dirs))
		snows_connections[deep] = dirs_to_corner_states(snow_dirs[deep])

/obj/structure/snow/update_overlays()
	. = ..()
	for(var/deep = 1 to length(snows_connections))
		if(deep > bleed_layer)
			continue

		for(var/i = 1 to 4)
			. += image(icon, "[icon_prefix]_[deep]_[snows_connections[deep][i]]", dir = 1<<(i-1))

	var/new_overlay = ""
	for(var/i in diged)
		if(diged[i]) //RMH EDITED
			new_overlay += i
	//RMH EDITED START
	if(new_overlay)
		. += new_overlay
	//RMH EDITED END

/obj/structure/snow/proc/damage_act(damage)
	if(progression > damage / 5)
		progression -= damage / 5
	else
		changing_layer(min(bleed_layer - max(1, round(damage / (bleed_layer * 20), 1)), MAX_LAYER_SNOW_LEVELS)) //RMH EDITED - at least one layer; small damage rounds to zero
		progression = bleed_layer * 4

/obj/structure/snow/bullet_act(obj/projectile/proj, def_zone, piercing_hit)
	return FALSE

/obj/structure/snow/proc/weathered(datum/weather_effect/effect)
	//RMH EDITED START
	// Random sampling hits a pile rarely, so each hit is a real chance to deepen.
	if(!prob(SNOW_DEEPEN_CHANCE))
		return
	if(bleed_layer < MAX_LAYER_SNOW_LEVELS)
		changing_layer(bleed_layer + 1)
		return
	for(var/direction in GLOB.alldirs)
		var/turf/turf = get_step(loc, direction)
		if(!turf)
			continue
		if(!turf.snow)
			turf.apply_weather_effect(effect)
			break
		else if(turf.snow.bleed_layer != MAX_LAYER_SNOW_LEVELS)
			turf.snow.weathered(effect)
			break
	//RMH EDITED END

/obj/structure/snow/proc/changing_layer(new_layer)
	if(isnull(new_layer) || new_layer == bleed_layer)
		return

	var/gained = new_layer > bleed_layer //RMH EDITED
	bleed_layer = max(0, new_layer)

	if(!bleed_layer)
		qdel(src)
		return

	//RMH EDITED START
	if(gained)
		cover_tracks()
		snowed_turf?.update_snow_bulges(TRUE)
	update_slowdown()
	//RMH EDITED END

	update_corners(TRUE)
	update_appearance(UPDATE_OVERLAYS)


/obj/structure/snow/ex_act(severity)
	damage_act(severity)

/obj/structure/snow/Crossed(atom/movable/arrived)
	. = ..()
	if(isliving(arrived))
		add_crossing() //RMH EDITED
		set_diged_ways(REVERSE_DIR(arrived.dir))

/obj/structure/snow/Uncrossed(atom/movable/gone)
	. = ..()
	if(isliving(gone))
		set_diged_ways(gone.dir)

/obj/structure/snow/proc/set_diged_ways(dir)
	//RMH EDITED START
	// Marks stay until the pile gains a layer.
	var/key = "[dir]"
	if(!(key in diged) || diged[key])
		return
	diged[key] = TRUE
	has_tracks = TRUE
	//RMH EDITED END
	update_appearance(UPDATE_OVERLAYS)

#define CORNER_NONE 0
#define CORNER_COUNTERCLOCKWISE 1
#define CORNER_DIAGONAL 2
#define CORNER_CLOCKWISE 4

/proc/dirs_to_corner_states(list/dirs)
	if(!istype(dirs))
		return

	var/list/ret = list(NORTHWEST, SOUTHEAST, NORTHEAST, SOUTHWEST)

	for(var/i = 1 to ret.len)
		var/dir = ret[i]
		. = CORNER_NONE
		if(dir in dirs)
			. |= CORNER_DIAGONAL
		if(turn(dir,45) in dirs)
			. |= CORNER_COUNTERCLOCKWISE
		if(turn(dir,-45) in dirs)
			. |= CORNER_CLOCKWISE
		ret[i] = "[.]"

	return ret

#undef CORNER_NONE
#undef CORNER_COUNTERCLOCKWISE
#undef CORNER_DIAGONAL
#undef CORNER_CLOCKWISE


/turf/Exited(atom/movable/gone, direction)
	if(!istype(gone))
		return
	SEND_SIGNAL(src, COMSIG_TURF_EXITED, gone, direction)
	SEND_SIGNAL(gone, COMSIG_MOVABLE_TURF_EXITED, src, direction)
