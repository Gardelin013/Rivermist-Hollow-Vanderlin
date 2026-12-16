#define TRADE_MIXED_EQUIPMENT "mixed_sets"
#define TRADE_ARMOR_CATEGORY "Armor"
#define TRADE_WEAPONS_CATEGORY "Weapons"

/// Group names and order for the catalogue. Specific weapon branches precede their general parent.
/proc/rmh_trade_equipment_groups()
	var/static/list/groups = list(
		"helmets" = list("name" = "Helmets", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/head/helmet, /obj/item/clothing/head/rare/zaladplate, /obj/item/clothing/head/rare/hoplite)),
		"face_protection" = list("name" = "Face protection", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/face/facemask)),
		"neck_guards" = list("name" = "Neck guards", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/neck/coif, /obj/item/clothing/neck/chaincoif, /obj/item/clothing/neck/gorget)),
		"body_armor" = list("name" = "Body armor", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/armor)),
		"gauntlets" = list("name" = "Gauntlets and gloves", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/gloves/plate, /obj/item/clothing/gloves/chain, /obj/item/clothing/gloves/angle)),
		"bracers" = list("name" = "Bracers", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/wrists/bracers)),
		"greaves" = list("name" = "Greaves and leg armor", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/pants/platelegs, /obj/item/clothing/pants/chainlegs)),
		"armored_boots" = list("name" = "Armored boots", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/clothing/shoes/boots/armor, /obj/item/clothing/shoes/boots/rare)),
		"shields" = list("name" = "Shields", "category" = TRADE_ARMOR_CATEGORY, "types" = list(/obj/item/weapon/shield)),
		"other_armor" = list("name" = "Other armor", "category" = TRADE_ARMOR_CATEGORY),
		"swords" = list("name" = "Swords", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/sword, /obj/item/weapon/mace/woodclub/train_sword)),
		"throwing_weapons" = list("name" = "Throwing weapons", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/knife/throwingknife, /obj/item/storage/belt/leather/knifebelt, /obj/item/rope/net, /obj/item/throwing_star)),
		"knives" = list("name" = "Daggers and knives", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/knife)),
		"axes" = list("name" = "Axes", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/axe, /obj/item/weapon/greataxe, /obj/item/weapon/pick/paxe, /obj/item/weapon/polearm/halberd/bardiche/warcutter)),
		"warhammers" = list("name" = "Warhammers", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/mace/warhammer, /obj/item/weapon/hammer/sledgehammer/war)),
		"blunt_weapons" = list("name" = "Maces and clubs", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/mace)),
		"flails" = list("name" = "Flails", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/flail)),
		"staves" = list("name" = "Staves", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/polearm/woodstaff, /obj/item/staff)),
		"spears" = list("name" = "Spears", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/polearm/spear)),
		"halberds" = list("name" = "Halberds", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/polearm/halberd)),
		"polearms" = list("name" = "Polearms", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/polearm, /obj/item/weapon/sickle/scythe)),
		"whips" = list("name" = "Whips", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/whip)),
		"fist_weapons" = list("name" = "Fist weapons", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/weapon/knuckles, /obj/item/weapon/katar)),
		"bows" = list("name" = "Bows", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/gun/ballistic/revolver/grenadelauncher/bow)),
		"crossbows" = list("name" = "Crossbows", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow)),
		"blowguns" = list("name" = "Blowguns", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/gun/ballistic/revolver/grenadelauncher/blowgun)),
		"firearms" = list("name" = "Firearms", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/gun)),
		"artillery" = list("name" = "Artillery", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/structure/cannon)),
		"explosives" = list("name" = "Explosives", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/explosive)),
		"ammunition" = list("name" = "Ammunition", "category" = TRADE_WEAPONS_CATEGORY, "types" = list(/obj/item/ammo_holder, /obj/item/ammo_casing, /obj/item/ammo_box, /obj/item/storage/belt/pouch/cloth/bullets)),
		"other_weapons" = list("name" = "Other weapons", "category" = TRADE_WEAPONS_CATEGORY),
		TRADE_MIXED_EQUIPMENT = list("name" = "Mixed sets"),
	)
	return groups

/proc/rmh_trade_equipment_group(item_type)
	if(!ispath(item_type, /atom/movable))
		return null
	var/static/list/cached_groups = list()
	if(!(item_type in cached_groups))
		cached_groups[item_type] = rmh_trade_find_equipment_group(item_type) || FALSE
	return cached_groups[item_type] || null

/proc/rmh_trade_find_equipment_group(item_type)
	var/obj/item/clothing/clothing_type = ispath(item_type, /obj/item/clothing) ? item_type : null
	if(clothing_type && !initial(clothing_type.armor_class) && get_initial_armor_type(clothing_type) == /datum/armor/none)
		return null

	var/list/groups = rmh_trade_equipment_groups()
	for(var/group_id in groups)
		var/list/group = groups[group_id]
		for(var/parent_type in group["types"])
			if(ispath(item_type, parent_type))
				return group_id
	if(clothing_type)
		return rmh_trade_armor_slot_group(clothing_type)
	if(ispath(item_type, /obj/item/weapon))
		var/static/list/tool_branches = list(/obj/item/weapon/scabbard, /obj/item/weapon/tongs, /obj/item/weapon/hammer, /obj/item/weapon/pick, /obj/item/weapon/sickle, /obj/item/weapon/shovel, /obj/item/weapon/hoe, /obj/item/weapon/chisel)
		for(var/tool_type in tool_branches)
			if(ispath(item_type, tool_type))
				return null
		return "other_weapons"
	return null

/// Treat a declared armor class or meaningful combat protection as armor; everyday clothing provides minor protection too.
/proc/rmh_trade_armor_slot_group(obj/item/clothing/clothing_type)
	if(!initial(clothing_type.armor_class))
		var/datum/armor/protection = GLOB.armor_by_type[get_initial_armor_type(clothing_type)]
		if(!protection || !initial(clothing_type.body_parts_covered))
			return null
		if(max(get_real_armor_tier(SLASH, protection.get_rating(SLASH)), get_real_armor_tier(STAB, protection.get_rating(STAB)), get_real_armor_tier(PIERCE, protection.get_rating(PIERCE))) < ARMOR_TIER_MEDIUM)
			return null

	var/slots = initial(clothing_type.slot_flags)
	if(slots & ITEM_SLOT_NECK)
		return "neck_guards"
	if(slots & (ITEM_SLOT_MASK | ITEM_SLOT_MOUTH))
		return "face_protection"
	if(slots & ITEM_SLOT_HEAD)
		return "helmets"
	if(slots & ITEM_SLOT_WRISTS)
		return "bracers"
	if(slots & ITEM_SLOT_GLOVES)
		return "gauntlets"
	if(slots & ITEM_SLOT_SHOES)
		return "armored_boots"
	if(slots & ITEM_SLOT_PANTS)
		return "greaves"
	if(slots & (ITEM_SLOT_ARMOR | ITEM_SLOT_SHIRT | ITEM_SLOT_CLOAK))
		return "body_armor"
	return "other_armor"

/// Mixed packs stay purchasable as a single row. Unknown accessories do not pass as pure gear.
/proc/rmh_trade_pack_equipment_group(contents)
	if(!islist(contents))
		return rmh_trade_equipment_group(contents)
	var/equipment_group
	var/has_unclassified_item = FALSE
	for(var/item_type in contents)
		var/item_group = rmh_trade_equipment_group(item_type)
		if(!item_group)
			has_unclassified_item = TRUE
			continue
		if(has_unclassified_item || (equipment_group && equipment_group != item_group))
			return TRADE_MIXED_EQUIPMENT
		equipment_group = item_group
	return equipment_group && has_unclassified_item ? TRADE_MIXED_EQUIPMENT : equipment_group

/proc/rmh_trade_apply_equipment_subcategory(list/row, group_id)
	if(!group_id)
		return
	var/list/groups = rmh_trade_equipment_groups()
	var/list/group = groups[group_id]
	row["subcategory_id"] = group_id
	row["subcategory_name"] = group["name"]
	row["subcategory_order"] = groups.Find(group_id)

/// Existing merchant groups still govern access. Only catalogue placement is merged.
/proc/rmh_trade_display_pack_category(category, equipment_group)
	if(equipment_group)
		var/list/groups = rmh_trade_equipment_groups()
		var/list/group = groups[equipment_group]
		if(group?["category"])
			return group["category"]
	switch(category)
		if("Armor(Light)", "Armor(Iron)", "Armor(Steel)", "Shields")
			return TRADE_ARMOR_CATEGORY
		if("Weapons (Iron)", "Weapons (Steel)", "Weapons (Ranged)", "Ammunition")
			return TRADE_WEAPONS_CATEGORY
	return category

/proc/rmh_trade_default_equipment_group(source_category)
	switch(source_category)
		if("Shields")
			return "shields"
		if("Ammunition")
			return "ammunition"
		if("Armor", "Armor(Light)", "Armor(Iron)", "Armor(Steel)")
			return "other_armor"
		if("Weapons", "Weapons (Iron)", "Weapons (Steel)", "Weapons (Ranged)")
			return "other_weapons"
	return null

#undef TRADE_MIXED_EQUIPMENT
#undef TRADE_ARMOR_CATEGORY
#undef TRADE_WEAPONS_CATEGORY
