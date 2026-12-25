// Sprite selections and adaptations under CC BY-SA 3.0 (https://creativecommons.org/licenses/by-sa/3.0/).
// Azure Peak contributors, https://github.com/Azure-Peak/Azure-Peak/tree/92ae96ea5d7f96e421d31a5cf459bc964fb094fd/icons
// obj/items/donor_weapons_64.dmi (including Amdir without the pendant in both grips),
// roguetown/weapons/{swords64,polearms64}.dmi and clothing/{,onmob/}donor_clothes.dmi (visor _t renamed _raised).
// Ratwood contributors, https://github.com/Rotwood-Vale/Ratwood-2.0/tree/bf6563ceaff014b20ba3b1f5f353fcc4a8f175d8/icons/roguetown/clothing
// head.dmi, onmob/64x64/head.dmi and {,onmob/}pants.dmi. Only the required states are bundled.

/obj/item/weapon/sword/long/durthurian
	name = "A Durthurian Tale"
	desc = "A green tassel hangs from the pommel. Tiny letters run the length of the fuller, worn smooth where the blade meets the guard."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "waziajudgement"

/obj/item/weapon/greataxe/steel/amdir
	name = "Amdir"
	desc = "Small leaves curl along the haft. A single word is carved into the wood beneath the head."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "amdir"

/obj/item/weapon/sword/long/darling
	name = "Darling"
	desc = "A strip of wine-red silk is knotted just above the crossguard. Its loose ends brush the hand with each cut."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "darling"

/obj/item/weapon/polearm/halberd/traitresse
	name = "Traitresse"
	desc = "The purple binding is black with pitch where the blade meets the haft."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "lago_buriedpolearmwrapalt"

/obj/item/weapon/sword/long/autumn
	name = "autumned elvish longsword"
	desc = "A pale blade curves away from a grip the colour of fallen leaves."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "aelflongsword"

/obj/item/weapon/sword/long/decorated/beflowered
	name = "beflowered silver longsword"
	desc = "A trail of red flowers twists around the silver blade. Their thorns have left little scratches in the guard."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "truill_flowerbladesil"

/obj/item/weapon/polearm/woodstaff/quarterstaff/steel/lampwarden
	name = "lampwarden's staff"
	desc = "A small lamp swings behind iron bars at the head of this staff. It casts a pool of amber light."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "wardlamp"
	light_system = MOVABLE_LIGHT
	light_outer_range = 3
	light_power = 1
	light_color = "#E69A54"

/obj/item/weapon/greataxe/steel/oath
	name = "Oath"
	desc = "There are two sets of initials punched into the dark steel, one on each side of the socket."
	icon_state = "oath"

/obj/item/weapon/flail/peasantwarflail/skikudic
	name = "skikudic greatflail"
	desc = "Red cord binds the haft. A short length of chain ends in a heavy star of dark metal."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_weapons.dmi'
	icon_state = "drowgreatflail"
	slot_flags = ITEM_SLOT_BACK
	resistance_flags = FIRE_PROOF
	anvilrepair = /datum/attribute/skill/craft/weapon_repair
	melting_material = /datum/material/steel
	melt_amount = 150
	max_integrity = INTEGRITY_STRONGEST

/obj/item/clothing/armor/heartfelt/armory
	prevent_crits = ALL_EXCEPT_BLUNT

/obj/item/clothing/head/helmet/heavy/ironplate/barbaric
	name = "barbaric stechhelm"
	desc = "Antlers have been driven through the hinges of this iron helm, pinning the visor shut."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_armor.dmi'
	mob_overlay_icon = 'modular_rmh/modular/elite_shop/sprites/stechhelm_worn.dmi'
	icon_state = "gronnstag"
	bloody_icon = 'icons/effects/blood64x64.dmi'
	bloody_icon_state = "helmetblood_big"
	worn_x_dimension = 64
	worn_y_dimension = 64
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR
	misc_flags = CRAFTING_TEST_EXCLUDE

/obj/item/clothing/head/helmet/visored/sallet/burgeonet
	name = "visored burgeonet"
	desc = "A ridged steel helm with a pointed, hinged visor."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_armor.dmi'
	mob_overlay_icon = 'modular_rmh/modular/elite_shop/sprites/armory_worn.dmi'
	icon_state = "visoredburgeonet"
	misc_flags = CRAFTING_TEST_EXCLUDE

/obj/item/clothing/pants/platelegs/poleyns
	name = "steel poleyns"
	desc = "A pair of steel knee guards with short leather straps."
	icon = 'modular_rmh/modular/elite_shop/sprites/armory_armor.dmi'
	mob_overlay_icon = 'modular_rmh/modular/elite_shop/sprites/armory_worn.dmi'
	icon_state = "platekneelpad"
	item_state = "platekneelpad"
	body_parts_covered = LEGS
	flags_inv = NONE
	sleeved = null
	misc_flags = CRAFTING_TEST_EXCLUDE

/// A single sale and a single stock entry. Creating a preview never creates the five pieces.
/obj/item/knight_kit
	name = "sealed knight's kit"
	desc = "Break the seal in hand to unpack a visored burgeonet, Luskanian plate armor, plate arm harness, plate gauntlets and steel poleyns at your feet."
	icon = 'modular_rmh/icons/obj/structures/yashiki.dmi'
	icon_state = "yashik"
	item_weight = 25 KILOGRAMS
	w_class = WEIGHT_CLASS_HUGE
	slot_flags = NONE
	throw_range = 1
	sellprice = 0

/obj/item/knight_kit/attack_self(mob/user, list/modifiers)
	var/turf/spot = get_turf(user)
	if(QDELETED(src) || !user.is_holding(src) || !spot || spot.density)
		return
	to_chat(user, span_notice("I break the seal and unpack [src] at my feet."))
	qdel(src)
	new /obj/item/clothing/head/helmet/visored/sallet/burgeonet(spot)
	new /obj/item/clothing/armor/plate/full/legacy(spot)
	new /obj/item/clothing/wrists/bracers/armharness(spot)
	new /obj/item/clothing/gloves/plate(spot)
	new /obj/item/clothing/pants/platelegs/poleyns(spot)
