// One invitation or activity per initiator. An invite does not lock its recipient into anything.
#define SOCIAL_PROMPT_TIME (12 SECONDS)

/mob/living/carbon/human
	var/datum/social_session/social_session
	COOLDOWN_DECLARE(social_invitation)
	COOLDOWN_DECLARE(social_received_invitation)

/datum/emote/living/social_activity
	mob_type_allowed_typecache = /mob/living/carbon/human
	incapacitated_check = TRUE
	mute_time = 0.8 SECONDS
	show_runechat = FALSE
	var/activity_name

/datum/emote/living/social_activity/can_run_emote(mob/user, status_check = TRUE, intentional = FALSE)
	if(!..() || !ishuman(user))
		return FALSE
	var/mob/living/carbon/human/performer = user
	return performer.can_start_social_emote() && performer.can_show_social_gesture() && !performer.cmode && isturf(performer.loc)

/datum/emote/living/social_activity/run_emote(mob/user, params, type_override, intentional = FALSE, targetted = FALSE)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/performer = user
	if(performer.social_session)
		if(performer.social_session.activity == src)
			performer.social_session.cancel()
		else
			to_chat(performer, span_notice("Finish the current activity first."))
		return FALSE
	if(!performer.client || !can_run_emote(user, TRUE, intentional))
		to_chat(performer, span_warning("I need to be conscious, out of combat and in plain sight."))
		return FALSE
	performer.remove_status_effect(/datum/status_effect/social_pose)
	var/datum/social_session/session = new(src, performer)
	INVOKE_ASYNC(session, TYPE_PROC_REF(/datum/social_session, begin_activity))
	return TRUE

/// Strong references are bounded by the activity. Each participant has a deletion and logout hook.
/datum/social_session
	var/datum/emote/living/social_activity/activity
	var/mob/living/carbon/human/actor
	var/mob/living/carbon/human/partner
	var/exercise_name
	var/repetitions = 0
	var/static/list/stop_signals = list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_SPECIES_LOSS, COMSIG_LIVING_SET_BODY_POSITION, COMSIG_PARENT_QDELETING)

/datum/social_session/New(datum/emote/living/social_activity/request, mob/living/carbon/human/performer)
	..()
	activity = request
	actor = performer
	join_activity(actor)

/datum/social_session/proc/join_activity(mob/living/carbon/human/player)
	player.social_session = src
	RegisterSignal(player, stop_signals, PROC_REF(interrupted))

/datum/social_session/proc/interrupted()
	SIGNAL_HANDLER
	qdel(src)

/datum/social_session/proc/cancel()
	if(!QDELETED(actor))
		if(exercise_name && repetitions)
			announce("finishes [exercise_count()].")
		else
			to_chat(actor, span_notice("The activity ends."))
	if(!QDELETED(partner))
		to_chat(partner, span_notice("The activity ends."))
	qdel(src)

/datum/social_session/Destroy()
	for(var/mob/living/carbon/human/player in list(actor, partner))
		UnregisterSignal(player, stop_signals)
		if(player.social_session == src)
			player.social_session = null
	actor = null
	partner = null
	activity = null
	return ..()

/datum/social_session/proc/active()
	return !QDELETED(src) && !QDELETED(actor) && actor.social_session == src && is_present(actor) && activity.can_run_emote(actor)

/datum/social_session/proc/is_present(mob/living/carbon/human/player)
	return !!player.client

/datum/social_session/proc/prompt_choice(mob/living/carbon/human/player, prompt, title, list/options, timeout, autofocus = TRUE)
	return tgui_alert(player, prompt, title, options, timeout, autofocus)

/datum/social_session/proc/prompt_list(mob/living/carbon/human/player, prompt, title, list/options, timeout)
	return tgui_input_list(player, prompt, title, options, timeout = timeout)

/datum/social_session/proc/begin_activity()
	if(!active())
		qdel(src)
		return
	switch(activity.key)
		if("pushup", "squat", "situp")
			exercise()
		if("handgames")
			choose_game()
		else
			target_gesture()
	if(!QDELETED(src))
		qdel(src)

/datum/social_session/proc/announce(action, summary = null)
	var/line = "[actor.get_emote_name_html()] [action]"
	actor.log_message(action, LOG_EMOTE)
	actor.visible_message(span_italics(line), runechat_message = summary)

/// A shared table allows opponents to sit across from one another. Never accept a remote target by name.
/proc/social_table_between(mob/living/carbon/human/first, mob/living/carbon/human/second)
	for(var/obj/structure/table/table in range(1, first))
		if(get_dist(table, second) <= 1 && first.Adjacent(table) && second.Adjacent(table))
			return TRUE
	return FALSE

/datum/social_session/proc/in_reach(mob/living/carbon/human/other, through_table = FALSE)
	if(!active() || !istype(other) || QDELETED(other) || actor == other || !isturf(other.loc) || actor.z != other.z)
		return FALSE
	if(other.rogue_sneaking || other.m_intent == MOVE_INTENT_SNEAK || actor.is_blind() || !(other in view(through_table ? 2 : 1, actor)))
		return FALSE
	return actor.Adjacent(other) || (through_table && social_table_between(actor, other))

/datum/social_session/proc/eligible(mob/living/carbon/human/other, through_table = FALSE)
	if(!in_reach(other, through_table) || !is_present(other) || !activity.can_run_emote(other) || (other.social_session && other.social_session != src))
		return FALSE
	return actor.social_hands_available() && other.social_hands_available() && !other.is_blind() && (actor in view(2, other))

/datum/social_session/proc/choose_target(through_table = FALSE, paired = FALSE)
	var/list/options = list()
	for(var/mob/living/carbon/human/other in view(through_table ? 2 : 1, actor))
		if(paired ? eligible(other, through_table) : in_reach(other, through_table))
			options += other
	if(!length(options))
		to_chat(actor, span_warning("I can't find anyone within reach."))
		return null
	var/mob/living/carbon/human/chosen = prompt_list(actor, "Choose someone nearby.", activity.activity_name, options, timeout = SOCIAL_PROMPT_TIME)
	if(!chosen || !(chosen in options) || !in_reach(chosen, through_table))
		return null
	return chosen

/datum/social_session/proc/invite(mob/living/carbon/human/other, label, through_table = FALSE)
	if(!eligible(other, through_table))
		return FALSE
	if(!COOLDOWN_FINISHED(actor, social_invitation) || !COOLDOWN_FINISHED(other, social_received_invitation))
		to_chat(actor, span_warning("Give it a moment before another invitation."))
		return FALSE
	COOLDOWN_START(actor, social_invitation, 5 SECONDS)
	COOLDOWN_START(other, social_received_invitation, SOCIAL_PROMPT_TIME)
	var/answer = prompt_choice(other, "[actor] invites you to join in. [label]?", label, list("Accept", "Decline"), timeout = SOCIAL_PROMPT_TIME, autofocus = FALSE)
	if(!eligible(other, through_table))
		return FALSE
	if(answer != "Accept")
		to_chat(actor, span_notice("The invitation went unanswered."))
		return FALSE
	partner = other
	partner.remove_status_effect(/datum/status_effect/social_pose)
	join_activity(partner)
	return TRUE

/// Lean in from opposite sides and play both gestures in the same tick.
/datum/social_session/proc/paired_motion(action)
	actor.face_atom(partner)
	partner.face_atom(actor)
	var/side = actor.x > partner.x ? -1 : 1
	actor.social_motion(action, side)
	partner.social_motion(action, -side)

/datum/social_session/proc/target_gesture()
	var/paired = activity.key == "highfive" || activity.key == "fistbump"
	if(!actor.social_hands_available())
		to_chat(actor, span_warning("I need a free hand."))
		return
	var/mob/living/carbon/human/other = choose_target(paired = paired)
	if(!other || !active() || !actor.social_hands_available())
		return
	if(activity.key == "pat")
		var/where = "back"
		switch(actor.zone_selected)
			if(BODY_ZONE_PRECISE_SKULL)
				where = "forehead"
			if(BODY_ZONE_HEAD)
				where = "cheek"
			if(BODY_ZONE_L_ARM)
				where = "left shoulder"
			if(BODY_ZONE_R_ARM)
				where = "right shoulder"
		announce("pats [other] on the [where].")
		actor.face_atom(other)
		actor.social_motion("pat")
		playsound(other, 'modular_rmh/modular/social_emotes/pat.ogg', 45, FALSE)
		return
	if(!paired || !invite(other, activity.activity_name))
		return
	paired_motion(activity.key)
	if(activity.key == "highfive")
		announce("high-fives [partner]!")
		playsound(actor, 'modular_rmh/sound/emotes/claponce.ogg', 60, FALSE)
	else
		announce("bumps fists with [partner].")
		playsound(actor, 'modular_rmh/modular/social_emotes/pat.ogg', 35, FALSE)

#undef SOCIAL_PROMPT_TIME
