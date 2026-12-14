#define PROSTHETIC_STRAP_SELF_TIME (8 SECONDS)
#define PROSTHETIC_STRAP_OTHER_TIME (5 SECONDS)
#define PROSTHETIC_STRAP_DOAFTER "prosthetic_strap"

/// Robotic limb armour on a hit already multiplied: same as reducing first, then multiplying. Never below zero.
/obj/item/bodypart/proc/prosthetic_armour_reduce(injury_type, damage)
	if(status != BODYPART_ROBOTIC)
		return damage
	var/reduction = (injury_type == WOUND_BURN) ? burn_reduction : brute_reduction
	if(reduction <= 0)
		return damage
	return max(0, damage - reduction * damage_multiplier)

/// TRUE for a prosthetic limb that straps on and off by hand, without surgery.
/obj/item/bodypart/proc/is_strappable()
	return is_prosthetic() && status == BODYPART_ROBOTIC && !animal_origin

/// Time to strap a limb on or off: slower on yourself, engineering halves it at Master.
/proc/prosthetic_strap_time(mob/living/user, mob/living/patient)
	var/delay = (user == patient) ? PROSTHETIC_STRAP_SELF_TIME : PROSTHETIC_STRAP_OTHER_TIME
	var/skill = GET_MOB_SKILL_VALUE(user, /datum/attribute/skill/craft/engineering) || 0
	return delay * (1 - 0.5 * clamp(skill / SKILL_LEVEL_MASTER, 0, 1))

/// "my" for yourself, "Name's" for another.
/proc/prosthetic_whose(mob/living/user, mob/living/patient)
	return user == patient ? "my" : "[patient]'s"

// Left click with a held limb on a limb zone. Combat mode off with the weak intent belongs to the surgery.
/obj/item/bodypart/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!ishuman(interacting_with) || LAZYACCESS(modifiers, RIGHT_CLICK) || animal_origin)
		return NONE
	var/mob/living/carbon/human/patient = interacting_with
	var/zone = check_zone(user.zone_selected)
	if(!(zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)))
		return NONE
	// Limb-attachment bodies take any limb by the plain click handled in attack().
	if(!is_strappable() && HAS_TRAIT(patient, TRAIT_LIMBATTACHMENT))
		return NONE
	if(!user.cmode && istype(user.rmb_intent, /datum/rmb_intent/weak))
		explain_replacement_refusal(patient, user, zone)
		return ITEM_INTERACT_BLOCKING
	if(!is_strappable())
		if(!patient.get_bodypart(zone))
			to_chat(user, span_warning("Only a prosthetic straps on. [src] needs surgery: combat mode off, the weak intent, the patient lying down."))
			return ITEM_INTERACT_BLOCKING
		return NONE
	strap_on(patient, user, zone)
	return ITEM_INTERACT_SUCCESS

/// Says why the limb replacement surgery was not offered for this click.
/obj/item/bodypart/proc/explain_replacement_refusal(mob/living/carbon/human/patient, mob/living/user, zone)
	var/whose = prosthetic_whose(user, patient)
	if(patient.get_bodypart(zone))
		to_chat(user, span_warning("[capitalize(whose)] [parse_zone(zone)] is still there."))
	else if(zone != body_zone)
		to_chat(user, span_warning("[src] does not fit [whose] [parse_zone(zone)]."))
	else if(!IS_LYING_OR_CANNOT_LIE(patient) && !patient.buckled)
		to_chat(user, span_warning("[user == patient ? "I" : "[patient]"] must lie down for the surgery.[is_strappable() ? " Without the weak intent I can strap it on standing." : ""]"))
	else if(!patient.is_location_accessible(user.zone_selected, IGNORED_OPERATION_CLOTHING_SLOTS))
		to_chat(user, span_warning("Clothing covers [whose] [parse_zone(zone)].[is_strappable() ? " Without the weak intent I can strap it on through clothes." : ""]"))
	else
		to_chat(user, span_warning("I can't fit [src] there."))

/// Straps this limb onto its empty socket after a do-after; jam uses the limb-attachment wording.
/obj/item/bodypart/proc/strap_on(mob/living/carbon/human/patient, mob/living/user, zone = body_zone, jam = FALSE)
	var/whose = prosthetic_whose(user, patient)
	if(zone != body_zone)
		to_chat(user, span_warning("[src] does not fit [whose] [parse_zone(zone)]."))
		return FALSE
	if(patient.get_bodypart(zone))
		to_chat(user, span_warning("[capitalize(whose)] [parse_zone(zone)] is still there."))
		return FALSE
	if(DOING_INTERACTION(user, PROSTHETIC_STRAP_DOAFTER))
		return FALSE
	var/verb_text = jam ? "fitting" : "strapping"
	user.visible_message(
		span_notice("[user] begins [verb_text] [src] onto [user == patient ? user.p_their() : "[patient]'s"] [parse_zone(zone)]."),
		span_notice("I begin [verb_text] [src] onto [whose] [parse_zone(zone)]..."))
	if(!do_after(user, prosthetic_strap_time(user, patient), patient, extra_checks = CALLBACK(src, PROC_REF(can_keep_strapping), patient, user), interaction_key = PROSTHETIC_STRAP_DOAFTER))
		return FALSE
	if(!can_keep_strapping(patient, user) || !user.temporarilyRemoveItemFromInventory(src, TRUE))
		return FALSE
	attach_limb(patient)
	if(jam)
		user.visible_message(
			span_warning("[user] jams [src] into [user == patient ? user.p_their() : "[patient]'s"] empty socket!"),
			span_notice("I force [src] into [whose] empty socket, and it locks into place!"))
	else
		user.visible_message(
			span_notice("[user] straps [src] onto [user == patient ? user.p_their() : "[patient]'s"] [parse_zone(zone)]."),
			span_notice("I strap [src] onto [whose] [parse_zone(zone)]."))
	playsound(patient, 'sound/foley/equip/equip_armor.ogg', 50, TRUE, -1)
	return TRUE

/obj/item/bodypart/proc/can_keep_strapping(mob/living/carbon/human/patient, mob/living/user)
	return !QDELETED(src) && !QDELETED(patient) && !owner && user.is_holding(src) && !patient.get_bodypart(body_zone) && user.Adjacent(patient)

/// Unstraps this fitted prosthetic after a do-after; it drops whole, implant and all.
/obj/item/bodypart/proc/unstrap(mob/living/user)
	var/mob/living/carbon/patient = owner
	if(!patient || !is_strappable() || DOING_INTERACTION(user, PROSTHETIC_STRAP_DOAFTER))
		return FALSE
	var/whose = prosthetic_whose(user, patient)
	user.visible_message(
		span_notice("[user] begins unstrapping [user == patient ? user.p_their() : "[patient]'s"] [name]."),
		span_notice("I begin unstrapping [whose] [name]..."))
	if(!do_after(user, prosthetic_strap_time(user, patient), patient, extra_checks = CALLBACK(src, PROC_REF(can_keep_unstrapping), patient, user), interaction_key = PROSTHETIC_STRAP_DOAFTER))
		return FALSE
	if(!can_keep_unstrapping(patient, user))
		return FALSE
	// Grabs on this limb end with it, including the one used to unstrap it.
	QDEL_LAZYLIST(grabbedby)
	if(!drop_limb())
		return FALSE
	user.visible_message(
		span_notice("[user] unstraps [src] from [user == patient ? user.p_them() : "[patient]"]."),
		span_notice("I unstrap [src] from [user == patient ? "myself" : "[patient]"]."))
	playsound(patient, 'sound/foley/equip/equip_armor.ogg', 50, TRUE, -1)
	return TRUE

/obj/item/bodypart/proc/can_keep_unstrapping(mob/living/carbon/patient, mob/living/user)
	return !QDELETED(src) && !QDELETED(patient) && owner == patient && user.Adjacent(patient)

#undef PROSTHETIC_STRAP_SELF_TIME
#undef PROSTHETIC_STRAP_OTHER_TIME
#undef PROSTHETIC_STRAP_DOAFTER

/obj/item/bodypart/l_arm/prosthetic
	name = "debug left arm"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "pr_arm"
	resistance_flags = NONE
	obj_flags = CAN_BE_HIT
	status = BODYPART_ROBOTIC
	// A loose prosthetic keeps its item picture; the tinted body sprite breaks in-hand drawing.
	static_icon = TRUE
	limb_flags = NONE
	artery_type = null
	bleeds = FALSE
	brute_reduction = 0
	burn_reduction = 0
	max_damage = 0
	w_class = WEIGHT_CLASS_TINY
	sellprice = 0
	fingers = FALSE

/obj/item/bodypart/r_arm/prosthetic
	name = "debug right arm"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "pr_arm"
	resistance_flags = NONE
	obj_flags = CAN_BE_HIT
	status = BODYPART_ROBOTIC
	// A loose prosthetic keeps its item picture; the tinted body sprite breaks in-hand drawing.
	static_icon = TRUE
	limb_flags = NONE
	artery_type = null
	bleeds = FALSE
	brute_reduction = 0
	burn_reduction = 0
	max_damage = 0
	w_class = WEIGHT_CLASS_TINY
	sellprice = 0
	fingers = FALSE

/obj/item/bodypart/l_leg/prosthetic
	name = "debug left leg"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "pr_leg"
	resistance_flags = NONE
	obj_flags = CAN_BE_HIT
	status = BODYPART_ROBOTIC
	// A loose prosthetic keeps its item picture; the tinted body sprite breaks in-hand drawing.
	static_icon = TRUE
	limb_flags = NONE
	artery_type = null
	bleeds = FALSE
	brute_reduction = 0
	burn_reduction = 0
	max_damage = 0
	w_class = WEIGHT_CLASS_TINY
	sellprice = 0

/obj/item/bodypart/r_leg/prosthetic
	name = "debug right leg"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "pr_leg"
	resistance_flags = NONE
	obj_flags = CAN_BE_HIT
	status = BODYPART_ROBOTIC
	// A loose prosthetic keeps its item picture; the tinted body sprite breaks in-hand drawing.
	static_icon = TRUE
	limb_flags = NONE
	artery_type = null
	bleeds = FALSE
	brute_reduction = 0
	burn_reduction = 0
	max_damage = 0
	w_class = WEIGHT_CLASS_TINY
	sellprice = 0

// --------- WOOD PROSTHETICS -----------

/obj/item/bodypart/l_arm/prosthetic/wood
	name = "left wooden arm"
	desc = "A left arm of wood."
	icon_state = "prarm"
	resistance_flags = FLAMMABLE
	max_damage = 100
	w_class = WEIGHT_CLASS_SMALL
	max_integrity = 300
	sellprice = 20
	metalizer_result = /obj/item/bodypart/l_arm/prosthetic/iron
	anvilrepair = /datum/attribute/skill/craft/carpentry

/obj/item/bodypart/r_arm/prosthetic/wood
	name = "right wooden arm"
	desc = "A right arm of wood."
	icon_state = "prarm"
	resistance_flags = FLAMMABLE
	max_damage = 100
	w_class = WEIGHT_CLASS_SMALL
	max_integrity = 300
	sellprice = 20
	metalizer_result = /obj/item/bodypart/l_arm/prosthetic/iron
	anvilrepair = /datum/attribute/skill/craft/carpentry

/obj/item/bodypart/l_leg/prosthetic/wood
	name = "left wooden leg"
	desc = "A left leg of wood."
	icon_state = "pleg"
	resistance_flags = FLAMMABLE
	max_damage = 100
	w_class = WEIGHT_CLASS_SMALL
	max_integrity = 300
	sellprice = 20
	//organ_slowdown = 1.3
	metalizer_result = /obj/item/bodypart/l_arm/prosthetic/iron
	anvilrepair = /datum/attribute/skill/craft/carpentry

/obj/item/bodypart/r_leg/prosthetic/wood
	name = "right wooden leg"
	desc = "A right leg of wood."
	icon_state = "pleg"
	resistance_flags = FLAMMABLE
	max_damage = 100
	w_class = WEIGHT_CLASS_SMALL
	max_integrity = 300
	sellprice = 20
	//organ_slowdown = 1.3
	metalizer_result = /obj/item/bodypart/l_arm/prosthetic/iron
	anvilrepair = /datum/attribute/skill/craft/carpentry

// --------- IRON PROSTHETICS -----------


/obj/item/bodypart/l_arm/prosthetic/iron
	name = "iron left arm"
	desc = "A left arm of iron."
	icon_state = "prarm"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 150
	brute_reduction = 5
	burn_reduction = 5
	sellprice = 30
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/iron
	melting_material = /datum/material/iron
	melt_amount = 100
	punch_modifier = 1.2
	fingers = TRUE

/obj/item/bodypart/r_arm/prosthetic/iron
	name = "iron right arm"
	desc = "A right arm of iron."
	icon_state = "prarm"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 150
	brute_reduction = 5
	burn_reduction = 5
	sellprice = 30
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/iron
	melting_material = /datum/material/iron
	melt_amount = 100
	punch_modifier = 1.2
	fingers = TRUE

/obj/item/bodypart/l_leg/prosthetic/iron
	name = "iron left leg"
	desc = "A left leg of iron."
	icon_state = "pleg"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 150
	//organ_slowdown = 1.2
	brute_reduction = 5
	burn_reduction = 5
	sellprice = 30
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/iron
	melting_material = /datum/material/iron
	melt_amount = 100

/obj/item/bodypart/r_leg/prosthetic/iron
	name = "iron right leg"
	desc = "A right leg of iron."
	icon_state = "pleg"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 150
	//organ_slowdown = 1.2
	brute_reduction = 5
	burn_reduction = 5
	sellprice = 30
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/iron
	melting_material = /datum/material/iron
	melt_amount = 100


// --------- STEEL PROSTHETICS -----------

/obj/item/bodypart/l_arm/prosthetic/steel
	name = "steel left arm"
	desc = "A left arm of steel."
	icon_state = "prarm"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 200
	brute_reduction = 10
	burn_reduction = 10
	sellprice = 40
	anvilrepair = /datum/attribute/skill/craft/engineering
	melt_amount = 75
	melting_material = /datum/material/steel
	punch_modifier = 1.4
	fingers = TRUE

/obj/item/bodypart/r_arm/prosthetic/steel
	name = "steel right arm"
	desc = "A right arm of steel."
	icon_state = "prarm"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 200
	brute_reduction = 10
	burn_reduction = 10
	sellprice = 40
	anvilrepair = /datum/attribute/skill/craft/engineering
	melt_amount = 75
	melting_material = /datum/material/steel
	punch_modifier = 1.4
	fingers = TRUE

/obj/item/bodypart/l_leg/prosthetic/steel
	name = "steel left leg"
	desc = "A left leg of steel."
	icon_state = "pleg"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 200
	//organ_slowdown = 1.1
	brute_reduction = 10
	burn_reduction = 10
	sellprice = 40
	anvilrepair = /datum/attribute/skill/craft/engineering
	melt_amount = 75
	melting_material = /datum/material/steel

/obj/item/bodypart/r_leg/prosthetic/steel
	name = "steel right leg"
	desc = "A right leg of steel."
	icon_state = "pleg"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_NORMAL
	max_damage = 200
	//organ_slowdown = 1.1
	brute_reduction = 10
	burn_reduction = 10
	sellprice = 40
	anvilrepair = /datum/attribute/skill/craft/engineering
	melt_amount = 75
	melting_material = /datum/material/steel

// --------- GOLD PROSTHETICS -----------

/obj/item/bodypart/l_arm/prosthetic/gold
	name = "golden left arm"
	desc = "A left arm of cogs and gold."
	icon_state = "bprarm"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_BULKY
	max_damage = 120
	fingers = TRUE
	sellprice = 70
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/gold
	melting_material = /datum/material/gold
	melt_amount = 100

/obj/item/bodypart/r_arm/prosthetic/gold
	name = "golden right arm"
	desc = "A right arm of cogs and gold."
	icon_state = "bprarm"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_BULKY
	max_damage = 120
	fingers = TRUE
	sellprice = 70
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/gold
	melting_material = /datum/material/gold
	melt_amount = 100

/obj/item/bodypart/l_leg/prosthetic/gold
	name = "golden left leg"
	desc = "A left leg of cogs and gold."
	icon_state = "bpleg"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_BULKY
	max_damage = 120
	//organ_slowdown = 0
	sellprice = 70
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/gold
	melting_material = /datum/material/gold
	melt_amount = 100

/obj/item/bodypart/r_leg/prosthetic/gold
	name = "golden right leg"
	desc = "A right leg of cogs and gold."
	icon_state = "bpleg"
	resistance_flags = FIRE_PROOF
	w_class = WEIGHT_CLASS_BULKY
	max_damage = 120
	//organ_slowdown = 0
	sellprice = 70
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/gold
	melting_material = /datum/material/gold
	melt_amount = 100

// --------- BRONZE PROSTHETICS -----------

/obj/item/bodypart/l_arm/prosthetic/bronze
	name = "bronze left arm"
	desc = "A replacement left arm, engineered out of bronze."
	icon_state = "bprarm"
	resistance_flags = FIRE_PROOF
	max_damage = 170
	max_integrity = 350
	sellprice = 40
	fingers = TRUE
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/bronze
	melting_material = /datum/material/bronze
	melt_amount = 100

/obj/item/bodypart/r_arm/prosthetic/bronze
	melting_material = /datum/material/bronze
	melt_amount = 100
	name = "bronze right arm"
	desc = "A replacement right arm, engineered out of bronze."
	icon_state = "bprarm"
	resistance_flags = FIRE_PROOF
	max_damage = 170
	max_integrity = 350
	sellprice = 40
	fingers = TRUE
	anvilrepair = /datum/attribute/skill/craft/engineering
	smeltresult = /obj/item/ingot/bronze

/// A strapped-on replacement limb; its damage is wear on the device, not on the wearer.
/obj/item/bodypart/proc/is_prosthetic()
	return FALSE

/obj/item/bodypart/l_arm/prosthetic/is_prosthetic()
	return TRUE

/obj/item/bodypart/r_arm/prosthetic/is_prosthetic()
	return TRUE

/obj/item/bodypart/l_leg/prosthetic/is_prosthetic()
	return TRUE

/obj/item/bodypart/r_leg/prosthetic/is_prosthetic()
	return TRUE
