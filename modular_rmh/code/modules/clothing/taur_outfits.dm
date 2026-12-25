// Ratwood 2.0, modular_twilight_axis/tat_items (originally CausticCove).
// Keep the inventory sheet and all four worn states together. See icons/mob/taur/README.md.
/obj/item/clothing/shoes/horseshoes
	name = "iron horseshoes"
	desc = "Iron shoes nailed to thick leather soles, ready to fit to a set of hooves."
	icon = 'modular_rmh/icons/mob/taur/roguetown_clothing_feet.dmi'
	icon_state = "iron_horseshoes"
	item_state = "iron_horseshoes"
	mob_overlay_icon = 'modular_rmh/icons/mob/taur/roguetown_clothing_onmob_64x32_saiga.dmi'
	sleeved = null
	sleevetype = null
	bloody_icon_state = null
	armor_type = /datum/armor/boots
	armor_class = AC_LIGHT
	max_integrity = ARMOR_INT_SIDE_IRON
	resistance_flags = FIRE_PROOF
	material_category = ARMOR_MAT_PLATE
	melting_material = /datum/material/iron
	smeltresult = /obj/item/ingot/iron
	anvilrepair = /datum/attribute/skill/craft/armor_repair
	sewrepair = null
	equip_sound = 'sound/foley/equip/equip_armor_plate.ogg'
	drop_sound = 'sound/foley/dropsound/armor_drop.ogg'
	pickup_sound = "rustle"
	break_sound = 'sound/foley/breaksound.ogg'
	sellprice = 12

/obj/item/clothing/shoes/horseshoes/steel
	name = "steel horseshoes"
	desc = "Reinforced steel shoes fitted to leather soles."
	icon_state = "steel_horseshoes"
	item_state = "steel_horseshoes"
	armor_type = /datum/armor/boots/brigandine
	armor_class = AC_MEDIUM
	max_integrity = ARMOR_INT_SIDE_STEEL
	melting_material = /datum/material/steel
	smeltresult = /obj/item/ingot/steel
	sellprice = 22

/obj/item/clothing/shoes/horseshoes/bronze
	name = "bronze horseshoes"
	desc = "Bronze shoes fixed to leather soles. The edges take a fine polish."
	icon_state = "bronze_horseshoes"
	item_state = "bronze_horseshoes"
	melting_material = /datum/material/bronze
	smeltresult = /obj/item/ingot/bronze
	sellprice = 14

/obj/item/clothing/shoes/horseshoes/silver
	name = "silver horseshoes"
	desc = "Silver shoes mounted on thick leather soles."
	icon_state = "silver_horseshoes"
	item_state = "silver_horseshoes"
	max_integrity = ARMOR_INT_SIDE_HARDLEATHER
	melting_material = /datum/material/silver
	smeltresult = /obj/item/ingot/silver
	sellprice = VALUE_SILVER_ITEM

/obj/item/clothing/shoes/horseshoes/silver/Initialize(mapload)
	. = ..()
	enchant(/datum/enchantment/silver)

/obj/item/clothing/shoes/horseshoes/mob_can_equip(mob/living/wearer, mob/living/equipper, slot, disable_warning = FALSE, bypass_equip_delay_self = FALSE)
	if(slot == ITEM_SLOT_SHOES)
		var/obj/item/bodypart/taur/body = wearer.get_taur_tail()
		if(!body?.has_hooves())
			if(!disable_warning && equipper)
				to_chat(equipper, span_warning("These shoes need hooves."))
			return FALSE
	return ..()

/// Ratwood places each three-pixel rim one pixel below the saiga hoof.
/// For other bodies reposition those same rims at the actual hoof contacts.
/obj/item/clothing/shoes/horseshoes/proc/hoof_overlay(obj/item/bodypart/taur/body)
	if(!body?.has_hooves())
		return null
	var/mutable_appearance/shoes = mutable_appearance(mob_overlay_icon, icon_state, -SHOES_LAYER)
	shoes.pixel_x = body.offset_x
	shoes.pixel_y = body.offset_y - 1
	if(istype(body, /obj/item/bodypart/taur/horse))
		return shoes

	// Zero-based left edge of each hoof on the 64px canvas, south/north/east/west.
	var/static/list/contacts = list(
		/obj/item/bodypart/taur/horse = list(list(26, 34), list(27, 33), list(10, 20, 27, 32), list(29, 34, 41, 51)),
		/obj/item/bodypart/taur/equine = list(list(26, 34), list(26, 34), list(12, 20, 28, 34), list(27, 33, 41, 49)),
		/obj/item/bodypart/taur/deer = list(list(26, 34), list(26, 34), list(12, 16, 29, 33), list(28, 32, 45, 49)),
		/obj/item/bodypart/taur/jdeer = list(list(24, 36), list(25, 35), list(3, 9, 26, 31), list(30, 35, 52, 58)),
		/obj/item/bodypart/taur/cow = list(list(26, 34), list(26, 34), list(16, 20, 29, 33), list(28, 32, 41, 45)),
		/obj/item/bodypart/taur/goat = list(list(27, 33), list(27, 33), list(29, 35), list(26, 32)),
		/obj/item/bodypart/taur/satyr = list(list(26, 34), list(26, 34), list(30, 34), list(27, 31)),
	)
	var/list/target = contacts[body.type]
	if(!target)
		return null
	var/static/list/fitted = list()
	var/key = "[icon_state]-[body.type]"
	if(!fitted[key])
		var/list/original = contacts[/obj/item/bodypart/taur/horse]
		var/static/list/directions = list(SOUTH, NORTH, EAST, WEST)
		var/icon/result = icon(mob_overlay_icon, icon_state)
		for(var/view_index in 1 to length(directions))
			var/facing = directions[view_index]
			var/list/source_positions = original[view_index]
			var/list/positions = target[view_index]
			var/icon/panel
			for(var/hoof in 1 to length(positions))
				var/icon/rim = icon(mob_overlay_icon, icon_state, facing)
				rim.Crop(source_positions[hoof] + 1, 1, source_positions[hoof] + 3, 1)
				if(hoof == 1)
					rim.Crop(1 - positions[hoof], 1, 64 - positions[hoof], 32)
					panel = rim
				else
					panel.Blend(rim, ICON_OVERLAY, positions[hoof] + 1, 1)
			result.Insert(panel, "", facing)
		fitted[key] = result
	shoes.icon = fitted[key]
	shoes.icon_state = ""
	return shoes

/datum/anvil_recipe/armor/iron/taur_horseshoes
	name = "Iron horseshoes"
	recipe_name = "a set of iron horseshoes"
	created_item = /obj/item/clothing/shoes/horseshoes

/datum/anvil_recipe/armor/steel/taur_horseshoes
	name = "Steel horseshoes"
	recipe_name = "a set of steel horseshoes"
	created_item = /obj/item/clothing/shoes/horseshoes/steel
	craftdiff = 3

/datum/anvil_recipe/armor/taur_bronze_horseshoes
	name = "Bronze horseshoes"
	recipe_name = "a set of bronze horseshoes"
	req_bar = /obj/item/ingot/bronze
	created_item = /obj/item/clothing/shoes/horseshoes/bronze
	craftdiff = 1

/datum/anvil_recipe/armor/silver/taur_horseshoes
	name = "Silver horseshoes"
	recipe_name = "a set of silver horseshoes"
	created_item = /obj/item/clothing/shoes/horseshoes/silver

/// The shoulder piece and the lower drape share a clasp and one cloak slot.
/obj/item/clothing/cloak/taur_mantle
	name = "taur travelling mantle"
	desc = "A forest-green poncho with a matching panel that fastens at the waist."
	icon_state = "poncho"
	item_state = "poncho"
	sleeved = 'icons/roguetown/clothing/onmob/cloaks.dmi'
	color = CLOTHING_FOREST_GREEN
	slot_flags = ITEM_SLOT_CLOAK
	alternate_worn_layer = TABARD_LAYER
	is_rain_protective = TRUE
	sellprice = 12

/obj/item/clothing/cloak/taur_mantle/court
	name = "taur court mantle"
	desc = "An ermine-trimmed short cloak with a matching red drape."
	icon_state = "shortcloak"
	item_state = "shortcloak"
	color = null
	detail_tag = "_detail"
	detail_color = CLOTHING_ROYAL_RED
	boobed = TRUE
	sleevetype = "shirt"
	nodismemsleeves = TRUE
	is_rain_protective = FALSE
	sellprice = 28

/obj/item/clothing/cloak/taur_mantle/mob_can_equip(mob/living/wearer, mob/living/equipper, slot, disable_warning = FALSE, bypass_equip_delay_self = FALSE)
	if(slot == ITEM_SLOT_CLOAK && !wearer.get_taur_tail())
		if(!disable_warning && equipper)
			to_chat(equipper, span_warning("This mantle is cut for a taur body."))
		return FALSE
	return ..()

/obj/item/clothing/cloak/taur_mantle/examine(mob/user)
	. = ..()
	. += span_notice("Middle-click the worn mantle outside combat with the chest targeted to adjust its position.")

/// Mantles and caparisons share the fitted cloth panels, including the narrow waist panels.
/obj/item/bodypart/taur/proc/drape_overlay(worn_layer, fabric_color, trim_color)
	var/sheet = taur_clothing_icon
	var/cut = taur_clothing_category
	var/height = offset_y
	if(!cut)
		// Match the body outline rather than its species or footstep sound.
		switch(src.type)
			if(/obj/item/bodypart/taur/tiger, /obj/item/bodypart/taur/wasp)
				cut = "m"
			if(/obj/item/bodypart/taur/jdeer)
				cut = "m"
				height += body_offset_y - 4
			if(/obj/item/bodypart/taur/arachne, /obj/item/bodypart/taur/spider/weaver)
				cut = "r"
			if(/obj/item/bodypart/taur/rat, /obj/item/bodypart/taur/ant)
				cut = "d"
			if(/obj/item/bodypart/taur/dragon)
				cut = "s"
			if(/obj/item/bodypart/taur/otie, /obj/item/bodypart/taur/redpanda, /obj/item/bodypart/taur/skunk)
				sheet = 'modular_rmh/icons/mob/taur/horse_clothing.dmi'
				cut = "h"
				height--
			if(/obj/item/bodypart/taur/spider, /obj/item/bodypart/taur/alraune)
				sheet = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'
				cut = "frog"
			if(/obj/item/bodypart/taur/lamia, /obj/item/bodypart/taur/lamiastriped, /obj/item/bodypart/taur/orca, /obj/item/bodypart/taur/insect, /obj/item/bodypart/taur/centipede)
				sheet = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'
				cut = "altnaga"
			if(/obj/item/bodypart/taur/fatlamia)
				sheet = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'
				cut = "fatnaga"
			else
				// Narrow legs, fins and tentacles have no back for a wide caparison.
				var/mutable_appearance/panel = mutable_appearance('icons/roguetown/clothing/onmob/cloaks.dmi', "waistpron", -worn_layer)
				panel.pixel_y = body_offset_y - 1
				panel.color = fabric_color
				return panel
	var/mutable_appearance/drape = mutable_appearance(sheet, "caparison_[cut]", -worn_layer)
	drape.pixel_x = offset_x
	drape.pixel_y = height
	drape.color = fabric_color
	if(trim_color)
		var/mutable_appearance/trim = mutable_appearance(sheet, "caparison-tabard_[cut]")
		trim.appearance_flags = RESET_COLOR
		trim.color = trim_color
		drape.overlays += trim
	return drape

/datum/repeatable_crafting_recipe/sewing/taur_mantle
	name = "taur travelling mantle"
	output = /obj/item/clothing/cloak/taur_mantle
	requirements = list(/obj/item/natural/cloth = 3, /obj/item/natural/fibers = 1)
	craftdiff = 2
	category = "Cloak"

/datum/repeatable_crafting_recipe/sewing/weaving/taur_court_mantle
	name = "taur court mantle"
	output = /obj/item/clothing/cloak/taur_mantle/court
	requirements = list(/obj/item/natural/cloth = 2, /obj/item/natural/silk = 2)
	craftdiff = 4
	category = "Cloak"
