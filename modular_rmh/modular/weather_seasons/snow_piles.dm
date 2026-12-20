/// Melt damage per process of a snow pile with no weather, outside winter.
#define SNOW_MELT_DAMAGE_CLEAR 3
/// Melt damage per process of a snow pile under rain.
#define SNOW_MELT_DAMAGE_WEATHER 6
/// Melt damage per process of a snow pile on a turf warmed by a heat source.
#define SNOW_MELT_DAMAGE_HEAT 12
/// What scooping one snowball takes off a pile, in the damage that melting deals.
#define SNOWBALL_SCOOP_DAMAGE 5
/// Piles in one drift, picked at random between these.
#define SNOW_DRIFT_MIN_SIZE 4
#define SNOW_DRIFT_MAX_SIZE 9

/datum/controller/subsystem/ParticleWeather
	/// Snow piles in the world. Changed only by /obj/structure/snow creation and deletion.
	var/snow_pile_count = 0
	/// No new snow pile is placed while snow_pile_count is at or above this.
	var/max_snow_piles = MAX_SNOW_PILES
	/// Special effect attempts left in the current fire.
	var/effect_attempts_left = 0
	/// Snow piles the current fire may still create.
	var/effect_piles_left = 0
	/// Set while a drift is laid, so new piles leave the neighbour refresh to the drift.
	var/placing_drift = FALSE
	/// Melt damage for snow piles away from heat, and the world.time it was worked out.
	var/snow_melt_damage = 0
	var/snow_melt_damage_time = -1

/// Tries the running special effect on turfs picked at random from weathered_turfs, until the attempts for this fire run out.
/// Once the fire's pile budget is spent, only turfs that already have snow are tried.
/datum/controller/subsystem/ParticleWeather/proc/run_special_effect()
	var/list/turfs = weathered_turfs
	while(effect_attempts_left > 0)
		effect_attempts_left--
		var/turf_count = length(turfs)
		if(!turf_count || QDELETED(weather_special_effect))
			effect_attempts_left = 0
			return
		var/turf/target_turf = turfs[rand(1, turf_count)]
		// The list keeps turfs that were roofed after they were added.
		if(target_turf.is_weather_exposed() && (effect_piles_left > 0 || target_turf.snow) && prob(weather_special_effect.probability))
			var/count_before = snow_pile_count
			target_turf.apply_weather_effect(weather_special_effect)
			effect_piles_left -= snow_pile_count - count_before
		if(MC_TICK_CHECK)
			return

/// Melt damage for snow piles away from heat. Worked out once per tick, as every pile asks.
/datum/controller/subsystem/ParticleWeather/proc/get_snow_melt_damage()
	if(snow_melt_damage_time == world.time)
		return snow_melt_damage
	snow_melt_damage_time = world.time
	var/running_trait = runningWeather?.running ? runningWeather.target_trait : null
	if(running_trait == PARTICLEWEATHER_SNOW)
		snow_melt_damage = 0
	else if(running_trait == PARTICLEWEATHER_RAIN)
		snow_melt_damage = SNOW_MELT_DAMAGE_WEATHER
	else if(get_current_season() == SEASON_WINTER)
		snow_melt_damage = 0
	else
		snow_melt_damage = SNOW_MELT_DAMAGE_CLEAR
	return snow_melt_damage

/// The snow effect of the weather running now, or null while no snow falls.
/datum/controller/subsystem/ParticleWeather/proc/get_falling_snow()
	if(!runningWeather?.running || runningWeather.target_trait != PARTICLEWEATHER_SNOW)
		return null
	return istype(weather_special_effect, /datum/weather_effect/snow) ? weather_special_effect : null

/datum/weather_effect
	/// Snow piles one subsystem fire may create under this effect.
	var/piles_per_fire = SNOW_PILES_PER_FIRE

/datum/weather_effect/snow
	/// Layer of the first pile of a drift; the rest are layer 1.
	var/drift_center_layer = 2
	/// Percent chance per pile process that this snow fills the walk marks of an open-air pile.
	var/track_fill_chance = 50

/datum/weather_effect/snow/gentle
	name = "gentle snow effect"
	probability = 13
	drift_center_layer = 1
	piles_per_fire = 13
	track_fill_chance = 15

/// Whether a drift may spread onto this turf.
/datum/weather_effect/snow/proc/can_drift_onto(turf/target_turf)
	if(target_turf.snow || !target_turf.is_weather_exposed() || isgroundlessturf(target_turf))
		return FALSE
	if(target_turf.temperature_modification > 0)
		return FALSE
	return !target_turf.is_blocked_turf(TRUE)

/// Lays a contiguous, roughly round drift of piles from origin, within the pile cap. Returns the new piles.
/datum/weather_effect/snow/proc/start_drift(turf/origin)
	var/list/piles = list()
	var/size = rand(SNOW_DRIFT_MIN_SIZE, SNOW_DRIFT_MAX_SIZE)
	var/list/frontier = list()
	var/list/seen = list()
	seen[origin] = TRUE
	var/turf/next_turf = origin
	var/layer = drift_center_layer
	SSParticleWeather.placing_drift = TRUE
	while(next_turf && length(piles) < size && SSParticleWeather.snow_pile_count < SSParticleWeather.max_snow_piles)
		piles += new /obj/structure/snow(next_turf, layer)
		layer = 1
		for(var/direction in GLOB.cardinals)
			var/turf/candidate = get_step(next_turf, direction)
			if(!candidate || seen[candidate])
				continue
			seen[candidate] = TRUE
			if(can_drift_onto(candidate))
				frontier += candidate
		// The frontier turf nearest the origin, with some noise, keeps the drift round but ragged.
		next_turf = null
		var/best_score
		for(var/turf/candidate as anything in frontier)
			var/score = (candidate.x - origin.x) ** 2 + (candidate.y - origin.y) ** 2 + rand(0, 15) * 0.1
			if(isnull(best_score) || score < best_score)
				best_score = score
				next_turf = candidate
		frontier -= next_turf
	SSParticleWeather.placing_drift = FALSE
	refresh_drift(piles)
	return piles

/// Refreshes the corners of a new drift and of the piles around it, once each.
/datum/weather_effect/snow/proc/refresh_drift(list/piles)
	var/list/outside = list()
	for(var/obj/structure/snow/pile as anything in piles)
		if(QDELETED(pile))
			continue
		pile.update_corners()
		pile.update_appearance(UPDATE_OVERLAYS)
		for(var/obj/structure/snow/neighbour in orange(pile, 1))
			if(!(neighbour in piles))
				outside[neighbour] = TRUE
	for(var/obj/structure/snow/neighbour as anything in outside)
		neighbour.update_corners()
		neighbour.update_appearance(UPDATE_OVERLAYS)

/obj/structure/snow
	/// Living crossings since the pile last gained a layer.
	var/crossings = 0
	/// Whether anyone walked the pile since fresh snow last covered it.
	var/has_tracks = FALSE

/obj/structure/snow/proc/get_melt_damage()
	if(snowed_turf?.temperature_modification > 0)
		return SNOW_MELT_DAMAGE_HEAT
	return SSParticleWeather.get_snow_melt_damage()

/// Puts get_slowdown() where turf movement reads it.
/obj/structure/snow/proc/update_slowdown()
	object_slowdown = get_slowdown()

/obj/structure/snow/proc/add_crossing()
	has_tracks = TRUE
	if(crossings >= SNOW_PACKED_CROSSINGS)
		return
	crossings++
	if(crossings >= SNOW_PACKED_CROSSINGS)
		update_slowdown()

/// Fresh snow fills the walk marks and loosens the packed snow.
/obj/structure/snow/proc/cover_tracks()
	has_tracks = FALSE
	crossings = 0
	for(var/direction in diged)
		diged[direction] = FALSE

/// Falling snow fills the walk marks of a pile under the open sky, by chance each process.
/obj/structure/snow/proc/try_refill_tracks(datum/weather_effect/snow/falling = SSParticleWeather.get_falling_snow())
	if(!falling || !prob(falling.track_fill_chance) || !snowed_turf?.is_weather_exposed())
		return
	cover_tracks()
	update_slowdown()
	update_appearance(UPDATE_OVERLAYS)

/// An empty hand packs a snowball out of the pile, which wears the pile down a little.
/obj/structure/snow/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(. || !isliving(user))
		return
	var/mob/living/scooper = user
	if(scooper.cmode || scooper.stat != CONSCIOUS)
		return
	var/obj/item/natural/snowball/snowball = new(drop_location())
	if(!scooper.put_in_active_hand(snowball))
		qdel(snowball)
		return
	scooper.visible_message(span_notice("[scooper] packs a handful of snow into a ball."), span_notice("I pack a handful of snow into a ball."))
	playsound(src, 'sound/foley/footsteps/ftsnow4.ogg', 40, TRUE)
	damage_act(SNOWBALL_SCOOP_DAMAGE)
	return TRUE

// Falling snow covers blood and other mess the way rain washes it away.
/obj/effect/decal/cleanable/weather_act_on(weather_trait, severity)
	if(weather_trait == PARTICLEWEATHER_SNOW)
		weather_trait = PARTICLEWEATHER_RAIN
	return ..(weather_trait, severity)

/obj/effect/decal/remains/weather_act_on(weather_trait, severity)
	if(weather_trait == PARTICLEWEATHER_SNOW)
		weather_trait = PARTICLEWEATHER_RAIN
	return ..(weather_trait, severity)

#undef SNOWBALL_SCOOP_DAMAGE
#undef SNOW_MELT_DAMAGE_CLEAR
#undef SNOW_MELT_DAMAGE_WEATHER
#undef SNOW_MELT_DAMAGE_HEAT
#undef SNOW_DRIFT_MIN_SIZE
#undef SNOW_DRIFT_MAX_SIZE
