/// Most heat the clothing on one body part can add, in degrees felt.
#define CLOTHING_HEAT_LOAD_CAP 16
/// Above this share of full soaking clothing keeps out no cold at all.
#define WET_CLOTHING_USELESS 0.5
/// Degrees felt that fully soaked clothing over the whole body takes off in the heat.
#define WET_CLOTHING_COOLING 10
/// Degrees felt that standing in water takes off in the heat.
#define WATER_COOLING 10
/// Degrees felt that a roof overhead takes off in the heat.
#define SHADE_COOLING 5
/// What a cloak with no armour coverage of its own keeps warm.
#define CLOAK_THERMAL_COVERAGE (CHEST|GROIN|ARMS|LEGS)

/// Warmth category of each clothing type, filled the first time a type is created.
GLOBAL_LIST_EMPTY(clothing_warmth_by_type)

/obj/item/clothing
	/// One of the CLOTHING_WARMTH_* categories.
	var/warmth_category

/// Lowest surrounding temperature at which the item still keeps its body parts warm, or null if it keeps none warm.
/obj/item/proc/get_cold_protection_limit()
	return min_cold_protection_temperature || null

/// Body parts the item keeps warm.
/obj/item/proc/get_thermal_coverage()
	return body_parts_covered

/// Degrees the item adds to the heat felt on a body part it covers.
/obj/item/proc/get_heat_load()
	return 0

/// Share of the item soaked through, from 0 to 1.
/obj/item/proc/get_wet_fraction()
	return 0

/// How well, from 0 to 1, the item keeps its body parts warm at this temperature. Full at its cold limit, none a fade span below it, less when wet.
/obj/item/proc/get_cold_protection_fraction(temperature)
	var/cold_limit = get_cold_protection_limit()
	if(isnull(cold_limit))
		return 0
	. = clamp(1 - (cold_limit - temperature) / COLD_PROTECTION_FADE_SPAN, 0, 1)
	var/soaked = get_wet_fraction()
	if(!. || !soaked)
		return
	if(soaked > WET_CLOTHING_USELESS)
		return 0
	return . * (1 - soaked / WET_CLOTHING_USELESS)

/obj/item/clothing/get_thermal_coverage()
	. = body_parts_covered
	if(!. && istype(src, /obj/item/clothing/cloak) && (warmth_category == CLOTHING_WARMTH_PADDED || warmth_category == CLOTHING_WARMTH_FUR))
		return CLOAK_THERMAL_COVERAGE

/// Amulets, medals and metal collars hang on the neck without covering it.
/obj/item/clothing/neck/get_thermal_coverage()
	. = ..()
	if(warmth_category == CLOTHING_WARMTH_METAL)
		. &= ~NECK

/obj/item/clothing/get_heat_load()
	var/static/list/heat_loads = list(0, 3, 8, 16, 8)
	return warmth_category ? heat_loads[warmth_category] : 0

/obj/item/clothing/get_wet_fraction()
	if(!wet || !wet.max_water_stacks)
		return 0
	return clamp(wet.water_stacks / wet.max_water_stacks, 0, 1)

/// Sets the warmth category from the type and the cold limit that goes with it. A cold limit the type sets itself counts only if it is colder.
/obj/item/clothing/proc/apply_warmth_category()
	var/static/list/cold_limits = list(5, -5, -15, -30, 5)
	warmth_category = GLOB.clothing_warmth_by_type[type]
	if(!warmth_category)
		warmth_category = find_warmth_category()
		GLOB.clothing_warmth_by_type[type] = warmth_category
	var/obj/item/clothing/default_type = istype(src, /obj/item/clothing/armor) ? /obj/item/clothing/armor : /obj/item/clothing
	var/category_limit = cold_limits[warmth_category]
	if(min_cold_protection_temperature == initial(default_type.min_cold_protection_temperature))
		min_cold_protection_temperature = category_limit
	else if(!isnull(min_cold_protection_temperature))
		min_cold_protection_temperature = min(min_cold_protection_temperature, category_limit)

/// Works out the warmth category from what the type already says about its material.
/obj/item/clothing/proc/find_warmth_category()
	var/static/list/overrides = list(
		/obj/item/clothing/armor/bellyriding_harness = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/armor/corset = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/armor/regenerating = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/armor/skin_armor = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/armor/vampiric = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/cloak/darkcloak/bear = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/cloak/darkcloak/minotaur = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/cloak/savage = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/cloak/volfmantle = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/gloves/angle = CLOTHING_WARMTH_PADDED,
		/obj/item/clothing/gloves/angle/atgervi = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/gloves/angle/gronn = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/gloves/angle/gronnfur = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/gloves/leather/duelgloves = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/head/crown = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/head/gnomecap = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/head/headband/fur = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/head/helmet/leather/volfhelm = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/head/knitcap = CLOTHING_WARMTH_PADDED,
		/obj/item/clothing/head/mentorhat = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/head/padded/briarthorns = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/head/padded/pestra/keeper = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/head/papakha = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/head/roguehood/ravoxgorget = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/head/roguehood/rousman = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/neck/snscarf = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/shirt/blamellar = CLOTHING_WARMTH_METAL,
		/obj/item/clothing/shirt/ilamellar = CLOTHING_WARMTH_METAL,
		/obj/item/clothing/shirt/undershirt/etrdoublet = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/shoes/boots/leather/reinforced/short = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/wrists/bracers/cloth/monk/aria = CLOTHING_WARMTH_LIGHT,
	)
	var/static/list/fur_words = list("fur", "pelt", "winter", "fleece", "bearskin", "wolfskin")
	var/static/list/padded_words = list("gambeson", "padded", "quilt", "wool", "arming", "aketon", "jupon", "cloak", "mantle", "coat", "poncho", "shawl", "hood", "cowl")
	// Skimpy cuts stay light even when they are quilted.
	var/static/list/thin_words = list("bikini", " bra ")
	var/static/list/not_padded_words = list("surcoat", "petticoat", "waistcoat")
	var/static/list/light_words = list("linen", "silk", "loincloth", "bikini", "kini", "lingerie", "panties", "thong", "dress", "gown", "sheer", "tights", \
		"stocking", "sash", "toga", "rags", "webbing", "undershirt", "shortshirt", "chemise", "garter", "legwear", "armsleeve", "sandal", " bra ", " bras ")
	var/static/list/not_light_words = list("headdress", "brace", "brass", "brayette")

	for(var/check_type = type; check_type && check_type != /obj/item/clothing; check_type = type2parent(check_type))
		if(overrides[check_type])
			return overrides[check_type]

	// The folder after /obj/item/clothing only names the slot, so it is left out.
	var/path_text = copytext("[type]", length("/obj/item/clothing/") + 1)
	var/slash = findtext(path_text, "/")
	path_text = slash ? copytext(path_text, slash + 1) : ""
	var/description = " [replacetext(replacetext(LOWER_TEXT("[path_text] [initial(name)]"), "/", " "), "_", " ")] "

	if(ispath(initial(salvage_result), /obj/item/natural/fur) || warmth_text_has(description, fur_words))
		return CLOTHING_WARMTH_FUR
	if(!initial(sewrepair) && (initial(anvilrepair) || ispath(initial(smeltresult), /obj/item/ingot) || initial(material_category) == ARMOR_MAT_PLATE || initial(material_category) == ARMOR_MAT_CHAINMAIL))
		return CLOTHING_WARMTH_METAL
	if(warmth_text_has(description, thin_words))
		return CLOTHING_WARMTH_LIGHT
	var/armor_text = "[initial(armor_type)]"
	if((findtext(armor_text, "padded") && !findtext(armor_text, "/bad")) || warmth_text_has(description, padded_words, not_padded_words))
		return CLOTHING_WARMTH_PADDED
	if(ispath(initial(salvage_result), /obj/item/natural/silk) || warmth_text_has(description, light_words, not_light_words))
		return CLOTHING_WARMTH_LIGHT
	return CLOTHING_WARMTH_NORMAL

/// TRUE if the text holds any of the words once the excluded words are taken out.
/proc/warmth_text_has(haystack, list/words, list/excluded_words)
	for(var/excluded in excluded_words)
		haystack = replacetext(haystack, excluded, " ")
	for(var/word in words)
		if(findtext(haystack, word))
			return TRUE
	return FALSE

/// Worn items that count for warmth.
/mob/living/carbon/human/proc/get_thermal_items()
	. = list()
	for(var/obj/item/worn in list(head, wear_mask, wear_neck, cloak, wear_armor, wear_shirt, wear_pants, shoes, gloves, wear_wrists))
		. += worn

/// Share of the body, from 0 to 1, kept warm at this temperature. Each body part counts only its best item.
/mob/living/carbon/human/proc/get_graded_cold_protection(temperature)
	var/static/list/body_part_flags = list(HEAD, NECK, CHEST, GROIN, LEG_LEFT, LEG_RIGHT, FOOT_LEFT, FOOT_RIGHT, ARM_LEFT, ARM_RIGHT, HAND_LEFT, HAND_RIGHT)
	var/list/best_by_part = list()
	for(var/obj/item/worn as anything in get_thermal_items())
		var/fraction = worn.get_cold_protection_fraction(temperature)
		if(!fraction)
			continue
		var/coverage = worn.get_thermal_coverage()
		for(var/part in body_part_flags)
			if((coverage & part) && fraction > best_by_part["[part]"])
				best_by_part["[part]"] = fraction
	. = 0
	for(var/part in body_part_flags)
		var/fraction = best_by_part["[part]"]
		if(fraction)
			. += fraction * get_coverage_weight(part)
	. = min(., 1)

/// Degrees warm clothing adds to the heat felt, weighted by the body parts it covers.
/mob/living/carbon/human/proc/get_clothing_heat_load()
	var/static/list/body_part_flags = list(HEAD, NECK, CHEST, GROIN, LEG_LEFT, LEG_RIGHT, FOOT_LEFT, FOOT_RIGHT, ARM_LEFT, ARM_RIGHT, HAND_LEFT, HAND_RIGHT)
	var/list/coverages = list()
	var/list/loads = list()
	for(var/obj/item/worn as anything in get_thermal_items())
		var/heat_load = worn.get_heat_load()
		if(!heat_load)
			continue
		coverages += worn.get_thermal_coverage()
		loads += heat_load
	. = 0
	if(!length(loads))
		return
	for(var/part in body_part_flags)
		var/part_load = 0
		for(var/i in 1 to length(loads))
			if(coverages[i] & part)
				part_load += loads[i]
		if(part_load)
			. += min(part_load, CLOTHING_HEAT_LOAD_CAP) * get_coverage_weight(part)

/// Degrees wet clothing takes off the heat felt.
/mob/living/carbon/human/proc/get_wet_cooling()
	. = 0
	for(var/obj/item/worn as anything in get_thermal_items())
		var/soaked = worn.get_wet_fraction()
		if(soaked)
			. += soaked * get_coverage_weight(worn.get_thermal_coverage()) * WET_CLOTHING_COOLING
	. = min(., WET_CLOTHING_COOLING)

/// The surrounding temperature as the body feels it. Warm water it soaks in replaces the air. Above the comfort band warm clothing adds heat; wet clothes, water and shade take it off.
/mob/living/carbon/human/proc/get_felt_temperature(loc_temp, turf/location)
	var/soaking_temperature = get_soaking_temperature(location)
	if(!isnull(soaking_temperature))
		return soaking_temperature
	if(loc_temp <= AMBIENT_COMFORT_MAX)
		return loc_temp
	var/felt = loc_temp + get_clothing_heat_load() - get_wet_cooling()
	if(istype(location, /turf/open/water))
		felt -= WATER_COOLING
	if(location && (!location.outdoor_effect || location.outdoor_effect.weatherproof))
		felt -= SHADE_COOLING
	return max(felt, AMBIENT_COMFORT_MAX)

#undef CLOTHING_HEAT_LOAD_CAP
#undef WET_CLOTHING_USELESS
#undef WET_CLOTHING_COOLING
#undef WATER_COOLING
#undef SHADE_COOLING
#undef CLOAK_THERMAL_COVERAGE
