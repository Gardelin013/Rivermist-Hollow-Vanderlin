// The two ladders of sex aftereffects. Each has one meter and shows one status effect at a time.

/datum/aftermath_track
	abstract_type = /datum/aftermath_track
	/// Shown on the scene panel's bar.
	var/name
	var/datum/component/arousal/arousal
	/// The meter, 0 to max_strain.
	var/strain = 0
	var/max_strain = 100
	var/decay_per_minute = 1
	var/last_decay = 0
	/// Step of the ladder now shown; 0 shows nothing.
	var/tier = 0
	/// The status effect of the current step.
	var/datum/status_effect/debuff/aftermath/effect
	/// Status effects of the steps, mildest first, with the strain where each begins and ends.
	var/list/tier_effects
	var/list/tier_starts
	var/list/tier_ends
	/// Told to the owner when the last step fades.
	var/faded_text

/datum/aftermath_track/New(datum/component/arousal/new_arousal)
	arousal = new_arousal
	last_decay = world.time

/datum/aftermath_track/Destroy(force)
	if(!QDELETED(effect))
		qdel(effect)
	effect = null
	arousal = null
	return ..()

/// Adds strain from one climax. The ladder climbs at most one step, however much is added.
/datum/aftermath_track/proc/add_strain(amount)
	settle()
	strain = min(strain + amount, max_strain)
	if(tier + 2 <= length(tier_starts))
		strain = min(strain, get_threshold(tier_starts[tier + 2]) - 1)
	update_tier()

/// Takes strain away at once.
/datum/aftermath_track/proc/ease(amount)
	settle()
	strain = max(strain - amount, 0)
	update_tier()

/// Takes off what has faded since the last call.
/datum/aftermath_track/proc/settle()
	var/minutes = (world.time - last_decay) / (1 MINUTES)
	last_decay = world.time
	if(strain <= 0)
		return
	strain = max(strain - minutes * decay_per_minute * get_rest_multiplier(), 0)
	update_tier()

/datum/aftermath_track/proc/get_rest_multiplier()
	var/mob/living/owner = arousal.parent
	if(length(owner.sex_scene?.get_actions_involving(owner)))
		return 1
	if(owner.IsSleeping())
		return AFTERMATH_SLEEP_MULT
	if(owner.body_position == LYING_DOWN)
		return AFTERMATH_LYING_MULT
	return 1

/datum/aftermath_track/proc/get_threshold(value)
	return value + (arousal.is_nymphomaniac() ? AFTERMATH_NYMPH_LEEWAY : 0)

/datum/aftermath_track/proc/update_tier()
	// Something else removed the effect, such as an admin: the strain goes with it.
	if(tier && QDELETED(effect))
		strain = 0
	var/new_tier = tier
	while(new_tier < length(tier_starts) && strain >= get_threshold(tier_starts[new_tier + 1]))
		new_tier++
	while(new_tier > 0 && (strain <= 0 || strain <= get_threshold(tier_ends[new_tier])))
		new_tier--
	if(new_tier != tier)
		set_tier(new_tier)

/datum/aftermath_track/proc/set_tier(new_tier)
	var/climbing = new_tier > tier
	tier = new_tier
	if(!QDELETED(effect))
		qdel(effect)
	effect = null
	var/mob/living/owner = arousal.parent
	if(!tier)
		to_chat(owner, span_notice(faded_text))
		return
	// One applied by hand, such as from the admin panel, would block the ladder's own.
	owner.remove_status_effect(tier_effects[tier])
	effect = owner.apply_status_effect(tier_effects[tier])
	if(climbing && effect?.onset_text)
		to_chat(owner, span_love(effect.onset_text))

/// The status effect of the current step, or null.
/datum/aftermath_track/proc/get_effect()
	RETURN_TYPE(/datum/status_effect/debuff/aftermath)
	return QDELETED(effect) ? null : effect

/// One bar of the scene panel, or null while the meter is empty.
/datum/aftermath_track/proc/get_ui_data()
	if(strain <= 0)
		return null
	var/datum/status_effect/debuff/aftermath/current = get_effect()
	return list(
		"name" = current?.linked_alert?.name || name,
		"tip" = current?.linked_alert?.desc,
		"pct" = strain / max_strain * 100,
		"harsh" = istype(src, /datum/aftermath_track/undoing),
	)

/// Bodily tiredness. Rest cures it, and it leaves the mind alone.
/datum/aftermath_track/weariness
	name = "Weariness"
	max_strain = WEARINESS_MAX
	decay_per_minute = WEARINESS_DECAY_PER_MINUTE
	tier_effects = list(
		/datum/status_effect/debuff/aftermath/tender,
		/datum/status_effect/debuff/aftermath/loinspent,
		/datum/status_effect/debuff/aftermath/worn_out,
	)
	tier_starts = list(20, 45, 80)
	tier_ends = list(8, 28, 58)
	faded_text = "The last of the soreness fades. I feel rested again."

/// Loss of self from harsh handling.
/datum/aftermath_track/undoing
	name = "Undoing"
	max_strain = UNDOING_MAX
	decay_per_minute = UNDOING_DECAY_PER_MINUTE
	tier_effects = list(
		/datum/status_effect/debuff/aftermath/reeling,
		/datum/status_effect/debuff/aftermath/cumbrained,
		/datum/status_effect/debuff/aftermath/cumbrained/orgasmbroken,
	)
	tier_starts = list(14, 40, 65)
	tier_ends = list(5, 24, 44)
	faded_text = "My head clears. I feel like myself again."

// ---- What a climax leaves behind ----

/datum/component/arousal
	/// Bodily tiredness; made by the first climax.
	var/datum/aftermath_track/weariness/weariness
	/// Loss of self; made by the first harsh climax.
	var/datum/aftermath_track/undoing/undoing
	COOLDOWN_DECLARE(aftercare_cooldown)

/// Always some weariness, and undoing when the climax was harsh.
/datum/component/arousal/proc/apply_aftermath(datum/sex_action/action, mob/living/action_initiator, mob/living/action_target, atom/action_performer)
	var/mob/living/user = parent
	var/sources = find_undoing_sources(action, action_initiator, action_target, action_performer)
	last_climax_harsh = !!sources
	// Lust-fed beings never tire and never come undone.
	if(HAS_TRAIT(user, TRAIT_LUSTFUL_STAMINA))
		return
	var/since_last = last_ejaculation_time ? world.time - last_ejaculation_time : INFINITY
	// AI mobs do not tire, so their scenes never drag.
	var/tires = !is_ai_body()
	if(tires)
		if(!weariness)
			weariness = new(src)
		weariness.add_strain(get_weariness_gain(since_last, action, takes_act_pace(action, action_performer)))
	if(sources)
		come_undone(sources, since_last)
		return
	if(!tires)
		return
	if(weariness.tier < WEARINESS_TIER_WORN_OUT)
		user.apply_status_effect(/datum/status_effect/buff/afterglow)
	var/mark_type = get_rough_mark(action, action_performer)
	if(mark_type)
		user.apply_status_effect(mark_type)

/datum/component/arousal/proc/come_undone(sources, since_last)
	var/mob/living/user = parent
	user.remove_status_effect(/datum/status_effect/buff/afterglow)
	if(!undoing)
		undoing = new(src)
	// The first harsh climax leaves no mark, so the effects do not all land at once.
	var/leaves_mark = undoing.tier > 0
	undoing.add_strain(get_undoing_gain(since_last))
	if(sources & UNDOING_SOURCE_MOB)
		user.apply_ridden_hard()
	else if(leaves_mark)
		var/mark_type = pick_undoing_mark(sources)
		if(mark_type)
			user.apply_status_effect(mark_type)
	if(undoing.strain >= UNDOING_BREAKING_POINT)
		user.apply_status_effect(/datum/status_effect/debuff/nympho_addiction)

/// The harsh sources of an act for this body, whoever its participants are; none means it is tender or ordinary.
/datum/component/arousal/proc/find_undoing_sources(datum/sex_action/action, mob/living/action_initiator, mob/living/action_target, atom/action_performer)
	return get_undoing_sources(action, get_sex_instigator(parent, action_initiator, action_target, action_performer), takes_act_pace(action, action_performer))

/// UNDOING_SOURCE_* flags for an act driven by the instigator, if there is one.
/datum/component/arousal/proc/get_undoing_sources(datum/sex_action/action, mob/living/instigator, takes_pace)
	. = NONE
	if(instigator?.is_hostile_sex_instigator())
		. |= instigator.is_player_sex_partner() ? UNDOING_SOURCE_COMBAT : UNDOING_SOURCE_MOB
	if(takes_pace)
		if(action.force >= UNDOING_FORCE_MIN)
			. |= UNDOING_SOURCE_FORCE
		if(action.speed >= UNDOING_SPEED_MIN)
			. |= UNDOING_SOURCE_SPEED
	var/mob/living/user = parent
	if(user.get_cached_come_undone())
		. |= UNDOING_SOURCE_CHOICE

/// TRUE when this body takes the act's pace: a partner sets it, or the performer works their own body with it.
/datum/component/arousal/proc/takes_act_pace(datum/sex_action/action, atom/performer)
	if(!action)
		return FALSE
	return performer != parent || action.flipped || action.action_target == parent

/datum/component/arousal/proc/get_weariness_gain(since_last, datum/sex_action/action, takes_pace)
	. = WEARINESS_PER_CLIMAX
	if(since_last <= WEARINESS_QUICK_WINDOW)
		. += WEARINESS_QUICK_GAIN
	else if(since_last <= WEARINESS_RECENT_WINDOW)
		. += WEARINESS_RECENT_GAIN
	if(action && !takes_pace && (action.force >= UNDOING_FORCE_MIN || action.speed >= UNDOING_SPEED_MIN))
		. += WEARINESS_EXERTION_GAIN

/datum/component/arousal/proc/get_undoing_gain(since_last)
	. = UNDOING_PER_CLIMAX
	if(since_last <= UNDOING_QUICK_WINDOW)
		. += UNDOING_QUICK_GAIN
	else if(since_last <= UNDOING_SOON_WINDOW)
		. += UNDOING_SOON_GAIN
	else if(since_last <= UNDOING_RECENT_WINDOW)
		. += UNDOING_RECENT_GAIN
	if(edging_charge >= UNDOING_PENT_UP_EDGING)
		. += UNDOING_PENT_UP_GAIN
	if(arousal >= UNDOING_HIGH_AROUSAL)
		. += UNDOING_HIGH_AROUSAL_GAIN

/// The mark the harsh source leaves on the body, or null.
/datum/component/arousal/proc/pick_undoing_mark(sources)
	if(sources & UNDOING_SOURCE_COMBAT)
		return /datum/status_effect/debuff/undoing_mark/cowed
	var/list/marks = list()
	if(sources & UNDOING_SOURCE_FORCE)
		marks += /datum/status_effect/debuff/undoing_mark/weak_kneed
	if(sources & UNDOING_SOURCE_SPEED)
		marks += /datum/status_effect/debuff/undoing_mark/raw_nerves
	return length(marks) ? pick(marks) : null

/// The mild mark of rough penetration, by side: the one taking it, or the one doing the work.
/datum/component/arousal/proc/get_rough_mark(datum/sex_action/action, atom/performer)
	if(!action || action.get_scene_interaction() != SEX_SCENE_INTERACTION_PENETRATION)
		return null
	if(action.force < SEX_FORCE_HIGH && action.speed < SEX_SPEED_HIGH)
		return null
	var/role = action.action_user == parent ? action.get_scene_user_role() : action.get_scene_target_role()
	if(role == SEX_SCENE_ROLE_RECEIVER)
		return /datum/status_effect/debuff/weariness_mark/bow_legged
	return performer == parent ? /datum/status_effect/debuff/weariness_mark/aching_hips : null

// ---- What the aftereffects change ----

/datum/component/arousal/proc/is_nymphomaniac()
	var/mob/living/user = parent
	return HAS_TRAIT(user, TRAIT_NYMPHO_CURSE) || user.has_quirk(/datum/quirk/negative/addiction/lovefiend)

/// Scales incoming pleasure by the aftereffects this body carries, and voices them now and then.
/datum/component/arousal/proc/get_aftermath_multiplier()
	. = 1
	var/mob/living/user = parent
	// Coming undone drowns out tiredness.
	var/datum/status_effect/debuff/aftermath/effect = undoing?.get_effect() || weariness?.get_effect()
	if(effect)
		var/nymphomaniac = is_nymphomaniac()
		. *= nymphomaniac ? effect.nymph_arousal_multiplier : effect.arousal_multiplier
		if(effect.aches)
			refresh_aching()
		if(prob(15))
			to_chat(user, span_love(pick(nymphomaniac ? effect.nymph_act_lines : effect.act_lines)))
	var/datum/status_effect/debuff/undoing_mark/mark = user.has_status_effect(/datum/status_effect/debuff/undoing_mark)
	if(mark)
		. *= mark.arousal_multiplier
	if(user.has_status_effect(/datum/status_effect/edging_overstimulation))
		. *= 1.5
		if(prob(15))
			to_chat(user, span_love(pick("I'm too sensitive!", "There's too much pleasure!")))

/// Someone this far undone cannot hold their climax back.
/datum/component/arousal/proc/can_hold_back()
	return undoing?.tier < UNDOING_TIER_CUM_BRAINED

/// Too tired to stay aroused without effort.
/datum/component/arousal/proc/is_spent()
	return weariness?.tier >= WEARINESS_TIER_SPENT

/// Fades both ladders and cools a spent body down.
/datum/component/arousal/proc/handle_aftermath(seconds_per_tick)
	weariness?.settle()
	undoing?.settle()
	if(arousal > 0 && arousal <= WEARINESS_AROUSAL_DRAIN_LIMIT && is_spent())
		adjust_arousal(parent, -WEARINESS_AROUSAL_DRAIN * seconds_per_tick)

/datum/component/arousal/proc/clear_aftermath()
	QDEL_NULL(weariness)
	QDEL_NULL(undoing)

/datum/component/arousal/proc/on_fully_healed(datum/source, heal_flags)
	SIGNAL_HANDLER
	if(heal_flags & HEAL_STATUS)
		clear_aftermath()

/// Bars for the scene panel.
/datum/component/arousal/proc/get_aftermath_ui_data()
	var/list/bars = list()
	for(var/datum/aftermath_track/track in list(weariness, undoing))
		var/list/bar = track.get_ui_data()
		if(bar)
			bars += list(bar)
	var/list/recovery = get_recovery_ui_data()
	if(recovery)
		bars += list(recovery)
	return bars

/// A hug from someone not looking for a fight helps a body that came undone back to itself.
/mob/living/proc/receive_aftercare(mob/living/carer)
	var/datum/component/arousal/arousal = GetComponent(/datum/component/arousal)
	if(!istype(carer) || carer == src || carer.cmode || !arousal?.undoing?.tier || !COOLDOWN_FINISHED(arousal, aftercare_cooldown))
		return FALSE
	COOLDOWN_START(arousal, aftercare_cooldown, AFTERCARE_COOLDOWN)
	to_chat(src, span_notice("Held close, I come back to myself a little."))
	to_chat(carer, span_notice("[src] steadies a little in my arms."))
	arousal.undoing.ease(AFTERCARE_EASE)
	return TRUE

// ---- Who drives the climax ----

/// The other body driving a climax, or null when the climaxer drives it alone. The performer may be an item or furniture.
/proc/get_sex_instigator(mob/living/climaxer, mob/living/first_participant, mob/living/second_participant, atom/performer)
	if(isliving(performer))
		return performer == climaxer ? null : performer
	for(var/mob/living/participant in list(first_participant, second_participant))
		if(participant != climaxer)
			return participant
	return null

/// TRUE for a player's body, also while its player is disconnected.
/mob/living/proc/is_player_sex_partner()
	return !!client || is_disconnected_player_erp_body()

/// TRUE when sex this mob drives is hostile: an AI mob's always is, a player's only in combat mode.
/mob/living/proc/is_hostile_sex_instigator()
	return horny_defeat_instigator_counts(is_player_sex_partner(), cmode)
