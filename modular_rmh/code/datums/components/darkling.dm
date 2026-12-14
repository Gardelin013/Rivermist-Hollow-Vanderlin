/// Glare a darkling's eyes can hold.
#define DARKLING_MAX_GLARE 100
/// Glare at which the sun starts to sting.
#define DARKLING_GLARE_STING 10
/// Glare at which the darkling suffers the glare debuff.
#define DARKLING_GLARE_BLINDING 30
/// Glare gained per second for each point of unshielded sun exposure.
#define DARKLING_GLARE_GAIN 2
/// Glare lost per second out of the sun.
#define DARKLING_GLARE_RECOVERY 3
/// Sun exposure at dawn and dusk; full daylight is 1.
#define DARKLING_TWILIGHT_SUN 0.5
/// Tiles within which a daylight orb in sight counts as full sun.
#define DARKLING_DAYLIGHT_ORB_RANGE 4
/// Sun exposure held back per point of endurance.
#define DARKLING_ENDURANCE_SHIELDING 0.015
/// Sun exposure held back by a hood or mask that hides the face.
#define DARKLING_FACE_COVER_SHIELDING 0.35
/// Sun exposure held back per point of eye protection.
#define DARKLING_EYE_PROTECTION_SHIELDING 0.25
/// Turf lumcount at or below which a darkling counts as in darkness.
#define DARKLING_DARK_LUMCOUNT 0.1

/// Sunlight sensitivity of underground races. Only the sun and daylight orbs hurt; torches, lamps and other magic light do not.
/datum/component/darkling
	dupe_mode = COMPONENT_DUPE_UNIQUE
	/// Built-up sun glare, 0 to DARKLING_MAX_GLARE.
	var/glare = 0
	/// Glare stage last announced: 0 calm, 1 stinging, 2 blinding.
	var/glare_stage = 0

/datum/component/darkling/Initialize()
	if(!iscarbon(parent))
		return COMPONENT_INCOMPATIBLE
	ADD_TRAIT(parent, TRAIT_DARKLING, REF(src))
	START_PROCESSING(SSobj, src)

/datum/component/darkling/Destroy()
	STOP_PROCESSING(SSobj, src)
	var/mob/living/carbon/darkling = parent
	REMOVE_TRAIT(darkling, TRAIT_DARKLING, REF(src))
	if(!QDELETED(darkling))
		darkling.remove_status_effect(/datum/status_effect/darkling_darkly)
		darkling.remove_status_effect(/datum/status_effect/debuff/darkling_glare)
	return ..()

/datum/component/darkling/process(delta_time)
	var/mob/living/carbon/darkling = parent
	if(darkling.stat == DEAD)
		return
	var/eyes_shut = darkling.eyesclosed || darkling.is_blind()
	var/sun = get_sun_exposure(darkling)
	var/exposure = 0
	if(sun && !eyes_shut && !wears_light_shield(darkling))
		exposure = sun - get_sun_shielding(darkling)
	if(exposure > 0)
		glare += exposure * DARKLING_GLARE_GAIN * delta_time
	else
		var/recovery = DARKLING_GLARE_RECOVERY
		if(eyes_shut)
			recovery *= 2
		if(darkling.IsSleeping())
			recovery *= 2
		glare -= recovery * delta_time
	glare = clamp(glare, 0, DARKLING_MAX_GLARE)
	update_glare(darkling)
	if(!eyes_shut && !sun)
		update_darkness(darkling)

/// Direct sunlight on the darkling, 0 to 1: open sky by time of day, or a daylight orb in sight.
/datum/component/darkling/proc/get_sun_exposure(mob/living/carbon/darkling)
	if(!isturf(darkling.loc))
		return 0
	var/turf/here = darkling.loc
	var/sky_sun = 0
	if(here.outdoor_effect && here.outdoor_effect.state != SKY_BLOCKED)
		switch(GLOB.tod)
			if("day")
				return 1
			if("dawn", "dusk")
				sky_sun = DARKLING_TWILIGHT_SUN
	if(locate(/obj/effect/temp_visual/daylight_orb) in view(DARKLING_DAYLIGHT_ORB_RANGE, here))
		return 1
	return sky_sun

/// Sun exposure held back by endurance, a face covering and eye protection.
/datum/component/darkling/proc/get_sun_shielding(mob/living/carbon/darkling)
	. = max(darkling.STAEND, 0) * DARKLING_ENDURANCE_SHIELDING
	if(is_face_covered(darkling))
		. += DARKLING_FACE_COVER_SHIELDING
	. += darkling.get_eye_protection() * DARKLING_EYE_PROTECTION_SHIELDING

/// Applies or clears the glare effects for the current glare, announcing each new stage.
/datum/component/darkling/proc/update_glare(mob/living/carbon/darkling)
	var/new_stage = 0
	if(glare >= DARKLING_GLARE_BLINDING)
		new_stage = 2
	else if(glare >= DARKLING_GLARE_STING)
		new_stage = 1
	if(new_stage > glare_stage)
		if(new_stage == 2)
			to_chat(darkling, span_warning("The sun is blinding! I need shade."))
		else
			to_chat(darkling, span_warning("The sunlight stings my eyes."))
	else if(!new_stage && glare_stage)
		to_chat(darkling, span_notice("My eyes recover from the sun."))
	glare_stage = new_stage

	if(new_stage)
		darkling.remove_status_effect(/datum/status_effect/darkling_darkly)
	if(new_stage == 2)
		darkling.add_stress(/datum/stress_event/darkling_toobright)
		darkling.apply_status_effect(/datum/status_effect/debuff/darkling_glare)
	else
		darkling.remove_status_effect(/datum/status_effect/debuff/darkling_glare)

/// Grants the darkness buff to rested eyes on a dark turf.
/datum/component/darkling/proc/update_darkness(mob/living/carbon/darkling)
	if(glare)
		return
	var/turf/here = get_turf(darkling)
	if(!here || here.get_lumcount() > DARKLING_DARK_LUMCOUNT)
		return
	if(!darkling.has_status_effect(/datum/status_effect/darkling_darkly))
		to_chat(darkling, span_info("Darkness is good on my eyes."))
	darkling.apply_status_effect(/datum/status_effect/darkling_darkly)

/datum/component/darkling/proc/is_face_covered(mob/living/carbon/darkling)
	if(darkling.wear_mask && (darkling.wear_mask.flags_inv & HIDEFACE))
		return TRUE
	if(darkling.head && (darkling.head.flags_inv & (HIDEFACE | HIDEHAIR)))
		return TRUE
	return FALSE

/// TRUE if the mask or head slot holds eyewear that blocks the sun.
/datum/component/darkling/proc/wears_light_shield(mob/living/carbon/darkling)
	var/obj/item/clothing/mask = darkling.wear_mask
	if(istype(mask) && mask.shields_eyes_from_light())
		return TRUE
	var/obj/item/clothing/hat = darkling.head
	if(istype(hat) && hat.shields_eyes_from_light())
		return TRUE
	return FALSE

/// Gives the sunlight sensitivity of underground races.
/datum/species/proc/give_darkling(mob/living/carbon/human/owner)
	if(istype(owner, /mob/living/carbon/human/dummy))
		return
	owner.AddComponent(/datum/component/darkling)

/datum/species/proc/remove_darkling(mob/living/carbon/human/owner)
	qdel(owner.GetComponent(/datum/component/darkling))

/// Set TRUE on eyewear that shields a darkling's eyes from the sun while worn on the mask or head.
/obj/item/clothing/var/blocks_light_stress = FALSE

/// TRUE while this worn item shields the eyes from the sun; override for lenses that can be moved aside.
/obj/item/clothing/proc/shields_eyes_from_light()
	return blocks_light_stress

#undef DARKLING_MAX_GLARE
#undef DARKLING_GLARE_STING
#undef DARKLING_GLARE_BLINDING
#undef DARKLING_GLARE_GAIN
#undef DARKLING_GLARE_RECOVERY
#undef DARKLING_TWILIGHT_SUN
#undef DARKLING_DAYLIGHT_ORB_RANGE
#undef DARKLING_ENDURANCE_SHIELDING
#undef DARKLING_FACE_COVER_SHIELDING
#undef DARKLING_EYE_PROTECTION_SHIELDING
#undef DARKLING_DARK_LUMCOUNT
