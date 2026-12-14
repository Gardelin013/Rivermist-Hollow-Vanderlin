/datum/component/darkling
	var/current_light_stress = 0
	var/max_light_stress = 100
	var/msg_light_warn = 0
	var/msg_dark_warn = 0

/datum/component/darkling/Initialize(...)
	. = ..()
	if(!iscarbon(parent))
		return COMPONENT_INCOMPATIBLE
	ADD_TRAIT(parent, TRAIT_DARKLING, TRAIT_GENERIC)
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(update_light_stress))
	START_PROCESSING(SSobj, src)

/datum/component/darkling/process()
	update_light_stress(parent)

/datum/component/darkling/proc/update_light_stress(mob/living/carbon/darkling)
	var/eyes_shut = darkling.eyesclosed || darkling.is_blind()
	if(eyes_shut || wears_light_shield(darkling))
		current_light_stress = max(current_light_stress - 2, 0)
		if(darkling.IsSleeping())
			current_light_stress = max(current_light_stress - 6, 0)
		// Shielded open eyes still enjoy the dark; shut eyes do not.
		if(!eyes_shut)
			update_darkness_buff(darkling)
		return
	var/incoming = get_light_stress_value(darkling)
	if(incoming < 0)
		incoming *= 3
	current_light_stress = clamp(current_light_stress + incoming, 0, max_light_stress)
	apply_stress_effects(darkling)

/// Grants the darkness buff while stress is 0 on a dark turf.
/datum/component/darkling/proc/update_darkness_buff(mob/living/carbon/darkling)
	var/turf/T = get_turf(parent)
	var/light = T ? T.get_lumcount() : 0
	if(current_light_stress == 0 && light <= 0.1)
		darkling.remove_status_effect(/datum/status_effect/debuff/darkling_glare)
		if(!msg_dark_warn)
			to_chat(darkling, span_info("Darkness is good on my eyes."))
			msg_dark_warn = 1
			msg_light_warn = 0
		darkling.apply_status_effect(/datum/status_effect/darkling_darkly)
	else
		msg_dark_warn = 0

/datum/component/darkling/proc/apply_stress_effects(mob/living/carbon/darkling)
	update_darkness_buff(darkling)

	// Light debuff
	if(current_light_stress >= 10 && current_light_stress < 30)
		darkling.remove_status_effect(/datum/status_effect/darkling_darkly)
		darkling.remove_status_effect(/datum/status_effect/debuff/darkling_glare)
		if(!msg_light_warn)
			to_chat(darkling, span_warning("The light stings my eyes."))
			msg_light_warn = 1
			msg_dark_warn = 0
	if(current_light_stress >= 30)
		darkling.remove_status_effect(/datum/status_effect/darkling_darkly)
		darkling.add_stress(/datum/stress_event/darkling_toobright)
		darkling.apply_status_effect(/datum/status_effect/debuff/darkling_glare)

/datum/component/darkling/proc/get_light_stress_value(mob/living/carbon/darkling)
	var/turf/T = get_turf(parent)
	if(!T)
		return 0
	var/light_amount = T.get_lumcount()
	var/resistance = 0.5 * ((darkling.STAEND + 5) / 10)
	resistance += get_face_covered(darkling) * 1.25
	resistance += darkling.get_eye_protection()
	var/multiplier = 1.5
	if(GLOB.tod == "day" && T.can_see_sky() && light_amount > 0.4)
		multiplier += 1
	return (light_amount * multiplier) - resistance

/datum/component/darkling/proc/get_face_covered(mob/living/carbon/darkling)
	if((darkling.wear_mask && (darkling.wear_mask.flags_inv & HIDEFACE)) || (darkling.head && (darkling.head.flags_inv & (HIDEFACE | HIDEHAIR))))
		return 1
	return 0

/// TRUE if the mask or head slot holds eyewear that blocks light stress.
/datum/component/darkling/proc/wears_light_shield(mob/living/carbon/darkling)
	var/obj/item/clothing/mask = darkling.wear_mask
	if(istype(mask) && mask.shields_eyes_from_light())
		return TRUE
	var/obj/item/clothing/hat = darkling.head
	if(istype(hat) && hat.shields_eyes_from_light())
		return TRUE
	return FALSE

/datum/component/darkling/Destroy()
	REMOVE_TRAIT(parent, TRAIT_DARKLING, TRAIT_GENERIC)
	UnregisterSignal(parent, COMSIG_LIVING_HEALTH_UPDATE)
	STOP_PROCESSING(SSobj, src)
	. = ..()

/// Set TRUE on eyewear that shields a darkling's eyes from light while worn on the mask or head.
/obj/item/clothing/var/blocks_light_stress = FALSE

/// TRUE while this worn item shields the eyes from light; override for lenses that can be moved aside.
/obj/item/clothing/proc/shields_eyes_from_light()
	return blocks_light_stress
