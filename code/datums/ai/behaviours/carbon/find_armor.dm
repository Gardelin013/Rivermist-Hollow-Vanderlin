/datum/ai_behavior/find_and_set/armor
	vision_range = 8
	action_cooldown = 20 SECONDS

/// Picks the floor piece in view that improves the NPC's protection the most.
/datum/ai_behavior/find_and_set/armor/search_tactic(datum/ai_controller/controller, locate_path, search_range)
	var/mob/living/carbon/human/living_pawn = controller.pawn
	if(!ishuman(living_pawn))
		return null
	var/obj/item/clothing/best_piece
	var/best_gain = 0
	for(var/obj/item/clothing/candidate in oview(search_range, living_pawn))
		var/slot = living_pawn.npc_armor_slot_for(candidate)
		if(!slot)
			continue
		var/gain = npc_armor_score(candidate) - npc_armor_score(living_pawn.get_item_by_slot(slot))
		if(gain > best_gain)
			best_gain = gain
			best_piece = candidate
	return best_piece

/// The armour search runs on its own interval, so it sets up no watch field.
/datum/ai_behavior/find_and_set/armor/failed_to_find_anything(datum/ai_controller/controller, set_key, locate_path, search_range)
	return

/datum/ai_behavior/find_and_set/armor/atom_allowed(atom/movable/checking, locate_path, atom/pawn)
	if(!ishuman(pawn))
		return FALSE
	var/mob/living/carbon/human/living_pawn = pawn
	return !isnull(living_pawn.npc_armor_slot_for(checking))
