/datum/particle_weather
	/// How hard this weather blows at its worst, 0 to 1. Only fliers feel it.
	var/wind_strength = 0
	/// Where the wind blows to.
	var/wind_dir

/datum/particle_weather/New()
	. = ..()
	if(wind_strength)
		wind_dir = get_drift_dir() || pick(GLOB.cardinals)

/// The way the picture of this weather drifts sideways, so that the wind matches what is seen; null when it falls straight down.
/datum/particle_weather/proc/get_drift_dir()
	if(!weather_scroll_x)
		return
	. = weather_scroll_x > 0 ? EAST : WEST
	if(weather_scroll_y)
		. |= weather_scroll_y > 0 ? NORTH : SOUTH

/// How hard the wind blows now, 0 to 1.
/datum/particle_weather/proc/get_wind()
	return running ? wind_strength * severityMod() : 0

/// How hard the wind pushes at this mob where they are now, 0 to 1.
/mob/living/proc/get_wind_felt()
	var/datum/particle_weather/weather = SSParticleWeather.runningWeather
	var/wind = weather?.get_wind()
	if(!wind || !weather_turf_exposed(loc) || weather.mob_weather_immune(src))
		return 0
	return wind

// ---- Winds ----

/datum/particle_weather/rain/hurricane
	wind_strength = 1

/datum/particle_weather/dust/sandstorm
	wind_strength = 0.9

/datum/particle_weather/snow_storm
	wind_strength = 0.8

/datum/particle_weather/rain/rain_storm
	wind_strength = 0.7

/datum/particle_weather/rain/blood_rain/storm
	wind_strength = 0.7

/datum/particle_weather/ashstorm
	wind_strength = 0.6

/datum/particle_weather/dust/dust_storm
	wind_strength = 0.5

/datum/particle_weather/dry_thunderstorm
	wind_strength = 0.4

/datum/particle_weather/dust/sand_light
	wind_strength = 0.3

/datum/particle_weather/fall_leaves
	wind_strength = 0.2
