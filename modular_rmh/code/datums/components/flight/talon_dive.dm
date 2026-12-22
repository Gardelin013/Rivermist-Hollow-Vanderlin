/// Tiles aside from the flier at which a dive can still land.
#define DIVE_RANGE 3
/// Warning everyone gets before the flier drops.
#define DIVE_WARNING (1 SECONDS)
#define DIVE_COOLDOWN (15 SECONDS)
/// Wait after a dive that never left the air.
#define DIVE_ABORTED_COOLDOWN (3 SECONDS)
#define DIVE_STAMINA 25
/// A dive from one level up, compared with an ordinary talon slash.
#define DIVE_DAMAGE_FACTOR 2
/// Added to that factor for each further level fallen, up to DIVE_MAX_LEVELS.
#define DIVE_LEVEL_FACTOR 0.5
#define DIVE_MAX_LEVELS 3
#define DIVE_VICTIM_KNOCKDOWN (2 SECONDS)
#define DIVE_CRASH_KNOCKDOWN (3 SECONDS)

/obj/item/organ/wings/flight
	/// The dive that comes with talons; kept between flights so its cooldown lasts.
	var/datum/action/cooldown/talon_dive/dive

/obj/item/organ/wings/flight/Destroy()
	QDEL_NULL(dive)
	return ..()

/// A harpy drops on someone below, talons first. A parry turns her aside; dodged or met with a raised guard, she crashes.
/datum/action/cooldown/talon_dive
	name = "Talon Dive"
	desc = "Rise at least one level, then middle-click someone on the ground below, up to three tiles away, to drop on them talons first. They get a moment of warning. A parry turns me aside, but if they dodge I crash, and if someone waits on guard with a long weapon I land on its point."
	button_icon_state = "blade_burst"
	check_flags = AB_CHECK_CONSCIOUS
	click_to_activate = TRUE
	retrigger_after_cooldown = FALSE
	cooldown_time = DIVE_COOLDOWN

/datum/action/cooldown/talon_dive/Activate(atom/target)
	var/mob/living/carbon/flier = owner
	var/mob/living/prey = find_prey(target)
	var/refusal = get_refusal(flier, prey)
	if(refusal)
		flier.balloon_alert(flier, refusal)
		return FALSE
	INVOKE_ASYNC(src, PROC_REF(dive), flier, prey)
	return TRUE

/// Clicks on anything seen through open air land on the air itself, so look for people on the ground beneath it.
/datum/action/cooldown/talon_dive/proc/find_prey(atom/target)
	if(isliving(target) && target != owner)
		return target
	var/turf/clicked = get_turf(target)
	for(var/mob/living/candidate in clicked?.get_ground_below())
		if(candidate != owner && candidate.stat != DEAD && candidate.invisibility <= owner.see_invisible && !candidate.rogue_sneaking)
			return candidate

/// Why this dive can't happen, as a short alert; null when it can.
/datum/action/cooldown/talon_dive/proc/get_refusal(mob/living/carbon/flier, mob/living/prey)
	if(QDELETED(prey) || prey == flier || prey.stat == DEAD || !isturf(prey.loc))
		return "nobody there!"
	var/datum/component/flight/winged/flight = flier.GetComponent(/datum/component/flight/winged)
	if(!flight || flight.perched || !HAS_TRAIT(flier, TRAIT_TALON_GRIP))
		return "not flying!"
	if(HAS_TRAIT(flier, TRAIT_PACIFISM) || flier.spares_ally(prey))
		return "I don't want to hurt them!"
	if(flight.is_laden())
		return "not while carrying someone!"
	if(!length(flier.get_empty_held_indexes()))
		return "my talons are full!"
	if(flier.stamina + DIVE_STAMINA >= flier.maximum_stamina)
		return "too tired!"
	if(!get_drop(flier, prey))
		var/turf/here = flier.loc
		return prey.z == flier.z && here.holds_flier() ? "too low to dive!" : "can't reach them!"

/// How many levels of open air lie between them, or 0 when the way down is blocked.
/datum/action/cooldown/talon_dive/proc/get_drop(mob/living/flier, mob/living/prey)
	var/turf/air = prey.loc
	if(isopenspace(air) && !air.holds_flier() || !isturf(flier.loc))
		return 0
	. = 0
	while(TRUE)
		air = GET_TURF_ABOVE(air)
		if(!isopenspace(air) || air.holds_flier())
			return 0
		.++
		if(air.z == flier.z)
			break
	if(air != flier.loc && !(air in dview(DIVE_RANGE, flier.loc)))
		return 0

/datum/action/cooldown/talon_dive/proc/dive(mob/living/carbon/flier, mob/living/prey)
	var/datum/component/flight/winged/flight = flier.GetComponent(/datum/component/flight/winged)
	flier.face_atom(prey)
	flier.visible_message(span_warning("[flier] folds [flier.p_their()] wings and tips forward!"), span_notice("I fold my wings and fix my eyes on [prey]."))
	prey.visible_message(span_danger("The air shrieks as something dives at [prey]!"), span_userdanger("The air shrieks above me. Something is diving at me!"))
	playsound(prey, 'sound/mobs/wingflap.ogg', 100, TRUE)
	flight.shadow?.set_looming(TRUE)
	var/committed = do_after(flier, DIVE_WARNING, flier, extra_checks = CALLBACK(src, PROC_REF(can_continue), flier, prey))
	if(QDELETED(src) || QDELETED(flier))
		return
	if(!QDELETED(flight))
		flight.shadow?.set_looming(FALSE)
	if(!committed || QDELETED(flight))
		StartCooldown(DIVE_ABORTED_COOLDOWN)
		return
	StartCooldown()
	flier.adjust_stamina(DIVE_STAMINA)
	strike(flier, prey, get_drop(flier, prey), flight)

/datum/action/cooldown/talon_dive/proc/can_continue(mob/living/carbon/flier, mob/living/prey)
	return !get_refusal(flier, prey)

/// The drop itself and how it is met.
/datum/action/cooldown/talon_dive/proc/strike(mob/living/carbon/flier, mob/living/prey, levels, datum/component/flight/winged/flight)
	var/turf/landing = get_landing(flier, prey)
	flight.descending = TRUE
	flier.forceMove(landing)
	flight.descending = FALSE
	flier.face_atom(prey)
	var/settled_height = flier.pixel_z
	flier.pixel_z += 128
	animate(flier, pixel_z = settled_height, time = 0.2 SECONDS, easing = QUAD_EASING|EASE_IN, flags = ANIMATION_PARALLEL)

	var/mob/living/guard = prey.find_guard_against_dive(flier)
	if(guard)
		guard.impale_diver(flier, levels)
		crash(flier)
		return
	if(prey.has_status_effect(/datum/status_effect/buff/clash))
		prey.process_clash(flier)
		crash(flier)
		return
	// Whatever attack the flier has selected, a dive is made with the talons.
	var/datum/intent/unarmed/punch/talons = new(flier)
	var/defense = prey.checkmiss(flier) ? DEFENSE_DODGE : prey.checkdefense(talons, flier)
	// Almost any trained fighter parries a first blow, and a dive is only one. So a parry spoils it without punishing it.
	if(defense & DEFENSE_PARRY)
		flier.visible_message(span_warning("[prey] beats the talons aside and [flier] sweeps past!"), span_warning("[prey] beats my talons aside and I sweep past!"))
	else if(defense)
		flier.visible_message(span_danger("[flier] misses [prey] and slams into the ground!"), span_userdanger("I miss [prey] and slam into the ground!"))
		crash(flier)
	else
		rake(flier, prey, talons, levels)
	qdel(talons)

/// A tile beside the prey on the side the flier comes from, or the prey's own when that one is taken.
/datum/action/cooldown/talon_dive/proc/get_landing(mob/living/flier, mob/living/prey)
	var/approach = get_dir(prey, flier) || turn(flier.dir, 180)
	var/turf/beside = get_step(prey, approach)
	if(beside?.holds_flier() && beside.Adjacent(prey) && !beside.is_blocked_turf())
		return beside
	return prey.loc

/datum/action/cooldown/talon_dive/proc/rake(mob/living/carbon/flier, mob/living/prey, datum/intent/unarmed/punch/talons, levels)
	var/factor = DIVE_DAMAGE_FACTOR + (min(levels, DIVE_MAX_LEVELS) - 1) * DIVE_LEVEL_FACTOR
	var/damage = flier.get_punch_dmg() * factor
	var/zone = accuracy_check(flier.zone_selected, flier, prey, /datum/attribute/skill/combat/unarmed, talons)
	var/obj/item/bodypart/struck
	if(iscarbon(prey))
		var/mob/living/carbon/victim = prey
		struck = victim.get_bodypart(check_zone(zone)) || victim.get_bodypart(BODY_ZONE_CHEST)
	var/armor = prey.run_armor_check(zone, talons.item_damage_type, damage = damage, blade_dulling = talons.blade_class, attacker = flier, used_intent = talons)
	prey.set_damage_attack_context(flier)
	flier.do_attack_animation(prey, visual_effect_icon = talons.animname, used_item = FALSE, atom_bounce = TRUE)
	var/dealt = prey.apply_damage(damage, BRUTE, struck, armor, skip_dtype = TRUE)
	prey.clear_damage_attack_context()
	if(dealt)
		if(struck)
			struck.bodypart_attacked_by(talons.blade_class, dealt, flier, zone, crit_message = TRUE, pre_applied = TRUE)
		else
			prey.simple_woundcritroll(talons.blade_class, dealt, flier, prey.simple_limb_hit(zone))
	playsound(prey, talons.hitsound, 100, TRUE)
	prey.visible_message(span_danger("[flier] drops out of the sky and [pick(talons.attack_verb)] [prey]!"), span_userdanger("[flier] drops out of the sky and [pick(talons.attack_verb)] me!"))
	log_combat(flier, prey, "dived at")
	if(prey.mob_size <= MOB_SIZE_HUMAN)
		prey.Knockdown(DIVE_VICTIM_KNOCKDOWN)

/datum/action/cooldown/talon_dive/proc/crash(mob/living/carbon/flier)
	if(QDELETED(flier))
		return
	playsound(flier, 'sound/foley/zfall.ogg', 100, FALSE)
	flier.knock_out_of_air()
	flier.Knockdown(DIVE_CRASH_KNOCKDOWN)

#undef DIVE_RANGE
#undef DIVE_WARNING
#undef DIVE_COOLDOWN
#undef DIVE_ABORTED_COOLDOWN
#undef DIVE_STAMINA
#undef DIVE_DAMAGE_FACTOR
#undef DIVE_LEVEL_FACTOR
#undef DIVE_MAX_LEVELS
#undef DIVE_VICTIM_KNOCKDOWN
#undef DIVE_CRASH_KNOCKDOWN
