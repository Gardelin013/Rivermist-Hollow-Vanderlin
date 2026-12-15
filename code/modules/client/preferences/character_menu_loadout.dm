/// Native Loadout tab for the TGUI character creation menu.
/// Data procs here; action dispatch lives in character_setup_handle_loadout_link (same file).

/datum/preferences/proc/get_base_points()
	return 10

/datum/preferences/proc/get_loadout_points_spent()
	var/spent = 0
	for(var/datum/loadout_item/item as anything in loadout_picks)
		if(item?.point_cost)
			spent += item.point_cost
	return spent

/datum/preferences/proc/get_remaining_points()
	return get_base_points() - get_loadout_points_spent()

/// Empties one loadout slot with its custom name, description and dye.
/datum/preferences/proc/clear_loadout_slot(slot)
	loadout_picks[slot] = null
	loadout_names[slot] = null
	loadout_descs[slot] = null
	loadout_hexes[slot] = null

/datum/preferences/proc/clear_loadout()
	for(var/slot in 1 to LOADOUT_SLOT_COUNT)
		clear_loadout_slot(slot)

/// Lowest empty loadout slot number, or null when every slot is taken.
/datum/preferences/proc/first_empty_loadout_slot()
	for(var/slot in 1 to LOADOUT_SLOT_COUNT)
		if(!loadout_picks[slot])
			return slot
	return null

/datum/preferences/proc/try_select_loadout_item(mob/user, item_type, slot)
	if(!user?.client)
		return FALSE
	return select_loadout_item(user, item_type, slot)

/// Puts a loadout item in a slot, or in the first empty slot when slot is null.
/datum/preferences/proc/select_loadout_item(mob/user, item_type, slot)
	if(!ispath(item_type, /datum/loadout_item))
		return FALSE
	if(isnull(slot))
		slot = first_empty_loadout_slot()
		if(!slot)
			to_chat(user, span_warning("All [LOADOUT_SLOT_COUNT] loadout slots are full. Remove an item to add another."))
			return FALSE
	if(!isnum(slot) || slot < 1 || slot > LOADOUT_SLOT_COUNT)
		return FALSE
	var/datum/loadout_item/item = new item_type
	var/refusal = loadout_pick_refusal(user, item, slot)
	if(refusal)
		to_chat(user, span_warning(refusal))
		qdel(item)
		return FALSE
	loadout_picks[slot] = item
	to_chat(user, span_notice("Selected [item.name] for slot [slot]."))
	return TRUE

/// Why an item may not go in a slot, or null when it may. Free items need only the slot.
/datum/preferences/proc/loadout_pick_refusal(mob/user, datum/loadout_item/item, slot)
	if(!item.nobility_check(user))
		return "[item.name] is not available for your character."
	var/spent_points = 0
	for(var/other_slot in 1 to LOADOUT_SLOT_COUNT)
		if(other_slot == slot)
			continue
		var/datum/loadout_item/other_item = loadout_picks[other_slot]
		if(!other_item)
			continue
		if(other_item.type == item.type)
			return "[item.name] is already in slot [other_slot]."
		spent_points += other_item.point_cost
	var/total_points = get_base_points()
	if(item.point_cost > 0 && spent_points + item.point_cost > total_points)
		return "Not enough points! Need [item.point_cost], but only have [total_points - spent_points] remaining."
	return null

/// Slot numbers to drop, dearest first, until the point costs per slot fit the budget.
/proc/loadout_slots_over_points(list/costs, budget)
	. = list()
	var/excess = -budget
	for(var/cost in costs)
		excess += cost
	while(excess > 0)
		var/dearest_slot = 0
		for(var/slot in 1 to length(costs))
			if(costs[slot] > 0 && !(slot in .) && (!dearest_slot || costs[slot] >= costs[dearest_slot]))
				dearest_slot = slot
		if(!dearest_slot)
			return
		. += dearest_slot
		excess -= costs[dearest_slot]

/// Takes the dearest items out until the loadout fits its points. Returns the names taken out.
/datum/preferences/proc/trim_loadout_to_points()
	. = list()
	var/list/costs = list()
	for(var/datum/loadout_item/item as anything in loadout_picks)
		costs += item ? item.point_cost : 0
	for(var/slot in loadout_slots_over_points(costs, get_base_points()))
		var/datum/loadout_item/dropped = loadout_picks[slot]
		. += dropped.name
		clear_loadout_slot(slot)

/// Tells the player which loadout items were taken out for going over the points.
/datum/preferences/proc/announce_loadout_trim(target, list/dropped)
	if(target && length(dropped))
		to_chat(target, span_warning("The loadout was over its [get_base_points()] points, so the dearest items were taken out: [english_list(dropped)]."))

/// Presets keep one key per slot, so older ten-slot presets load into slots 1 to 10.
/datum/preferences/proc/save_preset(preset_slot)
	if(preset_slot < 1 || preset_slot > 3)
		return FALSE
	var/list/preset = list()
	for(var/slot in 1 to LOADOUT_SLOT_COUNT)
		var/datum/loadout_item/item = loadout_picks[slot]
		preset["loadout[slot]"] = item?.type
		preset["loadout_[slot]_name"] = loadout_names[slot]
		preset["loadout_[slot]_desc"] = loadout_descs[slot]
		preset["loadout_[slot]_hex"] = loadout_hexes[slot]
	vars["loadout_preset_[preset_slot]"] = preset
	return TRUE

/datum/preferences/proc/load_preset(preset_slot, mob/user)
	if(preset_slot < 1 || preset_slot > 3)
		return FALSE

	var/list/preset = vars["loadout_preset_[preset_slot]"]
	if(!preset || !istype(preset, /list) || !preset.len)
		return FALSE

	// string_to_typepath() takes both type paths and JSON-decoded strings.
	for(var/slot in 1 to LOADOUT_SLOT_COUNT)
		var/loadout_type = string_to_typepath(preset["loadout[slot]"])
		loadout_picks[slot] = ispath(loadout_type, /datum/loadout_item) ? new loadout_type() : null
		loadout_names[slot] = preset["loadout_[slot]_name"]
		loadout_descs[slot] = preset["loadout_[slot]_desc"]
		loadout_hexes[slot] = preset["loadout_[slot]_hex"]
	announce_loadout_trim(user || parent, trim_loadout_to_points())
	return TRUE

/datum/preferences/proc/clear_preset(preset_slot)
	if(preset_slot < 1 || preset_slot > 3)
		return FALSE

	vars["loadout_preset_[preset_slot]"] = null
	return TRUE

/datum/preferences/proc/get_preset_summary(preset_slot)
	if(preset_slot < 1 || preset_slot > 3)
		return "Invalid Slot"

	var/list/preset = vars["loadout_preset_[preset_slot]"]
	if(!preset || !preset.len)
		return "Empty"

	var/summary = ""
	var/loadout_count = 0
	for(var/slot in 1 to LOADOUT_SLOT_COUNT)
		if(ispath(string_to_typepath(preset["loadout[slot]"]), /datum/loadout_item))
			loadout_count++
	if(loadout_count > 0)
		summary += " | [loadout_count] item[loadout_count > 1 ? "s" : ""]"

	return summary

/// Catalog fields that stay fixed for the round, keyed by loadout item; empty until the spritesheet is ready.
GLOBAL_LIST_EMPTY(loadout_catalog_fields)

/proc/get_loadout_catalog_fields()
	if(length(GLOB.loadout_catalog_fields))
		return GLOB.loadout_catalog_fields
	var/datum/asset/spritesheet/spritesheet = get_asset_datum(/datum/asset/spritesheet/loadout_items)
	var/list/fields_by_item = list()
	for(var/datum/loadout_item/item as anything in GLOB.loadout_items)
		var/obj/item/item_type = item.item_path
		if(!item_type)
			continue
		fields_by_item[item] = list(
			"name" = item.name,
			"desc" = initial(item_type.desc) || item.description,
			"point_cost" = item.point_cost,
			"typepath" = "[item.type]",
			"icon" = spritesheet.icon_class_name(sanitize_css_class_name("loadout_item_[REF(item)]")),
		)
	// A spritesheet still loading has no class names yet, so build again next time.
	if(spritesheet.fully_generated)
		GLOB.loadout_catalog_fields = fields_by_item
	return fields_by_item

/datum/preferences/proc/character_setup_loadout_static(mob/user)
	var/list/catalog = list()
	var/list/fields_by_item = get_loadout_catalog_fields()
	for(var/datum/loadout_item/item as anything in fields_by_item)
		var/list/fields = fields_by_item[item]
		var/list/entry = fields.Copy()
		entry["nobility_locked"] = !item.nobility_check(user)
		UNTYPED_LIST_ADD(catalog, entry)
	return catalog

/datum/preferences/proc/character_setup_loadout_slots_data()
	var/list/slots = list()
	for(var/slot_number in 1 to LOADOUT_SLOT_COUNT)
		var/datum/loadout_item/item = loadout_picks[slot_number]
		UNTYPED_LIST_ADD(slots, list(
			"slot" = slot_number,
			"item_name" = item ? item.name : null,
			"typepath" = item ? "[item.type]" : null,
			"point_cost" = item ? item.point_cost : 0,
			"custom_name" = loadout_names[slot_number],
			"custom_desc" = loadout_descs[slot_number],
			"custom_hex" = loadout_hexes[slot_number],
		))
	return slots

/datum/preferences/proc/character_setup_loadout_points_data()
	var/total = get_base_points()
	var/spent = get_loadout_points_spent()
	return list("total" = total, "spent" = spent, "remaining" = total - spent)

/datum/preferences/proc/character_setup_loadout_presets_data()
	var/list/presets = list()
	for(var/preset_slot in 1 to 3)
		UNTYPED_LIST_ADD(presets, list(
			"slot" = preset_slot,
			"summary" = get_preset_summary(preset_slot),
		))
	return presets

/// Stores the hex for a named dye choice ("None" clears). Returns TRUE on success.
/// The "Custom" list entry carries the CUSTOM_RGB sentinel, not a hex — callers
/// must route that through the interactive color picker instead.
/datum/preferences/proc/character_setup_apply_loadout_color(slot, choice)
	if(!isnum(slot) || slot < 1 || slot > LOADOUT_SLOT_COUNT)
		return FALSE
	if(choice == "None")
		loadout_hexes[slot] = null
		return TRUE
	var/hex = GLOB.colorlist[choice]
	if(!hex || hex == "CUSTOM_RGB")
		return FALSE
	loadout_hexes[slot] = hex
	return TRUE

/// Dispatch for the Loadout tab (href preference "character_setup_loadout").
/// Tasks: select (slot optional), clear, rename, describe, color (slot 1 to LOADOUT_SLOT_COUNT),
///        preset_save/preset_load/preset_clear (slot 1-3).
/datum/preferences/proc/character_setup_handle_loadout_link(mob/user, list/href_list)
	var/task = href_list["task"]

	if(task == "preset_save" || task == "preset_load" || task == "preset_clear")
		// tgui params arrive as JSON numbers; stringify before text2num (same as the "tab" handler)
		var/preset_slot = text2num("[href_list["slot"]]")
		if(!preset_slot || preset_slot < 1 || preset_slot > 3)
			return TRUE
		switch(task)
			if("preset_save")
				if(save_preset(preset_slot))
					save_character()
					to_chat(user, span_notice("Saved current setup to Preset [preset_slot]!"))
			if("preset_load")
				if(load_preset(preset_slot, user))
					save_character()
					to_chat(user, span_notice("Loaded Preset [preset_slot]!"))
				else
					to_chat(user, span_warning("Preset [preset_slot] is empty or invalid."))
			if("preset_clear")
				if(clear_preset(preset_slot))
					save_character()
					to_chat(user, span_notice("Cleared Preset [preset_slot]."))
		update_menu_data(user)
		return TRUE

	var/slot = text2num("[href_list["slot"]]")
	if(task == "select")
		// Without a slot the item goes to the first empty one, or the player hears that all are full.
		var/item_type = text2path(href_list["typepath"])
		if(ispath(item_type, /datum/loadout_item))
			try_select_loadout_item(user, item_type, slot)
		update_menu_data(user)
		return TRUE

	if(!slot || slot < 1 || slot > LOADOUT_SLOT_COUNT)
		return TRUE

	switch(task)
		if("clear")
			clear_loadout_slot(slot)
		if("rename")
			if(!loadout_picks[slot])
				return TRUE
			var/new_name = browser_input_text(user, "Enter a custom name for this item (leave blank to use default):", "Rename Item", loadout_names[slot], MAX_NAME_LEN, multiline = TRUE)
			if(!isnull(new_name))
				loadout_names[slot] = new_name
		if("describe")
			if(!loadout_picks[slot])
				return TRUE
			var/new_desc = browser_input_text(user, "Enter a custom description for this item (leave blank to use default):", "Describe Item", loadout_descs[slot], max_length = 500, multiline = TRUE)
			if(!isnull(new_desc))
				loadout_descs[slot] = new_desc
		if("color")
			if(!loadout_picks[slot])
				return TRUE
			var/list/color_choices = list("None")
			for(var/color_name in GLOB.colorlist)
				color_choices += color_name
			var/new_color = browser_input_list(user, "Choose a color for this item:", "Item Color", color_choices, loadout_hexes[slot])
			if(!new_color)
				return TRUE
			if(GLOB.colorlist[new_color] == "CUSTOM_RGB")
				var/current_color = loadout_hexes[slot] || "#FFFFFF"
				var/newer_color = tgui_color_picker(user, "Select color:", "Custom Color", sanitize_hexcolor(current_color, 6, TRUE, "#ffffff"))
				if(newer_color)
					loadout_hexes[slot] = sanitize_hexcolor(newer_color, include_crunch = 1)
			else
				character_setup_apply_loadout_color(slot, new_color)

	update_menu_data(user)
	return TRUE
