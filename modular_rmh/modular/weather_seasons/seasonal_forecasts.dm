/// Forecast for one season of the calendar.
/datum/forecast/seasonal
	name = "Seasonal Forecast"
	/// SEASON_* value this forecast belongs to.
	var/season

/datum/forecast/seasonal/spring
	name = "Spring Forecast"
	season = SEASON_SPRING
	dawn_prob = 30
	day_prob = 20
	dusk_prob = 33
	night_prob = 40
	dawn_weather = list(/datum/particle_weather/rain/rain_gentle = 10, /datum/particle_weather/fog = 6, /datum/particle_weather/petals = 6)
	day_weather = list(/datum/particle_weather/rain/rain_gentle = 10, /datum/particle_weather/petals = 6)
	dusk_weather = list(/datum/particle_weather/rain/rain_gentle = 20, /datum/particle_weather/rain/rain_storm = 12, /datum/particle_weather/fog = 4, /datum/particle_weather/hail = 2, /datum/particle_weather/fireflies = 4)
	night_weather = list(/datum/particle_weather/rain/rain_gentle = 20, /datum/particle_weather/rain/rain_storm = 12, /datum/particle_weather/fog = 4, /datum/particle_weather/fireflies = 4, /datum/particle_weather/rain/blood_rain = 3, /datum/particle_weather/rain/blood_rain/storm = 2)
	temp_ranges = list(
		"dawn" = list(6, 14),
		"day" = list(12, 20),
		"dusk" = list(8, 16),
		"night" = list(3, 9),
	)

/datum/forecast/seasonal/summer
	name = "Summer Forecast"
	season = SEASON_SUMMER
	dawn_prob = 15
	day_prob = 10
	dusk_prob = 20
	night_prob = 25
	dawn_weather = list(/datum/particle_weather/rain/rain_gentle = 10, /datum/particle_weather/fog = 3)
	day_weather = list(/datum/particle_weather/rain/rain_gentle = 8, /datum/particle_weather/heatwave = 6)
	dusk_weather = list(/datum/particle_weather/rain/rain_gentle = 10, /datum/particle_weather/rain/rain_storm = 14, /datum/particle_weather/fireflies = 6, /datum/particle_weather/dry_thunderstorm = 3)
	night_weather = list(/datum/particle_weather/rain/rain_gentle = 12, /datum/particle_weather/rain/rain_storm = 12, /datum/particle_weather/fireflies = 6, /datum/particle_weather/dry_thunderstorm = 2, /datum/particle_weather/rain/blood_rain = 3, /datum/particle_weather/rain/blood_rain/storm = 2)
	temp_ranges = list(
		"dawn" = list(12, 20),
		"day" = list(22, 30),
		"dusk" = list(16, 25),
		"night" = list(10, 16),
	)

/datum/forecast/seasonal/autumn
	name = "Autumn Forecast"
	season = SEASON_AUTUMN
	dawn_prob = 30
	day_prob = 30
	dusk_prob = 35
	night_prob = 35
	dawn_weather = list(/datum/particle_weather/fog = 10, /datum/particle_weather/rain/rain_gentle = 8, /datum/particle_weather/fall_leaves = 8)
	day_weather = list(/datum/particle_weather/fall_leaves = 16, /datum/particle_weather/rain/rain_gentle = 6)
	dusk_weather = list(/datum/particle_weather/fall_leaves = 12, /datum/particle_weather/rain/rain_gentle = 10, /datum/particle_weather/rain/rain_storm = 6, /datum/particle_weather/fog = 6, /datum/particle_weather/hail = 2)
	night_weather = list(/datum/particle_weather/rain/rain_gentle = 12, /datum/particle_weather/fog = 10, /datum/particle_weather/rain/rain_storm = 6, /datum/particle_weather/snow_gentle = 2, /datum/particle_weather/rain/blood_rain = 3, /datum/particle_weather/rain/blood_rain/storm = 2)
	temp_ranges = list(
		"dawn" = list(3, 11),
		"day" = list(8, 16),
		"dusk" = list(5, 12),
		"night" = list(0, 6),
	)

/datum/forecast/seasonal/winter
	name = "Winter Forecast"
	season = SEASON_WINTER
	dawn_prob = 30
	day_prob = 25
	dusk_prob = 35
	night_prob = 40
	dawn_weather = list(/datum/particle_weather/snow_gentle = 20, /datum/particle_weather/fog = 6)
	day_weather = list(/datum/particle_weather/snow_gentle = 20)
	dusk_weather = list(/datum/particle_weather/snow_gentle = 18, /datum/particle_weather/snow_storm = 10)
	night_weather = list(/datum/particle_weather/snow_gentle = 18, /datum/particle_weather/snow_storm = 12)
	temp_ranges = list(
		"dawn" = list(-8, 0),
		"day" = list(-4, 3),
		"dusk" = list(-7, 0),
		"night" = list(-12, -5),
	)

/// Seasonal forecast type for a SEASON_* value; spring when the season is unknown.
/proc/get_seasonal_forecast_type(season)
	for(var/datum/forecast/seasonal/forecast_type as anything in subtypesof(/datum/forecast/seasonal))
		if(initial(forecast_type.season) == season)
			return forecast_type
	return /datum/forecast/seasonal/spring

/// Replaces a seasonal forecast that no longer matches the current season.
/datum/controller/subsystem/ParticleWeather/proc/update_seasonal_forecast()
	SSseason.check_season()
	if(!istype(selected_forecast, /datum/forecast/seasonal))
		return
	var/new_type = get_seasonal_forecast_type(get_current_season())
	if(selected_forecast.type == new_type)
		return
	var/datum/forecast/old_forecast = selected_forecast
	selected_forecast = new new_type()
	qdel(old_forecast)
	selected_forecast.set_ambient_temperature(GLOB.tod || SSnightshift.current_tod || settod())
	stop_disallowed_weather()

/// Stops a queued or running weather that the new season does not allow, such as rain once winter comes.
/datum/controller/subsystem/ParticleWeather/proc/stop_disallowed_weather()
	if(!runningWeather || weather_forecast_allowed(runningWeather.type))
		return
	if(runningWeather.running)
		runningWeather.wind_down()
	else
		stopWeather()
