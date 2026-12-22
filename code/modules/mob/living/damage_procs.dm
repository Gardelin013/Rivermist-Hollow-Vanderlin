
/mob/living/proc/get_elemental_resistance(resistance_type = COLD_DAMAGE)
	switch(resistance_type)
		if(COLD_DAMAGE)
			return min(cold_res, max_cold_res)
		if(FIRE_DAMAGE)
			return min(fire_res, max_fire_res)
		if(LIGHTNING_DAMAGE)
			return min(lightning_res, max_lightning_res)

/mob/living/proc/get_status_mod(status_key)
	if(!length(status_modifiers))
		return 0
	return LAZYACCESS(status_modifiers, status_key)

/mob/living/proc/apply_elemental_damage(damage = 0, damage_type = COLD_DAMAGE, elemental_pen = 0)
	var/elemental_resistance = get_elemental_resistance(damage_type)
	elemental_resistance = max(0, elemental_resistance - elemental_pen)
	damage *= (1 - (elemental_resistance * 0.01))
	apply_damage(damage)

/mob/living/proc/set_last_attacker(mob/living/attacker)
	if(!attacker)
		return

	var/attacker_name = attacker.real_name
	if(!attacker_name)
		attacker_name = attacker.name

	lastattacker = attacker_name
	lastattackerckey = attacker.ckey
	lastattacker_weakref = WEAKREF(attacker)
	if(mind && attacker_name)
		mind.attackedme[attacker_name] = world.time

/mob/living/proc/set_damage_attack_context(mob/living/attacker, window = DAMAGE_ATTACK_CONTEXT_WINDOW)
	if(!attacker)
		return

	set_last_attacker(attacker)
	damage_attack_context_weakref = WEAKREF(attacker)
	damage_attack_context_expires = world.time + window

/mob/living/proc/clear_damage_attack_context()
	damage_attack_context_weakref = null
	damage_attack_context_expires = 0

/mob/living/proc/get_damage_attack_context()
	if(!damage_attack_context_weakref)
		return
	if(damage_attack_context_expires < world.time)
		clear_damage_attack_context()
		return

	var/mob/living/attacker = damage_attack_context_weakref.resolve()
	if(!attacker)
		clear_damage_attack_context()
		return

	return attacker

/mob/living/proc/clear_recent_damage_source()
	recent_damage_source_attacker_weakref = null
	recent_damage_source_mob_type = null
	recent_damage_source_name = null
	recent_damage_source_is_player_controlled = FALSE
	recent_damage_source_is_human = FALSE

/mob/living/proc/record_recent_attacker_damage(mob/living/attacker)
	if(!attacker)
		return

	recent_attacker_damage_time = world.time
	recent_attacker_damage_mob_type = attacker.type
	recent_attacker_damage_name = attacker.name
	recent_attacker_damage_is_player_controlled = !!attacker.ckey
	recent_attacker_damage_is_human = ishumannorthern(attacker)

/mob/living/proc/record_recent_damage_source(damagetype, amount)
	if(amount <= 0)
		return

	recent_damage_source_time = world.time
	recent_damage_source_damagetype = damagetype

	// Damage is only treated as creature-caused if a live attack context was stamped
	// immediately before the health change. Environmental damage overwrites stale hits.
	var/mob/living/attacker = get_damage_attack_context()
	if(!attacker)
		clear_recent_damage_source()
		return

	recent_damage_source_attacker_weakref = WEAKREF(attacker)
	recent_damage_source_mob_type = attacker.type
	recent_damage_source_name = attacker.name
	recent_damage_source_is_player_controlled = !!attacker.ckey
	recent_damage_source_is_human = ishumannorthern(attacker)
	record_recent_attacker_damage(attacker)

/*
	apply_damage(a,b,c)
	args
	a:damage - How much damage to take
	b:damage_type - What type of damage to take, brute, burn
	c:def_zone - Where to take the damage if its brute or burn
	Returns
	standard 0 if fail
*/

/mob/living/proc/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = 0, forced = FALSE, spread_damage = FALSE, damage_type, skip_dtype, can_crit = TRUE)
	SEND_SIGNAL(src, COMSIG_MOB_APPLY_DAMAGE, damage, damagetype, def_zone)
	var/hit_percent = 1
	damage = max(damage-blocked,0)
	damage = artifact_adjust_incoming_damage(damage, damagetype, forced) // Rivermist artifact mitigation.
	if(!damage || (!forced && hit_percent <= 0))
		return 0
	set_typing_indicator(FALSE)
	var/damage_amount =  forced ? damage : damage * hit_percent
	switch(damagetype)
		if(BRUTE)
			adjustBruteLoss(damage_amount, forced = forced)
		if(BURN)
			adjustFireLoss(damage_amount, forced = forced)
		if(TOX)
			adjustToxLoss(damage_amount, forced = forced)
		if(OXY)
			adjustOxyLoss(damage_amount, forced = forced)
		if(CLONE)
			adjustCloneLoss(damage_amount, forced = forced)
		if(PAIN, SHOCK_PAIN)
			adjustPainLoss(damage_amount, forced = forced)
		if(SHOCK_STAGE)
			adjustShockStage(damage_amount, forced = forced)
	update_damage_overlays()

	return 1

/mob/living/proc/apply_damage_type(damage = 0, damagetype = BRUTE) //like apply damage except it always uses the damage procs
	switch(damagetype)
		if(BRUTE)
			return adjustBruteLoss(damage)
		if(BURN)
			return adjustFireLoss(damage)
		if(TOX)
			return adjustToxLoss(damage)
		if(OXY)
			return adjustOxyLoss(damage)
		if(CLONE)
			return adjustCloneLoss(damage)
		if(PAIN, SHOCK_PAIN)
			return adjustPainLoss(damage)
		if(SHOCK_STAGE)
			return adjustShockStage(damage)

/mob/living/proc/get_damage_amount(damagetype = BRUTE)
	switch(damagetype)
		if(BRUTE)
			return getBruteLoss()
		if(BURN)
			return getFireLoss()
		if(TOX)
			return getToxLoss()
		if(OXY)
			return getOxyLoss()
		if(CLONE)
			return getCloneLoss()

/mob/living/proc/custom_pain(message, power, forced, obj/item/bodypart/affecting, nopainloss)
	return

/mob/living/proc/apply_effect(effect = 0,effecttype = EFFECT_STUN, blocked = FALSE)
	var/hit_percent = (100-blocked)/100
	if(!effect || (hit_percent <= 0))
		return 0
	switch(effecttype)
		if(EFFECT_STUN)
			Stun(effect * hit_percent)
		if(EFFECT_KNOCKDOWN)
			Knockdown(effect * hit_percent)
		if(EFFECT_PARALYZE)
			Paralyze(effect * hit_percent)
		if(EFFECT_IMMOBILIZE)
			Immobilize(effect * hit_percent)
		if(EFFECT_UNCONSCIOUS)
			Unconscious(effect * hit_percent)
		if(EFFECT_SLUR)
			slurring = max(slurring,(effect * hit_percent))
		if(EFFECT_STUTTER)
			if((status_flags & CANSTUN) && !HAS_TRAIT(src, TRAIT_STUNIMMUNE)) // stun is usually associated with stutter
				stuttering = max(stuttering,(effect * hit_percent))
		if(EFFECT_JITTER)
			if((status_flags & CANSTUN) && !HAS_TRAIT(src, TRAIT_STUNIMMUNE))
				set_jitter_if_lower(effect * hit_percent SECONDS)
	return 1


/mob/living/proc/apply_effects(stun = 0, knockdown = 0, unconscious = 0, irradiate = 0, slur = 0, stutter = 0, eyeblur = 0, drowsy = 0, blocked = FALSE, jitter = 0, paralyze = 0, immobilize = 0)
	if(blocked >= 100)
		return BULLET_ACT_BLOCK
	if(stun)
		apply_effect(stun, EFFECT_STUN, blocked)
	if(knockdown)
		apply_effect(knockdown, EFFECT_KNOCKDOWN, blocked)
	if(unconscious)
		apply_effect(unconscious, EFFECT_UNCONSCIOUS, blocked)
	if(paralyze)
		apply_effect(paralyze, EFFECT_PARALYZE, blocked)
	if(immobilize)
		apply_effect(immobilize, EFFECT_IMMOBILIZE, blocked)
	if(irradiate)
		apply_effect(irradiate, EFFECT_IRRADIATE, blocked)
	if(slur)
		apply_effect(slur, EFFECT_SLUR, blocked)
	if(stutter)
		apply_effect(stutter, EFFECT_STUTTER, blocked)
	if(jitter)
		apply_effect(jitter, EFFECT_JITTER, blocked)
	return BULLET_ACT_HIT


/mob/living/proc/getBruteLoss()
	return bruteloss

/mob/living/proc/adjustBruteLoss(amount, updating_health = TRUE, forced = FALSE, required_status, damage_type, can_crit = FALSE, true_heal = FALSE)
	if(!forced && (status_flags & GODMODE))
		return FALSE
	var/old_bruteloss = bruteloss
	bruteloss = CLAMP((bruteloss + (amount * CONFIG_GET(number/damage_multiplier))), 0, maxHealth * 2)
	var/applied_damage = bruteloss - old_bruteloss
	if(applied_damage > 0)
		record_recent_damage_source(BRUTE, applied_damage)
	SEND_SIGNAL(src, COMSIG_LIVING_ADJUSTED, (amount * CONFIG_GET(number/damage_multiplier)), BRUTE)
	if(updating_health)
		updatehealth(amount)
	return amount

/mob/living/proc/setBruteLoss(amount, updating_health = TRUE, forced = FALSE, required_bodytype)
	if(!forced && (status_flags & GODMODE))
		return
	. = bruteloss
	bruteloss = amount
	if(updating_health)
		updatehealth(amount)

/mob/living/proc/getOxyLoss()
	return oxyloss

/mob/living/proc/adjustOxyLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return
	var/old_oxyloss = oxyloss
	. = old_oxyloss
	oxyloss = clamp((oxyloss + (amount * CONFIG_GET(number/damage_multiplier))), 0, maxHealth * 2)
	var/applied_damage = oxyloss - old_oxyloss
	if(applied_damage > 0)
		record_recent_damage_source(OXY, applied_damage)
	SEND_SIGNAL(src, COMSIG_LIVING_ADJUSTED, (amount * CONFIG_GET(number/damage_multiplier)), OXY)
	if(updating_health)
		updatehealth(amount)

/mob/living/proc/setOxyLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && status_flags & GODMODE)
		return
	. = oxyloss
	oxyloss = amount
	if(updating_health)
		updatehealth(amount)

/mob/living/proc/getToxLoss()
	return toxloss

/mob/living/proc/adjustToxLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return
	var/old_toxloss = toxloss
	toxloss = clamp((toxloss + (amount * CONFIG_GET(number/damage_multiplier))), 0, maxHealth * 2)
	var/applied_damage = toxloss - old_toxloss
	if(applied_damage > 0)
		record_recent_damage_source(TOX, applied_damage)
	SEND_SIGNAL(src, COMSIG_LIVING_ADJUSTED, (amount * CONFIG_GET(number/damage_multiplier)), TOX)
	if(updating_health)
		updatehealth(amount)
	return amount

/mob/living/proc/setToxLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return FALSE
	toxloss = amount
	if(updating_health)
		updatehealth(amount)
	return amount

/mob/living/proc/getFireLoss()
	return fireloss

/mob/living/proc/adjustFireLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return FALSE
	var/old_fireloss = fireloss
	fireloss = CLAMP((fireloss + (amount * CONFIG_GET(number/damage_multiplier))), 0, maxHealth * 2)
	var/applied_damage = fireloss - old_fireloss
	if(applied_damage > 0)
		record_recent_damage_source(BURN, applied_damage)
	SEND_SIGNAL(src, COMSIG_LIVING_ADJUSTED, (amount * CONFIG_GET(number/damage_multiplier)), BURN)
	if(updating_health)
		updatehealth(amount)
	return amount

/mob/living/proc/setFireLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return
	. = fireloss
	fireloss = amount
	if(updating_health)
		updatehealth(amount)

/mob/living/proc/getCloneLoss()
	return cloneloss

/mob/living/proc/adjustCloneLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return FALSE
	var/old_cloneloss = cloneloss
	cloneloss = CLAMP((cloneloss + (amount * CONFIG_GET(number/damage_multiplier))), 0, maxHealth * 2)
	var/applied_damage = cloneloss - old_cloneloss
	if(applied_damage > 0)
		record_recent_damage_source(CLONE, applied_damage)
	SEND_SIGNAL(src, COMSIG_LIVING_ADJUSTED, (amount * CONFIG_GET(number/damage_multiplier)), CLONE)
	if(updating_health)
		updatehealth(amount)
	return amount

/mob/living/proc/setCloneLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return FALSE
	cloneloss = amount
	if(updating_health)
		updatehealth(amount)
	return amount

/mob/living/proc/adjustOrganLoss(slot, amount, maximum)
	return

/mob/living/proc/setOrganLoss(slot, amount, maximum)
	return

/mob/living/proc/getOrganLoss(slot)
	return


/mob/living/proc/getPainLoss()
	return painloss

/mob/living/proc/adjustPainLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && (status_flags & GODMODE))
		return
	. = painloss
	painloss = clamp((painloss + (amount * CONFIG_GET(number/damage_multiplier))), 0, maxHealth * 2)
	if(updating_health)
		updatehealth()

/mob/living/proc/setPainLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!forced && status_flags & GODMODE)
		return
	. = painloss
	painloss = amount
	if(updating_health)
		updatehealth()

/mob/living/proc/getShock(painkiller_included = TRUE)
	return traumatic_shock

/mob/living/proc/getShockStage()
	return shock_stage

/mob/living/proc/adjustShockStage(amount, updating_health = TRUE, forced = FALSE, deferred = FALSE)
	if(!forced && (status_flags & GODMODE))
		return
	var/old = shock_stage
	shock_stage = clamp((shock_stage + (amount * CONFIG_GET(number/damage_multiplier))), 0, SHOCK_STAGE_MAX)
	if(updating_health && old != shock_stage)
		if(deferred)
			. |= SHOCK_PROCESS_UPDATE_HEALTH
		else
			updatehealth()

/mob/living/proc/setShockStage(amount, updating_health = TRUE, forced = FALSE, deferred = FALSE)
	if(!forced && status_flags & GODMODE)
		return
	shock_stage = amount
	if(updating_health)
		if(deferred)
			. |= SHOCK_PROCESS_UPDATE_HEALTH
		else
			updatehealth()

// heal ONE external organ, organ gets randomly selected from damaged ones.
/mob/living/proc/heal_bodypart_damage(brute = 0, burn = 0, updating_health = TRUE, required_status)
	adjustBruteLoss(-brute, FALSE) //zero as argument for no instant health update
	adjustFireLoss(-burn, FALSE)
	if(updating_health)
		updatehealth()

// damage ONE external organ, organ gets randomly selected from damaged ones.
/mob/living/proc/take_bodypart_damage(brute = 0, burn = 0, updating_health = TRUE, required_status, check_armor = FALSE)
	adjustBruteLoss(brute, FALSE) //zero as argument for no instant health update
	adjustFireLoss(burn, FALSE)
	if(updating_health)
		updatehealth(brute + burn)

// heal MANY bodyparts, in random order
/mob/living/proc/heal_overall_damage(brute = 0, burn = 0, required_status, updating_health = TRUE)
	adjustBruteLoss(-brute, FALSE) //zero as argument for no instant health update
	adjustFireLoss(-burn, FALSE)
	if(updating_health)
		updatehealth(brute + burn)

// damage MANY bodyparts, in random order
/mob/living/proc/take_overall_damage(brute = 0, burn = 0, updating_health = TRUE, required_status = null, damage_type)
	adjustBruteLoss(brute, FALSE) //zero as argument for no instant health update
	adjustFireLoss(burn, FALSE)
	if(updating_health)
		updatehealth(brute + burn)

//heal up to amount damage, in a given order
/mob/living/proc/heal_ordered_damage(amount, list/damage_types)
	. = amount //we'll return the amount of damage healed
	for(var/i in damage_types)
		var/amount_to_heal = min(amount, get_damage_amount(i)) //heal only up to the amount of damage we have
		if(amount_to_heal)
			apply_damage_type(-amount_to_heal, i)
			amount -= amount_to_heal //remove what we healed from our current amount
		if(!amount)
			break
	. -= amount //if there's leftover healing, remove it from what we return

/// TA-style defense-cooldown mutator: combat events push/pull the cooldown of the
/// currently selected defensive intent. Clamped so events can't lock defense out entirely.
/// The ceiling respects compiled baselines above DEFENSE_CD_MAX (elite NPCs ship with
/// dodgetime 40-60 by design — buildup must never *lower* those).
/mob/living/proc/changeNext_def(num)
	switch(d_intent)
		if(INTENT_DODGE)
			dodgetime = CLAMP(num, DEFENSE_CD_MIN, max(DEFENSE_CD_MAX, initial(dodgetime)))
		if(INTENT_PARRY)
			setparrytime = CLAMP(num, DEFENSE_CD_MIN, max(DEFENSE_CD_MAX, initial(setparrytime)))

/// Restore defense cooldowns to this mob type's compiled baseline; called on combat-mode transitions.
/mob/living/proc/reset_defense_cooldowns()
	dodgetime = initial(dodgetime)
	setparrytime = initial(setparrytime)

/**
 * Check if defense is possible against an attack
 * @param datum/intent/intenty The intent used for the attack
 * @param mob/living/user The attacker
 * @return A DEFENSE_* result. DEFENSE_NONE is falsey for legacy callers.
 */
/mob/living/proc/checkdefense(datum/intent/intenty, mob/living/user)
	// Struck mid disruptable windup: the swing dies instead of any defense roll. (TA parity)
	var/datum/status_effect/swingdelay/disrupt/SW = has_status_effect(/datum/status_effect/swingdelay/disrupt)
	if(SW && !SW.is_disrupted && swing_state)
		SW.attacked()
		swing_state = FALSE
		return DEFENSE_NONE

	// A compliant mob lets grabs and touches land: no passive parry, and no dodge charge spent on them.
	if(is_compliant() && (istype(intenty, INTENT_GRAB) || istype(intenty, INTENT_HELP)))
		return DEFENSE_NONE

	if(!cmode || stat || (!canparry && !candodge) || user == src || HAS_TRAIT(src, TRAIT_IMMOBILIZED))
		return DEFENSE_NONE
	if(client && used_intent && client.charging && used_intent.tranged && !used_intent.tshield)
		return DEFENSE_NONE

	// Client-controlled mobs dodge actively. Their short grace window resolves before passive parry.
	if(client && consume_dodge_grace(intenty, user))
		return DEFENSE_DODGE
	if(client && parry_suppressed)
		return DEFENSE_NONE

	var/can_dodge_see = TRUE

	if(!can_see_cone(user)) //for future, if you can't see the attacker, parrying will be useless, unless you're on dodge intent. this also affect being blinded?
		if((client || d_intent == INTENT_PARRY) && !HAS_TRAIT(src, TRAIT_BLINDFIGHTING) && !get_tempo_bonus(TEMPO_TAG_NOLOS_PARRY))
			return DEFENSE_NONE
		if(!get_tempo_bonus(TEMPO_TAG_NOLOS_DODGE)) // high tempo: dodge without seeing the attacker
			can_dodge_see = FALSE

	// Players passively parry while combat mode is active. NPCs retain their automatic intent behavior.
	if(client)
		if(!canparry || HAS_TRAIT(src, TRAIT_UNPARRYING))
			return DEFENSE_NONE
		return attempt_parry(intenty, user) ? DEFENSE_PARRY : DEFENSE_NONE

	switch(d_intent)
		if(INTENT_PARRY)
			if(HAS_TRAIT(src, TRAIT_UNPARRYING))
				return DEFENSE_NONE
			return attempt_parry(intenty, user) ? DEFENSE_PARRY : DEFENSE_NONE
		if(INTENT_DODGE)
			if(HAS_TRAIT(src, TRAIT_UNDODGING))
				return DEFENSE_NONE
			return attempt_dodge(intenty, user, can_dodge_see) ? DEFENSE_DODGE : DEFENSE_NONE

	return DEFENSE_NONE
