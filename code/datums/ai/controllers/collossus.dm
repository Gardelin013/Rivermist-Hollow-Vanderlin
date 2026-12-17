/datum/ai_controller/collossus
	horny_pref_family_flag = HORNY_MOB_TYPE_ELEMENTALS
	horny_claims_fallen = TRUE
	movement_delay = 1 SECONDS
	ai_movement = /datum/ai_movement/hybrid_pathing
	blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_PET_TARGETING_DATUM = new /datum/targetting_datum/basic/not_friends(),
		BB_EARTHQUAKE_COOLDOWN = 0,
	)
	planning_subtrees = list(
		/datum/ai_planning_subtree/pet_planning,
		/datum/ai_planning_subtree/aggro_find_target,
		/datum/ai_planning_subtree/kidnap_defeated_prey,
		/datum/ai_planning_subtree/simple_find_horny,
		/datum/ai_planning_subtree/horny,
		/datum/ai_planning_subtree/collossus_special_abilities,
		/datum/ai_planning_subtree/basic_ranged_attack_subtree,
		/datum/ai_planning_subtree/basic_melee_attack_subtree/opportunistic,
	)
	idle_behavior = /datum/idle_behavior/idle_random_walk
