// Based on Ratwood 2.0's exercise.dm. Use Rivermist's skill, armour and pain scales.
// Short, self-contained movements always end at the same offset, even on interruption.
#define EXERCISE_REP_TIME (1.2 SECONDS)
#define EXERCISE_MOTION_TAG "social_exercise"

/mob/living/carbon/human/proc/exercise_cost(on_knees = FALSE)
	var/effort = 8 - round(GET_MOB_SKILL_VALUE_OLD(src, /datum/attribute/skill/misc/athletics))
	switch(head?.armor_class)
		if(AC_HEAVY)
			effort += 3
		if(AC_MEDIUM)
			effort++
	switch(wear_armor?.armor_class)
		if(AC_HEAVY)
			effort += 5
		if(AC_MEDIUM)
			effort += 2
	if(backl || backr)
		effort += 3
	if(can_feel_pain() && getShockStage() > SHOCK_STAGE_MAX * 0.5)
		effort += 8
	if(on_knees)
		effort -= 5
	return max(effort, 1)

/mob/living/carbon/human/proc/exercise_blocked_reason(exercise_key)
	if(buckled || pulledby || pulling || HAS_TRAIT(src, TRAIT_FLOORED) || HAS_TRAIT(src, TRAIT_RESTRAINED))
		return "I can't exercise like this."
	if(get_num_legs() < 2)
		return "I need both legs for this."
	if(exercise_key == "squat")
		if(body_position != STANDING_UP || resting)
			return "I need to stand up to do squats."
	else
		if(body_position != LYING_DOWN || !resting)
			return "I need to lie on the ground first."
		if(exercise_key == "pushup" && social_hands_available() < 2)
			return "I need two free hands for push-ups."

/mob/living/carbon/human/proc/animate_exercise(exercise_key, on_knees)
	// Keep the feet near the floor. Restore the original matrix exactly to avoid
	// accumulating rounding error during a long set (including scaled species).
	var/matrix/rest = matrix(transform)
	var/rest_height = pixel_z
	if(exercise_key == "squat")
		var/matrix/crouch = matrix(1, 0, 0, 0, 0.76, 0)
		animate(src, transform = crouch, pixel_z = -3, time = 4, easing = SINE_EASING, flags = ANIMATION_RELATIVE, tag = EXERCISE_MOTION_TAG)
		animate(pixel_z = 0, time = 2, flags = ANIMATION_RELATIVE)
		animate(transform = rest, pixel_z = rest_height, time = 4, easing = SINE_EASING)
		return
	var/angle = exercise_key == "situp" ? 38 : (on_knees ? 11 : 14)
	var/height = exercise_key == "situp" ? 5 : (on_knees ? 1 : 3)
	var/matrix/bend = matrix()
	bend.Turn(lying_angle == 90 ? -angle : angle)
	animate(src, transform = bend, pixel_z = height, time = 5, easing = SINE_EASING, flags = ANIMATION_RELATIVE, tag = EXERCISE_MOTION_TAG)
	animate(transform = rest, pixel_z = rest_height, time = 5, easing = SINE_EASING)

/datum/social_session/proc/exercise_count()
	if(repetitions == 1)
		return "one [copytext(exercise_name, 1, -1)]"
	return "[repetitions] [exercise_name]"

/datum/social_session/proc/exercise()
	var/reason = actor.exercise_blocked_reason(activity.key)
	if(reason)
		to_chat(actor, span_warning(reason))
		return
	var/on_knees = FALSE
	var/description = LOWER_TEXT(activity.activity_name)
	if(activity.key == "pushup")
		var/style = prompt_choice(actor, "Choose a stance.", "Push-ups", list("Regular", "On knees", "Cancel"), timeout = 12 SECONDS)
		if(!active() || !(style in list("Regular", "On knees")) || actor.exercise_blocked_reason(activity.key))
			return
		on_knees = style == "On knees"
		if(on_knees)
			description = "kneeling push-ups"
	if(!actor.can_spend_social_stamina(actor.exercise_cost(on_knees)))
		to_chat(actor, span_warning("I need to catch my breath first."))
		return
	exercise_name = description
	announce("begins a set of [description].")
	to_chat(actor, span_notice("Repeat the command or move to stop."))
	var/exhausted = FALSE
	while(active() && !actor.exercise_blocked_reason(activity.key))
		var/cost = actor.exercise_cost(on_knees)
		if(!actor.can_spend_social_stamina(cost))
			exhausted = TRUE
			break
		actor.animate_exercise(activity.key, on_knees)
		sleep(EXERCISE_REP_TIME)
		if(!active() || actor.exercise_blocked_reason(activity.key))
			break
		if(!actor.can_spend_social_stamina(cost) || !actor.adjust_stamina(cost))
			exhausted = TRUE
			break
		if(!active())
			return
		repetitions++
		actor.balloon_alert_to_viewers("[repetitions]", "[repetitions]", 5)
	if(!active())
		return
	if(exhausted)
		announce("runs out of breath after [exercise_count()].")
		actor.lay_down()
	else
		announce("finishes [exercise_count()].")

#undef EXERCISE_REP_TIME
#undef EXERCISE_MOTION_TAG
