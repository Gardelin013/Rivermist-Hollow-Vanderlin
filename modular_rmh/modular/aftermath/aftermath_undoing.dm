// Undoing, the harsh aftereffects: brutal pace, sex in combat mode and monsters take the mind as well as the body.

// ---- The ladder ----

/datum/status_effect/debuff/aftermath/reeling
	id = "aftermath_reeling"
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/reeling
	effectedstats = list(STATKEY_PER = -1)
	arousal_multiplier = 1.1
	nymph_arousal_multiplier = 1.2
	act_lines = list("Too much, too fast!", "I can't keep up!", "My head is spinning!")
	nymph_act_lines = list("Harder!", "Don't slow down!", "I want MORE!")
	onset_text = "Too much, too fast! My head is swimming."

/atom/movable/screen/alert/status_effect/aftermath/reeling
	name = "Undoing: Reeling"
	desc = "That was too much at once. My head swims and the world sits a little crooked. It will settle soon if I'm left in peace."
	icon_state = "reeling"

/datum/status_effect/debuff/aftermath/cumbrained
	id = "cumbrained"
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/cumbrained
	// Slurring wears off by itself within seconds, so ticks renew it.
	tick_interval = 4 SECONDS
	effectedstats = list(STATKEY_INT = -2, STATKEY_SPD = -1)
	arousal_multiplier = 1.15
	nymph_arousal_multiplier = 1.3
	act_lines = list("My mind is going blank!", "I can't think!", "This is too much!")
	nymph_act_lines = list("This feels too good!", "I must never stop!", "I want MORE!", "I need this!", "I LOVE this!")
	mood_type = /datum/stress_event/cumbrained
	onset_text = "My thoughts scatter, and only the wanting stays."
	COOLDOWN_DECLARE(wanting_cooldown)

/datum/status_effect/debuff/aftermath/cumbrained/on_apply()
	. = ..()
	owner.aroused_slurring = max(owner.aroused_slurring, 4)
	owner.set_lewd_haze(FULLSCREEN_HAZE_CUMBRAINED, /atom/movable/screen/fullscreen/lewd/haze_cream, TRUE)
	COOLDOWN_START(src, wanting_cooldown, rand(30, 90) SECONDS)

/datum/status_effect/debuff/aftermath/cumbrained/on_remove()
	owner.set_lewd_haze(FULLSCREEN_HAZE_CUMBRAINED, /atom/movable/screen/fullscreen/lewd/haze_cream, FALSE)
	return ..()

/datum/status_effect/debuff/aftermath/cumbrained/tick()
	owner.aroused_slurring = max(owner.aroused_slurring, 4)
	// The screen effects preference can turn the haze off and on again meanwhile.
	owner.set_lewd_haze(FULLSCREEN_HAZE_CUMBRAINED, /atom/movable/screen/fullscreen/lewd/haze_cream, TRUE)
	if(!COOLDOWN_FINISHED(src, wanting_cooldown))
		return
	COOLDOWN_START(src, wanting_cooldown, rand(30, 90) SECONDS)
	var/list/arousal_data = list()
	SEND_SIGNAL(owner, COMSIG_SEX_GET_AROUSAL, arousal_data)
	SEND_SIGNAL(owner, COMSIG_SEX_ADJUST_AROUSAL, arousal_data["arousal"] < 40 ? rand(8, 14) : rand(2, 6))
	to_chat(owner, span_love("My body wants more..."))

/datum/stress_event/cumbrained
	timer = -1
	stress_change = -1
	desc = "<span class='love_low'>It's hard to think of anything but sex...</span>\n"

/atom/movable/screen/alert/status_effect/aftermath/cumbrained
	name = "Undoing: Cum Brained"
	desc = "It's hard to think of anything but sex, and I can't hold back at all. Rest, or someone's arms around me, will bring my wits back."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "cum_brained"

/// Everything the step below does, and worse.
/datum/status_effect/debuff/aftermath/cumbrained/orgasmbroken
	id = "orgasmbroken"
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/orgasmbroken
	effectedstats = list(STATKEY_INT = -3, STATKEY_SPD = -2, STATKEY_PER = -1, STATKEY_END = 1)
	arousal_multiplier = 1.25
	nymph_arousal_multiplier = 1.5
	act_lines = list("This feels too good!", "I must never stop!", "I want MORE!", "I need this!")
	nymph_act_lines = list("This feels too good!", "I must never stop!", "I want MORE!", "I need this!")
	mood_type = /datum/stress_event/orgasmbroken
	onset_text = "Something in me gives way, and I stop fighting it."

/datum/status_effect/debuff/aftermath/cumbrained/orgasmbroken/on_apply()
	. = ..()
	// A bravery roll for each fear in sight that may change over time.
	var/datum/component/phobia_holder/phobias = owner.GetComponent(/datum/component/phobia_holder)
	phobias?.on_orgasm_broken()

/datum/stress_event/orgasmbroken
	timer = -1
	stress_change = -5
	desc = "<span class='love_low'>My legs are shaking, but I need more.</span>\n"

/atom/movable/screen/alert/status_effect/aftermath/orgasmbroken
	name = "Undoing: Orgasm Broken"
	desc = "My legs are shaking, but I need more. Rest, or someone's arms around me, will bring me back to myself."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "orgasm_broken"

/// Past the breaking point: the lovefiend's craving, until it fades.
/datum/status_effect/debuff/nympho_addiction
	id = "nympho_addiction"
	remove_on_fullheal = TRUE
	duration = 1 HOURS
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/nympho_addiction
	/// TRUE when the craving came from this effect, so it leaves with it.
	var/gave_craving = FALSE

/datum/status_effect/debuff/nympho_addiction/on_apply()
	. = ..()
	if(ishuman(owner))
		var/mob/living/carbon/human/human_owner = owner
		gave_craving = human_owner.add_quirk(/datum/quirk/negative/addiction/lovefiend)
	owner.add_stress(/datum/stress_event/nympho_addiction)
	to_chat(owner, span_love("I want to do it again. And again. And again."))

/datum/status_effect/debuff/nympho_addiction/on_remove()
	owner.remove_stress(/datum/stress_event/nympho_addiction)
	if(gave_craving && !QDELETED(owner))
		owner.sate_addiction(/datum/quirk/negative/addiction/lovefiend)
		owner.remove_quirk(/datum/quirk/negative/addiction/lovefiend)
		to_chat(owner, span_notice("The craving lets go of me at last."))
	return ..()

/// Gives the lovefiend's craving for good, also to someone who has the passing one.
/mob/living/carbon/human/proc/gain_lasting_craving()
	var/datum/status_effect/debuff/nympho_addiction/passing = has_status_effect(/datum/status_effect/debuff/nympho_addiction)
	if(passing)
		passing.gave_craving = FALSE
	add_quirk(/datum/quirk/negative/addiction/lovefiend)

/datum/stress_event/nympho_addiction
	timer = -1
	stress_change = -3
	desc = "<span class='love_low'>I want to do it again. And again. And again.</span>\n"

/atom/movable/screen/alert/status_effect/aftermath/nympho_addiction
	name = "Undoing: Addicted to Sex"
	desc = "I was pushed past my limit, and now I crave it. The craving will let go of me in time."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "nymphomaniac"

// ---- Marks: one per harsh source ----

/// What the harsh handling did to the body. Subtypes share the id, so the latest replaces the last.
/datum/status_effect/debuff/undoing_mark
	id = "undoing_mark"
	remove_on_fullheal = TRUE
	duration = 4 MINUTES
	tick_interval = STATUS_EFFECT_NO_TICK
	status_type = STATUS_EFFECT_REPLACE
	/// Scales pleasure taken in while this lasts.
	var/arousal_multiplier = 1

#define WEAK_KNEED_BUCKLE_CHANCE 6
#define WEAK_KNEED_BUCKLE_KNOCKDOWN (1.5 SECONDS)
#define WEAK_KNEED_BUCKLE_COOLDOWN (20 SECONDS)

/// From brutal force: no jumping, and running may end on the floor.
/datum/status_effect/debuff/undoing_mark/weak_kneed
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/weak_kneed
	effectedstats = list(STATKEY_SPD = -1)
	COOLDOWN_DECLARE(buckle_cooldown)

/datum/status_effect/debuff/undoing_mark/weak_kneed/on_apply()
	. = ..()
	ADD_TRAIT(owner, TRAIT_DEFEAT_NO_JUMP, TRAIT_STATUS_EFFECT(id))
	RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))

/datum/status_effect/debuff/undoing_mark/weak_kneed/on_remove()
	UnregisterSignal(owner, COMSIG_MOVABLE_MOVED)
	REMOVE_TRAIT(owner, TRAIT_DEFEAT_NO_JUMP, TRAIT_STATUS_EFFECT(id))
	return ..()

/datum/status_effect/debuff/undoing_mark/weak_kneed/proc/on_moved(datum/source, atom/old_loc, movement_dir, forced)
	SIGNAL_HANDLER
	if(forced || owner.m_intent != MOVE_INTENT_RUN || owner.body_position == LYING_DOWN || !isturf(owner.loc))
		return
	if(!COOLDOWN_FINISHED(src, buckle_cooldown) || !prob(WEAK_KNEED_BUCKLE_CHANCE))
		return
	COOLDOWN_START(src, buckle_cooldown, WEAK_KNEED_BUCKLE_COOLDOWN)
	owner.visible_message(span_warning("[owner]'s knees buckle!"), span_warning("My knees give way under me!"))
	owner.Knockdown(WEAK_KNEED_BUCKLE_KNOCKDOWN)

/atom/movable/screen/alert/status_effect/aftermath/weak_kneed
	name = "Undoing: Weak-Kneed"
	desc = "Brutal handling has left my legs shaking. I can't jump, and if I run my knees may give way."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "quivering"

#undef WEAK_KNEED_BUCKLE_CHANCE
#undef WEAK_KNEED_BUCKLE_KNOCKDOWN
#undef WEAK_KNEED_BUCKLE_COOLDOWN

/// From relentless speed: clothes over the groin arouse by rubbing.
/datum/status_effect/debuff/undoing_mark/raw_nerves
	tick_interval = 20 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/raw_nerves
	arousal_multiplier = 1.2

/datum/status_effect/debuff/undoing_mark/raw_nerves/tick()
	if(!ishuman(owner) || !prob(50))
		return
	var/mob/living/carbon/human/human_owner = owner
	var/obj/item/rubbing = human_owner.underwear
	var/arousal_gain = rand(10, 20)
	if(!rubbing)
		if(!human_owner.wear_pants || !(human_owner.wear_pants.flags_inv & HIDECROTCH) || human_owner.wear_pants.genital_access)
			return
		rubbing = human_owner.wear_pants
		arousal_gain = rand(5, 10)
	to_chat(human_owner, span_love("I feel [rubbing] rub against me..."))
	SEND_SIGNAL(human_owner, COMSIG_SEX_ADJUST_AROUSAL, arousal_gain)

/atom/movable/screen/alert/status_effect/aftermath/raw_nerves
	name = "Undoing: Raw Nerves"
	desc = "Every touch is too much after a pace like that. Even my own clothes set me off."
	icon_state = "raw_nerves"

/// From a partner in combat mode.
/datum/status_effect/debuff/undoing_mark/cowed
	duration = 5 MINUTES
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/cowed
	effectedstats = list(STATKEY_STR = -2)

/datum/status_effect/debuff/undoing_mark/cowed/get_examine_text(mob/user, list/P)
	if(owner.stat != CONSCIOUS)
		return null
	return span_notice("SUBJECTPRONOUN is keeping [owner.p_their()] eyes on the ground.")

/atom/movable/screen/alert/status_effect/aftermath/cowed
	name = "Undoing: Cowed"
	desc = "They had their way with me, and the fight has gone out of my arms for a while."
	icon_state = "cowed"

/// From monsters. Their hunt also reads it as a sign that the prey is not a threat.
/datum/status_effect/debuff/mob_fucked
	id = "mob_fucked"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/mob_fucked
	effectedstats = list("strength" = -2, "endurance" = 3, "speed" = 2)
	duration = 3 MINUTES

/atom/movable/screen/alert/status_effect/debuff/mob_fucked
	name = "Undoing: Ridden Hard"
	desc = "Your legs are unsteady and your body remembers the weight on it. Fighting will come hard for a while."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "violated_f"

/datum/status_effect/debuff/mob_fucked/male
	alert_type = /atom/movable/screen/alert/status_effect/debuff/mob_fucked/male

/atom/movable/screen/alert/status_effect/debuff/mob_fucked/male
	icon_state = "violated_m"

/// The mark of a monster's use, drawn for this body.
/mob/living/proc/apply_ridden_hard()
	apply_status_effect(gender == MALE ? /datum/status_effect/debuff/mob_fucked/male : /datum/status_effect/debuff/mob_fucked)
