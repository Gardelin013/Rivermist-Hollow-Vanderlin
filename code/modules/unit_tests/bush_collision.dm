/// Running into a bush tears the clothes over the hit limb; only bare skin is scratched.
/datum/unit_test/bush_collision_clothes_first/Run()
	var/obj/structure/flora/grass/thorn_bush/bush = allocate(/obj/structure/flora/grass/thorn_bush)
	var/mob/living/carbon/human/runner = allocate(/mob/living/carbon/human/species/human/northern)
	var/obj/item/clothing/pants/trou/trou = allocate(/obj/item/clothing/pants/trou)
	runner.equip_to_slot_or_del(trou, ITEM_SLOT_PANTS)
	TEST_ASSERT_EQUAL(runner.wear_pants, trou, "Test setup: the trousers should be worn")
	TEST_ASSERT(trou.body_parts_covered & LEGS, "Test setup: the trousers should cover the legs")

	// Only the legs are covered: hits there tear the trousers, the rest may scratch.
	var/start_integrity = trou.get_integrity()
	for(var/i in 1 to 30)
		bush.apply_bush_collision_effects(runner, 5, 1, 100, "Thorns")
	for(var/zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		var/obj/item/bodypart/leg = runner.get_bodypart(zone)
		TEST_ASSERT(!length(leg.injuries), "A leg under trousers should never be scratched")
	TEST_ASSERT(trou.get_integrity() < start_integrity, "The trousers should take the hits on the legs")

	// Dressed everywhere the branches reach: nothing gets through.
	var/mob/living/carbon/human/dressed = allocate(/mob/living/carbon/human/species/human/northern)
	var/obj/item/clothing/pants/trou/suit = allocate(/obj/item/clothing/pants/trou)
	suit.body_parts_covered = CHEST | ARMS | LEGS
	dressed.equip_to_slot_or_del(suit, ITEM_SLOT_PANTS)
	for(var/i in 1 to 30)
		TEST_ASSERT_NULL(bush.apply_bush_collision_effects(dressed, 5, 1, 100, "Thorns"), "A fully dressed body should never be scratched")
	for(var/obj/item/bodypart/bodypart as anything in dressed.bodyparts)
		TEST_ASSERT(!length(bodypart.injuries), "No limb of a fully dressed body should be scratched")

	// Naked: every hit lands on skin.
	dressed.dropItemToGround(suit, force = TRUE)
	TEST_ASSERT_NOTNULL(bush.apply_bush_collision_effects(dressed, 5, 1, 100, "Thorns"), "Bare skin should be scratched")
