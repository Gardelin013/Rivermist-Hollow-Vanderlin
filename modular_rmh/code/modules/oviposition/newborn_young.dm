// Young newborns: for their whole growth they follow their mother, flee when hit and suckle, and never hunt or breed.

#define BB_NEWBORN_MOTHER "BB_newborn_mother"
#define BB_NEWBORN_FLEE_FROM "BB_newborn_flee_from"
#define BB_NEWBORN_FLEE_HIDING "BB_newborn_flee_hiding"
#define BB_NEWBORN_FLEE_UNTIL "BB_newborn_flee_until"
#define BB_NEWBORN_FEEDER "BB_newborn_feeder"
#define BB_NEWBORN_NEXT_FEEDER_SEARCH "BB_newborn_next_feeder_search"
#define BB_NEWBORN_FEED_STARTED "BB_newborn_feed_started"
#define BB_NEWBORN_FEED_LATCHED "BB_newborn_feed_latched"
/// How long a hit young keeps running from the one who hit it.
#define NEWBORN_FLEE_TIME (10 SECONDS)
/// How far a young looks for someone to suckle, in tiles, within view.
#define NEWBORN_FEEDER_RANGE 7
#define NEWBORN_FEEDER_SEARCH_INTERVAL (5 SECONDS)
/// How long a young rests after a feed before it looks for milk again.
#define NEWBORN_FEED_REST (2 MINUTES)
/// The longest one feed lasts, the crawl over included.
#define NEWBORN_FEED_TIMEOUT (90 SECONDS)
/// A young keeps this close to its mother.
#define NEWBORN_FOLLOW_DISTANCE 2
/// Past this distance a young no longer finds its mother.
#define NEWBORN_MOTHER_RANGE 20

/// TRUE while this mob is a young newborn, still growing.
/mob/living/proc/is_newborn_young()
	return !isnull(GetComponent(/datum/component/newborn_growth))

/// Starts the young stage: young planning first, an empty ovipositor, the mother to follow.
/proc/newborn_start_young_stage(mob/living/young, mob/living/mother)
	newborn_empty_ovipositor(young)
	var/datum/ai_controller/brain = young.ai_controller
	if(!brain)
		return
	brain.add_subtree_at(/datum/ai_planning_subtree/newborn_young, 1)
	if(mother && mother != young)
		brain.set_blackboard_key(BB_NEWBORN_MOTHER, mother)

/// Ends the young stage: the mob plans as its kind does again.
/proc/newborn_end_young_stage(mob/living/young)
	var/datum/ai_controller/brain = young?.ai_controller
	if(!brain)
		return
	brain.remove_subtree(/datum/ai_planning_subtree/newborn_young)
	brain.clear_blackboard_key(BB_NEWBORN_MOTHER)
	brain.clear_blackboard_key(BB_NEWBORN_FLEE_FROM)
	brain.clear_blackboard_key(BB_NEWBORN_FLEE_UNTIL)
	brain.clear_blackboard_key(BB_NEWBORN_FEEDER)
	brain.clear_blackboard_key(BB_NEWBORN_NEXT_FEEDER_SEARCH)

/// Empties a young mob's ovipositor; it grows no eggs while young.
/proc/newborn_empty_ovipositor(mob/living/young)
	var/obj/item/organ/genitals/penis/ovipositor/ovipositor = young?.getorganslot(ORGAN_SLOT_PENIS)
	if(!istype(ovipositor))
		return
	var/datum/component/ovipositor/eggs = ovipositor.GetComponent(/datum/component/ovipositor)
	if(!eggs)
		return
	eggs.eggs_stored = 0
	eggs.egg_stage = 0

/// A hit young runs from whoever hit it for a while.
/proc/newborn_note_attacker(mob/living/young, atom/attacker)
	var/datum/ai_controller/brain = young?.ai_controller
	if(!brain || !ismob(attacker) || attacker == young)
		return
	brain.set_blackboard_key(BB_NEWBORN_FLEE_FROM, attacker)
	brain.set_blackboard_key(BB_NEWBORN_FLEE_UNTIL, world.time + NEWBORN_FLEE_TIME)

/// TRUE when young may suckle target: milk, the target's mob prefs for this family, and room at the breasts.
/proc/newborn_can_suckle(mob/living/young, mob/living/target)
	if(!ishuman(target) || target == young || QDELETED(target) || target.stat == DEAD)
		return FALSE
	if(!isturf(target.loc) || target.z != young.z)
		return FALSE
	if(!get_lactating_breasts(target))
		return FALSE
	if(HAS_TRAIT(target, TRAIT_DEFEAT_REFUSE_ADVANCES) || world.time < target.kidnap_protected_until)
		return FALSE
	if(target.GetComponent(/datum/component/npc_in_distress))
		return FALSE
	var/datum/targetting_datum/targetting_datum = young.ai_controller?.blackboard[BB_TARGETTING_DATUM]
	if(!targetting_datum || !targetting_datum.is_selected_horny_target(young, target))
		return FALSE
	// Someone already used by another mob is left alone.
	var/mob/living/other_partner = targetting_datum.get_active_other_sex_participant(target, young)
	if(other_partner && !other_partner.client)
		return FALSE
	var/datum/sex_action/suck = SEX_ACTION(/datum/sex_action/npc/npc_breast/suck)
	return suck.can_perform(young, target)

/// Who this young should suckle now, the mother first, or null.
/proc/newborn_pick_feeder(datum/ai_controller/controller)
	var/mob/living/young = controller.pawn
	var/mob/living/feeder = controller.blackboard[BB_NEWBORN_FEEDER]
	if(feeder)
		// A feed under way ends in the suckle behaviour itself.
		if(controller.blackboard[BB_NEWBORN_FEED_LATCHED] && !QDELETED(feeder))
			return feeder
		if(get_dist(young, feeder) <= NEWBORN_FEEDER_RANGE && newborn_can_suckle(young, feeder))
			return feeder
		controller.clear_blackboard_key(BB_NEWBORN_FEEDER)
	if(world.time < controller.blackboard[BB_NEWBORN_NEXT_FEEDER_SEARCH])
		return null
	controller.set_blackboard_key(BB_NEWBORN_NEXT_FEEDER_SEARCH, world.time + NEWBORN_FEEDER_SEARCH_INTERVAL)
	var/list/in_view = hearers(NEWBORN_FEEDER_RANGE, young)
	var/mob/living/mother = controller.blackboard[BB_NEWBORN_MOTHER]
	if((mother in in_view) && newborn_can_suckle(young, mother))
		feeder = mother
	else
		var/nearest_distance = INFINITY
		for(var/mob/living/carbon/human/candidate in in_view)
			if(!newborn_can_suckle(young, candidate))
				continue
			var/distance = get_dist(young, candidate)
			if(distance < nearest_distance)
				feeder = candidate
				nearest_distance = distance
	if(feeder)
		controller.set_blackboard_key(BB_NEWBORN_FEEDER, feeder)
	return feeder

/// TRUE while the young should run from the one who hit it.
/proc/newborn_should_flee(datum/ai_controller/controller)
	var/mob/living/attacker = controller.blackboard[BB_NEWBORN_FLEE_FROM]
	if(!attacker)
		return FALSE
	if(QDELETED(attacker) || attacker.stat == DEAD || world.time >= controller.blackboard[BB_NEWBORN_FLEE_UNTIL] || !can_see(controller.pawn, attacker, NEWBORN_FEEDER_RANGE))
		controller.clear_blackboard_key(BB_NEWBORN_FLEE_FROM)
		controller.clear_blackboard_key(BB_NEWBORN_FLEE_UNTIL)
		return FALSE
	return TRUE

/// TRUE when the young has drifted from its living mother but can still find her.
/proc/newborn_should_follow(mob/living/young, mob/living/mother, already_walking = FALSE)
	if(QDELETED(mother) || mother.stat == DEAD || !isturf(mother.loc) || mother.z != young.z)
		return FALSE
	var/distance = get_dist(young, mother)
	// A walk already under way goes on until the young stands beside her.
	var/stop_distance = already_walking ? 1 : NEWBORN_FOLLOW_DISTANCE
	return distance > stop_distance && distance <= NEWBORN_MOTHER_RANGE

/// TRUE when the living mother stands within the follow distance.
/proc/newborn_mother_nearby(mob/living/young, mob/living/mother)
	if(QDELETED(mother) || mother.stat == DEAD || !isturf(mother.loc) || mother.z != young.z)
		return FALSE
	return get_dist(young, mother) <= NEWBORN_FOLLOW_DISTANCE

/// Runs first while the mob is young, and ends planning: flee, suckle, follow the mother, else idle.
/datum/ai_planning_subtree/newborn_young

/datum/ai_planning_subtree/newborn_young/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/young = controller.pawn
	if(!young?.is_newborn_young())
		return
	// No fights and no partners while young.
	controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_HORNY_TARGET)
	if(newborn_should_flee(controller))
		controller.queue_behavior(/datum/ai_behavior/run_away_from_target/newborn, BB_NEWBORN_FLEE_FROM, BB_NEWBORN_FLEE_HIDING)
		return SUBTREE_RETURN_FINISH_PLANNING
	if(newborn_pick_feeder(controller))
		controller.queue_behavior(/datum/ai_behavior/newborn_suckle, BB_NEWBORN_FEEDER)
		return SUBTREE_RETURN_FINISH_PLANNING
	var/mob/living/mother = controller.blackboard[BB_NEWBORN_MOTHER]
	var/walking = LAZYACCESS(controller.current_behaviors, GET_AI_BEHAVIOR(/datum/ai_behavior/travel_towards/newborn_follow))
	if(newborn_should_follow(young, mother, walking))
		controller.queue_behavior(/datum/ai_behavior/travel_towards/newborn_follow, BB_NEWBORN_MOTHER)
	else if(newborn_mother_nearby(young, mother))
		controller.queue_behavior(/datum/ai_behavior/newborn_linger, BB_NEWBORN_MOTHER)
	return SUBTREE_RETURN_FINISH_PLANNING

/// Runs from the one who hit it until out of sight or the scare passes.
/datum/ai_behavior/run_away_from_target/newborn
	run_distance = 7
	clear_failed_targets = FALSE

/datum/ai_behavior/run_away_from_target/newborn/perform(seconds_per_tick, datum/ai_controller/controller, target_key, hiding_location_key)
	controller.behavior_cooldowns[src] = world.time + get_cooldown(controller)
	var/atom/attacker = controller.blackboard[target_key]
	if(!newborn_should_flee(controller) || !attacker)
		finish_action(controller, TRUE, target_key, hiding_location_key)
		return
	if(!in_range(controller.pawn, controller.current_movement_target))
		return
	plot_path_away_from(controller, attacker)

/// Walks up beside the mother; it sets off again only past the follow distance.
/datum/ai_behavior/travel_towards/newborn_follow
	required_distance = 1

/// Stays by the mother, now and then stepping to another tile near her, instead of wandering off.
/datum/ai_behavior/newborn_linger
	action_cooldown = 2 SECONDS
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/datum/ai_behavior/newborn_linger/perform(seconds_per_tick, datum/ai_controller/controller, mother_key)
	. = ..()
	var/mob/living/young = controller.pawn
	var/mob/living/mother = controller.blackboard[mother_key]
	if(!newborn_mother_nearby(young, mother))
		finish_action(controller, FALSE, mother_key)
		return
	// Beside her it only shifts now and then; a step away it always moves back beside her.
	if(get_dist(young, mother) <= 1 && !prob(30))
		return
	for(var/direction in shuffle(GLOB.alldirs))
		var/turf/next = get_step(young, direction)
		if(!next || get_dist(next, mother) != 1)
			continue
		if(young.Move(next, direction))
			return

/// Crawls to someone with milk and suckles until the breasts run dry, they leave, or time runs out.
/datum/ai_behavior/newborn_suckle
	action_cooldown = 2 SECONDS
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_MOVE_AND_PERFORM | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/datum/ai_behavior/newborn_suckle/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/mob/living/feeder = controller.blackboard[target_key]
	if(QDELETED(feeder))
		return FALSE
	set_movement_target(controller, feeder)
	controller.set_blackboard_key(BB_NEWBORN_FEED_STARTED, world.time)
	controller.clear_blackboard_key(BB_NEWBORN_FEED_LATCHED)

/datum/ai_behavior/newborn_suckle/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	. = ..()
	var/mob/living/young = controller.pawn
	var/mob/living/feeder = controller.blackboard[target_key]
	var/datum/sex_scene_controller/scene_controller = young.sex_scene?.get_controller(young)
	var/suckling = scene_controller && length(scene_controller.get_active_actions())
	var/latched = controller.blackboard[BB_NEWBORN_FEED_LATCHED]
	var/timed_out = world.time > controller.blackboard[BB_NEWBORN_FEED_STARTED] + NEWBORN_FEED_TIMEOUT
	if(QDELETED(feeder))
		finish_action(controller, latched, target_key)
		return
	// The act itself stops when the breasts run dry or the two are parted.
	if(suckling)
		if(timed_out)
			finish_action(controller, TRUE, target_key)
		return
	if(latched)
		finish_action(controller, TRUE, target_key)
		return
	if(timed_out || !newborn_can_suckle(young, feeder))
		finish_action(controller, FALSE, target_key)
		return
	if(!young.Adjacent(feeder))
		return
	scene_controller = young.open_sex_scene(feeder, FALSE)
	if(!scene_controller)
		finish_action(controller, FALSE, target_key)
		return
	scene_controller.set_current_force(SEX_FORCE_LOW)
	scene_controller.set_current_speed(SEX_SPEED_LOW)
	if(!scene_controller.try_start_action(/datum/sex_action/npc/npc_breast/suck, "ai"))
		finish_action(controller, FALSE, target_key)
		return
	young.face_atom(feeder)
	controller.set_blackboard_key(BB_NEWBORN_FEED_LATCHED, TRUE)

/datum/ai_behavior/newborn_suckle/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	var/mob/living/young = controller.pawn
	var/datum/sex_scene_controller/scene_controller = young?.sex_scene?.get_controller(young)
	if(scene_controller && !QDELETED(scene_controller))
		scene_controller.stop_action()
		qdel(scene_controller)
	var/fed = controller.blackboard[BB_NEWBORN_FEED_LATCHED]
	controller.clear_blackboard_key(target_key)
	controller.clear_blackboard_key(BB_NEWBORN_FEED_STARTED)
	controller.clear_blackboard_key(BB_NEWBORN_FEED_LATCHED)
	controller.set_blackboard_key(BB_NEWBORN_NEXT_FEEDER_SEARCH, world.time + (fed ? NEWBORN_FEED_REST : NEWBORN_FEEDER_SEARCH_INTERVAL))

#undef BB_NEWBORN_MOTHER
#undef BB_NEWBORN_FLEE_FROM
#undef BB_NEWBORN_FLEE_HIDING
#undef BB_NEWBORN_FLEE_UNTIL
#undef BB_NEWBORN_FEEDER
#undef BB_NEWBORN_NEXT_FEEDER_SEARCH
#undef BB_NEWBORN_FEED_STARTED
#undef BB_NEWBORN_FEED_LATCHED
#undef NEWBORN_FLEE_TIME
#undef NEWBORN_FEEDER_RANGE
#undef NEWBORN_FEEDER_SEARCH_INTERVAL
#undef NEWBORN_FEED_REST
#undef NEWBORN_FEED_TIMEOUT
#undef NEWBORN_FOLLOW_DISTANCE
#undef NEWBORN_MOTHER_RANGE
