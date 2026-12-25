/// The size word a player picks for the butt is the word examine uses, and each size has its sprites.
/datum/unit_test/butt_size_names

/datum/unit_test/butt_size_names/Run()
	var/datum/sprite_accessory/genitals/butt/pair/accessory = SPRITE_ACCESSORY(/datum/sprite_accessory/genitals/butt/pair)
	var/datum/mob_descriptor/butt/descriptor = MOB_DESCRIPTOR(/datum/mob_descriptor/butt)
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	var/obj/item/organ/genitals/butt/butt = make_test_butt(body)
	var/list/names = BUTT_SIZES_BY_NAME
	TEST_ASSERT_EQUAL(length(names), MAX_BUTT_SIZE - MIN_BUTT_SIZE + 1, "Every butt size should have one name")
	for(var/size_name in names)
		butt.organ_size = names[size_name]
		var/state = accessory.get_icon_state(butt, null, body)
		TEST_ASSERT(icon_exists(accessory.icon, "[state]_ADJ"), "[size_name] should have the sprite [state]_ADJ")
		if(butt.organ_size > 0)
			TEST_ASSERT(icon_exists('modular_rmh/modular/lipstick_marks/icons/lipstick_marks_organs.dmi', "anus-smear-[state]_ADJ"), "[size_name] should have lipstick mark art")
		var/description = descriptor.get_description(body)
		TEST_ASSERT(findtext(description, " [LOWER_TEXT(size_name)] "), "Examine should call a [size_name] butt that, not \"[description]\"")

/// A taur has no human hips, so the butt sprite stays off.
/datum/unit_test/butt_hidden_on_taurs

/datum/unit_test/butt_hidden_on_taurs/Run()
	var/datum/sprite_accessory/genitals/butt/pair/accessory = SPRITE_ACCESSORY(/datum/sprite_accessory/genitals/butt/pair)
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	var/obj/item/organ/genitals/butt/butt = make_test_butt(body)
	TEST_ASSERT(accessory.is_visible(butt, null, body), "Test setup: a bare human should show the sprite")
	body.Taurize(/obj/item/bodypart/taur/lamia)
	TEST_ASSERT(!accessory.is_visible(butt, null, body), "A taur should not show the sprite")

/// Short bodies have their torso four pixels lower than tall ones and their legs three, so the belly and butt sprites move down with them.
/datum/unit_test/figure_offsets_on_short_bodies

/datum/unit_test/figure_offsets_on_short_bodies/Run()
	var/list/expected_offsets = list(
		/datum/customizer/organ/genitals/butt = list(OFFSET_BUTT, -3),
		/datum/customizer/organ/genitals/belly = list(OFFSET_BELLY, -4),
	)
	var/checked = 0
	for(var/datum/species/species_type as anything in subtypesof(/datum/species))
		var/datum/species/species = new species_type
		for(var/customizer_type in expected_offsets)
			var/has_part = FALSE
			for(var/customizer in species.customizers)
				if(ispath(customizer, customizer_type))
					has_part = TRUE
					break
			if(!has_part)
				continue
			var/offset_key = expected_offsets[customizer_type][1]
			var/expected = expected_offsets[customizer_type][2]
			for(var/list/offsets as anything in list(species.offset_genitals_m, species.offset_genitals_f))
				var/list/penis_offset = offsets[OFFSET_PENIS]
				if(!penis_offset || penis_offset[2] != -4)
					continue
				checked++
				var/list/part_offset = offsets[offset_key]
				if(!part_offset || part_offset[2] != expected)
					TEST_FAIL("[species_type] has a short body, so its [offset_key] offset should be [expected]")
		qdel(species)
	TEST_ASSERT(checked, "Test setup: some species should have short bodies")

/datum/unit_test/proc/make_test_butt(mob/living/carbon/human/body)
	var/obj/item/organ/genitals/butt/butt = body.getorganslot(ORGAN_SLOT_BUTT)
	if(!butt)
		butt = new
		butt.Insert(body, TRUE)
	butt.accessory_type = /datum/sprite_accessory/genitals/butt/pair
	butt.organ_size = BUTT_SIZE_ROUND
	return butt
