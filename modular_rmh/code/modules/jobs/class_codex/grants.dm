/// Use the same unmodified costs and effects as examining a spell without a caster.
/// Keep only text in the catalog. Never grant the preview action to a player.
/datum/class_catalog/proc/add_spell_card(list/groups, list/assets, section, datum/action/cooldown/spell/path)
	if(!ispath(path, /datum/action/cooldown/spell))
		return
	if(isnull(spell_descriptions[path]))
		var/description = initial(path.desc)
		// Personality Commune requires an existing split personality trauma as its target.
		if(!ispath(path, /datum/action/cooldown/spell/undirected/personality_commune))
			var/datum/action/cooldown/spell/preview = new path()
			if(!QDELETED(preview))
				var/list/lines = preview.get_examine_lines(null)
				if(length(lines) > 1)
					// The first line is already the title of the tooltip.
					description = jointext(lines, " · ", 2)
				qdel(preview)
		spell_descriptions[path] = codex_text(description)
	codex_fact(groups, section, initial(path.name), null, spell_descriptions[path], codex_sprite(assets, initial(path.button_icon), initial(path.button_icon_state)), "spell")

/// Turn recorded rows into articles. Never pass raw type paths to TGUI.
/datum/class_catalog/proc/add_source_rows(list/groups, list/assets, list/rows)
	for(var/list/row as anything in rows)
		var/section = row[2]
		var/key = row[3]
		var/value = row[4]
		switch(row[1])
			if("item")
				add_item(groups, assets, section, value, key, row[5])
			if("spell")
				add_spell_card(groups, assets, section, key)
			if("sheet")
				if(ispath(key, /datum/attribute_holder/sheet/job))
					add_attributes(groups, assets, key, section)
			if("skill")
				var/datum/attribute/skill/skill = SSskills.all_skills[canonical_skill_type(key)]
				if(skill)
					codex_fact(groups, section, skill.name, value, skill.desc, codex_sprite(assets, skill.icon, skill.icon_state), "skill")
			if("stat")
				var/stat_path = legacy_attribute_stat_path(key)
				var/datum/attribute/stat/stat = GET_ATTRIBUTE_DATUM(stat_path)
				if(stat)
					codex_fact(groups, section, stat.name, value, stat.desc, codex_sprite(assets, stat.icon, stat.icon_state))
			if("trait")
				codex_fact(groups, section, key, null, GLOB.roguetraits[key], kind = "trait")
			if("language")
				var/datum/language/lang = key
				if(ispath(lang, /datum/language))
					codex_fact(groups, section, initial(lang.name))
			if("quirk")
				var/datum/quirk/quirk = key
				if(ispath(quirk, /datum/quirk))
					codex_fact(groups, section, initial(quirk.name), null, initial(quirk.desc))
			if("option")
				codex_fact(groups, section, key, value)

/// Cache descriptions and asset names only. Re-evaluate locks for the viewer.
/datum/class_catalog/proc/article(datum/job/job, mob/user)
	var/datum/preferences/prefs = user.client.prefs
	var/age = prefs.read_preference(/datum/preference/choiced/age)
	var/key = "[job.type]-[age]"
	if(!articles[key])
		articles[key] = describe_job(job, age)
	var/list/cached = articles[key]
	var/list/result = cached.Copy()
	var/list/assets = result["assets"]
	result -= "assets"
	if(length(assets) && SSassets.transport.send_assets(user.client, assets))
		user.client.browse_queue_flush()
	var/list/lock = prefs.get_job_lock_data(job, user)
	var/reason = lock ? jointext(lock["detail"], " ") : null
	if(istype(job, /datum/job/advclass))
		if(is_advclass_banned(user.ckey, job.title))
			reason = "Subclass restricted"
		if(istype(job, /datum/job/advclass/combat/adventurer_paladin))
			var/datum/patron/patron = prefs.read_preference(/datum/preference/choiced/patron)
			if(istype(patron, /datum/patron/faerun/evil_gods) && !(job.type in GLOB.paladin_evil_subclasses))
				reason = "Unavailable to followers of this patron"
	else if(is_role_banned(user.ckey, job.title) || is_race_banned(user.ckey, prefs.pref_species.id))
		reason = "Role or species restricted"
	result["personalLock"] = lock && (lock["label"] == "AGE LOCK" || lock["label"] == "SEX LOCK") && reason == jointext(lock["detail"], " ")
	result["lock"] = reason
	return result

/proc/codex_text(value)
	if(!value || ispath(value))
		return ""
	return trim(STRIP_HTML_FULL(replacetext("[value]", "\n", " "), 1600))

/proc/codex_fact(list/groups, section, label, value, description, sprite, kind, quantity, rank, shorthand)
	if(!groups[section])
		groups[section] = list()
	var/list/rows = groups[section]
	rows += list(list("id" = "[section]-[length(rows) + 1]", "name" = codex_text(label), "value" = value, "desc" = codex_text(description), "sprite" = sprite, "kind" = kind, "quantity" = quantity, "rank" = rank, "short" = shorthand))

/datum/class_catalog/proc/describe_job(datum/job/job, age)
	var/list/assets = list()
	var/list/groups = list()
	if(length(job.required_present_jobs))
		codex_fact(groups, "Requirements", "Other roles", job.get_required_jobs_text())
	if(length(job.allowed_races) && length(job.allowed_races) < length(ALL_RACES_LIST))
		codex_fact(groups, "Requirements", "Species", jointext(job.allowed_races, ", "))
	if(length(job.allowed_sexes))
		codex_fact(groups, "Requirements", "Body", jointext(job.allowed_sexes, ", "))
	if(length(job.allowed_ages))
		codex_fact(groups, "Requirements", "Age", jointext(job.allowed_ages, ", "))
	if(length(job.allowed_patrons))
		var/list/names = list()
		for(var/path in job.allowed_patrons)
			var/datum/patron/patron = GLOB.patron_list[path]
			if(patron)
				names += patron.display_name || patron.name
		if(length(names))
			codex_fact(groups, "Requirements", "Patron", jointext(names, ", "))
	if(istype(job, /datum/job/advclass))
		var/datum/job/advclass/sub = job
		if(!sub.antags_can_pick)
			codex_fact(groups, "Requirements", "Antagonists", "Excluded")
		if(sub.spawn_with_torch)
			add_item(groups, assets, "Additional gear", "Hand", /obj/item/flashlight/flare/torch)
	// Same precedence as /datum/job/assign_attributes, without running a spawn proc.
	var/datum/attribute_holder/sheet/sheet = job.attribute_sheet
	if(age == AGE_OLD && job.attribute_sheet_old)
		sheet = job.attribute_sheet_old
	else if(age == AGE_ADULT && job.attribute_sheet_adult)
		sheet = job.attribute_sheet_adult
	if(!sheet)
		sheet = job.build_runtime_attribute_sheet()
	add_attributes(groups, assets, sheet)
	for(var/stat_type in GLOB.all_stats)
		var/datum/attribute/stat/stat = GET_ATTRIBUTE_DATUM(stat_type)
		for(var/key in job.stat_ceilings)
			if(key == stat_type || legacy_attribute_stat_path(key) == stat_type)
				codex_fact(groups, "Attribute limits", stat.name, "[job.stat_ceilings[key]]", stat.desc, codex_sprite(assets, stat.icon, stat.icon_state))
	add_experience(groups, job.skill_multipliers)
	for(var/trait in job.traits)
		codex_fact(groups, "Traits", trait, null, GLOB.roguetraits[trait], kind = "trait")
	for(var/trait in job.mind_traits)
		codex_fact(groups, "Mind traits", trait, null, GLOB.roguetraits[trait], kind = "trait")
	for(var/datum/language/lang as anything in job.languages)
		codex_fact(groups, "Languages", initial(lang.name))
	if(job.spell_points)
		codex_fact(groups, "Magic", "Spell points", "[job.spell_points]")
	for(var/datum/action/cooldown/spell/spell as anything in job.spells)
		add_spell_card(groups, assets, "Magic", spell)
	var/list/grants = SSclass_codex.get_grants(job)
	add_source_rows(groups, assets, grants["spawn"])
	var/list/outfits = grants["outfits"]
	var/list/kits = list()
	if(ispath(job.outfit, /datum/outfit))
		kits += list(describe_outfit(outfits[job.outfit], assets, job.outfit_female ? "Standard" : "Equipment"))
	if(ispath(job.outfit_female, /datum/outfit) && job.outfit_female != job.outfit)
		kits += list(describe_outfit(outfits[job.outfit_female], assets, "Female"))
	return list("title" = job.title, "tutorial" = codex_text(job.tutorial), "groups" = groups, "kits" = kits, "assets" = assets)

/datum/class_catalog/proc/add_attributes(list/groups, list/assets, datum/attribute_holder/sheet/sheet, condition)
	if(!sheet)
		return
	var/prefix = condition ? "[condition] · " : ""
	if(ispath(sheet))
		var/path = sheet
		sheet = GLOB.attribute_sheets[path]
		if(!sheet)
			sheet = new path()
			GLOB.attribute_sheets[path] = sheet
	var/list/raw = sheet?.raw_attribute_list
	for(var/stat_type in GLOB.all_stats)
		var/datum/attribute/stat/stat = GET_ATTRIBUTE_DATUM(stat_type)
		var/amount = is_creator_stat(stat_type) ? 0 : (raw?[stat_type] || 0)
		if(amount || !condition)
			codex_fact(groups, "[prefix]Attribute modifiers", stat.name, "[amount > 0 ? "+" : ""][amount]", stat.desc, codex_sprite(assets, stat.icon, stat.icon_state), shorthand = stat.shorthand)
	for(var/path in raw)
		var/datum/attribute/skill/skill = SSskills.all_skills[path]
		var/value = raw[path]
		if(skill && value)
			codex_fact(groups, "[prefix]Skill modifiers", skill.name, "[value > 0 ? "+" : ""][value]", skill.desc, codex_sprite(assets, skill.icon, skill.icon_state), "skill", rank = skill.description_from_level(value))
	if(istype(sheet, /datum/attribute_holder/sheet/job))
		var/datum/attribute_holder/sheet/job/job_sheet = sheet
		for(var/path in raw)
			if(is_creator_stat(path))
				continue
			var/list/variation = job_sheet.attribute_variance[path]
			var/list/adjustment = job_sheet.clamped_adjustment[path]
			var/datum/attribute/attribute = GET_ATTRIBUTE_DATUM(path)
			if(!attribute)
				continue
			if(length(variation) == 2 && (variation[1] || variation[2]))
				codex_fact(groups, "[prefix]Random modifiers", attribute.name, "[variation[1]] … [variation[2]]", attribute.desc)
			if(length(adjustment) && adjustment[1])
				var/cap = isnull(adjustment[2]) ? (ispath(path, SKILL) ? SKILL_MAX : ATTRIBUTE_MAX) : adjustment[2]
				codex_fact(groups, "[prefix]Capped modifiers", attribute.name, "[adjustment[1]] (max [cap])", attribute.desc)
	add_experience(groups, sheet.skill_xp_multipliers, prefix)

/datum/class_catalog/proc/add_experience(list/groups, list/multipliers, prefix = "")
	for(var/key in multipliers)
		var/datum/attribute/skill/skill = SSskills.all_skills[canonical_skill_type(key)]
		if(skill)
			codex_fact(groups, "[prefix]Skill experience", skill.name, "×[multipliers[key]]", skill.desc)
