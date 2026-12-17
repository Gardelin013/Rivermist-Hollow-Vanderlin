// Mob breast acts: offered only on breasts with milk, drain it each beat, milk into a carried bucket.

/datum/unit_test/mobs_m4_breasts
	abstract_type = /datum/unit_test/mobs_m4_breasts

/// A woman one tile east of the run spot; lactating sets the breasts making milk, milk fills them.
/datum/unit_test/mobs_m4_breasts/proc/make_mother(lactating = TRUE, milk = 30)
	var/turf/next = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/mother = allocate(/mob/living/carbon/human/species/human/northern, next)
	mother.name = "Abigail"
	mother.real_name = "Abigail"
	mother.gender = FEMALE
	mother.give_genitals()
	var/obj/item/organ/genitals/filling_organ/breasts/breasts = mother.getorganslot(ORGAN_SLOT_BREASTS)
	if(!breasts)
		TEST_FAIL("Test setup: the mother has breasts.")
		return mother
	breasts.produces_fluid = lactating
	breasts.reagents.clear_reagents()
	if(milk)
		breasts.reagents.add_reagent(breasts.get_produced_reagent(), milk)
	return mother

/datum/unit_test/mobs_m4_breasts/proc/make_goblin()
	var/mob/living/carbon/human/species/goblin/npc/goblin = allocate(/mob/living/carbon/human/species/goblin/npc, run_loc_floor_bottom_left)
	goblin.name = "goblin"
	goblin.real_name = "goblin"
	goblin.gender = MALE
	goblin.give_genitals()
	for(var/obj/item/held in goblin.held_items)
		qdel(held)
	return goblin

/datum/unit_test/mobs_m4_breasts/proc/milk_of(mob/living/mother)
	var/obj/item/organ/genitals/filling_organ/breasts/breasts = mother.getorganslot(ORGAN_SLOT_BREASTS)
	return breasts.get_own_fluid_amount()

/// How often each act type sits in a family's act list.
/datum/unit_test/mobs_m4_breasts/proc/breast_entries(datum/horny_family_profile/profile, mob/living/hunter, mob/living/target)
	var/list/choices = list()
	profile.add_act_choices(choices, hunter, target)
	var/list/counts = list("suck" = 0, "squeeze" = 0, "milk" = 0)
	for(var/act_type in choices)
		if(act_type == /datum/sex_action/npc/npc_breast/suck)
			counts["suck"]++
		else if(act_type == /datum/sex_action/npc/npc_breast/squeeze)
			counts["squeeze"]++
		else if(act_type == /datum/sex_action/npc/npc_breast/milk)
			counts["milk"]++
	return "[counts["suck"]]/[counts["squeeze"]]/[counts["milk"]]"

/// Starts the act through the scene, as the hunt does; the running act or null.
/datum/unit_test/mobs_m4_breasts/proc/start_act(mob/living/hunter, mob/living/target, act_type)
	var/datum/sex_scene_controller/controller = hunter.open_sex_scene(target, FALSE)
	if(!controller)
		return null
	return controller.try_start_action(act_type, "ai")

/datum/unit_test/mobs_m4_breasts/acts_only_on_breasts_with_milk

/datum/unit_test/mobs_m4_breasts/acts_only_on_breasts_with_milk/Run()
	var/mob/living/carbon/human/goblin = make_goblin()
	var/datum/horny_family_profile/humanoids = horny_profile_for_flag(HORNY_MOB_TYPE_HUMANOIDS)
	var/mob/living/carbon/human/dry = make_mother(FALSE, 30)
	TEST_ASSERT_EQUAL(breast_entries(humanoids, goblin, dry), "0/0/0", "Breasts that make no milk get no breast acts.")
	var/mob/living/carbon/human/empty = make_mother(TRUE, 0)
	TEST_ASSERT_EQUAL(breast_entries(humanoids, goblin, empty), "0/0/0", "Lactating breasts with no milk left get no breast acts.")
	var/mob/living/carbon/human/mother = make_mother()
	var/list/expected = list(
		"[HORNY_MOB_TYPE_HUMANOIDS]" = "1/1/1",
		"[HORNY_MOB_TYPE_BEASTS]" = "1/0/0",
		"[HORNY_MOB_TYPE_LYCANS]" = "1/0/0",
		"[HORNY_MOB_TYPE_LIZARDS]" = "1/0/0",
		"[HORNY_MOB_TYPE_TENTACLES]" = "1/1/0",
		"[HORNY_MOB_TYPE_TROLLS]" = "1/1/0",
		"[HORNY_MOB_TYPE_MINOTAURS]" = "1/1/0",
		"[HORNY_MOB_TYPE_FAE]" = "1/1/0",
		"[HORNY_MOB_TYPE_ABYSSAL]" = "1/1/0",
		"[HORNY_MOB_TYPE_LAMIAS]" = "0/0/0",
		"[HORNY_MOB_TYPE_INFERNALS]" = "0/0/0",
		"[HORNY_MOB_TYPE_SPIDERS]" = "0/0/0",
		"[HORNY_MOB_TYPE_BOG_BUGS]" = "0/0/0",
		"[HORNY_MOB_TYPE_UNDEAD]" = "0/0/0",
		"[HORNY_MOB_TYPE_MANEATERS]" = "0/0/0",
	)
	for(var/flag in expected)
		var/datum/horny_family_profile/profile = horny_profile_for_flag(text2num(flag))
		TEST_ASSERT_EQUAL(breast_entries(profile, goblin, mother), expected[flag], "[profile.type] suck/squeeze/milk entries")
	var/list/variants = list(
		/datum/horny_family_profile/infernals/imp = "1/1/0",
		/datum/horny_family_profile/fae/small = "0/0/0",
		/datum/horny_family_profile/abyssal/dreamfiend = "0/0/0",
	)
	for(var/variant_type in variants)
		var/datum/horny_family_profile/variant = horny_profile_for_type(variant_type)
		TEST_ASSERT_EQUAL(breast_entries(variant, goblin, mother), variants[variant_type], "[variant_type] suck/squeeze/milk entries")

/datum/unit_test/mobs_m4_breasts/suck_drinks_the_milk

/datum/unit_test/mobs_m4_breasts/suck_drinks_the_milk/Run()
	var/mob/living/carbon/human/goblin = make_goblin()
	var/mob/living/carbon/human/mother = make_mother()
	var/obj/item/organ/genitals/filling_organ/breasts/breasts = mother.getorganslot(ORGAN_SLOT_BREASTS)
	var/obj/item/organ/stomach/belly = goblin.getorganslot(ORGAN_SLOT_STOMACH)
	TEST_ASSERT(belly && belly.reagents, "Test setup: the goblin has a stomach.")
	var/milk_type = breasts.get_produced_reagent()
	var/drunk_before = belly.reagents.get_reagent_amount(milk_type)
	TEST_ASSERT(drain_breast_milk(breasts, 5, goblin, goblin) > 0, "A drink moves milk.")
	TEST_ASSERT(belly.reagents.get_reagent_amount(milk_type) > drunk_before, "The drinker's stomach gets the milk.")
	var/before = milk_of(mother)
	var/datum/sex_action/act = start_act(goblin, mother, /datum/sex_action/npc/npc_breast/suck)
	TEST_ASSERT(act, "A goblin can start sucking breasts that hold milk.")
	sleep(8 SECONDS)
	TEST_ASSERT(milk_of(mother) < before, "Sucking drains the milk, [before] -> [milk_of(mother)].")
	act.stop_runtime()

/datum/unit_test/mobs_m4_breasts/dry_breasts_refuse_and_stop

/datum/unit_test/mobs_m4_breasts/dry_breasts_refuse_and_stop/Run()
	var/mob/living/carbon/human/goblin = make_goblin()
	var/mob/living/carbon/human/dry = make_mother(FALSE, 30)
	TEST_ASSERT(!start_act(goblin, dry, /datum/sex_action/npc/npc_breast/suck), "Breasts that make no milk cannot be sucked.")
	var/mob/living/carbon/human/mother = make_mother(TRUE, 1)
	var/datum/sex_action/act = start_act(goblin, mother, /datum/sex_action/npc/npc_breast/suck)
	TEST_ASSERT(act, "One unit of milk is enough to start.")
	sleep(8 SECONDS)
	TEST_ASSERT_EQUAL(milk_of(mother), 0, "The last milk is drunk.")
	TEST_ASSERT(!act.is_runtime_active(), "The act stops once the breasts run dry.")

/datum/unit_test/mobs_m4_breasts/beast_suck_takes_the_milk

/datum/unit_test/mobs_m4_breasts/beast_suck_takes_the_milk/Run()
	var/mob/living/simple_animal/wolf = allocate(/mob/living/simple_animal/hostile/retaliate/wolf, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/mother = make_mother()
	var/before = milk_of(mother)
	var/datum/sex_action/act = start_act(wolf, mother, /datum/sex_action/npc/npc_breast/suck)
	TEST_ASSERT(act, "A wolf can start sucking breasts that hold milk.")
	sleep(8 SECONDS)
	TEST_ASSERT(milk_of(mother) < before, "A beast's suck drains the milk, [before] -> [milk_of(mother)].")
	act.stop_runtime()

/datum/unit_test/mobs_m4_breasts/milk_fills_a_carried_bucket

/datum/unit_test/mobs_m4_breasts/milk_fills_a_carried_bucket/Run()
	var/mob/living/carbon/human/goblin = make_goblin()
	var/mob/living/carbon/human/mother = make_mother()
	TEST_ASSERT(!start_act(goblin, mother, /datum/sex_action/npc/npc_breast/milk), "Without a container there is no milking.")
	var/obj/item/reagent_containers/glass/bucket/wooden/bucket = allocate(/obj/item/reagent_containers/glass/bucket/wooden)
	TEST_ASSERT(goblin.put_in_hands(bucket), "Test setup: the goblin holds the bucket.")
	var/datum/sex_action/act = start_act(goblin, mother, /datum/sex_action/npc/npc_breast/milk)
	TEST_ASSERT(act, "A goblin with a bucket can milk.")
	sleep(8 SECONDS)
	TEST_ASSERT(bucket.reagents.total_volume > 0, "The milk goes into the bucket.")
	act.stop_runtime()

/datum/unit_test/npc_act_text/m4_breast_act_lines

/datum/unit_test/npc_act_text/m4_breast_act_lines/Run()
	var/mob/living/carbon/human/hunter = make_hunter()
	var/mob/living/carbon/human/victim = make_victim()
	for(var/act_type in list(/datum/sex_action/npc/npc_breast/suck, /datum/sex_action/npc/npc_breast/squeeze, /datum/sex_action/npc/npc_breast/milk))
		var/datum/sex_action/npc/act = make_act(act_type)
		var/list/beats = collect_beats(act, hunter, victim)
		for(var/beat in beats)
			var/mob/living/subject = beat == "victim climax" ? victim : hunter
			for(var/problem in check_lines(beats[beat], beat, subject))
				TEST_FAIL("[act_type] [problem]")
