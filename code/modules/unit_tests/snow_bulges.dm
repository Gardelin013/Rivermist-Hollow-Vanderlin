/// Snow buries plants on snow and big items that snow falls on, and lets them go with the snow; snow washes messes; no rain in winter.
/datum/unit_test/snow_bulges
	var/old_season_mode
	var/turf/changed_turf
	var/old_turf_type

/datum/unit_test/snow_bulges/New()
	. = ..()
	old_season_mode = CONFIG_GET(string/season_mode)

/datum/unit_test/snow_bulges/Destroy()
	CONFIG_SET(string/season_mode, old_season_mode)
	if(changed_turf && changed_turf.type != old_turf_type)
		changed_turf.ChangeTurf(old_turf_type)
	changed_turf = null
	return ..()

/datum/unit_test/snow_bulges/Run()
	var/turf/plant_turf = run_loc_floor_bottom_left
	var/turf/item_turf = get_step(plant_turf, EAST)
	TEST_ASSERT(istype(item_turf), "No turf east of the test floor")
	for(var/turf/test_turf as anything in list(plant_turf, item_turf))
		if(test_turf.snow)
			qdel(test_turf.snow)
	TEST_ASSERT(!plant_turf.has_snow_cover(), "The test floor counts as snowy")

	var/obj/structure/flora/grass/herb/herb = allocate(/obj/structure/flora/grass/herb/atropa, plant_turf)
	TEST_ASSERT(!herb.snow_bulged, "A herb on bare floor is buried")
	var/obj/structure/snow/plant_pile = allocate(/obj/structure/snow, plant_turf, 1)
	TEST_ASSERT(herb.snow_bulged, "Snow settling on a herb did not bury it")
	qdel(plant_pile)
	TEST_ASSERT(!herb.snow_bulged, "A herb stayed buried after its snow melted")

	changed_turf = plant_turf
	old_turf_type = plant_turf.type
	plant_turf.ChangeTurf(/turf/open/floor/dirt/snowy)
	TEST_ASSERT(herb.snow_bulged, "A herb on ground that turned snowy is not buried")
	plant_turf.ChangeTurf(old_turf_type)
	TEST_ASSERT(!herb.snow_bulged, "A herb stayed buried after the ground turned green")

	var/obj/item/big = allocate(/obj/item/grown/log/tree/stick, item_turf)
	big.w_class = WEIGHT_CLASS_BULKY
	var/obj/item/small = allocate(/obj/item/grown/log/tree/stick, item_turf)
	small.w_class = WEIGHT_CLASS_SMALL
	var/obj/structure/snow/item_pile = allocate(/obj/structure/snow, item_turf, 1)
	TEST_ASSERT(big.snow_bulged, "Snow settling on a big item did not bury it")
	TEST_ASSERT(!small.snow_bulged, "Snow buried a small item")

	var/obj/item/dropped = allocate(/obj/item/grown/log/tree/stick, plant_turf)
	dropped.w_class = WEIGHT_CLASS_BULKY
	dropped.forceMove(item_turf)
	TEST_ASSERT(!dropped.snow_bulged, "A big item dropped on snow was buried at once")
	item_pile.changing_layer(item_pile.bleed_layer + 1)
	TEST_ASSERT(dropped.snow_bulged, "A new layer of snow did not bury a big item lying on the pile")

	big.forceMove(plant_turf)
	TEST_ASSERT(!big.snow_bulged, "A big item stayed buried after it was moved")
	qdel(item_pile)
	TEST_ASSERT(!dropped.snow_bulged, "A big item stayed buried after its snow melted")

	var/obj/effect/decal/cleanable/dirt/mess = allocate(/obj/effect/decal/cleanable/dirt, item_turf)
	mess.weather_act_on(PARTICLEWEATHER_SNOW, 10)
	TEST_ASSERT(mess.wash_precent > 0, "Falling snow did not wash a mess")

	CONFIG_SET(string/season_mode, "winter")
	TEST_ASSERT(!weather_forecast_allowed(/datum/particle_weather/rain/rain_gentle), "Rain may be forecast in winter")
	TEST_ASSERT(!weather_forecast_allowed(/datum/particle_weather/rain/rain_storm), "A rainstorm may be forecast in winter")
	TEST_ASSERT(weather_forecast_allowed(/datum/particle_weather/snow_gentle), "Snow may not be forecast in winter")
	if(!SSParticleWeather.runningWeather)
		SSParticleWeather.run_weather(/datum/particle_weather/rain/rain_gentle)
		TEST_ASSERT_NULL(SSParticleWeather.runningWeather, "Rain was queued in winter")
	CONFIG_SET(string/season_mode, "summer")
	TEST_ASSERT(weather_forecast_allowed(/datum/particle_weather/rain/rain_gentle), "Rain may not be forecast in summer")
