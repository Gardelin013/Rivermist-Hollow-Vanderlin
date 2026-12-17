/// One unit of prep work on a held or floored target. Singletons owned by a family profile; keep no mob refs.
/datum/horny_prep_step

/// TRUE when the step has work to do right now.
/datum/horny_prep_step/proc/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	return FALSE

/// Does the work. TRUE when it acted, so the hunt pauses a beat before the next step.
/datum/horny_prep_step/proc/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	return FALSE

/// A held weapon comes loose before anything else.
/datum/horny_prep_step/disarm

/datum/horny_prep_step/disarm/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	return hunter.Adjacent(target) && mob_has_ai_disarmable_held_item(target)

/datum/horny_prep_step/disarm/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	return horny_disarm_target(hunter, target)

/// A handed hunter whose own clothes block every act pulls them off first.
/datum/horny_prep_step/undress_self

/datum/horny_prep_step/undress_self/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(has_valid_act || !ishuman(hunter))
		return FALSE
	return !isnull(horny_pick_strip_target(hunter, hunter, FALSE))

/datum/horny_prep_step/undress_self/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	return horny_strip_target(hunter, hunter, 8 DECISECONDS, include_mouth_cover = FALSE)

/// Pulls off what blocks the acts: the first blocker always, then when nothing fits, or on a whim.
/datum/horny_prep_step/strip

/datum/horny_prep_step/strip/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(!hunter.Adjacent(target))
		return FALSE
	var/needs = horny_strip_needs(hunter, target)
	if(!horny_pick_strip_target(hunter, target, (needs & HORNY_STRIP_MOUTH), (needs & HORNY_STRIP_GROIN)))
		return FALSE
	if(!controller.blackboard[BB_HORNY_INITIAL_STRIP_DONE])
		return TRUE
	return !has_valid_act || prob(profile.extra_strip_chance)

/datum/horny_prep_step/strip/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	var/delay = rand(profile.strip_delay_min, profile.strip_delay_max) DECISECONDS
	var/needs = horny_strip_needs(hunter, target)
	. = horny_strip_target(hunter, target, delay, profile.strip_damage_chance, profile.strip_damage_ratio, (needs & HORNY_STRIP_MOUTH), (needs & HORNY_STRIP_GROIN))
	// Only a piece that came off counts; a broken tug keeps the first strip owed.
	if(isitem(.))
		controller.set_blackboard_key(BB_HORNY_INITIAL_STRIP_DONE, TRUE)

/// Ties the wrists of a floored, empty-handed target with the family's restraint.
/datum/horny_prep_step/bind

/datum/horny_prep_step/bind/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(!profile.restraint_type)
		return FALSE
	if(target.body_position != LYING_DOWN || target.get_active_held_item())
		return FALSE
	if(!hunter.Adjacent(target) || target.get_num_arms(TRUE) <= 1 || target.handcuffed)
		return FALSE
	return TRUE

/datum/horny_prep_step/bind/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	var/list/lines = profile.get_bind_lines(hunter, target)
	target.felt_visible_message(span_danger(lines["start"]), span_userdanger(lines["start_target"]), span_hear(lines["start_hear"]))
	if(!do_after(hunter, 1 SECONDS, target))
		return TRUE
	if(QDELETED(target) || !hunter.Adjacent(target) || target.handcuffed || target.body_position != LYING_DOWN)
		return TRUE

	var/obj/item/rope/restraints = new profile.restraint_type
	if(restraints.apply_cuffs(target, hunter))
		target.felt_visible_message(span_danger(lines["done"]), span_userdanger(lines["done_target"]), span_hear(lines["done_hear"]))
		return TRUE
	qdel(restraints)
	return TRUE

// --- Spider silk --------------------------------------------------------------------------------

/// Holds REF() of the last target this hunter hobbled, so it hobbles each target once.
#define BB_HORNY_SILK_HOBBLED "BB_horny_silk_hobbled"
/// How long a spider works one piece of silk onto its prey.
#define HORNY_SILK_WIND_TIME (2 SECONDS)

/// TRUE when the hunter has the target close and pinned or floored, ready for silk.
/proc/horny_silk_can_reach(mob/living/hunter, mob/living/carbon/human/target)
	if(!hunter.Adjacent(target))
		return FALSE
	if(target.body_position == LYING_DOWN)
		return TRUE
	return target.pulledby == hunter && hunter.grab_state >= GRAB_AGGRESSIVE

/// The spider winds one piece; turning or shifting a grip must not break it. TRUE when it finished.
/proc/horny_silk_wind(mob/living/hunter, mob/living/carbon/human/target)
	if(!do_after(hunter, HORNY_SILK_WIND_TIME, target, IGNORE_USER_DIR_CHANGE | IGNORE_HELD_ITEM))
		return FALSE
	return !QDELETED(target) && horny_silk_can_reach(hunter, target)

/// Packs silk into a free mouth; a beespider's is honey-sweet.
/datum/horny_prep_step/silk_gag

/datum/horny_prep_step/silk_gag/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(target.wear_mask || !target.get_bodypart(BODY_ZONE_HEAD) || !target.has_mouth() || target.mouth_blocked)
		return FALSE
	return horny_silk_can_reach(hunter, target) && prob(50)

/datum/horny_prep_step/silk_gag/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(!horny_silk_wind(hunter, target) || target.wear_mask)
		return TRUE
	var/obj/item/clothing/face/bdsm_gag/silk/gag = new(get_turf(target))
	gag.honeyed = spider_spins_honeyed_silk(hunter)
	if(!target.equip_to_slot_if_possible(gag, ITEM_SLOT_MASK, qdel_on_fail = TRUE, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		return TRUE
	var/felt_line = gag.honeyed ? "[hunter] packs honeyed silk into my mouth." : "[hunter] packs silk into my mouth."
	target.felt_visible_message(span_danger("[hunter] packs silk into [target]'s mouth."), span_userdanger(felt_line), span_hear("I hear a muffled cry."))
	return TRUE

/// Winds silk over the eyes; it sits on the head, so a gag can share the face.
/datum/horny_prep_step/silk_blindfold

/datum/horny_prep_step/silk_blindfold/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(target.head || !target.get_bodypart(BODY_ZONE_HEAD) || istype(target.wear_mask, /obj/item/clothing/face/blindfold))
		return FALSE
	return horny_silk_can_reach(hunter, target) && prob(50)

/datum/horny_prep_step/silk_blindfold/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(!horny_silk_wind(hunter, target) || target.head)
		return TRUE
	var/obj/item/clothing/face/blindfold/silk/blindfold = new(get_turf(target))
	if(!target.equip_to_slot_if_possible(blindfold, ITEM_SLOT_HEAD, qdel_on_fail = TRUE, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		return TRUE
	target.felt_visible_message(span_danger("[hunter] winds silk over [target]'s eyes."), span_userdanger("[hunter] winds silk over my eyes."), span_hear("I hear silk stretching."))
	return TRUE

/// Once the wrists are bound, winds the thighs open so the target cannot stand; once per target.
/datum/horny_prep_step/silk_hobble

/datum/horny_prep_step/silk_hobble/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(!target.handcuffed || target.get_num_legs(FALSE) < 2 || is_spider_silk_item(target.legwear_socks))
		return FALSE
	if(controller.blackboard[BB_HORNY_SILK_HOBBLED] == REF(target))
		return FALSE
	return horny_silk_can_reach(hunter, target)

/datum/horny_prep_step/silk_hobble/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(!horny_silk_wind(hunter, target) || !target.handcuffed)
		return TRUE
	// A finished winding spends the step, so stuck stockings cannot loop it forever.
	controller.set_blackboard_key(BB_HORNY_SILK_HOBBLED, REF(target))
	// Stockings come off first; the silk winds onto bare thighs.
	var/obj/item/clothing/legwears/stockings = target.legwear_socks
	if(stockings)
		var/stockings_name = stockings.name
		if(is_spider_silk_item(stockings) || !target.dropItemToGround(stockings))
			return TRUE
		target.felt_visible_message(span_danger("[hunter] pulls [target]'s [stockings_name] off [target.p_their()] legs."), span_userdanger("[hunter] pulls my [stockings_name] off my legs."))
	var/obj/item/clothing/legwears/silk_hobble/hobble = new(get_turf(target))
	if(!target.equip_to_slot_if_possible(hobble, ITEM_SLOT_SOCKS, qdel_on_fail = TRUE, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		return TRUE
	target.felt_visible_message(span_danger("[hunter] binds [target]'s thighs apart with silk."), span_userdanger("[hunter] binds my thighs apart with silk."), span_hear("I hear silk pulling tight."))
	return TRUE

// --- Stone and water -----------------------------------------------------------------------------

/// Holds REF() of the last target this hunter entombed, so it entombs each target once.
#define BB_HORNY_ENTOMBED "BB_horny_entombed"
/// How long the stone holds a target's legs.
#define HORNY_ENTOMB_TIME (8 SECONDS)

/// An earthen hunter presses a floored target's legs into the ground and lets stone close over them; once per target.
/datum/horny_prep_step/entomb

/datum/horny_prep_step/entomb/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(target.body_position != LYING_DOWN || !hunter.Adjacent(target) || target.get_num_legs(FALSE) < 1)
		return FALSE
	if(!isturf(target.loc) || istype(target.loc, /turf/open/water))
		return FALSE
	return controller.blackboard[BB_HORNY_ENTOMBED] != REF(target)

/datum/horny_prep_step/entomb/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	controller.set_blackboard_key(BB_HORNY_ENTOMBED, REF(target))
	horny_jolt(hunter, target)
	target.Immobilize(HORNY_ENTOMB_TIME)
	target.felt_visible_message(span_danger(profile.get_entomb_message(hunter, target)), span_userdanger(profile.get_entomb_message(hunter, target, TRUE)), span_hear("I hear stone grinding shut."))
	return TRUE

#undef HORNY_ENTOMB_TIME

/// Holds REF() of the last target this hunter dragged to water, so it drags each target once.
#define BB_HORNY_WATER_DRAGGED "BB_horny_water_dragged"
/// Steps taken on the current drag.
#define BB_HORNY_WATER_DRAG_STEPS "BB_horny_water_drag_steps"
/// How far a hunter looks for water to drag its prey into.
#define HORNY_WATER_DRAG_RANGE 5
/// Steps after which the drag ends wherever it got to.
#define HORNY_WATER_DRAG_MAX_STEPS 8

/// Closest water turf to the target within the drag range, or null.
/proc/horny_nearest_water(mob/living/target)
	var/turf/start = get_turf(target)
	if(!start)
		return null
	var/turf/open/water/best
	var/best_distance
	for(var/turf/open/water/water in range(HORNY_WATER_DRAG_RANGE, start))
		var/distance = get_dist(start, water)
		if(!best || distance < best_distance)
			best = water
			best_distance = distance
	return best

/// A deep one hauls its held prey a step at a time toward water before it takes it; once per target.
/datum/horny_prep_step/drag_to_water

/datum/horny_prep_step/drag_to_water/can_run(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	if(controller.blackboard[BB_HORNY_WATER_DRAGGED] == REF(target))
		return FALSE
	if(target.pulledby != hunter || !hunter.Adjacent(target) || target.buckled)
		return FALSE
	if(istype(target.loc, /turf/open/water))
		return FALSE
	return !isnull(horny_nearest_water(target))

/datum/horny_prep_step/drag_to_water/perform_step(datum/ai_controller/controller, mob/living/hunter, mob/living/carbon/human/target, datum/horny_family_profile/profile, has_valid_act)
	var/steps = (controller.blackboard[BB_HORNY_WATER_DRAG_STEPS] || 0) + 1
	var/turf/water = horny_nearest_water(target)
	// The hunter walks and the hold drags the prey along; a blocked step ends the drag where it is.
	if(!water || steps > HORNY_WATER_DRAG_MAX_STEPS || !step_towards(hunter, water))
		controller.set_blackboard_key(BB_HORNY_WATER_DRAGGED, REF(target))
		controller.clear_blackboard_key(BB_HORNY_WATER_DRAG_STEPS)
		return FALSE
	controller.set_blackboard_key(BB_HORNY_WATER_DRAG_STEPS, steps)
	if(steps == 1 || prob(40))
		target.felt_visible_message(span_danger(profile.get_drag_to_water_message(hunter, target)), span_userdanger(profile.get_drag_to_water_message(hunter, target, TRUE)), span_hear("I hear something heavy dragged across the ground."))
	if(istype(target.loc, /turf/open/water))
		controller.set_blackboard_key(BB_HORNY_WATER_DRAGGED, REF(target))
		controller.clear_blackboard_key(BB_HORNY_WATER_DRAG_STEPS)
	return TRUE

#undef HORNY_WATER_DRAG_RANGE
#undef HORNY_WATER_DRAG_MAX_STEPS

// --- Shared helpers ------------------------------------------------------------------------------

/proc/get_horny_disarm_intent()
	var/static/datum/intent/unarmed/shove/disarm_intent = new()
	return disarm_intent

/// One disarm attempt with the shove intent. TRUE whenever an attempt was made.
/proc/horny_disarm_target(mob/living/hunter, mob/living/carbon/human/target)
	if(!target.Adjacent(hunter) || !mob_has_ai_disarmable_held_item(target))
		return FALSE
	var/datum/intent/disarm_intent = get_horny_disarm_intent()
	var/datum/intent/cached_intent = hunter.used_intent
	hunter.used_intent = disarm_intent
	var/defended = target.checkdefense(disarm_intent, hunter)
	hunter.used_intent = cached_intent
	if(defended)
		return TRUE

	var/handed = iscarbon(hunter)
	if(!prob(30))
		if(handed)
			target.felt_visible_message(span_danger("[hunter] lunges for [target]'s weapon, but can't wrench it free!"), \
				span_userdanger("[hunter] lunges for my weapon, but I keep hold of it!"), span_hear("I hear a struggle over a weapon!"), COMBAT_MESSAGE_RANGE)
		else
			target.felt_visible_message(span_danger("[hunter] swats at [target]'s hands, but fails to disarm them!"), \
				span_userdanger("[hunter] swats at my hands, but I keep hold of my weapon!"), span_hear("I hear a rough struggle over a weapon!"), COMBAT_MESSAGE_RANGE)
		return TRUE

	var/disarmed_anything = FALSE
	for(var/obj/item/held_item as anything in target.held_items)
		if(!is_ai_disarmable_held_item(held_item))
			continue
		if(target.dropItemToGround(held_item, force = FALSE, silent = FALSE))
			disarmed_anything = TRUE
	if(!disarmed_anything)
		return TRUE
	target.Stun(5)
	target.felt_visible_message(span_danger("[hunter] [handed ? "wrenches" : "bats"] [target]'s weapon out of [target.p_their()] hands!"), \
		span_userdanger("[hunter] disarms me!"), span_hear("I hear a weapon clatter to the ground."), COMBAT_MESSAGE_RANGE)
	return TRUE

/proc/horny_add_strip_choice(list/choices, mob/living/hunter, mob/living/carbon/human/target, obj/item/item, weight)
	if(!item || weight <= 0)
		return
	if(item.loc != target || !item.canStrip(hunter, target))
		return
	var/current_weight = choices[item]
	if(isnull(current_weight))
		current_weight = 0
	choices[item] = max(current_weight, weight)

/// HORNY_STRIP_* flags for one act type: the target's mouth, or the target's groin.
/proc/horny_act_strip_needs(act_type)
	var/datum/sex_action/act = act_type
	var/hole = initial(act.hole_id)
	if(hole == BODY_ZONE_PRECISE_MOUTH)
		return HORNY_STRIP_MOUTH
	if(hole == ORGAN_SLOT_VAGINA || hole == ORGAN_SLOT_ANUS)
		return HORNY_STRIP_GROIN
	var/target_slot = initial(act.scene_target_slot)
	if(target_slot == ORGAN_SLOT_PENIS || target_slot == ORGAN_SLOT_VAGINA || target_slot == ORGAN_SLOT_ANUS)
		return HORNY_STRIP_GROIN
	// The tentacle jerk names no slot but strokes the target's cock.
	if(ispath(act_type, /datum/sex_action/tentacle_jerk))
		return HORNY_STRIP_GROIN
	return NONE

/// HORNY_STRIP_* flags for every act the hunter's family could use on the target now.
/proc/horny_strip_needs(mob/living/hunter, mob/living/target)
	var/list/acts = list()
	add_local_horny_ai_actions(acts, hunter, target)
	. = NONE
	for(var/act_type in acts)
		. |= horny_act_strip_needs(act_type)

/// Picks what to pull off next: what covers the groin, then a mouth cover. Nothing else is ever taken.
/proc/horny_pick_strip_target(mob/living/hunter, mob/living/carbon/human/target, include_mouth_cover = TRUE, include_groin = TRUE)
	var/list/weighted_blockers = list()

	if(include_groin)
		var/list/groin_priority = list(
			target.wear_pants = 12,
			target.underwear = 10,
			target.wear_armor = 6,
			target.cloak = 4,
			target.wear_shirt = 2,
			target.undershirt = 2,
		)
		for(var/obj/item/clothing/clothing_item in groin_priority)
			if(clothing_item.loc != target || !clothing_item.canStrip(hunter, target))
				continue
			// A spider never tears off the silk it wound on.
			if(is_spider_silk_item(clothing_item))
				continue
			var/covers_groin = clothing_item.armor_class > AC_LIGHT && zone2covered(BODY_ZONE_PRECISE_GROIN, clothing_item.body_parts_covered)
			if(covers_groin || ((clothing_item.flags_inv & HIDECROTCH) && !clothing_item.genital_access))
				horny_add_strip_choice(weighted_blockers, hunter, target, clothing_item, groin_priority[clothing_item])

	if(include_mouth_cover)
		var/obj/item/mouth_cover = target.is_mouth_covered()
		if(istype(mouth_cover) && mouth_cover.loc == target && !is_spider_silk_item(mouth_cover) && mouth_cover.canStrip(hunter, target))
			horny_add_strip_choice(weighted_blockers, hunter, target, mouth_cover, 3)

	if(length(weighted_blockers))
		return pickweight(weighted_blockers)
	return null

/// Share of strips where a tearable cloth garment is torn open and left on instead.
#define HORNY_STRIP_TEAR_CHANCE 30
/// How far a stripped piece is thrown from the target.
#define HORNY_STRIP_THROW_RANGE 1

/// The zone a strip would tear on this garment, the hem first since strips go for the groin, or null.
/proc/horny_strip_tear_zone(obj/item/item)
	var/obj/item/clothing/garment = item
	if(!istype(garment))
		return null
	if(garment.can_tear_hem())
		return BODY_ZONE_PRECISE_GROIN
	if(garment.can_tear_top())
		return BODY_ZONE_CHEST
	return null

/// TRUE when this strip tears the garment instead; tights always tear, armour has no tear zone and comes off.
/proc/horny_rolls_strip_tear(obj/item/item, chance = HORNY_STRIP_TEAR_CHANCE)
	if(isnull(horny_strip_tear_zone(item)))
		return FALSE
	var/obj/item/clothing/garment = item
	return garment.tears_instead_of_coming_off() || prob(chance)

/// Hunter strip damage: a share of max integrity, never down to the broken point.
/proc/horny_strip_damage(obj/item/item, damage_ratio)
	if(QDELETED(item) || item.obj_broken || !item.uses_integrity || damage_ratio <= 0)
		return FALSE
	var/room = item.get_integrity() - item.integrity_failure * item.max_integrity - 1
	var/amount = min(item.max_integrity * damage_ratio, room)
	if(amount < DAMAGE_PRECISION)
		return FALSE
	return item.take_damage(amount, BRUTE, "", FALSE) > 0

/// Tugs one piece off over strip_delay, with a chance to damage it and the stockings beneath.
/// The piece when it came off or was torn open, TRUE when it only tried, FALSE when there was nothing to pull.
/proc/horny_strip_target(mob/living/hunter, mob/living/carbon/human/target, strip_delay, damage_chance = 0, damage_ratio = 0, include_mouth_cover = TRUE, include_groin = TRUE, tear_chance = HORNY_STRIP_TEAR_CHANCE)
	var/obj/item/stripped_item = horny_pick_strip_target(hunter, target, include_mouth_cover, include_groin)
	if(!stripped_item)
		return FALSE

	if(target == hunter)
		hunter.visible_message(span_danger("[hunter] starts hurriedly pulling off [hunter.p_their()] [stripped_item.name]!"))
	else
		target.felt_visible_message(span_danger("[hunter] starts tugging at [target]'s [stripped_item.name]!"))

	// Turning to face the prey or shifting a grip must not break the tug; moving away still does.
	if(!do_after(hunter, strip_delay, target, IGNORE_USER_DIR_CHANGE | IGNORE_HELD_ITEM, interaction_key = "horny_strip"))
		return TRUE
	if(QDELETED(stripped_item) || stripped_item.loc != target)
		return TRUE
	if(target != hunter && horny_rolls_strip_tear(stripped_item, tear_chance))
		var/obj/item/clothing/torn = stripped_item
		var/tear_zone = horny_strip_tear_zone(torn)
		var/torn_name = torn.name
		if(torn.tear_open_at(tear_zone))
			var/where = tear_zone == BODY_ZONE_CHEST ? "open at the chest" : torn.torn_hem_words()
			target.felt_visible_message(span_danger("[hunter] tears [target]'s [torn_name] [where] and leaves [torn.p_them()] on!"), span_userdanger("[hunter] tears my [torn_name] [where]!"))
			return torn
	if(!target.dropItemToGround(stripped_item, force = FALSE, silent = FALSE))
		return TRUE

	if(damage_chance && prob(damage_chance) && !istype(stripped_item, /obj/item/storage) && !istype(stripped_item, /obj/item/clothing/ring))
		horny_strip_damage(stripped_item, damage_ratio)
	// Dropping can delete the piece; it still counts as stripped.
	if(QDELETED(stripped_item))
		return stripped_item

	if(target == hunter)
		hunter.visible_message(span_danger("[hunter] tears off [hunter.p_their()] [stripped_item.name]!"))
		return stripped_item

	target.felt_visible_message(span_danger("[hunter] tears [target]'s [stripped_item.name] loose!"))
	// orange() also returns areas and objects, which throw_at cannot land on.
	var/turf/target_turf = get_turf(target)
	var/turf/landing_spot = target_turf ? pick(RANGE_TURFS(HORNY_STRIP_THROW_RANGE, target_turf)) : null
	if(landing_spot)
		stripped_item.throw_at(landing_spot, HORNY_STRIP_THROW_RANGE, 1, hunter, TRUE)
	// Rough hands snag the stockings the strip just bared.
	var/obj/item/clothing/legwears/stockings = target.get_exposed_legwear()
	if(stockings && damage_chance && prob(damage_chance))
		var/stockings_name = stockings.name
		if(stockings.tear_open())
			target.felt_visible_message(span_danger("[hunter]'s rough handling tears [target]'s [stockings_name]!"))
	return stripped_item
