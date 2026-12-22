/// A dual-wielder's off-hand blow lands with the off-hand weapon, then hands the main hand's intent and strength back.
/datum/unit_test/dual_wield_offhand_follow_up

/datum/unit_test/dual_wield_offhand_follow_up/Run()
	var/turf/attacker_spot = run_loc_floor_bottom_left
	var/turf/target_spot = locate(attacker_spot.x + 1, attacker_spot.y, attacker_spot.z)
	TEST_ASSERT(isfloorturf(target_spot), "Test setup: no floor beside the attacker.")
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, attacker_spot)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, target_spot)
	// Lying targets skip the miss and defense rolls, so the blow lands.
	target.set_body_position(LYING_DOWN)

	var/obj/item/weapon/knife/dagger/main_blade = allocate(/obj/item/weapon/knife/dagger, attacker_spot)
	var/obj/item/weapon/knife/dagger/off_blade = allocate(/obj/item/weapon/knife/dagger, attacker_spot)
	attacker.put_in_active_hand(main_blade)
	attacker.put_in_inactive_hand(off_blade)
	attacker.update_a_intents()
	attacker.cmode = TRUE
	attacker.stamina = 0
	TEST_ASSERT(!attacker.dual_wielding_check(), "Two daggers counted as dual wielding without the trait.")
	ADD_TRAIT(attacker, TRAIT_DUALWIELDER, TRAIT_GENERIC)
	TEST_ASSERT(attacker.dual_wielding_check(), "Two daggers with the trait did not count as dual wielding.")
	TEST_ASSERT_NOTNULL(attacker.o_intent, "Test setup: the off-hand dagger has no intent.")

	var/datum/intent/main_intent = attacker.used_intent
	var/main_hand = attacker.used_hand
	attacker.offhand_follow_up(target, off_blade)
	TEST_ASSERT_EQUAL(target.lastattacker_weakref?.resolve(), attacker, "The off-hand blow did not reach the target.")
	TEST_ASSERT_EQUAL(attacker.used_intent, main_intent, "The off-hand blow left its intent in use.")
	TEST_ASSERT_EQUAL(attacker.used_hand, main_hand, "The off-hand blow left its hand in use.")

/// Parries and dodges against a dual-wielder roll twice and keep the worse.
/datum/unit_test/dual_wield_defense_disadvantage

/datum/unit_test/dual_wield_defense_disadvantage/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/defender = allocate(/mob/living/carbon/human)
	attacker.put_in_active_hand(allocate(/obj/item/weapon/knife/dagger))
	attacker.put_in_inactive_hand(allocate(/obj/item/weapon/knife/dagger))
	ADD_TRAIT(attacker, TRAIT_DUALWIELDER, TRAIT_GENERIC)
	TEST_ASSERT(attacker.dual_wielding_check(), "Test setup: the attacker is not dual wielding.")

	// A score of 10 passes about half the time; twice in a row about a quarter.
	var/plain = 0
	var/against_dual = 0
	for(var/roll in 1 to 600)
		if(defender.defense_diceroll(10, null) >= DICE_SUCCESS)
			plain++
		if(defender.defense_diceroll(10, attacker) >= DICE_SUCCESS)
			against_dual++
	TEST_ASSERT(against_dual < plain * 0.75, "Defending against a dual-wielder passed [against_dual] of 600 rolls, against [plain] without; it should be about half.")

/// The twin-blade harness answers a main-hand attack with an off-hand blow.
/datum/unit_test/dual_wield_harness_strike

/datum/unit_test/dual_wield_harness_strike/Run()
	var/turf/attacker_spot = run_loc_floor_bottom_left
	var/turf/target_spot = locate(attacker_spot.x + 1, attacker_spot.y, attacker_spot.z)
	TEST_ASSERT(isfloorturf(target_spot), "Test setup: no floor beside the attacker.")
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, attacker_spot)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, target_spot)
	// Lying targets skip the miss and defense rolls, so the blow lands.
	target.set_body_position(LYING_DOWN)

	var/obj/item/weapon/knife/dagger/main_blade = allocate(/obj/item/weapon/knife/dagger, attacker_spot)
	var/obj/item/weapon/knife/dagger/off_blade = allocate(/obj/item/weapon/knife/dagger, attacker_spot)
	attacker.put_in_active_hand(main_blade)
	attacker.put_in_inactive_hand(off_blade)
	attacker.update_a_intents()
	attacker.cmode = TRUE
	attacker.stamina = 0

	var/datum/augment/special/dualwield/harness = allocate(/datum/augment/special/dualwield)
	harness.on_install(attacker)
	// The signal the main-hand attack sends before its swing.
	SEND_SIGNAL(attacker, COMSIG_MOB_ITEM_ATTACK, target, main_blade)
	sleep(0.5 SECONDS)
	harness.on_remove(attacker)
	TEST_ASSERT_EQUAL(target.lastattacker_weakref?.resolve(), attacker, "The harness did not strike with the off hand.")
