/// First craving of any vice comes this long after arrival or after gaining it.
#define VICE_FIRST_CRAVING_MIN (30 MINUTES)
#define VICE_FIRST_CRAVING_MAX (45 MINUTES)
/// Repeat craving for vices with their own ranged timer.
#define VICE_RANGED_REPEAT_MIN (70 MINUTES)
#define VICE_RANGED_REPEAT_MAX (90 MINUTES)
/// Random shift of a vice's repeat craving after sating.
#define VICE_SATE_JITTER (1 MINUTES)
/// Unsated stress grows to its second and third step after this long.
#define VICE_STRESS_SECOND_STEP (15 MINUTES)
#define VICE_STRESS_THIRD_STEP (30 MINUTES)

/// Delay before the first craving of a new vice.
/proc/vice_first_craving_delay()
	return rand(VICE_FIRST_CRAVING_MIN, VICE_FIRST_CRAVING_MAX)

/// Delay before a ranged-timer vice craves again.
/proc/vice_ranged_repeat_delay()
	return rand(VICE_RANGED_REPEAT_MIN, VICE_RANGED_REPEAT_MAX)

/datum/quirk/negative
	abstract_type = /datum/quirk/negative
	quirk_category = QUIRK_NEGATIVE

/datum/quirk/negative/addiction
	abstract_type = /datum/quirk/negative/addiction
	var/next_sate = 0
	var/sated = TRUE
	var/time = 5 MINUTES
	var/debuff = null
	var/needsate_text
	var/sated_text = "That's much better..."
	var/unsate_time

/datum/quirk/negative/addiction/on_spawn()
	next_sate = world.time + vice_first_craving_delay()
	return ..()

/datum/quirk/negative/addiction/on_life(mob/living/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	// Skip for certain antags
	if(H.mind?.antag_datums)
		for(var/datum/antagonist/D in H.mind.antag_datums)
			if(istype(D, /datum/antagonist/vampire) || istype(D, /datum/antagonist/werewolf) || istype(D, /datum/antagonist/skeleton) || istype(D, /datum/antagonist/zombie))
				return
	var/oldsated = sated
	if(oldsated && next_sate && world.time > next_sate)
		sated = FALSE
	if(sated != oldsated)
		unsate_time = world.time
		if(needsate_text)
			to_chat(user, span_boldwarning("[needsate_text]"))
	if(!sated)
		switch(world.time - unsate_time)
			if(0 to VICE_STRESS_SECOND_STEP)
				H.add_stress(/datum/stress_event/vice1)
				H.remove_stress(/datum/stress_event/vice2)
				H.remove_stress(/datum/stress_event/vice3)
			if(VICE_STRESS_SECOND_STEP to VICE_STRESS_THIRD_STEP)
				H.add_stress(/datum/stress_event/vice2)
				H.remove_stress(/datum/stress_event/vice1)
				H.remove_stress(/datum/stress_event/vice3)
			if(VICE_STRESS_THIRD_STEP to INFINITY)
				H.add_stress(/datum/stress_event/vice3)
				H.remove_stress(/datum/stress_event/vice1)
				H.remove_stress(/datum/stress_event/vice2)
		if(debuff)
			H.apply_status_effect(debuff)

/mob/living/proc/sate_addiction(datum/quirk/negative/addiction/specific_vice)
	return

/mob/living/carbon/human/sate_addiction(datum/quirk/negative/addiction/specific_vice)
	specific_vice = get_quirk(specific_vice)
	if(!specific_vice || !istype(specific_vice))
		return
	specific_vice.sate(src)

/datum/quirk/negative/addiction/proc/sate(mob/living/carbon/human/user)
	user.remove_stress(list(/datum/stress_event/vice1, /datum/stress_event/vice2, /datum/stress_event/vice3))

	if(!sated)
		to_chat(user, span_blue(sated_text))

	sated = TRUE
	next_sate = world.time + time + rand(-VICE_SATE_JITTER, VICE_SATE_JITTER)

	if(debuff)
		user.remove_status_effect(debuff)

/datum/quirk/negative/addiction/alcoholic
	name = "Drunkard"
	desc = "Drinking alcohol is my favorite thing."
	point_value = 2
	time = 60 MINUTES
	debuff = /datum/status_effect/debuff/addiction/alcoholic
	needsate_text = "Time for a drink."


/datum/quirk/negative/addiction/alcoholic/on_examined(mob/user, list/P, list/examine_contents)
	if(HAS_TRAIT(user, TRAIT_RECOGNIZE_ADDICTS))
		LAZYADDASSOCLIST(examine_contents, EXAMINE_SECT_PREGEAR, span_info("Drinker..."))


/datum/quirk/negative/addiction/smoker
	name = "Smoker"
	desc = "I need to smoke something to take the edge off."
	point_value = 3
	time = 60 MINUTES
	debuff = /datum/status_effect/debuff/addiction/smoker
	needsate_text = "Time for a flavorful smoke."

/datum/quirk/negative/addiction/smoker/on_examined(mob/user, list/P, list/examine_contents)
	if(HAS_TRAIT(user, TRAIT_RECOGNIZE_ADDICTS))
		LAZYADDASSOCLIST(examine_contents, EXAMINE_SECT_PREGEAR, span_info("Smoker..."))

/datum/quirk/negative/addiction/junkie
	name = "Junkie"
	desc = "I need a real high to take the pain of this rotten world away."
	point_value = 3
	time = 10 MINUTES
	debuff = /datum/status_effect/debuff/addiction/junkie
	needsate_text = "Time to reach a new high."

/datum/quirk/negative/addiction/junkie/on_examined(mob/user, list/P, list/examine_contents)
	if(HAS_TRAIT(user, TRAIT_RECOGNIZE_ADDICTS))
		LAZYADDASSOCLIST(examine_contents, EXAMINE_SECT_PREGEAR, span_info("Narco..."))

/datum/quirk/negative/addiction/kleptomaniac
	name = "Thief-Borne"
	desc = "As a child I had to rely on theft to survive. Whether that changed or not, I just can't get over it."
	point_value = 4
	time = 90 MINUTES
	debuff = /datum/status_effect/debuff/addiction/kleptomaniac
	needsate_text = "I need to STEAL something! I'll die if I don't!"

/datum/quirk/negative/addiction/kleptomaniac/on_examined(mob/user, list/P, list/examine_contents)
	if(HAS_TRAIT(user, TRAIT_RECOGNIZE_ADDICTS))
		LAZYADDASSOCLIST(examine_contents, EXAMINE_SECT_PREGEAR, span_info("Klepto..."))

/datum/quirk/negative/addiction/godfearing
	name = "Devout Follower"
	desc = "I need to pray to my Patron, their blessings are stronger."
	point_value = 1
	time = 80 MINUTES
	debuff = /datum/status_effect/debuff/addiction/godfearing
	needsate_text = "Time to pray."

/datum/quirk/negative/addiction/godfearing/on_spawn()
	. = ..()
	RegisterSignal(owner, COMSIG_CARBON_PRAY, PROC_REF(on_owner_pray))

/datum/quirk/negative/addiction/godfearing/on_remove()
	. = ..()
	UnregisterSignal(owner, COMSIG_CARBON_PRAY)

/datum/quirk/negative/addiction/godfearing/proc/on_owner_pray(datum/source, prayer)
	SIGNAL_HANDLER
	var/datum/patron/owner_patron = owner.patron

	if(owner_patron.hear_prayer(owner, prayer))
		owner.sate_addiction(src.type)

/datum/quirk/negative/addiction/sadist
	name = "Sadist"
	desc = "The worms call me the maniac... I just like seeing limbs fly and blood drip, is there something so BAD about that?"
	random_exempt = TRUE
	time = 40 MINUTES
	point_value = 2
	debuff = /datum/status_effect/debuff/addiction/sadist
	needsate_text = "Where's all the blood?"

/datum/quirk/negative/addiction/sadist/on_examined(mob/user, list/P, list/examine_contents)
	if(HAS_TRAIT(user, TRAIT_RECOGNIZE_ADDICTS))
		LAZYADDASSOCLIST(examine_contents, EXAMINE_SECT_PREGEAR, span_info("Sadist..."))

#undef VICE_FIRST_CRAVING_MIN
#undef VICE_FIRST_CRAVING_MAX
#undef VICE_RANGED_REPEAT_MIN
#undef VICE_RANGED_REPEAT_MAX
#undef VICE_SATE_JITTER
#undef VICE_STRESS_SECOND_STEP
#undef VICE_STRESS_THIRD_STEP
