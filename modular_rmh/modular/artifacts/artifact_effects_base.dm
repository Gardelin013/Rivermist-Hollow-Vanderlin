/datum/artifact_effect
	var/abstract = TRUE
	var/name = "Неизвестный эффект"
	var/summary = "Изменяет свойства предмета"
	var/desc = "Скрытое свойство."
	var/name_en
	var/summary_en
	var/desc_en
	var/pool_flag = ARTIFACT_POOL_UTILITY
	var/allowed_categories = ARTIFACT_CAT_ALL
	var/effect_color = "#FFFFFF"
	var/mask_hint = ARTIFACT_MASK_NONE
	var/activation_hint = ARTIFACT_ACT_NONE
	var/events = NONE
	/// Aimed activations get a targeted action in the HUD.
	var/aimed = FALSE
	var/visualize_aimed_target = TRUE
	var/reacts_to_environment = FALSE
	var/automatic_spell_visual = TRUE
	var/spell_visual_condition
	/// Collected only during a cast that needs a second visual on each recipient.
	var/list/use_visual_recipients
	/// Space-separated names from the parameter catalog, readable on a type path.
	var/numeric_fields
	var/list/numbers
	var/charges = 0
	var/datum/component/artifact/holder
	var/list/datum/artifact_condition/conditions
	var/list/datum/weakref/temporary_visuals

/datum/artifact_effect/New(datum/component/artifact/artifact)
	holder = artifact
	numbers = holder.settings["effect_numbers"]?["[type]"]
	charges = number("charges")

/datum/artifact_effect/Destroy()
	clear_conditions()
	clear_temporary_visuals()
	holder = null
	numbers = null
	use_visual_recipients = null
	return ..()

/datum/artifact_effect/proc/localized_name(mob/reader)
	return artifact_localize(reader, name, name_en || name)

/// Only the wearer gets the result. Unidentified items must not disclose property names or rolls.
/datum/artifact_effect/proc/notify_wearer(mob/living/user, detail, hint)
	if(!user || user != holder?.wearer)
		return
	if(!holder.identified)
		to_chat(user, span_notice(hint))
		return
	if(holder.awakening_details && pool_flag != ARTIFACT_POOL_ERP)
		holder.awakening_details[type] = detail
		return
	to_chat(user, span_notice("[display_name(user)] — [detail]"))

/datum/artifact_effect/proc/localized_description(mob/reader)
	return artifact_localize(reader, desc, desc_en || desc)

/datum/artifact_effect/proc/localized_summary(mob/reader)
	return artifact_localize(reader, summary, summary_en || summary)

/datum/artifact_effect/proc/on_equip(mob/living/user, obj/item/source)
	return

/datum/artifact_effect/proc/on_unequip(mob/living/user, obj/item/source)
	clear_conditions()
	clear_temporary_visuals()

/datum/artifact_effect/proc/clear_temporary_visuals()
	for(var/datum/weakref/visual_ref as anything in temporary_visuals)
		var/datum/visual = visual_ref.resolve()
		if(visual)
			qdel(visual)
	temporary_visuals = null

/datum/artifact_effect/proc/show_haze(turf/tile, lifetime, tint)
	if(!tile || QDELETED(src))
		return
	var/obj/effect/temp_visual/artifact_haze/haze = new(tile, lifetime, tint)
	track_temporary_visual(haze)

/datum/artifact_effect/proc/track_temporary_visual(datum/visual)
	if(QDELETED(visual))
		return
	for(var/datum/weakref/visual_ref as anything in temporary_visuals)
		if(!visual_ref.resolve())
			LAZYREMOVE(temporary_visuals, visual_ref)
	LAZYADD(temporary_visuals, WEAKREF(visual))

/datum/artifact_effect/proc/clear_conditions()
	var/list/old_conditions = conditions
	conditions = null
	QDEL_LIST(old_conditions)

/datum/artifact_effect/proc/on_trigger(event, mob/living/user, atom/target, obj/item/source, value)
	return FALSE

/datum/artifact_effect/proc/trigger_use(mob/living/user, atom/target, obj/item/source, value)
	var/datum/component/artifact/artifact = holder
	var/wear_revision = artifact.wear_revision
	var/datum/artifact_spell_profile/profile
	if(automatic_spell_visual && artifact.settings["spell_visibility"] != ARTIFACT_SPELL_ALWAYS_HIDDEN)
		profile = artifact_spell_visual_profile(type)
	var/turf/origin = profile ? get_turf(user) : null
	var/turf/selected_tile = profile ? get_turf(target) : null
	if(profile?.shape == "blessing")
		use_visual_recipients = list()

	var/activated = on_trigger(ARTIFACT_USE, user, target, source, value)
	if(QDELETED(src))
		return activated
	var/list/recipients = use_visual_recipients
	use_visual_recipients = null
	if(!activated || QDELETED(artifact) || wear_revision != artifact.wear_revision)
		return activated
	if(aimed && visualize_aimed_target)
		note_activation_recipient(target)
	if(profile)
		var/mob/living/recipient = isliving(target) && !QDELETED(target) ? target : null
		render_spell_visual(profile, origin, recipient || selected_tile, radius = number("radius"), partner = recipient, recipients = recipients)
	return TRUE

/datum/artifact_effect/proc/fail_activation(reason)
	if(holder?.activation && !holder.activation.failure_reason)
		holder.activation.failure_reason = reason
	return FALSE

/datum/artifact_effect/proc/has_pending_activation()
	return FALSE

/datum/artifact_effect/proc/can_trigger(event, mob/living/user, atom/target, value)
	if(!(events & event))
		return FALSE
	if(numbers?["charges"] && !charges)
		if(event == ARTIFACT_USE)
			if(!holder?.identified)
				return fail_activation(artifact_localize(user, "Заряды иссякли.", "The charges are spent."))
			var/label = localized_name(user)
			return fail_activation(artifact_localize(user, "[label] — заряды закончились.", "[label] is out of charges."))
		return FALSE
	if(event == ARTIFACT_USE && user != target)
		if(!aimed || !target || get_dist(user, target) > activation_range())
			return FALSE
	if(event == ARTIFACT_HURT && !target && !reacts_to_environment)
		return FALSE
	return TRUE

/datum/artifact_effect/proc/activation_range()
	return ARTIFACT_USE_RANGE

/// Values are rolled on creation and stay with the artifact through drops and transfers.
/datum/artifact_effect/proc/number(field)
	return numbers?[field]

/datum/artifact_effect/proc/duration(field = "duration")
	return number(field) SECONDS

/datum/artifact_effect/proc/percent()
	return number("percent") / 100

/datum/artifact_effect/proc/note_activation_recipient(atom/recipient)
	if(QDELETED(recipient))
		return
	if(use_visual_recipients)
		use_visual_recipients |= recipient
	if(pool_flag == ARTIFACT_POOL_ERP)
		if(holder?.private_activation_recipients)
			holder.private_activation_recipients |= recipient
	else if(holder?.activation_recipients)
		holder.activation_recipients |= recipient

/datum/artifact_effect/proc/add_condition(mob/living/target, kind, duration, strength, max_stacks = 1, tick_interval)
	if(!artifact_living_target(target))
		return FALSE
	for(var/datum/artifact_condition/condition as anything in conditions)
		if(condition.kind == kind && condition.target_ref.resolve() == target && (kind != "mood" || condition.strength == strength))
			// Recasting a spent ward replenishes it. A new haste roll can change magnitude.
			if(kind == "arcane_ward" || kind == "guidance" || kind == "speed")
				if(kind == "speed" && condition.strength != strength)
					target.add_movespeed_modifier(REF(condition), override = TRUE, multiplicative_slowdown = strength)
				if(kind == "arcane_ward" && condition.ward_report_timer)
					condition.report_ward()
				condition.strength = strength
			condition.stacks = min(max_stacks, condition.stacks + 1)
			condition.refresh(duration)
			note_activation_recipient(target)
			return TRUE
	var/datum/artifact_condition/condition = new(src, target, kind, duration, strength, tick_interval)
	LAZYADD(conditions, condition)
	note_activation_recipient(target)
	return TRUE

/datum/artifact_debuff
	parent_type = /datum/artifact_effect
	name = "Неизвестное искажение"
	desc = "Побочное свойство."
	effect_color = "#FF6655"
	pool_flag = NONE

/datum/artifact_debuff/can_trigger(event, mob/living/user, atom/target, value)
	if(!..(event, user, event == ARTIFACT_USE ? user : target, value))
		return FALSE
	if(pool_flag == ARTIFACT_POOL_ERP && !artifact_erp_allowed(user, event == ARTIFACT_TOUCH ? target : user))
		return FALSE
	return TRUE

/// Bounded, source-owned changes. An expiry timer or losing the source removes the change.
/datum/artifact_condition
	var/datum/artifact_effect/effect
	var/datum/weakref/target_ref
	var/kind
	var/strength
	var/stacks = 1
	var/tick_interval
	var/end_time
	var/expiry_timer
	var/tick_timer
	var/list/datum/weakref/spell_visuals
	var/datum/weakref/throw_ref
	var/datum/weakref/aura_light_ref
	var/last_mimic_health
	var/last_ward_pulse
	var/ward_report_timer
	var/ward_absorbed = 0

/datum/artifact_condition/New(datum/artifact_effect/source, mob/living/target, new_kind, duration, new_strength, interval)
	effect = source
	target_ref = WEAKREF(target)
	kind = new_kind
	strength = new_strength
	tick_interval = interval
	RegisterSignal(target, list(COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(on_target_lost))
	switch(kind)
		if("speed", "court_guilt")
			target.add_movespeed_modifier(REF(src), multiplicative_slowdown = strength)
			if(kind == "court_guilt")
				RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_court_step))
		if("stealth")
			target.add_filter(REF(src), 3, list("type" = "color", "color" = list(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, strength, 0, 0, 0, 0)))
		if("armor", "vulnerability", "shield", "dodge", "arcane_ward", "hex")
			ADD_TRAIT(target, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
			RegisterSignal(target, COMSIG_ARTIFACT_ADJUST_DAMAGE, PROC_REF(on_incoming_damage))
		if("guidance")
			ADD_TRAIT(target, TRAIT_ARTIFACT_GUIDED, REF(src))
			RegisterSignal(target, COMSIG_ARTIFACT_OUTGOING_DAMAGE, PROC_REF(on_outgoing_damage))
		if("counterspell")
			RegisterSignal(target, COMSIG_MOB_ABILITY_STARTED, PROC_REF(on_spell_start))
		if("weaken", "duel")
			ADD_TRAIT(target, TRAIT_ARTIFACT_WEAKENED, REF(src))
			RegisterSignal(target, COMSIG_ARTIFACT_OUTGOING_DAMAGE, PROC_REF(on_outgoing_damage))
		if("pacify")
			ADD_TRAIT(target, TRAIT_PACIFISM, REF(src))
			if(target.ai_controller)
				target.ai_controller.CancelActions()
		if("duck")
			var/image/duck = image('modular_rmh/modular/artifacts/artifact_duck.dmi', target, "duck")
			duck.override = TRUE
			target.add_alt_appearance(/datum/atom_hud/alternate_appearance/basic/everyone, REF(src), duck)
		if("blood_mark")
			target.add_filter(REF(src), 2, outline_filter(1, "#BD2E42B0"))
		if("prism")
			target.add_filter(REF(src), 3, color_matrix_filter(strength))
		if("push_impact")
			RegisterSignal(target, COMSIG_MOVABLE_POST_THROW, PROC_REF(on_push_throw))
			RegisterSignal(target, COMSIG_MOVABLE_IMPACT, PROC_REF(on_push_impact))
		if("mimic")
			var/image/disguise = image(strength, target)
			disguise.override = TRUE
			target.add_alt_appearance(/datum/atom_hud/alternate_appearance/basic/everyone, REF(src), disguise)
			last_mimic_health = target.health
			RegisterSignal(target, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_mimic_hit))
		if("aura_trace")
			target.add_filter(REF(src), 3, outline_filter(1, strength))
			var/obj/effect/artifact_aura_light/glow = new(target, strength)
			aura_light_ref = WEAKREF(glow)
		if("mood")
			target.add_stress(strength)
			var/datum/stress_event/artifact_mood/mood = target.has_stress_type(strength)
			if(mood)
				mood.sources |= REF(src)
	if((kind in list("armor", "shield", "dodge", "regeneration", "arcane_ward", "guidance")) || (kind == "speed" && strength < 0))
		RegisterSignal(target, COMSIG_ARTIFACT_COLLECT_BOONS, PROC_REF(on_collect_boons))
	if((kind in list("poison", "weaken", "duel", "vulnerability", "counterspell", "court_guilt", "hex")) || (kind == "speed" && strength > 0))
		RegisterSignal(target, COMSIG_ARTIFACT_CLEANSE, PROC_REF(on_cleansed))
	refresh(duration)

/datum/artifact_condition/Destroy()
	deltimer(expiry_timer)
	deltimer(tick_timer)
	deltimer(ward_report_timer)
	clear_artifact_spell_visuals(spell_visuals)
	spell_visuals = null
	var/obj/effect/glow = aura_light_ref?.resolve()
	if(glow)
		qdel(glow)
	var/mob/living/target = target_ref?.resolve()
	if(target)
		switch(kind)
			if("speed", "court_guilt")
				target.remove_movespeed_modifier(REF(src))
			if("stealth")
				target.remove_filter(REF(src))
			if("armor", "vulnerability", "shield", "dodge", "arcane_ward", "hex")
				REMOVE_TRAIT(target, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
			if("guidance")
				REMOVE_TRAIT(target, TRAIT_ARTIFACT_GUIDED, REF(src))
			if("weaken", "duel")
				REMOVE_TRAIT(target, TRAIT_ARTIFACT_WEAKENED, REF(src))
			if("pacify")
				REMOVE_TRAIT(target, TRAIT_PACIFISM, REF(src))
			if("duck", "mimic")
				target.remove_alt_appearance(REF(src))
			if("blood_mark")
				target.remove_filter(REF(src))
			if("prism", "aura_trace")
				target.remove_filter(REF(src))
			if("mood")
				var/datum/stress_event/artifact_mood/mood = target.has_stress_type(strength)
				if(mood)
					mood.sources -= REF(src)
					if(!length(mood.sources))
						target.remove_stress(strength)
	if(effect)
		LAZYREMOVE(effect.conditions, src)
	effect = null
	target_ref = null
	return ..()

/datum/artifact_condition/proc/refresh(duration)
	end_time = world.time + duration
	deltimer(expiry_timer)
	expiry_timer = addtimer(CALLBACK(src, PROC_REF(expire)), duration, TIMER_STOPPABLE)
	schedule_tick()
	if(kind == effect.spell_visual_condition)
		clear_artifact_spell_visuals(spell_visuals)
		var/atom/target = target_ref.resolve()
		spell_visuals = effect.play_spell_visual(effect.type, target, target, lifetime = duration)

/datum/artifact_condition/proc/expire()
	expiry_timer = null
	if(kind == "arcane_ward")
		var/mob/living/target = target_ref.resolve()
		if(target)
			report_ward(expired = TRUE)
			effect.play_spell_visual("ward_expire", target, target)
	qdel(src)

/datum/artifact_condition/proc/on_target_lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/artifact_condition/proc/tick()
	tick_timer = null
	var/mob/living/target = target_ref.resolve()
	if(!artifact_living_target(target))
		qdel(src)
		return
	switch(kind)
		if("poison")
			artifact_deal_damage(target, min(strength * stacks, ARTIFACT_MAX_POISON_PER_TICK), TOX)
		if("regeneration")
			target.heal_overall_damage(strength, strength)
	if(!QDELETED(src))
		schedule_tick()

/// A refresh after the last scheduled tick must restart the chain, without delaying a pending tick.
/datum/artifact_condition/proc/schedule_tick()
	if(tick_interval && !tick_timer && world.time + tick_interval < end_time)
		tick_timer = addtimer(CALLBACK(src, PROC_REF(tick)), tick_interval, TIMER_STOPPABLE)

/datum/artifact_condition/proc/on_incoming_damage(datum/source, list/hit)
	SIGNAL_HANDLER
	if(hit["damage"] <= 0)
		return
	if(hit["bypass_temporary_guard"] && (kind == "armor" || kind == "shield" || kind == "arcane_ward"))
		return
	switch(kind)
		if("armor")
			hit["damage"] = max(0, hit["damage"] - strength)
		if("vulnerability")
			if(hit["type"] == BRUTE)
				hit["damage"] *= strength
		if("shield")
			hit["damage"] = max(0, hit["damage"] - strength)
			hit["guard_spent"] = TRUE
			qdel(src)
		if("arcane_ward")
			absorb_ward(source, hit)
		if("dodge")
			if(!hit["attacker"])
				return
			hit["damage"] = 0
			to_chat(source, span_notice(artifact_localize(source, "Артефакт уводит вас из-под удара.", "The artifact draws you out of the blow's path.")))
			qdel(src)
		if("hex")
			if(hit["attacker"] && hit["attacker"] == effect?.holder?.wearer)
				hit["damage"] *= 1 + strength
				var/mob/living/victim = source
				if(artifact_living_target(victim))
					victim.adjust_stamina(4, force_emote = FALSE, energy_loss_mult = 0)

/datum/artifact_condition/proc/absorb_ward(mob/living/target, list/hit)
	var/blocked = min(hit["damage"], strength)
	hit["damage"] -= blocked
	hit["guard_spent"] = TRUE
	strength -= blocked
	ward_absorbed += blocked
	if(strength <= 0)
		effect.play_spell_visual("ward_break", target, target)
		report_ward()
		qdel(src)
		return

	// Replace the sustained arcs only when crossing the threshold. Keep the original expiry.
	var/half = effect.number("guard") * 0.5
	if(strength <= half && strength + blocked > half && end_time > world.time)
		clear_artifact_spell_visuals(spell_visuals)
		spell_visuals = effect.play_spell_visual("ward_low", target, target, lifetime = end_time - world.time)
	if(last_ward_pulse != world.time)
		last_ward_pulse = world.time
		effect.play_spell_visual("ward_hit", target, target)
	if(!ward_report_timer)
		ward_report_timer = addtimer(CALLBACK(src, PROC_REF(report_ward)), 0.5 SECONDS, TIMER_STOPPABLE)

/// Summarize a volley once. Break, expiry and replenishment flush a pending report.
/datum/artifact_condition/proc/report_ward(expired = FALSE)
	deltimer(ward_report_timer)
	ward_report_timer = null
	var/mob/living/target = target_ref?.resolve()
	var/amount = round(ward_absorbed, 0.1)
	ward_absorbed = 0
	if(!target)
		return
	var/detail = amount ? artifact_localize(target, "поглощено [amount] урона. ", "absorbed [amount] damage. ") : ""
	if(expired)
		detail += artifact_localize(target, "Время действия истекло.", "The barrier faded.")
	else if(strength <= 0)
		detail += artifact_localize(target, "Барьер разбит.", "The barrier shattered.")
	else
		var/left = round(strength, 0.1)
		detail += artifact_localize(target, "Осталось [left] из [effect.number("guard")].", "[left] of [effect.number("guard")] left.")
	var/hint = (expired || strength <= 0) ? artifact_localize(target, "Защита исчезла.", "The protection is gone.") : artifact_localize(target, "Что-то смягчило удар.", "Something softened the blow.")
	effect.notify_wearer(target, detail, hint)

/datum/artifact_condition/proc/on_outgoing_damage(datum/source, list/modifiers)
	SIGNAL_HANDLER
	if(kind == "duel" && modifiers["target"] == effect?.holder?.wearer)
		return
	if(kind == "weaken" || kind == "duel")
		modifiers["penalty"] = max(modifiers["penalty"], strength)
	else if(modifiers["type"] == BRUTE)
		modifiers["bonus"] = max(modifiers["bonus"], strength)

/datum/artifact_condition/proc/on_collect_boons(datum/source, list/boons, include_uncopyable = FALSE)
	SIGNAL_HANDLER
	// With multiple subscribers _SendSignal appends the signal name to omitted arguments.
	if(include_uncopyable != TRUE && (kind == "arcane_ward" || kind == "guidance"))
		return
	if(end_time > world.time)
		boons += list(list("kind" = kind, "duration" = end_time - world.time, "strength" = strength, "interval" = tick_interval))

/datum/artifact_condition/proc/on_cleansed(datum/source, list/cleansed)
	SIGNAL_HANDLER
	if(cleansed["remaining"] > 0)
		cleansed["remaining"]--
		cleansed["count"]++
		qdel(src)

/proc/artifact_living_target(atom/target)
	if(!isliving(target) || QDELETED(target))
		return FALSE
	var/mob/living/living_target = target
	return living_target.stat != DEAD

/// Direct casts can spend a shield without wounding its bearer. On-wound bonuses still require injury.
/proc/artifact_deal_damage(mob/living/target, amount, damage_type = BRUTE, def_zone = BODY_ZONE_CHEST, cutting = FALSE, bypass_temporary_guard = FALSE, count_guard = FALSE)
	if(!artifact_living_target(target) || amount <= 0)
		return FALSE
	GLOB.artifact_secondary_damage++
	var/list/previous_context = target.artifact_damage_context
	var/list/context
	if(count_guard || bypass_temporary_guard)
		context = list("bypass_temporary_guard" = bypass_temporary_guard)
	target.artifact_damage_context = context
	. = target.apply_damage(amount, damage_type, def_zone, skip_dtype = TRUE, can_crit = FALSE)
	target.artifact_damage_context = previous_context
	if(. && iscarbon(target) && (damage_type == BRUTE || damage_type == BURN))
		// Carbon limbs derive their damage from injuries. Use the same second step as melee.
		var/mob/living/carbon/carbon_target = target
		var/obj/item/bodypart/part = carbon_target.get_bodypart(def_zone)
		if(part)
			var/before = part.get_damage()
			var/wound_type = damage_type == BURN ? WOUND_BURN : (cutting ? WOUND_SLASH : WOUND_INTERNAL_BRUISE)
			part.bodypart_attacked_by(wound_type, ., null, def_zone, silent = TRUE, modifiers = list(CRIT_MOD_CHANCE = -100), organ_bonus = CANT_ORGAN, pre_applied = TRUE, allow_minor_injury = TRUE)
			. = part.get_damage() > before
	GLOB.artifact_secondary_damage--
	if(count_guard && context["guard_spent"])
		return TRUE

/obj/projectile/proc/report_artifact_damage(mob/living/shooter, mob/living/victim, amount)
	if(fired_from && shooter && amount > 0)
		SEND_SIGNAL(fired_from, COMSIG_ARTIFACT_PROJECTILE_DAMAGE, shooter, victim, amount, damage_type)

/// Shared by every artifact on this victim, including delayed throw impacts.
/proc/artifact_apply_control(mob/living/target, kind, requested_time)
	if(!artifact_living_target(target) || world.time < target.artifact_control_ready_at)
		return FALSE
	var/control_time = min(requested_time, ARTIFACT_MAX_CONTROL_SECONDS SECONDS)
	var/datum/status_effect/incapacitating/status
	switch(kind)
		if(ARTIFACT_CONTROL_ROOT)
			status = target.Immobilize(control_time)
			if(!status)
				return FALSE
		if(ARTIFACT_CONTROL_KNOCKDOWN)
			status = target.Knockdown(control_time)
			if(!status)
				return FALSE
		if(ARTIFACT_CONTROL_DELAY)
			var/previous = target.next_move
			target.changeNext_move(control_time)
			// Critical condition and action-speed modifiers may multiply the delay.
			target.next_move = max(previous, min(target.next_move, world.time + control_time))
			if(target.next_move <= previous)
				return FALSE
		else
			return FALSE
	if(status && status.duration == world.time + control_time)
		addtimer(CALLBACK(status, TYPE_PROC_REF(/datum/status_effect/incapacitating, expire_artifact_control)), control_time)
	target.artifact_control_ready_at = world.time + control_time + ARTIFACT_CONTROL_RECOVERY
	return TRUE

/// Native non-ticking stuns are swept every two seconds. End ours on time unless another source extended it.
/datum/status_effect/incapacitating/proc/expire_artifact_control()
	if(duration != -1 && duration <= world.time)
		qdel(src)

/mob/living
	var/tmp/artifact_control_ready_at = 0
	var/tmp/list/artifact_damage_context

/// Called by native damage after armor. The list lets independent sources compose their changes.
/mob/living/proc/artifact_adjust_incoming_damage(amount, damage_type, forced, mob/living/attack_source)
	if(forced || amount <= 0)
		return amount
	var/has_receiver = HAS_TRAIT(src, TRAIT_ARTIFACT_DAMAGE_RECEIVER)
	if(!has_receiver && !attack_source && !damage_attack_context_weakref)
		return amount
	var/mob/living/attacker = GLOB.artifact_secondary_damage ? null : (attack_source || get_damage_attack_context())
	if(attacker && (HAS_TRAIT(attacker, TRAIT_ARTIFACT_WEAKENED) || HAS_TRAIT(attacker, TRAIT_ARTIFACT_GUIDED)))
		var/list/modifiers = list("type" = damage_type, "target" = src, "penalty" = 0, "bonus" = 0)
		SEND_SIGNAL(attacker, COMSIG_ARTIFACT_OUTGOING_DAMAGE, modifiers)
		amount *= (1 - modifiers["penalty"]) * (1 + modifiers["bonus"])
	if(!has_receiver)
		return amount
	var/list/hit = list("damage" = amount, "type" = damage_type, "attacker" = attacker, "bypass_temporary_guard" = artifact_damage_context?["bypass_temporary_guard"])
	SEND_SIGNAL(src, COMSIG_ARTIFACT_ADJUST_DAMAGE, hit)
	if(artifact_damage_context && hit["guard_spent"])
		artifact_damage_context["guard_spent"] = TRUE
	return max(0, hit["damage"])

/proc/artifact_roll_rarity()
	switch(rand(1, 100))
		if(1 to 42)
			return ARTIFACT_RARITY_COMMON
		if(43 to 67)
			return ARTIFACT_RARITY_UNCOMMON
		if(68 to 83)
			return ARTIFACT_RARITY_RARE
		if(84 to 92)
			return ARTIFACT_RARITY_EPIC
		if(93 to 98)
			return ARTIFACT_RARITY_MYTHIC
		if(99 to 100)
			return ARTIFACT_RARITY_LEGENDARY

/proc/artifact_item_category(item_type)
	if(ispath(item_type, /obj/item/weapon/shield))
		return ARTIFACT_CAT_ARMOR
	if(ispath(item_type, /obj/item/weapon) || ispath(item_type, /obj/item/gun))
		return ARTIFACT_CAT_WEAPON
	if(ispath(item_type, /obj/item/clothing/ring) || ispath(item_type, /obj/item/clothing/neck) || ispath(item_type, /obj/item/clothing/wrists) || ispath(item_type, /obj/item/clothing/head/crown))
		return ARTIFACT_CAT_JEWELRY
	if(ispath(item_type, /obj/item/clothing))
		var/obj/item/clothing/clothing_type = item_type
		if(ispath(item_type, /obj/item/clothing/armor) || ispath(item_type, /obj/item/clothing/head/helmet) || initial(clothing_type.armor_class) > ARMOR_CLASS_NONE)
			return ARTIFACT_CAT_ARMOR
		return ARTIFACT_CAT_CLOTHING
	if(ispath(item_type, /obj/item/toy))
		return ARTIFACT_CAT_TOY
	return ARTIFACT_CAT_MUNDANE

/proc/artifact_effect_catalog(debuffs = FALSE)
	var/static/list/effect_types
	var/static/list/debuff_types
	if(!effect_types)
		effect_types = list()
		debuff_types = list()
		for(var/datum/artifact_effect/entry as anything in subtypesof(/datum/artifact_effect))
			if(initial(entry.abstract))
				continue
			if(ispath(entry, /datum/artifact_debuff))
				debuff_types += entry
			else
				effect_types += entry
	return debuffs ? debuff_types : effect_types

/proc/artifact_available_effects(item_type, pools, debuffs = FALSE)
	var/category = artifact_item_category(item_type)
	var/list/eligible = list()
	for(var/datum/artifact_effect/entry as anything in artifact_effect_catalog(debuffs))
		var/pool = initial(entry.pool_flag)
		if((pool ? (pool & pools) : debuffs) && (initial(entry.allowed_categories) & category))
			eligible += entry
	return eligible

/proc/artifact_available_debuffs(item_type, pools)
	return artifact_available_effects(item_type, pools, TRUE)

/// Constellations have a crafting branch of their own. Some span several loot pools.
/proc/artifact_effect_school(datum/artifact_effect/entry)
	var/path = "[entry]"
	var/end = findtext(path, "/", length("/datum/artifact_effect/") + 1)
	return end ? copytext(path, 1, end + 1) : ""

/proc/artifact_direction_matches(datum/artifact_effect/entry, pool, event, school)
	if(event && !(initial(entry.events) & event))
		return FALSE
	var/branch = artifact_effect_school(entry)
	if(length(school) && branch != school)
		return FALSE
	var/crafting_pool = artifact_school_pool(branch) || initial(entry.pool_flag)
	return !pool || !!(crafting_pool & pool)

/proc/artifact_pick_directed(list/available, preferred_pool, preferred_event, preferred_school)
	var/list/candidates = list()
	for(var/datum/artifact_effect/entry as anything in available)
		if(artifact_direction_matches(entry, preferred_pool, preferred_event, preferred_school))
			candidates += entry
	if(!length(candidates))
		return null
	var/chosen = pick(candidates)
	available -= chosen
	return chosen

/proc/artifact_min_effects(rarity)
	return rarity >= ARTIFACT_RARITY_MYTHIC ? 3 : (rarity >= ARTIFACT_RARITY_RARE ? 2 : 1)

/proc/artifact_distortion_chance(stability)
	return clamp(round(85 - clamp(stability, 0, 100) * 0.75), 10, 75)

/proc/artifact_distortion_checks(stability, count)
	return stability >= 70 ? max(1, round(count * 0.75)) : count

/// Integrate the chance of at least one distortion over all possible extra slots.
/// Standard workshop categories each have more effects than slots and non-USE distortions.
/proc/artifact_distortion_risk(rarity, stability)
	var/minimum = artifact_min_effects(rarity)
	var/optional = rarity - minimum
	var/extra = ARTIFACT_EXTRA_EFFECT_CHANCE / 100
	var/clean = 1 - artifact_distortion_chance(stability) / 100
	var/list/weights = list(1)
	for(var/slot in 1 to optional)
		weights += 0
		for(var/index in length(weights) to 2 step -1)
			weights[index] = weights[index] * (1 - extra) + weights[index - 1] * extra
		weights[1] *= 1 - extra
	var/risk = 0
	for(var/index in 1 to length(weights))
		var/checks = artifact_distortion_checks(stability, minimum + index - 1)
		risk += weights[index] * (1 - clean ** checks)
	return round(risk * 100, 0.1)

/// Returns paths only. Both live components and the constructor roll through this proc.
/proc/artifact_roll_effects(item_type, rarity, pools, stability = 75, preferred_pool = NONE, direction_chance = 75, preferred_event = NONE, preferred_school = null)
	var/list/available = artifact_available_effects(item_type, pools)
	if(!length(available))
		return null
	var/list/effects = list()
	var/has_direction = preferred_pool || preferred_event || length(preferred_school)
	var/clamped_direction = clamp(direction_chance, 0, 100)
	if(has_direction && prob(clamped_direction))
		var/chosen = artifact_pick_directed(available, preferred_pool, preferred_event, preferred_school)
		if(!chosen)
			return null
		effects += chosen
	else
		effects += pick_n_take(available)
	var/list/debuffs = list()
	var/list/available_debuffs = artifact_available_debuffs(item_type, pools)
	var/min_effects = artifact_min_effects(rarity)
	for(var/index in 2 to rarity)
		if(length(available) && (length(effects) < min_effects || prob(ARTIFACT_EXTRA_EFFECT_CHANCE)))
			var/chosen
			if(index == 2 && has_direction && prob(round(clamped_direction * 0.5)))
				chosen = artifact_pick_directed(available, preferred_pool, preferred_event, preferred_school)
			effects += chosen || pick_n_take(available)
	var/has_activation = FALSE
	for(var/datum/artifact_effect/entry as anything in effects)
		if(initial(entry.events) & ARTIFACT_USE)
			has_activation = TRUE
			break
	if(!has_activation)
		for(var/datum/artifact_debuff/entry as anything in available_debuffs)
			if(initial(entry.events) == ARTIFACT_USE)
				available_debuffs -= entry
	var/debuff_chance = artifact_distortion_chance(stability)
	var/max_debuffs = artifact_distortion_checks(stability, length(effects))
	for(var/index in 1 to max_debuffs)
		if(length(available_debuffs) && prob(debuff_chance))
			debuffs += pick_n_take(available_debuffs)
	return list("effects" = effects, "debuffs" = debuffs)

/proc/artifact_event_description(events, mob/reader)
	var/list/triggers = list()
	if(events & ARTIFACT_WEAR)
		triggers += artifact_localize(reader, "при экипировке", "while equipped")
	if(events & ARTIFACT_HIT)
		triggers += artifact_localize(reader, "при попадании", "on hit")
	if(events & ARTIFACT_HURT)
		triggers += artifact_localize(reader, "при получении урона", "on taking damage")
	if(events & ARTIFACT_USE)
		triggers += artifact_localize(reader, "по кнопке артефакта", "on activation")
	if(events & ARTIFACT_TOUCH)
		triggers += artifact_localize(reader, "при мирном касании", "on peaceful contact")
	if(events & ARTIFACT_MOVE)
		triggers += artifact_localize(reader, "при смене клетки", "on taking a step")
	if(events & ARTIFACT_WHISPER)
		triggers += artifact_localize(reader, "при услышанном шёпоте", "on hearing a whisper")
	if(events & ARTIFACT_SPEECH)
		triggers += artifact_localize(reader, "при речи или шёпоте", "on speech or whispers")
	if(events & ARTIFACT_EMOTE)
		triggers += artifact_localize(reader, "при эмоции", "on emote")
	if(events & ARTIFACT_MISS)
		triggers += artifact_localize(reader, "при промахе", "on a miss")
	if(events & ARTIFACT_AROUSAL)
		triggers += artifact_localize(reader, "при изменении состояния носителя", "when the wearer's state changes")
	if(events & ARTIFACT_ATTACK)
		triggers += artifact_localize(reader, "перед атакой", "before an attack")
	return jointext(triggers, ", ")

/datum/artifact_condition/proc/on_push_throw(datum/source, datum/thrownthing/throwing, spin)
	SIGNAL_HANDLER
	throw_ref = WEAKREF(throwing)
	UnregisterSignal(source, COMSIG_MOVABLE_POST_THROW)

/datum/artifact_condition/proc/on_push_impact(mob/living/target, atom/obstacle, datum/thrownthing/throwing)
	SIGNAL_HANDLER
	if(!IS_WEAKREF_OF(throw_ref, throwing))
		return
	if(obstacle?.density && !ismob(obstacle) && throwing.dist_travelled < throwing.maxrange && artifact_living_target(target))
		artifact_apply_control(target, ARTIFACT_CONTROL_KNOCKDOWN, strength)
	qdel(src)

/datum/artifact_condition/proc/on_mimic_hit(mob/living/target)
	SIGNAL_HANDLER
	if(target.health < last_mimic_health)
		qdel(src)
	else
		last_mimic_health = target.health

/datum/artifact_condition/proc/on_court_step(mob/living/target, atom/old_location, direction, forced)
	SIGNAL_HANDLER
	if(!forced && isturf(target.loc) && old_location != target.loc)
		playsound(target, 'sound/items/servant_bell.ogg', 22, TRUE, -4)

/obj/effect/artifact_aura_light
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/artifact_aura_light/Initialize(mapload, tint)
	. = ..()
	set_light(2, 1, 0.8, l_color = tint, l_on = TRUE)

/datum/stress_event/artifact_mood
	var/list/sources = list()
	var/desc_en

/datum/stress_event/artifact_mood/get_desc(mob/living/user)
	return artifact_localize(user, desc, desc_en)

/proc/artifact_repeat_emote(mob/living/user, key)
	var/previous = GLOB.artifact_repeating_emote
	GLOB.artifact_repeating_emote = TRUE
	user.emote(key, forced = TRUE)
	GLOB.artifact_repeating_emote = previous
