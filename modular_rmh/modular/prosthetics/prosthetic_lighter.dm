// Finger lighter: an arm implant whose button puts a small flame in that prosthetic hand.

/datum/augment/special/finger_lighter
	name = "finger lighter"
	desc = "A button lights a small flame in that hand. It lights torches, candles, pipes, lamps and hearths half the time, like flint."
	socket_kinds = list(PROSTHETIC_KIND_ARM)
	point_value = -1
	engineering_difficulty = SKILL_RANK_NOVICE
	installation_time = 10 SECONDS
	/// This implant's own button, so a second lighter arm keeps its own.
	var/datum/action/augment/finger_lighter/button
	/// The flame while it is lit.
	var/obj/item/finger_flame/flame
	COOLDOWN_DECLARE(spark_cooldown)

/datum/augment/special/finger_lighter/on_install(mob/living/carbon/human/H)
	button = new
	button.augment = src
	var/obj/item/bodypart/arm = get_socket_arm(H)
	if(arm)
		button.name = "[arm.held_index % 2 ? "Left" : "Right"] hand flame"
	button.Grant(H)

/datum/augment/special/finger_lighter/on_remove(mob/living/carbon/human/H)
	put_out_flame()
	if(button)
		button.augment = null
		QDEL_NULL(button)

/datum/augment/special/finger_lighter/Destroy()
	. = ..()
	put_out_flame()
	if(button)
		button.augment = null
		QDEL_NULL(button)

/// The fitted arm whose socket holds this implant, or null.
/datum/augment/special/finger_lighter/proc/get_socket_arm(mob/living/carbon/human/H)
	for(var/obj/item/bodypart/part as anything in H?.bodyparts)
		if(part.socket_implant == src && part.held_index)
			return part
	return null

/datum/augment/special/finger_lighter/proc/toggle_flame()
	var/mob/living/carbon/human/user = parent
	if(!istype(user))
		return
	if(flame)
		put_out_flame()
		to_chat(user, span_notice("I snuff the flame."))
		return
	// A body-wide install has no socket arm, so it uses the active hand.
	var/obj/item/bodypart/arm = get_socket_arm(user)
	var/hand_index = arm ? arm.held_index : user.active_hand_index
	var/hand_name = arm ? arm.name : "hand"
	if(user.get_item_for_held_index(hand_index))
		to_chat(user, span_warning("My [hand_name] is holding something."))
		return
	flame = new(get_turf(user))
	flame.source = src
	if(!user.put_in_hand(flame, hand_index))
		put_out_flame()
		to_chat(user, span_warning("My [hand_name] can't hold a flame now."))
		return
	playsound(user, 'sound/items/flint.ogg', 50, FALSE)
	to_chat(user, span_notice("A small flame springs up from my [hand_name]."))

/datum/augment/special/finger_lighter/proc/put_out_flame()
	if(!flame)
		return
	var/obj/item/finger_flame/old_flame = flame
	flame = null
	old_flame.source = null
	qdel(old_flame)

/datum/action/augment/finger_lighter
	name = "Hand flame"
	desc = "Light or snuff a small flame in the prosthetic hand."
	button_icon_state = "sacredflame"
	check_flags = AB_CHECK_CONSCIOUS|AB_CHECK_HANDS_BLOCKED

/datum/action/augment/finger_lighter/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/datum/augment/special/finger_lighter/lighter = augment
	if(istype(lighter))
		lighter.toggle_flame()
	return TRUE

/obj/item/finger_flame
	name = "finger flame"
	desc = "A small flame on a prosthetic finger. It lights what flint lights, half the time."
	icon = 'icons/roguetown/items/prosthetics_rmh.dmi'
	icon_state = "finger_flame"
	item_flags = ABSTRACT | DROPDEL
	w_class = WEIGHT_CLASS_TINY
	force = 0
	throwforce = 0
	experimental_inhand = FALSE
	/// The implant that lit this flame.
	var/datum/augment/special/finger_lighter/source

/obj/item/finger_flame/Destroy()
	if(source?.flame == src)
		source.flame = null
	source = null
	return ..()

// Clicked on a bag it does nothing, like flint.
/obj/item/finger_flame/is_storage_fire_source()
	return TRUE

/obj/item/finger_flame/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(isitem(interacting_with) && SEND_SIGNAL(interacting_with, COMSIG_CONTAINS_STORAGE))
		return NONE
	if(!source || !COOLDOWN_FINISHED(source, spark_cooldown))
		return ITEM_INTERACT_BLOCKING
	COOLDOWN_START(source, spark_cooldown, 1 SECONDS)
	playsound(user, 'sound/items/flint.ogg', 100, FALSE)
	if(prob(50))
		interacting_with.spark_act()
		user.flash_fullscreen("whiteflash")
	return ITEM_INTERACT_SUCCESS
