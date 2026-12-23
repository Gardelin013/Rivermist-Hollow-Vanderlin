/// Default colours for feathers: the hair colour, with a paler shade for tips and speckles.
/proc/get_plumage_color_sources(list/sources)
	var/hair_color = sources[KEY_HAIR_COLOR] || "#FFFFFF"
	sources[KEY_MUT_COLOR_ONE] = hair_color
	sources[KEY_MUT_COLOR_TWO] = BlendRGB(hair_color, "#FFFFFF", 0.4)
	return sources

/datum/customizer_choice/organ/tail/harpy/get_color_key_sources(datum/preferences/prefs)
	return get_plumage_color_sources(..())

/datum/customizer_choice/organ/wings/harpy/get_color_key_sources(datum/preferences/prefs)
	return get_plumage_color_sources(..())

/datum/customizer_choice/organ/snout/harpy/get_color_key_sources(datum/preferences/prefs)
	. = ..()
	.[KEY_SKIN_COLOR] = "#D8A038"
	.[KEY_MUT_COLOR_TWO] = "#383438"
	.[KEY_MUT_COLOR_THREE] = "#B8842C"

/datum/sprite_accessory/wings/harpy_arms
	abstract_type = /datum/sprite_accessory/wings/harpy_arms
	icon = 'modular_rmh/icons/mob/sprite_accessory/wings/wing_arms.dmi'
	color_keys = 2
	relevant_layers = list(BODY_FRONT_LAYER)

/datum/sprite_accessory/wings/harpy_arms/speckled
	name = "Harpy (Speckled)"
	icon_state = "wingarms_speckles"
	color_key_names = list("Wings", "Speckles")

/datum/sprite_accessory/wings/harpy_arms/two_tone
	name = "Harpy (Two-Tone)"
	icon_state = "wingarms_2tone"
	color_key_names = list("Upper", "Lower")

/obj/item/organ/horns/head_wings
	name = "head wings"
	desc = "A pair of small wings that once grew from someone's head."

/datum/customizer/organ/horns/head_wings
	name = "Head Wings"
	customizer_choices = list(/datum/customizer_choice/organ/horns/head_wings)
	allows_disabling = TRUE
	default_disabled = TRUE

/datum/customizer_choice/organ/horns/head_wings
	name = "Head Wings"
	organ_type = /obj/item/organ/horns/head_wings
	generic_random_pick = TRUE
	sprite_accessories = list(
		/datum/sprite_accessory/horns/head_wings/messenger,
		/datum/sprite_accessory/horns/head_wings/messenger/right,
		/datum/sprite_accessory/horns/head_wings/messenger/left,
		/datum/sprite_accessory/horns/head_wings/chiroptera,
		/datum/sprite_accessory/horns/head_wings/nightstalker,
	)

/datum/customizer_choice/organ/horns/head_wings/get_color_key_sources(datum/preferences/prefs)
	return get_plumage_color_sources(..())

/datum/sprite_accessory/horns/head_wings
	abstract_type = /datum/sprite_accessory/horns/head_wings
	icon = 'modular_rmh/icons/mob/sprite_accessory/horns/head_wings.dmi'
	relevant_layers = list(BODY_ADJ_LAYER, BODY_FRONT_LAYER, BODY_BEHIND_LAYER)
	color_key_name = "Wings"
	color_key_names = list("Wings", "Tips")
	color_keys = 2
	default_colors = null

/datum/sprite_accessory/horns/head_wings/messenger
	name = "Winged Messenger"
	icon_state = "messenger"

/datum/sprite_accessory/horns/head_wings/messenger/right
	name = "One-Winged Messenger (Right)"
	icon_state = "rmessenger"

/datum/sprite_accessory/horns/head_wings/messenger/left
	name = "One-Winged Messenger (Left)"
	icon_state = "lmessenger"

/datum/sprite_accessory/horns/head_wings/chiroptera
	name = "Bat Wings"
	icon_state = "chiroptera"
	color_keys = 1

/datum/sprite_accessory/horns/head_wings/nightstalker
	name = "Nightstalker Wings"
	icon_state = "nightstalker"
	default_colors = list("#555555", "#B41919")
