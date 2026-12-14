// Handgames from Azure Peak, adapted to Rivermist's attributes and stamina.
// The players consent to a specific game. Only a completed round reveals their choices.
#define SOCIAL_RPS "Rock, Paper, Scissors"
#define SOCIAL_ARM "Arm Wrestling"
#define SOCIAL_SLAP "Slap Hands"
#define SOCIAL_THUMB "Thumb War"
#define SOCIAL_CHOICE_TIME (12 SECONDS)

/datum/social_session/proc/playing(at_table = FALSE)
	return !QDELETED(src) && !QDELETED(partner) && partner.social_session == src && eligible(partner, TRUE) && (!at_table || social_table_between(actor, partner))

/datum/social_session/proc/choose_game()
	if(!actor.social_hands_available())
		to_chat(actor, span_warning("I need a free hand to play."))
		return
	var/static/list/games = list(SOCIAL_RPS, SOCIAL_ARM, SOCIAL_SLAP, SOCIAL_THUMB)
	var/game = prompt_list(actor, "Pick a game. Arm wrestling requires a shared table and takes stamina.", "Hand Games", games, timeout = SOCIAL_CHOICE_TIME)
	if(!(game in games) || !active())
		return
	var/mob/living/carbon/human/other = choose_target(TRUE, TRUE)
	if(!other || !active())
		return
	if(game == SOCIAL_ARM && !social_table_between(actor, other))
		to_chat(actor, span_warning("We both need to be at the same table."))
		return
	if(!invite(other, game, TRUE) || !playing(game == SOCIAL_ARM))
		return
	switch(game)
		if(SOCIAL_RPS)
			play_rps()
		if(SOCIAL_ARM)
			arm_wrestle()
		if(SOCIAL_SLAP)
			play_quick_game(TRUE)
		if(SOCIAL_THUMB)
			play_quick_game(FALSE)

/// +1 means the first player's win, -1 the other player's win, 0 a draw.
/proc/social_rps_result(first, second)
	var/static/list/beats = list("Rock" = "Scissors", "Scissors" = "Paper", "Paper" = "Rock")
	if(!(first in beats) || !(second in beats))
		return null
	if(first == second)
		return 0
	return beats[first] == second ? 1 : -1

/datum/social_session/proc/play_rps()
	var/static/list/signs = list("Rock", "Paper", "Scissors")
	var/first = prompt_choice(actor, "Choose your sign in secret.", SOCIAL_RPS, signs, timeout = SOCIAL_CHOICE_TIME)
	if(!playing() || !(first in signs))
		return
	var/second = prompt_choice(partner, "Choose your sign in secret.", SOCIAL_RPS, signs, timeout = SOCIAL_CHOICE_TIME)
	if(!playing() || !(second in signs))
		return
	var/result = social_rps_result(first, second)
	var/outcome = "A draw!"
	if(result)
		outcome = "[result > 0 ? actor : partner] wins!"
	actor.social_glyph(LOWER_TEXT(first), 2 SECONDS)
	partner.social_glyph(LOWER_TEXT(second), 2 SECONDS)
	announce("shows [LOWER_TEXT(first)] and [partner] shows [LOWER_TEXT(second)]. [outcome]")

/datum/social_session/proc/play_quick_game(slap)
	var/symbol = slap ? "slaphands" : "thumbwar"
	announce(slap ? "holds out both palms to challenge [partner]." : "locks thumbs with [partner].")
	paired_motion(symbol)
	sleep(2 SECONDS)
	if(!playing())
		return
	var/first = 1
	var/second = 1
	if(slap)
		first = max(1, GET_MOB_ATTRIBUTE_VALUE(actor, STAT_SPEED) + GET_MOB_ATTRIBUTE_VALUE(actor, STAT_PERCEPTION))
		second = max(1, GET_MOB_ATTRIBUTE_VALUE(partner, STAT_SPEED) + GET_MOB_ATTRIBUTE_VALUE(partner, STAT_PERCEPTION))
		playsound(actor, 'sound/foley/slap.ogg', 35, FALSE)
	var/mob/living/carbon/human/winner = rand(1, first + second) <= first ? actor : partner
	var/mob/living/carbon/human/loser = winner == actor ? partner : actor
	winner.social_motion("winner")
	if(slap)
		announce("and [partner] play slap hands. [winner] taps [loser]'s hand first!")
	else
		announce("and [partner] wrestle thumbs. [winner] pins [loser]'s thumb!")

/// Stop short of the real exhaustion penalty. Armour, injuries and skills also affect exercise.
/mob/living/carbon/human/proc/can_spend_social_stamina(cost)
	if(HAS_TRAIT(src, TRAIT_NOSTAMINA))
		return TRUE
	return stamina + cost + 1 < maximum_stamina && energy > 0

/datum/social_session/proc/arm_wrestle()
	announce("locks hands with [partner] across the table.")
	var/lead = 0
	for(var/round_index in 1 to 10)
		if(!playing(TRUE))
			return
		if(round_index % 2)
			paired_motion("armwrestle")
		sleep(1 SECONDS)
		if(!playing(TRUE))
			return
		var/strength_gap = GET_MOB_ATTRIBUTE_VALUE(actor, STAT_STRENGTH) - GET_MOB_ATTRIBUTE_VALUE(partner, STAT_STRENGTH)
		var/first_cost = 6 + max(0, -strength_gap)
		var/second_cost = 6 + max(0, strength_gap)
		var/first_ready = actor.can_spend_social_stamina(first_cost)
		var/second_ready = partner.can_spend_social_stamina(second_cost)
		if(!first_ready || !second_ready)
			lead = first_ready - second_ready
			break
		actor.adjust_stamina(first_cost)
		if(!playing(TRUE))
			return
		partner.adjust_stamina(second_cost)
		if(!playing(TRUE))
			return
		var/push = strength_gap + rand(-5, 5)
		if(push)
			lead += push > 0 ? 1 : -1
		if(abs(lead) >= 3)
			break
		var/standing = lead ? "[lead > 0 ? actor : partner] leads" : "even"
		actor.balloon_alert_to_viewers(standing, standing, 3)
	if(!lead)
		announce("and [partner] release their grip. A draw!")
		return
	var/mob/living/carbon/human/winner = lead > 0 ? actor : partner
	winner.social_motion("winner")
	announce("and [partner] finish arm wrestling. [winner] wins!")

#undef SOCIAL_RPS
#undef SOCIAL_ARM
#undef SOCIAL_SLAP
#undef SOCIAL_THUMB
#undef SOCIAL_CHOICE_TIME
