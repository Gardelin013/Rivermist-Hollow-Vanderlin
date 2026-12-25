/datum/unit_test/harpy_looks
	abstract_type = /datum/unit_test/harpy_looks

/datum/unit_test/harpy_looks/proc/make_harpy()
	var/mob/living/carbon/human/harpy = allocate(/mob/living/carbon/human)
	harpy.set_species(/datum/species/harpy)
	return harpy

/datum/unit_test/harpy_looks/proc/get_leg(mob/living/carbon/human/harpy, leg_zone)
	var/obj/item/bodypart/limb = harpy.get_bodypart(leg_zone)
	return locate(/datum/bodypart_feature/harpy_leg) in limb?.bodypart_features

#ifdef UNIT_TESTS

/// Every look a harpy can pick must have its sprites.
/datum/unit_test/harpy_looks/sprites

/datum/unit_test/harpy_looks/sprites/Run()
	for(var/choice_type in list(
		/datum/customizer_choice/bodypart_feature/harpy_legs,
		/datum/customizer_choice/organ/tail/harpy,
		/datum/customizer_choice/organ/wings/harpy,
		/datum/customizer_choice/organ/horns/head_wings,
		/datum/customizer_choice/organ/snout/harpy,
	))
		var/datum/customizer_choice/choice = CUSTOMIZER_CHOICE(choice_type)
		for(var/accessory_type in choice.sprite_accessories)
			var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(accessory_type)
			for(var/state in accessory.unit_testing_possible_icon_states())
				if(!icon_exists(accessory.icon, state))
					TEST_FAIL("[accessory_type] has no state [state] in [accessory.icon].")

	var/jewellery_icon = 'modular_rmh/icons/clothing/onmob/talon_jewellery.dmi'
	for(var/legs_type in subtypesof(/datum/sprite_accessory/harpy_legs))
		var/datum/sprite_accessory/harpy_legs/legs = SPRITE_ACCESSORY(legs_type)
		for(var/leg_zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
			TEST_ASSERT(icon_exists(legs.icon, "[legs.icon_state]_outline_[leg_zone]"), "[legs_type] has no [leg_zone] outline.")
			for(var/look in list("anklet", "wrap", "amulet", "cord"))
				TEST_ASSERT(icon_exists(jewellery_icon, "[look]_[legs.icon_state]_[leg_zone]"), "[legs_type] has no [look] for [leg_zone].")

#endif

/// A tail left out in character setup stays off, and a chosen one keeps its look.
/datum/unit_test/harpy_looks/tail

/datum/unit_test/harpy_looks/tail/Run()
	var/mob/living/carbon/human/harpy = make_harpy()
	var/datum/organ_dna/tail_dna = new
	tail_dna.organ_type = /obj/item/organ/tail/harpy
	tail_dna.accessory_type = /datum/sprite_accessory/tail/owl
	tail_dna.accessory_colors = "#123456"
	harpy.dna.organ_dna[ORGAN_SLOT_TAIL] = tail_dna
	harpy.dna.species.regenerate_organs(harpy)
	var/obj/item/organ/tail/tail = harpy.getorganslot(ORGAN_SLOT_TAIL)
	TEST_ASSERT_EQUAL(tail?.accessory_type, /datum/sprite_accessory/tail/owl, "The chosen tail should grow.")
	TEST_ASSERT_EQUAL(tail?.accessory_colors, "#123456", "The chosen tail should keep its colour.")

	harpy.dna.organ_dna -= ORGAN_SLOT_TAIL
	harpy.dna.species.regenerate_organs(harpy)
	TEST_ASSERT_NULL(harpy.getorganslot(ORGAN_SLOT_TAIL), "A tail that was left out should not grow back.")
	harpy.fully_heal(ADMIN_HEAL_ALL)
	TEST_ASSERT_NULL(harpy.getorganslot(ORGAN_SLOT_TAIL), "Healing should not grow a tail that was left out.")
	TEST_ASSERT_NOTNULL(harpy.getorganslot(ORGAN_SLOT_WINGS), "Wings should not be optional.")

/// The body sheets hold no shins, so both legs must always carry their feature.
/datum/unit_test/harpy_looks/legs

/datum/unit_test/harpy_looks/legs/Run()
	var/mob/living/carbon/human/harpy = make_harpy()
	for(var/leg_zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		TEST_ASSERT_NOTNULL(get_leg(harpy, leg_zone), "A new harpy should have a scaled [leg_zone].")

	var/datum/customizer_entry/entry = new
	entry.accessory_type = /datum/sprite_accessory/harpy_legs/raptor
	entry.accessory_colors = "#112233#445566"
	var/datum/customizer_choice/choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/harpy_legs)
	choice.apply_customizer_to_character(harpy, null, entry)
	var/obj/item/bodypart/lost_leg = harpy.get_bodypart(BODY_ZONE_L_LEG)
	lost_leg.drop_limb()
	qdel(lost_leg)
	harpy.regenerate_limb(BODY_ZONE_L_LEG)
	for(var/leg_zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		var/datum/bodypart_feature/harpy_leg/leg = get_leg(harpy, leg_zone)
		TEST_ASSERT_EQUAL(leg?.accessory_type, /datum/sprite_accessory/harpy_legs/raptor, "The [leg_zone] should use the chosen style.")
		TEST_ASSERT_EQUAL(leg?.accessory_colors, "#112233#445566", "The [leg_zone] should use the chosen colours.")
		var/obj/item/bodypart/limb = harpy.get_bodypart(leg_zone)
		TEST_ASSERT(length(leg.get_bodypart_overlay(limb)), "The [leg_zone] should be drawn.")

	var/mutable_appearance/wound = mutable_appearance('icons/roguetown/mob/bodies/dam/dam_female.dmi', "l_leg_30")
	var/obj/item/bodypart/left_leg = harpy.get_bodypart(BODY_ZONE_L_LEG)
	left_leg.trim_to_harpy_leg(list(wound))
	TEST_ASSERT_EQUAL(wound.icon_state, "", "Leg wounds should be cut to the leg.")

	var/datum/identity_snapshot/snapshot = new
	snapshot.capture(harpy)
	harpy.set_species(/datum/species/human/northern)
	TEST_ASSERT_NULL(get_leg(harpy, BODY_ZONE_L_LEG), "Someone who stops being a harpy should lose the scales.")
	snapshot.restore_appearance_features(harpy)
	TEST_ASSERT_NULL(get_leg(harpy, BODY_ZONE_L_LEG), "Other bodies should not take on a harpy's legs.")
	snapshot.apply(harpy)
	for(var/leg_zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		var/datum/bodypart_feature/harpy_leg/leg = get_leg(harpy, leg_zone)
		TEST_ASSERT_EQUAL(leg?.accessory_colors, "#112233#445566", "A harpy who drops a disguise should get the same [leg_zone] back.")
	qdel(snapshot)

/// Amulets hang on talons only for harpies, and only when put there on purpose.
/datum/unit_test/harpy_looks/jewellery

/datum/unit_test/harpy_looks/jewellery/Run()
	var/mob/living/carbon/human/harpy = make_harpy()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/neck/jadeamulet/amulet = allocate(/obj/item/clothing/neck/jadeamulet)
	TEST_ASSERT(!human.equip_to_slot_if_possible(amulet, ITEM_SLOT_SHOES, disable_warning = TRUE, bypass_equip_delay_self = TRUE), "Humans have no talons to hang an amulet on.")
	TEST_ASSERT(harpy.equip_to_slot_if_possible(amulet, ITEM_SLOT_SHOES, disable_warning = TRUE, bypass_equip_delay_self = TRUE), "A harpy should be able to hang an amulet on a talon.")
	TEST_ASSERT_EQUAL(harpy.shoes, amulet, "The amulet should sit in the shoe slot.")
	TEST_ASSERT_EQUAL(length(harpy.overlays_standing[SHOES_LAYER]), 2, "The amulet should be drawn on one talon with its cord.")
	TEST_ASSERT(!harpy.equip_to_slot_if_possible(allocate(/obj/item/clothing/shoes/anklets), ITEM_SLOT_SHOES, disable_warning = TRUE, bypass_equip_delay_self = TRUE), "Only one piece should fit.")

	// Mud, blood and footprints all look for shoes to dirty.
	harpy.forceMove(run_loc_floor_bottom_left)
	var/turf/open/floor/dirt/mud = run_loc_floor_bottom_left.ChangeTurf(/turf/open/floor/dirt)
	mud.Crossed(harpy)
	var/obj/effect/decal/cleanable/blood/footprints/prints = allocate(/obj/effect/decal/cleanable/blood/footprints, mud)
	prints.bloodiness = MAX_SHOE_BLOODINESS
	prints.Crossed(harpy)
	step(harpy, EAST)
	step(harpy, WEST)

	harpy.set_species(/datum/species/human/northern)
	TEST_ASSERT_NULL(harpy.shoes, "The amulet should drop once there is no talon to hold it.")

	var/mob/living/carbon/human/second = make_harpy()
	var/obj/item/clothing/neck/goldamulet/quick = allocate(/obj/item/clothing/neck/goldamulet)
	second.equip_to_appropriate_slot(quick)
	TEST_ASSERT_EQUAL(second.wear_neck, quick, "Quick equip should put an amulet around the neck.")
	second.equip_to_slot_if_possible(allocate(/obj/item/clothing/shoes/anklets), ITEM_SLOT_SHOES, disable_warning = TRUE, bypass_equip_delay_self = TRUE)
	TEST_ASSERT_EQUAL(length(second.overlays_standing[SHOES_LAYER]), 2, "Anklets should be drawn on both talons.")
	TEST_ASSERT(second.shoes.leaves_feet_bare(), "Anklets should leave the talons free.")
