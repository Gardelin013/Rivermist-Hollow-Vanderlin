GLOBAL_VAR_INIT(artifact_crafting_enabled, TRUE)
GLOBAL_VAR_INIT(artifact_loot_enabled, TRUE)
GLOBAL_VAR_INIT(artifact_loot_chance, 1)
GLOBAL_VAR_INIT(artifact_secondary_damage, 0)
GLOBAL_VAR_INIT(artifact_repeating_emote, FALSE)
GLOBAL_VAR_INIT(artifact_repeating_speech, FALSE)
GLOBAL_VAR_INIT(artifact_sharing_sensation, FALSE)
GLOBAL_VAR_INIT(artifact_following, FALSE)

/proc/artifact_localize(mob/reader, russian, english)
	return get_preferred_ui_language(reader) == "ru" ? russian : english

/proc/artifact_roll_ceiling(rarity)
	var/progress = clamp(rarity, ARTIFACT_RARITY_COMMON, ARTIFACT_RARITY_LEGENDARY) / ARTIFACT_RARITY_LEGENDARY
	return round(ARTIFACT_MIN_ROLLED_NUMBER + (ARTIFACT_MAX_ROLLED_NUMBER - ARTIFACT_MIN_ROLLED_NUMBER) * progress ** 2 + 0.5)

/proc/artifact_roll_floor(rarity)
	var/ceiling = artifact_roll_ceiling(rarity)
	var/progress = clamp(rarity, ARTIFACT_RARITY_COMMON, ARTIFACT_RARITY_LEGENDARY) / ARTIFACT_RARITY_LEGENDARY
	return clamp(round(ceiling * (0.35 + 0.30 * progress)), ARTIFACT_MIN_ROLLED_NUMBER, ceiling)

/proc/artifact_debuff_ceiling(rarity)
	var/ceiling = artifact_roll_ceiling(rarity)
	return clamp(round(ceiling * 0.35 + 2), ARTIFACT_MIN_ROLLED_NUMBER, 26)

/// Hard caps in seconds apply after attunement and overload, including manually configured items.
/proc/artifact_cooldown_ceiling(rarity)
	var/static/list/limits = list(ARTIFACT_MAX_ACTIVATION_SECONDS, 600, 360, 240, 150, 90)
	return limits[clamp(round(rarity), ARTIFACT_RARITY_COMMON, ARTIFACT_RARITY_LEGENDARY)]

/// Exhaust makes the slower of two rolls more likely, without changing the displayed bounds.
/proc/artifact_roll_cooldown(rarity, exhaust)
	var/maximum = artifact_cooldown_ceiling(rarity)
	var/first = rand(ARTIFACT_MIN_ACTIVATION_SECONDS, maximum)
	var/second = rand(ARTIFACT_MIN_ACTIVATION_SECONDS, maximum)
	return prob(clamp(exhaust, 0, 100)) ? max(first, second) : min(first, second)

/// Entries may also specify a legacy preset key and a minimum roll.
/// Localized field labels and domain limits. The generation limit is also bounded by rarity.
/proc/artifact_parameter_catalog()
	var/static/list/parameters = list(
		"duration" = list("Duration (s)", "Длительность (с)", 900),
		"delay" = list("Interval (s)", "Интервал (с)", 900),
		"ward_seconds" = list("Emergency ward (s)", "Экстренная защита (с)", 8),
		"damage" = list("Damage", "Урон", 1000),
		"burn" = list("Burn damage or healing", "Ожоги", 1000),
		"healing" = list("Healing", "Лечение", 1000),
		"guard" = list("Damage absorbed", "Поглощение урона", 1000),
		"stamina" = list("Stamina", "Выносливость", 1000),
		"health" = list("Maximum health", "Максимальное здоровье", 1000),
		"mana" = list("Mana", "Мана", 1000),
		"penetration" = list("Armor penetration", "Пробитие брони", 100),
		"percent" = list("Modifier (%)", "Изменение (%)", 100),
		"chance" = list("Chance (%)", "Шанс (%)", 100),
		"radius" = list("Radius (tiles)", "Радиус (клетки)", 5),
		"distance" = list("Distance (tiles)", "Дистанция (клетки)", 6),
		"charges" = list("Charges", "Заряды", 1000),
		"bolts" = list("Darts", "Снаряды", 8),
		"stacks" = list("Fire or poison stacks", "Стаки огня или яда", 20),
		"volume" = list("Sound volume", "Громкость", 100),
		"arousal" = list("Sensory intensity", "Интенсивность ощущения", 100),
		"temperature" = list("Temperature change", "Изменение температуры", 5),
		"tick_nutrition" = list("Nutrition per second", "Расход сытости в секунду", 2, "nutrition", 1),
		"tick_damage" = list("Toxin per second per dose", "Токсины в секунду за дозу", 3, "damage", 1),
		"poison_stacks" = list("Maximum venom doses", "Максимум доз яда", 3, "stacks"),
		"poison_seconds" = list("Poison duration (s)", "Длительность отравления (с)", 12, "duration"),
		"control_seconds" = list("Control duration (s)", "Длительность контроля (с)", ARTIFACT_MAX_CONTROL_SECONDS, "duration"),
	)
	return parameters

/proc/artifact_parameter_min(list/definition)
	return length(definition) >= 5 ? definition[5] : ARTIFACT_MIN_ROLLED_NUMBER

/proc/artifact_parameter_value(list/definition, value)
	if(istext(value))
		value = text2num(value)
	if(isnum(value))
		return clamp(round(value + 0.5), artifact_parameter_min(definition), definition[3])

/proc/artifact_parameter_fields(datum/artifact_effect/entry)
	var/names = initial(entry.numeric_fields)
	return names ? splittext(names, " ") : null

/// Limits for automatic rolls only. Explicit preset values keep their original field limits.
/proc/artifact_field_ceiling(datum/artifact_effect/entry, field, rarity, field_max)
	if(ispath(entry, /datum/artifact_debuff))
		return min(artifact_debuff_ceiling(rarity), field_max)
	if(entry == /datum/artifact_effect/passive/recovery && field == "delay")
		return 36 - 2 * rarity
	var/static/list/passive_limits = list(
		/datum/artifact_effect/passive/damage = 10,
		/datum/artifact_effect/passive/penetration = 18,
		/datum/artifact_effect/passive/armor = 6,
		/datum/artifact_effect/passive/health = 24,
		/datum/artifact_effect/passive/evasion = 20,
		/datum/artifact_effect/passive/recovery = 6,
	)
	var/limit = passive_limits[entry]
	if(limit)
		return min(field_max, ARTIFACT_MIN_ROLLED_NUMBER + round((limit - ARTIFACT_MIN_ROLLED_NUMBER) * rarity / ARTIFACT_RARITY_LEGENDARY))
	return min(field_max, artifact_roll_ceiling(rarity))

/// Keep only fields owned by selected effects. With a rarity, fill missing numbers once.
/proc/artifact_prepare_numbers(list/effects, list/debuffs, list/saved, rarity = 0, floor_bonus_percent = 0)
	var/list/numbers = list()
	var/list/catalog = artifact_parameter_catalog()
	var/floor = rarity ? artifact_roll_floor(rarity) : 0
	for(var/datum/artifact_effect/entry as anything in effects + debuffs)
		var/list/fields = artifact_parameter_fields(entry)
		if(!length(fields))
			continue
		var/id = "[entry]"
		var/is_debuff = ispath(entry, /datum/artifact_debuff)
		var/list/explicit_numbers = saved?[id]
		var/list/values = list()
		for(var/field in fields)
			var/list/definition = catalog[field]
			var/value
			if(islist(explicit_numbers))
				var/raw = explicit_numbers[field]
				if(isnull(raw) && length(definition) >= 4)
					raw = explicit_numbers[definition[4]]
				value = artifact_parameter_value(definition, raw)
			if(isnull(value) && rarity)
				var/field_min = artifact_parameter_min(definition)
				var/roll_high = max(field_min, artifact_field_ceiling(entry, field, rarity, definition[3]))
				var/roll_low = field_min
				if(entry == /datum/artifact_effect/passive/recovery && field == "delay")
					roll_low = roll_high - 10
				else if(!is_debuff)
					roll_low = clamp(min(floor, round(roll_high * 0.65)), field_min, roll_high)
					if(floor_bonus_percent > 0)
						roll_low = clamp(round(roll_low * (1 + clamp(floor_bonus_percent, 0, 30) / 100)), field_min, roll_high)
				value = rand(roll_low, roll_high)
			if(!isnull(value))
				values[field] = value
		if(length(values))
			numbers[id] = values
	return numbers

/proc/artifact_skill_tier(mob/living/user, skill)
	if(!user)
		return 0
	return clamp(round((GET_MOB_SKILL_VALUE(user, skill) || 0) / SKILL_LEVEL_NOVICE), 0, ARTIFACT_RARITY_LEGENDARY)

/proc/artifact_core_label(mob/reader, label)
	if(label == "Эфирное ядро")
		return artifact_localize(reader, label, "Aether core")
	if(label == "Природный резонанс")
		return artifact_localize(reader, label, "Natural resonance")
	var/prefix = "Ядро из "
	if(findtextEx(label, prefix) == 1)
		return artifact_localize(reader, label, "Core made from [copytext(label, length(prefix) + 1)]")
	return label
