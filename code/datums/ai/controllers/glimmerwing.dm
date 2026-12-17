/datum/ai_controller/glimmerwing
	horny_pref_family_flag = HORNY_MOB_TYPE_FAE
	horny_profile_type = /datum/horny_family_profile/fae/small
	movement_delay = 0.6 SECONDS
	ai_movement = /datum/ai_movement/hybrid_pathing
	blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_PET_TARGETING_DATUM = new /datum/targetting_datum/basic/not_friends(),
		BB_DRUG_COOLDOWN = 0,
	)
	planning_subtrees = list(
		/datum/ai_planning_subtree/pet_planning,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/aggro_find_target,
		/datum/ai_planning_subtree/kidnap_defeated_prey,
		/datum/ai_planning_subtree/simple_find_horny,
		/datum/ai_planning_subtree/horny,
		/datum/ai_planning_subtree/glimmerwing_special_abilities,
		/datum/ai_planning_subtree/basic_melee_attack_subtree
	)
	idle_behavior = /datum/idle_behavior/idle_random_walk
