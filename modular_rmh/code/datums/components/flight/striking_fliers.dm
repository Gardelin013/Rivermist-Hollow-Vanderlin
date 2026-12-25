/// Reach a weapon needs to strike someone one level up.
#define OVERHEAD_REACH 2
/// Percent chance that a hook drags down a flier as strong as the attacker.
#define HOOK_CHANCE 50
/// Change of that chance for each point of Strength between them.
#define HOOK_CHANCE_PER_STRENGTH 5
#define HOOK_CHANCE_MIN 20
#define HOOK_CHANCE_MAX 85
/// How much harder a weapon hits someone who dives onto it, and what each further level of the fall adds.
#define IMPALE_FACTOR 1.5
#define IMPALE_LEVEL_FACTOR 0.25
#define IMPALE_MAX_LEVELS 3

// Striking upward

/// Whether an attack with this much reach can hit something one level up.
/atom/movable/proc/can_reach_overhead(atom/target, reach)
	return FALSE

/// Fliers straight overhead or one tile aside, with nothing but open air beneath them.
/mob/living/can_reach_overhead(atom/target, reach)
	if(reach < OVERHEAD_REACH || !isliving(target) || !isturf(loc))
		return FALSE
	var/mob/living/flier = target
	var/turf/air = flier.loc
	if(!(flier.movement_type & FLYING) || !isopenspace(air) || air.holds_flier())
		return FALSE
	var/turf/below = GET_TURF_BELOW(air)
	return below && (below == loc || below.Adjacent(src))

// Guarding against the sky

/// Everyone with a raised guard; those with a long weapon also watch the sky.
GLOBAL_LIST_EMPTY(raised_guards)

/datum/status_effect/buff/clash/on_apply()
	. = ..()
	if(.)
		GLOB.raised_guards |= owner

/datum/status_effect/buff/clash/on_remove()
	GLOB.raised_guards -= owner
	return ..()

/atom/movable/screen/alert/status_effect/buff/clash
	desc = span_notice("I am on guard, and ready to clash. If I am hit, I will successfully defend. Attacking will make me lose my focus. With a long weapon I also strike at a hostile flier overhead, and skewer whoever dives at me or someone beside me.")

/// Whether this mob is on guard with an attack long enough to use against the sky.
/mob/living/proc/guards_against_sky()
	return used_intent?.reach >= OVERHEAD_REACH && get_active_held_item() && has_status_effect(/datum/status_effect/buff/clash)

/// Lets the first guard below strike at us as we fly over. People who are not out for a fight are left alone.
/mob/living/proc/provoke_guards_below()
	if(!length(GLOB.raised_guards) || (ishuman(src) && !cmode))
		return
	for(var/mob/living/guard as anything in GLOB.raised_guards)
		if(!guard.guards_against_sky() || !guard.can_reach_overhead(src, guard.used_intent.reach) || guard.spares_ally(src))
			continue
		INVOKE_ASYNC(guard, PROC_REF(strike_from_guard), src)
		return

/mob/living/proc/strike_from_guard(mob/living/flier)
	var/obj/item/weapon = get_active_held_item()
	remove_status_effect(/datum/status_effect/buff/clash)
	face_atom(flier)
	visible_message(span_danger("[src] drives [weapon] up at [flier]!"), span_notice("I drive [weapon] up at [flier]!"))
	weapon.melee_attack_chain(src, flier, list())

/// Whoever stands ready to meet a dive at us: ourselves first, then someone beside us.
/mob/living/proc/find_guard_against_dive(mob/living/diver)
	if(guards_against_sky())
		return src
	for(var/mob/living/guard as anything in GLOB.raised_guards)
		if(guard != diver && guard.guards_against_sky() && guard.Adjacent(src) && !guard.spares_ally(diver))
			return guard

/// The diver's own fall drives the weapon in. Nothing dodges or parries that.
/mob/living/proc/impale_diver(mob/living/diver, levels)
	var/obj/item/weapon = get_active_held_item()
	remove_status_effect(/datum/status_effect/buff/clash)
	face_atom(diver)
	visible_message(span_suicide("[diver] dives straight onto [src]'s [weapon.name]!"), span_suicide("[diver] dives straight onto my [weapon.name]!"))
	var/usual_force = weapon.force
	weapon.force *= IMPALE_FACTOR + (min(levels, IMPALE_MAX_LEVELS) - 1) * IMPALE_LEVEL_FACTOR
	diver.set_damage_attack_context(src)
	diver.attacked_by(weapon, src)
	diver.clear_damage_attack_context()
	weapon.force = usual_force
	playsound(diver, pick(used_intent.hitsound), 100, FALSE)
	log_combat(src, diver, "impaled", weapon.name)

// Hooking

/// A cut or lash with this weapon can drag a flier out of the air.
/obj/item/weapon/var/hooks_fliers = FALSE

/obj/item/weapon/polearm/halberd
	hooks_fliers = TRUE

/obj/item/weapon/polearm/halberd/bardiche
	hooks_fliers = FALSE

/obj/item/weapon/polearm/spear/billhook
	hooks_fliers = TRUE

/obj/item/weapon/whip
	hooks_fliers = TRUE

/obj/item/weapon/whip/cane
	hooks_fliers = FALSE

/obj/item/weapon/examine(mob/user)
	. = ..()
	if(hooks_fliers)
		. += span_info("A cut or lash with it can drag a flier out of the air.")

/// Called after a hit that got through. TRUE when the target was pulled down.
/obj/item/proc/try_hook_flier(mob/living/flier, mob/living/user)
	return FALSE

/obj/item/weapon/try_hook_flier(mob/living/flier, mob/living/user)
	if(!hooks_fliers || !flier.is_winging())
		return FALSE
	var/blade_class = user.used_intent?.blade_class
	if(blade_class != BCLASS_CUT && blade_class != BCLASS_LASHING)
		return FALSE
	if(!prob(get_hook_chance(flier, user)))
		return FALSE
	flier.knock_out_of_air()
	flier.visible_message(
		span_danger("[user] hooks [flier] with [src] and drags [flier.p_them()] out of the air!"),
		span_userdanger("[user] hooks me with [src] and drags me out of the air!"),
	)
	return TRUE

/obj/item/weapon/proc/get_hook_chance(mob/living/flier, mob/living/user)
	var/advantage = GET_MOB_ATTRIBUTE_VALUE(user, STAT_STRENGTH) - GET_MOB_ATTRIBUTE_VALUE(flier, STAT_STRENGTH)
	return clamp(HOOK_CHANCE + advantage * HOOK_CHANCE_PER_STRENGTH, HOOK_CHANCE_MIN, HOOK_CHANCE_MAX)

/// Flying, or perched in the middle of a flight, by their own means.
/mob/living/proc/is_winging()
	return !!GetComponent(/datum/component/flight)

/mob/living/simple_animal/mothbug/is_winging()
	return flying

/// Throws a flier out of the air and off their feet.
/mob/living/proc/knock_out_of_air()
	var/datum/component/flight/flight = GetComponent(/datum/component/flight)
	flight?.end_flight()
	Knockdown(2 SECONDS)

/mob/living/simple_animal/mothbug/knock_out_of_air()
	fall_mothbug()
	return ..()

#undef OVERHEAD_REACH
#undef HOOK_CHANCE
#undef HOOK_CHANCE_PER_STRENGTH
#undef HOOK_CHANCE_MIN
#undef HOOK_CHANCE_MAX
#undef IMPALE_FACTOR
#undef IMPALE_LEVEL_FACTOR
#undef IMPALE_MAX_LEVELS
