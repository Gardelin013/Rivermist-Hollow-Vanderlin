// Danger: a horny mob fights armed or battle-ready people nearby before it takes or keeps a noncon target.

/// How far a hunter looks for danger, in tiles, within view.
#define HORNY_DANGER_RADIUS 7
/// How long one danger scan is reused before the next.
#define HORNY_DANGER_SCAN_INTERVAL (1 SECONDS)
/// How long a willing player who stands as danger stays open to normal combat.
#define HORNY_DANGER_HOSTILE_TIME (30 SECONDS)
/// Aggro kept above the board's threshold while the danger stands.
#define HORNY_DANGER_THREAT_MARGIN 10
#define BB_HORNY_DANGER_NEXT_SCAN "BB_horny_danger_next_scan"
#define BB_HORNY_DANGER_MOB "BB_horny_danger_mob"

/// TRUE for families that wait out danger; ambushers strike regardless.
/datum/targetting_datum/proc/waits_out_danger(mob/living/hunter)
	return TRUE

// Burrow tentacles, colony defenders and maneater vines ambush from the ground.
/datum/targetting_datum/basic/tentacle/ambusher/waits_out_danger(mob/living/hunter)
	return FALSE

/// TRUE when other holds a real weapon in a hand.
/proc/horny_ai_holds_weapon(mob/living/other)
	for(var/obj/item/held_item as anything in other.held_items)
		if(!held_item || (held_item.item_flags & (ABSTRACT | DROPDEL)))
			continue
		if(istype(held_item, /obj/item/weapon) || istype(held_item, /obj/item/gun))
			return TRUE
	return FALSE

/// TRUE when other could fight: conscious, standing, armed or in combat mode, and free, unyielding and not under a mob.
/proc/horny_ai_is_danger(mob/living/hunter, datum/targetting_datum/targetting_datum, mob/living/other)
	if(!isliving(other) || other == hunter || QDELETED(other))
		return FALSE
	// People only: beasts always stand in combat mode.
	if(!iscarbon(other) && !other.client)
		return FALSE
	if(other.stat != CONSCIOUS || other.body_position != STANDING_UP)
		return FALSE
	if(other.status_flags & GODMODE)
		return FALSE
	if(other.alpha <= 100 || other.rogue_sneaking || hunter.see_invisible < other.invisibility)
		return FALSE
	if(!other.cmode && !horny_ai_holds_weapon(other))
		return FALSE
	if(HAS_TRAIT(other, TRAIT_RESTRAINED) || is_handcuffed_human(other) || horny_target_gives_in(other))
		return FALSE
	if(other.has_status_effect(/datum/status_effect/defeat_knockout))
		return FALSE
	if(other.GetComponent(/datum/component/kidnap_captivity) || other.GetComponent(/datum/component/npc_in_distress))
		return FALSE
	var/mob/living/other_partner = targetting_datum.get_active_other_sex_participant(other, hunter)
	if(other_partner && !other_partner.client)
		return FALSE
	return !horny_ai_is_danger_ally(hunter, targetting_datum, other)

/// TRUE when other is the hunter's pack, ally or friend.
/proc/horny_ai_is_danger_ally(mob/living/hunter, datum/targetting_datum/targetting_datum, mob/living/other)
	var/list/friends = hunter.ai_controller?.blackboard[BB_FRIENDS_LIST]
	if(islist(friends) && (other in friends))
		return TRUE
	var/datum/targetting_datum/basic/basic_datum = targetting_datum
	if(istype(basic_datum))
		return basic_datum.faction_check(hunter, other)
	return hunter.ai_targeting_ally_check(other)

/// TRUE when other is danger now; spared is the target, and a free hunter spares anyone it could take.
/proc/horny_ai_counts_as_danger(datum/ai_controller/controller, datum/targetting_datum/targetting_datum, mob/living/other, mob/living/spared)
	if(!other || other == spared || QDELETED(other))
		return FALSE
	var/mob/living/hunter = controller.pawn
	if(other.z != hunter.z || get_dist(hunter, other) > HORNY_DANGER_RADIUS)
		return FALSE
	if(!spared && targetting_datum.can_horny(hunter, other))
		return FALSE
	return horny_ai_is_danger(hunter, targetting_datum, other)

/// The nearest danger in view that this hunter must deal with first, or null.
/proc/horny_ai_find_danger(datum/ai_controller/controller, mob/living/spared)
	var/mob/living/hunter = controller?.pawn
	var/datum/targetting_datum/targetting_datum = controller?.blackboard[BB_TARGETTING_DATUM]
	if(!isliving(hunter) || !targetting_datum || hunter.client || !isturf(hunter.loc))
		return null
	if(!targetting_datum.waits_out_danger(hunter))
		return null
	if(world.time < controller.blackboard[BB_HORNY_DANGER_NEXT_SCAN])
		var/mob/living/known_danger = controller.blackboard[BB_HORNY_DANGER_MOB]
		if(horny_ai_counts_as_danger(controller, targetting_datum, known_danger, spared))
			return known_danger
		return null
	controller.set_blackboard_key(BB_HORNY_DANGER_NEXT_SCAN, world.time + HORNY_DANGER_SCAN_INTERVAL)
	var/mob/living/nearest
	var/nearest_distance = INFINITY
	for(var/mob/living/other in hearers(HORNY_DANGER_RADIUS, hunter))
		if(!horny_ai_counts_as_danger(controller, targetting_datum, other, spared))
			continue
		var/distance = get_dist(hunter, other)
		if(distance < nearest_distance)
			nearest = other
			nearest_distance = distance
	if(nearest)
		controller.set_blackboard_key(BB_HORNY_DANGER_MOB, nearest)
	else
		controller.clear_blackboard_key(BB_HORNY_DANGER_MOB)
	return nearest

/// Drops the last danger scan, so the next check looks again.
/proc/horny_ai_forget_danger(datum/ai_controller/controller)
	controller?.clear_blackboard_key(BB_HORNY_DANGER_NEXT_SCAN)
	controller?.clear_blackboard_key(BB_HORNY_DANGER_MOB)

/// TRUE while a danger seen earlier still stands.
/proc/horny_ai_knows_danger(datum/ai_controller/controller)
	return !isnull(controller?.blackboard[BB_HORNY_DANGER_MOB])

/// Puts the hunter's normal combat on danger. TRUE when its combat can reach them.
/proc/horny_ai_engage_danger(datum/ai_controller/controller, mob/living/danger)
	var/mob/living/hunter = controller.pawn
	var/datum/targetting_datum/targetting_datum = controller.blackboard[BB_TARGETTING_DATUM]
	// A willing player is never a combat target unless marked hostile.
	if(targetting_datum.is_selected_horny_target(hunter, danger))
		targetting_datum.set_horny_target_hostile(hunter, danger, HORNY_DANGER_HOSTILE_TIME)
	if(!targetting_datum.can_engage_target(hunter, danger))
		return FALSE
	var/datum/component/ai_aggro_system/aggro = hunter.GetComponent(/datum/component/ai_aggro_system)
	if(aggro)
		var/needed = (controller.blackboard[BB_THREAT_THRESHOLD] || aggro.default_threat_threshold) + HORNY_DANGER_THREAT_MARGIN
		aggro.add_threat_to_mob_capped(danger, needed, needed)
	else
		controller.set_blackboard_key(BB_HIGHEST_THREAT_MOB, danger)
	var/atom/current_target = controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target) || !targetting_datum.can_engage_target(hunter, current_target))
		controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, danger)
	return TRUE

/// Finds danger and turns the hunter on it. TRUE when the hunter must leave noncon targets be.
/proc/horny_ai_handle_danger(datum/ai_controller/controller, mob/living/spared)
	var/mob/living/danger = horny_ai_find_danger(controller, spared)
	if(!danger)
		return FALSE
	horny_ai_engage_danger(controller, danger)
	return TRUE

/// While the hunt rests after danger broke it off, keeps the fight on that danger as long as it stands.
/proc/horny_ai_keep_fighting_danger(datum/ai_controller/controller)
	if(!horny_ai_knows_danger(controller))
		return FALSE
	return horny_ai_handle_danger(controller, controller.blackboard[BB_BASIC_MOB_CURRENT_HORNY_TARGET])

#undef HORNY_DANGER_RADIUS
#undef HORNY_DANGER_SCAN_INTERVAL
#undef HORNY_DANGER_HOSTILE_TIME
#undef HORNY_DANGER_THREAT_MARGIN
#undef BB_HORNY_DANGER_NEXT_SCAN
#undef BB_HORNY_DANGER_MOB
