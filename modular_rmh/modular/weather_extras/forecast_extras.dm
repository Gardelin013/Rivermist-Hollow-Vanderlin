/datum/particle_weather
	/// Lines told to characters outdoors when this weather is forecast; one is picked.
	var/list/forecast_notices = list("The air shifts; the weather is about to change.")
	/// Lines told to characters outdoors shortly before this weather starts.
	var/list/forecast_late_notices = list("The weather is about to turn.")
	/// What a barometer calls this weather; null uses the name.
	var/barometer_reading

/// Tells characters out under the sky that this weather is coming. Does nothing once it runs or after it is replaced.
/datum/particle_weather/proc/send_forecast_notice(late = FALSE)
	if(running || SSParticleWeather.runningWeather != src)
		return
	var/list/lines = late ? forecast_late_notices : forecast_notices
	if(!length(lines))
		return
	var/message = span_notice(pick(lines))
	for(var/mob/living/L as anything in get_weather_exposed_clients())
		to_chat(L, message)

/datum/particle_weather/proc/get_barometer_reading()
	return barometer_reading || LOWER_TEXT(name)

/// Whether weather_type may be forecast now. No rain falls in winter; blood rain falls only under Gruumsh or Lolth.
/proc/weather_forecast_allowed(weather_type)
	if(ispath(weather_type, /datum/particle_weather/rain) && get_current_season() == SEASON_WINTER)
		return FALSE
	if(ispath(weather_type, /datum/particle_weather/rain/blood_rain))
		var/datum/storyteller/teller = SSgamemode.current_storyteller
		return istype(teller, /datum/storyteller/graggar) || istype(teller, /datum/storyteller/zizo)
	return TRUE

/datum/forecast/seasonal/pick_weather(time_of_day)
	var/chance
	var/list/weights
	switch(time_of_day)
		if("dawn")
			chance = dawn_prob
			weights = dawn_weather
		if("day")
			chance = day_prob
			weights = day_weather
		if("dusk")
			chance = dusk_prob
			weights = dusk_weather
		if("night")
			chance = night_prob
			weights = night_weather
	if(!length(weights) || !prob(chance))
		return
	var/list/allowed = list()
	for(var/weather_type in weights)
		if(weather_forecast_allowed(weather_type))
			allowed[weather_type] = weights[weather_type]
	if(!length(allowed))
		return
	return pickweight(allowed)

// ---- Notice lines ----

/datum/particle_weather/rain/rain_gentle
	forecast_notices = list("The air grows heavy; rain is on the way.", "Grey clouds gather overhead. It will rain soon.")
	forecast_late_notices = list("The first drops of rain patter down.", "The clouds hang low and dark. Rain is moments away.")
	barometer_reading = "rain"

/datum/particle_weather/rain/rain_storm
	forecast_notices = list("Dark clouds pile up on the horizon; a storm is coming.", "The wind picks up and the sky darkens. A storm is brewing.")
	forecast_late_notices = list("Thunder rumbles close by. The storm is almost here.")
	barometer_reading = "a storm"

/datum/particle_weather/snow_gentle
	forecast_notices = list("The air turns sharp and still; snow is coming.")
	forecast_late_notices = list("A few flakes drift down. Snow is about to fall.")
	barometer_reading = "snow"

/datum/particle_weather/snow_storm
	forecast_notices = list("A bitter wind rises; a snowstorm is coming.")
	forecast_late_notices = list("The wind howls and the sky turns white. The snowstorm is almost here.")
	barometer_reading = "a snowstorm"

/datum/particle_weather/fog
	forecast_notices = list("The air grows damp and grey; fog is creeping in.")
	forecast_late_notices = list("Mist curls along the ground. Fog will soon close in.")
	barometer_reading = "fog"

/datum/particle_weather/fall_leaves
	forecast_notices = list("The wind picks up and the trees begin to rustle.")
	forecast_late_notices = list("Dry leaves start to skitter along the ground.")
	barometer_reading = "a strong wind"

/datum/particle_weather/petals
	forecast_notices = list("A warm breeze stirs the blossoms.")
	forecast_late_notices = list("Loose petals begin to drift on the wind.")
	barometer_reading = "a gentle breeze"

/datum/particle_weather/hail
	forecast_notices = list("The clouds take on a sickly green-grey; hail may fall soon.")
	forecast_late_notices = list("Pellets of ice bounce off the ground. Cover your head!")
	barometer_reading = "hail"

/datum/particle_weather/rain/blood_rain
	forecast_notices = list("The clouds take on a rusty red hue.")
	forecast_late_notices = list("The air smells of iron. Red rain is about to fall.")
	barometer_reading = "a strange red rain"

/datum/particle_weather/rain/blood_rain/storm
	forecast_notices = list("Blood-red clouds boil overhead; a storm is gathering.")
	forecast_late_notices = list("Thunder rolls in the red clouds. The storm is almost here.")
	barometer_reading = "a strange red storm"

/datum/particle_weather/fireflies
	forecast_notices = list("The air grows warm and still.")
	forecast_late_notices = list("Faint lights begin to blink in the grass.")
	barometer_reading = "a still, warm night"

/datum/particle_weather/heatwave
	forecast_notices = list("The air grows thick and hot; a scorching spell is coming.")
	forecast_late_notices = list("The sun beats down without mercy. The heat is rising fast.")
	barometer_reading = "fierce heat"

/datum/particle_weather/dry_thunderstorm
	forecast_notices = list("Distant thunder rolls, yet the air stays dry.")
	forecast_late_notices = list("Thunder cracks overhead. Lightning is close, and no rain comes.")
	barometer_reading = "dry thunder"

/datum/particle_weather/rain/hurricane
	forecast_notices = list("The wind rises to a howl and the clouds begin to turn.")
	forecast_late_notices = list("The sky twists into a vast black funnel. Seek shelter!")
	barometer_reading = "a great storm"

/datum/particle_weather/dust/sand_light
	forecast_notices = list("A dry wind rises, carrying dust.")
	forecast_late_notices = list("Sand begins to hiss across the ground.")
	barometer_reading = "blowing sand"

/datum/particle_weather/dust/sandstorm
	forecast_notices = list("A brown wall of sand rises on the horizon.")
	forecast_late_notices = list("The sandstorm is almost here. Cover your face!")
	barometer_reading = "a sandstorm"

/datum/particle_weather/dust/dust_storm
	forecast_notices = list("The horizon turns a dull ochre; a dust storm is coming.")
	forecast_late_notices = list("Grit fills the air. The dust storm is almost here.")
	barometer_reading = "a dust storm"

/datum/particle_weather/ashstorm
	forecast_notices = list("The sky darkens and the air smells of cinders.")
	forecast_late_notices = list("Hot ash begins to drift down. Get under a roof!")
	barometer_reading = "falling ash"
