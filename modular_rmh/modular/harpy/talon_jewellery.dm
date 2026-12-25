/obj/item/clothing
	/// Art drawn on harpy talons in place of the usual worn sprite. Neckwear that has one can hang there.
	var/talon_state
	/// Colour of that art unless the item is dyed.
	var/talon_color

/// Whether this can be worn in the shoe slot by hanging it on a talon.
/obj/item/clothing/proc/fits_talons(mob/living/wearer, slot)
	return FALSE

/obj/item/clothing/neck/fits_talons(mob/living/wearer, slot)
	return slot == ITEM_SLOT_SHOES && talon_state && isharpy(wearer)

/// Whether feet stay bare with this in the shoe slot.
/obj/item/clothing/proc/leaves_feet_bare()
	return FALSE

/obj/item/clothing/shoes/leaves_feet_bare()
	return is_barefoot

/obj/item/clothing/neck/leaves_feet_bare()
	return TRUE

/// What to draw for footwear that sits on talons, or null to draw it as usual.
/datum/species/proc/get_talon_overlays(mob/living/carbon/human/wearer, obj/item/clothing/footwear)
	return

/datum/species/harpy/get_talon_overlays(mob/living/carbon/human/wearer, obj/item/clothing/footwear)
	if(!footwear.talon_state)
		return
	var/static/jewellery_icon = 'modular_rmh/icons/clothing/onmob/talon_jewellery.dmi'
	var/hangs = istype(footwear, /obj/item/clothing/neck)
	. = list()
	for(var/leg_zone in list(BODY_ZONE_R_LEG, BODY_ZONE_L_LEG))
		var/obj/item/bodypart/leg = wearer.get_bodypart(leg_zone)
		if(!leg)
			continue
		// Wooden and borrowed legs are as thick as the classic ones.
		var/datum/sprite_accessory/harpy_legs/legs = leg.get_harpy_legs()
		var/fit = "[legs ? legs.icon_state : "classic"]_[leg_zone]"
		var/mutable_appearance/jewellery = mutable_appearance(jewellery_icon, "[footwear.talon_state]_[fit]", -SHOES_LAYER)
		jewellery.color = footwear.color || footwear.talon_color
		. += jewellery
		if(hangs)
			. += mutable_appearance(jewellery_icon, "cord_[fit]", -SHOES_LAYER)
			break

/datum/species/harpy/can_equip(obj/item/I, slot, disable_warning, mob/living/carbon/human/H, bypass_equip_delay_self = FALSE)
	var/obj/item/clothing/jewellery = I
	if(!istype(jewellery) || !jewellery.fits_talons(H, slot))
		return ..()
	if(H.shoes || H.num_legs < 1)
		return FALSE
	return equip_delay_self_check(I, H, bypass_equip_delay_self)

/obj/item/clothing/shoes/anklets
	talon_state = "anklet"
	talon_color = "#E8B838"

/obj/item/clothing/shoes/boots/furlinedanklets
	talon_state = "wrap"
	talon_color = "#8A6A4A"

/obj/item/clothing/shoes/boots/clothlinedanklets
	talon_state = "wrap"
	talon_color = "#C8B8A0"

/obj/item/clothing/neck/psycross
	talon_state = "amulet"
	talon_color = "#8A5A34"

/obj/item/clothing/neck/psycross/zizo
	talon_color = "#5A5A62"

/obj/item/clothing/neck/psycross/silver
	talon_color = "#D0D4DC"

/obj/item/clothing/neck/psycross/g
	talon_color = "#E8B838"

/obj/item/clothing/neck/psycross/pearl
	talon_color = "#F0ECE4"

/obj/item/clothing/neck/psycross/bpearl
	talon_color = "#7090D0"

/obj/item/clothing/neck/psycross/shell
	talon_color = "#D8C0B0"

/obj/item/clothing/neck/goldamulet
	talon_state = "amulet"
	talon_color = "#E8B838"

/obj/item/clothing/neck/silveramulet
	talon_state = "amulet"
	talon_color = "#D0D4DC"

/obj/item/clothing/neck/jadeamulet
	talon_state = "amulet"
	talon_color = "#58B878"

/obj/item/clothing/neck/turqamulet
	talon_state = "amulet"
	talon_color = "#40B0B0"

/obj/item/clothing/neck/onyxaamulet
	talon_state = "amulet"
	talon_color = "#4A4452"

/obj/item/clothing/neck/coralamulet
	talon_state = "amulet"
	talon_color = "#E07060"

/obj/item/clothing/neck/amberamulet
	talon_state = "amulet"
	talon_color = "#E09030"

/obj/item/clothing/neck/opalamulet
	talon_state = "amulet"
	talon_color = "#D8E0F0"

/obj/item/clothing/neck/roseamulet
	talon_state = "amulet"
	talon_color = "#D890A0"

/obj/item/clothing/neck/shellamulet
	talon_state = "amulet"
	talon_color = "#D8C0B0"
