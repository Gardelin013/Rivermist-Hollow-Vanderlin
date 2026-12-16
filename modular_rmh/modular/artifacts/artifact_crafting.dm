// Keep skill gates independent of the rarity tiers used to calculate yields.
/proc/artifact_blacksmithing(mob/living/user)
	if(QDELETED(user))
		return 0
	return GET_MOB_SKILL_VALUE(user, /datum/attribute/skill/craft/blacksmithing) || 0

/proc/artifact_engineering(mob/living/user)
	if(QDELETED(user))
		return 0
	return GET_MOB_SKILL_VALUE(user, /datum/attribute/skill/craft/engineering) || 0

/proc/artifact_gem_affinity(obj/item/gem/gem)
	if(istype(gem, /obj/item/gem/red) || istype(gem, /obj/item/gem/coral) || istype(gem, /obj/item/gem/onyxa) || istype(gem, /obj/item/gem/amber))
		return ARTIFACT_POOL_COMBAT
	if(istype(gem, /obj/item/gem/blue) || istype(gem, /obj/item/gem/green) || istype(gem, /obj/item/gem/diamond) || istype(gem, /obj/item/gem/jade) || istype(gem, /obj/item/gem/turq) || istype(gem, /obj/item/gem/oyster))
		return ARTIFACT_POOL_UTILITY
	if(istype(gem, /obj/item/gem/violet) || istype(gem, /obj/item/gem/amethyst) || istype(gem, /obj/item/gem/yellow) || istype(gem, /obj/item/gem/opal))
		return ARTIFACT_POOL_CHAOS
	return NONE

/proc/artifact_pool_label(mob/reader, pool)
	switch(pool)
		if(ARTIFACT_POOL_COMBAT)
			return artifact_localize(reader, "Боевой", "Combat")
		if(ARTIFACT_POOL_UTILITY)
			return artifact_localize(reader, "Прикладной", "Utility")
		if(ARTIFACT_POOL_CHAOS)
			return artifact_localize(reader, "Хаотический", "Chaos")
	return artifact_localize(reader, "Смешанный", "Balanced")

/proc/artifact_category_label(mob/reader, category)
	switch(category)
		if(ARTIFACT_CAT_WEAPON)
			return artifact_localize(reader, "Оружие", "Weapon")
		if(ARTIFACT_CAT_ARMOR)
			return artifact_localize(reader, "Броня", "Armor")
		if(ARTIFACT_CAT_JEWELRY)
			return artifact_localize(reader, "Украшение", "Jewelry")
		if(ARTIFACT_CAT_CLOTHING)
			return artifact_localize(reader, "Одежда", "Clothing")
		if(ARTIFACT_CAT_TOY)
			return artifact_localize(reader, "Игрушка", "Toy")
		if(ARTIFACT_CAT_MUNDANE)
			return artifact_localize(reader, "Предмет", "Item")
	return artifact_localize(reader, "Предмет", "Item")

/proc/artifact_school_pool(school)
	switch(school)
		if("/datum/artifact_effect/fire/", "/datum/artifact_effect/ice/", "/datum/artifact_effect/lightning/", "/datum/artifact_effect/blood/", "/datum/artifact_effect/bone/", "/datum/artifact_effect/edge/")
			return ARTIFACT_POOL_COMBAT
		if("/datum/artifact_effect/water/", "/datum/artifact_effect/wind/", "/datum/artifact_effect/light/", "/datum/artifact_effect/plant/", "/datum/artifact_effect/music/")
			return ARTIFACT_POOL_UTILITY
		if("/datum/artifact_effect/dark/", "/datum/artifact_effect/mirror/", "/datum/artifact_effect/mechanism/", "/datum/artifact_effect/arcane/", "/datum/artifact_effect/sweet/", "/datum/artifact_effect/code/")
			return ARTIFACT_POOL_CHAOS
	return NONE

/proc/artifact_can_assist(mob/living/user, obj/machinery/station, mob/living/helper)
	if(helper == user || !artifact_work_access(helper, station) || !helper.client || HAS_TRAIT(helper, TRAIT_INCAPACITATED))
		return FALSE
	return artifact_engineering(helper) >= ARTIFACT_EXTRACT_SKILL || artifact_forge_skill(helper) >= 4 || artifact_insight_skill(helper) >= 3

/proc/artifact_crafting_profile(mob/living/user, obj/machinery/station, obj/item/artifact_core/core, selected_pool, mob/living/helper)
	var/is_forge = istype(station, /obj/machinery/light/fueled/forge/legendary)
	var/blacksmithing = artifact_blacksmithing(user)
	var/is_smith = is_forge && HAS_TRAIT(user, TRAIT_MALUMFIRE)
	var/is_engineer = !is_forge && HAS_TRAIT(user, TRAIT_ENGINEERING_GOGGLES)
	var/equipped = is_smith || is_engineer
	var/affinity = selected_pool && selected_pool == core.affinity_pool
	var/base_chance = 75 + (affinity ? 10 : 0) + (equipped ? 5 : 0) + (helper ? 10 : 0)
	var/effective_stability = clamp(core.stability + (equipped ? 5 : 0) + (helper ? 10 : 0), 0, 100)
	var/effective_exhaust = max(0, core.exhaust - (equipped ? 5 : 0))
	var/floor_bonus = equipped ? 6 : 0
	var/roll_floor = clamp(round(artifact_roll_floor(core.rarity) * (1 + floor_bonus / 100)), ARTIFACT_MIN_ROLLED_NUMBER, artifact_roll_ceiling(core.rarity))
	return list(
		"creationChance" = min(effective_stability, equipped ? ARTIFACT_SPECIALIST_CAP : ARTIFACT_INFUSE_CAP),
		"directionChance" = min(95, base_chance),
		"blacksmithing" = blacksmithing,
		"requiredBlacksmithing" = ARTIFACT_INFUSE_SKILL,
		"canChooseTrigger" = blacksmithing >= ARTIFACT_INFUSE_SKILL,
		"effectiveStability" = effective_stability,
		"effectiveExhaust" = effective_exhaust,
		"debuffChance" = artifact_distortion_risk(core.rarity, effective_stability),
		"floorBonusPercent" = floor_bonus,
		"isSmith" = is_smith,
		"isEngineer" = is_engineer,
		"helperName" = helper?.name,
		"rollFloor" = roll_floor,
		"rollCeiling" = artifact_roll_ceiling(core.rarity),
		"cooldownMin" = ARTIFACT_MIN_ACTIVATION_SECONDS,
		"cooldownMax" = artifact_cooldown_ceiling(core.rarity),
	)

/// The same intersection drives the map, the server-side order check and the actual roll.
/proc/artifact_valid_direction(item_type, pool, event, school)
	if(!(pool in list(NONE, ARTIFACT_POOL_COMBAT, ARTIFACT_POOL_UTILITY, ARTIFACT_POOL_CHAOS)))
		return FALSE
	if(!(event in list(NONE, ARTIFACT_HIT, ARTIFACT_USE, ARTIFACT_HURT, ARTIFACT_WEAR)))
		return FALSE
	if(length(school) && (!pool || artifact_school_pool(school) != pool))
		return FALSE
	for(var/datum/artifact_effect/entry as anything in artifact_available_effects(item_type, ARTIFACT_POOL_STANDARD))
		if(artifact_direction_matches(entry, pool, event, school))
			return TRUE
	return FALSE

/proc/artifact_direction_preview(mob/living/user, obj/item/item, pool, event, school, chance)
	var/list/events = list()
	var/list/names = list()
	var/list/catalog = item ? artifact_available_effects(item.type, ARTIFACT_POOL_STANDARD) : list()
	var/directed = !!(pool || event || length(school))
	for(var/datum/artifact_effect/entry as anything in catalog)
		var/branch = artifact_effect_school(entry)
		var/group = artifact_school_pool(branch) || initial(entry.pool_flag)
		var/triggers = initial(entry.events)
		events["0"] |= triggers
		events["[group]"] |= triggers
		if(length(branch))
			events[branch] |= triggers
		if(artifact_direction_matches(entry, pool, event, school))
			names += artifact_localize(user, initial(entry.name), initial(entry.name_en) || initial(entry.name))
	// A failed guidance roll can still land on a compatible property at random.
	var/match_chance = directed && length(names) ? round(chance + (100 - chance) * length(names) / length(catalog), 0.1) : null
	return list("events" = events, "matches" = names, "matchChance" = match_chance)

/proc/artifact_find_shard(mob/living/user, obj/machinery/station)
	for(var/obj/item/artifact_shard/shard in user.held_items)
		if(artifact_material_access(user, station, shard))
			return shard
	for(var/obj/item/artifact_shard/shard in view(1, station))
		if(isturf(shard.loc) && artifact_material_access(user, station, shard))
			return shard

/obj/item/artifact_shard
	name = "artifact shard"
	desc = "A fragment of a broken core. Used for reinfusion, core stabilization, recharging artifacts and purging distortions. Use it on blank parchment to inscribe an appraisal scroll."
	icon = 'icons/roguetown/items/gems.dmi'
	icon_state = "diamond_cut"
	color = "#A9D8F5"
	w_class = WEIGHT_CLASS_TINY

/obj/item/artifact_shard/get_examine_name(mob/user, use_article = TRUE)
	. = ..()
	if(name == initial(name))
		return artifact_localize(user, "<b>эфирный осколок</b>", .)

/obj/item/artifact_shard/get_examine_desc(mob/user)
	return artifact_localize(user, "Осколок разрушенного ядра. Нужен для повторного зачарования, стабилизации ядер, подзарядки артефактов, снятия искажений и начертания свитков опознания на чистом пергаменте.", ..())

/obj/item/artifact_shard/interact_with_atom(atom/target, mob/living/user, list/modifiers)
	if(!user.cmode && istype(target, /obj/item/paper))
		inscribe_identify_scroll(user, target)
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/item/artifact_shard/proc/inscribe_identify_scroll(mob/living/user, obj/item/paper/sheet)
	if(QDELETED(user) || QDELETED(sheet) || user.stat != CONSCIOUS || user.cmode || HAS_TRAIT(user, TRAIT_HANDS_BLOCKED) || !user.is_holding(src))
		return
	if(!(user.is_holding(sheet) || (isturf(sheet.loc) && user.Adjacent(sheet))))
		return
	if(!artifact_can_inscribe_scroll(user))
		to_chat(user, span_warning(artifact_localize(user, "Для начертания свитка опознания нужна академическая подготовка либо Чтение и Математика не ниже 30.", "Inscribing an appraisal scroll requires academic training or at least 30 Reading and Mathematics.")))
		return
	if(!sheet.writable || (sheet.info && length(trim(sheet.info))))
		to_chat(user, span_warning(artifact_localize(user, "Для свитка опознания нужен чистый лист пергамента.", "Inscribing an appraisal scroll requires blank parchment.")))
		return
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете наносить руны анализа на [sheet]...", "You begin inscribing analytic runes onto [sheet]...")))
	if(!do_after(user, 5 SECONDS, target = sheet, interaction_key = "artifact_inscribe_scroll"))
		return
	if(QDELETED(src) || QDELETED(user) || QDELETED(sheet) || user.stat != CONSCIOUS || user.cmode || HAS_TRAIT(user, TRAIT_HANDS_BLOCKED) || !user.is_holding(src))
		return
	if(!(user.is_holding(sheet) || (isturf(sheet.loc) && user.Adjacent(sheet))) || !sheet.writable || (sheet.info && length(trim(sheet.info))) || !artifact_can_inscribe_scroll(user))
		return
	var/mastery = max(artifact_skill_tier(user, /datum/attribute/skill/misc/reading), artifact_skill_tier(user, /datum/attribute/skill/labor/mathematics))
	var/scroll_type = mastery >= 5 ? /obj/item/artifact_identify_scroll/master : /obj/item/artifact_identify_scroll
	var/obj/item/artifact_identify_scroll/scroll = new scroll_type(get_turf(user))
	scroll.inscribed_by = user.name
	qdel(sheet)
	qdel(src)
	user.put_in_hands(scroll)
	var/scroll_name = scroll.get_examine_name(user, FALSE)
	to_chat(user, span_notice(artifact_localize(user, "Вы начертали [scroll_name].", "You finish inscribing the [scroll_name].")))

/obj/item/artifact_core
	name = "artifact core"
	desc = "A reforged gem that can infuse an item. Use it on a legendary forge or an artificer table."
	icon = 'icons/roguetown/items/gems.dmi'
	icon_state = "diamond_cut"
	w_class = WEIGHT_CLASS_TINY
	var/rarity = ARTIFACT_RARITY_COMMON
	var/core_type = "Эфирное ядро"
	var/affinity_pool = NONE
	var/stability = 75
	var/exhaust = 25
	var/working = FALSE
	var/requires_shard = FALSE
	var/next_assist_request = 0

/obj/item/artifact_core/examine(mob/user)
	. = ..()
	if(isliving(user))
		var/mob/living/worker = user
		if(artifact_engineering(worker) >= ARTIFACT_EXTRACT_SKILL || artifact_blacksmithing(worker) >= ARTIFACT_INFUSE_SKILL)
			var/core = html_encode(artifact_core_label(user, core_type))
			. += span_notice(artifact_localize(user, "Ядро: [core]. Стабильность: [stability]%. Выхлоп: [exhaust]%.", "Core: [core]. Stability: [stability]%. Exhaust: [exhaust]%."))
			if(requires_shard)
				. += span_notice(artifact_localize(user, "Для повторной инфузии нужен один эфирный осколок.", "Reinfusion costs one artifact shard."))
			if(affinity_pool)
				var/pool_name = artifact_pool_label(user, affinity_pool)
				. += span_notice(artifact_localize(user, "Склонность: [pool_name].", "Affinity: [pool_name]."))

/obj/item/artifact_core/get_examine_name(mob/user, use_article = TRUE)
	. = ..()
	if(name == initial(name))
		return artifact_localize(user, "<b>артефактное ядро</b>", .)

/obj/item/artifact_core/get_examine_desc(mob/user)
	return artifact_localize(user,
		"Для зачарования нужна ковка [ARTIFACT_INFUSE_SKILL]. Вне боя нажмите ЛКМ ядром по верстаку изобретателя или разожжённой легендарной кузне. ПКМ по кузне соединяет два ядра одной редкости. ПКМ по верстаку позволяет разбить ядро при инженерии [ARTIFACT_EXTRACT_SKILL] или стабилизировать при [ARTIFACT_STABILIZE_SKILL].",
		"Enchanting requires [ARTIFACT_INFUSE_SKILL] Blacksmithing. Outside combat mode, left-click an artificer table or a lit legendary forge with the core. Right-click the forge to merge two cores of equal rarity. Right-click the table to shatter a core at [ARTIFACT_EXTRACT_SKILL] Engineering or stabilize it at [ARTIFACT_STABILIZE_SKILL].")

/obj/machinery/light/fueled/forge/legendary
	name = "legendary forge"
	desc = "An old forge design with a channel for crystallizing magic. A lit forge can reforge a gem with one blacksteel ingot and one silver ingot. Use a core here to infuse a weapon, armor or jewelry, or right-click with a core to merge two cores of the same rarity."

/obj/machinery/light/fueled/forge/legendary/get_examine_name(mob/user, use_article = TRUE)
	. = ..()
	if(name == initial(name))
		return artifact_localize(user, "<b>легендарная кузня</b>", .)

/obj/machinery/light/fueled/forge/legendary/get_examine_desc(mob/user)
	return artifact_localize(user,
		"Разожгите кузню. При ковке [SKILL_LEVEL_NOVICE] примените самоцвет со слитком чёрной стали и слитком серебра, чтобы получить ядро. При ковке [ARTIFACT_INFUSE_SKILL] нажмите ЛКМ ядром по кузне, чтобы зачаровать оружие, броню или украшение. ПКМ ядром соединяет два ядра одной редкости.",
		"Light the forge. At [SKILL_LEVEL_NOVICE] Blacksmithing, use a gem with one blacksteel ingot and one silver ingot to make a core. At [ARTIFACT_INFUSE_SKILL] Blacksmithing, left-click the forge with a core to enchant a weapon, armor or jewelry. Right-click with a core to merge two cores of equal rarity.")

/datum/blueprint_recipe/masonry/legendary_forge
	name = "legendary forge"
	desc = "A masterwork forge that can reforge gems and fuse artifact cores."
	result_type = /obj/machinery/light/fueled/forge/legendary
	required_materials = list(/obj/item/ingot/blacksteel = 2, /obj/item/ingot/silver = 1, /obj/item/natural/stone = 4, /obj/item/ore/coal = 1)
	supports_directions = TRUE
	craftdiff = 5

/obj/machinery/light/fueled/forge/legendary/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/gem) && !user.cmode)
		reforge_gem(user, tool)
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/machinery/light/fueled/forge/legendary/proc/reforge_gem(mob/living/user, obj/item/gem/gem)
	if(!GLOB.artifact_crafting_enabled)
		to_chat(user, span_warning(artifact_localize(user, "Крафт артефактов сейчас отключён.", "Artifact crafting is currently disabled.")))
		return
	if(!on || !artifact_work_access(user, src) || !user.is_holding(gem))
		to_chat(user, span_warning(artifact_localize(user, "Возьмите гем в руку и разожгите легендарную кузню.", "Hold a gem and light the legendary forge.")))
		return
	if(gem.GetComponent(/datum/component/artifact))
		to_chat(user, span_warning(artifact_localize(user, "Перековать можно только обычный гем.", "Only an ordinary gem can be reforged.")))
		return
	if(!artifact_forge_skill(user))
		to_chat(user, span_warning(artifact_localize(user, "Для перековки нужна ковка [SKILL_LEVEL_NOVICE].", "Reforging requires [SKILL_LEVEL_NOVICE] Blacksmithing.")))
		return

	var/obj/item/ingot/blacksteel/blacksteel
	var/obj/item/ingot/silver/silver
	var/list/materials = user.held_items.Copy()
	for(var/obj/item/ingot/material in view(1, src))
		if(isturf(material.loc))
			materials |= material
	for(var/obj/item/ingot/material in materials)
		if(!artifact_material_access(user, src, material))
			continue
		if(!blacksteel && istype(material, /obj/item/ingot/blacksteel))
			blacksteel = material
		else if(!silver && istype(material, /obj/item/ingot/silver))
			silver = material
	if(!blacksteel || !silver)
		to_chat(user, span_warning(artifact_localize(user, "Положите рядом с кузней слитки чёрной стали и серебра.", "Place blacksteel and silver ingots near the forge.")))
		return
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете перековывать [gem].", "You begin to reforge [gem].")))
	if(!do_after(user, 5 SECONDS, src, interaction_key = "artifact_reforge"))
		return
	if(!GLOB.artifact_crafting_enabled || QDELETED(src) || !on || !artifact_work_access(user, src) || QDELETED(gem) || !user.is_holding(gem) || gem.GetComponent(/datum/component/artifact))
		return
	if(!artifact_material_access(user, src, blacksteel) || !artifact_material_access(user, src, silver))
		to_chat(user, span_warning(artifact_localize(user, "Для завершения перековки нужны оба слитка.", "Both ingots are needed to finish reforging.")))
		return
	var/forge_skill = artifact_forge_skill(user)
	if(!forge_skill)
		return

	var/obj/item/artifact_core/core = new(get_turf(src))
	core.core_type = "Ядро из [gem.name]"
	core.affinity_pool = artifact_gem_affinity(gem)
	var/legendary_bonus = forge_skill == ARTIFACT_RARITY_LEGENDARY && gem.quality == GEM_PERFECT && prob(20)
	core.rarity = clamp(gem.quality + legendary_bonus, ARTIFACT_RARITY_COMMON, forge_skill)
	core.stability = clamp(42 + gem.quality * 10 + (gem.is_cut ? 5 : 0) + (forge_skill - 1) * 3, 0, 100)
	core.exhaust = clamp(46 - gem.quality * 5 - (forge_skill - 1) * 2 + (legendary_bonus ? 10 : 0), 0, 100)
	qdel(gem)
	qdel(blacksteel)
	qdel(silver)
	user.put_in_hands(core)
	to_chat(user, span_notice(artifact_localize(user, "Перековка завершена. Вы получили артефактное ядро.", "Reforging complete. You receive an artifact core.")))

/obj/item/artifact_core/interact_with_atom(atom/target, mob/living/user, list/modifiers)
	if(user.cmode || !(istype(target, /obj/machinery/light/fueled/forge/legendary) || istype(target, /obj/machinery/artificer_table)))
		return ..()
	infuse_item(user, target)
	return ITEM_INTERACT_SUCCESS

/obj/item/artifact_core/interact_with_atom_secondary(atom/target, mob/living/user, list/modifiers)
	if(!user.cmode && istype(target, /obj/machinery/artificer_table))
		bench_core_menu(user, target)
		return ITEM_INTERACT_SUCCESS
	if(!user.cmode && istype(target, /obj/machinery/light/fueled/forge/legendary))
		merge_cores(user, target)
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/item/artifact_core/proc/bench_core_menu(mob/living/user, obj/machinery/artificer_table/station)
	if(working || !artifact_material_access(user, station, src) || !user.is_holding(src) || !artifact_station_categories(user, station, TRUE, extracting = TRUE))
		return
	var/stabilize = artifact_localize(user, "Стабилизировать", "Stabilize")
	var/shatter = artifact_localize(user, "Разбить ядро", "Shatter core")
	var/list/options = list(artifact_localize(user, "Отмена", "Cancel"))
	if(artifact_can_stabilize(user, station))
		options.Insert(1, stabilize)
	options += shatter
	working = TRUE
	var/choice = tgui_alert(user, artifact_localize(user, "Стабилизация требует инженерии [ARTIFACT_STABILIZE_SKILL] и расходует серебро или осколок. Разбив ядро, вы навсегда потеряете его и получите один осколок для повторной инфузии.", "Stabilization requires [ARTIFACT_STABILIZE_SKILL] Engineering and consumes silver or a shard. Shattering permanently destroys this core and yields one shard for reinfusion."), artifact_localize(user, "Обработка ядра", "Core handling"), options)
	working = FALSE
	if(QDELETED(src) || !artifact_material_access(user, station, src) || !user.is_holding(src))
		return
	if(choice == stabilize)
		stabilize_core(user, station)
	else if(choice == shatter)
		shatter_core(user, station)

/obj/item/artifact_core/proc/shatter_core(mob/living/user, obj/machinery/artificer_table/station)
	if(working || !artifact_material_access(user, station, src) || !user.is_holding(src) || !artifact_station_categories(user, station, TRUE, extracting = TRUE))
		return
	working = TRUE
	var/completed = do_after(user, 4 SECONDS, station, interaction_key = "artifact_shatter")
	working = FALSE
	if(!completed || !artifact_material_access(user, station, src) || !user.is_holding(src) || !artifact_station_categories(user, station, TRUE, extracting = TRUE))
		return
	var/obj/item/artifact_shard/shard = new(get_turf(station))
	qdel(src)
	user.put_in_hands(shard)
	to_chat(user, span_notice(artifact_localize(user, "От ядра остался эфирный осколок.", "You salvage an artifact shard from the core.")))

/proc/artifact_can_stabilize(mob/living/user, obj/machinery/artificer_table/station, show_message = FALSE)
	if(!artifact_station_categories(user, station, show_message, extracting = TRUE))
		return FALSE
	var/skill = artifact_engineering(user)
	if(skill >= ARTIFACT_STABILIZE_SKILL)
		return TRUE
	if(show_message)
		to_chat(user, span_warning(artifact_localize(user, "Для стабилизации нужна инженерия [ARTIFACT_STABILIZE_SKILL]. У вас [skill].", "Stabilization requires [ARTIFACT_STABILIZE_SKILL] Engineering. You have [skill].")))
	return FALSE

/obj/item/artifact_core/proc/stabilize_core(mob/living/user, obj/machinery/artificer_table/station)
	if(working || !artifact_material_access(user, station, src) || !user.is_holding(src) || !artifact_can_stabilize(user, station, TRUE))
		return
	if(stability >= 100 && exhaust <= 0)
		to_chat(user, span_notice(artifact_localize(user, "Ядро уже идеально стабильно.", "The core is already perfectly stable.")))
		return
	var/obj/item/stabilizer
	var/list/materials = user.held_items.Copy()
	for(var/obj/item/material in view(1, station))
		if(isturf(material.loc))
			materials |= material
	for(var/obj/item/material in materials)
		if(!(istype(material, /obj/item/ingot/silver) || istype(material, /obj/item/artifact_shard)))
			continue
		if(artifact_material_access(user, station, material))
			stabilizer = material
			break
	if(!stabilizer)
		to_chat(user, span_warning(artifact_localize(user, "Положите слиток серебра или эфирный осколок рядом с верстаком или возьмите во вторую руку.", "Place a silver ingot or artifact shard near the table or hold it in your other hand.")))
		return
	working = TRUE
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете стабилизировать ядро с помощью [stabilizer].", "You begin to stabilize the core using [stabilizer].")))
	if(do_after(user, 5 SECONDS, station, interaction_key = "artifact_stabilize"))
		if(artifact_material_access(user, station, src) && user.is_holding(src) && artifact_can_stabilize(user, station, TRUE) && artifact_material_access(user, station, stabilizer))
			var/eng = artifact_skill_tier(user, /datum/attribute/skill/craft/engineering)
			qdel(stabilizer)
			var/engineer_bonus = HAS_TRAIT(user, TRAIT_ENGINEERING_GOGGLES)
			stability = clamp(stability + 10 + eng * 3 + (engineer_bonus ? 5 : 0), 0, 100)
			exhaust = clamp(exhaust - (8 + eng * 2 + (engineer_bonus ? 4 : 0)), 0, 100)
			to_chat(user, span_notice(artifact_localize(user, "Ядро стабилизировано. Стабильность: [stability]%. Выхлоп: [exhaust]%.", "Core stabilized. Stability: [stability]%. Exhaust: [exhaust]%.")))
	working = FALSE

/obj/item/artifact_core/proc/merge_cores(mob/living/user, obj/machinery/light/fueled/forge/legendary/forge)
	if(!GLOB.artifact_crafting_enabled)
		to_chat(user, span_warning(artifact_localize(user, "Крафт артефактов сейчас отключён.", "Artifact crafting is currently disabled.")))
		return
	if(working || !artifact_work_access(user, forge) || !user.is_holding(src))
		return
	if(!forge.on)
		to_chat(user, span_warning(artifact_localize(user, "Разожгите легендарную кузню.", "Light the legendary forge.")))
		return
	if(rarity >= ARTIFACT_RARITY_LEGENDARY)
		to_chat(user, span_warning(artifact_localize(user, "Это ядро уже достигло максимальной редкости.", "This core is already at maximum rarity.")))
		return
	if(artifact_forge_skill(user) < rarity + 1)
		to_chat(user, span_warning(artifact_localize(user, "Для слияния этих ядер нужна ковка [(rarity + 1) * SKILL_LEVEL_NOVICE].", "Merging these cores requires [(rarity + 1) * SKILL_LEVEL_NOVICE] Blacksmithing.")))
		return
	var/obj/item/artifact_core/other
	var/list/candidates = user.held_items.Copy()
	for(var/obj/item/artifact_core/candidate in view(1, forge))
		if(isturf(candidate.loc))
			candidates |= candidate
	for(var/obj/item/artifact_core/candidate in candidates)
		if(candidate != src && !candidate.working && candidate.rarity == rarity && artifact_material_access(user, forge, candidate))
			other = candidate
			break
	if(!other)
		to_chat(user, span_warning(artifact_localize(user, "Положите второе ядро той же редкости рядом с кузней или возьмите его во вторую руку.", "Place a second core of the same rarity near the forge or hold it in your other hand.")))
		return
	working = TRUE
	other.working = TRUE
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете сплавлять два артефактных ядра.", "You begin to fuse the two artifact cores.")))
	if(do_after(user, 6 SECONDS, forge, interaction_key = "artifact_merge"))
		if(GLOB.artifact_crafting_enabled && !QDELETED(src) && !QDELETED(other) && !QDELETED(forge) && forge.on && artifact_work_access(user, forge) && user.is_holding(src) && artifact_material_access(user, forge, other) && rarity < ARTIFACT_RARITY_LEGENDARY && other.rarity == rarity && artifact_forge_skill(user) >= rarity + 1)
			var/obj/item/artifact_core/merged = new(get_turf(forge))
			merged.rarity = src.rarity + 1
			merged.core_type = src.core_type
			merged.requires_shard = requires_shard || other.requires_shard
			merged.affinity_pool = src.affinity_pool || other.affinity_pool
			merged.stability = clamp(round((src.stability + other.stability) * 0.5) - 5, 10, 100)
			merged.exhaust = clamp(max(src.exhaust, other.exhaust) + 12, 0, 100)
			qdel(other)
			qdel(src)
			user.put_in_hands(merged)
			to_chat(user, span_notice(artifact_localize(user, "Слияние завершено. Вы получили более редкое артефактное ядро.", "Fusion complete. You receive a rarer artifact core.")))
			return
	working = FALSE
	if(!QDELETED(other))
		other.working = FALSE

/obj/item/artifact_core/proc/infuse_item(mob/living/user, obj/machinery/station)
	if(working || !artifact_work_access(user, station) || !user.is_holding(src))
		return
	if(!artifact_station_categories(user, station, TRUE))
		return
	var/datum/artifact_crafting_ui/craft_ui = new(user, src, station)
	craft_ui.ui_interact(user)

/proc/artifact_assist_ready(mob/living/user, obj/machinery/station, datum/weakref/helper_ref)
	return !helper_ref || artifact_can_assist(user, station, helper_ref.resolve())

/proc/artifact_profile_matches(list/preview, list/current)
	if(!preview)
		return TRUE
	for(var/key in list("creationChance", "directionChance", "floorBonusPercent", "effectiveStability", "effectiveExhaust", "helperName"))
		if(preview[key] != current[key])
			return FALSE
	return TRUE

/obj/item/artifact_core/proc/infusion_ready(mob/living/user, obj/machinery/station, obj/item/item, pool, event, school, datum/weakref/helper_ref, list/preview)
	if(!artifact_material_access(user, station, src) || !user.is_holding(src))
		return FALSE
	var/categories = artifact_station_categories(user, station, TRUE)
	if(!categories)
		return FALSE
	if(!artifact_can_infuse(user, station, item, categories))
		to_chat(user, span_warning(artifact_localize(user, "Выбранный предмет больше недоступен для инфузии.", "The selected item is no longer available for infusion.")))
		return FALSE
	if(!artifact_valid_direction(item.type, pool, event, school))
		to_chat(user, span_warning(artifact_localize(user, "Нет подходящих свойств. Измените школу или выберите «Любой».", "No matching properties. Change the school or select Any.")))
		return FALSE
	if(!artifact_assist_ready(user, station, helper_ref) || !artifact_profile_matches(preview, artifact_crafting_profile(user, station, src, pool, helper_ref?.resolve())))
		to_chat(user, span_warning(artifact_localize(user, "Условия изменились. Сверьте новый прогноз и подтвердите инфузию ещё раз.", "Conditions changed. Check the updated forecast and confirm infusion again.")))
		return FALSE
	return TRUE

/obj/item/artifact_core/proc/execute_directed_infusion(mob/living/user, obj/machinery/station, obj/item/item, selected_pool, selected_event, selected_school, custom_name, mask_color, datum/weakref/helper_ref, list/preview)
	if(working || !infusion_ready(user, station, item, selected_pool, selected_event, selected_school, helper_ref, preview))
		return FALSE
	var/obj/item/artifact_shard/shard = requires_shard ? artifact_find_shard(user, station) : null
	if(requires_shard && !shard)
		to_chat(user, span_warning(artifact_localize(user, "Положите эфирный осколок рядом со станцией для повторной инфузии.", "Place an artifact shard by the station for reinfusion.")))
		return FALSE
	var/list/profile = artifact_crafting_profile(user, station, src, selected_pool, helper_ref?.resolve())
	var/datum/callback/assist_check
	if(helper_ref)
		assist_check = CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(artifact_assist_ready), user, station, helper_ref)
	working = TRUE
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете вплавлять ядро в [item].", "You begin to fuse the core into [item].")))
	var/completed = do_after(user, 5 SECONDS, station, extra_checks = assist_check, interaction_key = "artifact_infuse")
	working = FALSE
	if(!completed)
		if(!QDELETED(user) && !artifact_assist_ready(user, station, helper_ref))
			to_chat(user, span_warning(artifact_localize(user, "Помощник отошёл. Инфузия прервана, материалы сохранены.", "Your helper left. Infusion stopped and the materials were preserved.")))
		return FALSE
	if(!infusion_ready(user, station, item, selected_pool, selected_event, selected_school, helper_ref, profile))
		return FALSE
	if(requires_shard && !artifact_material_access(user, station, shard))
		to_chat(user, span_warning(artifact_localize(user, "Осколок недоступен. Инфузия прервана.", "The shard is no longer available. Infusion stopped.")))
		return FALSE
	// Commit the roll only once all participants and materials have been rechecked.
	// A failed roll consumes the core alone. The base and the reinfusion shard stay intact.
	if(!prob(profile["creationChance"]))
		to_chat(user, span_warning(artifact_localize(user, "Зачарование не удалось. Ядро разрушено, предмет остался без изменений.", "Enchantment failed. The core was destroyed and the item is unchanged.")))
		qdel(src)
		return FALSE
	var/list/settings = list(
		"core_type" = core_type,
		"base_stability" = stability,
		"base_exhaust" = exhaust,
		"base_affinity" = affinity_pool,
		"stability" = profile["effectiveStability"],
		"exhaust" = profile["effectiveExhaust"],
		"affinity_pool" = selected_pool,
		"direction_chance" = profile["directionChance"],
		"preferred_event" = selected_event,
		"preferred_school" = selected_school,
		"floor_bonus_percent" = profile["floorBonusPercent"],
		"crafted_by" = user.name,
	)
	var/mask = length(mask_color) ? ARTIFACT_MASK_OBJECT_AURA : ARTIFACT_MASK_AUTO
	var/datum/component/artifact/artifact = item.AddComponent(/datum/component/artifact, rarity, ARTIFACT_POOL_STANDARD, mask, mask_color, null, null, TRUE, settings)
	if(!artifact)
		return FALSE
	if(shard)
		qdel(shard)
	if(length(custom_name))
		item.name = sanitize(custom_name)
	to_chat(user, span_notice(artifact_localize(user, "Ядро вплавлено в [item].", "The core has been fused into [item].")))
	if(selected_pool || selected_event || length(selected_school))
		var/datum/artifact_effect/first = artifact.effects[1]
		if(artifact_direction_matches(first.type, selected_pool, selected_event, selected_school))
			to_chat(user, span_notice(artifact_localize(user, "Первое свойство соответствует выбранному направлению.", "The first property matches your chosen direction.")))
		else
			to_chat(user, span_warning(artifact_localize(user, "Первое свойство отклонилось от выбранного направления.", "The first property diverged from your chosen direction.")))
	qdel(src)
	return TRUE

/datum/artifact_crafting_ui
	var/datum/weakref/core_ref
	var/datum/weakref/station_ref
	var/datum/weakref/user_ref
	var/datum/weakref/selected_item_ref
	var/datum/weakref/helper_ref
	var/waiting_for_helper = FALSE
	var/list/last_profile
	var/selected_school = ""
	var/selected_pool = NONE
	var/selected_event = NONE
	var/custom_name = ""
	var/mask_color = ""

/datum/artifact_crafting_ui/New(mob/living/user, obj/item/artifact_core/core, obj/machinery/station)
	. = ..()
	user_ref = WEAKREF(user)
	core_ref = WEAKREF(core)
	station_ref = WEAKREF(station)
	if(core)
		selected_pool = core.affinity_pool

/datum/artifact_crafting_ui/Destroy()
	SStgui.close_uis(src)
	core_ref = null
	station_ref = null
	user_ref = null
	selected_item_ref = null
	helper_ref = null
	last_profile = null
	return ..()

/datum/artifact_crafting_ui/ui_host(mob/user)
	return station_ref?.resolve() || src

/datum/artifact_crafting_ui/ui_state(mob/user)
	return GLOB.physical_state

/datum/artifact_crafting_ui/ui_status(mob/user, datum/ui_state/state)
	var/obj/item/artifact_core/core = core_ref?.resolve()
	var/obj/machinery/station = station_ref?.resolve()
	var/mob/living/owner = user_ref?.resolve()
	if(!core || !station || !owner || user != owner || !artifact_work_access(owner, station) || !owner.is_holding(core) || core.working)
		return UI_CLOSE
	if(!artifact_station_categories(owner, station, FALSE))
		return UI_CLOSE
	return ..()

/datum/artifact_crafting_ui/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ArtifactCrafting", artifact_localize(user, "Мастерская инфузии", "Artifact Infusion"))
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/artifact_crafting_ui/ui_close(mob/user)
	. = ..()
	if(!QDELETED(src))
		qdel(src)

/datum/artifact_crafting_ui/proc/invite_helper()
	var/mob/living/owner = user_ref?.resolve()
	var/obj/machinery/station = station_ref?.resolve()
	var/obj/item/artifact_core/core = core_ref?.resolve()
	var/list/candidates = list()
	for(var/mob/living/other in view(1, station))
		if(artifact_can_assist(owner, station, other))
			candidates["[other.name] №[length(candidates) + 1]"] = WEAKREF(other)
	if(!length(candidates))
		to_chat(owner, span_notice(artifact_localize(owner, "Рядом нужен помощник с инженерией или ковкой 40 либо с чтением и математикой по 30.", "An adjacent helper needs 40 Engineering or Blacksmithing, or 30 each in Reading and Mathematics.")))
		return
	var/title = artifact_localize(owner, "Помощь в мастерской", "Workshop assistance")
	var/choice = length(candidates) == 1 ? candidates[1] : tgui_input_list(owner, artifact_localize(owner, "Кого пригласить?", "Who should assist?"), title, candidates, timeout = 15 SECONDS)
	var/datum/weakref/invited = candidates[choice]
	if(QDELETED(src) || !invited || !artifact_assist_ready(owner, station, invited) || !artifact_material_access(owner, station, core) || !owner.is_holding(core) || core.working)
		return
	var/mob/living/helper = invited.resolve()
	var/accept = artifact_localize(helper, "Помочь", "Assist")
	var/message = artifact_localize(helper, "[owner] просит помочь с одной инфузией. Оставайтесь у станции до конца работы. Бонус к стабильности и направлению до 10 п.п.", "[owner] requests your help with one infusion. Stay by the station until it finishes. Adds up to 10 points to stability and guidance.")
	var/answer = tgui_alert(helper, message, artifact_localize(helper, "Помощь в мастерской", "Workshop assistance"), list(artifact_localize(helper, "Отказаться", "Decline"), accept), timeout = 15 SECONDS, autofocus = FALSE)
	if(QDELETED(src) || !artifact_material_access(owner, station, core) || !owner.is_holding(core) || core.working)
		return
	if(answer == accept && artifact_assist_ready(owner, station, invited))
		helper_ref = invited
		to_chat(owner, span_notice(artifact_localize(owner, "[helper] помогает с инфузией.", "[helper] is assisting with infusion.")))
	else
		to_chat(owner, span_notice(artifact_localize(owner, "Помощь не подтверждена.", "Assistance was not confirmed.")))

/datum/artifact_crafting_ui/proc/request_assistance()
	invite_helper()
	if(!QDELETED(src))
		waiting_for_helper = FALSE
		SStgui.update_uis(src)

/datum/artifact_crafting_ui/proc/collect_compatible_items(mob/living/user, obj/machinery/station, categories)
	var/list/items = list()
	for(var/obj/item/item in user.held_items)
		if(artifact_can_infuse(user, station, item, categories))
			items |= item
	for(var/obj/item/item in view(1, station))
		if(isturf(item.loc) && artifact_can_infuse(user, station, item, categories))
			items |= item
	return items

/datum/artifact_crafting_ui/ui_data(mob/user)
	var/obj/item/artifact_core/core = core_ref?.resolve()
	var/obj/machinery/station = station_ref?.resolve()
	var/mob/living/owner = user_ref?.resolve()
	if(!core || !station || !owner || user != owner)
		return list()
	var/categories = artifact_station_categories(owner, station, FALSE)
	var/list/compatible = categories ? collect_compatible_items(owner, station, categories) : list()
	var/obj/item/selected_item = selected_item_ref?.resolve()
	if(selected_item && !(selected_item in compatible))
		selected_item = null
		selected_item_ref = null

	if(!artifact_assist_ready(owner, station, helper_ref))
		helper_ref = null
	last_profile = artifact_crafting_profile(owner, station, core, selected_pool, helper_ref?.resolve())
	var/list/items_data = list()
	for(var/obj/item/item as anything in compatible)
		items_data += list(list(
			"ref" = REF(item),
			"name" = item.name,
			"category" = artifact_category_label(owner, artifact_item_category(item.type)),
		))

	return list(
		"language" = get_preferred_ui_language(owner) == "ru" ? "ru" : "en",
		"core" = list(
			"name" = artifact_core_label(owner, core.core_type),
			"rarity" = core.rarity,
			"stability" = core.stability,
			"exhaust" = core.exhaust,
			"affinityPool" = core.affinity_pool,
			"affinityLabel" = artifact_pool_label(owner, core.affinity_pool),
		),
		"station" = list(
			"name" = artifact_localize(owner, istype(station, /obj/machinery/artificer_table) ? "Верстак изобретателя" : "Легендарная кузня", station.name),
			"isForge" = istype(station, /obj/machinery/light/fueled/forge/legendary),
		),
		"items" = items_data,
		"selectedItem" = selected_item ? REF(selected_item) : null,
		"selectedSchool" = selected_school,
		"selectedPool" = selected_pool,
		"selectedEvent" = selected_event,
		"customName" = custom_name,
		"maskColor" = mask_color,
		"profile" = last_profile,
		"preview" = artifact_direction_preview(owner, selected_item, selected_pool, selected_event, selected_school, last_profile["directionChance"]),
		"needsShard" = core.requires_shard,
		"hasShard" = !core.requires_shard || !!artifact_find_shard(owner, station),
		"waitingForHelper" = waiting_for_helper,
	)

/datum/artifact_crafting_ui/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/obj/item/artifact_core/core = core_ref?.resolve()
	var/obj/machinery/station = station_ref?.resolve()
	var/mob/living/owner = user_ref?.resolve()
	if(!core || !station || !owner || ui.user != owner || core.working || !artifact_work_access(owner, station) || !owner.is_holding(core))
		return FALSE
	var/categories = artifact_station_categories(owner, station, FALSE)
	if(!categories)
		return FALSE

	var/obj/item/selected_item = selected_item_ref?.resolve()
	switch(action)
		if("invite_helper")
			if(waiting_for_helper || helper_ref)
				return TRUE
			if(world.time < core.next_assist_request)
				to_chat(owner, span_notice(artifact_localize(owner, "Подождите немного перед следующим приглашением.", "Wait a moment before inviting another helper.")))
				return TRUE
			core.next_assist_request = world.time + 10 SECONDS
			waiting_for_helper = TRUE
			INVOKE_ASYNC(src, PROC_REF(request_assistance))
			return TRUE
		if("release_helper")
			helper_ref = null
			return TRUE
		if("select_item")
			var/target_ref = params["ref"]
			if(!target_ref)
				selected_item_ref = null
				return TRUE
			for(var/obj/item/item as anything in collect_compatible_items(owner, station, categories))
				if(REF(item) != target_ref)
					continue
				selected_item_ref = WEAKREF(item)
				if(!artifact_valid_direction(item.type, selected_pool, selected_event, selected_school))
					selected_event = NONE
					selected_school = ""
					to_chat(owner, span_notice(artifact_localize(owner, "Школа и событие сброшены для новой основы.", "School and trigger reset for the new base item.")))
				break
			return TRUE
		if("select_pool")
			var/raw_pool = params["pool"]
			var/pool = istext(raw_pool) ? text2num(raw_pool) : raw_pool
			if(selected_item && isnum(pool) && artifact_valid_direction(selected_item.type, pool, selected_event, ""))
				selected_pool = pool
				selected_school = ""
				return TRUE
			return FALSE
		if("select_school")
			var/school = params["school"]
			if(!istext(school) || !selected_item)
				return FALSE
			var/pool = length(school) ? artifact_school_pool(school) : selected_pool
			if(artifact_valid_direction(selected_item.type, pool, selected_event, school))
				selected_school = school
				selected_pool = pool
				return TRUE
			return FALSE
		if("select_event")
			var/raw_event = params["event"]
			var/event = istext(raw_event) ? text2num(raw_event) : raw_event
			if(selected_item && isnum(event) && artifact_valid_direction(selected_item.type, selected_pool, event, selected_school))
				selected_event = event
				return TRUE
			return FALSE
		if("set_name")
			custom_name = artifact_limited_text(params["value"], 48)
			return TRUE
		if("set_color")
			mask_color = params["value"] ? (artifact_color(params["value"]) || "") : ""
			return TRUE
		if("refresh")
			return TRUE
		if("craft")
			if(waiting_for_helper || !last_profile || !core.infusion_ready(owner, station, selected_item, selected_pool, selected_event, selected_school, helper_ref, last_profile))
				return TRUE
			if(core.requires_shard && !artifact_find_shard(owner, station))
				to_chat(owner, span_warning(artifact_localize(owner, "Для повторной инфузии нужен эфирный осколок.", "Reinfusion requires an artifact shard.")))
				return TRUE
			INVOKE_ASYNC(core, TYPE_PROC_REF(/obj/item/artifact_core, execute_directed_infusion), owner, station, selected_item, selected_pool, selected_event, selected_school, custom_name, mask_color, helper_ref, last_profile)
			ui.close()
			return TRUE
	return FALSE

/proc/artifact_forge_skill(mob/living/user)
	return artifact_skill_tier(user, /datum/attribute/skill/craft/blacksmithing)

/obj/machinery/artificer_table/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_PARENT_EXAMINE, PROC_REF(artifact_bench_examine))

/obj/machinery/artificer_table/proc/artifact_bench_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(!isliving(user) || !GLOB.artifact_crafting_enabled)
		return
	examine_list += span_notice(artifact_localize(user,
		"Ваша ковка — [artifact_blacksmithing(user)]. Для зачарования нужна ковка [ARTIFACT_INFUSE_SKILL]. ЛКМ ядром по верстаку зачаровывает одежду, игрушки и обычные предметы.",
		"Your Blacksmithing is [artifact_blacksmithing(user)]. Enchanting requires [ARTIFACT_INFUSE_SKILL]. Left-click the table with a core to enchant clothing, toys or everyday items."))
	examine_list += span_notice(artifact_localize(user,
		"Инженерия [artifact_engineering(user)]. От [ARTIFACT_EXTRACT_SKILL] нажмите ПКМ артефактом для извлечения ядра, подзарядки или снятия искажения. ПКМ ядром позволяет разбить его на осколок. От [ARTIFACT_STABILIZE_SKILL] доступна стабилизация серебром или осколком.",
		"Engineering [artifact_engineering(user)]. At [ARTIFACT_EXTRACT_SKILL], right-click with an artifact to extract its core, recharge it or purge a distortion. Right-click with a core to break it into a shard. At [ARTIFACT_STABILIZE_SKILL], you can also stabilize it with silver or a shard."))

/datum/component/artifact
	var/extraction_in_progress = FALSE

/datum/component/artifact/proc/has_depleted_charges()
	for(var/datum/artifact_effect/effect as anything in effects)
		if(effect.numbers?["charges"] && effect.charges < effect.numbers["charges"])
			return TRUE
	return FALSE

/datum/component/artifact/proc/artificer_bench_menu(mob/living/user, obj/machinery/artificer_table/station)
	var/has_charges = has_depleted_charges()
	var/has_debuffs = length(debuffs) > 0
	if(!has_charges && !has_debuffs)
		extract_core(user, station)
		return
	var/obj/item/item = parent
	if(extraction_in_progress || !can_extract(user, item, station, show_message = TRUE))
		return
	extraction_in_progress = TRUE
	var/recharge = artifact_localize(user, "Подзарядить", "Recharge")
	var/purge = artifact_localize(user, "Снять искажение", "Purge Distortion")
	var/extract = artifact_localize(user, "Извлечь ядро", "Extract Core")
	var/cancel = artifact_localize(user, "Отмена", "Cancel")
	var/list/buttons = list()
	if(has_charges)
		buttons += recharge
	if(has_debuffs)
		buttons += purge
	buttons += extract
	buttons += cancel
	var/choice = tgui_alert(user, artifact_localize(user, "Выберите действие с артефактом на верстаке.", "Choose an action for the artifact at the table."), artifact_localize(user, "Верстак изобретателя", "Artificer Table"), buttons)
	extraction_in_progress = FALSE
	if(choice == recharge)
		recharge_artifact(user, station)
	else if(choice == purge)
		purge_debuff(user, station)
	else if(choice == extract)
		extract_core(user, station)

/datum/component/artifact/proc/recharge_artifact(mob/living/user, obj/machinery/artificer_table/station)
	var/obj/item/item = parent
	if(extraction_in_progress || !can_extract(user, item, station, show_message = TRUE))
		return
	if(!has_depleted_charges())
		to_chat(user, span_notice(artifact_localize(user, "Заряды артефакта уже полны.", "The artifact's charges are already full.")))
		return
	var/obj/item/catalyst
	var/list/materials = user.held_items.Copy()
	for(var/obj/item/material in view(1, station))
		if(isturf(material.loc))
			materials |= material
	for(var/obj/item/material in materials)
		if(material == item)
			continue
		if(!(istype(material, /obj/item/ingot/silver) || istype(material, /obj/item/artifact_shard) || istype(material, /obj/item/gem)))
			continue
		if(artifact_material_access(user, station, material))
			catalyst = material
			break
	if(!catalyst)
		to_chat(user, span_warning(artifact_localize(user, "Положите слиток серебра, эфирный осколок или обычный самоцвет рядом с верстаком или возьмите их во вторую руку.", "Place a silver ingot, artifact shard, or ordinary gem near the table, or hold it in your other hand.")))
		return
	extraction_in_progress = TRUE
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете подзаряжать артефакт с помощью [catalyst].", "You begin to recharge the artifact using [catalyst].")))
	if(do_after(user, 5 SECONDS, station, interaction_key = "artifact_recharge") && can_extract(user, item, station, show_message = TRUE) && has_depleted_charges() && artifact_material_access(user, station, catalyst))
		qdel(catalyst)
		for(var/datum/artifact_effect/effect as anything in effects)
			if(effect.numbers?["charges"])
				effect.charges = effect.numbers["charges"]
		to_chat(user, span_notice(artifact_localize(user, "Заряды артефакта полностью восстановлены.", "The artifact's charges have been fully restored.")))
	extraction_in_progress = FALSE

/datum/component/artifact/proc/purge_debuff(mob/living/user, obj/machinery/artificer_table/station)
	var/obj/item/item = parent
	if(extraction_in_progress || !can_extract(user, item, station, show_message = TRUE))
		return
	if(!length(debuffs))
		to_chat(user, span_notice(artifact_localize(user, "На этом артефакте нет искажений.", "This artifact has no distortions.")))
		return
	var/obj/item/ingot/silver/silver
	var/obj/item/catalyst
	var/list/materials = user.held_items.Copy()
	for(var/obj/item/material in view(1, station))
		if(isturf(material.loc))
			materials |= material
	for(var/obj/item/material in materials)
		if(material == item || !artifact_material_access(user, station, material))
			continue
		if(!silver && istype(material, /obj/item/ingot/silver))
			silver = material
		else if(!catalyst && (istype(material, /obj/item/artifact_shard) || istype(material, /obj/item/gem)))
			catalyst = material
	if(!silver || !catalyst)
		to_chat(user, span_warning(artifact_localize(user, "Для снятия искажения нужны слиток серебра и эфирный осколок (или обычный самоцвет) рядом с верстаком или во второй руке.", "Purging a distortion requires a silver ingot and an artifact shard (or ordinary gem) near the table or in your other hand.")))
		return
	extraction_in_progress = TRUE
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете ритуал снятия искажения с артефакта.", "You begin the ritual to purge a distortion from the artifact.")))
	if(do_after(user, 6 SECONDS, station, interaction_key = "artifact_purge") && can_extract(user, item, station, show_message = TRUE) && length(debuffs) && artifact_material_access(user, station, silver) && artifact_material_access(user, station, catalyst))
		qdel(silver)
		qdel(catalyst)
		var/datum/artifact_debuff/removed = pick_n_take(debuffs)
		var/removed_name = removed.localized_name(user)
		if(wearer)
			removed.on_unequip(wearer, item)
		qdel(removed)
		var/exhaust_gain = HAS_TRAIT(user, TRAIT_ENGINEERING_GOGGLES) ? 13 : 18
		exhaust_level = clamp(exhaust_level + exhaust_gain, 0, 100)
		settings["exhaust"] = exhaust_level
		if(!isnull(settings["base_exhaust"]))
			settings["base_exhaust"] = min(100, settings["base_exhaust"] + exhaust_gain)
		to_chat(user, span_notice(artifact_localize(user, "Искажение «[removed_name]» снято. Выхлоп артефакта: [exhaust_level]%.", "Distortion \"[removed_name]\" has been purged. Artifact exhaust: [exhaust_level]%.")))
	extraction_in_progress = FALSE

/datum/component/artifact/proc/recover_core(turf/location)
	var/obj/item/artifact_core/core = new(location)
	core.rarity = rarity
	core.core_type = core_type
	core.affinity_pool = isnull(settings["base_affinity"]) ? settings["affinity_pool"] : settings["base_affinity"]
	core.stability = isnull(settings["base_stability"]) ? core_stability : settings["base_stability"]
	core.exhaust = isnull(settings["base_exhaust"]) ? exhaust_level : settings["base_exhaust"]
	core.requires_shard = TRUE
	return core

/datum/component/artifact/proc/extract_core(mob/living/user, obj/machinery/artificer_table/station)
	var/obj/item/item = parent
	if(extraction_in_progress || !can_extract(user, item, station, show_message = TRUE))
		return
	extraction_in_progress = TRUE
	var/risk = extraction_risk(user)
	var/confirm = artifact_localize(user, "Извлечь", "Extract")
	var/cancel = artifact_localize(user, "Отмена", "Cancel")
	var/message = artifact_localize(user, "Предмет потеряет все свойства и искажения. Шанс сохранить ядро — [100 - risk]%. Риск разрушения — [risk]%. Уцелевшее ядро сохранит исходные параметры без бонусов мастерской. За повторный бросок свойств потребуется один эфирный осколок.", "The item will lose all effects and distortions. The core has a [100 - risk]% chance to survive and a [risk]% chance to break. A surviving core retains its base stats without workshop bonuses. Rerolling its properties costs one artifact shard.")
	var/choice = tgui_alert(user, message, artifact_localize(user, "Извлечение ядра", "Extract Core"), list(confirm, cancel))
	if(choice == confirm && can_extract(user, item, station, show_message = TRUE))
		if(do_after(user, 6 SECONDS, station, interaction_key = "artifact_extract") && can_extract(user, item, station, show_message = TRUE))
			var/final_risk = extraction_risk(user)
			if(final_risk > risk)
				extraction_in_progress = FALSE
				to_chat(user, span_warning(artifact_localize(user, "Риск вырос до [final_risk]%. Запустите извлечение заново, чтобы подтвердить новый риск.", "The risk increased to [final_risk]%. Start extraction again to confirm the new risk.")))
				return
			if(prob(final_risk))
				var/shards = rand(1, 2)
				var/turf/station_turf = get_turf(station)
				for(var/i in 1 to shards)
					new /obj/item/artifact_shard(station_turf)
				to_chat(user, span_warning(artifact_localize(user, "Ядро рассыпается на эфирные осколки ([shards] шт.). Предмет теряет артефактные свойства.", "The core shatters into [shards] artifact shard[shards > 1 ? "s" : ""]. The item loses its artifact properties.")))
			else
				var/obj/item/artifact_core/core = recover_core(get_turf(station))
				user.put_in_hands(core)
				to_chat(user, span_notice(artifact_localize(user, "Ядро извлечено, предмет утратил артефактные свойства.", "You extract the core. The item loses its artifact properties.")))
			qdel(src)
			return
	extraction_in_progress = FALSE

/datum/component/artifact/proc/can_extract(mob/living/user, obj/item/item, obj/machinery/artificer_table/station, show_message = FALSE)
	if(QDELETED(src) || QDELETED(item) || parent != item || wearer != user || !istype(station) || !artifact_work_access(user, station) || !user.is_holding(item))
		return FALSE
	return !!artifact_station_categories(user, station, show_message, extracting = TRUE)

/// Rechecked after each prompt and timed action. Both stations use the same skill for enchanting.
/proc/artifact_station_categories(mob/living/user, obj/machinery/station, show_message = FALSE, extracting = FALSE)
	if(!GLOB.artifact_crafting_enabled || QDELETED(station))
		if(show_message)
			to_chat(user, span_warning(artifact_localize(user, "Крафт артефактов сейчас отключён.", "Artifact crafting is currently disabled.")))
		return NONE
	var/skill = extracting ? artifact_engineering(user) : artifact_blacksmithing(user)
	if(extracting)
		if(!istype(station, /obj/machinery/artificer_table))
			return NONE
		if(skill >= ARTIFACT_EXTRACT_SKILL)
			return ARTIFACT_CAT_BENCH
		if(show_message)
			to_chat(user, span_warning(artifact_localize(user, "Для разбора и обслуживания нужна инженерия [ARTIFACT_EXTRACT_SKILL]. У вас [skill].", "Dismantling and maintenance require [ARTIFACT_EXTRACT_SKILL] Engineering. You have [skill].")))
		return NONE
	if(skill < ARTIFACT_INFUSE_SKILL)
		if(show_message)
			to_chat(user, span_warning(artifact_localize(user, "Для зачарования нужна ковка [ARTIFACT_INFUSE_SKILL]. У вас [skill].", "Enchanting requires [ARTIFACT_INFUSE_SKILL] Blacksmithing. You have [skill].")))
		return NONE
	if(istype(station, /obj/machinery/light/fueled/forge/legendary))
		var/obj/machinery/light/fueled/forge/legendary/forge = station
		if(forge.on)
			return ARTIFACT_CAT_FORGE
		if(show_message)
			to_chat(user, span_warning(artifact_localize(user, "Разожгите легендарную кузню.", "Light the legendary forge.")))
		return NONE
	if(istype(station, /obj/machinery/artificer_table))
		return ARTIFACT_CAT_BENCH
	return NONE

/proc/artifact_work_access(mob/living/user, atom/station)
	return !QDELETED(user) && !QDELETED(station) && user.stat == CONSCIOUS && !user.cmode && user.Adjacent(station) && !HAS_TRAIT(user, TRAIT_HANDS_BLOCKED)

/proc/artifact_material_access(mob/living/user, atom/station, obj/item/item)
	if(QDELETED(item) || item.GetComponent(/datum/component/artifact) || !artifact_work_access(user, station))
		return FALSE
	return user.is_holding(item) || (isturf(item.loc) && user.Adjacent(item) && station.Adjacent(item))

/proc/artifact_can_infuse(mob/living/user, atom/station, obj/item/item, categories)
	return categories && artifact_material_access(user, station, item) && !istype(item, /obj/item/artifact_core) && !istype(item, /obj/item/artifact_shard) && !istype(item, /obj/item/artifact_identify_scroll) && (artifact_item_category(item.type) & categories)

/// One roll for each eligible item produced by a loot table.
/proc/maybe_generate_loot_artifact(atom/movable/spawned)
	if(!GLOB.artifact_loot_enabled || !isitem(spawned) || istype(spawned, /obj/item/artifact_core) || istype(spawned, /obj/item/artifact_shard) || istype(spawned, /obj/item/artifact_identify_scroll))
		return
	var/chance = clamp(GLOB.artifact_loot_chance, 0.5, 1.5)
	if(rand(1, 10000) > round(chance * 100))
		return
	var/obj/item/item = spawned
	if(item.GetComponent(/datum/component/artifact))
		return
	var/rarity = artifact_roll_rarity()
	var/list/settings = list("core_type" = "Природный резонанс", "stability" = rand(45, 88), "exhaust" = rand(15, 45) + rarity * 4)
	item.AddComponent(/datum/component/artifact, rarity, ARTIFACT_POOL_STANDARD, null, null, null, null, TRUE, settings)
