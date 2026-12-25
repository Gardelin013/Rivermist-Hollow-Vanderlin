#define SNEAK_ROLL_DIE 20
/// Sneaking skill points per +1 on the attacker's roll; legendary (60) gives +6.
#define SNEAK_SKILL_PER_BONUS 10

/// Stat value for a roll; mobs without attributes count as average.
/mob/living/proc/sneak_roll_stat(stat_path)
	var/value = GET_MOB_ATTRIBUTE_VALUE(src, stat_path)
	return isnull(value) ? 10 : value

/**
 * Opposed roll for a sneak attack: d20 + dexterity modifier + sneaking bonus against the target's d20 + perception modifier.
 * The target wins ties. An unconscious target cannot contest.
 * A lost roll puts the attacker on stealth cooldown, which also drops them out of sneak for the rest of the attack.
 */
/mob/living/proc/sneak_attack_roll(mob/living/target)
	if(target.stat != CONSCIOUS)
		return TRUE
	var/attacker_total = rand(1, SNEAK_ROLL_DIE) + stat_roll_modifier(sneak_roll_stat(STAT_DEXTERITY)) \
		+ floor(nulltozero(GET_MOB_SKILL_VALUE(src, /datum/attribute/skill/misc/sneaking)) / SNEAK_SKILL_PER_BONUS)
	var/defender_total = rand(1, SNEAK_ROLL_DIE) + stat_roll_modifier(target.sneak_roll_stat(STAT_PERCEPTION))
	if(attacker_total > defender_total)
		return TRUE
	to_chat(src, span_warning("[target] senses me at the last moment!"))
	to_chat(target, span_warning("I sense someone behind me at the last moment!"))
	apply_status_effect(/datum/status_effect/debuff/stealthcd)
	return FALSE

#undef SNEAK_ROLL_DIE
#undef SNEAK_SKILL_PER_BONUS
