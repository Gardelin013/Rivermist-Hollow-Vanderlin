/datum/ai_controller/deepone
	horny_pref_family_flag = HORNY_MOB_TYPE_ABYSSAL
	movement_delay = DEEPONE_MOVEMENT_SPEED

	ai_movement = /datum/ai_movement/basic_avoidance

	blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic()
	)

	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target/closest,
		/datum/ai_planning_subtree/kidnap_defeated_prey,
		/datum/ai_planning_subtree/simple_find_horny,
		/datum/ai_planning_subtree/horny,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,

	)

	idle_behavior = /datum/idle_behavior/idle_random_walk

/datum/ai_controller/deepone_ranged
	horny_pref_family_flag = HORNY_MOB_TYPE_ABYSSAL
	movement_delay = DEEPONE_MOVEMENT_SPEED * 1.2 //ranged malus

	ai_movement = /datum/ai_movement/basic_avoidance

	blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic()
	)

	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target/closest,
		/datum/ai_planning_subtree/kidnap_defeated_prey,
		/datum/ai_planning_subtree/simple_find_horny,
		/datum/ai_planning_subtree/horny,
		/datum/ai_planning_subtree/spacing/ranged,
		/datum/ai_planning_subtree/basic_ranged_attack_subtree,
	)

	idle_behavior = /datum/idle_behavior/idle_random_walk

/// Deep One bosses fight first and claim the fallen after.
/datum/ai_controller/deepone/boss
	horny_claims_fallen = TRUE

/datum/ai_controller/deepone_ranged/boss
	horny_claims_fallen = TRUE

/// Dream fiends share the deep ones' hunt but not their hands.
/datum/ai_controller/deepone/dreamfiend
	horny_profile_type = /datum/horny_family_profile/abyssal/dreamfiend
