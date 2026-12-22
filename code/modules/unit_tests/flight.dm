/// Three stacked rows of the test room: ground, open air above it, and open sky above that.
/datum/unit_test/flight
	var/turf/ground
	var/turf/air
	var/turf/sky
	var/list/old_turf_types = list()
	var/old_tod

/datum/unit_test/flight/New()
	. = ..()
	old_tod = GLOB.tod
	GLOB.tod = TOD_DAY
	for(var/column in 0 to 3)
		var/turf/low = locate(run_loc_floor_bottom_left.x + column, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
		var/turf/mid = get_step(low, NORTH)
		var/turf/high = get_step(mid, NORTH)
		for(var/turf/changed as anything in list(mid, high))
			old_turf_types[changed] = changed.type
		mid = mid.ChangeTurf(/turf/open/openspace)
		high = high.ChangeTurf(/turf/open/openspace)
		low.virtual_above = mid
		mid.virtual_below = low
		mid.virtual_above = high
		high.virtual_below = mid
		if(!column)
			ground = low
			air = mid
			sky = high
	// Open space turns see-through after its late initialization.
	sleep(1)
	for(var/column in 0 to 3)
		for(var/turf/lit as anything in list(ground, air, sky))
			lit = locate(lit.x + column, lit.y, lit.z)
			lit.outdoor_effect = SSoutdoor_effects.get_outdoor_state(SKY_VISIBLE, FALSE)

/datum/unit_test/flight/Destroy()
	GLOB.tod = old_tod
	for(var/turf/changed as anything in old_turf_types)
		changed.virtual_above = null
		changed.virtual_below = null
		var/turf/restored = changed.ChangeTurf(old_turf_types[changed])
		var/turf/below = get_step(restored, SOUTH)
		below.virtual_above = null
	return ..()

/// A winged human already flying at the given turf.
/datum/unit_test/flight/proc/make_flier(species, turf/start)
	var/mob/living/carbon/human/flier = allocate(/mob/living/carbon/human)
	flier.set_species(species)
	flier.AddComponent(/datum/component/flight/winged, flier.getorganslot(ORGAN_SLOT_WINGS))
	flier.forceMove(start)
	flier.setDir(EAST)
	flier.stamina = 0
	return flier

/datum/unit_test/flight/proc/get_flight(mob/living/flier)
	return flier.GetComponent(/datum/component/flight)

/// Landing, tiring out and running out of time all bring the flier down unhurt, however high they were.
/datum/unit_test/flight/soft_landing

/datum/unit_test/flight/soft_landing/Run()
	for(var/reason in list("landing", "exhaustion", "time limit"))
		var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, sky)
		TEST_ASSERT_EQUAL(flier.loc, sky, "The flier should stay up two levels above the ground.")
		var/datum/component/flight/flight = get_flight(flier)
		switch(reason)
			if("landing")
				flight.land()
			if("exhaustion")
				flier.stamina = flier.maximum_stamina
				step(flier, EAST)
			if("time limit")
				flight.on_time_out()
		TEST_ASSERT_NULL(get_flight(flier), "The flight should end after [reason].")
		TEST_ASSERT_EQUAL(flier.y, ground.y, "The flier should reach the ground after [reason].")
		TEST_ASSERT_EQUAL(flier.getBruteLoss(), 0, "The flier should be unhurt after [reason].")
		allocated -= flier
		qdel(flier)

/// A light passenger rides up and comes down with the flier; a heavy one keeps them on the ground.
/datum/unit_test/flight/passengers

/datum/unit_test/flight/passengers/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, ground)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human)
	flier.buckle_mob(passenger, TRUE, TRUE)
	TEST_ASSERT(!flier.can_z_move(UP, ground, air), "A full-size passenger should be too heavy to lift.")
	flier.unbuckle_all_mobs(TRUE)

	passenger.set_species(/datum/species/seelie)
	passenger.seelie_ensure_scale()
	flier.buckle_mob(passenger, TRUE, TRUE)
	TEST_ASSERT(flier.zMove(UP, air) && flier.zMove(UP, sky), "A pixie should be light enough to lift.")
	TEST_ASSERT_EQUAL(passenger.loc, sky, "The passenger should rise with the flier.")
	flier.stamina = flier.maximum_stamina
	step(flier, EAST)
	TEST_ASSERT_NULL(get_flight(flier), "The exhausted flier should come down.")
	TEST_ASSERT_EQUAL(flier.y, ground.y, "The flier should reach the ground.")
	TEST_ASSERT_EQUAL(passenger.loc, flier.loc, "The passenger should come down with the flier.")
	TEST_ASSERT_EQUAL(flier.getBruteLoss() + passenger.getBruteLoss(), 0, "Neither should be hurt.")

/// Being knocked out of the air still hurts.
/datum/unit_test/flight/hard_fall

/datum/unit_test/flight/hard_fall/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, sky)
	flier.Stun(2 SECONDS)
	TEST_ASSERT_NULL(get_flight(flier), "A stunned flier should stop flying.")
	TEST_ASSERT_EQUAL(flier.y, ground.y, "A stunned flier should fall to the ground.")
	TEST_ASSERT(flier.getBruteLoss() > 0, "Falling two levels should hurt.")

/// Stamina comes back on a perch and nowhere else in the air.
/datum/unit_test/flight/perching

/datum/unit_test/flight/perching/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/harpy, air)
	var/datum/component/flight/flight = get_flight(flier)
	flier.stamina = 60
	flier.last_fatigued = -INFINITY
	flier.update_stamina()
	TEST_ASSERT_EQUAL(flier.stamina, 60, "Hovering should not restore stamina.")
	TEST_ASSERT_NULL(flight.find_perch(), "Open air should hold nothing to perch on.")

	var/obj/structure/fluff/statue/gargoyle/statue = allocate(/obj/structure/fluff/statue/gargoyle, ground)
	flight.toggle_perch()
	TEST_ASSERT(flight.perched, "A harpy should perch on the statue below.")
	TEST_ASSERT_EQUAL(flier.loc, ground, "Perching on a statue below should bring the harpy down to it.")
	TEST_ASSERT_EQUAL(flier.get_standard_pixel_y_offset(), statue.perch_height, "The harpy should sit on top of the statue.")
	flier.last_fatigued = -INFINITY
	flier.update_stamina()
	TEST_ASSERT(flier.stamina < 60, "Perching should restore stamina.")

	flight.toggle_perch()
	TEST_ASSERT_EQUAL(flier.loc, air, "Leaving the perch should bring the harpy back up.")
	TEST_ASSERT_EQUAL(flier.get_standard_pixel_y_offset(), 0, "Leaving the perch should drop its height offset.")
	TEST_ASSERT(HAS_TRAIT(flier, TRAIT_FLIGHT_STRAIN), "The harpy should be straining again.")

	var/mob/living/carbon/human/heavy = make_flier(/datum/species/dragonborn, air)
	var/datum/component/flight/heavy_flight = get_flight(heavy)
	TEST_ASSERT_NULL(heavy_flight.find_perch(), "A dragonborn should not balance on a statue.")
	heavy.forceMove(get_step(ground, EAST))
	TEST_ASSERT_NOTNULL(heavy_flight.find_perch(), "A dragonborn should rest on a floor.")

/// Small pixies fly for free, full-size ones do not.
/datum/unit_test/flight/pixie_cost

/datum/unit_test/flight/pixie_cost/Run()
	var/mob/living/carbon/human/pixie = make_flier(/datum/species/seelie, air)
	pixie.seelie_ensure_scale()
	step(pixie, EAST)
	TEST_ASSERT_EQUAL(pixie.stamina, 0, "A small pixie should fly for free.")
	pixie.apply_status_effect(/datum/status_effect/buff/seelie_grand_glamour)
	pixie.seelie_ensure_scale()
	step(pixie, EAST)
	TEST_ASSERT(pixie.stamina > 0, "A full-size pixie should tire.")

/// Fliers held down, overburdened or dragging something stay at their level.
/datum/unit_test/flight/no_lifting

/datum/unit_test/flight/no_lifting/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/harpy, ground)
	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human, get_step(ground, EAST))
	TEST_ASSERT(flier.can_z_move(UP, ground, air), "Test setup needs a harpy free to rise.")
	flier.start_pulling(other)
	TEST_ASSERT(!flier.can_z_move(UP, ground, air), "A harpy should not rise while dragging someone.")
	flier.stop_pulling()
	other.start_pulling(flier)
	TEST_ASSERT(!flier.can_z_move(UP, ground, air), "A harpy should not rise out of someone's grip.")
	other.stop_pulling()
	flier.encumbrance = ENCUMBRANCE_HEAVY
	TEST_ASSERT(!flier.can_z_move(UP, ground, air), "An overburdened harpy should not rise.")

/// No winged flier has a height limit.
/datum/unit_test/flight/height

/datum/unit_test/flight/height/Run()
	var/mob/living/carbon/human/harpy = make_flier(/datum/species/harpy, air)
	TEST_ASSERT(harpy.zMove(UP, harpy.can_z_move(UP, air, sky)), "A harpy should rise above open air.")
	step(harpy, EAST)
	TEST_ASSERT_EQUAL(harpy.loc, get_step(sky, EAST), "A harpy should keep her height over a drop.")

/// In the air a harpy's feet do the work of her hands; on a perch the hands take over again.
/datum/unit_test/flight/talons

/datum/unit_test/flight/talons/Run()
	var/mob/living/carbon/human/harpy = allocate(/mob/living/carbon/human)
	harpy.set_species(/datum/species/harpy)
	var/obj/item/weapon/polearm/spear/spear = allocate(/obj/item/weapon/polearm/spear)
	harpy.put_in_active_hand(spear)
	var/datum/component/two_handed/grip = spear.GetComponent(/datum/component/two_handed)
	TEST_ASSERT_NOTNULL(grip, "Test setup needs a weapon that can take both hands.")
	grip.wield(harpy)
	TEST_ASSERT(HAS_TRAIT(spear, TRAIT_WIELDED), "Test setup needs the spear held in both hands.")

	harpy.AddComponent(/datum/component/flight/winged, harpy.getorganslot(ORGAN_SLOT_WINGS))
	harpy.forceMove(air)
	TEST_ASSERT(HAS_TRAIT(harpy, TRAIT_TALON_GRIP), "A flying harpy should hold things with her talons.")
	TEST_ASSERT(harpy.is_holding(spear), "The spear should pass from hands to talons.")
	TEST_ASSERT(!HAS_TRAIT(spear, TRAIT_WIELDED), "Talons should not share a grip.")
	grip.wield(harpy)
	TEST_ASSERT(!HAS_TRAIT(spear, TRAIT_WIELDED), "Talons should not take a double grip in the air.")
	TEST_ASSERT_EQUAL(harpy.get_held_index_name(1), "left talon", "The hand slots should stand for talons.")

	harpy.swap_hand()
	var/datum/intent/strike = locate(INTENT_HARM) in harpy.possible_a_intents
	TEST_ASSERT_EQUAL(strike?.item_damage_type, "slash", "Bare talons should slash.")
	harpy.equip_to_slot_if_possible(allocate(/obj/item/clothing/shoes/boots/leather), ITEM_SLOT_SHOES, bypass_equip_delay_self = TRUE)
	strike = locate(INTENT_HARM) in harpy.possible_a_intents
	TEST_ASSERT_EQUAL(strike?.item_damage_type, "blunt", "Booted feet should only kick.")

	allocate(/obj/structure/fluff/statue/gargoyle, ground)
	var/datum/component/flight/flight = get_flight(harpy)
	flight.toggle_perch()
	TEST_ASSERT(!HAS_TRAIT(harpy, TRAIT_TALON_GRIP), "A perched harpy should use her hands.")
	harpy.swap_hand()
	grip.wield(harpy)
	TEST_ASSERT(HAS_TRAIT(spear, TRAIT_WIELDED), "Hands should take a double grip on a perch.")

	flight.toggle_perch()
	TEST_ASSERT(HAS_TRAIT(harpy, TRAIT_TALON_GRIP), "Leaving the perch should bring the talons back.")
	flight.land()
	TEST_ASSERT(!HAS_TRAIT(harpy, TRAIT_TALON_GRIP), "Landing should free the hands.")

/// Each talon needs its leg.
/datum/unit_test/flight/talons_need_legs

/datum/unit_test/flight/talons_need_legs/Run()
	var/mob/living/carbon/human/harpy = allocate(/mob/living/carbon/human)
	harpy.set_species(/datum/species/harpy)
	harpy.AddComponent(/datum/component/flight/winged, harpy.getorganslot(ORGAN_SLOT_WINGS))
	harpy.forceMove(air)
	var/obj/item/weapon/knife/hunting/left_knife = allocate(/obj/item/weapon/knife/hunting)
	var/obj/item/weapon/knife/hunting/right_knife = allocate(/obj/item/weapon/knife/hunting)
	harpy.put_in_hand(left_knife, 1)
	harpy.put_in_hand(right_knife, 2)
	var/obj/item/bodypart/leg = harpy.get_bodypart(BODY_ZONE_L_LEG)
	leg.drop_limb()
	qdel(leg)
	step(harpy, EAST)
	TEST_ASSERT(!harpy.has_hand_for_held_index(1), "A missing left leg should leave no left talon.")
	TEST_ASSERT(!harpy.is_holding(left_knife), "A lost leg should let go of what it held.")
	TEST_ASSERT(harpy.is_holding(right_knife), "The right talon should still hold on.")

/// Talons snatch loose things from the level below, and only from where the flier can reach.
/datum/unit_test/flight/snatching

/datum/unit_test/flight/snatching/Run()
	var/mob/living/carbon/human/harpy = make_flier(/datum/species/harpy, air)
	var/datum/component/talon_feet/talons = harpy.GetComponent(/datum/component/talon_feet)
	var/obj/item/weapon/knife/hunting/prize = allocate(/obj/item/weapon/knife/hunting, ground)
	var/obj/item/weapon/knife/hunting/distant = allocate(/obj/item/weapon/knife/hunting, locate(ground.x + 3, ground.y, ground.z))
	TEST_ASSERT(!talons.can_snatch(distant), "Something three tiles away should be out of reach.")
	TEST_ASSERT(talons.can_snatch(prize), "Something right below should be in reach.")
	talons.snatch(prize)
	TEST_ASSERT(harpy.is_holding(prize), "The harpy should have snatched the knife.")
	TEST_ASSERT_EQUAL(harpy.loc, air, "Snatching should not bring the harpy down.")
	TEST_ASSERT(harpy.stamina > 0, "Snatching should cost effort.")

/// A real click never names what lies below, only the open air above it.
/datum/unit_test/flight/clicking_through_air

/datum/unit_test/flight/clicking_through_air/Run()
	var/mob/living/carbon/human/harpy = make_diver()
	var/turf/air_beside = get_step(air, EAST)
	var/turf/ground_beside = get_step(ground, EAST)
	var/mob/living/carbon/human/prey = allocate(/mob/living/carbon/human, ground_beside)
	var/datum/action/cooldown/talon_dive/dive = get_dive(harpy)
	TEST_ASSERT_EQUAL(dive.find_prey(air_beside), prey, "Clicking the air above someone should find them.")
	TEST_ASSERT_NULL(dive.find_prey(air), "Clicking air above an empty floor should find nobody.")
	prey.forceMove(ground)
	TEST_ASSERT_EQUAL(dive.find_prey(harpy), prey, "Clicking herself should find whoever is right below the harpy.")

	var/obj/item/weapon/knife/hunting/prize = allocate(/obj/item/weapon/knife/hunting, ground_beside)
	harpy.setDir(EAST)
	harpy.UnarmedAttack(air_beside, TRUE, list())
	sleep(1 SECONDS)
	TEST_ASSERT(harpy.is_holding(prize), "Clicking the air above something should snatch it.")
	TEST_ASSERT_EQUAL(harpy.loc, air, "Clicking open air should not make a flier climb down.")

/// Harpies can carry one adult, at a price.
/datum/unit_test/flight/lifting_people

/datum/unit_test/flight/lifting_people/Run()
	var/mob/living/carbon/human/harpy = make_flier(/datum/species/harpy, ground)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human)
	harpy.buckle_mob(passenger, TRUE, TRUE)
	TEST_ASSERT(harpy.encumbrance >= ENCUMBRANCE_HEAVY, "Test setup needs a passenger heavy enough to matter.")
	harpy.stamina = 0
	TEST_ASSERT(harpy.zMove(UP, harpy.can_z_move(UP, ground, air)), "A harpy should lift an adult.")
	TEST_ASSERT_EQUAL(passenger.loc, air, "The passenger should rise with the harpy.")
	var/laden_cost = harpy.stamina
	var/datum/component/flight/flight = get_flight(harpy)
	flight.toggle_perch()
	TEST_ASSERT(!flight.perched, "A harpy should not perch with someone in her talons.")

	passenger.carry_weight = 100
	TEST_ASSERT_NOTNULL(harpy.get_flight_refusal(), "An armoured passenger should be too heavy.")
	harpy.unbuckle_all_mobs(TRUE)
	TEST_ASSERT_EQUAL(passenger.loc, ground, "A released passenger should drop.")
	harpy.forceMove(ground)
	harpy.stamina = 0
	harpy.zMove(UP, air)
	TEST_ASSERT_EQUAL(laden_cost, harpy.stamina * 2, "Carrying someone should cost double.")

/// Yielding brings a flier down unhurt.
/datum/unit_test/flight/yielding

/datum/unit_test/flight/yielding/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, sky)
	flier.surrender()
	TEST_ASSERT_EQUAL(flier.y, ground.y, "A yielding flier should come down.")
	TEST_ASSERT_EQUAL(flier.getBruteLoss(), 0, "Yielding should not hurt.")

/// Lying down in mid-air is refused; on the ground it still ends the flight.
/datum/unit_test/flight/no_lying_in_the_air

/datum/unit_test/flight/no_lying_in_the_air/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, sky)
	flier.lay_down()
	TEST_ASSERT_NOTNULL(get_flight(flier), "Trying to lie down should not drop a flier.")
	TEST_ASSERT_EQUAL(flier.loc, sky, "The flier should stay where they were.")
	flier.forceMove(ground)
	flier.lay_down()
	TEST_ASSERT_EQUAL(flier.body_position, LYING_DOWN, "A flier over solid ground should be able to lie down.")
	TEST_ASSERT_NULL(get_flight(flier), "Lying down should end the flight.")

/// Long weapons reach fliers one level up, with nothing in between.
/datum/unit_test/flight/overhead_reach

/datum/unit_test/flight/overhead_reach/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, air)
	var/mob/living/carbon/human/guard = allocate(/mob/living/carbon/human, ground)
	TEST_ASSERT(guard.can_reach_overhead(flier, 2), "A long weapon should reach straight overhead.")
	TEST_ASSERT(!guard.can_reach_overhead(flier, 1), "A short weapon should not reach overhead.")
	flier.forceMove(get_step(air, EAST))
	TEST_ASSERT(guard.can_reach_overhead(flier, 2), "A long weapon should reach overhead one tile aside.")
	flier.forceMove(locate(air.x + 2, air.y, air.z))
	TEST_ASSERT(!guard.can_reach_overhead(flier, 2), "Two tiles aside should be out of reach.")
	flier.forceMove(air)
	allocate(/obj/structure/bridge, air)
	TEST_ASSERT(!guard.can_reach_overhead(flier, 2), "A bridge should shield whoever flies above it.")

/// Hooked weapons pull fliers down with cuts, never with thrusts.
/datum/unit_test/flight/hooking

/datum/unit_test/flight/hooking/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, air)
	var/mob/living/carbon/human/guard = allocate(/mob/living/carbon/human, ground)
	var/obj/item/weapon/polearm/halberd/halberd = allocate(/obj/item/weapon/polearm/halberd)
	var/obj/item/weapon/polearm/spear/spear = allocate(/obj/item/weapon/polearm/spear)
	guard.put_in_active_hand(halberd)

	guard.used_intent = new POLEARM_THRUST(guard, halberd)
	for(var/i in 1 to 50)
		TEST_ASSERT(!halberd.try_hook_flier(flier, guard), "A thrust should not hook a flier.")
	guard.used_intent = new SPEAR_CUT(guard, halberd)
	for(var/i in 1 to 50)
		TEST_ASSERT(!spear.try_hook_flier(flier, guard), "A weapon without a hook should not drag a flier down.")

	var/hooked = FALSE
	for(var/i in 1 to 100)
		hooked = halberd.try_hook_flier(flier, guard)
		if(hooked)
			break
	TEST_ASSERT(hooked, "A halberd's cut should hook a flier before long.")
	TEST_ASSERT_NULL(get_flight(flier), "A hooked flier should stop flying.")
	TEST_ASSERT_EQUAL(flier.loc, ground, "A hooked flier should end up on the ground.")
	TEST_ASSERT(HAS_TRAIT(flier, TRAIT_FLOORED), "A hooked flier should be off their feet.")
	TEST_ASSERT(!halberd.try_hook_flier(flier, guard), "Someone on the ground can't be hooked out of the air.")

/datum/unit_test/flight/proc/make_diver()
	var/mob/living/carbon/human/harpy = make_flier(/datum/species/harpy, air)
	var/obj/item/organ/wings/flight/wings = harpy.getorganslot(ORGAN_SLOT_WINGS)
	TEST_ASSERT_NOTNULL(wings.dive, "Talons should come with a dive.")
	return harpy

/datum/unit_test/flight/proc/get_dive(mob/living/carbon/human/harpy)
	var/obj/item/organ/wings/flight/wings = harpy.getorganslot(ORGAN_SLOT_WINGS)
	return wings.dive

/// On guard with a weapon held for the given attack.
/datum/unit_test/flight/proc/raise_guard(mob/living/carbon/human/guard, weapon_type, intent_type)
	var/obj/item/weapon/weapon = allocate(weapon_type)
	guard.put_in_active_hand(weapon)
	guard.used_intent = new intent_type(guard, weapon)
	guard.apply_status_effect(/datum/status_effect/buff/clash)
	return weapon

/// What a dive needs before it can start.
/datum/unit_test/flight/dive_refusals

/datum/unit_test/flight/dive_refusals/Run()
	var/mob/living/carbon/human/harpy = make_diver()
	var/mob/living/carbon/human/prey = allocate(/mob/living/carbon/human, ground)
	var/datum/action/cooldown/talon_dive/dive = get_dive(harpy)
	TEST_ASSERT_NULL(dive.get_refusal(harpy, prey), "A harpy should be able to dive at someone below.")
	TEST_ASSERT_NOTNULL(dive.get_refusal(harpy, null), "A dive needs somebody to dive at.")
	harpy.stamina = harpy.maximum_stamina - 1
	TEST_ASSERT_NOTNULL(dive.get_refusal(harpy, prey), "A tired harpy should not dive.")
	harpy.stamina = 0
	var/obj/structure/bridge/bridge = allocate(/obj/structure/bridge, air)
	TEST_ASSERT_NOTNULL(dive.get_refusal(harpy, prey), "A bridge should shield whoever stands under it.")
	qdel(bridge)
	for(var/index in 1 to 2)
		harpy.put_in_hand(allocate(/obj/item/weapon/knife/hunting), index)
	TEST_ASSERT_NOTNULL(dive.get_refusal(harpy, prey), "Full talons should not dive.")
	harpy.drop_all_held_items()
	allocate(/obj/structure/fluff/statue/gargoyle, ground)
	var/datum/component/flight/flight = get_flight(harpy)
	flight.toggle_perch()
	TEST_ASSERT_NOTNULL(dive.get_refusal(harpy, prey), "A perched harpy should not dive.")
	TEST_ASSERT(!(dive in harpy.actions), "The dive should go away with the talons.")
	flight.toggle_perch()
	TEST_ASSERT(dive in harpy.actions, "The dive should come back with the talons.")

/// An unwary target is raked and knocked down; the harpy stays on the wing.
/datum/unit_test/flight/dive_hits

/datum/unit_test/flight/dive_hits/Run()
	var/mob/living/carbon/human/harpy = make_diver()
	var/mob/living/carbon/human/prey = allocate(/mob/living/carbon/human, ground)
	var/datum/action/cooldown/talon_dive/dive = get_dive(harpy)
	// A critical miss is always possible, so more than one try.
	for(var/i in 1 to 10)
		dive.strike(harpy, prey, 1, get_flight(harpy))
		if(prey.getBruteLoss())
			break
		harpy.AddComponent(/datum/component/flight/winged, harpy.getorganslot(ORGAN_SLOT_WINGS))
		harpy.forceMove(air)
	TEST_ASSERT(prey.getBruteLoss() > 0, "A dive should hurt.")
	TEST_ASSERT(HAS_TRAIT(prey, TRAIT_FLOORED), "A dive should knock its target down.")
	TEST_ASSERT_NOTNULL(get_flight(harpy), "A dive that lands should not end the flight.")
	TEST_ASSERT(!HAS_TRAIT(harpy, TRAIT_FLOORED), "A dive that lands should leave the harpy on her feet.")

/// A parry spoils the dive but leaves the harpy flying.
/datum/unit_test/flight/dive_parried

/datum/unit_test/flight/dive_parried/Run()
	var/mob/living/carbon/human/harpy = make_diver()
	var/mob/living/carbon/human/prey = allocate(/mob/living/carbon/human, ground)
	prey.adjust_skill_level(/datum/attribute/skill/combat/swords, 40)
	prey.put_in_active_hand(allocate(/obj/item/weapon/sword))
	prey.cmode = TRUE
	prey.d_intent = INTENT_PARRY
	prey.setDir(NORTH)
	var/datum/action/cooldown/talon_dive/dive = get_dive(harpy)
	// A critical miss is a crash whatever the prey does, so more than one try.
	for(var/i in 1 to 10)
		prey.last_parry = 0
		prey.stamina = 0
		dive.strike(harpy, prey, 1, get_flight(harpy))
		if(get_flight(harpy))
			break
		harpy.AddComponent(/datum/component/flight/winged, harpy.getorganslot(ORGAN_SLOT_WINGS))
		harpy.forceMove(air)
	TEST_ASSERT_NOTNULL(get_flight(harpy), "A parry should not bring the harpy down.")
	TEST_ASSERT_EQUAL(prey.getBruteLoss(), 0, "A parried dive should not hurt.")

/// A raised guard turns the dive against the diver, for the guard and for whoever stands beside them.
/datum/unit_test/flight/dive_meets_guard

/datum/unit_test/flight/dive_meets_guard/Run()
	for(var/case in list("own spear", "neighbour's spear", "short weapon"))
		var/mob/living/carbon/human/harpy = make_diver()
		var/mob/living/carbon/human/prey = allocate(/mob/living/carbon/human, ground)
		var/mob/living/carbon/human/guard = case == "neighbour's spear" ? allocate(/mob/living/carbon/human, get_step(ground, EAST)) : prey
		var/obj/item/weapon/weapon
		if(case == "short weapon")
			weapon = raise_guard(guard, /obj/item/weapon/sword, /datum/intent/sword/cut)
		else
			weapon = raise_guard(guard, /obj/item/weapon/polearm/spear, POLEARM_THRUST)
		TEST_ASSERT(guard in GLOB.raised_guards, "A raised guard should be on the list.")
		var/usual_force = weapon.force
		var/datum/action/cooldown/talon_dive/dive = get_dive(harpy)
		dive.strike(harpy, prey, 1, get_flight(harpy))
		TEST_ASSERT_EQUAL(prey.getBruteLoss(), 0, "The guard should hold ([case]).")
		TEST_ASSERT(harpy.getBruteLoss() > 0, "The diver should be hurt ([case]).")
		TEST_ASSERT_NULL(get_flight(harpy), "The diver should crash ([case]).")
		TEST_ASSERT(HAS_TRAIT(harpy, TRAIT_FLOORED), "The diver should be off her feet ([case]).")
		TEST_ASSERT_EQUAL(weapon.force, usual_force, "The weapon should be as it was ([case]).")
		TEST_ASSERT(!(guard in GLOB.raised_guards), "Meeting a dive should use the guard up ([case]).")
		for(var/mob/living/done as anything in list(harpy, prey, guard))
			if(QDELETED(done))
				continue
			allocated -= done
			qdel(done)

/// A guard with a long weapon strikes at hostile fliers overhead and lets peaceful ones pass.
/datum/unit_test/flight/guard_against_passing

/datum/unit_test/flight/guard_against_passing/Run()
	var/mob/living/carbon/human/harpy = make_flier(/datum/species/harpy, locate(air.x + 3, air.y, air.z))
	var/mob/living/carbon/human/guard = allocate(/mob/living/carbon/human, ground)
	raise_guard(guard, /obj/item/weapon/polearm/spear, POLEARM_THRUST)
	harpy.cmode = FALSE
	for(var/i in 1 to 2)
		step(harpy, WEST)
	TEST_ASSERT(guard.has_status_effect(/datum/status_effect/buff/clash), "A peaceful flier should pass unharmed.")
	step(harpy, EAST)
	step(harpy, EAST)
	harpy.cmode = TRUE
	step(harpy, WEST)
	TEST_ASSERT(guard.has_status_effect(/datum/status_effect/buff/clash), "Two tiles away should be too far.")
	step(harpy, WEST)
	TEST_ASSERT(!guard.has_status_effect(/datum/status_effect/buff/clash), "The guard should strike at a hostile flier overhead.")

/// The shadow lies on the ground below, in the sun only.
/datum/unit_test/flight/shadow

/datum/unit_test/flight/shadow/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, sky)
	var/datum/component/flight/flight = get_flight(flier)
	var/obj/effect/flyer_shadow/shadow = flight.shadow
	TEST_ASSERT_EQUAL(shadow.loc, ground, "The shadow should fall through open air to the ground.")
	GLOB.tod = TOD_NIGHT
	shadow.update_shadow()
	TEST_ASSERT_NULL(shadow.loc, "There should be no shadow at night.")
	GLOB.tod = TOD_DAY
	ground.outdoor_effect = SSoutdoor_effects.get_outdoor_state(SKY_BLOCKED, TRUE)
	shadow.update_shadow()
	TEST_ASSERT_NULL(shadow.loc, "There should be no shadow under a roof.")
	ground.outdoor_effect = SSoutdoor_effects.get_outdoor_state(SKY_VISIBLE, FALSE)
	shadow.update_shadow()
	TEST_ASSERT_EQUAL(shadow.loc, ground, "The shadow should come back with the sun.")
	flight.land()
	TEST_ASSERT(QDELETED(shadow), "The shadow should be gone after landing.")

/// The broom pays for the flight, and losing it ends the flight.
/datum/unit_test/flight/broom

/datum/unit_test/flight/broom/Run()
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human)
	var/obj/item/broom/flying/broom = allocate(/obj/item/broom/flying)
	rider.put_in_hands(broom)
	TEST_ASSERT(!broom.can_ride(rider), "Someone without magic should not wake the broom.")
	rider.adjust_skill_level(/datum/attribute/skill/magic/arcane, 10)
	TEST_ASSERT(broom.can_ride(rider), "A mage should wake the broom.")
	rider.stamina = 0
	rider.m_intent = MOVE_INTENT_RUN
	rider.AddComponent(/datum/component/flight/broom, broom)
	rider.forceMove(air)
	var/full = broom.charge
	step(rider, EAST)
	TEST_ASSERT(broom.charge < full, "Flying should drain the broom.")
	TEST_ASSERT_EQUAL(rider.stamina, 0, "Riding a broom should not tire the rider.")
	var/ridden_charge = broom.charge
	broom.charge_counted_at = world.time - 1 MINUTES
	broom.recount_charge()
	TEST_ASSERT_EQUAL(broom.charge, ridden_charge, "A ridden broom should not recharge.")
	rider.dropItemToGround(broom)
	TEST_ASSERT_NULL(get_flight(rider), "Losing the broom should end the flight.")
	TEST_ASSERT_EQUAL(rider.y, ground.y, "Losing the broom should drop the rider.")

	broom.charge = 0
	broom.charge_counted_at = world.time - 1 MINUTES
	broom.recount_charge()
	TEST_ASSERT(broom.charge > 0, "A resting broom should recharge.")
	var/before_potion = broom.charge
	var/obj/item/reagent_containers/glass/bottle/manapot/potion = allocate(/obj/item/reagent_containers/glass/bottle/manapot)
	potion.reagents.flags |= DRAINABLE
	broom.attackby(potion, rider)
	TEST_ASSERT(broom.charge > before_potion, "A mana potion should charge the broom.")

/// A steady wind that blows east.
/datum/particle_weather/unit_test_wind
	name = "unit test wind"
	weather_scroll_x = 512
	weather_scroll_y = 0
	wind_strength = 1
	severity = 100
	running = TRUE

/// Wind blows fliers downwind and makes flying against it harder; perches and roofs shelter from it.
/datum/unit_test/flight/wind
	var/datum/particle_weather/old_weather

/datum/unit_test/flight/wind/Destroy()
	SSParticleWeather.runningWeather = old_weather
	return ..()

/datum/unit_test/flight/wind/Run()
	old_weather = SSParticleWeather.runningWeather
	SSParticleWeather.runningWeather = null
	var/mob/living/carbon/human/flier = make_flier(/datum/species/harpy, air)
	var/datum/component/flight/flight = get_flight(flier)
	flight.feel_wind()
	TEST_ASSERT_EQUAL(flight.wind, 0, "There should be no wind in clear weather.")
	TEST_ASSERT_EQUAL(flight.get_tile_effort(WEST), 1, "Flying in calm air should cost the plain price.")

	var/datum/particle_weather/unit_test_wind/storm = allocate(/datum/particle_weather/unit_test_wind)
	TEST_ASSERT_EQUAL(storm.wind_dir, EAST, "The wind should blow the way the weather drifts.")
	SSParticleWeather.runningWeather = storm
	flight.feel_wind()
	TEST_ASSERT_EQUAL(flight.wind, 1, "A flier in the open should feel the storm.")
	TEST_ASSERT_EQUAL(flight.get_tile_effort(EAST), 1, "Flying with the wind should cost no extra.")
	TEST_ASSERT(flight.get_tile_effort(WEST) > flight.get_tile_effort(NORTH), "Flying against the wind should be harder than across it.")
	TEST_ASSERT(flight.get_tile_effort(NORTH) > 1, "Flying across the wind should be harder than with it.")

	flier.setDir(NORTH)
	flight.next_gust = 0
	flight.feel_wind()
	TEST_ASSERT_EQUAL(flier.loc, get_step(air, EAST), "A gust should blow the flier one tile downwind.")
	TEST_ASSERT_EQUAL(flier.dir, NORTH, "A gust should not turn the flier.")
	TEST_ASSERT(!COOLDOWN_FINISHED(flight, next_gust), "The next gust should take a while.")

	var/turf/roofed = get_step(flier, EAST)
	roofed.outdoor_effect = SSoutdoor_effects.get_outdoor_state(SKY_BLOCKED, TRUE)
	flight.gust()
	TEST_ASSERT_EQUAL(flier.loc, get_step(air, EAST), "A gust should not blow the flier under a roof.")
	flier.forceMove(roofed)
	flight.feel_wind()
	TEST_ASSERT_EQUAL(flight.wind, 0, "There should be no wind under a roof.")

	allocate(/obj/structure/fluff/statue/gargoyle, ground)
	flier.forceMove(air)
	flight.toggle_perch()
	TEST_ASSERT(flight.perched, "The harpy should perch on the statue below.")
	flight.next_gust = 0
	flight.feel_wind()
	TEST_ASSERT(flight.perched, "A gust should not blow a flier off a perch.")

/// Aasimar recover in mid-air at half pace, until they move or are hurt, and their time limit runs on.
/datum/unit_test/flight/resting_aloft

/datum/unit_test/flight/resting_aloft/Run()
	var/mob/living/carbon/human/flier = make_flier(/datum/species/aasimar, sky)
	var/datum/component/flight/winged/flight = get_flight(flier)
	var/limit_timer = flight.limit_timer
	var/limb_key = flier.icon_render_key
	flight.toggle_perch()
	TEST_ASSERT(flight.resting_aloft, "An aasimar should rest in the open air.")
	TEST_ASSERT(flight.is_resting(), "The perch button should show the rest.")
	TEST_ASSERT_EQUAL(flight.limit_timer, limit_timer, "Resting in the air should not restart the time limit.")
	TEST_ASSERT(flight.wings.is_open, "The wings should spread.")
	TEST_ASSERT(flier.icon_render_key != limb_key, "The spread wings should be drawn.")
	flier.stamina = 100
	flier.last_fatigued = -INFINITY
	flier.update_stamina()
	var/aloft_recovery = 100 - flier.stamina
	TEST_ASSERT(aloft_recovery > 0, "Resting in the air should restore stamina.")
	step(flier, EAST)
	TEST_ASSERT(!flight.resting_aloft, "Moving should end the rest.")
	TEST_ASSERT(!flight.wings.is_open, "The wings should fold after the rest.")
	TEST_ASSERT_EQUAL(flier.icon_render_key, limb_key, "The folded wings should be drawn again.")
	TEST_ASSERT(HAS_TRAIT(flier, TRAIT_FLIGHT_STRAIN), "Flying on should strain the flier again.")

	flight.toggle_perch()
	SEND_SIGNAL(flier, COMSIG_MOB_APPLY_DAMAGE, 1, BRUTE, BODY_ZONE_CHEST)
	TEST_ASSERT(!flight.resting_aloft, "A blow should end the rest.")
	TEST_ASSERT_NULL(flight.rest_glow, "The glow should fade with the rest.")
	flight.toggle_perch()
	flight.land()
	TEST_ASSERT(!HAS_TRAIT(flier, TRAIT_RESTING_ALOFT), "Landing should end the rest.")
	flier.stamina = 100
	flier.last_fatigued = -INFINITY
	flier.update_stamina()
	TEST_ASSERT(abs((100 - flier.stamina) - 2 * aloft_recovery) <= 1, "Rest in the air should restore half as much as rest on the ground.")

	var/mob/living/carbon/human/harpy = make_flier(/datum/species/harpy, sky)
	var/datum/component/flight/winged/harpy_flight = get_flight(harpy)
	harpy_flight.toggle_perch()
	TEST_ASSERT(!harpy_flight.resting_aloft, "A harpy should not rest on empty air.")

/// A mage in the air on a broom.
/datum/unit_test/flight/proc/make_rider(turf/start)
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human)
	var/obj/item/broom/flying/broom = allocate(/obj/item/broom/flying)
	rider.adjust_skill_level(/datum/attribute/skill/magic/arcane, 10)
	rider.put_in_hands(broom)
	rider.AddComponent(/datum/component/flight/broom, broom)
	rider.forceMove(start)
	return rider

/// Stronger ointments improve a broom one grade at a time, and it keeps its dye.
/datum/unit_test/flight/broom_grades

/datum/unit_test/flight/broom_grades/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/item/broom/flying/broom = allocate(/obj/item/broom/flying)
	user.put_in_hands(broom)
	var/obj/structure/dye_bin/bin = allocate(/obj/structure/dye_bin)
	broom.melee_attack_chain(user, bin)
	TEST_ASSERT_EQUAL(bin.inserted, broom, "A flying broom should fit into a dye bin.")
	bin.inserted = null
	user.put_in_hands(broom)
	broom.add_atom_colour("#ff0000", FIXED_COLOUR_PRIORITY)
	for(var/list/attempt as anything in list(
		list(/datum/reagent/flying_ointment/tempest, "witch's broom"),
		list(/datum/reagent/flying_ointment/gale, "gale broom"),
		list(/datum/reagent/flying_ointment/tempest, "tempest broom"),
	))
		var/obj/item/reagent_containers/glass/bottle/jar = allocate(/obj/item/reagent_containers/glass/bottle)
		jar.reagents.clear_reagents()
		jar.reagents.flags |= DRAINABLE
		jar.reagents.add_reagent(attempt[1], 25)
		var/old_charge = broom.max_charge
		var/old_speed = broom.speed_bonus
		var/old_name = broom.name
		broom.attackby(jar, user)
		TEST_ASSERT_EQUAL(broom.name, attempt[2], "Rubbing [attempt[1]] into a [old_name] gave the wrong broom.")
		if(broom.name != old_name)
			TEST_ASSERT(broom.max_charge > old_charge && broom.speed_bonus > old_speed, "A better broom should hold more and fly faster.")
	TEST_ASSERT_EQUAL(broom.color, "#ff0000", "A better broom should keep its dye.")
	var/obj/item/broom/flying/tempest/bought = allocate(/obj/item/broom/flying/tempest)
	TEST_ASSERT_EQUAL(bought.charge, 200, "A tempest broom should start with its full charge.")

/// Two charms fit on a broom; they are drawn in flight, a lantern lights the way, and they come off again.
/datum/unit_test/flight/broom_charms

/datum/unit_test/flight/broom_charms/Run()
	var/mob/living/carbon/human/rider = make_rider(air)
	var/datum/component/flight/broom/ride = get_flight(rider)
	var/obj/item/broom/flying/broom = ride.broom
	TEST_ASSERT_EQUAL(length(ride.drawn_broom), 1, "A plain broom should be drawn alone.")
	var/list/charm_types = list(/obj/item/flashlight/flare/torch/lantern, /obj/item/natural/feather, /obj/item/jingle_bells)
	for(var/charm_type in charm_types)
		var/obj/item/charm = allocate(charm_type)
		rider.put_in_inactive_hand(charm)
		broom.attackby(charm, rider)
		if(charm.loc == rider)
			rider.dropItemToGround(charm)
	TEST_ASSERT_EQUAL(length(broom.charms), 2, "Only two charms should fit on a broom.")
	TEST_ASSERT_EQUAL(length(ride.drawn_broom), 3, "Both charms should be drawn on the ridden broom.")
	TEST_ASSERT_NOTNULL(ride.lantern_light, "A lantern should shine in flight.")
	TEST_ASSERT_EQUAL(broom.attack_hand_secondary(rider), SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN, "A charm should come off.")
	TEST_ASSERT_EQUAL(length(broom.charms), 1, "One charm should be left.")
	TEST_ASSERT_EQUAL(length(ride.drawn_broom), 2, "One charm should still be drawn.")
	ride.land()
	TEST_ASSERT_NULL(ride.lantern_light, "The lantern should go out after landing.")

/// A bound broom comes when called, unless somebody holds it; binding a new one frees the old.
/datum/unit_test/flight/broom_calling

/datum/unit_test/flight/broom_calling/Run()
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human)
	rider.adjust_skill_level(/datum/attribute/skill/magic/arcane, 10)
	var/obj/item/broom/flying/broom = allocate(/obj/item/broom/flying)
	rider.put_in_hands(broom)
	broom.bond_with(rider)
	TEST_ASSERT_EQUAL(broom.bond?.owner, rider, "The rite should bind the broom to the rider.")
	var/datum/action/cooldown/call_broom/call_action = broom.bond

	rider.dropItemToGround(broom)
	broom.forceMove(locate(rider.x + 3, rider.y, rider.z))
	TEST_ASSERT(call_action.Trigger(), "A nearby broom should answer.")
	sleep(1 SECONDS)
	TEST_ASSERT(rider.is_holding(broom), "A nearby broom should fly into the hand.")
	TEST_ASSERT_EQUAL(broom.pixel_x, initial(broom.pixel_x), "The broom should not be left off its place.")
	TEST_ASSERT(call_action.next_use_time > world.time, "Calling should take a while to recover.")

	rider.dropItemToGround(broom)
	thief.put_in_hands(broom)
	call_action.next_use_time = 0
	call_action.Trigger()
	TEST_ASSERT_EQUAL(broom.loc, thief, "A held broom should stay where it is.")

	var/obj/item/broom/flying/second = allocate(/obj/item/broom/flying)
	rider.put_in_hands(second)
	second.bond_with(rider)
	TEST_ASSERT_NULL(broom.bond, "Binding a second broom should free the first.")
	TEST_ASSERT_EQUAL(second.bond?.owner, rider, "The second broom should be bound.")
	qdel(second)
	TEST_ASSERT_NULL(locate(/datum/action/cooldown/call_broom) in rider.actions, "Losing the broom should end the bond.")

/// The hum is only for riders whose preferences allow it, and losing focus to it makes the broom dip.
/datum/unit_test/flight/broom_hum

/datum/unit_test/flight/broom_hum/Run()
	var/mob/living/carbon/human/other = make_rider(air)
	var/datum/component/flight/broom/other_ride = get_flight(other)
	TEST_ASSERT_NULL(other_ride.hum_action, "Riders who did not ask for it should have no button.")
	other_ride.land()

	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human)
	var/obj/item/broom/flying/broom = allocate(/obj/item/broom/flying)
	rider.put_in_hands(broom)
	rider.AddComponent(/datum/component/flight/broom, broom)
	rider.forceMove(sky)
	var/datum/component/flight/broom/ride = get_flight(rider)
	TEST_ASSERT_NOTNULL(ride.hum_action, "Riders who asked for it should have the button.")
	ride.process(2)
	TEST_ASSERT_EQUAL(get_arousal(rider), 0, "The broom should stay quiet until it is asked.")
	ride.hum_action.Trigger()
	TEST_ASSERT(ride.humming, "The button should start the hum.")
	ride.process(2)
	var/still = get_arousal(rider)
	TEST_ASSERT(still > 0, "The hum should be felt.")
	ride.tiles_flown = 8
	ride.process(2)
	TEST_ASSERT(get_arousal(rider) - still > still, "The hum should be stronger in fast flight.")
	SEND_SIGNAL(rider, COMSIG_SEX_CLIMAX, null, rider, rider, broom, FALSE)
	sleep(3)
	TEST_ASSERT_EQUAL(rider.loc, air, "Losing focus should drop the broom one level.")
	TEST_ASSERT_NOTNULL(get_flight(rider), "The rider should still be flying after the dip.")
	TEST_ASSERT(!ride.humming, "The hum should stop after the dip.")

/datum/unit_test/flight/broom_hum/proc/get_arousal(mob/living/rider)
	var/list/data = list()
	SEND_SIGNAL(rider, COMSIG_SEX_GET_AROUSAL, data)
	return data["arousal"]
