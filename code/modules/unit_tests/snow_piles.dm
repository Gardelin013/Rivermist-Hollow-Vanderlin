/// Snow piles are counted, respect the cap, form contiguous drifts, stop slowing once walked on, and lose their tracks to falling snow or a new layer.
/datum/unit_test/snow_piles
	var/old_max_snow_piles
	/// Test floor turfs whose outdoor state was replaced, each with its old state.
	var/list/old_outdoor_states = list()

/datum/unit_test/snow_piles/New()
	. = ..()
	old_max_snow_piles = SSParticleWeather.max_snow_piles

/datum/unit_test/snow_piles/Destroy()
	SSParticleWeather.max_snow_piles = old_max_snow_piles
	for(var/turf/exposed_turf as anything in old_outdoor_states)
		exposed_turf.outdoor_effect = old_outdoor_states[exposed_turf]
	return ..()

/datum/unit_test/snow_piles/Run()
	var/turf/first_turf = run_loc_floor_bottom_left
	var/turf/second_turf = get_step(first_turf, EAST)
	TEST_ASSERT(istype(second_turf), "No turf east of the test floor")
	var/list/room_turfs = block(run_loc_floor_bottom_left, run_loc_floor_top_right)
	for(var/turf/room_turf as anything in room_turfs)
		if(room_turf.snow)
			qdel(room_turf.snow)
	// Snow settles only under open sky.
	var/datum/outdoor_state/open_sky = SSoutdoor_effects.get_outdoor_state(SKY_VISIBLE, FALSE)
	for(var/turf/room_turf as anything in room_turfs)
		old_outdoor_states[room_turf] = room_turf.outdoor_effect
		room_turf.outdoor_effect = open_sky

	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human, second_turf)
	var/base_slowdown = first_turf.get_slowdown(walker)
	var/datum/weather_effect/snow/effect = allocate(/datum/weather_effect/snow)
	var/count_before = SSParticleWeather.snow_pile_count

	var/obj/structure/snow/pile = allocate(/obj/structure/snow, first_turf, 1)
	TEST_ASSERT_EQUAL(first_turf.snow, pile, "A new pile did not register on its turf")
	TEST_ASSERT_EQUAL(SSParticleWeather.snow_pile_count, count_before + 1, "A new pile was not counted")

	SSParticleWeather.max_snow_piles = SSParticleWeather.snow_pile_count
	effect.effect_affect(second_turf)
	TEST_ASSERT_NULL(second_turf.snow, "A pile was placed with the cap reached")
	SSParticleWeather.max_snow_piles = old_max_snow_piles

	TEST_ASSERT(pile.object_slowdown > 0, "A fresh pile does not slow movement")
	TEST_ASSERT(first_turf.get_slowdown(walker) > base_slowdown, "A fresh pile does not slow movement on its turf")
	pile.Crossed(walker)
	TEST_ASSERT(pile.object_slowdown > 0, "One crossing packed the pile")
	pile.Crossed(walker)
	TEST_ASSERT_EQUAL(pile.object_slowdown, 0, "Two crossings did not pack the pile")
	TEST_ASSERT_EQUAL(first_turf.get_slowdown(walker), base_slowdown, "A packed pile still slows movement on its turf")

	// Falling snow fills the walk marks of open-air piles only.
	pile.Uncrossed(walker)
	TEST_ASSERT(pile.has_tracks, "Walking over a pile left no tracks")
	effect.track_fill_chance = 100
	first_turf.outdoor_effect = SSoutdoor_effects.get_outdoor_state(SKY_BLOCKED, TRUE)
	pile.try_refill_tracks(effect)
	TEST_ASSERT(pile.has_tracks, "Falling snow filled the tracks of a pile under a roof")
	first_turf.outdoor_effect = open_sky
	pile.try_refill_tracks(effect)
	TEST_ASSERT(!pile.has_tracks, "Falling snow did not fill the tracks of an open-air pile")
	TEST_ASSERT_EQUAL(pile.crossings, 0, "Fresh snow over the tracks did not reset the crossings")
	TEST_ASSERT(pile.object_slowdown > 0, "Fresh snow over the tracks did not restore the slowdown")
	for(var/direction in pile.diged)
		TEST_ASSERT(!pile.diged[direction], "A walk mark facing [direction] stayed under fresh snow")
	pile.Crossed(walker)
	pile.Crossed(walker)
	TEST_ASSERT_EQUAL(pile.object_slowdown, 0, "Test setup: two crossings did not pack the pile again")

	pile.changing_layer(pile.bleed_layer + 1)
	TEST_ASSERT_EQUAL(pile.crossings, 0, "Gaining a layer did not reset the crossings")
	TEST_ASSERT(pile.object_slowdown > 0, "Gaining a layer did not restore the slowdown")

	qdel(pile)
	TEST_ASSERT_EQUAL(SSParticleWeather.snow_pile_count, count_before, "Deleting a pile did not lower the count")

	var/datum/outdoor_state/roofed = SSoutdoor_effects.get_outdoor_state(SKY_BLOCKED, TRUE)
	second_turf.outdoor_effect = roofed
	effect.effect_affect(second_turf)
	TEST_ASSERT_NULL(second_turf.snow, "A pile was placed under a roof")
	second_turf.outdoor_effect = open_sky

	var/turf/center_turf = locate(first_turf.x + 2, first_turf.y + 2, first_turf.z)
	TEST_ASSERT(center_turf in room_turfs, "The test floor is too small for a drift")

	var/list/drift = effect.start_drift(center_turf)
	allocated += drift
	TEST_ASSERT(length(drift) > 1, "A drift on open floor made [length(drift)] pile")
	TEST_ASSERT_EQUAL(center_turf.snow?.bleed_layer, 2, "A storm drift does not start with a layer 2 pile")
	for(var/obj/structure/snow/drift_pile as anything in drift)
		var/touches = FALSE
		for(var/obj/structure/snow/other_pile as anything in drift)
			if(other_pile != drift_pile && get_dist(drift_pile, other_pile) == 1)
				touches = TRUE
				break
		TEST_ASSERT(touches, "A drift pile at [drift_pile.x],[drift_pile.y] touches no other pile of its drift")
	for(var/obj/structure/snow/drift_pile as anything in drift)
		qdel(drift_pile)

	SSParticleWeather.max_snow_piles = SSParticleWeather.snow_pile_count + 2
	drift = effect.start_drift(center_turf)
	allocated += drift
	TEST_ASSERT(length(drift) <= 2, "A drift made [length(drift)] piles with room for 2 under the cap")
	TEST_ASSERT(SSParticleWeather.snow_pile_count <= SSParticleWeather.max_snow_piles, "A drift exceeded the pile cap")
	SSParticleWeather.max_snow_piles = old_max_snow_piles
	for(var/obj/structure/snow/drift_pile as anything in drift)
		qdel(drift_pile)

/// A turf that changes type keeps its snow pile, its smell and the warmth of a nearby heat source; a stale pile does not unlink a live one; a wall takes no pile.
/datum/unit_test/tile_state_survives_turf_change
	var/turf/test_turf
	var/old_turf_type

/datum/unit_test/tile_state_survives_turf_change/Destroy()
	if(test_turf)
		test_turf.remove_turf_temperature("tile_state_test")
		if(test_turf.snow)
			qdel(test_turf.snow)
		test_turf.ChangeTurf(old_turf_type, flags = CHANGETURF_INHERIT_AIR)
	return ..()

/datum/unit_test/tile_state_survives_turf_change/Run()
	test_turf = run_loc_floor_bottom_left
	old_turf_type = test_turf.type
	if(test_turf.snow)
		qdel(test_turf.snow)
	var/turf/open/floor/ground = test_turf.ChangeTurf(/turf/open/floor/dirt, flags = CHANGETURF_INHERIT_AIR)
	var/obj/structure/snow/pile = allocate(/obj/structure/snow, ground, 1)
	var/datum/pollution/smell = allocate(/datum/pollution, ground)
	ground.add_turf_temperature("tile_state_test", 20, 1)
	TEST_ASSERT_EQUAL(ground.snow, pile, "Test setup: the pile did not register on its turf")
	TEST_ASSERT_EQUAL(ground.temperature_modification, 20, "Test setup: the heat source did not warm the turf")

	ground = ground.ChangeTurf(/turf/open/floor/grass, flags = CHANGETURF_INHERIT_AIR)
	TEST_ASSERT_EQUAL(ground.snow, pile, "A turf lost its snow pile when it changed type")
	TEST_ASSERT_EQUAL(ground.pollution, smell, "A turf lost its smell when it changed type")
	TEST_ASSERT_EQUAL(ground.temperature_modification, 20, "A turf lost the warmth of its heat source when it changed type")
	ground.remove_turf_temperature("tile_state_test")
	TEST_ASSERT_EQUAL(ground.temperature_modification, 0, "A heat source could not take its warmth back after the turf changed type")

	// A pile that lost the turf to another must leave the other's link alone when it goes.
	var/obj/structure/snow/newer_pile = allocate(/obj/structure/snow, ground, 1)
	ground.snow = newer_pile
	qdel(pile)
	TEST_ASSERT_EQUAL(ground.snow, newer_pile, "A stale pile unlinked the live pile of its turf")

	// A wall leaves a pile nothing to lie on.
	var/turf/wall = ground.ChangeTurf(/turf/closed/wall)
	TEST_ASSERT(QDELETED(newer_pile), "A snow pile stayed inside a wall built over it")
	TEST_ASSERT_NULL(wall.snow, "A wall kept the link to a snow pile")
