// Every goblin kind wears goblin gear.
#define GOBLIN_GEAR_RACES list(SPEC_ID_GOBLIN, "goblin_hell", "goblin_cave", "goblin_sea", "goblin_moon")

/obj/item/clothing/armor/cuirass/iron/goblin
	name = "goblin mail"
	icon_state = "plate_armor_item"
	item_state = "plate_armor"
	icon = 'icons/roguetown/mob/monster/goblins.dmi'
	smeltresult = /obj/item/ingot/iron
	melting_material = /datum/material/iron
	armor_type = /datum/armor/cuirass/goblin
	allowed_race = GOBLIN_GEAR_RACES
	flags_inv = HIDECROTCH|HIDEBOOB|HIDEBELLY|HIDEBUTT
	body_parts_covered = CHEST|GROIN|ARMS|LEGS|VITALS
	anvilrepair = /datum/attribute/skill/craft/armor_repair
	max_integrity = 60
	armor_class = AC_LIGHT // Otherwise they get knocked down TOO easily!!!
	sellprice = 0
	misc_flags = CRAFTING_TEST_EXCLUDE

/obj/item/clothing/armor/leather/goblin
	name = "goblin leather armor"
	icon_state = "leather_armor_item"
	item_state = "leather_armor"
	icon = 'icons/roguetown/mob/monster/goblins.dmi'
	armor_type = /datum/armor/leather/goblin
	body_parts_covered = CHEST|GROIN|ARMS|VITALS
	flags_inv = HIDECROTCH|HIDEBOOB|HIDEBELLY
	armor_class = AC_LIGHT
	max_integrity = 60
	allowed_race = GOBLIN_GEAR_RACES
	sellprice = 0
	smeltresult = /obj/item/fertilizer/ash

/obj/item/clothing/armor/leather/hide/goblin
	name = "goblin loincloth"
	icon_state = "cloth_armor"
	item_state = "cloth_armor"
	icon = 'icons/roguetown/mob/monster/goblins.dmi'
	allowed_race = GOBLIN_GEAR_RACES
	armor_type = /datum/armor/leather/goblin/bad
	body_parts_covered = GROIN
	flags_inv = HIDECROTCH
	sellprice = 0
	smeltresult = /obj/item/fertilizer/ash

/obj/item/clothing/head/helmet/leather/goblin
	name = "goblin leather helmet"
	icon_state = "leather_helm_item"
	item_state = "leather_helm"
	icon = 'icons/roguetown/mob/monster/goblins.dmi'
	armor_type = /datum/armor/head/leather/goblin
	body_parts_covered = HEAD|EARS|HAIR|EYES
	allowed_race = GOBLIN_GEAR_RACES
	sellprice = 0
	smeltresult = /obj/item/fertilizer/ash

/obj/item/clothing/head/helmet/goblin
	name = "goblin helmet"
	icon_state = "plate_helm_item"
	item_state = "plate_helm"
	smeltresult = /obj/item/ingot/iron
	melting_material = /datum/material/iron
	melt_amount = 100
	icon = 'icons/roguetown/mob/monster/goblins.dmi'
	allowed_race = GOBLIN_GEAR_RACES
	armor_type = /datum/armor/head/plate/goblin
	body_parts_covered = HEAD|EARS|HAIR|EYES
	sellprice = 0

#undef GOBLIN_GEAR_RACES
