GLOBAL_LIST_INIT(vanderlin_weather, list(PARTICLEWEATHER_RAIN))
SUBSYSTEM_DEF(ParticleWeather)
	name = "Particle Weather"
	flags = SS_BACKGROUND
	wait = 10
	runlevels = RUNLEVEL_GAME
	var/list/elligble_weather = list()
	var/datum/particle_weather/runningWeather
	var/datum/weather_effect/weather_special_effect
	// var/list/next_hit = list() //Used by barometers to know when the next storm is coming

	//RMH EDITED - particleEffect and weatherEffect removed; visuals live on each weather plane master

	//RMH EDITED - turfs_to_process removed; special effects pick turfs from weathered_turfs at random
	var/list/weathered_turfs = list()

	var/datum/forecast/selected_forecast

	/// Mobs left to process this fire; carried over when the subsystem pauses.
	var/list/currentrun_mobs = list()
	/// Objects from weather_act_upon_list left to process this fire; carried over when the subsystem pauses.
	var/list/currentrun_objs = list()

/datum/controller/subsystem/ParticleWeather/fire(resumed = FALSE)
	// process active weather
	if(runningWeather)
		if(runningWeather.running)
			if(!resumed)
				refresh_weather_render() //RMH EDITED
				runningWeather.tick()
				currentrun_mobs = GLOB.mob_living_list.Copy() //yikes. this should probably be a client scan not all mobs. it already checks for minds
				currentrun_objs = GLOB.weather_act_upon_list.Copy()
				effect_attempts_left = SNOW_PLACE_ATTEMPTS_PER_FIRE //RMH EDITED
				effect_piles_left = weather_special_effect ? weather_special_effect.piles_per_fire : 0 //RMH EDITED

			var/list/mobs_left = currentrun_mobs
			while(length(mobs_left))
				var/mob/living/act_on = mobs_left[length(mobs_left)]
				mobs_left.len--
				if(!QDELETED(act_on))
					runningWeather.try_weather_act(act_on)
				if(MC_TICK_CHECK)
					return

			var/list/objs_left = currentrun_objs
			while(length(objs_left))
				var/obj/act_on = objs_left[length(objs_left)]
				objs_left.len--
				if(!QDELETED(act_on))
					runningWeather.weather_obj_act(act_on)
				if(MC_TICK_CHECK)
					return

			//RMH EDITED START
			if(weather_special_effect)
				run_special_effect()
			//RMH EDITED END

//RMH EDITED - update_weather_viewers() and client_sees_weather() removed; every client keeps its masked weather visual

//This has been mangled - currently only supports 1 weather effect serverwide so I can finish this
/datum/controller/subsystem/ParticleWeather/Initialize(start_timeofday)
	for(var/datum/particle_weather/W as anything in subtypesof(/datum/particle_weather))
		var/probability = initial(W.probability)
		var/target_trait = initial(W.target_trait)

		// any weather with a probability set may occur at random
		if (probability && (target_trait in GLOB.vanderlin_weather)) //TODO VANDERLIN: Map trait this.
			LAZYINITLIST(elligble_weather)
			elligble_weather[W] = probability

	switch(SSmapping.config.map_name)
		if("Rosewood")
			selected_forecast = new /datum/forecast/rosewood()
		else
			var/seasonal_type = get_seasonal_forecast_type(get_current_season()) //RMH EDITED
			selected_forecast = new seasonal_type() //RMH EDITED
	selected_forecast.set_ambient_temperature(SSnightshift.current_tod ? SSnightshift.current_tod : settod())
	return ..()

/datum/controller/subsystem/ParticleWeather/proc/run_weather(datum/particle_weather/weather_datum_type, force = 0)
	if(runningWeather)
		if(force)
			end_current_weather()
		else
			return
	if (istext(weather_datum_type))
		for (var/V in subtypesof(/datum/particle_weather))
			var/datum/particle_weather/W = V
			if (initial(W.name) == weather_datum_type)
				weather_datum_type = V
				break
	if (!ispath(weather_datum_type, /datum/particle_weather))
		CRASH("run_weather called with invalid weather_datum_type: [weather_datum_type || "null"]")
	//RMH EDITED START - only a forced weather may break the season's rules
	if(!force && !weather_forecast_allowed(weather_datum_type))
		return
	//RMH EDITED END

	runningWeather = new weather_datum_type()

	if(force)
		runningWeather.start()
	else
		//RMH EDITED START
		var/start_delay = rand(WEATHER_FORECAST_DELAY_MIN, WEATHER_FORECAST_DELAY_MAX)
		runningWeather.next_hit_time = world.time + start_delay
		runningWeather.send_forecast_notice()
		if(start_delay > WEATHER_LATE_NOTICE_TIME)
			addtimer(CALLBACK(runningWeather, TYPE_PROC_REF(/datum/particle_weather, send_forecast_notice), TRUE), start_delay - WEATHER_LATE_NOTICE_TIME)
		addtimer(CALLBACK(runningWeather, TYPE_PROC_REF(/datum/particle_weather, start)), start_delay, TIMER_UNIQUE|TIMER_STOPPABLE)
		//RMH EDITED END

/datum/controller/subsystem/ParticleWeather/proc/end_current_weather()
	runningWeather?.end()

/datum/controller/subsystem/ParticleWeather/proc/get_current_weather()
	return runningWeather || "none"

/datum/controller/subsystem/ParticleWeather/proc/make_eligible(possible_weather)
	elligble_weather = possible_weather
// 	next_hit = null

//RMH EDITED - getweatherEffect() and SetparticleEffect() removed

/datum/controller/subsystem/ParticleWeather/proc/stopWeather()
	stop_weather_visuals() //RMH EDITED
	for(var/obj/act_on as anything in GLOB.weather_act_upon_list)
		act_on.weather = FALSE
	QDEL_NULL(runningWeather)
	QDEL_NULL(weather_special_effect)

/datum/controller/subsystem/ParticleWeather/proc/check_forecast(time_of_day)
	update_seasonal_forecast() //RMH EDITED
	if(GLOB.forecast)
		GLOB.forecast = null
		return
	var/datum/particle_weather/weather = selected_forecast.pick_weather(time_of_day)
	if(!weather)
		return
	//RMH EDITED START
	// run_weather() refuses while any weather is queued or running, so the forecast would not come true.
	if(runningWeather)
		return
	//RMH EDITED END
	GLOB.forecast = initial(weather.forecast_tag)
	run_weather(weather)

