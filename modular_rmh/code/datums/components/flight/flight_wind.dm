/// Shortest and longest time between gusts in the worst wind. They come further apart as the wind drops.
#define GUST_INTERVAL_MIN (10 SECONDS)
#define GUST_INTERVAL_MAX (20 SECONDS)
/// How much further apart gusts strong enough to move a heavy flier are.
#define GUST_HEAVY_FACTOR 2
/// Extra effort per tile when flying dead against the worst wind.
#define WIND_DRAG 2
/// Shortest time between remarks on the wind rising or falling.
#define WIND_REMARK_DELAY (30 SECONDS)

/datum/component/flight
	/// How hard the wind pushes at the flier, 0 to 1, as last felt.
	var/wind = 0
	COOLDOWN_DECLARE(next_gust)
	COOLDOWN_DECLARE(wind_remark)

/datum/component/flight/process(delta_time)
	feel_wind()

/// Notices the wind rise and fall around the flier, and lets it catch them now and then. Whoever perches is out of it.
/datum/component/flight/proc/feel_wind()
	var/mob/living/flier = parent
	var/old_wind = wind
	wind = perched ? 0 : flier.get_wind_felt()
	if(!wind)
		if(old_wind && !perched)
			to_chat(flier, span_notice("The wind lets go of me."))
		return
	if(!old_wind)
		schedule_gust()
		if(COOLDOWN_FINISHED(src, wind_remark))
			COOLDOWN_START(src, wind_remark, WIND_REMARK_DELAY)
			to_chat(flier, span_warning("The wind tears at me, blowing [dir2text(get_wind_dir())]. It is hard going against it."))
		return
	if(COOLDOWN_FINISHED(src, next_gust))
		schedule_gust()
		gust()

/datum/component/flight/proc/get_wind_dir()
	return SSParticleWeather.runningWeather?.wind_dir

/datum/component/flight/proc/schedule_gust()
	COOLDOWN_START(src, next_gust, rand(GUST_INTERVAL_MIN, GUST_INTERVAL_MAX) / wind * (heavy ? GUST_HEAVY_FACTOR : 1))

/// Blows the flier one tile downwind, but never under a roof or into a wall. It costs them a tile's worth of effort.
/datum/component/flight/proc/gust()
	var/mob/living/flier = parent
	var/wind_dir = get_wind_dir()
	if(!wind_dir || flier.pulledby || flier.buckled || !weather_turf_exposed(get_step(flier, wind_dir)))
		return
	var/old_dir = flier.dir
	if(!step(flier, wind_dir))
		return
	flier.setDir(old_dir)
	to_chat(flier, span_warning("A gust shoves me [dir2text(wind_dir)]!"))

/// How many calm tiles' worth of effort one tile in this direction takes.
/datum/component/flight/proc/get_tile_effort(direction)
	var/wind_dir = get_wind_dir()
	if(!wind || !wind_dir || !direction)
		return 1
	var/against = abs(closer_angle_difference(dir2angle(direction), dir2angle(wind_dir))) / 180
	return 1 + WIND_DRAG * wind * against

#undef GUST_INTERVAL_MIN
#undef GUST_INTERVAL_MAX
#undef GUST_HEAVY_FACTOR
#undef WIND_DRAG
#undef WIND_REMARK_DELAY
