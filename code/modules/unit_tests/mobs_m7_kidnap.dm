// Kidnapping on any map: the tentacle lair pocket, the beast den, humanoid lair tags and the cave mouths.
// Full map only: needs_pocket_space skips these in minimal-map runs.

/datum/unit_test/mobs_m7_kidnap
	abstract_type = /datum/unit_test/mobs_m7_kidnap
	needs_pocket_space = TRUE

/// Open world turfs with nothing dense on them near center.
/datum/unit_test/mobs_m7_kidnap/proc/open_spots_near(turf/center, radius = 6)
	var/list/spots = list()
	if(!center)
		return spots
	for(var/turf/open/spot in range(radius, center))
		if(spot.is_blocked_turf(TRUE) || get_pocket_dimension_at(spot))
			continue
		spots += spot
	return spots

/// A world turf on a level with no mapped tentacle lair: the unit test floor, else a late-join spawn.
/datum/unit_test/mobs_m7_kidnap/proc/plain_world_turf()
	var/list/candidates = list()
	if(run_loc_floor_bottom_left)
		candidates += run_loc_floor_bottom_left
	for(var/obj/effect/landmark/start/adventurerlate/late_spawn in GLOB.start_landmarks_list)
		candidates += get_turf(late_spawn)
	for(var/turf/candidate as anything in candidates)
		if(candidate && !get_tentacle_lair_entrance(candidate) && length(open_spots_near(candidate)) >= 10)
			return candidate
	return null

/// The loaded pocket instance a captive sits in, or null.
/datum/unit_test/mobs_m7_kidnap/proc/captive_pocket(mob/living/victim)
	var/datum/component/kidnap_captivity/captivity = victim.GetComponent(/datum/component/kidnap_captivity)
	return captivity?.resolve_instance()

/// Tentacles away from a mapped lair use the tentacle lair pocket, with its colony core; the mapped lair still wins on its level.
/datum/unit_test/mobs_m7_kidnap/tentacle_lair

/datum/unit_test/mobs_m7_kidnap/tentacle_lair/Run()
	var/turf/center = plain_world_turf()
	TEST_ASSERT_NOTNULL(center, "Setup: a world turf without a mapped tentacle lair on its level.")
	var/list/spots = open_spots_near(center)
	var/mob/living/simple_animal/hostile/retaliate/tentacle/captor = allocate(/mob/living/simple_animal/hostile/retaliate/tentacle, spots[1])
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, spots[2])
	defeat_captor_unit_prey(victim, captor)
	TEST_ASSERT(captor.kidnap_has_lair(), "A roaming tentacle has a lair.")
	TEST_ASSERT(captor.complete_kidnap_defeated_prey(victim), "A tentacle away from the mapped lair takes its prey to the tentacle lair pocket.")
	var/datum/pocket_dimension/defeat_captivity/lair = captive_pocket(victim)
	TEST_ASSERT_NOTNULL(lair, "The captive sits in a pocket.")
	TEST_ASSERT(istype(lair.template, /datum/map_template/pocket/defeat_captivity/tentacle), "The pocket is the tentacle lair, not [lair.template?.type].")
	TEST_ASSERT(istype(victim.buckled, /obj/structure/bondage/flesh_wall), "The captive is bound to a flesh wall, not [victim.buckled || "nothing"].")
	TEST_ASSERT_EQUAL(get_loaded_shared_kidnap_lair(/datum/defeat_captivity_profile/shared/tentacle/pocket, "tentacle_lair"), lair, "The cave mouth lookup finds the same lair.")

	var/obj/structure/tentacle_growth/colony_core/lair/core
	var/nests = 0
	for(var/turf/lair_turf as anything in lair.affected_turfs)
		core = core || (locate(/obj/structure/tentacle_growth/colony_core/lair) in lair_turf)
		for(var/obj/structure/tentacle_growth/nest/nest in lair_turf)
			nests++
	TEST_ASSERT_NOTNULL(core, "The tentacle lair holds a colony core.")
	TEST_ASSERT(core in GLOB.tentacle_colony_cores, "The lair core is active.")
	TEST_ASSERT(core.growth_timer_id, "The lair core schedules its growth.")
	TEST_ASSERT(core.get_available_nest_turf(), "The lair core has a nest for colony play.")
	TEST_ASSERT(nests >= 3, "The lair holds its mapped nests, found [nests].")
	core.try_spread()
	TEST_ASSERT(core.get_colony_size() > 1, "The lair core knows the lair floor.")

	// A second captive joins the same shared lair.
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human, spots[3])
	defeat_captor_unit_prey(second, captor)
	TEST_ASSERT(captor.complete_kidnap_defeated_prey(second), "The tentacle lair takes a second captive.")
	TEST_ASSERT_EQUAL(captive_pocket(second), lair, "Every tentacle shares one lair.")

	var/list/entrances = GLOB.kidnap_entrance_markers["tentacle_lair"]
	if(!length(entrances))
		return
	var/obj/effect/landmark/kidnap/entrance/tentacle/entrance = entrances[1]
	var/list/bog_spots = open_spots_near(get_turf(entrance), 4)
	TEST_ASSERT(length(bog_spots) >= 2, "Setup: room beside the mapped tentacle lair.")
	var/mob/living/simple_animal/hostile/retaliate/tentacle/bog_captor = allocate(/mob/living/simple_animal/hostile/retaliate/tentacle, bog_spots[1])
	var/mob/living/carbon/human/bog_victim = allocate(/mob/living/carbon/human, bog_spots[2])
	defeat_captor_unit_prey(bog_victim, bog_captor)
	TEST_ASSERT(bog_captor.complete_kidnap_defeated_prey(bog_victim), "A tentacle beside the mapped lair still kidnaps.")
	var/datum/component/kidnap_captivity/bog_captivity = bog_victim.GetComponent(/datum/component/kidnap_captivity)
	TEST_ASSERT(bog_captivity?.is_mapped_lair(), "A tentacle on the mapped lair's level keeps the mapped lair.")
	bog_captivity.end_captivity()

/// Beasts take captives to the shared den, human orcs to the greenskin lair; tamed beasts take nobody.
/datum/unit_test/mobs_m7_kidnap/den_and_humanoid_lairs

/datum/unit_test/mobs_m7_kidnap/den_and_humanoid_lairs/Run()
	var/turf/center = plain_world_turf()
	TEST_ASSERT_NOTNULL(center, "Setup: a world turf.")
	var/list/spots = open_spots_near(center)
	var/mob/living/simple_animal/hostile/retaliate/minotaur/minotaur = allocate(/mob/living/simple_animal/hostile/retaliate/minotaur, spots[1])
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, spots[2])
	TEST_ASSERT(locate(/datum/ai_planning_subtree/kidnap_defeated_prey) in minotaur.ai_controller.planning_subtrees, "Minotaurs have the kidnap step.")
	TEST_ASSERT_EQUAL(minotaur.get_kidnap_profile_type(), /datum/defeat_captivity_profile/shared/den, "Minotaurs use the beast den.")
	defeat_captor_unit_prey(victim, minotaur)
	TEST_ASSERT(minotaur.complete_kidnap_defeated_prey(victim), "A minotaur takes its prey to the den.")
	var/datum/pocket_dimension/defeat_captivity/den = captive_pocket(victim)
	TEST_ASSERT_NOTNULL(den, "The den captive sits in a pocket.")
	TEST_ASSERT(istype(den.template, /datum/map_template/pocket/defeat_captivity/den), "The pocket is the den, not [den.template?.type].")
	TEST_ASSERT(istype(victim.buckled, /obj/structure/bondage/chains/lair), "The den captive is chained, not held by [victim.buckled || "nothing"].")

	var/resident_bears = 0
	var/resident_rats = 0
	for(var/turf/den_turf as anything in den.affected_turfs)
		for(var/mob/living/simple_animal/hostile/retaliate/direbear/den_resident/bear in den_turf)
			resident_bears++
			TEST_ASSERT(!den.can_exit_mob(bear, null, FALSE), "A den resident may not leave.")
		for(var/mob/living/simple_animal/hostile/retaliate/bigrat/den_resident/rat in den_turf)
			resident_rats++
	TEST_ASSERT(resident_bears == 1 && resident_rats == 2, "The den holds its residents: [resident_bears] bears, [resident_rats] rats.")

	minotaur.tame = TRUE
	TEST_ASSERT(!minotaur.kidnap_has_lair(), "A tamed beast takes nobody.")
	minotaur.tame = FALSE

	// The captor follows its prey in, up to four at a time; the next stays outside.
	var/list/followers = list(minotaur)
	for(var/i in 1 to KIDNAP_DEN_MAX_FOLLOWERS)
		followers += allocate(/mob/living/simple_animal/hostile/retaliate/minotaur, spots[7])
	var/followed = 0
	for(var/mob/living/simple_animal/hostile/retaliate/minotaur/follower as anything in followers)
		if(follower.follow_captive_into_lair(victim))
			followed++
			TEST_ASSERT(den.contains_turf(get_turf(follower)), "A follower is inside the den.")
			TEST_ASSERT(follower.has_faction(KIDNAP_DEN_FACTION), "A follower joins the den faction.")
			TEST_ASSERT(!den.can_exit_mob(follower, null, FALSE), "A follower may not leave the den.")
	TEST_ASSERT_EQUAL(followed, KIDNAP_DEN_MAX_FOLLOWERS, "Only [KIDNAP_DEN_MAX_FOLLOWERS] captors follow their prey into the den.")
	var/mob/living/left_outside = followers[length(followers)]
	TEST_ASSERT(!den.contains_turf(get_turf(left_outside)), "The captor past the limit stays outside.")
	var/datum/component/kidnap_captivity/den_captivity = victim.GetComponent(/datum/component/kidnap_captivity)
	TEST_ASSERT(KIDNAP_DEN_FACTION in den_captivity.captor_faction, "A den captive is kept with the den faction.")

	var/mob/living/simple_animal/hostile/retaliate/wolf/dire/direwolf = allocate(/mob/living/simple_animal/hostile/retaliate/wolf/dire, spots[8])
	TEST_ASSERT(locate(/datum/ai_planning_subtree/kidnap_defeated_prey) in direwolf.ai_controller.planning_subtrees, "Direwolves have the kidnap step.")
	TEST_ASSERT_EQUAL(direwolf.get_kidnap_profile_type(), /datum/defeat_captivity_profile/shared/wolfden, "Direwolves use the wolf den.")
	var/mob/living/simple_animal/hostile/retaliate/boar/boar = allocate(/mob/living/simple_animal/hostile/retaliate/boar, spots[9])
	TEST_ASSERT(locate(/datum/ai_planning_subtree/kidnap_defeated_prey) in boar.ai_controller.planning_subtrees, "Boars have the kidnap step.")
	TEST_ASSERT_EQUAL(boar.get_kidnap_profile_type(), /datum/defeat_captivity_profile/shared/den, "Boars use the beast den.")

	var/mob/living/carbon/human/species/orc/warlord/warlord = allocate(/mob/living/carbon/human/species/orc/warlord, spots[3])
	TEST_ASSERT_EQUAL(warlord.get_kidnap_profile_type(), /datum/defeat_captivity_profile/shared/greenskin, "Human orcs use the greenskin lair.")
	var/mob/living/carbon/human/orc_victim = allocate(/mob/living/carbon/human, spots[4])
	defeat_captor_unit_prey(orc_victim, warlord)
	TEST_ASSERT(warlord.complete_kidnap_defeated_prey(orc_victim), "A human orc takes its prey to the greenskin lair.")
	var/datum/pocket_dimension/defeat_captivity/greenskin = captive_pocket(orc_victim)
	TEST_ASSERT(istype(greenskin?.template, /datum/map_template/pocket/defeat_captivity/greenskin), "The orc's captive is in the greenskin lair.")

	var/mob/living/carbon/human/species/elf/dark/drowraider/raider = allocate(/mob/living/carbon/human/species/elf/dark/drowraider, spots[5])
	TEST_ASSERT_EQUAL(raider.get_kidnap_profile_type(), /datum/defeat_captivity_profile/shared/bandit, "Drow raiders use the bandit lair.")
	var/mob/living/carbon/human/species/rousman/npc/rous = allocate(/mob/living/carbon/human/species/rousman/npc, spots[6])
	TEST_ASSERT_EQUAL(rous.get_kidnap_profile_type(), /datum/defeat_captivity_profile/shared/greenskin, "Rousmen use the greenskin lair.")

/datum/defeat_captivity_profile/shared/unit_test/mouth
	stable_key = "m7_mouth_test"

/// The cave mouth: quiet without a captive; with one it lets a rescuer in by the exit and back out to the mouth. Denizens stay.
/datum/unit_test/mobs_m7_kidnap/lair_mouth

/datum/unit_test/mobs_m7_kidnap/lair_mouth/Run()
	var/turf/center = plain_world_turf()
	TEST_ASSERT_NOTNULL(center, "Setup: a world turf.")
	var/list/spots = open_spots_near(center)
	var/obj/structure/kidnap_lair_mouth/mouth = allocate(/obj/structure/kidnap_lair_mouth, spots[1])
	mouth.lair_profile_type = /datum/defeat_captivity_profile/shared/unit_test/mouth
	mouth.lair_key = "m7_mouth_test"
	var/turf/mouth_turf = get_turf(mouth)
	var/turf/rescuer_start
	for(var/turf/spot as anything in spots)
		if(spot != mouth_turf && get_dist(spot, mouth_turf) == 1)
			rescuer_start = spot
			break
	TEST_ASSERT_NOTNULL(rescuer_start, "Setup: a turf beside the mouth.")
	var/mob/living/carbon/human/rescuer = allocate(/mob/living/carbon/human, rescuer_start)

	TEST_ASSERT(!mouth.try_enter(rescuer), "Nothing loaded: the mouth is quiet.")
	TEST_ASSERT_EQUAL(get_turf(rescuer), rescuer_start, "A quiet mouth moves nobody.")

	var/mob/living/carbon/human/captive = allocate(/mob/living/carbon/human, spots[length(spots)])
	captive.apply_status_effect(/datum/status_effect/defeat_knockout)
	TEST_ASSERT(captive.kidnap_to_pocket(/datum/defeat_captivity_profile/shared/unit_test/mouth, null, null, "m7_mouth_test"), "Setup: a captive enters the lair.")
	var/datum/pocket_dimension/defeat_captivity/lair = captive_pocket(captive)
	TEST_ASSERT_NOTNULL(lair, "Setup: the lair is loaded.")

	TEST_ASSERT(mouth.try_enter(rescuer), "With a captive inside, the mouth lets a rescuer down.")
	TEST_ASSERT(lair.contains_turf(get_turf(rescuer)), "The rescuer arrives in the lair.")
	var/obj/structure/pocket_dimension_exit/exit_hole = lair.exit_objects[1]
	TEST_ASSERT(get_dist(rescuer, exit_hole) <= 1, "The rescuer arrives beside the exit.")
	TEST_ASSERT_NOTNULL(rescuer.GetComponent(/datum/component/lair_rescuer), "The rescuer remembers the mouth.")

	var/mob/living/simple_animal/hostile/retaliate/chicken/denizen = allocate(/mob/living/simple_animal/hostile/retaliate/chicken, lair.get_drop_turf())
	TEST_ASSERT(!lair.can_exit_mob(denizen, exit_hole, FALSE), "A lair mob may not leave.")
	denizen.forceMove(get_turf(rescuer))
	rescuer.start_pulling(denizen)
	TEST_ASSERT(lair.can_exit_mob(rescuer, exit_hole, FALSE), "A rescuer may leave.")
	lair.exit_mob_with_company(rescuer, exit_hole)
	TEST_ASSERT_EQUAL(get_turf(rescuer), mouth_turf, "The exit takes the rescuer back to the mouth.")
	TEST_ASSERT_NULL(rescuer.GetComponent(/datum/component/lair_rescuer), "Leaving ends the rescuer mark.")
	TEST_ASSERT(lair.contains_turf(get_turf(denizen)), "A lair mob dragged along stays inside.")

	captive.remove_status_effect(/datum/status_effect/defeat_knockout)
	TEST_ASSERT(lair.exit_mob(captive), "The captive leaves through the exit.")
	TEST_ASSERT(!lair.contains_turf(get_turf(captive)), "The captive is out.")
	TEST_ASSERT(!mouth.try_enter(rescuer), "With no captive left, the mouth is quiet again.")
	qdel(denizen)
	SSpocket_dimensions.delete_instance(lair)
