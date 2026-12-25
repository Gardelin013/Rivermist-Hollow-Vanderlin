// How fast climaxes come and how soon the next one can. Harsh sex and AI mobs always run at full speed.

/datum/component/arousal
	/// TRUE when the last act this body felt was harsh for it.
	var/act_is_harsh = FALSE
	/// TRUE when the last climax was harsh, so what follows it keeps the harsh pace.
	var/last_climax_harsh = FALSE

/datum/component/arousal/proc/is_ai_body()
	var/mob/living/user = parent
	return user.ai_controller && !user.client

/// TRUE for bodies with no penis of their own; AI mobs never count, or their scenes would drag.
/datum/component/arousal/proc/has_slow_pace()
	var/mob/living/user = parent
	return !is_ai_body() && !user.has_real_penis()

/// Scales the climax progress this body gains from acts and from staying aroused.
/datum/component/arousal/proc/get_build_up_multiplier()
	if(act_is_harsh || is_ai_body())
		return 1
	if(is_recovering())
		return 0
	return CLIMAX_PACE * (has_slow_pace() ? SLOW_PACE_BUILD_UP : 1)

/// Share of the arousal left after a climax; leftover edging raises it.
/datum/component/arousal/proc/get_kept_arousal_share()
	. = arousal_falloff_coeff + edging_charge / MAX_EDGING
	if(has_slow_pace() && !last_climax_harsh)
		return min(., SLOW_PACE_KEPT_AROUSAL)

/// How much leftover edging shortens the wait for the next climax.
/datum/component/arousal/proc/get_climax_wait_cut(cooldown)
	if(has_slow_pace() && !last_climax_harsh)
		return 0
	return clamp(edging_charge, 0, max(cooldown - 10, 0))

// ---- The recovery a player chooses ----

/datum/erp_preference/numeric/climax_recovery
	name = "Recovery after a climax"
	description = "Seconds before your body can climax again or start building toward it. Aphrodisiacs shorten it, valerian tea draws it out and harsh sex ignores it"
	category = "Body"
	min_value = CLIMAX_RECOVERY_MIN
	max_value = CLIMAX_RECOVERY_MAX
	default_numeric = CLIMAX_RECOVERY_MIN
	step_size = 10

/// Time this body's player wants between climaxes.
/mob/living/proc/get_cached_climax_recovery()
	refresh_erp_preference_cache()
	return cached_climax_recovery

/// Share of the chosen recovery still to go, 0 to 1; always 0 when it is no longer than the wait every body has.
/datum/component/arousal/proc/get_recovery_left()
	if(!last_ejaculation_time)
		return 0
	var/mob/living/user = parent
	var/recovery = user.get_cached_climax_recovery()
	if(recovery <= ORGASM_COOLDOWN_TIME)
		return 0
	recovery /= get_reagent_sensitivity()
	return max(1 - (world.time - last_ejaculation_time) / recovery, 0)

/// TRUE while the chosen recovery holds the next climax back.
/datum/component/arousal/proc/is_recovering()
	return !act_is_harsh && get_recovery_left() > 0

/// The scene panel's bar for a running recovery, or null.
/datum/component/arousal/proc/get_recovery_ui_data()
	var/left = get_recovery_left()
	if(!left)
		return null
	return list(
		"name" = "Recovering",
		"tip" = "My body needs a while before another climax can build up.",
		"pct" = left * 100,
		"harsh" = FALSE,
	)
