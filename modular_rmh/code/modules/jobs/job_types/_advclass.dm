/**
 * Advanced class, job subclasses
 *
 * Handled via class_select_handler.dm
 */
/datum/job/advclass
	abstract_type = /datum/job/advclass
	total_positions = -1 // Infinite slots unless overriden
	/// Take on the title of the previous job, if applied through regular means
	var/inherit_parent_title = FALSE
	/// Chance for this advanced class to roll for each player
	var/roll_chance = 100
	/// What categories we are going to sort it in, handles selection
	var/list/category_tags = null
	/// Bypass the class_cat_alloc_attempts limits and always be rolled
	var/bypass_class_cat_limits = FALSE
	/// Should reset STATMOD_JOB, set to FALSE if you want to be additive to parent's stats.
	/// Doesn't effect skills only stats.
	var/should_reset_stats = TRUE
	/// Should this advclass spawn with a torch?
	var/spawn_with_torch = FALSE
	/// Sea-themed class open only on the ship map.
	var/voyage_only = FALSE

/// TRUE when the loaded map is the ship voyage map.
/proc/is_voyage_map()
	return istype(SSmapping.map_adjustment, /datum/map_adjustment/voyager)

/// TRUE when this map's adjustment removes the class, or it is a ship class off the ship map.
/datum/job/advclass/proc/closed_on_this_map()
	if(voyage_only && !is_voyage_map())
		return TRUE
	var/datum/map_adjustment/adjustment = SSmapping.map_adjustment
	return !!(adjustment && (type in adjustment.blacklist))

/// Classes the "No Advanced Class Restrictions" triumph offers: every sorted class open on this map.
/proc/any_class_triumph_choices()
	. = list()
	for(var/datum/job/advclass/class as anything in SSrole_class_handler.sorted_class_categories[CTAG_ALLCLASS])
		if(length(class.category_tags) && !class.closed_on_this_map())
			. += class

/datum/job/advclass/after_spawn(mob/living/carbon/human/spawned, client/player_client)
	. = ..()
	if(istype(spawned, /mob/living/carbon/human/dummy/class_codex))
		return
	// Remove the stun first, then grant us the torch.
	for(var/datum/status_effect/incapacitating/stun/S in spawned.status_effects)
		spawned.remove_status_effect(S)

	if(spawn_with_torch)
		spawned.put_in_hands(new /obj/item/flashlight/flare/torch)

	apply_character_post_equipment(spawned)

/datum/job/advclass/proc/check_requirements(mob/living/carbon/human/to_check)
	if(!player_has_job_whitelist(to_check?.client))
		return FALSE

	if(closed_on_this_map())
		return FALSE

	if(!prob(roll_chance))
		return FALSE

	var/datum/preferences/player_prefs = to_check.client.prefs

	if(length(allowed_sexes) && !(to_check.gender in allowed_sexes))
		return FALSE

	if(!to_check.client.has_triumph_buy(TRIUMPH_BUY_RACE_ALL) && !prefs_species_check(player_prefs))
		return FALSE

	if(length(allowed_ages) && !(to_check.age in allowed_ages))
		return FALSE

	if(length(allowed_patrons) && !(to_check.patron?.type in allowed_patrons))
		return FALSE

	if(!antags_can_pick && to_check.mind?.special_role)
		return FALSE

	if(total_positions > -1)
		if(current_positions >= total_positions)
			return FALSE

	return TRUE

/datum/job/advclass/combat
	exp_types_granted = list(EXP_TYPE_ADVENTURER, EXP_TYPE_COMBAT)
	uses_parent_title = TRUE

//SO IT WOULD BE EASIER TO MAKE OUTFITS
/*datum/outfit
	name = "Sample Outfit"
	head = null
	mask = null
	neck = null
	cloak = null
	armor = null
	shirt = null
	wrists = null
	gloves = null
	pants = null
	shoes = null
	backr = null
	backl = null
	belt = null
	beltl = null
	beltr = null
	ring = null
	l_hand = null
	r_hand = null
*/
