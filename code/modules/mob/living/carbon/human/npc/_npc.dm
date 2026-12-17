#define MAX_RANGE_FIND 32

/mob/living/carbon/human
	var/resisting = FALSE
	var/pickpocketing = FALSE
	var/del_on_deaggro = null
	var/last_aggro_loss = null
	var/wander = TRUE
	var/ai_when_client = FALSE
	var/flee_in_pain = FALSE
	var/stand_attempts = 0
	var/resist_attempts = 0
	var/attack_speed = 0

	var/returning_home = FALSE
	/// Weak refs to armour this NPC picked up off the floor; it drops on death.
	var/list/npc_picked_armor

/mob/living/carbon/human/proc/IsStandingStill()
	return resisting || pickpocketing

/mob/living/carbon/human/proc/npc_stand()
	// the sane way to do this would be to try and check if we can even realistically stand
	resisting = TRUE
	if(stand_up())
		stand_attempts = 0
		resisting = FALSE
		return TRUE
	else
		stand_attempts += rand(1,3)
		resisting = FALSE
		return FALSE

// taken from /mob/living/carbon/human/interactive/
/mob/living/carbon/human/proc/IsDeadOrIncap(checkDead = TRUE)
	// if(!(mobility_flags & MOBILITY_FLAGS_INTERACTION))
	// 	return 1
	if(health <= 0 && checkDead)
		return 1
	if(HAS_TRAIT(src, TRAIT_INCAPACITATED))
		return 1
	if(stat)
		return 1
	return 0


/mob/living/carbon/human/proc/equip_item(obj/item/I)
	if(I.loc == src)
		return TRUE

	if(I.anchored)
		return FALSE

	if(istype(I, /obj/item/clothing))
		return pickup_and_wear(I)

	// WEAPONS
	if(istype(I, /obj/item))
		if(get_active_held_item())
			dropItemToGround(get_active_held_item())
		if(put_in_hands(I))
			return TRUE

	return FALSE

/// Melee and arrow protection of a piece times the body zones it covers; broken or plain pieces score 0.
/proc/npc_armor_score(obj/item/clothing/piece)
	if(!istype(piece))
		return 0
	if(piece.uses_integrity && piece.get_integrity() <= 0)
		return 0
	var/covered = 0
	var/zones = piece.body_parts_covered
	while(zones)
		covered += zones & 1
		zones >>= 1
	if(!covered)
		return 0
	var/datum/armor/rating = piece.get_armor()
	return (rating.get_rating(BLUNT) + rating.get_rating(SLASH) + rating.get_rating(STAB) + rating.get_rating(PIERCE)) * covered

/// Returns the slot where this floor piece protects more than what the NPC wears there, or null.
/mob/living/carbon/human/proc/npc_armor_slot_for(obj/item/clothing/piece)
	var/static/list/armor_slots = list(ITEM_SLOT_HEAD, ITEM_SLOT_ARMOR, ITEM_SLOT_SHIRT, ITEM_SLOT_PANTS, ITEM_SLOT_GLOVES, ITEM_SLOT_SHOES, ITEM_SLOT_MASK, ITEM_SLOT_WRISTS, ITEM_SLOT_NECK, ITEM_SLOT_CLOAK)
	if(!istype(piece) || piece.anchored || !isturf(piece.loc))
		return null
	// NPCs never put on heavy armour.
	if(piece.armor_class > AC_MEDIUM)
		return null
	var/new_score = npc_armor_score(piece)
	if(new_score <= 0)
		return null
	var/datum/species/our_species = dna?.species
	if(!our_species)
		return null
	if(!(gender in piece.allowed_sex) || !(age in piece.allowed_ages))
		return null
	if(!((our_species.id_override || our_species.id) in piece.allowed_race))
		return null
	// Goblins only wear goblin-made gear: every race it fits is a goblin kind.
	if(isgoblin(src))
		for(var/race_id in piece.allowed_race)
			if(findtext(race_id, SPEC_ID_GOBLIN) != 1)
				return null
	var/best_slot
	var/best_gain = 0
	for(var/slot in armor_slots)
		if(!(piece.slot_flags & slot))
			continue
		if((slot in our_species.no_equip) && !is_type_in_list(our_species, piece.species_exception))
			continue
		var/obj/item/worn = get_item_by_slot(slot)
		if(worn && HAS_TRAIT(worn, TRAIT_NODROP))
			continue
		var/gain = new_score - npc_armor_score(worn)
		if(gain > best_gain)
			best_gain = gain
			best_slot = slot
	return best_slot

/// Wears a floor piece if it protects more than the piece worn in its slot; the worse piece drops.
/mob/living/carbon/human/proc/pickup_and_wear(obj/item/clothing/C)
	var/slot = npc_armor_slot_for(C)
	if(!slot)
		return FALSE
	var/obj/item/old_piece = get_item_by_slot(slot)
	if(old_piece && !dropItemToGround(old_piece))
		return FALSE
	if(equip_to_slot_if_possible(C, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		remember_picked_armor(C)
		return TRUE
	if(old_piece && isturf(old_piece.loc))
		equip_to_slot_if_possible(old_piece, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE)
	return FALSE

/// Keeps a weak list of picked-up pieces so they fall to the floor when this NPC dies.
/mob/living/carbon/human/proc/remember_picked_armor(obj/item/piece)
	for(var/datum/weakref/ref as anything in npc_picked_armor)
		var/obj/item/kept = ref.resolve()
		if(!kept || kept.loc != src)
			LAZYREMOVE(npc_picked_armor, ref)
	LAZYOR(npc_picked_armor, WEAKREF(piece))
	RegisterSignal(src, COMSIG_LIVING_DEATH, PROC_REF(drop_picked_armor), override = TRUE)

/// Drops every picked-up piece this NPC still wears.
/mob/living/carbon/human/proc/drop_picked_armor(datum/source, gibbed)
	SIGNAL_HANDLER
	UnregisterSignal(src, COMSIG_LIVING_DEATH)
	for(var/datum/weakref/ref as anything in npc_picked_armor)
		var/obj/item/kept = ref.resolve()
		if(kept && kept.loc == src)
			dropItemToGround(kept, TRUE)
	npc_picked_armor = null

/mob/living/carbon/human/resist_restraints(instant = FALSE)
	var/obj/item/I = null
	if(handcuffed)
		I = handcuffed
	else if(legcuffed)
		I = legcuffed
	if(I)
		changeNext_move(CLICK_CD_BREAKOUT)
		last_special = world.time + CLICK_CD_BREAKOUT
		cuff_resist(I, instant = instant)

// attack using a held weapon otherwise bite the enemy, then if we are angry there is a chance we might calm down a little
/mob/living/carbon/human/proc/monkey_attack(mob/living/L)
	if(next_move > world.time)
		return
	var/obj/item/Weapon = get_active_held_item()
	var/obj/item/OffWeapon = get_inactive_held_item()
	if(Weapon && OffWeapon)
		if(OffWeapon.force > Weapon.force)
			swap_hand()
			Weapon = get_active_held_item()
			OffWeapon = get_inactive_held_item()
	if(!Weapon)
		swap_hand()
		Weapon = get_active_held_item()
		OffWeapon = get_inactive_held_item()
	if(body_position == LYING_DOWN)
		aimheight_change(rand(1,10))
	else
		aimheight_change(rand(10,19))

	// attack with weapon if we have one
	if(Weapon)
		if(!HAS_TRAIT(Weapon, TRAIT_WIELDED))
			if(Weapon.force_wielded > Weapon.force)
				if(!OffWeapon)
					Weapon.attack_self(src)
		rog_intent_change(1)
		used_intent = a_intent
		cast_move = 0
		Weapon.melee_attack_chain(src, L)
	else
		rog_intent_change(4)
		used_intent = a_intent
		cast_move = 0
		UnarmedAttack(L,1)

	var/adf = ((used_intent.clickcd + 8) - round((GET_MOB_ATTRIBUTE_VALUE(src, STAT_SPEED) - 10) / 2) - attack_speed)
	if(istype(rmb_intent, /datum/rmb_intent/aimed))
		adf = round(adf * 1.4)
	if(istype(rmb_intent, /datum/rmb_intent/swift))
		adf = round(adf * 0.6)
	changeNext_move(adf)


/// How hurt an AI should treat this mob, 0 to 1; brute leaves human health alone, so pain counts too.
/mob/living/proc/get_ai_hurt_fraction()
	var/hurt = maxHealth ? 1 - (health / maxHealth) : 0
	if(can_feel_pain())
		// Pain floors a carbon at SHOCK_STAGE_4, long before any damage pool runs out.
		hurt = max(hurt, max(traumatic_shock, shock_stage) / SHOCK_STAGE_4)
	return clamp(hurt, 0, 1)

/// Extra chance to spot a sneaker once badly hurt; a wounded mob watches its back.
/mob/living/proc/get_npc_sneak_alert_bonus()
	return get_ai_hurt_fraction() >= 0.5 ? 30 : 0


/mob/living/proc/npc_detect_sneak(mob/living/target, extra_prob = 0)
	if (target.alpha > 100)
		return TRUE
	if(!COOLDOWN_FINISHED(src, npc_sneak_detect_cd))
		return FALSE
	COOLDOWN_START(src, npc_sneak_detect_cd, 8 SECONDS) //this shit happens every process normally
	if(target.alpha > 100) // this used to have rogue_sneaking too but i think its used for full darkness invisibility now.
		return TRUE
	if(HAS_TRAIT(target, TRAIT_IMPERCEPTIBLE))
		return FALSE
	if(see_invisible < target.invisibility)
		return FALSE
	var/probby = 3 * GET_MOB_ATTRIBUTE_VALUE(src, STAT_PERCEPTION) //this is 10 by default, npcs are easier to hide from than people with 10+ per, unless they are given more per.
	probby += extra_prob
	var/sneak_bonus = 0
	if(target.mind)
		if(target.has_status_effect(/datum/status_effect/invisibility))
			// we're invisible as per the spell effect, so use the highest of our arcane magic (or holy) skill instead of our sneaking
			sneak_bonus = (max(GET_MOB_SKILL_VALUE_OLD(target, /datum/attribute/skill/magic/arcane), GET_MOB_SKILL_VALUE_OLD(target, /datum/attribute/skill/magic/holy)) * 10)
			probby -= 20 // also just a fat lump of extra difficulty for the npc since spells are hard, you know?
		else
			sneak_bonus = (GET_MOB_SKILL_VALUE_OLD(target, /datum/attribute/skill/misc/sneaking) * 10)
		probby -= sneak_bonus

	probby += 100 * ENCUMBRANCE_TO_SIGMOID(target.encumbrance)
	if (target.stat_roll(STAT_FORTUNE,5,10,TRUE))
		probby += (10 - GET_MOB_ATTRIBUTE_VALUE(target, STAT_FORTUNE)) * 5 // drop 5% chance for every bit of fortune we're missing
	if (target.stat_roll(STAT_FORTUNE,5,10))
		probby -= (10 - GET_MOB_ATTRIBUTE_VALUE(target, STAT_FORTUNE)) * 5 // make it 5% harder for every bit of fortune over 10 that we do have

	probby = (max(probby, 5)) //never less than 5%
	if (prob(probby))
		// whoops it saw us
		target.apply_status_effect(/datum/status_effect/debuff/stealthcd)
		MOBTIMER_SET(target, MT_FOUNDSNEAK)
		to_chat(target, span_danger("[src] sees me! I'm found!"))
		target.update_sneak_invis(TRUE)
		return TRUE
	else
		return FALSE

#undef MAX_RANGE_FIND
