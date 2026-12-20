/// Clothing lands in the expected warmth category, and a cold limit a type sets itself counts only when it is colder than the category.
/datum/unit_test/clothing_warmth_categories

/datum/unit_test/clothing_warmth_categories/Run()
	var/list/expected = list(
		/obj/item/clothing/cloak/raincloak/furcloak = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/armor/gambeson/winter_coat = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/armor/cuirass = CLOTHING_WARMTH_METAL,
		/obj/item/clothing/shirt/undershirt/colored/uncolored = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/armor/gambeson = CLOTHING_WARMTH_PADDED,
		/obj/item/clothing/shoes/boots/leather = CLOTHING_WARMTH_NORMAL,
		/obj/item/clothing/armor/gambeson/bikini = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/armor/gambeson/bikini/bra = CLOTHING_WARMTH_LIGHT,
		/obj/item/clothing/armor/leather/jacket/silk_coat = CLOTHING_WARMTH_PADDED,
		/obj/item/clothing/neck/snscarf = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/head/gnomecap = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/cloak/savage = CLOTHING_WARMTH_FUR,
		/obj/item/clothing/armor/gambeson/hunts = CLOTHING_WARMTH_PADDED,
	)
	for(var/item_type in expected)
		var/obj/item/clothing/item = allocate(item_type)
		TEST_ASSERT_EQUAL(item.warmth_category, expected[item_type], "[item_type] has the wrong warmth category")

	var/obj/item/clothing/armor/cuirass/cuirass = allocate(/obj/item/clothing/armor/cuirass)
	TEST_ASSERT_EQUAL(cuirass.min_cold_protection_temperature, 5, "A plain cuirass did not take the metal cold limit")
	var/obj/item/clothing/armor/gambeson/gambeson = allocate(/obj/item/clothing/armor/gambeson)
	TEST_ASSERT_EQUAL(gambeson.min_cold_protection_temperature, -15, "A plain gambeson did not take the padded cold limit")
	var/obj/item/clothing/cloak/raincloak/furcloak/fur_cloak = allocate(/obj/item/clothing/cloak/raincloak/furcloak)
	TEST_ASSERT_EQUAL(fur_cloak.min_cold_protection_temperature, -30, "The fur cloak did not take the fur cold limit over its own warmer one")
	var/obj/item/clothing/armor/gambeson/winter_coat/winter_coat = allocate(/obj/item/clothing/armor/gambeson/winter_coat)
	TEST_ASSERT_EQUAL(winter_coat.min_cold_protection_temperature, -40, "The winter coat lost its own cold limit")

/// Soaked clothing keeps out no cold.
/datum/unit_test/wet_clothing_warmth

/datum/unit_test/wet_clothing_warmth/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/armor/gambeson/heavy/gambeson = allocate(/obj/item/clothing/armor/gambeson/heavy)
	TEST_ASSERT(human.equip_to_slot_or_del(gambeson, ITEM_SLOT_ARMOR), "Could not put on the gambeson")
	TEST_ASSERT(human.get_cold_protection(-10) > 0, "A dry gambeson keeps out no cold at -10")

	var/dry_fraction = gambeson.get_cold_protection_fraction(-10)
	gambeson.wet.add_water(-gambeson.wet.max_water_stacks / 4)
	var/damp_fraction = gambeson.get_cold_protection_fraction(-10)
	TEST_ASSERT(damp_fraction > 0 && damp_fraction < dry_fraction, "A damp gambeson does not protect partly")

	gambeson.wet.add_water(-gambeson.wet.max_water_stacks)
	TEST_ASSERT_EQUAL(gambeson.get_cold_protection_fraction(-10), 0, "A soaked gambeson still protects")
	TEST_ASSERT_EQUAL(human.get_cold_protection(-10), 0, "A soaked gambeson still keeps out cold")

/// Below its cold limit an item's warmth fades out over the fade span.
/datum/unit_test/cold_protection_fade

/datum/unit_test/cold_protection_fade/Run()
	var/obj/item/clothing/armor/gambeson/heavy/gambeson = allocate(/obj/item/clothing/armor/gambeson/heavy)
	var/limit = gambeson.min_cold_protection_temperature
	TEST_ASSERT_EQUAL(gambeson.get_cold_protection_fraction(limit), 1, "A padded item does not protect fully at its limit")
	var/partial = gambeson.get_cold_protection_fraction(limit - 4)
	TEST_ASSERT(partial > 0 && partial < 1, "A padded item 4 degrees below its limit does not protect partly")
	TEST_ASSERT_EQUAL(gambeson.get_cold_protection_fraction(limit - COLD_PROTECTION_FADE_SPAN), 0, "A padded item still protects a full fade span below its limit")
	TEST_ASSERT_EQUAL(gambeson.get_cold_protection_fraction(limit - COLD_PROTECTION_FADE_SPAN - 5), 0, "A padded item protects far below its limit")

	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	TEST_ASSERT(human.equip_to_slot_or_del(gambeson, ITEM_SLOT_ARMOR), "Could not put on the gambeson")
	var/full = human.get_cold_protection(limit)
	TEST_ASSERT(full > 0, "The worn gambeson keeps out no cold at its limit")
	var/body_partial = human.get_cold_protection(limit - 4)
	TEST_ASSERT(body_partial > 0 && body_partial < full, "The body is not partly protected 4 degrees below the limit")
	TEST_ASSERT_EQUAL(human.get_cold_protection(limit - COLD_PROTECTION_FADE_SPAN), 0, "The body is still protected a full fade span below the limit")

/// Cold and heat from the surroundings stop at the health floor; fire does not count as surroundings.
/datum/unit_test/environment_temperature_health_floor

/datum/unit_test/environment_temperature_health_floor/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	var/datum/species/species = human.dna.species
	var/floor = human.maxHealth * ENVIRONMENT_TEMPERATURE_HEALTH_FLOOR

	human.bodytemperature = BODYTEMP_MAX_TEMPERATURE
	TEST_ASSERT(human.can_take_environment_temperature_damage(), "A healthy body counts as being at the health floor")

	human.adjustToxLoss(human.health - floor + 1)
	human.updatehealth()
	TEST_ASSERT(human.health <= floor, "Could not bring the body down to the floor")
	TEST_ASSERT(!human.can_take_environment_temperature_damage(), "A body at the health floor may still be hurt by the surroundings")
	var/burn_before = human.getFireLoss()
	for(var/i in 1 to 30)
		species.handle_temperature_effects(human)
	TEST_ASSERT_EQUAL(human.getFireLoss(), burn_before, "Body heat kept burning a body at the health floor")

	human.bodytemperature = BODYTEMP_MIN_TEMPERATURE
	for(var/i in 1 to 30)
		species.handle_temperature_effects(human)
	TEST_ASSERT_EQUAL(human.getFireLoss(), burn_before, "Body cold kept harming a body at the health floor")
	TEST_ASSERT(human.stat < UNCONSCIOUS, "Cold or heat knocked the body out")

/// Frostbite and heatstroke climb through their stages while the body stays too cold or too hot, and fade with warmth or cooling.
/datum/unit_test/temperature_exposure_stages

/datum/unit_test/temperature_exposure_stages/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	var/cold_type = /datum/status_effect/debuff/temperature_exposure/cold
	var/heat_type = /datum/status_effect/debuff/temperature_exposure/heat

	human.update_cold_exposure(TRUE, EXPOSURE_STAGE_1 - 1)
	TEST_ASSERT_NULL(human.has_status_effect(cold_type), "Frostbite started before its first stage")
	human.update_cold_exposure(TRUE, 1)
	check_stage(human, cold_type, 1)
	human.update_cold_exposure(TRUE, EXPOSURE_STAGE_2 - EXPOSURE_STAGE_1)
	check_stage(human, cold_type, 2)
	TEST_ASSERT(human.has_actionspeed_modifier(/datum/actionspeed_modifier/numb_hands), "Numb hands do not slow actions")
	human.update_cold_exposure(TRUE, EXPOSURE_STAGE_3 - EXPOSURE_STAGE_2)
	check_stage(human, cold_type, 3)
	TEST_ASSERT(HAS_TRAIT(human, TRAIT_PARALYSIS_L_ARM) || HAS_TRAIT(human, TRAIT_PARALYSIS_R_ARM), "No arm froze stiff at the last stage")

	human.update_cold_exposure(FALSE, 1 MINUTES)
	check_stage(human, cold_type, 2)
	TEST_ASSERT(!HAS_TRAIT(human, TRAIT_PARALYSIS_L_ARM) && !HAS_TRAIT(human, TRAIT_PARALYSIS_R_ARM), "The frozen arm did not thaw")
	human.update_cold_exposure(FALSE, 2 MINUTES)
	check_stage(human, cold_type, 1)
	TEST_ASSERT(!human.has_actionspeed_modifier(/datum/actionspeed_modifier/numb_hands), "Numb hands outlasted their stage")
	human.update_cold_exposure(FALSE, 1 MINUTES)
	TEST_ASSERT_NULL(human.has_status_effect(cold_type), "Frostbite did not fade with warmth")
	TEST_ASSERT_EQUAL(human.cold_exposure, 0, "Cold exposure did not fall to zero")

	human.update_heat_exposure(TRUE, EXPOSURE_STAGE_1)
	check_stage(human, heat_type, 1)
	human.update_heat_exposure(TRUE, EXPOSURE_STAGE_2 - EXPOSURE_STAGE_1)
	check_stage(human, heat_type, 2)
	human.update_heat_exposure(TRUE, EXPOSURE_STAGE_3 - EXPOSURE_STAGE_2)
	check_stage(human, heat_type, 3)
	human.update_heat_exposure(FALSE, 1 MINUTES)
	check_stage(human, heat_type, 2)
	human.update_heat_exposure(FALSE, 2 MINUTES)
	check_stage(human, heat_type, 1)
	human.update_heat_exposure(FALSE, 1 MINUTES)
	TEST_ASSERT_NULL(human.has_status_effect(heat_type), "Heatstroke did not fade with cooling")

/datum/unit_test/temperature_exposure_stages/proc/check_stage(mob/living/carbon/human/human, effect_type, expected_stage)
	var/datum/status_effect/debuff/temperature_exposure/effect = human.has_status_effect(effect_type)
	TEST_ASSERT_NOTNULL(effect, "[effect_type] is missing where stage [expected_stage] was expected")
	TEST_ASSERT_EQUAL(effect.stage, expected_stage, "[effect_type] is at the wrong stage")

/// A scarf on the neck adds warmth to a hat on the head.
/datum/unit_test/scarf_adds_warmth

/datum/unit_test/scarf_adds_warmth/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/head/hatfur/hat = allocate(/obj/item/clothing/head/hatfur)
	TEST_ASSERT(human.equip_to_slot_or_del(hat, ITEM_SLOT_HEAD), "Could not put on the fur hat")
	var/hat_only = human.get_cold_protection(-12)
	TEST_ASSERT(hat_only > 0, "A fur hat keeps out no cold at -12")
	var/obj/item/clothing/neck/snscarf/scarf = allocate(/obj/item/clothing/neck/snscarf)
	TEST_ASSERT(human.equip_to_slot_or_del(scarf, ITEM_SLOT_NECK), "Could not put on the scarf")
	TEST_ASSERT(human.get_cold_protection(-12) > hat_only, "A scarf adds no warmth to a hat")

/// Comforts warm a cold body only up to their cap, strong drink warms more than weak, the thermometer follows the self-check bands, and a hot spring replaces the air around a soaking body.
/datum/unit_test/body_warmth_sources

/datum/unit_test/body_warmth_sources/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	human.pending_warmth_change = 0
	human.recent_exertion = 0
	human.bodytemperature = 20
	human.warm_body(5)
	TEST_ASSERT_EQUAL(human.bodytemperature, 25, "warm_body did not warm a cold body by the amount asked")
	TEST_ASSERT_EQUAL(human.handle_body_warmth_sources(), 5, "The warmth from warm_body is missing from the trend")
	TEST_ASSERT_EQUAL(human.pending_warmth_change, 0, "The trend did not take the pending warmth")
	human.bodytemperature = COMFORT_WARMTH_CAP - 0.5
	human.warm_body(5)
	TEST_ASSERT_EQUAL(human.bodytemperature, COMFORT_WARMTH_CAP, "warm_body went past its cap")
	human.bodytemperature = COMFORT_WARMTH_CAP + 2
	human.warm_body(5)
	TEST_ASSERT_EQUAL(human.bodytemperature, COMFORT_WARMTH_CAP + 2, "warm_body changed a body already past its cap")

	var/datum/reagent/consumable/ethanol/drink = allocate(/datum/reagent/consumable/ethanol)
	drink.boozepwr = 15
	TEST_ASSERT_EQUAL(drink.get_drink_warmth(), 0, "A weak drink gives warmth")
	drink.boozepwr = 30
	var/ale_warmth = drink.get_drink_warmth()
	drink.boozepwr = 70
	TEST_ASSERT(drink.get_drink_warmth() > ale_warmth, "Strong drink warms no more than ale")

	var/list/expected_readings = list("5" = "very_cold", "30" = "cold", "37" = "normal", "40" = "hot", "45" = "very_hot")
	for(var/body_temperature in expected_readings)
		human.bodytemperature = text2num(body_temperature)
		TEST_ASSERT_EQUAL(human.get_thermometer_reading(), expected_readings[body_temperature], "Wrong thermometer reading at [body_temperature] degrees")
	human.bodytemperature = 5
	ADD_TRAIT(human, TRAIT_RESISTCOLD, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(human.get_thermometer_reading(), "normal", "A body that resists cold reads cold")
	REMOVE_TRAIT(human, TRAIT_RESISTCOLD, TRAIT_GENERIC)

	var/turf/spring_turf = get_turf(human)
	TEST_ASSERT_EQUAL(human.get_felt_temperature(-10, spring_turf), -10, "Test setup: the air is not felt as it is")
	allocate(/obj/structure/hotspring/border/two, spring_turf)
	TEST_ASSERT(human.get_felt_temperature(-10, spring_turf) > AMBIENT_COMFORT_MAX, "A body soaking in a hot spring feels the winter air")
