// Only the six material variants have worn art. The base and random sheets stay bedding.
#define WEARABLE_BEDSHEET(sized_icon) \
	slot_flags = ITEM_SLOT_BELT; \
	flags_inv = HIDEBOOB | HIDECROTCH; \
	mob_overlay_icon = 'modular_rmh/icons/clothing/onmob/bedsheets.dmi'; \
	breast_sized_icon = sized_icon; \
	breast_sized_closed = TRUE; \
	boobed = TRUE; \
	bloody_icon_state = "bodyblood"

/obj/item/bedsheet/cloth
	WEARABLE_BEDSHEET('modular_rmh/icons/clothing/onmob/breast_sized/cloth_bedsheet.dmi')

/obj/item/bedsheet/pelt
	WEARABLE_BEDSHEET('modular_rmh/icons/clothing/onmob/breast_sized/pelt_bedsheet.dmi')

/obj/item/bedsheet/wool
	WEARABLE_BEDSHEET('modular_rmh/icons/clothing/onmob/breast_sized/wool_bedsheet.dmi')

/obj/item/bedsheet/double_pelt
	WEARABLE_BEDSHEET('modular_rmh/icons/clothing/onmob/breast_sized/double_pelt_bedsheet.dmi')

/obj/item/bedsheet/fabric
	WEARABLE_BEDSHEET('modular_rmh/icons/clothing/onmob/breast_sized/fabric_bedsheet.dmi')

/obj/item/bedsheet/fabric_double
	WEARABLE_BEDSHEET('modular_rmh/icons/clothing/onmob/breast_sized/double_fabric_bedsheet.dmi')

#undef WEARABLE_BEDSHEET

/obj/item/bedsheet/get_mechanics_examine(mob/user)
	. = ..()
	if(slot_flags & ITEM_SLOT_BELT)
		. += span_info("Wear it in your belt slot to wrap it around yourself, or use it in hand while lying down to cover yourself.")

// A cloak can hide the entire belt, including the separately animated front of the wrap.
/obj/item/bedsheet/get_breast_sized_size_key(mob/living/carbon/human/wearer)
	if(!ishuman(wearer) || wearer.belt != src || (wearer.cloak?.flags_inv & HIDEBELT))
		return null
	return ..()

// Belts use get_worn_cut(), which never requests the torso overlay.
/obj/item/bedsheet/get_breast_sized_worn_suffix(coom, customi, isinhands)
	if(coom == FEMALE_SPRITES)
		coom = FEMALE_BOOB
	return ..(coom, customi, isinhands)

/obj/item/bedsheet/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	if(slot == ITEM_SLOT_BELT && ishuman(user))
		var/mob/living/carbon/human/wearer = user
		wearer.update_body()

/obj/item/bedsheet/dropped(mob/user, silent = FALSE)
	. = ..()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/wearer = user
	// doUnEquip clears the belt only after dropped() returns.
	if(wearer.belt == src)
		addtimer(CALLBACK(wearer, TYPE_PROC_REF(/mob/living/carbon/human, update_body)), 1, TIMER_UNIQUE)
