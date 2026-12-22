/obj/item/organ/wings
	name = "wings"
	desc = "A pair of wings. Those may or may not allow you to fly... or at the very least flap."
	visible_organ = TRUE
	zone = BODY_ZONE_CHEST
	slot = ORGAN_SLOT_WINGS
	organ_efficiency = list(ORGAN_SLOT_WINGS = 100)

	///Whether a wing can be opened by the *wing emote. The sprite use a "_open" suffix, before their layer
	var/can_open
	///Whether an openable wing is currently opened
	var/is_open

/obj/item/organ/wings/get_render_key_state()
	return is_open ? "open" : null

/// Spreads or folds wings that have an open sprite.
/obj/item/organ/wings/proc/set_open(new_open)
	if(!can_open || !!is_open == new_open)
		return
	is_open = new_open
	var/mob/living/carbon/flier = owner
	if(istype(flier))
		flier.update_body_parts()
