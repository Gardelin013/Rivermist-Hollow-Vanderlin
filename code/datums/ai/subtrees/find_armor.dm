/datum/ai_planning_subtree/find_armor
	var/vision_range = 8

/datum/ai_planning_subtree/find_armor/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	. = ..()
	var/atom/target = controller.blackboard[BB_MOB_EQUIP_TARGET]
	if(!QDELETED(target))
		// Busy with something
		return

	// Plan the search only when its cooldown is over, so a waiting search never blocks idle wandering.
	var/datum/ai_behavior/search = GET_AI_BEHAVIOR(/datum/ai_behavior/find_and_set/armor)
	if(controller.behavior_cooldowns[search] > world.time)
		return

	controller.queue_behavior(/datum/ai_behavior/find_and_set/armor, BB_MOB_EQUIP_TARGET, /obj/item/clothing, vision_range)
