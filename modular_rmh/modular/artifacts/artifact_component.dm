/datum/component/artifact
	dupe_mode = COMPONENT_DUPE_UNIQUE

	var/rarity
	var/pool_flags
	var/visual_mask
	var/mask_color
	var/color_override
	var/core_type
	var/core_stability
	var/exhaust_level
	var/estimated_value
	var/list/settings
	var/list/datum/artifact_effect/effects = list()
	var/list/datum/artifact_debuff/debuffs = list()

	var/mob/living/wearer
	var/wear_slot
	var/wear_revision = 0
	var/event_mask
	var/in_trigger_chain = FALSE
	var/activation_seconds
	var/next_trigger_time = 0
	var/next_move_trigger_time = 0
	var/next_activation_time = 0
	var/suppressed_until = 0
	var/suppression_timer
	var/attack_sequence = 0
	var/last_hit_sequence = 0
	var/datum/action/cooldown/artifact_activate/activation
	var/activation_fade_started
	var/activation_fade_duration
	var/attunement_timer
	var/attunement_stage = 0
	/// Time already worn, by character. Time on the ground or with another wearer does not count.
	var/list/activation_wear_times
	/// Associative list of WEAKREF(user) -> list of discovered effect typepaths.
	var/list/discovered_effects
	var/identified = FALSE
	var/list/datum/weakref/recognized_readers
	var/list/datum/artifact_insight/insights
	var/resolved_mask
	var/list/datum/artifact_visual_pulse/visual_pulses
	/// Localized detail strings keyed by effect path. Only live during one identified awakening.
	var/list/awakening_details
	var/list/activation_recipients
	var/list/private_activation_recipients
	/// Only populated for the duration of a manual cast in automatic animation mode.
	var/list/spell_anchors
	var/datum/emote/last_emote
	var/updating_arousal = FALSE

/datum/component/artifact/Initialize(new_rarity = ARTIFACT_RARITY_COMMON, new_pools = ARTIFACT_POOL_STANDARD, new_mask, new_color, list/preset_effects, list/preset_debuffs, auto_roll = TRUE, list/options)
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE

	rarity = clamp(round(new_rarity), ARTIFACT_RARITY_COMMON, ARTIFACT_RARITY_LEGENDARY)
	pool_flags = new_pools & ARTIFACT_POOL_ALL
	visual_mask = artifact_normalize_mask(new_mask)
	color_override = artifact_color(new_color)
	settings = artifact_settings(options, rarity)
	core_type = settings["core_type"]
	core_stability = settings["stability"]
	exhaust_level = settings["exhaust"]
	estimated_value = settings["value"] || rarity * (80 + 20 * rarity)

	var/obj/item/item = parent
	if(auto_roll && isnull(preset_effects))
		var/list/rolled = artifact_roll_effects(item.type, rarity, pool_flags, core_stability, settings["affinity_pool"], settings["direction_chance"], settings["preferred_event"], settings["preferred_school"])
		if(!rolled)
			return COMPONENT_INCOMPATIBLE
		preset_effects = rolled["effects"]
		preset_debuffs = rolled["debuffs"]
	if(isnull(preset_debuffs))
		preset_debuffs = list()
	if(islist(preset_effects) && islist(preset_debuffs) && (/datum/artifact_effect/erp/breath in preset_effects))
		preset_effects = preset_effects.Copy()
		preset_debuffs = preset_debuffs.Copy()
		artifact_migrate_breath(preset_effects, preset_debuffs, rarity)
	if(!artifact_valid_selection(item.type, rarity, pool_flags, preset_effects, preset_debuffs))
		return COMPONENT_INCOMPATIBLE
	settings["effect_numbers"] = artifact_prepare_numbers(preset_effects, preset_debuffs, settings["effect_numbers"], rarity, settings["floor_bonus_percent"])
	activation_seconds = settings["cooldown_seconds"] || artifact_roll_cooldown(rarity, exhaust_level)

	for(var/effect_type in preset_effects)
		var/datum/artifact_effect/effect = new effect_type(src)
		effects += effect
		event_mask |= effect.events
	for(var/debuff_type in preset_debuffs)
		var/datum/artifact_debuff/debuff = new debuff_type(src)
		debuffs += debuff
		// A USE distortion rides on a successful activation. It cannot grant the action.
		event_mask |= debuff.events & ~ARTIFACT_USE
	var/datum/artifact_effect/primary = effects[1]
	mask_color = color_override || primary.effect_color
	// Natural loot has no preset mask. Preserve explicit "none" and the old unmarked loot.
	if(auto_roll && isnull(new_mask) && artifact_inlay_state(primary.mask_hint))
		visual_mask = ARTIFACT_MASK_AUTO

/datum/component/artifact/RegisterWithParent()
	var/obj/item/item = parent
	RegisterSignal(item, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equipped))
	RegisterSignal(item, COMSIG_ITEM_DROPPED, PROC_REF(on_dropped))
	RegisterSignal(item, COMSIG_PARENT_QDELETING, PROC_REF(on_item_lost))
	RegisterSignal(item, COMSIG_MOVABLE_MOVED, PROC_REF(on_item_moved))
	if(visual_mask)
		RegisterSignal(item, COMSIG_ITEM_INHAND_APPEARANCES, PROC_REF(on_inhand_appearances))
	RegisterSignal(item, COMSIG_PARENT_EXAMINE, PROC_REF(on_artifact_examine))
	RegisterSignal(item, COMSIG_ATOM_EXAMINE_MORE, PROC_REF(on_artifact_examine_more))
	if(event_mask & ARTIFACT_TOUCH)
		RegisterSignal(item, COMSIG_ITEM_INTERACTING_WITH_ATOM, PROC_REF(on_item_touch))
	RegisterSignal(item, COMSIG_ITEM_INTERACTING_WITH_ATOM_SECONDARY, PROC_REF(on_secondary_interaction))
	if(event_mask & (ARTIFACT_MISS | ARTIFACT_ATTACK))
		RegisterSignal(item, COMSIG_ITEM_ATTACK, PROC_REF(on_item_attack))
	if(event_mask & (ARTIFACT_HIT | ARTIFACT_MISS))
		RegisterSignal(item, COMSIG_ITEM_SPEC_ATTACKEDBY, PROC_REF(on_melee_hit))
		RegisterSignal(item, COMSIG_ITEM_POST_ATTACK_SIMPLE, PROC_REF(on_simple_hit))
		RegisterSignal(item, COMSIG_ARTIFACT_PROJECTILE_DAMAGE, PROC_REF(on_projectile_hit))
	apply_item_visual_mask(mask_color)
	if(isliving(item.loc))
		var/mob/living/current = item.loc
		attach_wearer(current, current.is_holding(item) ? ITEM_SLOT_HANDS : current.get_slot_by_item(item))

/datum/component/artifact/UnregisterFromParent()
	var/mob/living/old_wearer = wearer
	UnregisterSignal(parent, list(
		COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED, COMSIG_ITEM_INHAND_APPEARANCES,
		COMSIG_ITEM_ATTACK, COMSIG_ITEM_SPEC_ATTACKEDBY, COMSIG_ITEM_POST_ATTACK_SIMPLE,
		COMSIG_ARTIFACT_PROJECTILE_DAMAGE, COMSIG_ITEM_INTERACTING_WITH_ATOM_SECONDARY,
		COMSIG_PARENT_EXAMINE, COMSIG_ATOM_EXAMINE_MORE, COMSIG_ITEM_INTERACTING_WITH_ATOM,
	))
	detach_wearer()
	activation_wear_times = null
	discovered_effects = null
	deltimer(attunement_timer)
	attunement_timer = null
	deltimer(suppression_timer)
	clear_item_visual_mask()
	if(visual_mask && !QDELETED(old_wearer))
		old_wearer.update_inv_hands()
	QDEL_LIST(effects)
	QDEL_LIST(debuffs)

/datum/component/artifact/Destroy(force)
	// Forced deletion from the parent can bypass UnregisterFromParent.
	if(parent && force)
		UnregisterFromParent()
	. = ..()
	settings = null

/datum/component/artifact/proc/attach_wearer(mob/living/user, slot)
	if(!slot || slot == ITEM_SLOT_BACKPACK || world.time < suppressed_until || !artifact_living_target(user))
		return
	if(wearer == user && wear_slot == slot)
		return
	detach_wearer()
	wearer = user
	wear_slot = slot
	if(count_wearer_artifacts(user) > 3)
		to_chat(user, span_warning(artifact_localize(user, "Поля артефактов мешают друг другу — перезарядка замедлена и резонанс нестабилен.", "Your artifacts interfere with one another — cooldowns are longer and their resonance is unstable.")))
	RegisterSignal(user, list(COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(on_wearer_lost))
	if(pool_flags & ARTIFACT_POOL_ERP)
		RegisterSignal(user, COMSIG_ARTIFACT_ERP_PREF_CHANGED, PROC_REF(on_erp_preference_changed))
		RegisterSignal(user, COMSIG_MOB_LOGIN, PROC_REF(on_erp_preference_changed))
		RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(on_erp_logout))
	update_held_ember()
	if(event_mask & ARTIFACT_HURT)
		ADD_TRAIT(user, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
		RegisterSignal(user, COMSIG_ARTIFACT_ADJUST_DAMAGE, PROC_REF(on_damage))
	if(event_mask & ARTIFACT_TOUCH)
		RegisterSignal(user, COMSIG_MOB_ATTACK_HAND, PROC_REF(on_touch))
	if(event_mask & ARTIFACT_MOVE)
		RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(on_wearer_moved))
	if(event_mask & (ARTIFACT_WHISPER | ARTIFACT_SPEECH))
		RegisterSignal(user, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))
	if(event_mask & ARTIFACT_AROUSAL)
		RegisterSignal(user, COMSIG_SEX_AROUSAL_CHANGED, PROC_REF(on_arousal))
	if(event_mask & ARTIFACT_USE)
		if(!activation_fade_duration)
			activation_fade_duration = rand(15 MINUTES, 60 MINUTES)
		for(var/datum/weakref/previous as anything in activation_wear_times)
			if(!previous.resolve())
				activation_wear_times -= previous
		activation_fade_started = REALTIMEOFDAY - (activation_wear_times?[WEAKREF(user)] || 0)
		schedule_attunement_milestone(user)
		activation = new(src)
		for(var/datum/artifact_effect/effect as anything in effects)
			if((effect.events & ARTIFACT_USE) && effect.aimed)
				activation.click_to_activate = TRUE
				break
		activation.localize_button(user)
		activation.Grant(user)
	if(event_mask & (ARTIFACT_USE | ARTIFACT_EMOTE))
		RegisterSignal(user, COMSIG_MOB_EMOTE, PROC_REF(on_emote))

	for(var/datum/artifact_effect/effect as anything in effects)
		effect.on_equip(user, parent)
		if(wearer != user || QDELETED(src))
			return
	for(var/datum/artifact_debuff/debuff as anything in debuffs)
		debuff.on_equip(user, parent)
		if(wearer != user || QDELETED(src))
			return
/datum/component/artifact/proc/detach_wearer()
	var/mob/living/old_wearer = wearer
	deltimer(attunement_timer)
	attunement_timer = null
	if(!isnull(activation_fade_started))
		if(!QDELETED(old_wearer))
			LAZYSET(activation_wear_times, WEAKREF(old_wearer), clamp(REALTIMEOFDAY - activation_fade_started, 0, activation_fade_duration))
		activation_fade_started = null
	wearer = null
	wear_slot = null
	clear_insights()
	clear_visual_pulses()
	if(!old_wearer)
		return
	wear_revision++
	if(resolved_mask == ARTIFACT_MASK_EMBER)
		old_wearer.remove_filter("artifact_ember_[REF(src)]")
	last_emote = null
	QDEL_NULL(body_snapshot)
	QDEL_NULL(activation)
	UnregisterSignal(old_wearer, list(
		COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH, COMSIG_ARTIFACT_ADJUST_DAMAGE,
		COMSIG_MOB_ATTACK_HAND, COMSIG_MOVABLE_MOVED, COMSIG_MOVABLE_HEAR, COMSIG_SEX_AROUSAL_CHANGED, COMSIG_MOB_EMOTE,
		COMSIG_ARTIFACT_ERP_PREF_CHANGED, COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT, SIGNAL_REMOVETRAIT(TRAIT_ARTIFACT_MORPHED),
	))
	REMOVE_TRAIT(old_wearer, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
	for(var/datum/artifact_effect/effect as anything in effects)
		effect.on_unequip(old_wearer, parent)
	for(var/datum/artifact_debuff/debuff as anything in debuffs)
		debuff.on_unequip(old_wearer, parent)

/datum/component/artifact/proc/suppress_for(duration, delay_activation = FALSE)
	var/suppression_end = world.time + duration
	var/extended = delay_activation && suppression_end > next_activation_time
	if(extended)
		next_activation_time = suppression_end
	if(suppression_end <= suppressed_until)
		return extended
	suppressed_until = suppression_end
	detach_wearer()
	deltimer(suppression_timer)
	suppression_timer = addtimer(CALLBACK(src, PROC_REF(end_suppression)), duration, TIMER_STOPPABLE)
	return TRUE

/datum/component/artifact/proc/end_suppression()
	suppression_timer = null
	var/obj/item/item = parent
	if(!QDELETED(item) && isliving(item.loc))
		var/mob/living/current = item.loc
		attach_wearer(current, current.is_holding(item) ? ITEM_SLOT_HANDS : current.get_slot_by_item(item))

/datum/component/artifact/proc/on_equipped(datum/source, mob/living/user, slot)
	SIGNAL_HANDLER
	if(isliving(user))
		attach_wearer(user, slot)

/datum/component/artifact/proc/on_dropped(datum/source, mob/user)
	SIGNAL_HANDLER
	if(user == wearer)
		detach_wearer()

/datum/component/artifact/proc/on_item_moved(obj/item/item)
	SIGNAL_HANDLER
	if(!wearer || item.loc != wearer)
		detach_wearer()

/datum/component/artifact/proc/on_item_lost()
	SIGNAL_HANDLER
	detach_wearer()

/datum/component/artifact/proc/on_wearer_lost()
	SIGNAL_HANDLER
	detach_wearer()

/datum/component/artifact/proc/on_item_attack(datum/source, mob/living/target, mob/living/user)
	SIGNAL_HANDLER
	if(user != wearer || !artifact_living_target(target) || user == target)
		return
	var/sequence = ++attack_sequence
	if(trigger_effects(ARTIFACT_ATTACK, user, target, sequence))
		return COMPONENT_CANCEL_ATTACK_CHAIN
	if(!QDELETED(src) && wearer == user && (event_mask & ARTIFACT_MISS))
		addtimer(CALLBACK(src, PROC_REF(check_miss), sequence, wear_revision, WEAKREF(user)), 0)

/datum/component/artifact/proc/check_miss(sequence, revision, datum/weakref/user_ref)
	var/mob/living/user = user_ref.resolve()
	if(user && user == wearer && wear_revision == revision && last_hit_sequence < sequence)
		trigger_effects(ARTIFACT_MISS, user, user, sequence)

/datum/component/artifact/proc/on_melee_hit(obj/item/source, mob/living/target, mob/living/user, obj/item/bodypart/part, damage)
	SIGNAL_HANDLER
	record_hit(user, target, damage, source.damtype, attack_sequence, part?.body_zone)

/datum/component/artifact/proc/on_simple_hit(obj/item/source, mob/living/target, mob/living/user, damage)
	SIGNAL_HANDLER
	record_hit(user, target, damage, source.damtype, attack_sequence)

/datum/component/artifact/proc/on_projectile_hit(datum/source, mob/living/user, mob/living/target, damage, damage_type)
	SIGNAL_HANDLER
	record_hit(user, target, damage, damage_type)

/datum/component/artifact/proc/record_hit(mob/living/user, mob/living/target, damage, damage_type, melee_sequence, hit_zone)
	if(user != wearer || user == target || damage <= 0)
		return
	if(melee_sequence)
		last_hit_sequence = melee_sequence
	trigger_effects(ARTIFACT_HIT, user, target, list("damage" = damage, "type" = damage_type, "melee_sequence" = melee_sequence, "zone" = hit_zone))

/datum/component/artifact/proc/on_damage(mob/living/source, list/hit)
	SIGNAL_HANDLER
	if(hit["damage"] > 0 && !GLOB.artifact_secondary_damage)
		trigger_effects(ARTIFACT_HURT, source, hit["attacker"], hit)

/datum/component/artifact/proc/on_touch(mob/living/source, mob/living/user, mob/living/target)
	SIGNAL_HANDLER
	if(!user.cmode && user.used_intent?.type == INTENT_HELP && target != user)
		trigger_effects(ARTIFACT_TOUCH, user, target)

/datum/component/artifact/proc/on_item_touch(obj/item/item, mob/living/user, atom/target)
	SIGNAL_HANDLER
	if(user == wearer && !user.cmode && target != user && user.is_holding(item) && isliving(target) && user.Adjacent(target))
		trigger_effects(ARTIFACT_TOUCH, user, target)

/datum/component/artifact/proc/on_wearer_moved(mob/living/source, atom/old_location, direction, forced)
	SIGNAL_HANDLER
	if(!forced && isturf(source.loc) && old_location != source.loc)
		trigger_effects(ARTIFACT_MOVE, source, source)

/datum/component/artifact/proc/on_hear(mob/living/source, list/speech)
	SIGNAL_HANDLER
	if(GLOB.artifact_repeating_speech || speech[HEARING_RADIO_FREQ] || source.stat != CONSCIOUS || !source.can_hear())
		return
	var/list/modes = speech[HEARING_MESSAGE_MODE]
	var/mob/living/speaker = speech[HEARING_SPEAKER]
	var/datum/language/language = speech[HEARING_LANGUAGE]
	if(!artifact_living_target(speaker) || (speaker != source && !source.Adjacent(speaker)) || (language && !(source.has_language(language) || source.check_language_hear(language))))
		return
	var/whisper = islist(modes) && (modes[WHISPER_MODE] in list(MODE_WHISPER, MODE_WHISPER_CRIT))
	var/event = ARTIFACT_SPEECH
	if(speaker != source && whisper)
		event |= ARTIFACT_WHISPER
	trigger_effects(event, source, speaker, list("text" = speech[HEARING_RAW_MESSAGE], "whisper" = whisper))

/datum/component/artifact/proc/on_arousal(mob/living/source)
	SIGNAL_HANDLER
	if(updating_arousal || wearer != source || !artifact_erp_allowed(source, source))
		return
	updating_arousal = TRUE
	var/level = artifact_arousal_level(source)
	for(var/datum/artifact_effect/effect as anything in effects + debuffs)
		if(effect.can_trigger(ARTIFACT_AROUSAL, source, source, level))
			effect.on_trigger(ARTIFACT_AROUSAL, source, source, parent, level)
		if(QDELETED(src) || wearer != source)
			break
	updating_arousal = FALSE

/datum/component/artifact/proc/on_emote(mob/living/source, datum/emote/used)
	SIGNAL_HANDLER
	if(!GLOB.artifact_repeating_emote && used?.key)
		last_emote = used
		trigger_effects(ARTIFACT_EMOTE, source, source, used.key)

/datum/component/artifact/proc/on_secondary_interaction(obj/item/item, mob/living/user, atom/target)
	SIGNAL_HANDLER
	if(istype(target, /obj/machinery/artificer_table) && user == wearer && !user.cmode && user.is_holding(item))
		INVOKE_ASYNC(src, PROC_REF(artificer_bench_menu), user, target)
		return ITEM_INTERACT_SUCCESS
	return NONE

/datum/component/artifact/proc/trigger_effects(event, mob/living/user, atom/target, value, datum/artifact_effect/code/confirmed_shift)
	if(!(event_mask & event) || wearer != user || !artifact_living_target(user) || world.time < suppressed_until || in_trigger_chain)
		return FALSE
	var/manual_activation = event == ARTIFACT_USE
	var/list/continuations
	if(confirmed_shift)
		if(!manual_activation || !(confirmed_shift in effects) || !value || activation?.shift_offer != value)
			return FALSE
		// A sibling property may have paid for this cast while consent was pending.
		if(value["paid"])
			continuations = list(confirmed_shift)
	else if(manual_activation && target == user)
		for(var/datum/artifact_effect/effect as anything in effects)
			if(effect.has_pending_activation())
				LAZYADD(continuations, effect)
	// Steps must neither consume combat readiness nor bypass their own throttle.
	if(manual_activation)
		if(!continuations && world.time < next_activation_time)
			return FALSE
	else if(event == ARTIFACT_MOVE)
		if(world.time < next_move_trigger_time)
			return FALSE
	else if(event != ARTIFACT_MISS && world.time < next_trigger_time)
		return FALSE
	in_trigger_chain = TRUE
	var/started_wear_revision = wear_revision
	if(manual_activation && settings["activation_style"])
		activation_recipients = list()
		private_activation_recipients = list()
		if(settings["activation_style"] == ARTIFACT_ACT_AUTO)
			spell_anchors = list()
	var/triggered = FALSE
	var/public_triggered = FALSE
	var/list/fired
	if(manual_activation)
		fired = list()
		if(identified)
			awakening_details = list()
	var/datum/artifact_effect/visual_effect
	// Pending second phases have already paid their activation cost.
	var/list/candidates = continuations || (confirmed_shift ? list(confirmed_shift) : effects)
	for(var/datum/artifact_effect/effect as anything in candidates)
		if(!effect.can_trigger(event, user, target, value))
			continue
		var/activated = manual_activation ? effect.trigger_use(user, target, parent, value) : effect.on_trigger(event, user, target, parent, value)
		triggered ||= activated
		if(activated && !QDELETED(src) && !QDELETED(effect))
			if(effect.pool_flag != ARTIFACT_POOL_ERP || artifact_erp_allowed(user, user))
				record_effect_discovery(user, effect.type)
			if(effect.numbers?["charges"])
				effect.charges--
			if(manual_activation && effect.pool_flag != ARTIFACT_POOL_ERP)
				fired += effect.type
			public_triggered ||= effect.pool_flag != ARTIFACT_POOL_ERP
			if(manual_activation)
				var/prefer_public_theme = effect.pool_flag != ARTIFACT_POOL_ERP && (visual_effect?.pool_flag == ARTIFACT_POOL_ERP || (effect.activation_hint && !visual_effect?.activation_hint))
				if(!visual_effect || prefer_public_theme)
					visual_effect = effect
		if(QDELETED(src) || started_wear_revision != wear_revision)
			break
	if(!continuations && !QDELETED(src) && started_wear_revision == wear_revision && (triggered || !manual_activation))
		for(var/datum/artifact_debuff/debuff as anything in debuffs)
			if(debuff.can_trigger(event, user, target, value) && debuff.on_trigger(event, user, target, parent, value))
				public_triggered ||= debuff.pool_flag != ARTIFACT_POOL_ERP
				triggered = TRUE
			if(QDELETED(src) || started_wear_revision != wear_revision)
				break
	if(triggered && !QDELETED(src))
		if(wearer == user)
			var/overload = max(0, count_wearer_artifacts(user) - 3)
			if(overload > 0 && prob(min(50, overload * 15)))
				user.adjust_jitter(1.5 SECONDS)
				to_chat(user, span_warning(artifact_localize(user, "Поля ваших артефактов вступают в интерференцию — по телу пробегает дрожь!", "Your artifacts' fields interfere — a tremor runs through you!")))
		if(manual_activation && !continuations)
			next_activation_time = world.time + activation_cooldown()
			if(activation?.shift_offer)
				activation.shift_offer["paid"] = TRUE
		else if(event == ARTIFACT_MOVE)
			next_move_trigger_time = world.time + ARTIFACT_REACTION_COOLDOWN
		else if(!manual_activation && event != ARTIFACT_MISS)
			next_trigger_time = world.time + ARTIFACT_REACTION_COOLDOWN
		if(manual_activation && started_wear_revision == wear_revision)
			var/datum/artifact_resonance/pair = artifact_matching_resonance(fired, settings["resonance"])
			var/report = awakening_report(user, fired, pair)
			if(report)
				to_chat(user, report)
			if(pair && identified && spell_anchors && spell_visual_is_public(FALSE) && visual_effect)
				// One late accent replaces the generic flash. Individual spells keep their own targets.
				visual_effect.spawn_spell_fx(list(), pair.profile, user, delay = 4, opacity = 220)
			show_activation_visual(user, public_triggered, visual_effect)
	awakening_details = null
	activation_recipients = null
	private_activation_recipients = null
	spell_anchors = null
	in_trigger_chain = FALSE
	return triggered

/datum/component/artifact/proc/record_effect_discovery(mob/living/user, effect_type)
	if(!user || !effect_type)
		return
	for(var/datum/weakref/ref as anything in discovered_effects)
		if(!ref.resolve())
			discovered_effects -= ref
	var/datum/weakref/user_ref = WEAKREF(user)
	LAZYINITLIST(discovered_effects)
	var/list/known = discovered_effects[user_ref]
	if(!known)
		known = list()
		discovered_effects[user_ref] = known
	known |= effect_type

/datum/component/artifact/proc/get_discovered_effects(mob/living/user)
	if(!user || !discovered_effects)
		return null
	var/list/known = discovered_effects[WEAKREF(user)]
	return known ? known.Copy() : null

/datum/component/artifact/proc/count_wearer_artifacts(mob/living/user)
	if(!user)
		return 0
	var/count = 0
	for(var/obj/item/item in ((user.held_items || list()) | user.get_equipped_items()))
		var/datum/component/artifact/other = item.GetComponent(/datum/component/artifact)
		if(other?.wearer == user)
			count++
	return count

/datum/component/artifact/proc/attunement_progress(mob/living/user)
	if(!(event_mask & ARTIFACT_USE) || !user || !activation_fade_duration)
		return 0
	var/worn = (user == wearer && !isnull(activation_fade_started)) ? (REALTIMEOFDAY - activation_fade_started) : (activation_wear_times?[WEAKREF(user)] || 0)
	return clamp(worn / activation_fade_duration, 0, 1)

/datum/component/artifact/proc/schedule_attunement_milestone(mob/living/user)
	deltimer(attunement_timer)
	attunement_timer = null
	if(!user || wearer != user || !(event_mask & ARTIFACT_USE) || !activation_fade_duration)
		return
	var/progress = attunement_progress(user)
	attunement_stage = progress >= 1 ? 2 : (progress >= 0.5 ? 1 : 0)
	if(attunement_stage == 2)
		return
	var/next_threshold = attunement_stage ? 1 : 0.5
	var/remaining = max(1, ceil((next_threshold - progress) * activation_fade_duration))
	attunement_timer = addtimer(CALLBACK(src, PROC_REF(on_attunement_milestone)), remaining, TIMER_STOPPABLE | TIMER_CLIENT_TIME)

/datum/component/artifact/proc/on_attunement_milestone()
	attunement_timer = null
	if(QDELETED(src) || QDELETED(wearer) || isnull(activation_fade_started))
		return
	var/previous_stage = attunement_stage
	schedule_attunement_milestone(wearer)
	if(previous_stage >= attunement_stage)
		return
	if(attunement_stage == 1)
		to_chat(wearer, span_notice(artifact_localize(wearer, "Вы начинаете чувствовать отклик [parent]…", "You begin to feel [parent] resonating with you...")))
	else
		var/delay = activation_cooldown() / (1 SECONDS)
		to_chat(wearer, span_notice(artifact_localize(wearer, "Вы полностью сроднились с [parent]. Текущая перезарядка — [delay] с.", "You have fully attuned to [parent]. Current cooldown is [delay]s.")))

/datum/component/artifact/proc/activation_cooldown()
	var/cd = activation_seconds SECONDS
	if(wearer)
		if(attunement_progress(wearer) >= 1)
			cd = round(cd * 0.85)
		var/overload = max(0, count_wearer_artifacts(wearer) - 3)
		if(overload > 0)
			cd = round(cd * (1 + overload * 0.25))
	return clamp(cd, ARTIFACT_MIN_ACTIVATION_SECONDS SECONDS, artifact_cooldown_ceiling(rarity) SECONDS)

/datum/component/artifact/proc/has_pending_activation()
	for(var/datum/artifact_effect/effect as anything in effects)
		if(effect.has_pending_activation())
			return TRUE
	return FALSE

/datum/component/artifact/proc/available_activation_range()
	. = ARTIFACT_USE_RANGE
	for(var/datum/artifact_effect/effect as anything in effects)
		if(effect.aimed && (effect.events & ARTIFACT_USE))
			. = max(., effect.activation_range())

/datum/component/artifact/proc/activation_seconds_left()
	return max(0, ceil((next_activation_time - world.time) / (1 SECONDS)))

/datum/component/artifact/proc/report_activation_cooldown(mob/living/user)
	var/remaining = activation_seconds_left()
	if(!remaining)
		return FALSE
	to_chat(user, span_notice(artifact_localize(user, "Артефакт восстанавливается. Осталось [remaining] с.", "The artifact is recharging. [remaining]s remaining.")))
	return TRUE

/datum/component/artifact/proc/extraction_risk(mob/living/user)
	var/engineering = artifact_skill_tier(user, /datum/attribute/skill/craft/engineering)
	var/mathematics = artifact_skill_tier(user, /datum/attribute/skill/labor/mathematics)
	var/skill_reduction = max(0, engineering - 1) * 8 + max(0, mathematics - 2) * 2
	var/success_cap = HAS_TRAIT(user, TRAIT_ENGINEERING_GOGGLES) ? ARTIFACT_SPECIALIST_CAP : ARTIFACT_EXTRACT_CAP
	return clamp(round((100 - core_stability) * 0.65 + exhaust_level * 0.35 - skill_reduction), 100 - success_cap, 100)

/datum/action/cooldown/artifact_activate
	name = "Пробудить артефакт"
	button_icon = 'modular_rmh/modular/artifacts/artifact_actions.dmi'
	button_icon_state = "artifact_awaken"
	desc = "Применить активные свойства предмета."
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_HANDS_BLOCKED
	retrigger_after_cooldown = FALSE
	show_to_observers = FALSE
	/// A failed property may explain why only if the whole activation failed.
	var/failure_reason
	/// Only the currently equipped action owns an outstanding movement invitation.
	var/list/shift_offer

/datum/action/cooldown/artifact_activate/Destroy()
	shift_offer = null
	return ..()

/datum/action/cooldown/artifact_activate/create_button()
	var/atom/movable/screen/movable/action_button/button = ..()
	var/datum/component/artifact/artifact = target
	if(artifact.identified)
		return button
	var/duration = artifact.activation_fade_duration
	var/elapsed = clamp(REALTIMEOFDAY - artifact.activation_fade_started, 0, duration)
	if(elapsed < duration)
		button.mouse_opacity = MOUSE_OPACITY_ICON
		button.alpha = round(255 * elapsed / duration)
		animate(button, alpha = 255, time = duration - elapsed, flags = ANIMATION_PARALLEL)
	return button

/// End the client's long alpha animation without replacing the action or its cooldown.
/datum/action/cooldown/artifact_activate/proc/reveal_buttons()
	for(var/datum/hud/hud as anything in viewers)
		var/atom/movable/screen/movable/action_button/button = viewers[hud]
		if(!QDELETED(button))
			animate(button)
			button.alpha = 255
			button.mouse_opacity = MOUSE_OPACITY_ICON
	build_all_button_icons(UPDATE_BUTTON_NAME | UPDATE_BUTTON_ICON)

/datum/action/cooldown/artifact_activate/proc/localize_button(mob/user)
	var/datum/component/artifact/artifact = target
	var/obj/item/item = artifact?.parent
	if(!item)
		return
	var/datum/artifact_effect/code/echo_anchor/echo = locate() in artifact.effects
	if(echo?.has_pending_activation())
		name = artifact_localize(user, "Вернуться", "Return")
		desc = echo.return_instructions(user)
		button_icon_state = "artifact_return"
		return
	button_icon_state = initial(button_icon_state)
	name = artifact_localize(user, "Пробудить [item.name]", "Awaken [item.name]")
	if(click_to_activate)
		desc = artifact_localize(user, "Выберите цель средней кнопкой мыши. Нажмите на себя для личных свойств.", "Middle-click a target. Target yourself to use personal powers.")
	else
		desc = artifact_localize(user, "Применить активные свойства предмета.", "Activate the item's powers.")

/// Shift-click reads the component. It never tests targets or fires an activation.
/datum/action/cooldown/artifact_activate/get_examine_lines(mob/user)
	var/datum/component/artifact/artifact = target
	if(!user || owner != user || QDELETED(artifact) || artifact.wearer != user || artifact.activation != src)
		return null
	var/list/lines = list()
	for(var/datum/artifact_effect/effect as anything in artifact.effects)
		if(!(effect.events & ARTIFACT_USE) || effect.pool_flag == ARTIFACT_POOL_ERP)
			continue
		var/capacity = effect.number("charges")
		if(!capacity)
			continue
		var/label = artifact.identified ? effect.display_name(user) : artifact_localize(user, "Заряды", "Charges")
		lines += "[label] — [effect.charges]/[capacity]"
	if(!length(lines))
		lines += artifact_localize(user, "Заряды не расходуются.", "No charges required.")
	var/remaining = artifact.activation_seconds_left()
	if(remaining)
		lines += artifact_localize(user, "До следующего пробуждения — [remaining] с.", "Awakening cooldown remaining — [remaining]s.")
	else
		var/delay = artifact.activation_cooldown() / (1 SECONDS)
		lines += artifact_localize(user, "Перезарядка после пробуждения — [delay] с.", "Cooldown after awakening — [delay]s.")
	return lines

/datum/action/cooldown/artifact_activate/Trigger(trigger_flags, atom/target)
	var/datum/component/artifact/artifact = src.target
	if(artifact && owner && artifact.wearer == owner && !artifact.has_pending_activation() && artifact.report_activation_cooldown(owner))
		return FALSE
	return ..()

/datum/action/cooldown/artifact_activate/Activate(atom/target)
	var/datum/component/artifact/artifact = src.target
	var/mob/living/user = owner
	if(QDELETED(artifact) || artifact.wearer != user)
		return FALSE
	if(shift_offer)
		to_chat(user, span_notice(artifact_localize(user, "Вы уже ожидаете ответа на перемещение.", "You are already waiting for a reply to a movement offer.")))
		return FALSE
	if(!(target == user && artifact.has_pending_activation()) && artifact.report_activation_cooldown(user))
		return FALSE
	if(QDELETED(target) || (target != user && !(target in view(artifact.available_activation_range(), user))))
		to_chat(user, span_warning(artifact_localize(user, "Цель слишком далеко.", "That target is too far away.")))
		return FALSE
	failure_reason = null
	if(!artifact.trigger_effects(ARTIFACT_USE, user, target))
		if(shift_offer)
			return TRUE
		to_chat(user, span_notice(failure_reason || artifact_localize(user, "Артефакт не отзывается. Проверьте цель, заряды и время восстановления.", "The artifact does not respond. Check the target, charges and recovery time.")))
		return FALSE
	return TRUE
