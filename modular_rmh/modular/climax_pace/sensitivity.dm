// How strongly each organ feels pleasure: a preference per organ, shifted by what is in the blood.

/datum/reagent
	/// Scales sexual sensitivity while it is in the blood.
	var/sexual_sensitivity = 1

/datum/reagent/consumable/aphrodisiac
	sexual_sensitivity = 1.5

/datum/reagent/consumable/ethanol/beer/emberwine
	sexual_sensitivity = 1.2

/datum/reagent/consumable/soothing_valerian_tea
	sexual_sensitivity = 0.75

// ---- Preferences ----

/datum/erp_preference/list_choice/sensitivity
	abstract_type = /datum/erp_preference/list_choice/sensitivity
	category = "Body"
	choices = SENSITIVITY_NAMES
	default_choice = "Average"
	/// The organ it is about.
	var/organ_slot

/datum/erp_preference/list_choice/sensitivity/penis
	name = "Penis sensitivity"
	description = "How quickly touch on your penis arouses you and brings you to climax. Harsh sex ignores anything below average"
	organ_slot = ORGAN_SLOT_PENIS

/datum/erp_preference/list_choice/sensitivity/vagina
	name = "Vaginal sensitivity"
	description = "How quickly touch on your vagina arouses you and brings you to climax. Harsh sex ignores anything below average"
	organ_slot = ORGAN_SLOT_VAGINA

/datum/erp_preference/list_choice/sensitivity/anus
	name = "Anal sensitivity"
	description = "How quickly touch on your anus arouses you and brings you to climax. Harsh sex ignores anything below average"
	organ_slot = ORGAN_SLOT_ANUS

/datum/erp_preference/list_choice/sensitivity/breasts
	name = "Breast sensitivity"
	description = "How quickly touch on your breasts arouses you and brings you to climax. Harsh sex ignores anything below average"
	organ_slot = ORGAN_SLOT_BREASTS

/// Organ slot to multiplier for every sensitivity preference; null when all of them are average.
/proc/get_sensitivities_from_prefs(list/erp_preferences)
	var/static/list/multipliers = SENSITIVITY_MULTIPLIERS
	var/list/sensitivities = list()
	var/all_average = TRUE
	for(var/pref_type in subtypesof(/datum/erp_preference/list_choice/sensitivity))
		var/datum/erp_preference/list_choice/sensitivity/pref = new pref_type()
		var/multiplier = multipliers[pref.get_value_from_list(erp_preferences)]
		sensitivities[pref.organ_slot] = multiplier
		if(multiplier != 1)
			all_average = FALSE
	return all_average ? null : sensitivities

// ---- The effect ----

/// Scales pleasure from an act by how sensitive the organs it works on are; without an act, by the whole body.
/datum/component/arousal/proc/get_sensitivity(datum/sex_action/action)
	var/mob/living/user = parent
	. = user.get_organ_sensitivity(action) * get_reagent_sensitivity()
	// Dull senses are no way out of being undone.
	if(act_is_harsh)
		return max(., 1)

/// Average multiplier of the organs the act works on, or of every sensitive organ this body has without an act.
/mob/living/proc/get_organ_sensitivity(datum/sex_action/action)
	refresh_erp_preference_cache()
	if(!cached_sensitivities)
		return 1
	var/list/worked_slots = action?.get_stimulated_slots(src)
	var/total = 0
	var/count = 0
	for(var/slot in cached_sensitivities)
		if(action ? (slot in worked_slots) : getorganslot(slot))
			total += cached_sensitivities[slot]
			count++
	return count ? total / count : 1

/// Scales sensitivity by the drinks and drugs in the blood. Lust-fed beings shrug off what would stir them.
/datum/component/arousal/proc/get_reagent_sensitivity()
	. = 1
	var/mob/living/user = parent
	var/lust_fed = HAS_TRAIT(user, TRAIT_LUSTFUL_STAMINA)
	for(var/datum/reagent/reagent as anything in user.reagents?.reagent_list)
		if(!lust_fed || reagent.sexual_sensitivity < 1)
			. *= reagent.sexual_sensitivity

// ---- Which organs an act works on ----

/datum/sex_action
	/// Sensitive organs of each side the act touches that its hole, scene slots and organ lists do not name.
	var/list/also_touches_user
	var/list/also_touches_target

/// The sensitive organ slots of this body the act works on; empty for acts that touch none, such as kissing.
/datum/sex_action/proc/get_stimulated_slots(mob/living/body)
	var/list/worked = list()
	var/zones = NONE
	if(hole_id && get_orifice_receiver(action_user, action_target) == body)
		worked += hole_id
	if(body == action_user)
		worked += get_scene_user_slot()
		worked += uses_user_organs
		worked += also_touches_user
		zones |= user_menu_zone_mask
	if(body == action_target)
		worked += get_scene_target_slot()
		worked += uses_target_organs
		worked += also_touches_target
		zones |= target_menu_zone_mask
	. = worked & list(ORGAN_SLOT_VAGINA, ORGAN_SLOT_ANUS, ORGAN_SLOT_BREASTS)
	// Some acts name only the area, such as grinding.
	var/works_crotch = !length(.) && (zones & SEX_UI_ZONE_GENITALS)
	if(works_crotch || uses_penis_of(body))
		// A strapon moves against its wearer's vagina.
		. |= body.has_real_penis() ? ORGAN_SLOT_PENIS : ORGAN_SLOT_VAGINA

/datum/sex_action/bounce_breasts
	also_touches_user = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/breast_press
	also_touches_user = list(ORGAN_SLOT_BREASTS)
	also_touches_target = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/breastfeed
	also_touches_user = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/bury_face
	also_touches_target = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/cleavage_smother
	also_touches_user = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/masturbate/heft_breasts
	also_touches_user = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/masturbate/other/squeeze_breasts
	also_touches_target = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/masturbate/squeeze_together
	also_touches_user = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/milk_breasts
	also_touches_target = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/musk_lick/butt
	also_touches_target = list(ORGAN_SLOT_ANUS)

/datum/sex_action/musk_press/butt
	also_touches_user = list(ORGAN_SLOT_ANUS)

/datum/sex_action/nipple_clamps
	also_touches_target = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/object_fuck/ride/both
	also_touches_target = list(ORGAN_SLOT_ANUS)

/datum/sex_action/spray_milk
	also_touches_user = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/suck_own_nipple
	also_touches_user = list(ORGAN_SLOT_BREASTS)

/datum/sex_action/toy_seat_plug/get_stimulated_slots(mob/living/body)
	return list(organ_slot)

/// The wearer feels it through the part the device locks away.
/datum/sex_action/chastity/get_stimulated_slots(mob/living/body)
	var/locked_slot = get_part_lock_slot()
	if(locked_slot != BODY_ZONE_PRECISE_GROIN && body == get_device_wearer(action_user, action_target))
		return list(locked_slot)
	return ..()
