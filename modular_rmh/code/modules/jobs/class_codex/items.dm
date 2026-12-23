/proc/codex_sprite(list/assets, file, state)
	if(!file || !state || !icon_exists(file, state))
		return null
	var/icon/sprite = icon(file, state, SOUTH, 1)
	var/key = "[generate_asset_name(sprite)].png"
	if(!SSassets.cache[key])
		SSassets.transport.register_asset(key, sprite)
	assets |= key
	return SSassets.transport.get_asset_url(key)

/datum/class_catalog/proc/describe_outfit(list/rows, list/assets, label)
	var/list/groups = list()
	add_source_rows(groups, assets, rows)
	return list("label" = label, "groups" = groups)

/datum/class_catalog/proc/add_item(list/groups, list/assets, section, slot, obj/item/path, quantity = 1, list/ancestors)
	if(!ispath(path, /obj/item))
		return
	if(!items[path])
		var/list/sprites = list()
		var/list/lines = list(initial(path.desc))
		if(initial(path.force))
			lines += "Force [initial(path.force)]"
		if(initial(path.force_wielded))
			lines += "Wielded [initial(path.force_wielded)]"
		if(initial(path.armor_penetration))
			lines += "Penetration [initial(path.armor_penetration)]"
		if(initial(path.block_chance))
			lines += "Block [initial(path.block_chance)]%"
		if(initial(path.body_parts_covered))
			lines += "Covers [jointext(cover_flags2body_zones(initial(path.body_parts_covered)), ", ")]"
			lines += "Integrity [initial(path.max_integrity)]"
		var/datum/armor/armor = GLOB.armor_by_type[get_initial_armor_type(path)]
		if(armor && armor.type != /datum/armor/none)
			var/list/ratings = armor.get_rating_list()
			for(var/rating in ratings)
				if(ratings[rating])
					lines += "[capitalize(rating)] [ratings[rating]]"
		if(ispath(path, /obj/item/storage))
			var/obj/item/storage/bag = path
			var/datum/component/storage/storage = initial(bag.component_type)
			if(ispath(storage, /datum/component/storage) && initial(storage.max_items) < 1000)
				lines += "Capacity [initial(storage.max_items)] items"
		if(ispath(path, /obj/item/reagent_containers/food/snacks))
			var/obj/item/reagent_containers/food/snacks/food = path
			lines += "[initial(food.bitesize)] bites · Nutrition [initial(food.nutrition)]"
		if(ispath(path, /obj/item/reagent_containers/glass))
			lines += codex_liquid(path)
		items[path] = list("desc" = jointext(lines, " · "), "sprite" = codex_sprite(sprites, initial(path.icon), initial(path.icon_state)), "assets" = sprites)
	var/list/card = items[path]
	assets |= card["assets"]
	codex_fact(groups, section, initial(path.name), replacetext(slot, "_", " "), card["desc"], card["sprite"], "item", quantity)

	if(!ispath(path, /obj/item/storage) || (path in ancestors))
		return
	var/list/nested = SSclass_codex.open_container(path)["contents"]
	var/list/branch = ancestors?.Copy() || list()
	branch += path
	for(var/child in nested)
		add_item(groups, assets, "Inside [initial(path.name)]", slot, child, nested[child], branch)

/proc/codex_liquid(obj/item/reagent_containers/glass/path)
	var/capacity = initial(path.volume)
	// Null when every copy comes with something different.
	var/list/recipe = SSclass_codex.open_container(path)["reagents"]
	if(islist(recipe) && !length(recipe))
		return "Empty · Capacity [capacity]u"
	if(ispath(path, /obj/item/reagent_containers/glass/bottle))
		var/obj/item/reagent_containers/glass/bottle/bottle = path
		if(initial(bottle.disguised_reagent))
			return "Contents concealed · Capacity [capacity]u"
	if(!(initial(path.reagent_flags) & TRANSPARENT))
		return "Contents concealed · Capacity [capacity]u"
	if(isnull(recipe))
		return "Contents unknown · Capacity [capacity]u"
	var/total = 0
	var/list/components = list()
	for(var/datum/reagent/reagent as anything in recipe)
		total += recipe[reagent]
		components += "[initial(reagent.name)] [recipe[reagent]]u — [initial(reagent.description)]"
	return "[total] / [capacity]u · [jointext(components, " · ")]"
