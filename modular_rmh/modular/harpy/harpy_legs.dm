/datum/customizer/bodypart_feature/harpy_legs
	name = "Harpy Legs"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/harpy_legs)

/datum/customizer_choice/bodypart_feature/harpy_legs
	name = "Harpy Legs"
	feature_type = /datum/bodypart_feature/harpy_leg
	generic_random_pick = TRUE
	sprite_accessories = list(
		/datum/sprite_accessory/harpy_legs/slender,
		/datum/sprite_accessory/harpy_legs/raptor,
		/datum/sprite_accessory/harpy_legs/classic,
	)

/datum/customizer_choice/bodypart_feature/harpy_legs/apply_customizer_to_character(mob/living/carbon/human/human, datum/preferences/prefs, datum/customizer_entry/entry)
	var/datum/species/harpy/species = human.dna?.species
	if(!istype(species))
		return
	species.leg_style = entry.accessory_type
	species.leg_colors = entry.accessory_colors
	for(var/leg_zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		human.add_bodypart_feature(species.make_leg_feature(leg_zone))

/datum/customizer_choice/bodypart_feature/harpy_legs/get_random_color(datum/customizer_entry/entry, mob/living/carbon/human/human, accessory_type)
	return pick("#D8A038#383438", "#9C5430#7A2A24", "#9AA4B4#F0F0E8", "#5A5660#2A282C", "#C8886A#4A3A34")

/// Scaled shins and talons. The harpy body sheets hold only the thighs, so every harpy leg needs one of these.
/datum/bodypart_feature/harpy_leg
	name = "Harpy Leg"
	feature_slot = BODYPART_FEATURE_HARPY_LEG
	accessory_type = /datum/sprite_accessory/harpy_legs/slender
	accessory_colors = "#D8A038#383438"

/datum/bodypart_feature/harpy_leg/left
	body_zone = BODY_ZONE_L_LEG

/datum/bodypart_feature/harpy_leg/right
	body_zone = BODY_ZONE_R_LEG

/datum/sprite_accessory/harpy_legs
	abstract_type = /datum/sprite_accessory/harpy_legs
	icon = 'modular_rmh/icons/mob/sprite_accessory/legs/harpy_legs.dmi'
	layer = LEG_PART_LAYER
	color_keys = 2
	color_key_names = list("Scales", "Talons")
	default_colors = list("#D8A038", "#383438")

/datum/sprite_accessory/harpy_legs/slender
	name = "Slender"
	icon_state = "slender"

/datum/sprite_accessory/harpy_legs/raptor
	name = "Raptor"
	icon_state = "raptor"

/datum/sprite_accessory/harpy_legs/classic
	name = "Classic"
	icon_state = "classic"
	default_colors = list("#9C5430", "#7A2A24")

/datum/sprite_accessory/harpy_legs/get_icon_state(obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	return "[icon_state]_[bodypart.body_zone]"

/// Cuts art drawn for human legs down to the outline of this leg.
/datum/sprite_accessory/harpy_legs/proc/trim(mutable_appearance/drawn, leg_zone)
	var/static/list/trimmed_art = list()
	var/key = "[drawn.icon]-[drawn.icon_state]-[icon_state]-[leg_zone]"
	var/trimmed = trimmed_art[key]
	if(!trimmed)
		if(!icon_exists(drawn.icon, drawn.icon_state))
			return
		var/icon/art = icon(drawn.icon, drawn.icon_state)
		art.Blend(icon(icon, "[icon_state]_outline_[leg_zone]"), ICON_MULTIPLY)
		trimmed = fcopy_rsc(art)
		trimmed_art[key] = trimmed
	drawn.icon = trimmed
	drawn.icon_state = ""

#ifdef UNIT_TESTS

/datum/sprite_accessory/harpy_legs/unit_testing_icon_states(list/states)
	for(var/leg_zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		states += "[icon_state]_[leg_zone]"

#endif

/// The look of this harpy leg, or null for any other limb.
/obj/item/bodypart/proc/get_harpy_legs()
	for(var/datum/bodypart_feature/harpy_leg/leg in bodypart_features)
		return SPRITE_ACCESSORY(leg.accessory_type)

/// Keeps wounds and markings from floating beside a harpy's thin shins.
/obj/item/bodypart/proc/trim_to_harpy_leg(list/overlays)
	var/datum/sprite_accessory/harpy_legs/legs = get_harpy_legs()
	if(!legs)
		return
	for(var/mutable_appearance/drawn as anything in overlays)
		legs.trim(drawn, body_zone)

/obj/item/bodypart/l_leg/adjust_marking_overlays(list/appearance_list)
	trim_to_harpy_leg(appearance_list)

/obj/item/bodypart/r_leg/adjust_marking_overlays(list/appearance_list)
	trim_to_harpy_leg(appearance_list)

/// Mask that ends trousers and stockings above legs they can't cover.
/datum/species/proc/get_trouser_mask()
	return

/datum/species/harpy
	/// Leg style and colours from character setup, kept for legs that grow back.
	var/leg_style
	var/leg_colors

/datum/species/harpy/get_trouser_mask()
	var/static/icon/trouser_mask = icon('modular_rmh/icons/mob/sprite_accessory/legs/harpy_legs.dmi', "trouser_mask")
	return trouser_mask

/datum/species/harpy/proc/make_leg_feature(leg_zone)
	var/datum/bodypart_feature/harpy_leg/leg
	if(leg_zone == BODY_ZONE_L_LEG)
		leg = new /datum/bodypart_feature/harpy_leg/left
	else
		leg = new /datum/bodypart_feature/harpy_leg/right
	if(leg_style)
		leg.accessory_type = leg_style
		leg.accessory_colors = leg_colors
	return leg

/datum/species/harpy/proc/on_limb_regenerated(mob/living/carbon/source, obj/item/bodypart/limb)
	SIGNAL_HANDLER
	if(limb.body_zone == BODY_ZONE_L_LEG || limb.body_zone == BODY_ZONE_R_LEG)
		limb.add_bodypart_feature(make_leg_feature(limb.body_zone))
