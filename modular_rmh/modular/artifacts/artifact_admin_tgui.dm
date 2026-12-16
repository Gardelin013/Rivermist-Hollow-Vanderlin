/client/proc/open_artifact_constructor()
	set name = "Artifact Constructor"
	set category = "Admin.Events"
	set popup_menu = FALSE
	set desc = "Configure an artifact on an existing item or spawn one from a preset."

	if(!check_rights_for(src, R_ADMIN) || !mob)
		return
	var/datum/artifact_constructor/constructor = new(src, mob.get_active_held_item())
	constructor.ui_interact(mob)

/datum/artifact_constructor
	var/owner_ckey
	var/datum/weakref/target_ref
	var/item_type = /obj/item/toy
	var/rarity = ARTIFACT_RARITY_COMMON
	var/pools = ARTIFACT_POOL_STANDARD
	var/mask = ARTIFACT_MASK_NONE
	var/tint
	var/list/effects = list()
	var/list/debuffs = list()
	var/list/settings
	var/status
	var/error = FALSE
	var/datum/artifact_visual_pulse/visual_preview

/datum/artifact_constructor/New(client/admin, obj/item/selected)
	. = ..()
	owner_ckey = admin.ckey
	settings = artifact_settings()
	load_artifact_presets()
	if(!QDELETED(selected))
		select_item(selected)
	if(!length(effects))
		randomize(admin.mob)

/datum/artifact_constructor/Destroy()
	SStgui.close_uis(src)
	QDEL_NULL(visual_preview)
	target_ref = null
	return ..()

/datum/artifact_constructor/proc/can_access(mob/user)
	return user?.client && user.ckey == owner_ckey && check_rights_for(user.client, R_ADMIN)

/datum/artifact_constructor/ui_state(mob/user)
	return GLOB.always_state

/datum/artifact_constructor/ui_status(mob/user, datum/ui_state/state)
	return can_access(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/artifact_constructor/ui_interact(mob/user, datum/tgui/ui)
	if(!can_access(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ArtifactConstructor", artifact_localize(user, "Конструктор артефактов", "Artifact Constructor"))
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/artifact_constructor/ui_close(mob/user)
	. = ..()
	if(!QDELETED(src))
		qdel(src)

/datum/artifact_constructor/ui_static_data(mob/user)
	if(!can_access(user))
		return list()
	var/list/effect_data = list()
	var/list/debuff_data = list()
	for(var/datum/artifact_effect/effect as anything in artifact_effect_catalog())
		effect_data += list(artifact_catalog_option(effect, user))
	for(var/datum/artifact_debuff/debuff as anything in artifact_effect_catalog(TRUE))
		debuff_data += list(artifact_catalog_option(debuff, user))
	return list(
		"language" = get_preferred_ui_language(user),
		"effectCatalog" = effect_data,
		"resonances" = resonance_catalog(user),
		"finishPreviews" = artifact_finish_previews(),
		"debuffCatalog" = debuff_data,
		"storyEffect" = "[/datum/artifact_effect/story]",
		"morphEffect" = "[/datum/artifact_effect/erp_gender_morph]",
		"whisperEffect" = "[/datum/artifact_effect/erp/whisper]",
		"growthEffects" = list("[/datum/artifact_effect/erp/body/breasts]", "[/datum/artifact_effect/erp/body/belly]", "[/datum/artifact_effect/erp/body/butt]"),
		"heightEffect" = "[/datum/artifact_effect/erp/body/tall]",
		"heightLimits" = list(ARTIFACT_MIN_HEIGHT, ARTIFACT_MAX_HEIGHT),
		"growthLimit" = ARTIFACT_MAX_BREASTS_SIZE,
		"organLimits" = list("chest" = list(MIN_BREASTS_SIZE, ARTIFACT_MAX_BREASTS_SIZE), "belly" = list(MIN_BELLY_SIZE, ARTIFACT_MAX_BELLY_SIZE), "butt" = list(MIN_BUTT_SIZE, ARTIFACT_MAX_BUTT_SIZE)),
	)

/proc/artifact_catalog_option(datum/artifact_effect/entry, mob/user)
	var/tag = replacetext(replacetext("[entry]", "/datum/artifact_effect/", ""), "/datum/artifact_debuff/", "")
	return list(
		"id" = "[entry]",
		"name" = artifact_localize(user, initial(entry.name), initial(entry.name_en) || initial(entry.name)),
		"alternateName" = artifact_localize(user, initial(entry.name_en), initial(entry.name)),
		"desc" = artifact_localize(user, initial(entry.desc), initial(entry.desc_en) || initial(entry.desc)),
		"trigger" = artifact_event_description(initial(entry.events), user),
		"tag" = tag,
		"pool" = initial(entry.pool_flag),
		"categories" = initial(entry.allowed_categories),
	)

/datum/artifact_constructor/ui_data(mob/user)
	if(!can_access(user))
		return list()
	var/obj/item/item = target_ref?.resolve()
	var/list/saved = list()
	for(var/preset_name in GLOB.artifact_saved_presets)
		var/list/design = GLOB.artifact_saved_presets[preset_name]
		saved += list(list(
			"name" = preset_name,
			"itemType" = "[design["item_type"]]",
			"rarity" = design["rarity"],
			"canApply" = item && artifact_valid_selection(item.type, design["rarity"], design["pool_flags"], design["effects"], design["debuffs"]),
		))
	var/list/data = artifact_serialize_design(current_design())
	data["category"] = artifact_item_category(item_type)
	data["targetName"] = item?.name
	data["targetType"] = item ? "[item.type]" : null
	data["canApply"] = item && artifact_valid_selection(item.type, rarity, pools, effects, debuffs)
	data["canSpawn"] = check_rights_for(user.client, R_SPAWN)
	data["valid"] = artifact_valid_selection(item_type, rarity, pools, effects, debuffs)
	data["presets"] = saved
	data["presetsReadable"] = GLOB.artifact_presets_readable
	data["craftingEnabled"] = GLOB.artifact_crafting_enabled
	data["lootEnabled"] = GLOB.artifact_loot_enabled
	data["lootChance"] = GLOB.artifact_loot_chance
	data["cooldownLimits"] = list(ARTIFACT_MIN_ACTIVATION_SECONDS, artifact_cooldown_ceiling(rarity))
	data["rollCeiling"] = artifact_roll_ceiling(rarity)
	data["effectNumbers"] = number_controls(user)
	var/datum/artifact_effect/theme = length(effects) ? effects[1] : null
	var/datum/artifact_effect/activation_theme = get_activation_theme()
	data["autoResonance"] = artifact_resonance_id(effects, "auto")
	data["autoMask"] = artifact_resolve_mask(ARTIFACT_MASK_AUTO, theme ? initial(theme.pool_flag) : pools, theme ? initial(theme.mask_hint) : null)
	data["autoActivation"] = artifact_resolve_activation(ARTIFACT_ACT_AUTO, activation_theme ? initial(activation_theme.pool_flag) : pools, activation_theme ? initial(activation_theme.activation_hint) : null)
	data["status"] = status
	data["error"] = error
	return data

/datum/artifact_constructor/proc/number_controls(mob/user)
	var/list/results = list()
	var/list/catalog = artifact_parameter_catalog()
	var/list/all_numbers = settings["effect_numbers"]
	for(var/datum/artifact_effect/entry as anything in effects + debuffs)
		var/list/fields = artifact_parameter_fields(entry)
		if(!length(fields))
			continue
		var/id = "[entry]"
		var/list/current = all_numbers[id]
		var/list/controls = list()
		for(var/field in fields)
			var/list/info = catalog[field]
			controls += list(list("id" = field, "label" = artifact_localize(user, info[2], info[1]), "min" = artifact_parameter_min(info), "max" = info[3], "rollMax" = artifact_field_ceiling(entry, field, rarity, info[3]), "value" = current?[field]))
		results += list(list("id" = id, "name" = artifact_localize(user, initial(entry.name), initial(entry.name_en) || initial(entry.name)), "fields" = controls))
	return results

/datum/artifact_constructor/proc/current_design()
	return artifact_make_design(item_type, rarity, pools, mask, tint, effects, debuffs, settings)

/datum/artifact_constructor/proc/load_design(list/design)
	item_type = design["item_type"]
	rarity = design["rarity"]
	pools = design["pool_flags"]
	mask = design["visual_mask"]
	tint = design["mask_color"]
	var/list/saved_effects = design["effects"]
	var/list/saved_debuffs = design["debuffs"]
	effects = saved_effects.Copy()
	debuffs = saved_debuffs.Copy()
	settings = artifact_settings(design["settings"], rarity)
	// The editor owns its nested lists, even when a preset was loaded from the shared cache.
	settings["effect_numbers"] = artifact_prepare_numbers(effects, debuffs, settings["effect_numbers"])

/datum/artifact_constructor/proc/select_item(obj/item/item)
	QDEL_NULL(visual_preview)
	target_ref = WEAKREF(item)
	var/datum/component/artifact/artifact = item.GetComponent(/datum/component/artifact)
	if(artifact)
		load_design(artifact.export_design())
	else
		item_type = item.type
		prune_selection()

/datum/artifact_constructor/proc/prune_selection()
	effects &= artifact_available_effects(item_type, pools)
	debuffs &= artifact_available_debuffs(item_type, pools)
	if(length(effects) > rarity)
		effects.Cut(rarity + 1)
	if(length(debuffs) > rarity)
		debuffs.Cut(rarity + 1)
	check_resonance()

/datum/artifact_constructor/proc/set_status(message, failed = FALSE)
	status = message
	error = failed
	return TRUE

/datum/artifact_constructor/proc/randomize(mob/user)
	var/list/rolled = artifact_roll_effects(item_type, rarity, pools, settings["stability"])
	if(!rolled)
		return set_status(artifact_localize(user, "В выбранных пулах нет совместимых свойств.", "There are no compatible effects in the selected pools."), TRUE)
	effects = rolled["effects"]
	debuffs = rolled["debuffs"]
	check_resonance()
	settings["effect_numbers"] = artifact_prepare_numbers(effects, debuffs, null, rarity)
	return set_status(artifact_localize(user, "Свойства и побочные эффекты выбраны случайно.", "Effects and distortions were rolled."))

/datum/artifact_constructor/proc/legacy_parameter_summary(mob/user, list/design)
	var/list/catalog = artifact_parameter_catalog()
	var/list/lines = list()
	var/list/review = design["review_fields"]
	for(var/datum/artifact_effect/entry as anything in review)
		var/list/values = design["settings"]["effect_numbers"]["[entry]"]
		var/list/old_labels = list()
		var/list/new_labels = list()
		for(var/field in values)
			var/list/info = catalog[field]
			old_labels += "[artifact_localize(user, info[2], info[1])] [values[field]]"
		for(var/field in review[entry])
			var/list/info = catalog[field]
			new_labels += artifact_localize(user, info[2], info[1])
		var/label = artifact_localize(user, initial(entry.name), initial(entry.name_en))
		lines += "[label] — [jointext(old_labels, ", ")] → [jointext(new_labels, ", ")]"
	return jointext(lines, "\n")

/datum/artifact_constructor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	if(!can_access(user))
		return FALSE
	status = null
	error = FALSE

	switch(action)
		if("use_held")
			var/obj/item/held = user.get_active_held_item()
			if(QDELETED(held))
				return set_status(artifact_localize(user, "Активная рука пуста.", "Your active hand is empty."), TRUE)
			select_item(held)
			return TRUE
		if("choose_target")
			var/list/nearby = list()
			for(var/obj/item/item in view(2, user))
				if(isturf(item.loc))
					nearby["[item.name] №[length(nearby) + 1]"] = item
			if(!length(nearby))
				return set_status(artifact_localize(user, "В двух клетках от вас нет предметов на земле.", "There are no items on the ground within two tiles."), TRUE)
			var/choice = tgui_input_list(user, artifact_localize(user, "Выберите предмет рядом", "Choose a nearby item"), artifact_localize(user, "Цель артефакта", "Artifact Target"), nearby)
			if(QDELETED(src) || !can_access(user))
				return FALSE
			var/obj/item/selected = nearby[choice]
			if(QDELETED(selected) || !isturf(selected.loc) || !(selected in view(2, user)))
				return FALSE
			select_item(selected)
			return TRUE
		if("set_type")
			var/path_text = artifact_limited_text(params["value"], 512)
			var/path = text2path(path_text)
			if(!ispath(path, /obj/item))
				return set_status(artifact_localize(user, "Введите существующий путь /obj/item/…", "Enter an existing /obj/item/… path."), TRUE)
			item_type = path
			prune_selection()
			return TRUE
		if("set_rarity")
			rarity = artifact_number(params["value"], rarity, ARTIFACT_RARITY_COMMON, ARTIFACT_RARITY_LEGENDARY)
			settings = artifact_settings(settings, rarity)
			prune_selection()
			return TRUE
		if("set_mask")
			mask = artifact_normalize_mask(params["value"])
			return TRUE
		if("roll_mask")
			mask = artifact_roll_mask()
			return TRUE
		if("preview_mask")
			return preview_mask(user)
		if("choose_resonance")
			return choose_resonance(user, params["id"])
		if("preview_resonance")
			return preview_resonance(user, params["id"])
		if("preview_activation")
			return preview_activation(user)
		if("set_color")
			var/color = artifact_color(params["value"])
			if(!color && params["value"] != "")
				return set_status(artifact_localize(user, "Цвет должен быть в формате #RRGGBB.", "Enter the color as #RRGGBB."), TRUE)
			tint = color
			return TRUE
		if("toggle_pool")
			var/pool = artifact_number(params["pool"], 0, 0, ARTIFACT_POOL_ALL)
			if(!(pool in list(ARTIFACT_POOL_COMBAT, ARTIFACT_POOL_UTILITY, ARTIFACT_POOL_CHAOS, ARTIFACT_POOL_ERP)))
				return FALSE
			pools ^= pool
			prune_selection()
			return TRUE
		if("set_setting")
			var/key = params["key"]
			if(!istext(key) || !(key in list("story_text", "whisper_word", "chest_size", "belly_size", "butt_size", "growth", "height", "activation_style", "spell_visibility", "cooldown_seconds", "resonance_ru", "resonance_en")))
				return FALSE
			settings[key] = params["value"]
			settings = artifact_settings(settings, rarity)
			return TRUE
		if("set_effect_number")
			var/id = params["id"]
			var/field = params["field"]
			if(!istext(id) || !istext(field))
				return FALSE
			var/datum/artifact_effect/entry = text2path(id)
			if(!(entry in effects) && !(entry in debuffs))
				return FALSE
			var/list/fields = artifact_parameter_fields(entry)
			if(!(field in fields))
				return FALSE
			var/list/all_numbers = settings["effect_numbers"]
			var/list/values = all_numbers[id] || list()
			var/list/catalog = artifact_parameter_catalog()
			var/amount = artifact_parameter_value(catalog[field], params["value"])
			if(isnull(amount))
				values -= field
			else
				values[field] = amount
			all_numbers[id] = values
			return TRUE
		if("roll_effect_numbers")
			settings["effect_numbers"] = artifact_prepare_numbers(effects, debuffs, null, rarity)
			return TRUE
		if("add_effect", "remove_effect")
			return edit_selection(action == "add_effect", effects, artifact_available_effects(item_type, pools), params["id"])
		if("add_debuff", "remove_debuff")
			return edit_selection(action == "add_debuff", debuffs, artifact_available_debuffs(item_type, pools), params["id"])
		if("randomize")
			return randomize(user)
		if("set_crafting")
			var/enabled = artifact_number(params["enabled"], null, 0, 1)
			if(isnull(enabled))
				return FALSE
			GLOB.artifact_crafting_enabled = enabled
			log_admin("[key_name(user)] set artifact crafting to [GLOB.artifact_crafting_enabled].")
			return TRUE
		if("set_loot")
			var/enabled = artifact_number(params["enabled"], null, 0, 1)
			if(isnull(enabled))
				return FALSE
			GLOB.artifact_loot_enabled = enabled
			log_admin("[key_name(user)] set artifact loot to [GLOB.artifact_loot_enabled].")
			return TRUE
		if("set_loot_chance")
			var/value = text2num(replacetext("[params["value"]]", ",", "."))
			if(!isnum(value))
				return FALSE
			GLOB.artifact_loot_chance = clamp(round(value, 0.01), 0.5, 1.5)
			log_admin("[key_name(user)] set artifact loot chance to [GLOB.artifact_loot_chance]%.")
			return TRUE
		if("save_preset")
			var/preset_name = artifact_preset_name(params["name"])
			var/list/design = current_design()
			var/list/existing = GLOB.artifact_saved_presets[preset_name]
			if(existing?["review_fields"])
				var/overwrite = artifact_localize(user, "Заменить", "Replace")
				var/warning = artifact_localize(user, "Старые параметры будут заменены текущими. Для сохранения обеих версий задайте другое имя.", "Current settings will replace the old values. Use a different name to keep both versions.")
				var/choice = tgui_alert(user, "[warning]\n[legacy_parameter_summary(user, existing)]", preset_name, list(artifact_localize(user, "Отмена", "Cancel"), overwrite))
				if(QDELETED(src) || !can_access(user) || choice != overwrite || GLOB.artifact_saved_presets[preset_name] != existing)
					return FALSE
			if(!save_artifact_preset(preset_name, design))
				return set_status(artifact_localize(user, "Не удалось сохранить пресет. Проверьте имя, число свойств и файл пресетов.", "Could not save the preset. Check its name, effect count and the preset file."), TRUE)
			log_admin("[key_name(user)] saved artifact preset [preset_name].")
			return set_status(artifact_localize(user, "Пресет «[preset_name]» сохранён.", "Preset “[preset_name]” saved."))
		if("load_preset", "delete_preset", "apply_preset", "spawn_preset")
			var/preset_name = artifact_preset_name(params["name"])
			var/list/design = GLOB.artifact_saved_presets[preset_name]
			if(!design)
				return set_status(artifact_localize(user, "Пресет больше недоступен.", "That preset is no longer available."), TRUE)
			if(design["review_fields"] && action != "delete_preset")
				var/manual = artifact_localize(user, "Настроить", "Edit")
				var/automatic = artifact_localize(user, "Автоподбор", "Auto")
				var/warning = artifact_localize(user, "Свойства изменились. Совместимые числа сохранятся. Задайте новые значения вручную или подберите их по редкости. Исходный пресет останется в файле.", "Properties changed. Compatible values stay. Edit the new settings or roll them by rarity. The stored preset stays unchanged.")
				var/summary = legacy_parameter_summary(user, design)
				var/datum/weakref/selected = target_ref
				var/choice = tgui_alert(user, "[warning]\n[summary]", preset_name, list(artifact_localize(user, "Отмена", "Cancel"), manual, automatic))
				if(QDELETED(src) || !can_access(user) || GLOB.artifact_saved_presets[preset_name] != design || selected != target_ref)
					return FALSE
				if(choice == manual)
					load_design(design)
					to_chat(user, span_notice(summary))
					return set_status(artifact_localize(user, "Проверьте новые числа в разделе «Детальная настройка». Предмет и файл не изменены.", "Review the new values in Detailed Settings. The item and file are unchanged."))
				if(choice != automatic)
					return FALSE
				design = design.Copy()
				var/list/options = artifact_settings(design["settings"])
				options["effect_numbers"] = artifact_prepare_numbers(design["effects"], design["debuffs"], options["effect_numbers"], design["rarity"])
				design["settings"] = options
				design -= "review_fields"
			if(action == "load_preset")
				load_design(design)
				return set_status(artifact_localize(user, "Пресет «[preset_name]» загружен.", "Preset “[preset_name]” loaded."))
			if(action == "delete_preset")
				if(!delete_artifact_preset(preset_name))
					return set_status(artifact_localize(user, "Удалить пресет из файла не удалось.", "Could not remove the preset from the file."), TRUE)
				log_admin("[key_name(user)] deleted artifact preset [preset_name].")
				return set_status(artifact_localize(user, "Пресет «[preset_name]» удалён.", "Preset “[preset_name]” deleted."))
			return apply_or_spawn(user, design, action == "spawn_preset")
		if("apply", "spawn")
			return apply_or_spawn(user, current_design(), action == "spawn")
	return FALSE

/datum/artifact_constructor/proc/edit_selection(adding, list/selection, list/eligible, raw_id)
	if(!istext(raw_id))
		return FALSE
	var/path = text2path(raw_id)
	if(!(path in eligible))
		return FALSE
	if(adding)
		if(length(selection) >= rarity || (path in selection))
			return FALSE
		selection += path
	else
		if(!(path in selection))
			return FALSE
		selection -= path
		check_resonance()
	return TRUE

/datum/artifact_constructor/proc/resonance_catalog(mob/user)
	var/static/list/thumbnails = list()
	var/list/result = list()
	var/list/pairs = artifact_resonances()
	for(var/id in pairs)
		var/datum/artifact_resonance/pair = pairs[id]
		var/state = pair.profile.icon_state
		if(!thumbnails[state])
			thumbnails[state] = icon2base64(icon(pair.profile.icon_file, state, SOUTH, 6))
		result += list(list(
			"id" = id,
			"icon" = thumbnails[state],
			"title" = pair.title(user),
			"color" = pair.color,
			"first" = "[pair.first]",
			"second" = "[pair.second]",
			"ru" = pair.line_ru,
			"en" = pair.line_en,
		))
	return result

/// A custom line belongs to one specific pair, even when the rest of the design changes.
/datum/artifact_constructor/proc/check_resonance()
	var/mode = settings["resonance"]
	if(mode != "auto" && mode != "none" && !artifact_resonance_id(effects, mode))
		set_resonance("auto")

/datum/artifact_constructor/proc/set_resonance(id)
	if(settings["resonance"] != id)
		settings["resonance_ru"] = ""
		settings["resonance_en"] = ""
		settings["resonance"] = id

/datum/artifact_constructor/proc/choose_resonance(mob/user, id)
	if(!istext(id))
		return FALSE
	if(id == "none" || id == "auto")
		set_resonance(id)
		return TRUE
	var/list/pairs = artifact_resonances()
	var/datum/artifact_resonance/pair = pairs[id]
	if(!pair)
		return FALSE
	var/list/proposed = effects | list(pair.first, pair.second)
	if(!artifact_valid_selection(item_type, rarity, pools, proposed, debuffs))
		return set_status(artifact_localize(user, "Проверьте основу, пулы и свободные места для обоих свойств.", "Check the item, pools and available slots for both properties."), TRUE)
	effects = proposed
	set_resonance(id)
	return set_status(artifact_localize(user, "Выбрано сочетание «[pair.title(user)]».", "Selected “[pair.title(user)]”."))

/datum/artifact_constructor/proc/preview_resonance(mob/user, id)
	if(!istext(id) || !user?.client)
		return FALSE
	var/list/pairs = artifact_resonances()
	var/datum/artifact_resonance/pair = pairs[id]
	if(!pair)
		return FALSE
	QDEL_NULL(visual_preview)
	visual_preview = new(user, pair.profile.lifetime)
	var/image/sample = visual_preview.make_image(pair.profile.icon_file, pair.profile.icon_state, 220)
	visual_preview.show_private(sample, list(user.client))
	return set_status(artifact_localize(user, "Только вы видите пробную анимацию. Свойства не применялись.", "Only you can see this preview. No properties were applied."))

/datum/artifact_constructor/proc/get_activation_theme()
	for(var/datum/artifact_effect/entry as anything in effects)
		if(initial(entry.events) & ARTIFACT_USE)
			return entry
	return length(effects) ? effects[1] : null

/datum/artifact_constructor/proc/preview_mask(mob/user)
	QDEL_NULL(visual_preview)
	var/obj/item/item = target_ref?.resolve()
	if(QDELETED(item) || !(item.loc == user || (isturf(item.loc) && (item in view(ARTIFACT_USE_RANGE, user)))))
		return set_status(artifact_localize(user, "Выберите предмет из руки или рядом для просмотра маски.", "Choose a held or nearby item to preview the mask."), TRUE)
	var/datum/artifact_effect/theme = length(effects) ? effects[1] : null
	var/mode = artifact_resolve_mask(mask, theme ? initial(theme.pool_flag) : pools, theme ? initial(theme.mask_hint) : null)
	var/ink = tint || (theme ? initial(theme.effect_color) : "#FFFFFF")
	var/image/sample = image(loc = item)
	sample.appearance = item.appearance
	sample.override = TRUE
	sample.filters = null
	var/list/filter_data = artifact_mask_filter(mode, ink, TRUE, item.icon, tint)
	if(filter_data)
		sample.filters = list(filter(arglist(filter_data)))
	visual_preview = new(item, 3 SECONDS, null, item)
	visual_preview.show_private(sample, list(user.client))
	return set_status(artifact_localize(user, "Маска показана вам на три секунды.", "The mask is shown to you for three seconds."))

/datum/artifact_constructor/proc/preview_activation(mob/user)
	QDEL_NULL(visual_preview)
	var/datum/artifact_effect/theme = get_activation_theme()
	var/style = artifact_resolve_activation(settings["activation_style"], theme ? initial(theme.pool_flag) : pools, theme ? initial(theme.activation_hint) : null)
	var/list/pattern = artifact_activation_pattern(style)
	if(!pattern)
		return set_status(artifact_localize(user, "Анимация активации отключена.", "The activation animation is turned off."))
	var/obj/item/item = target_ref?.resolve()
	var/atom/anchor = user
	if(!QDELETED(item) && isturf(item.loc) && (item in view(ARTIFACT_USE_RANGE, user)))
		anchor = item
	visual_preview = new(anchor, pattern[3], null, item)
	var/image/sample = visual_preview.make_image(pattern[1], pattern[2], artifact_visual_intensity(TRUE))
	visual_preview.show_private(sample, list(user.client))
	return set_status(artifact_localize(user, "Анимация показана только вам.", "The animation is shown only to you."))

/datum/artifact_constructor/proc/apply_or_spawn(mob/user, list/design, spawn_item)
	if(spawn_item)
		if(!check_rights_for(user.client, R_SPAWN))
			return set_status(artifact_localize(user, "У вашей роли отсутствует право на создание предметов.", "Your admin role does not have permission to spawn items."), TRUE)
		var/obj/item/spawned = artifact_spawn_design(get_turf(user), design)
		if(!spawned)
			return set_status(artifact_localize(user, "Предмет не создан. Проверьте путь и выбранные эффекты.", "The item could not be spawned. Check its path and selected effects."), TRUE)
		target_ref = WEAKREF(spawned)
		log_admin("[key_name(user)] spawned artifact [spawned.type] at [AREACOORD(spawned)] with [design["rarity"]] effects.")
		message_admins("[key_name_admin(user)] spawned artifact [spawned] at [AREACOORD(spawned)].")
		return set_status(artifact_localize(user, "Создан предмет «[spawned.name]».", "Spawned “[spawned.name]”."))
	var/obj/item/selected = target_ref?.resolve()
	if(QDELETED(selected) || !artifact_apply_design(selected, design))
		return set_status(artifact_localize(user, "Выберите существующую цель с совместимыми эффектами.", "Choose an existing target compatible with the selected effects."), TRUE)
	log_admin("[key_name(user)] configured artifact [selected.type] at [AREACOORD(selected)] with [design["rarity"]] effects.")
	message_admins("[key_name_admin(user)] configured artifact [selected] at [AREACOORD(selected)].")
	return set_status(artifact_localize(user, "Свойства применены к предмету «[selected.name]».", "Applied the effects to “[selected.name]”."))
