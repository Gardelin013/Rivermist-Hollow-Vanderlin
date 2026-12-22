// Phobia holder: the component that watches, listens and makes a human react to their fears.

/// Every active holder, for events that reach everyone nearby.
GLOBAL_LIST_EMPTY(phobia_holders)

/// Sanitized copy of a phobia's settings: list("reactions", "emotes", "custom", "cooldown",
/// "progression", "philia"). With [source], triggers the fear can never fire are dropped and a
/// Philia needs a living fear.
/proc/sanitize_phobia_config(list/config, datum/phobia_source/source)
	if(!islist(config))
		config = list()
	var/usable = source ? source.usable_triggers() : PHOBIA_TRIGGER_ALL
	var/list/clean_reactions = list()
	var/list/raw_reactions = config["reactions"]
	if(islist(raw_reactions))
		for(var/reaction_id in raw_reactions)
			var/datum/phobia_reaction/reaction = GLOB.phobia_reactions[GLOB.phobia_reaction_aliases["[reaction_id]"] || "[reaction_id]"]
			var/triggers = raw_reactions[reaction_id]
			if(!reaction || !isnum(triggers))
				continue
			triggers = round(triggers) & reaction.allowed_triggers & usable
			if(triggers)
				clean_reactions[reaction.id] |= triggers
	var/list/clean_emotes = list()
	var/list/raw_emotes = config["emotes"]
	if(islist(raw_emotes))
		for(var/emote_key in raw_emotes)
			emote_key = GLOB.phobia_emote_aliases["[emote_key]"] || "[emote_key]"
			if((emote_key in GLOB.phobia_emote_keys) && !(emote_key in clean_emotes) && length(clean_emotes) < PHOBIA_MAX_EMOTES)
				clean_emotes += emote_key
	var/cooldown = config["cooldown"]
	cooldown = isnum(cooldown) ? clamp(round(cooldown), PHOBIA_COOLDOWN_MIN, PHOBIA_COOLDOWN_MAX) : PHOBIA_COOLDOWN_DEFAULT
	var/progression = text2num("[config["progression"]]") ? 1 : 0
	var/philia = (progression && text2num("[config["philia"]]") && (!source || source.philia_capable)) ? 1 : 0
	return list(
		"reactions" = clean_reactions,
		"emotes" = clean_emotes,
		"custom" = sanitize_phobia_custom_emote(config["custom"]),
		"cooldown" = cooldown,
		"progression" = progression,
		"philia" = philia,
	)

/// Custom emote text as stored: one line, no markup, capped. Empty when unusable.
/proc/sanitize_phobia_custom_emote(text)
	if(!istext(text))
		return ""
	text = replacetext(replacetext(text, "\n", " "), ascii2text(13), "")
	text = trim(STRIP_HTML_SIMPLE(STRIP_HTML_FULL(text, MAX_MESSAGE_LEN), PHOBIA_CUSTOM_EMOTE_MAX + 1))
	if(!length(text))
		return ""
	if(config.ic_filter_regex && findtext(text, config.ic_filter_regex))
		return ""
	return text

/// Settings of a phobia freshly added in the creator.
/proc/default_phobia_config(datum/phobia_source/source)
	return sanitize_phobia_config(list(
		"reactions" = list("shiver" = PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_EXAMINE | PHOBIA_TRIGGER_HEARING),
	), source)

/// Quirk points of one phobia: the severity of its harshest reaction that fires on its own,
/// on sight or on hearing. Examine-only reactions are the character's own choice and score nothing.
/proc/phobia_config_points(list/config, datum/phobia_source/source)
	. = 0
	var/involuntary = source.usable_triggers() & (PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_HEARING)
	var/list/reactions = config["reactions"]
	for(var/reaction_id in reactions)
		var/datum/phobia_reaction/reaction = GLOB.phobia_reactions[reaction_id]
		if(reaction && (reactions[reaction_id] & involuntary))
			. = max(., reaction.severity)

/// Sends [event] to everyone within [range] of [origin] who fears it.
/// [needs_sight] limits it to those who can see [origin]; [source_mob] itself is skipped.
/proc/phobia_broadcast_event(event, atom/origin, range = PHOBIA_SIGHT_RANGE, mob/source_mob, needs_sight = FALSE)
	var/turf/center = get_turf(origin)
	if(!center || !length(GLOB.phobia_holders))
		return
	for(var/datum/component/phobia_holder/holder as anything in GLOB.phobia_holders)
		var/mob/living/carbon/human/owner = holder.parent
		if(owner == source_mob)
			continue
		var/turf/owner_turf = get_turf(owner)
		if(!owner_turf || owner_turf.z != center.z || get_dist(owner_turf, center) > range)
			continue
		if(needs_sight && (owner.is_blind() || !(origin in view(range, owner)) || (isliving(origin) && !phobia_can_see_mob(owner, origin))))
			continue
		holder.on_event(event, origin)

/// TRUE when [owner] can make out [target]. view() still lists sneakers in the shadows and the
/// magically invisible, who are faded out rather than hidden from BYOND.
/proc/phobia_can_see_mob(mob/living/owner, mob/living/target)
	if(target.invisibility > owner.see_invisible)
		return FALSE
	return !target.rogue_sneaking && target.alpha > 100 && !HAS_TRAIT(target, TRAIT_IMPERCEPTIBLE)

/// TRUE when [thing] is a dead body: it unsettles instead of scaring.
/proc/phobia_is_corpse(atom/thing)
	var/mob/living/body = thing
	return isliving(body) && body.stat == DEAD

/datum/stress_event/phobia_corpse
	desc = span_red("I saw the body of something I fear.")
	stress_change = 2
	timer = 2 MINUTES

/// TRUE when [owner] has a Philia for [target].
/proc/phobia_has_philia_for(mob/living/owner, atom/target)
	if(!isliving(target) || target == owner)
		return FALSE
	var/datum/component/phobia_holder/holder = owner.GetComponent(/datum/component/phobia_holder)
	if(!holder)
		return FALSE
	for(var/datum/phobia/phobia as anything in holder.phobias)
		if(phobia.philia && phobia.source.mob_scares(target, owner))
			return TRUE
	return FALSE

/mob/living/carbon/human/proc/add_phobia(source_id, list/config, origin)
	var/datum/phobia_source/source = get_phobia_source(source_id)
	if(!source)
		return null
	var/datum/component/phobia_holder/holder = LoadComponent(/datum/component/phobia_holder)
	return holder?.add_phobia(source, config, origin)

/mob/living/carbon/human/proc/remove_phobias_from(origin)
	var/datum/component/phobia_holder/holder = GetComponent(/datum/component/phobia_holder)
	holder?.remove_phobias_from(origin)

/// A Philia keeps its owner from harming its object, the same way the party guard spares allies.
/mob/living/carbon/human/spares_ally(atom/victim, feedback = FALSE)
	if(..())
		return TRUE
	if(!phobia_has_philia_for(src, victim))
		return FALSE
	var/datum/component/phobia_holder/holder = GetComponent(/datum/component/phobia_holder)
	if(feedback && world.time >= holder.next_spare_message_at)
		holder.next_spare_message_at = world.time + 5 SECONDS
		to_chat(src, span_love("I can't bring myself to hurt [victim]."))
	return TRUE

/// One fear of one character, with its settings and timers.
/datum/phobia
	var/datum/component/phobia_holder/holder
	var/datum/phobia_source/source
	/// Who added it: PHOBIA_ORIGIN_PREFS or a brain trauma's tag.
	var/origin
	/// Reaction id = PHOBIA_TRIGGER_* flags.
	var/list/reactions
	var/list/emotes
	var/custom_emote
	/// Repeat delay of sight and hearing reactions, in deciseconds.
	var/cooldown
	/// Scares may make the character braver.
	var/progression = FALSE
	/// Enough bravery turns the fear into a Philia instead of ending it.
	var/philia_enabled = FALSE
	/// Successful bravery rolls so far.
	var/progress = 0
	var/next_progress_roll_at = 0
	/// The fear has faded.
	var/overcome = FALSE
	/// The fear has turned into attraction.
	var/philia = FALSE
	var/next_trigger_at = 0
	var/next_examine_at = 0
	/// Reaction id = world.time it may run again.
	var/list/next_reaction_at
	/// Next entry of the emote rotation.
	var/emote_index = 1

/datum/phobia/New(datum/component/phobia_holder/holder, datum/phobia_source/source, list/config, origin)
	. = ..()
	src.holder = holder
	src.source = source
	src.origin = origin
	var/list/clean = sanitize_phobia_config(config, source)
	reactions = clean["reactions"]
	emotes = clean["emotes"]
	custom_emote = clean["custom"]
	cooldown = clean["cooldown"] SECONDS
	progression = clean["progression"]
	philia_enabled = clean["philia"]

/datum/phobia/Destroy(force)
	holder = null
	source = null
	return ..()

/// Reacts to [reason]. [kind] is one PHOBIA_TRIGGER_* flag; [notice] is the private line shown with the dread.
/datum/phobia/proc/trigger(kind, atom/reason, notice)
	var/mob/living/carbon/human/owner = holder?.parent
	if(overcome || !owner || !holder.can_be_scared(owner))
		return
	var/full_trigger = TRUE
	if(kind == PHOBIA_TRIGGER_EXAMINE)
		if(world.time < next_examine_at)
			return
		next_examine_at = world.time + PHOBIA_EXAMINE_FLOOR
		full_trigger = world.time >= next_trigger_at
	else if(world.time < next_trigger_at)
		return
	if(full_trigger)
		next_trigger_at = world.time + cooldown
	if(philia)
		philia_react(owner, reason, full_trigger)
		return
	var/list/coping = phobia_active_coping(owner)
	if(coping && prob(coping[2]))
		if(full_trigger)
			holder.note_coping(coping[1])
		return
	if(full_trigger)
		owner.add_stress(/datum/stress_event/phobia)
		if(notice)
			to_chat(owner, span_warning(notice))
	play_emote(owner)
	for(var/reaction_id in reactions)
		if(!(reactions[reaction_id] & kind))
			continue
		var/datum/phobia_reaction/reaction = GLOB.phobia_reactions[reaction_id]
		if(!reaction)
			continue
		if(!(kind == PHOBIA_TRIGGER_EXAMINE && reaction.free_on_examine))
			if(world.time < LAZYACCESS(next_reaction_at, reaction_id))
				continue
			if(reaction.hard_cc && world.time < holder.next_hard_cc_at)
				continue
			LAZYSET(next_reaction_at, reaction_id, world.time + max(cooldown, reaction.min_cooldown))
			if(reaction.hard_cc)
				holder.next_hard_cc_at = world.time + PHOBIA_HARD_CC_LOCK
		reaction.react(owner, reason, holder)
		if(QDELETED(src) || QDELETED(owner))
			return
	if(full_trigger && progression && world.time >= next_progress_roll_at)
		next_progress_roll_at = world.time + PHOBIA_PROGRESS_COOLDOWN
		roll_progress(owner)

/// A dead [body] of what the owner fears: unease that weighs on the mood, without reactions,
/// cooldown or bravery rolls. A Philia is indifferent to it.
/datum/phobia/proc/unsettle(atom/body)
	var/mob/living/carbon/human/owner = holder?.parent
	if(overcome || philia || !owner || !holder.can_be_scared(owner))
		return
	if(!owner.has_stress_type(/datum/stress_event/phobia_corpse))
		to_chat(owner, span_warning("Even dead, \the [body] makes my skin crawl."))
	owner.add_stress(/datum/stress_event/phobia_corpse)

/// Plays the next chosen emote; the custom text takes its turn after the standard ones.
/datum/phobia/proc/play_emote(mob/living/carbon/human/owner)
	var/count = length(emotes) + (custom_emote ? 1 : 0)
	if(!count)
		return
	if(emote_index > count)
		emote_index = 1
	if(emote_index <= length(emotes))
		phobia_play_emote(owner, emotes[emote_index])
	else
		phobia_emote(owner, custom_emote)
	emote_index++

/// One bravery roll against Endurance. Enough successes end the fear, or turn it into a Philia.
/// Returns TRUE on a success.
/datum/phobia/proc/roll_progress(mob/living/carbon/human/owner)
	if(overcome || philia)
		return FALSE
	var/endurance = GET_MOB_ATTRIBUTE_VALUE(owner, STAT_ENDURANCE) || 10
	if(!prob(clamp(10 + (endurance - 10) * 3, 5, 40)))
		return FALSE
	progress++
	var/fear_name = LOWER_TEXT(source.name)
	if(progress < PHOBIA_PROGRESS_STEPS)
		if(philia_enabled)
			to_chat(owner, span_love("My fear of [fear_name] is turning into something else..."))
		else
			to_chat(owner, span_notice("My fear of [fear_name] grows a little weaker."))
		return TRUE
	if(philia_enabled && source.philia_capable)
		philia = TRUE
		to_chat(owner, span_love("My fear of [fear_name] has turned into longing."))
	else
		overcome = TRUE
		to_chat(owner, span_notice("I am no longer afraid of [fear_name]."))
	return TRUE

/// A Philia's answer to its object: a fond emote, and on a full trigger arousal and a heart.
/datum/phobia/proc/philia_react(mob/living/carbon/human/owner, atom/reason, full_trigger)
	if(full_trigger)
		SEND_SIGNAL(owner, COMSIG_SEX_ADJUST_AROUSAL, PHOBIA_PHILIA_AROUSAL)
		new /obj/effect/temp_visual/love_heart(get_turf(owner))
		to_chat(owner, span_love(reason ? "\The [reason] makes my heart flutter." : "My heart flutters."))
	var/static/list/fond_emotes = list("blush", "smile", "giggle", "sigh")
	var/mob/living/target = isliving(reason) ? reason : null
	// Moaning is kept for creatures and other bodies no one plays.
	if(target && !target.client && !target.mind && prob(30))
		owner.emote("moan", forced = TRUE)
	else
		owner.emote(pick(fond_emotes), forced = TRUE)

/datum/component/phobia_holder
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/list/datum/phobia/phobias = list()
	var/next_scan_at = 0
	/// After a reaction that stuns or knocks out, others wait until this world.time.
	var/next_hard_cc_at = 0
	var/turf/last_turf
	var/sweat_timer
	var/hesitation_timer
	var/cower_timer
	/// Coping method id = scares it kept away, toward a habit.
	var/list/coping_uses
	var/next_spare_message_at = 0

/datum/component/phobia_holder/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/phobia_holder/RegisterWithParent()
	RegisterSignal(parent, COMSIG_LIVING_LIFE, PROC_REF(on_life))
	RegisterSignal(parent, COMSIG_MOB_EXAMINATE, PROC_REF(on_examinate))
	RegisterSignal(parent, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))
	GLOB.phobia_holders += src

/datum/component/phobia_holder/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_LIVING_LIFE, COMSIG_MOB_EXAMINATE, COMSIG_MOVABLE_HEAR))
	GLOB.phobia_holders -= src
	end_timed_effects()

/datum/component/phobia_holder/Destroy(force)
	QDEL_LIST(phobias)
	last_turf = null
	return ..()

/datum/component/phobia_holder/proc/add_phobia(datum/phobia_source/source, list/config, origin)
	for(var/datum/phobia/existing as anything in phobias)
		if(existing.source == source && existing.origin == origin)
			return existing
	var/datum/phobia/phobia = new(src, source, config, origin)
	phobias += phobia
	return phobia

/datum/component/phobia_holder/proc/remove_phobias_from(origin)
	for(var/datum/phobia/phobia as anything in phobias.Copy())
		if(phobia.origin != origin)
			continue
		phobias -= phobia
		qdel(phobia)
	if(!length(phobias))
		qdel(src)

/datum/component/phobia_holder/proc/can_be_scared(mob/living/carbon/human/owner)
	return owner.stat == CONSCIOUS && !HAS_TRAIT(owner, TRAIT_FEARLESS)

/datum/component/phobia_holder/proc/on_life(datum/source, seconds, times_fired)
	SIGNAL_HANDLER
	if(world.time < next_scan_at)
		return
	next_scan_at = world.time + PHOBIA_SCAN_INTERVAL
	INVOKE_ASYNC(src, PROC_REF(scan))

/// Checks the surroundings, then what the owner can see, for every phobia not cooling down.
/datum/component/phobia_holder/proc/scan()
	var/mob/living/carbon/human/owner = parent
	if(QDELETED(owner) || !can_be_scared(owner))
		return
	var/turf/here = get_turf(owner)
	var/moved = here != last_turf
	last_turf = here
	var/list/seen
	var/blind = owner.is_blind()
	for(var/datum/phobia/phobia as anything in phobias.Copy())
		if(QDELETED(phobia) || phobia.overcome || world.time < phobia.next_trigger_at)
			continue
		var/notice = phobia.source.surroundings_scare(owner, moved)
		if(notice)
			phobia.trigger(PHOBIA_TRIGGER_SIGHT, here, notice)
			continue
		if(blind || !phobia.source.watches_view())
			continue
		seen ||= fov_view(PHOBIA_SIGHT_RANGE, owner)
		var/atom/found = phobia.source.find_in_view(seen, owner)
		if(phobia_is_corpse(found))
			phobia.unsettle(found)
		else if(found)
			phobia.trigger(PHOBIA_TRIGGER_SIGHT, found, "The sight of \the [found] fills me with dread.")
		if(QDELETED(owner) || QDELETED(src))
			return

/datum/component/phobia_holder/proc/on_examinate(datum/source, atom/target)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/owner = parent
	if(!target || !can_be_scared(owner))
		return
	if(isliving(target) && !phobia_can_see_mob(owner, target))
		return
	var/corpse = phobia_is_corpse(target)
	for(var/datum/phobia/phobia as anything in phobias)
		if(!phobia.source.atom_scares(target, owner, TRUE))
			continue
		if(corpse)
			INVOKE_ASYNC(phobia, TYPE_PROC_REF(/datum/phobia, unsettle), target)
		else
			INVOKE_ASYNC(phobia, TYPE_PROC_REF(/datum/phobia, trigger), PHOBIA_TRIGGER_EXAMINE, target, "Looking at \the [target] fills me with dread.")

/// Marks feared words in heard speech and reacts to them a moment after the line shows.
/datum/component/phobia_holder/proc/on_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/owner = parent
	var/speaker = hearing_args[HEARING_SPEAKER]
	if(speaker == owner || !owner.can_hear() || !owner.has_language(hearing_args[HEARING_LANGUAGE]))
		return
	var/scared = can_be_scared(owner)
	for(var/datum/phobia/phobia as anything in phobias)
		var/regex/words = phobia.source.word_regex
		if(phobia.overcome || !words || !words.Find(hearing_args[HEARING_RAW_MESSAGE]))
			continue
		var/word = words.group[2]
		var/tip = phobia.philia ? "Something I long for: [phobia.source.name]." : "One of my fears: [phobia.source.name]."
		var/marked = span_tooltip(tip, span_phobia("$2"))
		hearing_args[HEARING_RAW_MESSAGE] = words.Replace(hearing_args[HEARING_RAW_MESSAGE], "[marked]$3")
		if(scared)
			addtimer(CALLBACK(phobia, TYPE_PROC_REF(/datum/phobia, trigger), PHOBIA_TRIGGER_HEARING, null, "Hearing \"[word]\" makes my skin crawl."), 1 SECONDS)

/datum/component/phobia_holder/proc/on_event(event, atom/origin)
	var/mob/living/carbon/human/owner = parent
	if(!can_be_scared(owner))
		return
	for(var/datum/phobia/phobia as anything in phobias)
		if(event in phobia.source.events)
			INVOKE_ASYNC(phobia, TYPE_PROC_REF(/datum/phobia, trigger), PHOBIA_TRIGGER_SIGHT, origin, phobia.source.event_notice(event))

/// Losing oneself in an intimate encounter: an extra bravery roll for each fear in sight.
/datum/component/phobia_holder/proc/on_orgasm_broken()
	var/mob/living/carbon/human/owner = parent
	if(QDELETED(owner))
		return
	var/list/seen
	for(var/datum/phobia/phobia as anything in phobias)
		if(!phobia.progression || phobia.overcome || phobia.philia || !phobia.source.watches_view())
			continue
		seen ||= view(PHOBIA_SIGHT_RANGE, owner)
		var/atom/found = phobia.source.find_in_view(seen, owner)
		if(found && !phobia_is_corpse(found))
			phobia.roll_progress(owner)

/// A scare kept away by [coping]. Each one builds reliance; past a few, the habit may set in.
/datum/component/phobia_holder/proc/note_coping(datum/phobia_coping/coping)
	var/mob/living/carbon/human/owner = parent
	var/uses = LAZYACCESS(coping_uses, coping.id) + 1
	LAZYSET(coping_uses, coping.id, uses)
	if(prob(30))
		to_chat(owner, span_notice(coping.calm_text))
	if(!coping.vice || owner.has_quirk(coping.vice))
		return
	if(!prob(clamp((uses - PHOBIA_ADDICTION_START) * PHOBIA_ADDICTION_STEP, 0, PHOBIA_ADDICTION_MAX)))
		return
	if(owner.add_quirk(coping.vice))
		to_chat(owner, span_warning(coping.habit_text))

/datum/component/phobia_holder/proc/start_sweating(duration)
	var/mob/living/carbon/human/owner = parent
	owner.add_actionspeed_modifier(/datum/actionspeed_modifier/phobia_sweat)
	sweat_timer = addtimer(CALLBACK(src, PROC_REF(stop_sweating)), duration, TIMER_STOPPABLE | TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/component/phobia_holder/proc/stop_sweating()
	var/mob/living/carbon/human/owner = parent
	owner?.remove_actionspeed_modifier(/datum/actionspeed_modifier/phobia_sweat)
	sweat_timer = null

/datum/component/phobia_holder/proc/start_hesitating(duration)
	var/mob/living/carbon/human/owner = parent
	owner.add_movespeed_modifier(MOVESPEED_ID_SPOOKED_PHOBIA, multiplicative_slowdown = 0.5)
	hesitation_timer = addtimer(CALLBACK(src, PROC_REF(stop_hesitating)), duration, TIMER_STOPPABLE | TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/component/phobia_holder/proc/stop_hesitating()
	var/mob/living/carbon/human/owner = parent
	owner?.remove_movespeed_modifier(MOVESPEED_ID_SPOOKED_PHOBIA)
	hesitation_timer = null

/// Panic yield: no attacking for a while. Ends by itself, unlike a real yield.
/datum/component/phobia_holder/proc/start_cowering(duration)
	var/mob/living/carbon/human/owner = parent
	ADD_TRAIT(owner, TRAIT_PACIFISM, PHOBIA_TRAIT)
	cower_timer = addtimer(CALLBACK(src, PROC_REF(stop_cowering)), duration, TIMER_STOPPABLE | TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/component/phobia_holder/proc/stop_cowering()
	var/mob/living/carbon/human/owner = parent
	if(owner)
		REMOVE_TRAIT(owner, TRAIT_PACIFISM, PHOBIA_TRAIT)
	cower_timer = null

/datum/component/phobia_holder/proc/end_timed_effects()
	deltimer(sweat_timer)
	deltimer(hesitation_timer)
	deltimer(cower_timer)
	stop_sweating()
	stop_hesitating()
	stop_cowering()

/datum/actionspeed_modifier/phobia_sweat
	multiplicative_slowdown = 0.5
