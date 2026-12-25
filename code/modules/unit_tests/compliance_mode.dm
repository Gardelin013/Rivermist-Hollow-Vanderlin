/// Grips on a compliant mob always tighten; a compliant grabber lets the held mob slip free at once.
/datum/unit_test/compliance_grab_rules

/datum/unit_test/compliance_grab_rules/Run()
	var/mob/living/carbon/human/grabber = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	victim.set_compliance(TRUE)
	victim.cmode = TRUE
	grabber.start_pulling(victim, suppress_message = TRUE)
	TEST_ASSERT_EQUAL(victim.pulledby, grabber, "Test setup: the grab did not start")
	for(var/attempt in 1 to 15)
		grabber.setGrabState(GRAB_PASSIVE)
		victim.grippedby(grabber)
		TEST_ASSERT_EQUAL(grabber.grab_state, GRAB_AGGRESSIVE, "A grip on a compliant mob failed to tighten on attempt [attempt]")
	grabber.stop_pulling()

	var/mob/living/carbon/human/holder = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/held = allocate(/mob/living/carbon/human)
	holder.set_compliance(TRUE)
	holder.start_pulling(held, suppress_message = TRUE)
	TEST_ASSERT_EQUAL(held.pulledby, holder, "Test setup: the second grab did not start")
	TEST_ASSERT(!held.resist_grab(), "A mob held by a compliant grabber did not break free")
	TEST_ASSERT(isnull(held.pulledby), "A mob held by a compliant grabber is still held")

/// A compliant mob never fights a grab on its own: no parry against a grab or a touch, no struggle when it stands up or moves in the grip.
/datum/unit_test/compliance_no_auto_resist

/datum/unit_test/compliance_no_auto_resist/Run()
	var/mob/living/carbon/human/grabber = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	var/datum/intent/grab_intent = allocate(INTENT_GRAB, grabber)
	var/datum/intent/touch_intent = allocate(INTENT_HELP, grabber)
	victim.set_compliance(TRUE)
	victim.cmode = TRUE
	victim.d_intent = INTENT_PARRY
	for(var/attempt in 1 to 15)
		victim.last_parry = 0
		TEST_ASSERT_EQUAL(victim.checkdefense(grab_intent, grabber), DEFENSE_NONE, "A compliant mob defended against a grab on attempt [attempt]")
		victim.last_parry = 0
		TEST_ASSERT_EQUAL(victim.checkdefense(touch_intent, grabber), DEFENSE_NONE, "A compliant mob defended against a touch on attempt [attempt]")

	grabber.start_pulling(victim, suppress_message = TRUE)
	TEST_ASSERT_EQUAL(victim.pulledby, grabber, "Test setup: the grab did not start")
	grabber.setGrabState(GRAB_AGGRESSIVE)
	for(var/attempt in 1 to 15)
		grabber.mob_timers[MT_RESIST_GRAB] = -INFINITY
		TEST_ASSERT(victim.auto_resist_grab(TRUE), "A compliant mob struggled free on its own on attempt [attempt]")
		TEST_ASSERT(!victim.stand_up(), "A compliant mob fought the hold to stand up on attempt [attempt]")
		TEST_ASSERT_EQUAL(victim.pulledby, grabber, "A compliant mob slipped the grip on its own on attempt [attempt]")
	grabber.stop_pulling()
