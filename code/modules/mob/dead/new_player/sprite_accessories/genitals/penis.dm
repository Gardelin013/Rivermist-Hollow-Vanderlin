#define TAUR_PENIS_ICON 'modular_rmh/icons/mob/sprite_accessory/genitals/taur_penis_onmob.dmi'
#define PINTLE_ICON 'modular_rmh/icons/mob/sprite_accessory/genitals/pintle.dmi'

/datum/sprite_accessory/genitals/penis
	icon = PINTLE_ICON
	color_keys = 2
	color_key_names = list("Member", "Skin")
	relevant_layers = list(BODY_BEHIND_LAYER, BODY_ADJ_MID_LAYER)
	abstract_type = /datum/sprite_accessory/genitals/penis

/datum/sprite_accessory/genitals/penis/get_appearance(obj/item/organ/organ, obj/item/bodypart/bodypart, color_string)
	var/mob/living/carbon/owner
	if(organ)
		owner = organ.owner
	else if(bodypart)
		owner = bodypart.owner
		if(!owner)
			owner = bodypart.original_owner

	var/taur_icon_state = get_taur_icon_state(organ, owner)
	if(!taur_icon_state)
		return ..()
	if(!is_visible(organ, bodypart, owner))
		return

	var/list/appearance_list = list(build_taur_penis_appearance(taur_icon_state, color_string, owner))
	adjust_appearance_list(appearance_list, organ, bodypart, owner)
	shift_for_taur(appearance_list)
	return appearance_list

/// The special sizes for species with their own sheet are also in pintle.dmi.
/datum/sprite_accessory/genitals/penis/get_icon(obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	var/obj/item/organ/genitals/penis/penis = organ
	if(icon != PINTLE_ICON && istype(penis))
		var/size = penis.get_shown_organ_size()
		if(size == TINY_PENIS_SIZE || size >= MASSIVE_PENIS_SIZE)
			return PINTLE_ICON
	return ..()

/datum/sprite_accessory/genitals/penis/adjust_appearance_list(list/appearance_list, obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	gender_genitals_adjust(appearance_list, organ, bodypart, owner, OFFSET_PENIS)

/// Some choices share art at sizes 1–3 but have distinct tiny and large drawings.
/datum/sprite_accessory/genitals/penis/proc/get_special_shape(obj/item/organ/genitals/penis/penis)
	if(icon_state == "barbknot" && penis.penis_type == PENIS_TYPE_BARBED)
		return "barbed"
	if(istype(src, /datum/sprite_accessory/genitals/penis/tapered_mammal))
		return "tapered_mammal"
	if(istype(src, /datum/sprite_accessory/genitals/penis/ovipositor))
		return "ovipositor"
	return icon_state

/datum/sprite_accessory/genitals/penis/get_icon_state(obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	var/obj/item/organ/genitals/penis/penis = organ
	if(penis.sheath_type != SHEATH_TYPE_NONE && penis.erect_state != ERECT_STATE_HARD)
		switch(penis.sheath_type)
			if(SHEATH_TYPE_NORMAL)
				if(penis.erect_state == ERECT_STATE_NONE)
					return "sheath_1"
				else
					return "sheath_2"
			if(SHEATH_TYPE_SLIT)
				if(penis.erect_state == ERECT_STATE_NONE)
					return "slit_1"
				else
					return "slit_2"
	var/size = penis.get_shown_organ_size()
	var/erect = penis.erect_state == ERECT_STATE_HARD
	var/shape = (size == TINY_PENIS_SIZE || size >= MASSIVE_PENIS_SIZE) ? get_special_shape(penis) : icon_state
	var/state = "[shape]_[size][erect ? "_erect" : ""]"
	// A lower pelvis leaves only seven rows below the attachment point.
	if(size >= MAX_PENIS_SIZE && ishuman(owner))
		var/list/offsets = owner.get_genital_offsets()
		var/list/offset = LAZYACCESS(offsets, OFFSET_PENIS)
		if(offset && offset[2] <= -4 && icon_exists(PINTLE_ICON, "[state]_short_ADJ_1"))
			return "[state]_short"
	return state

/datum/sprite_accessory/genitals/penis/proc/get_taur_icon_state(obj/item/organ/organ, mob/living/carbon/owner)
	if(!is_taur_owner(owner) || !istype(organ, /obj/item/organ/genitals/penis))
		return null

	var/obj/item/organ/genitals/penis/penis = organ
	if(penis.sheath_type != SHEATH_TYPE_NONE && penis.erect_state != ERECT_STATE_HARD)
		switch(penis.sheath_type)
			if(SHEATH_TYPE_NORMAL)
				return "m_penis_sheath_[penis.erect_state == ERECT_STATE_NONE ? 0 : 1]_BEHIND"
			if(SHEATH_TYPE_SLIT)
				return "m_penis_slit_1_BEHIND"

	var/size = penis.get_shown_organ_size()
	// Keep the same body layer as Small for shapes without a dedicated taur pose.
	var/taur_shape = get_taur_shape_name()
	if(size >= MASSIVE_PENIS_SIZE || (size == TINY_PENIS_SIZE && taur_shape))
		taur_shape = get_special_shape(penis)
	if(taur_shape == "human")
		taur_shape = "plain"
	if(!taur_shape)
		return null

	var/arousal_state = (penis.erect_state == ERECT_STATE_HARD) ? 1 : 0
	return "m_penis_[taur_shape]_[size]_[arousal_state]_BEHIND"

/datum/sprite_accessory/genitals/penis/proc/get_taur_shape_name()
	switch(icon_state)
		if("knotted", "knotted2")
			return "knotted"
		if("flared")
			return "flared"
		if("barbknot")
			return "barbknot"
		if("tapered", "tapered_mammal")
			return "tapered"
		if("tentacle")
			return "tentacle"
	return null

/datum/sprite_accessory/genitals/penis/proc/build_taur_penis_appearance(taur_icon_state, color_string, mob/living/carbon/owner)
	color_string = sanitize_color_string(color_string)
	var/cache_key = "[type]-taur-[taur_icon_state]-[color_string]"
	var/cached_icon = accessory_icon_cache[cache_key]
	if(!cached_icon)
		var/list/color_list = color_string_to_list(color_string)
		var/icon/result_icon = icon(TAUR_PENIS_ICON, "[taur_icon_state]_primary")
		result_icon.Blend(color_list[1], ICON_MULTIPLY)

		var/secondary_state = "[taur_icon_state]_secondary"
		if(length(color_list) > 1 && icon_exists(TAUR_PENIS_ICON, secondary_state))
			var/icon/secondary_icon = icon(TAUR_PENIS_ICON, secondary_state)
			secondary_icon.Blend(color_list[2], ICON_MULTIPLY)
			result_icon.Blend(secondary_icon, ICON_OVERLAY)

		result_icon.GetPixel(1, 1)
		cached_icon = store_accessory_icon(cache_key, result_icon)

	var/mutable_appearance/appearance = mutable_appearance(cached_icon, layer = -BODY_BEHIND_LAYER)
	appearance.pixel_x = pixel_x
	appearance.pixel_y = pixel_y
	if(!istype(owner, /mob/living/carbon/human/dummy))
		appearance.overlays += emissive_blocker(cached_icon)
	return appearance

/datum/sprite_accessory/genitals/penis/is_visible(obj/item/organ/genitals/organ, obj/item/bodypart/bodypart, mob/living/carbon/human/owner)
	draw_above_clothes = FALSE
	if(owner?.underwear?.hides_organ_slot(organ.slot))
		return FALSE
	if(organ.visible_through_clothes)
		if(organ.visible_through_clothes == DRAW_ABOVE)
			draw_above_clothes = TRUE
		return TRUE
	return is_human_part_visible(owner, HIDEJUMPSUIT|HIDEUNDIESBOT|HIDECROTCH)

/datum/sprite_accessory/genitals/penis/human
	icon_state = "human"
	name = "Plain"
	color_key_defaults = list(KEY_CHEST_COLOR, KEY_CHEST_COLOR)

/datum/sprite_accessory/genitals/penis/knotted
	icon_state = "knotted"
	name = "Knotted"
	color_key_defaults = list(null, KEY_CHEST_COLOR)
	default_colors = list("C52828", null)

/datum/sprite_accessory/genitals/penis/knotted2
	name = "Knotted 2"
	icon_state = "knotted2"
	color_key_defaults = list(null, KEY_CHEST_COLOR)
	default_colors = list("C52828", null)

/datum/sprite_accessory/genitals/penis/flared
	icon_state = "flared"
	name = "Flared"
	color_key_defaults = list(KEY_CHEST_COLOR, KEY_CHEST_COLOR)

/datum/sprite_accessory/genitals/penis/barbknot
	icon_state = "barbknot"
	name = "Barbed, Knotted"
	color_key_defaults = list(null, KEY_CHEST_COLOR)
	default_colors = list("C52828", null)

/datum/sprite_accessory/genitals/penis/tapered
	icon_state = "tapered"
	name = "Tapered"
	default_colors = list("C52828", "C52828")

/datum/sprite_accessory/genitals/penis/tapered_mammal
	icon_state = "tapered"
	name = "Tapered"
	color_key_defaults = list(null, KEY_CHEST_COLOR)
	default_colors = list("C52828", null)

/datum/sprite_accessory/genitals/penis/tentacle
	icon_state = "tentacle"
	name = "Tentacled"
	default_colors = list("C52828", "C52828")

/datum/sprite_accessory/genitals/penis/hemi
	icon_state = "hemi"
	name = "Hemi"
	default_colors = list("C52828", "C52828")

/datum/sprite_accessory/genitals/penis/hemiknot
	icon_state = "hemiknot"
	name = "Knotted Hemi"
	default_colors = list("C52828", "C52828")

#undef TAUR_PENIS_ICON
#undef PINTLE_ICON
