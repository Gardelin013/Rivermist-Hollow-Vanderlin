/obj/item/clothing/shirt/tunic/silktunic
	icon = 'modular_rmh/icons/clothing/shirts.dmi'
	mob_overlay_icon = 'modular_rmh/icons/clothing/onmob/shirts.dmi'
	sleeved = 'modular_rmh/icons/clothing/onmob/helpers/sleeves_shirts.dmi'
	name = "ornate silk tunic"
	desc = "A billowing tunic made of the finest silks and softest fabrics. Inlaid with golden thread, this is the height of fashion for the wealthiest of wearers."
	icon_state = "stewardtunic"
	item_state = "stewardtunic"

/obj/item/clothing/shirt/tunic/silktunicdress
	icon = 'modular_rmh/icons/clothing/shirts.dmi'
	mob_overlay_icon = 'modular_rmh/icons/clothing/onmob/shirts.dmi'
	sleeved = 'modular_rmh/icons/clothing/onmob/helpers/sleeves_shirts.dmi'
	name = "ornate silk dress"
	desc = "A billowing dress made of the finest silks and softest fabrics. Inlaid with golden thread, this is the height of fashion for the wealthiest of wearers."
	icon_state = "stewarddress"
	item_state = "stewarddress"

//WEDDING CLOTHES
/obj/item/clothing/shirt/dress/silkdress/weddingdress
	icon = 'modular_rmh/icons/clothing/shirts.dmi'
	mob_overlay_icon = 'modular_rmh/icons/clothing/onmob/shirts.dmi'
	sleeved = 'modular_rmh/icons/clothing/onmob/helpers/sleeves_shirts.dmi'
	misc_flags = CRAFTING_TEST_EXCLUDE


/obj/item/clothing/bra/exoticsilkbra
	icon = 'modular_rmh/icons/clothing/shirts.dmi'
	mob_overlay_icon = 'modular_rmh/icons/clothing/onmob/shirts.dmi'
	sleeved = 'modular_rmh/icons/clothing/onmob/helpers/sleeves_shirts.dmi'
	name = "exotic silk bra"
	icon_state = "exoticsilkbra"
	icon_state = "exoticsilkbra"

//kazengite content
/obj/item/clothing/shirt/undershirt/easttats
	ignore_sleeves_code = FALSE
	sleeved = 'modular_rmh/icons/clothing/onmob/helpers/sleeves_shirts.dmi'
	sleevetype = "shirt"
	nodismemsleeves = FALSE
	r_sleeve_zone = null
	l_sleeve_zone = null

/obj/item/clothing/shirt/undershirt/eastshirt1
	icon = 'modular_rmh/icons/clothing/shirts.dmi'
	mob_overlay_icon = 'modular_rmh/icons/clothing/onmob/shirts.dmi'
	sleeved = 'modular_rmh/icons/clothing/onmob/helpers/sleeves_shirts.dmi'
	ignore_sleeves_code = TRUE // No sleeves, otherwise arms will be over the sprite
	nodismemsleeves = TRUE
	sleevetype = null
	sleeved = null
	misc_flags = CRAFTING_TEST_EXCLUDE

/obj/item/clothing/shirt/undershirt/eastshirt2
	icon = 'modular_rmh/icons/clothing/shirts.dmi'
	mob_overlay_icon = 'modular_rmh/icons/clothing/onmob/shirts.dmi'
	sleeved = 'modular_rmh/icons/clothing/onmob/helpers/sleeves_shirts.dmi'
	misc_flags = CRAFTING_TEST_EXCLUDE

// Recipes

/datum/repeatable_crafting_recipe/sewing/weaving/ornate_silk_tunic
	name = "ornate silk tunic"
	output = /obj/item/clothing/shirt/tunic/silktunic
	requirements = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 3)
	craftdiff = 5

/datum/repeatable_crafting_recipe/sewing/weaving/ornate_silk_dress
	name = "ornate silk dress"
	output = /obj/item/clothing/shirt/tunic/silktunicdress
	requirements = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 3)
	craftdiff = 5
	category = "Dress"

/datum/repeatable_crafting_recipe/sewing/weaving/exotic_silk_bra
	name = "exotic silk bra"
	output = /obj/item/clothing/bra/exoticsilkbra
	requirements = list(/obj/item/natural/silk = 2)
	craftdiff = 3
