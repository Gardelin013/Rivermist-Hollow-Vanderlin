/// Catalogue entries use their type defaults. Warehouse entries describe the actual item for sale.
/proc/rmh_trade_tooltip(atom/movable/item_type, obj/item/item)
	if(!QDELETED(item))
		var/list/tooltip = examine_item_tooltip(item)
		if(rmh_trade_tooltip_is_weapon(item.type))
			tooltip["isWeapon"] = TRUE
		if(istype(item, /obj/item/clothing))
			rmh_trade_tooltip_protection(tooltip, item.get_armor(), item.body_parts_covered)
		return tooltip
	if(!ispath(item_type, /atom/movable))
		return null

	var/static/list/catalogue_tooltips = list()
	if(catalogue_tooltips[item_type])
		return catalogue_tooltips[item_type]

	if(rmh_trade_tooltip_is_weapon(item_type))
		// Grips and attack intents depend on instance lists and components.
		// Cache the serialized preview once per type without putting it on the map.
		var/obj/item/sample = new item_type(null)
		if(!QDELETED(sample))
			var/list/weapon_tooltip = examine_item_tooltip(sample)
			qdel(sample)
			weapon_tooltip["isWeapon"] = TRUE
			weapon_tooltip.Remove("quality")
			catalogue_tooltips[item_type] = weapon_tooltip
			return weapon_tooltip

	var/list/tooltip = list(
		"name" = sanitize_examine_text(initial(item_type.name)),
		"desc" = sanitize_examine_text(initial(item_type.desc)),
		"icon" = examine_item_sprite_b64(initial(item_type.icon), initial(item_type.icon_state), initial(item_type.color)),
	)
	if(ispath(item_type, /obj/item))
		var/obj/item/defaults = item_type
		tooltip["weight"] = initial(defaults.item_weight)
		if(initial(defaults.force))
			tooltip["weaponDamage"] = list("force" = initial(defaults.force))
	if(ispath(item_type, /obj/item/clothing))
		var/obj/item/clothing/clothing_type = item_type
		tooltip["armorClassLabel"] = armor_class_to_label(initial(clothing_type.armor_class))
		rmh_trade_tooltip_protection(tooltip, get_armor_by_type(get_initial_armor_type(item_type)), initial(clothing_type.body_parts_covered))
	catalogue_tooltips[item_type] = tooltip
	return tooltip

/proc/rmh_trade_tooltip_is_weapon(item_type)
	if(ispath(item_type, /obj/item/weapon))
		return !!rmh_trade_equipment_group(item_type)
	return ispath(item_type, /obj/item/gun) || ispath(item_type, /obj/item/staff) || ispath(item_type, /obj/item/throwing_star)

/proc/rmh_trade_tooltip_protection(list/tooltip, datum/armor/protection, covered_parts)
	if(covered_parts)
		var/static/list/body_zones = ALL_BODYPARTS
		var/list/coverage = list()
		for(var/zone in body_zones)
			if(zone2covered(zone, covered_parts))
				coverage += parse_zone(zone)
		tooltip["coverage"] = coverage
	if(!protection.has_any_armor())
		return

	var/list/ratings = list(
		rmh_trade_tooltip_rating(protection, BLUNT, "Blunt", "Absorption", 5),
		rmh_trade_tooltip_rating(protection, SLASH, "Slash", "Block", 4),
		rmh_trade_tooltip_rating(protection, STAB, "Stab", "Block", 4),
		rmh_trade_tooltip_rating(protection, PIERCE, "Pierce", "Block", 4),
	)
	if(protection.get_rating(FIRE) > 0)
		ratings += list(rmh_trade_tooltip_rating(protection, FIRE, "Fire", "Resist", 5))
	if(protection.get_rating(ACID) > 0)
		ratings += list(rmh_trade_tooltip_rating(protection, ACID, "Acid", "Resist", 5))
	tooltip["armor"] = ratings

/proc/rmh_trade_tooltip_rating(datum/armor/protection, damage_type, label, group, max_tier)
	return list("label" = label, "value" = get_real_armor_tier(damage_type, protection.get_rating(damage_type)), "max" = max_tier, "group" = group)

/// A pack can ship multiple copies of a type or select one item from several possibilities.
/proc/rmh_trade_pack_tooltips(list/contents, include_quantity = TRUE)
	var/list/counts = list()
	var/list/tooltips = list()
	for(var/item_type in contents)
		counts[item_type] = (counts[item_type] || 0) + 1
	for(var/item_type in counts)
		var/list/tooltip = rmh_trade_tooltip(item_type)
		if(!tooltip)
			continue
		if(include_quantity && counts[item_type] > 1)
			tooltip = tooltip.Copy()
			tooltip["qty"] = counts[item_type]
		tooltips += list(tooltip)
	return tooltips
