GLOBAL_LIST_EMPTY(artifact_saved_presets)
GLOBAL_VAR_INIT(artifact_presets_loaded, FALSE)
GLOBAL_VAR_INIT(artifact_presets_readable, TRUE)

/proc/artifact_number(value, fallback, min_value, max_value)
	if(istext(value))
		value = text2num(value)
	return isnum(value) ? clamp(round(value), min_value, max_value) : fallback

/proc/artifact_color(value)
	if(!istext(value) || !length(value))
		return null
	var/static/regex/color_pattern = regex(@"^#[A-Fa-f0-9]{6}$")
	return color_pattern.Find(value) ? uppertext(value) : null

/proc/artifact_limited_text(value, max_length, fallback = "")
	return istext(value) ? trim(copytext_char(value, 1, max_length + 1)) : fallback

/proc/artifact_preset_name(value)
	var/name = artifact_limited_text(value, 64)
	return trim(replacetext(replacetext(name, ascii2text(13), " "), "\n", " "))

/proc/artifact_height(value)
	if(istext(value))
		value = text2num(value)
	if(!isnum(value))
		return ARTIFACT_MIN_HEIGHT
	return clamp(round(value * 20 + 0.5) / 20, ARTIFACT_MIN_HEIGHT, ARTIFACT_MAX_HEIGHT)

/proc/artifact_resonance_text(raw)
	var/line = artifact_limited_text(raw, 140)
	return trim(replacetext(replacetext(replacetext(line, ascii2text(13), " "), ascii2text(10), " "), ascii2text(9), " "))

/proc/artifact_settings(list/options, rarity = ARTIFACT_RARITY_COMMON)
	var/mode = options?["resonance"]
	var/custom_pair = istext(mode) && (mode in artifact_resonances())
	if(!custom_pair && mode != "none")
		mode = "auto"
	var/configured_seconds = artifact_number(options?["cooldown_seconds"], 0, 0, artifact_cooldown_ceiling(rarity))
	var/list/saved_numbers = options?["effect_numbers"]
	return list(
		"core_type" = artifact_limited_text(options?["core_type"], 80, "Эфирное ядро") || "Эфирное ядро",
		"stability" = artifact_number(options?["stability"], 75, 0, 100),
		"exhaust" = artifact_number(options?["exhaust"], 25, 0, 100),
		"value" = artifact_number(options?["value"], 0, 0, 20000),
		"story_text" = artifact_limited_text(options?["story_text"], 600),
		"whisper_word" = artifact_limited_text(options?["whisper_word"], 36, "резонанс") || "резонанс",
		"chest_size" = artifact_number(options?["chest_size"], 2, MIN_BREASTS_SIZE, ARTIFACT_MAX_BREASTS_SIZE),
		"belly_size" = artifact_number(options?["belly_size"], 1, MIN_BELLY_SIZE, ARTIFACT_MAX_BELLY_SIZE),
		"butt_size" = artifact_number(options?["butt_size"], 2, MIN_BUTT_SIZE, ARTIFACT_MAX_BUTT_SIZE),
		"growth" = artifact_number(options?["growth"], 2, 1, ARTIFACT_MAX_BREASTS_SIZE),
		"height" = artifact_height(options?["height"]),
		"effect_numbers" = islist(saved_numbers) ? saved_numbers.Copy() : list(),
		"activation_style" = artifact_normalize_activation(options?["activation_style"]),
		"resonance" = mode,
		"resonance_ru" = custom_pair ? artifact_resonance_text(options?["resonance_ru"]) : "",
		"resonance_en" = custom_pair ? artifact_resonance_text(options?["resonance_en"]) : "",
		"spell_visibility" = artifact_number(options?["spell_visibility"], ARTIFACT_SPELL_UNTIL_IDENTIFIED, ARTIFACT_SPELL_UNTIL_IDENTIFIED, ARTIFACT_SPELL_ALWAYS_HIDDEN),
		"affinity_pool" = artifact_number(options?["affinity_pool"], NONE, NONE, ARTIFACT_POOL_STANDARD),
		// Missing on natural items and legacy presets. Never bake workshop bonuses into a recovered core.
		"base_affinity" = artifact_number(options?["base_affinity"], null, NONE, ARTIFACT_POOL_STANDARD),
		"base_stability" = artifact_number(options?["base_stability"], null, 0, 100),
		"base_exhaust" = artifact_number(options?["base_exhaust"], null, 0, 100),
		"crafted_by" = artifact_limited_text(options?["crafted_by"], 64),
		"direction_chance" = artifact_number(options?["direction_chance"], 75, 0, 100),
		"preferred_event" = artifact_number(options?["preferred_event"], NONE, NONE, 4095),
		"preferred_school" = artifact_limited_text(options?["preferred_school"], 64),
		"floor_bonus_percent" = artifact_number(options?["floor_bonus_percent"], 0, 0, 30),
		// Zero keeps automatic scaling for an existing preset or a newly generated core.
		"cooldown_seconds" = configured_seconds ? max(configured_seconds, ARTIFACT_MIN_ACTIVATION_SECONDS) : 0,
	)

/proc/artifact_valid_selection(item_type, rarity, pools, list/effects, list/debuffs)
	if(!ispath(item_type, /obj/item) || !pools || !islist(effects) || !length(effects) || length(effects) > rarity || !islist(debuffs) || length(debuffs) > rarity)
		return FALSE
	return artifact_valid_choices(effects, artifact_available_effects(item_type, pools)) && artifact_valid_choices(debuffs, artifact_available_debuffs(item_type, pools))

/// Older designs counted this ERP distortion as a positive slot.
/proc/artifact_migrate_breath(list/effects, list/debuffs, rarity)
	var/index = effects?.Find(/datum/artifact_effect/erp/breath)
	if(!index || !islist(debuffs))
		return
	effects[index] = /datum/artifact_effect/erp/voice_resonance
	if(length(debuffs) < rarity)
		debuffs |= /datum/artifact_debuff/erp_breath

/proc/artifact_valid_choices(list/chosen, list/eligible)
	var/list/seen = list()
	for(var/path in chosen)
		if((path in seen) || !(path in eligible))
			return FALSE
		seen += path
	return TRUE

/proc/artifact_paths(list/raw_paths)
	var/list/paths = list()
	for(var/entry in raw_paths)
		var/path = istext(entry) ? text2path(entry) : entry
		if(!ispath(path) || (path in paths))
			return null
		paths += path
	return paths

/proc/artifact_make_design(item_type, rarity, pools, mask, tint, list/effects, list/debuffs, list/settings)
	var/list/options = artifact_settings(settings, rarity)
	options["effect_numbers"] = artifact_prepare_numbers(effects, debuffs, options["effect_numbers"])
	return list(
		"item_type" = item_type,
		"rarity" = rarity,
		"pool_flags" = pools,
		"visual_mask" = artifact_normalize_mask(mask),
		"mask_color" = tint,
		"effects" = effects.Copy(),
		"debuffs" = debuffs.Copy(),
		"settings" = options,
	)

/proc/artifact_parse_design(list/raw)
	if(!islist(raw) || !islist(raw["effects"]) || !islist(raw["debuffs"]))
		return
	var/item_type = text2path(raw["item_type"])
	var/rarity = artifact_number(raw["rarity"], 0, 0, ARTIFACT_RARITY_LEGENDARY)
	var/pools = artifact_number(raw["pool_flags"], 0, 0, ARTIFACT_POOL_ALL)
	var/mask = artifact_normalize_mask(raw["visual_mask"])
	var/list/effects = artifact_paths(raw["effects"])
	var/list/debuffs = artifact_paths(raw["debuffs"])
	artifact_migrate_breath(effects, debuffs, rarity)
	if(!rarity || !artifact_valid_selection(item_type, rarity, pools, effects, debuffs))
		return
	var/list/settings = islist(raw["settings"]) ? raw["settings"] : null
	var/list/design = artifact_make_design(item_type, rarity, pools, mask, artifact_color(raw["mask_color"]), effects, debuffs, settings)
	if(isnull(raw["parameter_version"]) || raw["parameter_version"] == 1)
		artifact_preserve_legacy_numbers(design, settings?["effect_numbers"])
	return design

/// A file can contain both reviewed and untouched presets. Never reinterpret healing as seconds
/// or penetration as damage. Keep the original fields until an admin chooses the new tuning.
/proc/artifact_preserve_legacy_numbers(list/design, list/saved)
	if(!islist(saved))
		return
	var/static/list/old_fields = list(
		/datum/artifact_effect/edge/ethereal = "penetration",
		/datum/artifact_effect/sweet/comfort = "burn healing",
		/datum/artifact_effect/mechanism/overclock = "chance stamina duration guard",
		/datum/artifact_effect/dark/lose_target = "duration radius",
		/datum/artifact_effect/mirror/crack = "duration percent",
		/datum/artifact_effect/luck/miss = "chance",
	)
	var/list/catalog = artifact_parameter_catalog()
	var/list/numbers = design["settings"]["effect_numbers"]
	var/list/review = list()
	for(var/datum/artifact_effect/entry as anything in design["effects"])
		var/id = "[entry]"
		var/list/original = saved[id]
		if(!old_fields[entry] || !islist(original) || !length(original))
			continue
		var/list/previous = splittext(old_fields[entry], " ")
		var/list/values = numbers[id] || list()
		if(length(values - previous))
			continue
		var/list/missing = artifact_parameter_fields(entry) - previous
		if(entry == /datum/artifact_effect/dark/lose_target && isnull(values["radius"]))
			missing |= "radius"
		if(!length(missing))
			continue
		for(var/field in previous)
			var/amount = artifact_parameter_value(catalog[field], original[field])
			if(!isnull(amount))
				values[field] = amount
		if(length(values))
			numbers[id] = values
			review[entry] = missing
	if(length(review))
		design["review_fields"] = review

/proc/artifact_serialize_design(list/design)
	var/list/data = design.Copy()
	data["parameter_version"] = design["review_fields"] ? 1 : 2
	data -= "review_fields"
	data["item_type"] = "[design["item_type"]]"
	for(var/key in list("effects", "debuffs"))
		var/list/paths = list()
		for(var/path in design[key])
			paths += "[path]"
		data[key] = paths
	return data

/datum/component/artifact/proc/export_design()
	var/obj/item/item = parent
	var/list/positive = list()
	var/list/negative = list()
	for(var/datum/artifact_effect/effect as anything in effects)
		positive += effect.type
	for(var/datum/artifact_debuff/debuff as anything in debuffs)
		negative += debuff.type
	var/list/options = settings.Copy()
	options["value"] = estimated_value
	options["cooldown_seconds"] = activation_seconds
	return artifact_make_design(item.type, rarity, pool_flags, visual_mask, color_override, positive, negative, options)

/proc/artifact_apply_design(obj/item/item, list/design)
	if(QDELETED(item) || !islist(design) || design["review_fields"] || !artifact_valid_selection(item.type, design["rarity"], design["pool_flags"], design["effects"], design["debuffs"]))
		return
	var/datum/component/artifact/existing = item.GetComponent(/datum/component/artifact)
	qdel(existing)
	if(QDELETED(item))
		return
	return item.AddComponent(/datum/component/artifact, design["rarity"], design["pool_flags"], design["visual_mask"], design["mask_color"], design["effects"], design["debuffs"], FALSE, design["settings"])

/proc/artifact_spawn_design(turf/location, list/design)
	var/item_type = design["item_type"]
	if(!location || design["review_fields"] || !artifact_valid_selection(item_type, design["rarity"], design["pool_flags"], design["effects"], design["debuffs"]))
		return
	var/obj/item/item = new item_type(location)
	if(QDELETED(item) || item.type != item_type)
		return
	if(!artifact_apply_design(item, design))
		qdel(item)
		return
	return item

/proc/artifact_read_preset_file(filename)
	try
		var/list/decoded = json_decode(file2text(filename))
		if(!islist(decoded))
			return
		var/list/raw
		if(isnum(decoded["version"]))
			if(decoded["version"] != 1 || !islist(decoded["presets"]))
				return
			raw = decoded["presets"]
		else
			raw = decoded
		var/list/presets = list()
		for(var/name in raw)
			var/list/design = artifact_parse_design(raw[name])
			if(!istext(name) || !length(name) || !design)
				return
			presets[name] = design
		return presets
	catch(var/exception/error)
		log_world("Artifact presets: could not parse [filename]: [error]")
		return

/proc/load_artifact_presets()
	if(GLOB.artifact_presets_loaded)
		return GLOB.artifact_presets_readable
	GLOB.artifact_presets_loaded = TRUE
	if(!fexists(ARTIFACT_PRESETS_FILE) && !fexists(ARTIFACT_PRESETS_BACKUP))
		return TRUE
	var/list/presets
	if(fexists(ARTIFACT_PRESETS_FILE))
		presets = artifact_read_preset_file(ARTIFACT_PRESETS_FILE)
	if(isnull(presets) && fexists(ARTIFACT_PRESETS_BACKUP))
		presets = artifact_read_preset_file(ARTIFACT_PRESETS_BACKUP)
		if(!isnull(presets))
			log_world("Artifact presets: recovered the last readable backup.")
	if(isnull(presets))
		GLOB.artifact_presets_readable = FALSE
		log_world("Artifact presets: both the data file and its backup are unreadable.")
		return FALSE
	GLOB.artifact_saved_presets = presets
	return TRUE

/proc/artifact_write_presets(list/presets)
	var/list/serialized = list()
	for(var/name in presets)
		serialized[name] = artifact_serialize_design(presets[name])
	var/payload = json_encode(list("version" = 1, "presets" = serialized))
	fdel(ARTIFACT_PRESETS_STAGE)
	if(!text2file(payload, ARTIFACT_PRESETS_STAGE) || isnull(artifact_read_preset_file(ARTIFACT_PRESETS_STAGE)))
		return FALSE
	if(fexists(ARTIFACT_PRESETS_FILE) && !isnull(artifact_read_preset_file(ARTIFACT_PRESETS_FILE)) && !fcopy(ARTIFACT_PRESETS_FILE, ARTIFACT_PRESETS_BACKUP))
		return FALSE
	if(!fcopy(ARTIFACT_PRESETS_STAGE, ARTIFACT_PRESETS_FILE))
		return FALSE
	fdel(ARTIFACT_PRESETS_STAGE)
	GLOB.artifact_saved_presets = presets
	return TRUE

/proc/save_artifact_preset(preset_name, list/design)
	preset_name = artifact_preset_name(preset_name)
	if(!length(preset_name) || !load_artifact_presets() || !artifact_valid_selection(design["item_type"], design["rarity"], design["pool_flags"], design["effects"], design["debuffs"]))
		return FALSE
	var/list/presets = GLOB.artifact_saved_presets.Copy()
	presets[preset_name] = design
	return artifact_write_presets(presets)

/proc/delete_artifact_preset(preset_name)
	if(!load_artifact_presets() || !(preset_name in GLOB.artifact_saved_presets))
		return FALSE
	var/list/presets = GLOB.artifact_saved_presets.Copy()
	presets -= preset_name
	return artifact_write_presets(presets)
