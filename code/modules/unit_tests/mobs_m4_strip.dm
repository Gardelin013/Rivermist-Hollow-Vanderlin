// Hunter strips: only blockers come off, tights tear open and stay worn, nothing breaks.

/datum/unit_test/mobs_m4_strip
	abstract_type = /datum/unit_test/mobs_m4_strip

/// A naked human target one tile east of the run spot.
/datum/unit_test/mobs_m4_strip/proc/make_target()
	var/turf/next = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/species/human/northern, next)
	for(var/obj/item/worn in target.get_equipped_items())
		qdel(worn)
	return target

/datum/unit_test/mobs_m4_strip/proc/make_hunter()
	return allocate(/mob/living/carbon/human/species/human/northern, run_loc_floor_bottom_left)

/datum/unit_test/mobs_m4_strip/proc/wear(mob/living/carbon/human/target, item_type, slot)
	var/obj/item/item = new item_type(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(item, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE), "Test setup: [item_type] is worn.")
	return item

/datum/unit_test/mobs_m4_strip/only_blockers_are_taken

/datum/unit_test/mobs_m4_strip/only_blockers_are_taken/Run()
	var/mob/living/carbon/human/hunter = make_hunter()
	var/mob/living/carbon/human/target = make_target()
	wear(target, /obj/item/clothing/gloves/leather, ITEM_SLOT_GLOVES)
	wear(target, /obj/item/clothing/head/chaperon, ITEM_SLOT_HEAD)
	wear(target, /obj/item/clothing/legwears, ITEM_SLOT_SOCKS)
	wear(target, /obj/item/clothing/choker, ITEM_SLOT_CHOKER)
	TEST_ASSERT_NULL(horny_pick_strip_target(hunter, target), "Gloves, a hat, stockings and a choker block nothing, so nothing is picked.")
	var/obj/item/trousers = wear(target, /obj/item/clothing/pants/trou, ITEM_SLOT_PANTS)
	TEST_ASSERT_EQUAL(horny_pick_strip_target(hunter, target), trousers, "Trousers over the groin are the blocker picked.")
	TEST_ASSERT_NULL(horny_pick_strip_target(hunter, target, TRUE, FALSE), "With no groin act the trousers stay on.")

/datum/unit_test/mobs_m4_strip/mouth_cover_only_for_mouth_acts

/datum/unit_test/mobs_m4_strip/mouth_cover_only_for_mouth_acts/Run()
	var/mob/living/carbon/human/hunter = make_hunter()
	var/mob/living/carbon/human/target = make_target()
	var/obj/item/clothing/face/cover = allocate(/obj/item/clothing/face)
	cover.flags_cover = MASKCOVERSMOUTH
	cover.armor_class = ARMOR_CLASS_NONE
	TEST_ASSERT(target.equip_to_slot_if_possible(cover, ITEM_SLOT_MASK, disable_warning = TRUE, bypass_equip_delay_self = TRUE), "Test setup: the face cover is worn.")
	TEST_ASSERT_NULL(horny_pick_strip_target(hunter, target, FALSE, TRUE), "Without a mouth act the face cover stays on.")
	TEST_ASSERT_EQUAL(horny_pick_strip_target(hunter, target, TRUE, TRUE), cover, "A mouth act takes the face cover.")

/datum/unit_test/mobs_m4_strip/act_needs_by_act

/datum/unit_test/mobs_m4_strip/act_needs_by_act/Run()
	var/list/expected = list(
		/datum/sex_action/npc/npc_throat_sex = HORNY_STRIP_MOUTH,
		/datum/sex_action/npc/npc_facesitting = HORNY_STRIP_MOUTH,
		/datum/sex_action/npc/npc_vaginal_sex = HORNY_STRIP_GROIN,
		/datum/sex_action/npc/npc_anal_sex = HORNY_STRIP_GROIN,
		/datum/sex_action/npc/npc_vaginal_ride_sex = HORNY_STRIP_GROIN,
		/datum/sex_action/npc/npc_anal_ride_sex = HORNY_STRIP_GROIN,
		/datum/sex_action/npc/npc_spider_lap = HORNY_STRIP_GROIN,
		/datum/sex_action/tentacle_jerk = HORNY_STRIP_GROIN,
		/datum/sex_action/npc/npc_handjob = NONE,
		/datum/sex_action/npc/npc_jerk_over = NONE,
		/datum/sex_action/npc/npc_body_rub = NONE,
		/datum/sex_action/npc/npc_feeler_caress = NONE,
	)
	for(var/act_type in expected)
		TEST_ASSERT_EQUAL(horny_act_strip_needs(act_type), expected[act_type], "[act_type] strip needs")

/datum/unit_test/mobs_m4_strip/tights_tear_open_and_stay

/datum/unit_test/mobs_m4_strip/tights_tear_open_and_stay/Run()
	var/mob/living/carbon/human/hunter = make_hunter()
	var/mob/living/carbon/human/target = make_target()
	var/obj/item/clothing/pants/tights/tights = wear(target, /obj/item/clothing/pants/tights, ITEM_SLOT_PANTS)
	var/old_icon = tights.icon
	var/old_overlay = tights.mob_overlay_icon
	tights.atom_integrity = 30
	TEST_ASSERT(tights.tears_instead_of_coming_off(), "Plain tights tear instead of coming off.")
	var/result = horny_strip_target(hunter, target, 0, 100, 0.3, TRUE, TRUE, 0)
	TEST_ASSERT_EQUAL(result, tights, "The strip reports the torn tights.")
	TEST_ASSERT(!QDELETED(tights), "Torn tights are not deleted.")
	TEST_ASSERT_EQUAL(tights.loc, target, "Torn tights stay worn.")
	TEST_ASSERT(tights.torn_hem, "The tights are torn at the crotch.")
	TEST_ASSERT(!(tights.flags_inv & HIDECROTCH), "Torn tights no longer hide the crotch.")
	TEST_ASSERT(tights.atom_integrity > 0 && !tights.obj_broken, "The tear does not break the tights.")
	TEST_ASSERT_EQUAL(tights.icon, tights.ripped_icon, "The item shows the ripped sheet.")
	TEST_ASSERT_EQUAL(tights.mob_overlay_icon, tights.ripped_overlay_icon, "The worn sprite uses the ripped sheet.")
	TEST_ASSERT(icon_exists(tights.ripped_overlay_icon, "tights_f"), "The ripped sheet holds the female state.")
	TEST_ASSERT_NULL(horny_pick_strip_target(hunter, target), "Torn tights are no longer a blocker.")
	TEST_ASSERT(tights.mend_tears(), "Sewing mends the tights.")
	TEST_ASSERT_EQUAL(tights.icon, old_icon, "Mended tights get their own item sheet back.")
	TEST_ASSERT_EQUAL(tights.mob_overlay_icon, old_overlay, "Mended tights get their own worn sheet back.")
	TEST_ASSERT(tights.flags_inv & HIDECROTCH, "Mended tights hide the crotch again.")

/datum/unit_test/mobs_m4_strip/stripped_piece_never_breaks

/datum/unit_test/mobs_m4_strip/stripped_piece_never_breaks/Run()
	// Open floor all round, so walls never cut a long throw short.
	var/turf/middle = locate(round((run_loc_floor_bottom_left.x + run_loc_floor_top_right.x) / 2), round((run_loc_floor_bottom_left.y + run_loc_floor_top_right.y) / 2), run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/target = make_target()
	target.forceMove(middle)
	var/mob/living/carbon/human/hunter = make_hunter()
	hunter.forceMove(get_step(middle, WEST))
	// One random landing spot proves little; ten throws in a row must all stay within a tile.
	for(var/throw_number in 1 to 10)
		var/obj/item/clothing/pants/trousers = wear(target, /obj/item/clothing/pants/trou, ITEM_SLOT_PANTS)
		var/break_point = trousers.integrity_failure * trousers.max_integrity
		trousers.atom_integrity = break_point + trousers.max_integrity * 0.1
		var/result = horny_strip_target(hunter, target, 0, 100, 0.3, TRUE, TRUE, 0)
		TEST_ASSERT_EQUAL(result, trousers, "Throw [throw_number]: the trousers come off.")
		sleep(1 SECONDS)
		TEST_ASSERT(!QDELETED(trousers), "Throw [throw_number]: stripped trousers are not deleted.")
		TEST_ASSERT(!trousers.obj_broken, "Throw [throw_number]: strip damage stops short of breaking the trousers.")
		TEST_ASSERT(trousers.atom_integrity > break_point, "Throw [throw_number]: integrity stays above the broken point.")
		TEST_ASSERT(isturf(trousers.loc), "Throw [throw_number]: the trousers lie on the floor.")
		TEST_ASSERT(get_dist(trousers, target) <= 1, "Throw [throw_number]: the trousers land within one tile, got [get_dist(trousers, target)].")
		qdel(trousers)
