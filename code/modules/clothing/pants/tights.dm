/obj/item/clothing/pants/tights
	item_weight = 65 GRAMS
	name = "tights"
	desc = "Comfortable loose pants."
	gender = PLURAL
	icon_state = "tights"
	item_state = "tights"
	color = CLOTHING_LINEN
	/// Item and worn sheets for the torn-open look; a subtype whose state is missing there never tears.
	var/ripped_icon = 'modular_rmh/icons/clothing/onmob/helpers/ripped_tights_icon.dmi'
	var/ripped_overlay_icon = 'modular_rmh/icons/clothing/onmob/helpers/ripped_tights_onmob.dmi'
	/// Item sheet before the tear swapped in the ripped one.
	var/torn_icon_restore

/// Tights tear open at the crotch from the pants slot, like stockings, when ripped art exists.
/obj/item/clothing/pants/tights/can_tear_hem()
	if(torn_hem || armor_class != ARMOR_CLASS_NONE || !sewrepair || !(flags_inv & HIDECROTCH))
		return FALSE
	return ripped_overlay_icon && icon_exists(ripped_overlay_icon, icon_state)

/obj/item/clothing/pants/tights/tears_instead_of_coming_off()
	return can_tear_hem()

/obj/item/clothing/pants/tights/torn_hem_words()
	return "open at the crotch"

/obj/item/clothing/pants/tights/apply_torn_hem_sheet()
	torn_icon_restore = icon
	torn_hem_overlay_restore = mob_overlay_icon
	icon = ripped_icon
	mob_overlay_icon = ripped_overlay_icon

/obj/item/clothing/pants/tights/mend_tears()
	var/old_icon = torn_icon_restore
	. = ..()
	if(. && old_icon && !torn_hem)
		icon = old_icon
		torn_icon_restore = null

/obj/item/clothing/pants/tights/get_tear_examine_lines()
	. = list()
	if(torn_hem)
		. += span_warning("They are torn open at the crotch.")

/obj/item/clothing/pants/tights/colored
	misc_flags = CRAFTING_TEST_EXCLUDE

/obj/item/clothing/pants/tights/colored/random/Initialize()
	color = pick_assoc(GLOB.peasant_dyes)
	return ..()

/obj/item/clothing/pants/tights/colored/uncolored
	color = CLOTHING_LINEN

/obj/item/clothing/pants/tights/colored/black
	color = CLOTHING_SOOT_BLACK

/obj/item/clothing/pants/tights/colored/white
	color = CLOTHING_CHALK_WHITE

/obj/item/clothing/pants/tights/colored/red
	color = CLOTHING_BLOOD_RED

/obj/item/clothing/pants/tights/colored/purple
	color = CLOTHING_PLUM_PURPLE

/obj/item/clothing/pants/tights/colored/green
	color = CLOTHING_FOREST_GREEN

/obj/item/clothing/pants/tights/colored/jester
	name = "funny tights"
	color = CLOTHING_SALMON

/obj/item/clothing/pants/tights/colored/lord
	color = CLOTHING_PLUM_PURPLE

/obj/item/clothing/pants/tights/colored/vagrant
	r_sleeve_status = SLEEVE_TORN
	body_parts_covered = GROIN|LEG_LEFT
	torn_sleeve_number = 1

/obj/item/clothing/pants/tights/colored/vagrant/Initialize()
	color = pick(CLOTHING_MUD_BROWN, CLOTHING_OLD_LEATHER, CLOTHING_SPRING_GREEN, CLOTHING_BARK_BROWN, CLOTHING_CANVAS	)
	if(prob(50))
		r_sleeve_status = SLEEVE_NORMAL
		l_sleeve_status = SLEEVE_TORN
		body_parts_covered = GROIN|LEG_RIGHT
	return ..()

/obj/item/clothing/pants/tights/colored/guard
	color = CLOTHING_PLUM_PURPLE
	uses_lord_coloring = LORD_PRIMARY

/obj/item/clothing/pants/tights/colored/guardsecond
	color = CLOTHING_BLOOD_RED
	uses_lord_coloring = LORD_SECONDARY

/obj/item/clothing/pants/tights/sailor
	name = "pants"
	icon_state = "sailorpants"
