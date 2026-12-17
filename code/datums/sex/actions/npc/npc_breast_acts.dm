// Horny NPC acts on breasts that make milk: suck, squeeze, and milk into a carried container.

/// Units one milking beat draws before the size rate and force.
#define NPC_MILKING_BASE_AMOUNT 3

/// The target's breasts when they make milk and hold some of their own, else null.
/proc/get_lactating_breasts(mob/living/target)
	var/obj/item/organ/genitals/filling_organ/breasts/breasts = target?.getorganslot(ORGAN_SLOT_BREASTS)
	if(!istype(breasts) || !breasts.reagents || !breasts.is_producing())
		return null
	if(breasts.get_own_fluid_amount() <= 0)
		return null
	return breasts

/// Moves up to amount of the breasts' own milk into destination; without a destination or room it is only taken. Returns units.
/proc/drain_breast_milk(obj/item/organ/genitals/filling_organ/breasts/breasts, amount, atom/destination, mob/living/drinker)
	var/list/own_types = breasts.get_own_fluid_types()
	amount = min(amount, breasts.get_own_fluid_amount())
	if(amount <= 0 || !length(own_types))
		return 0
	if(destination)
		var/list/foreign_types = list()
		for(var/datum/reagent/held as anything in breasts.reagents.reagent_list)
			if(!(held.type in own_types))
				foreign_types += held.type
		var/moved = breasts.reagents.trans_to(destination, amount, transfered_by = drinker, method = ismob(destination) ? INGEST : null, show_message = FALSE, ignored_reagents = foreign_types)
		if(moved > 0)
			return moved
	return breasts.remove_fluid_types(own_types, amount)

/// TRUE for an open container with room left.
/proc/npc_milk_container_ok(obj/item/reagent_containers/container)
	return istype(container) && container.is_open_container() && container.reagents && !container.reagents.holder_full()

/// An open container with room that the mob holds or carries, hands first, or null.
/proc/npc_find_milk_container(mob/living/user)
	for(var/obj/item/reagent_containers/container in user.held_items)
		if(npc_milk_container_ok(container))
			return container
	for(var/obj/item/reagent_containers/container in user.get_all_contents())
		if(npc_milk_container_ok(container))
			return container
	return null

/// What a family squeezes breasts with.
/datum/horny_family_profile/proc/get_breast_grip_word()
	return "hands"

/// What a family sucks with.
/datum/horny_family_profile/proc/get_breast_mouth_word()
	return "mouth"

/datum/horny_family_profile/tentacles/get_breast_grip_word()
	return "coils"

/datum/horny_family_profile/tentacles/get_breast_mouth_word()
	return "suckers"

/datum/sex_action/npc/npc_breast
	abstract_type = /datum/sex_action/npc/npc_breast
	stamina_cost = 0
	uses_target_organs = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/npc/npc_breast/shows_on_menu(mob/living/user, mob/living/target)
	return FALSE

/datum/sex_action/npc/npc_breast/can_perform(mob/living/user, mob/living/target)
	. = ..()
	if(!. || user == target)
		return FALSE
	if(!get_lactating_breasts(target))
		return FALSE
	if(!check_location_accessible(user, target, BODY_ZONE_CHEST, TRUE))
		return FALSE
	return !check_sex_lock(target, ORGAN_SLOT_BREASTS)

/// Dry breasts end every breast act.
/datum/sex_action/npc/npc_breast/can_continue(mob/living/user, mob/living/target)
	. = ..()
	if(!.)
		return FALSE
	return !!get_lactating_breasts(target)

/datum/sex_action/npc/npc_breast/on_start(mob/living/user, mob/living/target)
	. = ..()
	show_act_lines(get_start_lines(user, target), user, target, "warning")

/datum/sex_action/npc/npc_breast/on_finish(mob/living/user, mob/living/target)
	. = ..()
	show_act_lines(get_finish_lines(user, target), user, target, "warning")

/datum/sex_action/npc/npc_breast/lock_sex_object(mob/living/user, mob/living/target)
	add_sex_lock(target, ORGAN_SLOT_BREASTS)

/// The hunter's family word for this act's grip or mouth.
/datum/sex_action/npc/npc_breast/proc/get_breast_word(mob/living/user, mouth = FALSE)
	var/datum/horny_family_profile/profile = user.get_horny_family_profile()
	return mouth ? profile.get_breast_mouth_word() : profile.get_breast_grip_word()

/// Ends the act with a line once the breasts hold no more milk.
/datum/sex_action/npc/npc_breast/proc/stop_if_dry(mob/living/user, mob/living/target, verb_phrase)
	if(get_lactating_breasts(target))
		return FALSE
	show_act_lines(act_lines("[user] has [verb_phrase] [target]'s breasts dry.", "[user] has [verb_phrase] my breasts dry.", null), user, target, "warning")
	stop_runtime()
	return TRUE

/datum/sex_action/npc/npc_breast/get_climax_lines(mob/living/climaxer, mob/living/partner, flipped)
	if(flipped)
		return act_lines(
			"[climaxer] arches and comes as [partner] works [climaxer]'s breasts!",
			"I arch and come as [partner] works my breasts!",
			"I hear a sharp, breathless cry."
		)
	return act_lines("[climaxer] shudders hard against [partner]!", "[climaxer] shudders hard against me!", "I hear a ragged groan.")

/datum/sex_action/npc/npc_breast/handle_climax_message(mob/living/user, mob/living/target, must_flip)
	show_climax_lines(user, target, must_flip)
	return null

// ---- Suck ----

/datum/sex_action/npc/npc_breast/suck
	name = "Suck breasts"

/datum/sex_action/npc/npc_breast/suck/can_perform(mob/living/user, mob/living/target)
	. = ..()
	if(!.)
		return FALSE
	if(!check_location_accessible(target, user, BODY_ZONE_PRECISE_MOUTH))
		return FALSE
	return !check_sex_lock(user, BODY_ZONE_PRECISE_MOUTH)

/datum/sex_action/npc/npc_breast/suck/lock_sex_object(mob/living/user, mob/living/target)
	..()
	add_sex_lock(user, BODY_ZONE_PRECISE_MOUTH)

/datum/sex_action/npc/npc_breast/suck/on_perform(mob/living/user, mob/living/target)
	. = ..()
	act_cycles++
	var/obj/item/organ/genitals/filling_organ/breasts/breasts = get_lactating_breasts(target)
	if(!breasts)
		stop_runtime()
		return
	if(can_show_action_message(user, target))
		show_perform_lines(user, target)
	user.make_sucking_noise()
	// A body with a stomach drinks the milk; a beast without reagents only drains it.
	drain_breast_milk(breasts, max(breasts.organ_size, 1), iscarbon(user) ? user : null, user)
	perform_sex_action(target, user, 1, force >= SEX_FORCE_HIGH ? 1 : 0, 0.3)
	perform_sex_action(user, target, 0.8, 0, 0.5)
	handle_passive_ejaculation(target)
	stop_if_dry(user, target, "sucked")

/datum/sex_action/npc/npc_breast/suck/compose_start_lines(mob/living/user, mob/living/target)
	var/their = user.p_their()
	var/mouth = get_breast_word(user, TRUE)
	return act_lines(
		"[user] fastens [their] [mouth] on [target]'s milk-heavy breasts.",
		"[user] fastens [their] [mouth] on my milk-heavy breasts.",
		"I hear wet suckling."
	)

/datum/sex_action/npc/npc_breast/suck/compose_perform_lines(mob/living/user, mob/living/target, stage, variant)
	var/their = user.p_their()
	var/mouth = get_breast_word(user, TRUE)
	var/hear = "I hear wet suckling."
	switch(stage)
		if("opening")
			return act_lines("[user] starts to suck, drawing the first milk from [target]'s nipples.", "[user] starts to suck, drawing the first milk from my nipples.", hear)
		if("late")
			return act_lines("[user] sucks greedily at [target]'s breasts, milk running down [target]'s chest.", "[user] sucks greedily at my breasts, milk running down my chest.", hear)
	var/adverb = get_generic_force_adjective()
	switch(variant)
		if(1)
			return act_lines("[user] [adverb] sucks at [target]'s nipple and swallows.", "[user] sucks at my nipple, drinking my milk.", hear)
		if(2)
			return act_lines("[user] [adverb] drinks from [target]'s breast, milk wetting [their] [mouth].", "[user] drinks from my breast, my milk wetting [their] [mouth].", hear)
	return act_lines("[user] [adverb] switches to [target]'s other nipple and sucks hard.", "[user] switches to my other nipple and sucks hard.", hear)

/datum/sex_action/npc/npc_breast/suck/compose_finish_lines(mob/living/user, mob/living/target)
	var/their = user.p_their()
	var/mouth = get_breast_word(user, TRUE)
	return act_lines("[user] lifts [their] [mouth] from [target]'s breasts.", "[user] lifts [their] [mouth] from my breasts.", "I hear a wet pop.")

// ---- Squeeze ----

/datum/sex_action/npc/npc_breast/squeeze
	name = "Squeeze breasts"

/datum/sex_action/npc/npc_breast/squeeze/on_perform(mob/living/user, mob/living/target)
	. = ..()
	act_cycles++
	if(!get_lactating_breasts(target))
		stop_runtime()
		return
	var/pain = 0
	switch(force)
		if(SEX_FORCE_HIGH)
			pain = 1
		if(SEX_FORCE_EXTREME, SEX_FORCE_UNRELENTING)
			pain = 2.5
	if(can_show_action_message(user, target))
		show_perform_lines(user, target)
	playsound(target, 'sound/misc/mat/fingering.ogg', get_sound_volume(user, 20), TRUE, -2, ignore_walls = FALSE)
	perform_sex_action(target, user, 1.2 * get_breast_touch_multiplier(target), pain, 0.1)
	perform_sex_action(user, target, 0.5, 0, 0.3)
	handle_passive_ejaculation(target)

/datum/sex_action/npc/npc_breast/squeeze/compose_start_lines(mob/living/user, mob/living/target)
	var/their = user.p_their()
	var/grip = get_breast_word(user)
	return act_lines(
		"[user] closes [their] [grip] around [target]'s full breasts.",
		"[user] closes [their] [grip] around my full breasts.",
		"I hear skin kneaded under a firm grip."
	)

/datum/sex_action/npc/npc_breast/squeeze/compose_perform_lines(mob/living/user, mob/living/target, stage, variant)
	var/their = user.p_their()
	var/grip = get_breast_word(user)
	var/hear = "I hear skin kneaded under a firm grip."
	switch(stage)
		if("opening")
			return act_lines("[user] squeezes [target]'s breasts, feeling how heavy they are.", "[user] squeezes my breasts, feeling how heavy they are.", hear)
		if("late")
			return act_lines("[user] mauls [target]'s breasts in a hard, fast grip.", "[user] mauls my breasts in a hard, fast grip.", hear)
	var/adverb = get_generic_force_adjective()
	switch(variant)
		if(1)
			return act_lines("[user] [adverb] kneads [target]'s breasts in [their] [grip].", "[user] kneads my breasts in [their] [grip].", hear)
		if(2)
			return act_lines("[user] [adverb] squeezes [target]'s nipples until milk beads on them.", "[user] squeezes my nipples until milk beads on them.", hear)
	return act_lines("[user] [adverb] gropes [target]'s breasts, pressing them together.", "[user] gropes my breasts, pressing them together.", hear)

/datum/sex_action/npc/npc_breast/squeeze/compose_finish_lines(mob/living/user, mob/living/target)
	return act_lines("[user] lets go of [target]'s breasts.", "[user] lets go of my breasts.", "I hear a soft breath.")

// ---- Milk into a container ----

/datum/sex_action/npc/npc_breast/milk
	name = "Milk breasts"

/datum/sex_action/npc/npc_breast/milk/can_perform(mob/living/user, mob/living/target)
	. = ..()
	return . && !!npc_find_milk_container(user)

/datum/sex_action/npc/npc_breast/milk/can_continue(mob/living/user, mob/living/target)
	. = ..()
	return . && !!npc_find_milk_container(user)

/// The container's name for a line, or a stand-in when none is carried.
/datum/sex_action/npc/npc_breast/milk/proc/get_vessel_word(mob/living/user)
	var/obj/item/container = npc_find_milk_container(user)
	return container ? "\the [container]" : "a pail"

/datum/sex_action/npc/npc_breast/milk/on_perform(mob/living/user, mob/living/target)
	. = ..()
	act_cycles++
	var/obj/item/organ/genitals/filling_organ/breasts/breasts = get_lactating_breasts(target)
	var/obj/item/reagent_containers/container = npc_find_milk_container(user)
	if(!breasts || !container)
		stop_runtime()
		return
	var/rate = LAZYACCESS(GLOB.breast_milking_rate, "[breasts.get_visible_size()]") || 1
	drain_breast_milk(breasts, NPC_MILKING_BASE_AMOUNT * rate * (force >= SEX_FORCE_HIGH ? 1.5 : 1), container, user)
	if(can_show_action_message(user, target))
		show_perform_lines(user, target)
	playsound(target, pick('sound/vo/mobs/cow/milking (1).ogg', 'sound/vo/mobs/cow/milking (2).ogg'), get_sound_volume(user, 50), TRUE, -2, ignore_walls = FALSE)
	perform_sex_action(target, user, 0.6 * get_breast_touch_multiplier(target), force >= SEX_FORCE_HIGH ? 1 : 0, 0.05)
	perform_sex_action(user, target, 0.4, 0, 0.2)
	handle_passive_ejaculation(target)
	stop_if_dry(user, target, "milked")

/datum/sex_action/npc/npc_breast/milk/compose_start_lines(mob/living/user, mob/living/target)
	var/vessel = get_vessel_word(user)
	return act_lines(
		"[user] holds [vessel] under [target]'s breasts and takes hold of the nipples.",
		"[user] holds [vessel] under my breasts and takes hold of my nipples.",
		"I hear milk splashing into a vessel."
	)

/datum/sex_action/npc/npc_breast/milk/compose_perform_lines(mob/living/user, mob/living/target, stage, variant)
	var/vessel = get_vessel_word(user)
	var/hear = "I hear milk splashing into a vessel."
	switch(stage)
		if("opening")
			return act_lines("[user] starts milking [target], the first squirts ringing in [vessel].", "[user] starts milking me, the first squirts ringing in [vessel].", hear)
		if("late")
			return act_lines("[user] milks [target] hard and fast, [vessel] filling up.", "[user] milks me hard and fast, [vessel] filling up.", hear)
	var/adverb = get_generic_force_adjective()
	switch(variant)
		if(1)
			return act_lines("[user] [adverb] milks [target]'s breasts into [vessel].", "[user] milks my breasts into [vessel].", hear)
		if(2)
			return act_lines("[user] [adverb] pulls at [target]'s nipples, milk streaming into [vessel].", "[user] pulls at my nipples, my milk streaming into [vessel].", hear)
	return act_lines("[user] [adverb] strips milk from [target]'s breasts with a firm hand.", "[user] strips milk from my breasts with a firm hand.", hear)

/datum/sex_action/npc/npc_breast/milk/compose_finish_lines(mob/living/user, mob/living/target)
	return act_lines("[user] stops milking [target].", "[user] stops milking me.", "I hear the last drips fall.")

#undef NPC_MILKING_BASE_AMOUNT
