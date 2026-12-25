// Weariness, the soft aftereffects: a sore and tired body with a clear head.

/// One step of an aftermath ladder. The ladder adds and removes it, so it has no duration.
/datum/status_effect/debuff/aftermath
	id = "aftermath"
	duration = STATUS_EFFECT_PERMANENT
	tick_interval = STATUS_EFFECT_NO_TICK
	status_type = STATUS_EFFECT_UNIQUE
	/// Scales pleasure taken in while this lasts; the second one is for nymphomaniacs.
	var/arousal_multiplier = 1
	var/nymph_arousal_multiplier = 1
	/// Thoughts during sex.
	var/list/act_lines
	var/list/nymph_act_lines
	/// TRUE when more sex aches.
	var/aches = FALSE
	/// Stress event held while this lasts.
	var/mood_type
	/// Told to the owner when the ladder climbs to this step.
	var/onset_text

/datum/status_effect/debuff/aftermath/on_apply()
	. = ..()
	if(mood_type)
		owner.add_stress(mood_type)

/datum/status_effect/debuff/aftermath/on_remove()
	if(mood_type)
		owner.remove_stress(mood_type)
	return ..()

/atom/movable/screen/alert/status_effect/aftermath
	name = "Aftermath"
	icon = 'modular_rmh/icons/hud/aftermath_alerts.dmi'
	icon_state = "tender"

// ---- The ladder ----

/datum/status_effect/debuff/aftermath/tender
	id = "aftermath_tender"
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/tender
	arousal_multiplier = 0.9
	act_lines = list("I'm still a little tender there.", "It's starting to feel sore.", "Slower, I'm still tender.")
	nymph_act_lines = list("I'm a little sore, and I don't mind.", "This ache feels nice.", "I love this feeling.")
	onset_text = "A pleasant soreness settles into my loins."

/atom/movable/screen/alert/status_effect/aftermath/tender
	name = "Weariness: Tender"
	desc = "I'm pleasantly sore and a little slower to stir. It will pass, sooner if I lie down."

/datum/status_effect/debuff/aftermath/loinspent
	id = "loinspent"
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/loinspent
	arousal_multiplier = 0.7
	nymph_arousal_multiplier = 0.85
	act_lines = list("My loins need a rest.", "It aches more than it pleases.", "I came too much too quickly!")
	nymph_act_lines = list("It aches, and I want it anyway.", "Just once more, then I'll rest.", "This is starting to feel interesting.")
	aches = TRUE
	mood_type = /datum/stress_event/loinspent
	onset_text = "I'm spent. My body wants to rest before it does this again."

/datum/stress_event/loinspent
	timer = -1
	stress_change = 1
	desc = "<span class='love_low'>All this effort is starting to hurt a bit...</span>\n"

/atom/movable/screen/alert/status_effect/aftermath/loinspent
	name = "Weariness: Spent Loins"
	desc = "I'm hard to arouse and slow to finish, and more of the same aches. Rest will help, and sleep helps most."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "spent_loins"

/datum/status_effect/debuff/aftermath/worn_out
	id = "aftermath_worn_out"
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/worn_out
	effectedstats = list(STATKEY_SPD = -1, STATKEY_END = -1)
	arousal_multiplier = 0.45
	nymph_arousal_multiplier = 0.6
	act_lines = list("I can't, not again, not yet.", "I barely feel a thing.", "My body has had enough.")
	nymph_act_lines = list("My body has had enough, even if I haven't.", "Why won't my body keep up?", "I still want more...")
	aches = TRUE
	mood_type = /datum/stress_event/worn_out
	onset_text = "I'm worn out. My body refuses to go on like this."

/datum/stress_event/worn_out
	timer = -1
	stress_change = 2
	desc = span_red("I overdid it, and my whole body aches.")

/atom/movable/screen/alert/status_effect/aftermath/worn_out
	name = "Weariness: Worn Out"
	desc = "I overdid it. My legs are heavy and my loins are numb, and I can hardly be aroused at all. I need to lie down, and sleep would help most."
	icon_state = "worn_out"

// ---- Beside the ladder ----

/// After a tender or ordinary climax.
/datum/status_effect/buff/afterglow
	id = "afterglow"
	duration = 10 MINUTES
	tick_interval = STATUS_EFFECT_NO_TICK
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/afterglow

/datum/status_effect/buff/afterglow/on_apply()
	. = ..()
	owner.add_stress(/datum/stress_event/afterglow)

/datum/status_effect/buff/afterglow/on_remove()
	owner.remove_stress(/datum/stress_event/afterglow)
	return ..()

/datum/stress_event/afterglow
	timer = -1
	stress_change = -1
	desc = span_green("I'm warm, loose and content.")

/atom/movable/screen/alert/status_effect/aftermath/afterglow
	name = "Afterglow"
	desc = "I'm warm, loose and content."
	icon_state = "afterglow"

/// What rough, but not harsh, penetration leaves; anyone can see it in the walk. Subtypes share the id, so one shows at a time.
/datum/status_effect/debuff/weariness_mark
	id = "weariness_mark"
	remove_on_fullheal = TRUE
	duration = 10 MINUTES
	tick_interval = STATUS_EFFECT_NO_TICK
	status_type = STATUS_EFFECT_REPLACE
	/// Examine line while the owner is up and about.
	var/gait_text

/datum/status_effect/debuff/weariness_mark/get_examine_text(mob/user, list/P)
	if(owner.stat != CONSCIOUS || owner.body_position == LYING_DOWN)
		return null
	return span_notice(gait_text)

/datum/status_effect/debuff/weariness_mark/bow_legged
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/bow_legged
	gait_text = "SUBJECTPRONOUN is walking a little bow-legged."

/atom/movable/screen/alert/status_effect/aftermath/bow_legged
	name = "Weariness: Bow-Legged"
	desc = "I was taken roughly, and it shows in my walk. It will ease off."
	icon_state = "bow_legged"

/datum/status_effect/debuff/weariness_mark/aching_hips
	alert_type = /atom/movable/screen/alert/status_effect/aftermath/aching_hips
	gait_text = "SUBJECTPRONOUN is moving stiffly, as if from a sore back."

/atom/movable/screen/alert/status_effect/aftermath/aching_hips
	name = "Weariness: Aching Hips"
	desc = "All that thrusting has left my hips and back stiff, and it shows in my walk. It will ease off."
	icon_state = "aching_hips"

/// Kept at the edge too long without release; a climax ends it.
/datum/status_effect/edging_overstimulation
	id = "edging_overstimulation"
	duration = 3 MINUTES
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = /atom/movable/screen/alert/status_effect/edging_overstimulation

/datum/status_effect/edging_overstimulation/on_apply()
	. = ..()
	owner.add_stress(/datum/stress_event/edging_overstimulation)

/datum/status_effect/edging_overstimulation/on_remove()
	owner.remove_stress(/datum/stress_event/edging_overstimulation)
	return ..()

/datum/stress_event/edging_overstimulation
	timer = -1
	stress_change = 1
	desc = "<span class='love_low'>I have been going at it for too long without release, I need relief...</span>\n"

/atom/movable/screen/alert/status_effect/edging_overstimulation
	name = "Weariness: Overstimulated"
	desc = "I've been kept from release for too long, and every touch is almost too much. A climax will settle it."
	icon_state = "adrrush"
