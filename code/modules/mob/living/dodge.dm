/// Throw speed of a dodge step. The first step happens at once, so the mob leaves the tile in the same tick.
#define DODGE_THROW_SPEED 2
/// How long after the last dodge its cooldown buildup is forgotten.
#define DODGE_BUILDUP_RECOVERY (5 SECONDS)
/// Dodge score a player's Fast Reflexes add while nothing gets in their way.
#define DODGE_FAST_REFLEXES_BONUS 2
/// Buildup at which a beast is winded: four dodges in a row.
#define DODGE_BEAST_WINDED_BUILDUP (DEFENSE_CD_BUILDUP * 4)

/// How bad landing on a tile is. Among harmful tiles a dodge picks the least bad.
#define DODGE_HARM_SCRATCH 1
#define DODGE_HARM_BURN 2
#define DODGE_HARM_HOLD 3
/// Weight of one harm step in get_dodge_risk(); outweighs any crowd of enemies around a cleaner tile.
#define DODGE_HARM_RISK 100

/// Nobody dodges onto a tile holding one of these, however desperate.
GLOBAL_LIST_INIT(dodge_hazards, typecacheof(list(
	/obj/effect/hotspot,
	/obj/effect/mine,
	/obj/fae_trickery_trap,
	/obj/structure/flora/grass/maneater/real,
	/obj/structure/sawblade_trap,
	/obj/structure/trap,
	// Marks of a strike about to land.
	/obj/effect/temp_visual/target,
	/obj/effect/temp_visual/trap,
	/obj/effect/temp_visual/trapice,
	// Carry off whoever crosses them.
	/obj/effect/landmark/boat_transfer,
	/obj/effect/portal,
	/obj/structure/bandit_camp_entrance,
	/obj/structure/fluff/traveltile,
	/obj/structure/vampire/portal,
	)))

/// Harmful, but better than standing still: dodged onto only when no clean tile is free. See get_dodge_harm().
GLOBAL_LIST_INIT(dodge_last_resorts, zebra_typecacheof(list(
	/obj/structure/flora/grass/bush = DODGE_HARM_SCRATCH,
	/obj/structure/flora/grass/bush_meagre = DODGE_HARM_SCRATCH,
	/obj/structure/flora/grass/thorn_bush = DODGE_HARM_SCRATCH,
	/obj/effect/acid = DODGE_HARM_BURN,
	/obj/effect/decal/cleanable/meatvine_acid = DODGE_HARM_BURN,
	/obj/effect/temp_visual/bombard_zone_tile = DODGE_HARM_BURN,
	/obj/machinery/light/fueled = DODGE_HARM_BURN,
	/obj/structure/meatvine/tentacle_spike = DODGE_HARM_BURN,
	/obj/item/restraints/legcuffs/beartrap = DODGE_HARM_HOLD,
	/obj/structure/kneestingers = DODGE_HARM_HOLD,
	/obj/structure/mothbug_snare = DODGE_HARM_HOLD,
	/obj/structure/succubus_infernal_snare = DODGE_HARM_HOLD,
	/obj/structure/tentacle_growth/snare = DODGE_HARM_HOLD,
	)))

/// Bad footing that can cover whole rooms: a dodge avoids it only while a cleaner tile is free.
GLOBAL_LIST_INIT(dodge_rough_footing, typecacheof(list(
	/obj/effect/decal/cleanable/meatvine_slow,
	/obj/structure/ice_zone,
	/obj/structure/tentacle_growth/floor,
	/obj/structure/vine,
	)))

/mob/living/proc/get_dodging_score(modifier = 0)
	var/basic_speed = GET_MOB_ATTRIBUTE_VALUE(src, STAT_SPEED)
	var/current_encumbrance = encumbrance
	if(!HAS_TRAIT(src, TRAIT_DODGEEXPERT) && current_encumbrance > ENCUMBRANCE_NONE)
		current_encumbrance = min(ENCUMBRANCE_EXTREME, CEILING(current_encumbrance * 1.5, 1))
	var/encumbrance_penalty = 0
	switch(current_encumbrance)
		if(ENCUMBRANCE_LIGHT)
			encumbrance_penalty = 1
		if(ENCUMBRANCE_MEDIUM)
			encumbrance_penalty = 2
		if(ENCUMBRANCE_HEAVY)
			encumbrance_penalty = 3
		if(ENCUMBRANCE_EXTREME)
			encumbrance_penalty = 4

	var/stun_penalty = 0
	if(incapacitated())
		stun_penalty = 4
	if(cmode && (d_intent == INTENT_DODGE))
		modifier += 2
	return floor(max(0, 3 + basic_speed + modifier - encumbrance_penalty - stun_penalty - dodging_penalty))

/mob/living/proc/update_dodging_penalty(incoming = 0, duration = DODGING_PENALTY_COOLDOWN_DURATION)
	//use remove_dodging_penalty() you idiot
	if(HAS_TRAIT(src, TRAIT_DODGEEXPERT))
		duration *= 0.5

	if(!incoming || !duration)
		return
	if(dodging_penalty_timer)
		deltimer(dodging_penalty_timer)
		dodging_penalty_timer = null
	//add incoming modification
	dodging_penalty += incoming
	dodging_penalty_timer = addtimer(CALLBACK(src, PROC_REF(remove_dodging_penalty)), duration, TIMER_STOPPABLE)

/mob/living/proc/remove_dodging_penalty()
	dodging_penalty = 0
	if(dodging_penalty_timer)
		deltimer(dodging_penalty_timer)
	dodging_penalty_timer = null

/**
 * Attempt to dodge an attack
 * @param datum/intent/intenty The intent used for the attack
 * @param mob/living/user The attacker
 * @return TRUE if dodge successful, FALSE otherwise
 */
/mob/living/proc/attempt_dodge(datum/intent/intenty, mob/living/user, can_dodge_see = TRUE)
	if(!candodge)
		return FALSE
	if(intenty && !intenty.candodge)
		return FALSE
	if(loc == user.loc)
		return FALSE
	if(incapacitated())
		return FALSE

	if(pulling || pulledby || buckled?.anchored)
		return FALSE

	if(has_status_effect(/datum/status_effect/debuff/exposed))
		return FALSE
	if(has_status_effect(/datum/status_effect/debuff/vulnerable))
		return FALSE
	if(world.time < last_dodge + get_dodge_cooldown() && !istype(rmb_intent, /datum/rmb_intent/riposte))
		return FALSE

	//do_dodge applies the blind modifier internally
	if(!do_dodge(user, find_dodge_turf(user), can_dodge_see))
		return FALSE

	flash_fullscreen("blackflash2")
	user.aftermiss()
	var/attacking_item = user.get_active_held_item()
	if(!(!src.mind || !user.mind))
		log_defense(src, user, "dodged", attacking_atom = attacking_item,
					addition = "(INTENT:[uppertext(user.used_intent.name)])")
	if(client)
		record_round_statistic(STATS_DODGES)
	return TRUE

/**
 * Handles dodge attempts by the mob
 * @param mob/living/user The attacker
 * @param turf/target_turf The turf to dodge to, already checked by find_dodge_turf(); null if there is none
 * @return TRUE if dodge successful, FALSE otherwise
 */
/mob/living/proc/do_dodge(mob/living/user, turf/target_turf, can_dodge_see)
	if(stamina >= maximum_stamina || body_position == LYING_DOWN)
		return FALSE

	if(!target_turf)
		to_chat(src, span_boldwarning("There's nowhere to dodge to!"))
		return FALSE

	var/drained = 7

	// fast attackers raise the threshold (mirror of parry system)
	// STAT_SPEED on 0-~30 range; divide by 5 for ~0-6 opposition impact
	var/attacker_opposition = floor(GET_MOB_ATTRIBUTE_VALUE(user, STAT_SPEED) / 5)

	if(istype(src, /mob/living/carbon/human))
		var/mob/living/carbon/human/H = src
		switch(H.worn_armor_class)
			if(AC_LIGHT)
				drained += 3
			if(AC_MEDIUM)
				drained += 7
				attacker_opposition += 2  // armor makes you easier to hit
			if(AC_HEAVY)
				drained += 12
				attacker_opposition += 4  // heavy armor tanks dodge chance

		var/time_since_last = world.time - last_dodge
		if(time_since_last < 2 SECONDS)
			drained += 5

		if((H.encumbrance >= ENCUMBRANCE_HEAVY) || H.legcuffed)
			H.Knockdown(1)
			return FALSE

		drained = max(drained - get_tempo_bonus(TEMPO_TAG_STAMLOSS_DODGE), 1)

		if(stamina + drained >= maximum_stamina)
			to_chat(src, span_warning("I'm too tired to dodge!"))
			return FALSE

	var/dodge_modifier = calculate_dodge_score(user)

	if(!can_dodge_see)
		dodge_modifier -= 3
	else if(has_sharp_reflexes())
		dodge_modifier += DODGE_FAST_REFLEXES_BONUS

	var/dodge_score = get_dodging_score(dodge_modifier - attacker_opposition)

	var/attacker_dualwielding = user.dual_wielding_check()
	var/defender_dualwielding = dual_wielding_check()

	if(client?.prefs.read_preference(/datum/preference/toggle/showrolls))
		var/text = "Roll to dodge... (score: [dodge_score])"
		if(attacker_dualwielding)
			if(defender_dualwielding)
				text += " Dual wield cancels out."
			else
				text += " Twice! Disadvantage!"
		to_chat(src, span_info("[text]"))

	if(user.client?.prefs.read_preference(/datum/preference/toggle/showrolls) && attacker_dualwielding)
		var/attacker_feedback = "Attacking with advantage."
		if(defender_dualwielding)
			attacker_feedback += " Cancelled out!"
		to_chat(user, span_info("[attacker_feedback]"))

	var/roll_result = defense_diceroll(dodge_score, user)

	if(roll_result == DICE_FAILURE || roll_result == DICE_CRIT_FAILURE)
		if(roll_result == DICE_CRIT_FAILURE)
			to_chat(src, span_warning("I completely fumbled my dodge!"))
		return FALSE

	// Only a dodge that works tires us, the same as a parry.
	if(ishuman(src) && !adjust_stamina(drained))
		to_chat(src, span_warning("I'm too tired to dodge!"))
		return FALSE

	update_dodging_penalty(DODGING_PENALTY, DODGING_PENALTY_COOLDOWN_DURATION)
	try_dodge_to(user, target_turf)
	tire_from_dodge()

	if(roll_result == DICE_CRIT_SUCCESS)
		to_chat(src, span_notice("A perfectly timed dodge!"))
	return TRUE

/// Extra cooldown from dodging in a row; gone after a lull, twice as soon for a dodge expert.
/mob/living/proc/get_dodge_buildup()
	var/recovery = HAS_TRAIT(src, TRAIT_DODGEEXPERT) ? DODGE_BUILDUP_RECOVERY / 2 : DODGE_BUILDUP_RECOVERY
	return world.time < last_dodge + recovery ? dodge_buildup : 0

/// Time that must pass after a dodge before the next one. A baseline above DEFENSE_CD_MAX is never lowered.
/mob/living/proc/get_dodge_cooldown()
	return clamp(dodgetime + get_dodge_buildup(), DEFENSE_CD_MIN, max(DEFENSE_CD_MAX, dodgetime))

/// A winded beast dodges again only once its buildup is forgotten.
/mob/living/simple_animal/get_dodge_cooldown()
	if(get_dodge_buildup() >= DODGE_BEAST_WINDED_BUILDUP)
		return max(DODGE_BUILDUP_RECOVERY, dodgetime)
	return ..()

/// Starts the dodge cooldown and adds to its buildup.
/mob/living/proc/tire_from_dodge()
	dodge_buildup = get_dodge_buildup() + DEFENSE_CD_BUILDUP
	last_dodge = world.time

/// Beasts spend no stamina on dodges, so dodging in a row winds them instead.
/mob/living/simple_animal/tire_from_dodge()
	. = ..()
	if(dodge_buildup < DODGE_BEAST_WINDED_BUILDUP)
		return
	visible_message(span_warning("<b>[src]</b> falters, worn out by [p_their()] dodging!"))
	balloon_alert_to_viewers("<font color='#d07171'>winded</font>", balloon_flag = DISABLE_BALLOON_COMBAT)

/// TRUE for a player with Fast Reflexes in light armor at most.
/mob/living/proc/has_sharp_reflexes()
	return mind && HAS_TRAIT(src, TRAIT_DODGEEXPERT)

/mob/living/carbon/human/has_sharp_reflexes()
	return ..() && worn_armor_class <= AC_LIGHT

/// TRUE if we can step from our tile onto target_turf and nothing there is deadly. It may still be harmful, see get_dodge_harm().
/mob/living/proc/is_valid_dodge_turf(turf/target_turf)
	if(!target_turf || target_turf.is_blocked_turf(source_atom = src))
		return FALSE
	var/turf/current_turf = get_turf(src)
	for(var/atom/movable/thing as anything in target_turf)
		if(!thing.CanPass(src, current_turf))
			return FALSE
	var/direction = get_dir(current_turf, target_turf)
	for(var/obj/thing in current_turf)
		if(thing.density && !(thing.flags_1 & ON_BORDER_1)) // we stand on it, so it does not hold us
			continue
		if(!thing.CanAStarPass(null, direction, src)) // a railing on our own tile
			return FALSE
	var/obj/structure/stairs/stairs = locate() in current_turf
	if(stairs?.get_target_loc(direction)) // would carry us to another floor
		return FALSE
	return !is_deadly_dodge_turf(target_turf)

/// TRUE if target_turf could kill us, sink us or carry us away.
/mob/living/proc/is_deadly_dodge_turf(turf/target_turf)
	if(!target_turf.can_traverse_safely(src) || istype(target_turf, /turf/open/water/acid) || target_turf.liquids?.fire_state)
		return TRUE
	if(istype(target_turf, /turf/open/water) && !(movement_type & MOVETYPE_NOT_TOUCHING_GROUND))
		var/turf/open/water/water = target_turf
		if(water.is_swimmable())
			return TRUE
	for(var/atom/movable/thing as anything in target_turf)
		if(is_type_in_typecache(thing, GLOB.dodge_hazards))
			return TRUE
	return FALSE

/// DODGE_HARM_* of the worst thing on target_turf that would hurt or hold us, 0 for a clean tile.
/mob/living/proc/get_dodge_harm(turf/target_turf)
	. = 0
	for(var/atom/movable/thing as anything in target_turf)
		var/harm = GLOB.dodge_last_resorts[thing.type]
		if(harm <= .)
			continue
		if(istype(thing, /obj/structure/kneestingers) && HAS_TRAIT(src, TRAIT_KNEESTINGER_IMMUNITY))
			continue
		if(istype(thing, /obj/item/restraints/legcuffs/beartrap))
			var/obj/item/restraints/legcuffs/beartrap/trap = thing
			if(!trap.armed)
				continue
		if(istype(thing, /obj/machinery/light/fueled))
			var/obj/machinery/light/fueled/fire = thing
			if(!fire.burns_crossers())
				continue
		. = harm

/// How exposed we would be on target_turf; lower is better.
/mob/living/proc/get_dodge_risk(turf/target_turf, mob/living/user)
	. = get_dodge_harm(target_turf) * DODGE_HARM_RISK
	if(get_dir(src, user) & get_dir(src, target_turf)) // closes in on a diagonal attacker
		.++
	for(var/mob/living/enemy in orange(1, target_turf))
		if(enemy != src && enemy != user && is_dodge_threat(enemy))
			.++
	for(var/atom/movable/thing as anything in target_turf)
		if(is_type_in_typecache(thing, GLOB.dodge_rough_footing))
			.++
			break

/// TRUE if enemy is fighting us, or stands ready to fight and shares no faction with us.
/mob/living/proc/is_dodge_threat(mob/living/enemy)
	if(enemy.stat != CONSCIOUS)
		return FALSE
	if(enemy.ai_controller?.blackboard[BB_BASIC_MOB_CURRENT_TARGET] == src)
		return TRUE
	return enemy.cmode && !faction_check_atom(enemy)

/**
 * Calculate the dodge score based on attacker and defender stats
 * @param mob/living/user The attacker
 * @return The calculated dodge score
 */
/mob/living/proc/calculate_dodge_score(mob/living/user)
	if(HAS_TRAIT(src, TRAIT_EVASIVE))
		return 99  // Effectively uncappable score, handled as special case
	if(HAS_TRAIT(src, TRAIT_UNDODGING))
		return -99 // Effectively impossible score

	var/dodge_modifier = 0

	var/mob/living/defending_mob = src
	var/mob/living/carbon/human/attacking_human
	var/obj/item/attacking_item

	if(ishuman(user))
		attacking_human = user
		attacking_item = attacking_human?.used_intent?.get_master_item()

	//longer weapons are harder to dodge
	var/obj/item/defending_item = get_active_held_item()
	if(istype(defending_item, /obj/item/weapon))
		switch(defending_item.wlength)
			if(WLENGTH_NORMAL)
				dodge_modifier -= 1
			if(WLENGTH_LONG)
				dodge_modifier -= 2
			if(WLENGTH_GREAT)
				dodge_modifier -= 3
		dodge_modifier += floor(defending_item.wdodgebonus / 10)

	// Intent bonuses
	dodge_modifier += floor(used_intent?.idodgebonus / 10)
	dodge_modifier += floor(rmb_intent?.def_bonus / 10)

	if(user.attributes?.has_diceroll_modifier(/datum/diceroll_modifier/guidance))
		dodge_modifier -= 2
	if(user.attributes?.has_diceroll_modifier(/datum/diceroll_modifier/fervor))
		dodge_modifier -= 1

	//knowing how an attack works helps dodge it
	if(attacking_item)
		if(!attacking_item.associated_skill)
			dodge_modifier += 1  //slightly easier to read
		else
			// 0-60 skill / 10 = 0-6 modifier range
			dodge_modifier += floor(GET_MOB_SKILL_VALUE_RAW(defending_mob, attacking_item.associated_skill) / 7)
		dodge_modifier += get_weapon_balance_dodge_modifier(user, attacking_item)

	// Unarmed vs unarmed, skill matchup
	if(user.used_intent.unarmed)
		dodge_modifier += floor(GET_MOB_SKILL_VALUE_RAW(defending_mob, /datum/attribute/skill/combat/unarmed) / 7)
		dodge_modifier -= floor(GET_MOB_SKILL_VALUE_RAW(user, /datum/attribute/skill/combat/unarmed) / 7)

	return dodge_modifier

/**
 * A swift weapon is harder to dodge in hands faster than ours, a heavy one easier in hands slower than ours.
 * Half a point per point of Speed between us, a whole one for the swiftest and heaviest weapons.
 */
/mob/living/proc/get_weapon_balance_dodge_modifier(mob/living/user, obj/item/attacking_item)
	var/balance = clamp(attacking_item.wbalance, VERY_EASY_TO_DODGE, VERY_HARD_TO_DODGE)
	var/speed_lead = GET_MOB_ATTRIBUTE_VALUE(user, STAT_SPEED) - GET_MOB_ATTRIBUTE_VALUE(src, STAT_SPEED)
	if(balance * speed_lead <= 0)
		return 0
	var/shift = floor(balance * speed_lead / 2)
	return balance > 0 ? -shift : shift

/// Moves us to target_turf, away from user's attack.
/mob/living/proc/try_dodge_to(mob/living/user, turf/target_turf)
	playsound(src, dodge_sound, 100, FALSE)
	throw_at(target_turf, 1, DODGE_THROW_SPEED, spin = FALSE)
	var/easily = GET_MOB_ATTRIBUTE_VALUE(src, STAT_SPEED) > 15 ? " easily" : ""
	visible_message(span_warning("<b>[src]</b>[easily] dodges [user]'s attack!"))

/**
 * Picks the least exposed tile to dodge to, at random among equals. A harmful one only when no clean one is free.
 * With a fixed eye, straight back comes first whenever it is clean.
 * @param mob/living/user The attacker
 * @return Valid turf or null
 */
/mob/living/proc/find_dodge_turf(mob/living/user)
	var/list/directions = calculate_dodge_directions(user)
	if(fixedeye)
		var/backward = REVERSE_DIR(dir)
		var/turf/turf_behind = get_step(src, backward)
		if((backward in directions) && is_valid_dodge_turf(turf_behind) && !get_dodge_harm(turf_behind))
			return turf_behind

	var/turf/safest_turf
	var/lowest_risk = INFINITY
	for(var/direction in shuffle(directions))
		var/turf/candidate = get_step(src, direction)
		if(!is_valid_dodge_turf(candidate))
			continue
		var/risk = get_dodge_risk(candidate, user)
		if(risk < lowest_risk)
			lowest_risk = risk
			safest_turf = candidate
	return safest_turf

/**
 * Calculate possible dodge directions based on relative positions
 * @param mob/living/user The attacker
 * @return List of directions to try dodging
 */
/mob/living/proc/calculate_dodge_directions(mob/living/user)
	var/list/dirry = GLOB.cardinals.Copy()
	var/dx = x - user.x
	var/dy = y - user.y

	if(abs(dx) < abs(dy))
		if(dy > 0)
			dirry -= SOUTH
		else
			dirry -= NORTH

	else
		if(dx > 0)
			dirry -= WEST
		else
			dirry -= EAST

	return dirry

#undef DODGE_THROW_SPEED
#undef DODGE_HARM_SCRATCH
#undef DODGE_HARM_BURN
#undef DODGE_HARM_HOLD
#undef DODGE_HARM_RISK
#undef DODGE_BUILDUP_RECOVERY
#undef DODGE_FAST_REFLEXES_BONUS
#undef DODGE_BEAST_WINDED_BUILDUP
