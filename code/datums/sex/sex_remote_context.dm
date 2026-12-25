/datum/sex_remote_context
	var/datum/weakref/caster_ref
	var/datum/weakref/target_ref
	var/datum/sex_scene/scene
	var/expires_at = 0
	var/range = 7
	var/requires_range = TRUE
	var/requires_line_of_sight = TRUE
	var/line_of_sight_break_grace = 20 SECONDS
	var/line_of_sight_lost_at = 0
	var/check_interval = 2 SECONDS
	/// TRUE lets actions keep their ordinary visible messages and visual effects through this context.
	var/allows_visible_messages = FALSE

/datum/sex_remote_context/New(mob/living/caster, mob/living/target, duration = 2 MINUTES, range_override = 7)
	. = ..()
	if(caster)
		caster_ref = WEAKREF(caster)
		RegisterSignal(caster, COMSIG_LIVING_DEATH, PROC_REF(on_participant_invalidated))
	if(target)
		target_ref = WEAKREF(target)
		if(target != caster)
			RegisterSignal(target, COMSIG_LIVING_DEATH, PROC_REF(on_participant_invalidated))
	range = range_override
	if(duration > 0)
		expires_at = world.time + duration
		addtimer(CALLBACK(src, PROC_REF(check_validity)), min(duration, check_interval))

/datum/sex_remote_context/Destroy(force, ...)
	clear_all_overlays()
	if(scene && !QDELETED(scene))
		scene.remove_remote_context(src)
	var/mob/living/caster = get_caster()
	if(caster)
		UnregisterSignal(caster, COMSIG_LIVING_DEATH)
	var/mob/living/target = get_target()
	if(target)
		UnregisterSignal(target, COMSIG_LIVING_DEATH)
	caster_ref = null
	target_ref = null
	scene = null
	return ..()

/datum/sex_remote_context/proc/get_caster()
	return caster_ref?.resolve()

/datum/sex_remote_context/proc/get_target()
	return target_ref?.resolve()

/datum/sex_remote_context/proc/is_valid(datum/sex_scene/owning_scene)
	if(owning_scene && scene && owning_scene != scene)
		return FALSE
	var/mob/living/caster = get_caster()
	var/mob/living/remote_target = get_target()
	if(QDELETED(caster) || QDELETED(remote_target))
		return FALSE
	if(!caster.loc || !remote_target.loc)
		return FALSE
	if(owning_scene && (!(caster in owning_scene.participants) || !(remote_target in owning_scene.participants)))
		return FALSE
	if(caster.stat != CONSCIOUS)
		return FALSE
	if(remote_target.stat == DEAD)
		return FALSE
	if(expires_at && world.time > expires_at)
		return FALSE
	if(!requires_line_of_sight && requires_range && !is_within_range(caster, remote_target))
		return FALSE
	if(!has_required_line_of_sight(caster, remote_target))
		return FALSE
	return TRUE

/datum/sex_remote_context/proc/is_within_range(mob/living/caster, mob/living/remote_target)
	return get_dist(caster, remote_target) <= range

/datum/sex_remote_context/proc/has_required_line_of_sight(mob/living/caster, mob/living/remote_target)
	if(!requires_line_of_sight)
		line_of_sight_lost_at = 0
		return TRUE
	if(can_see(caster, remote_target, range))
		line_of_sight_lost_at = 0
		return TRUE
	if(line_of_sight_break_grace <= 0)
		return FALSE
	if(line_of_sight_lost_at <= 0)
		line_of_sight_lost_at = world.time
		return TRUE
	return world.time < line_of_sight_lost_at + line_of_sight_break_grace

/datum/sex_remote_context/proc/allows_action(datum/sex_action/action)
	return FALSE

/datum/sex_remote_context/proc/show_action_overlay(datum/sex_action/action)
	return FALSE

/datum/sex_remote_context/proc/show_action_message(datum/sex_action/action, message_stage)
	return FALSE

/datum/sex_remote_context/proc/clear_action_overlay(datum/sex_action/action)
	return

/datum/sex_remote_context/proc/clear_all_overlays()
	return

/datum/sex_remote_context/proc/get_active_overlay_count()
	return 0

/datum/sex_remote_context/proc/check_validity()
	if(QDELETED(src))
		return
	if(!is_valid(scene))
		clear_from_scene()
		return
	addtimer(CALLBACK(src, PROC_REF(check_validity)), check_interval)

/datum/sex_remote_context/proc/clear_from_scene()
	if(scene && !QDELETED(scene))
		scene.remove_remote_context(src)
	qdel(src)

/datum/sex_remote_context/proc/on_participant_invalidated()
	SIGNAL_HANDLER
	clear_from_scene()

/datum/sex_remote_context/mage_hand
	#define MAGE_HAND_RESIST_PROMPT_INTERVAL (12 SECONDS)
	#define MAGE_HAND_RESIST_COOLDOWN (5 SECONDS)
	#define MAGE_HAND_RESIST_STAMINA_FRACTION 0.1
	#define MAGE_HAND_RESIST_COOLDOWN_REFUND (30 SECONDS)
	/// Grip a fresh hand has. A successful pull-away costs 1, a critical one 2; at zero the hand is torn off.
	#define MAGE_HAND_GRIP 4
	/// Chance each failed pull-away adds to the next one, until one lands.
	#define MAGE_HAND_PULL_BONUS 10
	/// Time of intimate acts the hand keeps up per point of grip before the caster's focus frays.
	#define MAGE_HAND_FOCUS_PER_GRIP (20 SECONDS)
	/// Ward left when a hand the target fought ends any other way than being torn off.
	#define MAGE_HAND_SHORT_WARD (2 MINUTES)

	requires_line_of_sight = FALSE

	var/list/active_overlay_counts = list()
	var/list/mutable_appearance/active_overlays = list()
	var/list/action_overlay_zones = list()
	/// Zone to the timer id handing its intro animation over to the looping state.
	var/list/overlay_start_timers = list()
	/// Bind zone to the conjured restraint holding it, or TRUE for binds that need no item.
	var/list/active_binds = list()
	/// The caster's grip on every active bind. Losing it dispels them all.
	var/obj/item/arcyne_binders/binder
	var/next_resist_time = 0
	var/next_resist_prompt_time = 0
	/// Grip left on the target. They tear free when it runs out.
	var/grip = MAGE_HAND_GRIP
	/// Chance added to the next pull-away by the misses since the last one that landed.
	var/pull_bonus = 0
	/// The target fought the hand at least once, so its end wards them.
	var/resisted = FALSE
	/// Torn off by the target, who got the long ward instead.
	var/torn_free = FALSE
	/// Time spent on intimate acts toward the next point of grip lost.
	var/focus_spent = 0

/datum/sex_remote_context/mage_hand/Destroy(force, ...)
	release_all_binds()
	var/mob/living/remote_target = get_target()
	// A fought hand that ran out, left range or faded can't be cast again at once.
	if(resisted && !torn_free && remote_target && !QDELETED(remote_target) && remote_target != get_caster() && remote_target.stat != DEAD)
		remote_target.apply_status_effect(/datum/status_effect/mage_hand_ward, MAGE_HAND_SHORT_WARD)
	return ..()

/datum/sex_remote_context/mage_hand/is_valid(datum/sex_scene/owning_scene)
	. = ..()
	if(!.)
		return
	if(is_mage_hand_refused(get_caster(), get_target()))
		return FALSE

/// The caster's focus frays while the hand works: grip drains with the time spent on intimate acts.
/datum/sex_remote_context/mage_hand/check_validity()
	if(QDELETED(src))
		return
	var/mob/living/caster = get_caster()
	var/mob/living/remote_target = get_target()
	if(caster != remote_target && is_valid(scene) && has_active_remote_action())
		focus_spent += check_interval
		if(focus_spent >= MAGE_HAND_FOCUS_PER_GRIP)
			focus_spent -= MAGE_HAND_FOCUS_PER_GRIP
			grip--
			if(grip <= 0)
				fade()
				return
			to_chat(caster, span_warning("My focus frays, and my Mage Hand's hold on [remote_target] slackens."))
			to_chat(remote_target, span_notice("The ghostly hand's grip on me slackens."))
	return ..()

/// TRUE while an act of this scene runs through this hand.
/datum/sex_remote_context/mage_hand/proc/has_active_remote_action()
	if(!scene || QDELETED(scene))
		return FALSE
	for(var/datum/sex_action/action as anything in scene.active_actions)
		if(action.remote_context == src)
			return TRUE
	return FALSE

/// The caster's focus gave out before the target could tear free.
/datum/sex_remote_context/mage_hand/proc/fade()
	var/mob/living/caster = get_caster()
	var/mob/living/remote_target = get_target()
	to_chat(caster, span_warning("My focus gives out, and my Mage Hand fades from [remote_target]."))
	to_chat(remote_target, span_notice("The ghostly hand fades away."))
	clear_from_scene()

/// The hand takes its acts with it, or a caster in arm's reach would carry them on with their own body.
/datum/sex_remote_context/mage_hand/clear_from_scene()
	interrupt_remote_actions()
	if(!QDELETED(src))
		return ..()

/// The hand reaches one floor up or down; distance is measured on the target's floor.
/datum/sex_remote_context/mage_hand/is_within_range(mob/living/caster, mob/living/remote_target)
	var/turf/caster_turf = get_turf(caster)
	var/turf/target_turf = get_turf(remote_target)
	if(!caster_turf || !target_turf)
		return FALSE
	if(caster_turf.z != target_turf.z)
		caster_turf = target_turf.z > caster_turf.z ? GET_TURF_ABOVE(caster_turf) : GET_TURF_BELOW(caster_turf)
		if(caster_turf?.z != target_turf.z)
			return FALSE
	return get_dist(caster_turf, target_turf) <= range

/datum/sex_remote_context/mage_hand/allows_action(datum/sex_action/action)
	return !!action?.mage_hand_allowed

/datum/sex_remote_context/mage_hand/show_action_message(datum/sex_action/action, message_stage)
	if(!action || !is_valid(scene))
		return FALSE
	var/mob/living/caster = get_caster()
	var/mob/living/remote_target = get_target()
	if(!caster || !remote_target)
		return FALSE

	if(message_stage == MAGE_HAND_ACTION_MESSAGE_PERFORM)
		if(world.time < action.next_message_time)
			return FALSE
		var/speed_time = rand(10, 100 - action.speed * 10)
		action.next_message_time = world.time + speed_time

	if(remote_target == caster)
		var/self_message = get_action_message(action, message_stage, TRUE, "My")
		if(self_message)
			to_chat(caster, format_action_message(self_message, action))
		return TRUE

	var/caster_message = sanitize_action_message(get_action_message(action, message_stage, FALSE), caster)
	var/target_message = sanitize_action_message(get_action_message(action, message_stage, TRUE), caster)
	if(caster_message)
		to_chat(caster, format_action_message(caster_message, action))
	if(target_message)
		to_chat(remote_target, format_action_message(target_message, action))
	return TRUE

/datum/sex_remote_context/mage_hand/proc/get_action_message(datum/sex_action/action, message_stage, target_perspective = FALSE, hand_owner = "Someone's")
	if(!action)
		return null
	var/action_phrase = get_action_phrase(action, target_perspective)
	if(!action_phrase)
		return null
	switch(message_stage)
		if(MAGE_HAND_ACTION_MESSAGE_START)
			return "[hand_owner] ghostly hand starts [action_phrase]."
		if(MAGE_HAND_ACTION_MESSAGE_PERFORM)
			return "[hand_owner] ghostly hand continues [action_phrase]."
		if(MAGE_HAND_ACTION_MESSAGE_FINISH)
			return "[hand_owner] ghostly hand stops [action_phrase]."
	return null

/datum/sex_remote_context/mage_hand/proc/get_action_phrase(datum/sex_action/action, target_perspective = FALSE)
	if(!action?.name)
		return null
	var/phrase = LOWER_TEXT(action.remote_phrase || action.name)
	var/mob/living/remote_target = get_target()
	if(target_perspective)
		phrase = replacetext(phrase, "their", "my")
		phrase = replacetext(phrase, "them", "me")
	else
		phrase = replacetext(phrase, "their", "[remote_target]'s")
		phrase = replacetext(phrase, "them", "[remote_target]")
	return gerundize_action_phrase(phrase)

/datum/sex_remote_context/mage_hand/proc/gerundize_action_phrase(phrase)
	if(!phrase)
		return null
	if(findtext(phrase, "play with ") == 1)
		return "playing with [copytext(phrase, length("play with ") + 1)]"

	var/space_position = findtext(phrase, " ")
	var/verb = space_position ? copytext(phrase, 1, space_position) : phrase
	var/rest = space_position ? copytext(phrase, space_position) : ""
	return "[gerundize_action_verb(verb)][rest]"

/datum/sex_remote_context/mage_hand/proc/gerundize_action_verb(verb)
	switch(verb)
		if("finger")
			return "fingering"
		if("rub")
			return "rubbing"
		if("slap")
			return "slapping"
		if("spank")
			return "spanking"
		if("stroke")
			return "stroking"
		if("jerk")
			return "jerking"
		if("play")
			return "playing"
	if(copytext(verb, length(verb), length(verb) + 1) == "e")
		return "[copytext(verb, 1, length(verb))]ing"
	return "[verb]ing"

/datum/sex_remote_context/mage_hand/proc/format_action_message(message, datum/sex_action/action)
	if(!message)
		return null
	if(action)
		return action.spanify_force(message)
	return span_notice(message)

/datum/sex_remote_context/mage_hand/proc/sanitize_action_message(message, mob/living/source)
	if(!message || !source)
		return message

	var/list/source_names = list()
	if(iscarbon(source))
		var/mob/living/carbon/carbon_source = source
		add_portal_message_name_candidate(source_names, carbon_source.get_visible_name(""))
		add_portal_message_name_candidate(source_names, carbon_source.get_face_name("", null, FALSE))
	else
		add_portal_message_name_candidate(source_names, source.get_visible_name())
	add_portal_message_name_candidate(source_names, source.real_name)
	add_portal_message_name_candidate(source_names, source.name)
	add_portal_message_name_candidate(source_names, "[source]")

	var/sanitized_message = message
	for(var/source_name in source_names)
		sanitized_message = replacetext(sanitized_message, source_name, "Someone")
	return sanitized_message

/datum/sex_remote_context/mage_hand/show_action_overlay(datum/sex_action/action)
	if(!action || !is_valid(scene))
		return FALSE
	var/zone = get_action_overlay_zone(action)
	if(!add_zone_overlay(zone))
		return FALSE
	action_overlay_zones[action] = zone
	return TRUE

/datum/sex_remote_context/mage_hand/clear_action_overlay(datum/sex_action/action)
	if(!action)
		return
	var/zone = action_overlay_zones[action] || get_action_overlay_zone(action)
	action_overlay_zones -= action
	remove_zone_overlay(zone)

/datum/sex_remote_context/mage_hand/clear_all_overlays()
	for(var/zone in active_overlays.Copy())
		clear_zone_overlay(zone)
	active_overlay_counts.Cut()
	active_overlays.Cut()
	action_overlay_zones.Cut()
	overlay_start_timers.Cut()

/// Claims one reference on a zone's hand, drawing it if nothing was holding it yet.
/datum/sex_remote_context/mage_hand/proc/add_zone_overlay(zone)
	if(!zone || !GLOB.mage_hand_zone_sprites[zone] || !ishuman(get_target()))
		return FALSE
	active_overlay_counts[zone] = (active_overlay_counts[zone] || 0) + 1
	if(active_overlays[zone])
		return TRUE
	return apply_zone_overlay(zone, TRUE)

/// Drops one reference on a zone's hand, cutting it once nothing holds it.
/datum/sex_remote_context/mage_hand/proc/remove_zone_overlay(zone)
	if(!zone || !active_overlay_counts[zone])
		return
	active_overlay_counts[zone]--
	if(active_overlay_counts[zone] > 0)
		return
	active_overlay_counts -= zone
	clear_zone_overlay(zone)

/// Draws the zone's hand. `animate_start` plays the one-shot intro and schedules the swap to the looping state.
/datum/sex_remote_context/mage_hand/proc/apply_zone_overlay(zone, animate_start = FALSE)
	var/mob/living/remote_target = get_target()
	if(!ishuman(remote_target))
		return FALSE
	var/sprite = GLOB.mage_hand_zone_sprites[zone]
	if(!sprite)
		return FALSE

	var/timer_id = overlay_start_timers[zone]
	if(timer_id)
		deltimer(timer_id)
		overlay_start_timers -= zone

	var/mutable_appearance/previous_overlay = active_overlays[zone]
	if(previous_overlay)
		remote_target.cut_overlay(previous_overlay)

	var/state = "[get_overlay_prefix(remote_target)]_[animate_start ? "start_" : ""][sprite]"
	var/mutable_appearance/hand_overlay = mutable_appearance(MAGE_HAND_OVERLAY_ICON, state, ABOVE_MOB_LAYER)
	hand_overlay.alpha = MAGE_HAND_OVERLAY_ALPHA
	active_overlays[zone] = hand_overlay
	remote_target.add_overlay(hand_overlay)

	if(animate_start)
		overlay_start_timers[zone] = addtimer(CALLBACK(src, PROC_REF(finish_start_animation), zone), GLOB.mage_hand_start_durations[sprite], TIMER_STOPPABLE)
	return TRUE

/datum/sex_remote_context/mage_hand/proc/finish_start_animation(zone)
	overlay_start_timers -= zone
	if(!active_overlays[zone])
		return
	apply_zone_overlay(zone, FALSE)

/// Cuts the zone's appearance and cancels any pending intro handoff, leaving its reference count alone.
/datum/sex_remote_context/mage_hand/proc/clear_zone_overlay(zone)
	var/timer_id = overlay_start_timers[zone]
	if(timer_id)
		deltimer(timer_id)
		overlay_start_timers -= zone
	var/mutable_appearance/hand_overlay = active_overlays[zone]
	if(hand_overlay)
		var/mob/living/remote_target = get_target()
		if(remote_target)
			remote_target.cut_overlay(hand_overlay)
	active_overlays -= zone

/// Mirrors the worn clothing state convention: base name, then _f for the female set, then _dwarf for the dwarf set.
/datum/sex_remote_context/mage_hand/proc/get_overlay_prefix(mob/living/carbon/human/wearer)
	var/prefix = "arcyne_binders"
	var/datum/species/species = wearer.dna?.species
	if(!species)
		return prefix
	if(wearer.get_body_cut() == BODY_CUT_FEMININE)
		prefix += "_f"
	if(species.custom_clothes && ((species.custom_id || species.id) == SPEC_ID_DWARF))
		prefix += "_dwarf"
	return prefix

/datum/sex_remote_context/mage_hand/get_active_overlay_count()
	var/count = 0
	for(var/zone in active_overlay_counts)
		count += active_overlay_counts[zone]
	return count

/datum/sex_remote_context/mage_hand/proc/get_action_overlay_zone(datum/sex_action/action)
	if(action.mage_hand_overlay_zone)
		return action.mage_hand_overlay_zone
	if(action.hole_id == ORGAN_SLOT_BREASTS)
		return MAGE_HAND_ZONE_CHEST
	if(action.hole_id == ORGAN_SLOT_ANUS)
		return MAGE_HAND_ZONE_BUTT
	if(action.hole_id == ORGAN_SLOT_PENIS || action.hole_id == ORGAN_SLOT_VAGINA)
		return MAGE_HAND_ZONE_GROIN
	if(action.target_menu_zone_mask & SEX_UI_ZONE_MOUTH)
		return MAGE_HAND_ZONE_MOUTH
	if(action.target_menu_zone_mask & SEX_UI_ZONE_BODY)
		return MAGE_HAND_ZONE_BODY
	return MAGE_HAND_ZONE_BODY

/// Conjures the bind for `zone`, giving the caster a binder to hold it with. Returns TRUE if the target ended up bound.
/datum/sex_remote_context/mage_hand/proc/try_bind(zone)
	if(!zone || active_binds[zone] || !is_valid(scene))
		return FALSE
	var/mob/living/caster = get_caster()
	var/mob/living/carbon/remote_target = get_target()
	if(!caster || !iscarbon(remote_target))
		return FALSE
	if(!ensure_binder(caster))
		return FALSE
	if(!conjure_bind(zone, remote_target))
		if(!length(active_binds))
			dispel_binder()
		return FALSE
	add_zone_overlay(zone)
	return TRUE

/// Applies the mechanical half of a bind. Callers own the overlay and the binder.
/datum/sex_remote_context/mage_hand/proc/conjure_bind(zone, mob/living/carbon/remote_target)
	switch(zone)
		if(MAGE_HAND_ZONE_ARMS)
			if(remote_target.handcuffed || remote_target.num_hands < 2)
				return FALSE
			var/obj/item/restraints/arcyne/shackles = conjure_shackles(zone, remote_target)
			remote_target.set_handcuffed(shackles)
			remote_target.update_handcuffed()
			active_binds[zone] = shackles
			return TRUE
		if(MAGE_HAND_ZONE_LEGS)
			if(remote_target.legcuffed || remote_target.num_legs < 2)
				return FALSE
			var/obj/item/restraints/arcyne/shackles = conjure_shackles(zone, remote_target)
			remote_target.legcuffed = shackles
			remote_target.add_movespeed_modifier(MOVESPEED_ID_LEGCUFF_SLOWDOWN, multiplicative_slowdown = shackles.legcuff_multiplicative_slowdown)
			remote_target.update_inv_legcuffed()
			active_binds[zone] = shackles
			return TRUE
		if(MAGE_HAND_ZONE_EYES)
			remote_target.become_blind(MAGE_HAND_BLIND_TRAIT)
			active_binds[zone] = TRUE
			return TRUE
	return FALSE

/datum/sex_remote_context/mage_hand/proc/conjure_shackles(zone, mob/living/carbon/remote_target)
	var/obj/item/restraints/arcyne/shackles = new(remote_target)
	shackles.context_ref = WEAKREF(src)
	shackles.bind_zone = zone
	return shackles

/// Undoes one bind. The restraint's own Destroy() reports back through on_bind_lost().
/datum/sex_remote_context/mage_hand/proc/release_bind(zone)
	var/bind = active_binds[zone]
	if(!bind)
		return
	active_binds -= zone
	remove_zone_overlay(zone)
	if(zone == MAGE_HAND_ZONE_EYES)
		var/mob/living/remote_target = get_target()
		remote_target?.cure_blind(MAGE_HAND_BLIND_TRAIT)
		return
	if(istype(bind, /obj/item/restraints/arcyne))
		qdel(bind)

/datum/sex_remote_context/mage_hand/proc/release_all_binds()
	for(var/zone in active_binds.Copy())
		release_bind(zone)
	dispel_binder()

/// Called by a conjured restraint that left the target on its own, most often because they broke out.
/datum/sex_remote_context/mage_hand/proc/on_bind_lost(zone)
	if(!zone || !active_binds[zone])
		return
	active_binds -= zone
	remove_zone_overlay(zone)
	if(!length(active_binds))
		dispel_binder()

/// Builds the target-only counterplay prompt for the active Mage Hand tether.
/datum/sex_remote_context/mage_hand/proc/build_resist_prompt()
	var/mob/living/target = get_target()
	if(!target)
		return
	var/auto_link = "<a href='byond://?src=[REF(src)];auto_pull=1'>[target.wants_auto_clench() ? "Stop pulling away on my own" : "Always pull away"]</a>"
	return span_warning("A ghostly hand is exploring me. <a href='byond://?src=[REF(src)];pull_away=1'>Pull away!</a> ([auto_link])")

/// Sends the target a throttled prompt to resist the Mage Hand tether.
/datum/sex_remote_context/mage_hand/proc/send_resist_prompt(force = FALSE)
	if(QDELETED(src) || !is_valid(scene))
		return
	var/mob/living/remote_target = get_target()
	if(!remote_target?.client || remote_target == get_caster())
		return
	if(!force && world.time < next_resist_prompt_time)
		return
	next_resist_prompt_time = world.time + MAGE_HAND_RESIST_PROMPT_INTERVAL
	to_chat(remote_target, build_resist_prompt())

/// Stops all active sexual actions using this remote context.
/datum/sex_remote_context/mage_hand/proc/interrupt_remote_actions()
	if(!scene || QDELETED(scene))
		return
	for(var/datum/sex_action/action as anything in scene.active_actions.Copy())
		if(action.remote_context != src)
			continue
		scene.stop_action(action)

/// TRUE when [resisting] may pull away right now. [feedback] tells them why not.
/datum/sex_remote_context/mage_hand/proc/can_pull_away(mob/living/resisting, feedback = FALSE)
	if(!resisting || resisting != get_target() || resisting == get_caster() || !is_valid(scene))
		return FALSE
	if(resisting.stat != CONSCIOUS)
		return FALSE
	if(world.time < next_resist_time)
		if(feedback)
			to_chat(resisting, span_warning("I need a moment before I can pull away again."))
		return FALSE
	if(resisting.stamina >= resisting.maximum_stamina)
		if(feedback)
			to_chat(resisting, span_warning("I am too exhausted to fight the ghostly hand effectively."))
		return FALSE
	return TRUE

/// Chance to pull away: the target's body against the caster's magic, plus the misses so far.
/datum/sex_remote_context/mage_hand/proc/get_pull_away_chance(mob/living/resisting)
	var/mob/living/caster = get_caster()
	var/body = get_clench_power_from_stats(resisting.get_stat_level(STATKEY_CON) || 0, resisting.get_stat_level(STATKEY_STR) || 0)
	var/magic = 0
	if(caster)
		magic = (caster.get_stat_level(STATKEY_INT) || 0) + GET_MOB_SKILL_VALUE_OLD(caster, /datum/attribute/skill/magic/arcane) * 0.5
	return clamp(get_clench_chance(body, magic) + pull_bonus, 0, 100)

/// Attempts to pull the target away from the Mage Hand tether. Returns the CLENCH_RESULT_* rolled,
/// or null when they could not try. A success knocks off whatever the hand is doing and costs it
/// grip; only a hand out of grip lets go. Every miss makes the next pull likelier.
/datum/sex_remote_context/mage_hand/proc/try_pull_away(mob/living/resisting, feedback = TRUE)
	if(!can_pull_away(resisting, feedback))
		return null
	var/mob/living/caster = get_caster()
	resisted = TRUE
	next_resist_time = world.time + MAGE_HAND_RESIST_COOLDOWN
	resisting.adjust_stamina(max(1, resisting.maximum_stamina * MAGE_HAND_RESIST_STAMINA_FRACTION))
	var/result = resolve_clench_roll(rand(1, 100), get_pull_away_chance(resisting))
	if(result == CLENCH_RESULT_FAIL)
		pull_bonus += MAGE_HAND_PULL_BONUS
		to_chat(resisting, span_warning("I struggle against the ghostly hand, but it keeps its hold. It is starting to give."))
		// Automatic pulls would bury chat under fresh links.
		if(feedback)
			send_resist_prompt(TRUE)
		return result

	pull_bonus = 0
	interrupt_remote_actions()
	grip -= (result == CLENCH_RESULT_STOP) ? 2 : 1
	if(grip <= 0)
		tear_free(resisting)
		return result

	if(result == CLENCH_RESULT_STOP)
		resisting.visible_message(
			span_warning("[resisting] wrenches hard against the ghostly hand!"),
			span_notice("I wrench hard against the ghostly hand and knock it away!"),
		)
	else
		resisting.visible_message(
			span_warning("[resisting] shoves at the ghostly hand and breaks its rhythm!"),
			span_notice("I shove at the ghostly hand and break its rhythm!"),
		)
	if(grip == 1)
		to_chat(resisting, span_notice("Its grip is nearly gone. One more good pull should free me."))
	else
		to_chat(resisting, span_notice("Its grip on me slackens."))
	if(caster)
		to_chat(caster, span_warning("[resisting] knocks my Mage Hand away[grip == 1 ? ", and my hold on [resisting.p_them()] is about to give" : ", and my hold weakens"]."))
	send_resist_prompt(TRUE)
	return result

/// Ends the tether for good: the target is warded against Mage Hand for a while and the caster gets some cooldown back.
/datum/sex_remote_context/mage_hand/proc/tear_free(mob/living/resisting)
	var/mob/living/caster = get_caster()
	var/datum/action/cooldown/spell/mage_hand/mage_hand = caster?.get_spell(/datum/action/cooldown/spell/mage_hand, TRUE)
	if(mage_hand)
		mage_hand.next_use_time = max(world.time, mage_hand.next_use_time - MAGE_HAND_RESIST_COOLDOWN_REFUND)
		mage_hand.build_all_button_icons()
	torn_free = TRUE
	resisting.apply_status_effect(/datum/status_effect/mage_hand_ward)
	resisting.visible_message(
		span_warning("[resisting] tears free of the ghostly hand!"),
		span_notice("I tear myself free of the ghostly hand! No such hand will take hold of me for a while."),
	)
	if(caster)
		to_chat(caster, span_warning("[resisting] tears free of my Mage Hand! It will not take hold of [resisting.p_them()] for a while, though its cooldown recovers slightly."))
	clear_from_scene()

/datum/sex_remote_context/mage_hand/Topic(href, list/href_list)
	. = ..()
	if(href_list["pull_away"])
		try_pull_away(usr)
	else if(href_list["auto_pull"])
		var/mob/living/clicker = usr
		if(!istype(clicker) || clicker != get_target() || clicker == get_caster())
			return
		clicker.auto_clench_override = !clicker.wants_auto_clench()
		to_chat(clicker, span_notice("[clicker.auto_clench_override ? "I will pull away whenever I am in a fighting stance." : "I will only pull away when I choose to."]"))

#undef MAGE_HAND_RESIST_PROMPT_INTERVAL
#undef MAGE_HAND_RESIST_COOLDOWN
#undef MAGE_HAND_RESIST_STAMINA_FRACTION
#undef MAGE_HAND_RESIST_COOLDOWN_REFUND
#undef MAGE_HAND_GRIP
#undef MAGE_HAND_PULL_BONUS
#undef MAGE_HAND_FOCUS_PER_GRIP
#undef MAGE_HAND_SHORT_WARD

/// Puts a binder in the caster's hand if they aren't already holding one.
/datum/sex_remote_context/mage_hand/proc/ensure_binder(mob/living/caster)
	if(binder && !QDELETED(binder))
		if(binder.loc == caster)
			return TRUE
		// It left their hands without telling us. Unravel everything rather than orphan a live binder.
		dispel_binder()
	binder = null
	var/obj/item/arcyne_binders/new_binder = new(caster.drop_location())
	if(!caster.put_in_hands(new_binder))
		qdel(new_binder)
		to_chat(caster, span_warning("I have no free hand to hold the binding with."))
		return FALSE
	new_binder.context_ref = WEAKREF(src)
	binder = new_binder
	return TRUE

/datum/sex_remote_context/mage_hand/proc/dispel_binder()
	var/obj/item/arcyne_binders/held_binder = binder
	binder = null
	if(held_binder && !QDELETED(held_binder))
		held_binder.dispel()

/proc/clear_mage_hand_tethers_for(mob/living/caster)
	if(!caster)
		return
	var/list/contexts_to_clear = caster.sex_scene?.remote_contexts?.Copy()
	for(var/datum/sex_remote_context/mage_hand/context as anything in contexts_to_clear)
		if(!istype(context))
			continue
		if(context.get_caster() != caster)
			continue
		context.clear_from_scene()
