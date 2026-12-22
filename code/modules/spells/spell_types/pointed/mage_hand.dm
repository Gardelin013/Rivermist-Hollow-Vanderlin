/datum/action/cooldown/spell/mage_hand
	name = "Mage Hand"
	desc = "Shape an arcyne hand that can touch a visible living target from afar, or yourself. Cast on a loose object, it holds the object for you to float about or work from afar."
	button_icon_state = "prestidigitation"
	self_cast_possible = TRUE
	cast_range = 14

	point_cost = 2
	school = SCHOOL_TRANSMUTATION
	charge_required = FALSE
	cooldown_time = 2 MINUTES
	spell_cost = 50

	invocation = "Manus arcyne."
	invocation_type = INVOCATION_WHISPER
	attunements = list(
		/datum/attunement/arcyne = 0.2,
	)

	var/tether_duration = 2 MINUTES
	var/can_scrying = FALSE
	/// Cost of taking hold of an object. Grabs skip the cooldown.
	var/grab_cost = 15

/datum/action/cooldown/spell/mage_hand/scrying
	name = "Scrying Mage Hand"
	desc = "Project Mage Hand through a scrying vision."
	spell_cost = 0
	cooldown_time = 0

/datum/action/cooldown/spell/mage_hand/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	if(!owner || !isliving(owner))
		return FALSE
	if(isobj(cast_on))
		return is_valid_grab_target(cast_on)
	if(!isliving(cast_on))
		return FALSE

	var/mob/living/caster = owner
	var/mob/living/target = cast_on
	if(QDELETED(target) || target.stat == DEAD)
		return FALSE
	if(target == caster)
		return TRUE
	if(get_dist(caster, target) > cast_range)
		return FALSE
	if(!can_see(caster, target, cast_range))
		return FALSE
	if(is_mage_hand_warded(caster, target) || is_mage_hand_refused(caster, target))
		owner.balloon_alert(owner, "the hand won't take hold!")
		return FALSE
	if(get_mage_hand_context(caster, target))
		owner.balloon_alert(owner, "already held!")
		return FALSE
	return TRUE

/datum/action/cooldown/spell/mage_hand/proc/is_valid_grab_target(obj/target)
	if(get_dist(owner, target) > cast_range || !can_see(owner, target, cast_range))
		return FALSE
	if(!can_tk_hold(target))
		owner.balloon_alert(owner, "the hand can't hold that!")
		return FALSE
	if(HAS_TRAIT(target, TRAIT_TELEKINESIS_CONTROLLED))
		owner.balloon_alert(owner, "already held!")
		return FALSE
	// A new grab replaces the old one, so its hand counts as free.
	if(!length(owner.get_empty_held_indexes()) && !(locate(/obj/item/tk_grab) in owner.held_items))
		owner.balloon_alert(owner, "need a free hand!")
		return FALSE
	return TRUE

/datum/action/cooldown/spell/mage_hand/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	// Grabs pay their own smaller cost in cast() and leave the cooldown to tethers.
	if(isobj(cast_on))
		. |= SPELL_NO_IMMEDIATE_COOLDOWN | SPELL_NO_IMMEDIATE_COST

/datum/action/cooldown/spell/mage_hand/cast(atom/cast_on)
	. = ..()
	var/mob/living/caster = owner
	if(!caster || !cast_on || !is_valid_target(cast_on))
		return

	if(isobj(cast_on))
		if(!start_mage_hand_grab(caster, cast_on, cast_range))
			return
		var/spent_cost = invoke_cost(grab_cost)
		if(spent_cost)
			handle_exp(spent_cost)
		to_chat(caster, span_notice("A ghostly hand takes hold of [cast_on]."))
		return

	// Casting needs sight; keeping the hand only needs range.
	if(!start_mage_hand_tether(caster, cast_on, tether_duration, cast_range, TRUE, FALSE, TRUE))
		return

	if(cast_on == caster)
		caster.visible_message(
			span_notice("A ghostly blue hand shimmers around [caster]."),
			span_notice("A ghostly hand takes shape at my side."),
		)
		return

	to_chat(caster, span_notice("I send a ghostly hand toward [cast_on]."))
	cast_on.visible_message(
		span_notice("A ghostly blue hand shimmers around [cast_on]."),
		span_notice("A ghostly blue hand shimmers around me."),
	)

/proc/start_mage_hand_tether(mob/living/caster, mob/living/target, duration = 2 MINUTES, range = 7, requires_range = TRUE, requires_line_of_sight = FALSE, show_ui = TRUE)
	if(!caster || !target)
		return FALSE
	if(QDELETED(caster) || QDELETED(target))
		return FALSE
	if(caster.stat != CONSCIOUS || target.stat == DEAD)
		return FALSE
	if(!caster.loc || !target.loc)
		return FALSE
	if(is_mage_hand_warded(caster, target) || is_mage_hand_refused(caster, target))
		return FALSE
	// A held target can't be grabbed afresh to reset the grip and the clock.
	if(get_mage_hand_context(caster, target))
		return FALSE

	clear_mage_hand_tethers_for(caster)
	var/datum/sex_scene_controller/scene_controller = caster.open_sex_scene(target, FALSE)
	if(!scene_controller)
		return FALSE

	var/datum/sex_remote_context/mage_hand/context = new(caster, target, duration, range)
	context.requires_range = requires_range
	context.requires_line_of_sight = requires_line_of_sight
	scene_controller.set_remote_context(context)
	context.send_resist_prompt(TRUE)
	if(show_ui)
		scene_controller.show_ui()
	return TRUE

/// Puts a ghostly hand holding `target` in the caster's hand. The caster only ever holds one; a new grab replaces the old.
/proc/start_mage_hand_grab(mob/living/caster, obj/target, range = 7)
	if(!caster || caster.stat != CONSCIOUS || !can_tk_hold(target) || HAS_TRAIT(target, TRAIT_TELEKINESIS_CONTROLLED))
		return FALSE
	for(var/obj/item/tk_grab/old_grab in caster.held_items)
		qdel(old_grab)
	var/obj/item/tk_grab/grab = new(caster.drop_location())
	grab.tk_user = caster
	grab.max_range = range
	if(!caster.put_in_active_hand(grab) && !caster.put_in_hands(grab))
		qdel(grab)
		return FALSE
	if(!grab.focus_object(target))
		qdel(grab)
		return FALSE
	return TRUE

/// TRUE while the target recently got rid of a Mage Hand. Never blocks a caster's hand on themself.
/proc/is_mage_hand_warded(mob/living/caster, mob/living/target)
	if(!target || caster == target)
		return FALSE
	return !!target.has_status_effect(/datum/status_effect/mage_hand_ward)

/// TRUE when the target's lust magic preference or anti-magic keeps another's hand off them.
/// Checking spends no anti-magic charges.
/proc/is_mage_hand_refused(mob/living/caster, mob/living/target)
	if(!target || caster == target)
		return FALSE
	return !target.allows_lust_magic() || target.can_block_magic(MAGIC_RESISTANCE, 0)

/proc/can_start_scrying_mage_hand(mob/living/caster, mob/living/target)
	if(!caster || !target || caster == target)
		return FALSE
	if(QDELETED(caster) || QDELETED(target))
		return FALSE
	if(caster.stat != CONSCIOUS || target.stat == DEAD)
		return FALSE
	if(!caster.loc || !target.loc)
		return FALSE
	if(is_mage_hand_warded(caster, target) || is_mage_hand_refused(caster, target))
		return FALSE
	if(get_mage_hand_context(caster, target))
		return FALSE
	var/datum/action/cooldown/spell/mage_hand/mage_hand = caster.get_spell(/datum/action/cooldown/spell/mage_hand, TRUE)
	if(!mage_hand?.can_scrying)
		return FALSE
	return TRUE

/proc/start_scrying_mage_hand(mob/living/caster, mob/living/target, show_ui = TRUE)
	if(!can_start_scrying_mage_hand(caster, target))
		return FALSE
	if(!start_mage_hand_tether(caster, target, 2 MINUTES, 7, FALSE, FALSE, show_ui))
		return FALSE

	to_chat(caster, span_notice("I send a ghostly hand through my scrying vision toward [target]."))
	to_chat(target, span_notice("A ghostly blue hand shimmers around me."))
	return TRUE

/// Button on a scrying vision for casters who can project Mage Hand through it.
/datum/action/scrying_mage_hand
	name = "Reach With Mage Hand"
	desc = "Project Mage Hand through this scrying vision."
	button_icon_state = "prestidigitation"

/datum/action/scrying_mage_hand/Trigger(trigger_flags)
	. = ..()
	if(!.)
		return FALSE
	var/mob/dead/observer/screye/vision = owner
	if(!istype(vision))
		return FALSE
	// Target selection waits on player input.
	INVOKE_ASYNC(vision, TYPE_PROC_REF(/mob/dead/observer/screye, reach_with_mage_hand))
	return TRUE

/// Left on someone who tore free of a Mage Hand, or fought one until it ended. No Mage Hand of another
/// can take hold of them until it fades.
/datum/status_effect/mage_hand_ward
	id = "mage_hand_ward"
	duration = 5 MINUTES
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/buff/mage_hand_ward

/// A shorter ward never cuts a longer one short.
/datum/status_effect/mage_hand_ward/refresh(mob/living/new_owner, duration_override, ...)
	var/new_length = isnum(duration_override) ? duration_override : initial(duration)
	duration = max(duration, world.time + new_length)
	update_alert_countdown()

/atom/movable/screen/alert/status_effect/buff/mage_hand_ward
	name = "Hand-Warded"
	desc = "I fought off a ghostly hand. No such hand can take hold of me for a while."
