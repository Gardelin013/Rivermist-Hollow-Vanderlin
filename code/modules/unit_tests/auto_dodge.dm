/// Loses every dodge roll and remembers the score it was rolled on.
/mob/living/carbon/human/unit_test_dodge_score
	var/last_score

/mob/living/carbon/human/unit_test_dodge_score/defense_diceroll(score, mob/living/attacker)
	last_score = score
	return DICE_FAILURE

/// Automatic dodging: which tile is picked, when it is refused, what it costs.
/datum/unit_test/auto_dodge
	abstract_type = /datum/unit_test/auto_dodge
	/// Middle of the test room, where the defender stands.
	var/turf/centre
	/// The punch thrown by dodge_once(). A new human's own first intent is a harmless touch.
	var/datum/intent/attack

/datum/unit_test/auto_dodge/New()
	. = ..()
	centre = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)

/datum/unit_test/auto_dodge/Destroy()
	centre = null
	attack = null
	return ..()

/// A dodging defender in the middle of the room who wins the dodge rolls.
/datum/unit_test/auto_dodge/proc/make_defender()
	var/mob/living/carbon/human/defender = allocate(/mob/living/carbon/human, centre)
	ADD_TRAIT(defender, TRAIT_EVASIVE, TRAIT_SOURCE_UNIT_TESTS)
	defender.cmode = TRUE
	defender.d_intent = INTENT_DODGE
	return defender

/datum/unit_test/auto_dodge/proc/make_attacker(direction)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, get_step(centre, direction))
	attack = allocate(INTENT_HARM, attacker)
	return attacker

/// Attacks a rested defender until one dodge works, then puts them back. Returns the tile dodged to, or null if no try worked.
/datum/unit_test/auto_dodge/proc/dodge_once(mob/living/defender, mob/living/attacker)
	for(var/attempt in 1 to 10)
		defender.last_dodge = -INFINITY
		defender.stamina = 0
		if(defender.checkdefense(attack, attacker) != DEFENSE_DODGE)
			continue
		. = defender.loc
		QDEL_NULL(defender.throwing)
		defender.forceMove(centre)
		return

/datum/unit_test/auto_dodge/proc/set_speed(mob/living/target, speed)
	target.attributes.raw_attribute_list[STAT_SPEED] = speed
	target.attributes.attribute_list[STAT_SPEED] = speed

/// The score defender's next dodge against attacker is rolled on.
/datum/unit_test/auto_dodge/proc/get_score(mob/living/carbon/human/unit_test_dodge_score/defender, mob/living/attacker, seen = TRUE)
	defender.last_score = null
	defender.last_dodge = -INFINITY
	defender.stamina = 0
	defender.attempt_dodge(attack, attacker, seen)
	return defender.last_score

/// Parrying is the default, and the button and the stance follow each other.
/datum/unit_test/auto_dodge/stance_button

/datum/unit_test/auto_dodge/stance_button/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	TEST_ASSERT_EQUAL(human.d_intent, INTENT_PARRY, "A new human should parry by default.")
	var/datum/hud/human/hud = new(human)
	human.hud_used = hud
	var/atom/movable/screen/def_intent/button = hud.def_intent
	var/parry_icon = button?.icon_state
	human.def_intent_change(INTENT_DODGE)
	var/dodge_icon = button?.icon_state
	var/on_screen = (button in hud.static_inventory)
	human.hud_used = null
	qdel(hud)
	TEST_ASSERT_EQUAL(parry_icon, "def[INTENT_PARRY]n", "The button should start on parry.")
	TEST_ASSERT_EQUAL(dodge_icon, "def[INTENT_DODGE]n", "The button should follow the change to dodging.")
	TEST_ASSERT(on_screen, "The button should be among the static screens.")
	TEST_ASSERT(("def[INTENT_PARRY]n" in icon_states('icons/mob/roguehud.dmi')) && ("def[INTENT_DODGE]n" in icon_states('icons/mob/roguehud.dmi')), "Both button states should exist.")

/// The stance decides the defense; a parrying mob never dodges.
/datum/unit_test/auto_dodge/stance_decides_defense

/datum/unit_test/auto_dodge/stance_decides_defense/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	TEST_ASSERT_NOTNULL(dodge_once(defender, attacker), "A mob set to dodge should dodge on its own.")
	defender.d_intent = INTENT_PARRY
	TEST_ASSERT_NULL(dodge_once(defender, attacker), "A mob set to parry dodged.")

/// Deadly things and ones that carry off whoever steps on them are never a place to dodge to.
/datum/unit_test/auto_dodge/refuses_hazard_objects

/datum/unit_test/auto_dodge/refuses_hazard_objects/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/turf/side = get_step(centre, NORTH)
	TEST_ASSERT(defender.is_valid_dodge_turf(side), "A clear floor should be fine to dodge to.")
	for(var/hazard_type in list(
		/obj/effect/mine,
		/obj/effect/temp_visual/target,
		/obj/structure/fluff/traveltile,
		/obj/structure/sawblade_trap,
		/obj/structure/trap/shock,
	))
		var/obj/hazard = allocate(hazard_type, side)
		TEST_ASSERT(!defender.is_valid_dodge_turf(side), "[hazard_type] should rule its tile out.")
		allocated -= hazard
		qdel(hazard)
	TEST_ASSERT(defender.is_valid_dodge_turf(side), "The tile should be fine again once the hazards are gone.")

/// Milder hazards are allowed but count as harmful, and only while they can hurt.
/datum/unit_test/auto_dodge/rates_mild_hazards

/datum/unit_test/auto_dodge/rates_mild_hazards/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/turf/side = get_step(centre, NORTH)
	TEST_ASSERT_EQUAL(defender.get_dodge_harm(side), 0, "A clear floor should be harmless.")
	for(var/hazard_type in list(
		/obj/machinery/light/fueled/campfire,
		/obj/structure/flora/grass/bush,
		/obj/structure/flora/grass/bush_meagre,
		/obj/structure/flora/grass/thorn_bush,
		/obj/structure/kneestingers,
	))
		var/obj/hazard = allocate(hazard_type, side)
		TEST_ASSERT(defender.is_valid_dodge_turf(side), "[hazard_type] should be allowed as a last resort.")
		TEST_ASSERT(defender.get_dodge_harm(side) > 0, "[hazard_type] should count as harmful.")
		allocated -= hazard
		qdel(hazard)

	var/obj/item/restraints/legcuffs/beartrap/trap = allocate(/obj/item/restraints/legcuffs/beartrap, side)
	trap.armed = FALSE
	TEST_ASSERT_EQUAL(defender.get_dodge_harm(side), 0, "A sprung mantrap is harmless.")
	trap.armed = TRUE
	TEST_ASSERT(defender.is_valid_dodge_turf(side), "An armed mantrap should be allowed as a last resort.")
	TEST_ASSERT(defender.get_dodge_harm(side) > 0, "An armed mantrap should count as harmful.")
	trap.armed = FALSE

	allocate(/obj/structure/kneestingers, side)
	ADD_TRAIT(defender, TRAIT_KNEESTINGER_IMMUNITY, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT_EQUAL(defender.get_dodge_harm(side), 0, "Kneestingers should be harmless to someone immune.")

/// Cornered by mild hazards, a mob dodges into the least bad one.
/datum/unit_test/auto_dodge/last_resorts

/datum/unit_test/auto_dodge/last_resorts/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/turf/north = get_step(centre, NORTH)
	var/turf/south = get_step(centre, SOUTH)
	var/turf/west = get_step(centre, WEST)
	allocate(/obj/structure/kneestingers, north)
	allocate(/obj/structure/kneestingers, south)
	var/obj/structure/kneestingers/stingers = allocate(/obj/structure/kneestingers, west)
	defender.setDir(EAST)
	defender.fixedeye = TRUE
	TEST_ASSERT_NOTNULL(defender.find_dodge_turf(attacker), "A mob surrounded by kneestingers should still find a tile.")

	allocated -= stingers
	qdel(stingers)
	var/obj/machinery/light/fueled/campfire/fire = allocate(/obj/machinery/light/fueled/campfire, west)
	for(var/attempt in 1 to 15)
		TEST_ASSERT_EQUAL(defender.find_dodge_turf(attacker), west, "A campfire should be picked over kneestingers (attempt [attempt]).")
	allocated -= fire
	qdel(fire)
	allocate(/obj/effect/mine, west)
	var/turf/landed = dodge_once(defender, attacker)
	TEST_ASSERT(landed == north || landed == south, "A mob between a mine and kneestingers should dodge into the kneestingers.")

/// Lava and deep water are no place/// Lava and deep water are no place to dodge to; shallows are, and so is deep water for a swimmer.
/datum/unit_test/auto_dodge/refuses_hazard_turfs

/datum/unit_test/auto_dodge/refuses_hazard_turfs/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/turf/side = get_step(centre, NORTH)
	var/original_type = side.type
	var/list/original_baseturfs = side.baseturfs

	side = side.ChangeTurf(/turf/open/lava)
	var/lava_ok = defender.is_valid_dodge_turf(side)
	side = side.ChangeTurf(/turf/open/water/ocean)
	var/shallows_ok = defender.is_valid_dodge_turf(side)
	side = side.ChangeTurf(/turf/open/water/ocean/abyss)
	var/deep_ok = defender.is_valid_dodge_turf(side)
	defender.movement_type |= SWIMMING
	var/deep_swimming_ok = defender.is_valid_dodge_turf(side)
	defender.movement_type &= ~SWIMMING
	side.ChangeTurf(original_type, original_baseturfs)

	TEST_ASSERT(!lava_ok, "Lava should be ruled out.")
	TEST_ASSERT(shallows_ok, "Shallow water should be fine.")
	TEST_ASSERT(!deep_ok, "Deep water should be ruled out for a mob on foot.")
	TEST_ASSERT(deep_swimming_ok, "Deep water should be fine for a mob already swimming.")

/// A tile the mob could not step onto is ruled out, whether the obstacle stands there or on the mob's own tile.
/datum/unit_test/auto_dodge/refuses_blocked_tiles

/datum/unit_test/auto_dodge/refuses_blocked_tiles/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/turf/north = get_step(centre, NORTH)
	var/turf/south = get_step(centre, SOUTH)

	var/obj/structure/fluff/railing/own_railing = allocate(/obj/structure/fluff/railing, centre)
	own_railing.setDir(NORTH)
	TEST_ASSERT(!defender.is_valid_dodge_turf(north), "A railing on the mob's own tile should block that side.")
	TEST_ASSERT(defender.is_valid_dodge_turf(south), "A railing should block only its own side.")

	var/obj/structure/fluff/railing/far_railing = allocate(/obj/structure/fluff/railing, south)
	far_railing.setDir(NORTH)
	TEST_ASSERT(!defender.is_valid_dodge_turf(south), "A railing on the near side of the next tile should block it.")

	allocate(/mob/living/carbon/human, get_step(centre, WEST))
	TEST_ASSERT(!defender.is_valid_dodge_turf(get_step(centre, WEST)), "A standing person should block their tile.")

	var/turf/east = get_step(centre, EAST)
	allocate(/obj/structure/table/wood, centre)
	TEST_ASSERT(defender.is_valid_dodge_turf(east), "A mob on a table should be able to leave it.")
	allocate(/obj/structure/closet, east)
	TEST_ASSERT(!defender.is_valid_dodge_turf(east), "A closet should block its tile.")

/// With two sides harmful, every dodge goes to the third; with all three deadly, nobody dodges.
/datum/unit_test/auto_dodge/moves_to_the_safe_side

/datum/unit_test/auto_dodge/moves_to_the_safe_side/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/turf/west = get_step(centre, WEST)
	allocate(/obj/structure/flora/grass/bush, get_step(centre, NORTH))
	allocate(/obj/structure/flora/grass/thorn_bush, get_step(centre, SOUTH))
	for(var/attempt in 1 to 15)
		TEST_ASSERT_EQUAL(dodge_once(defender, attacker), west, "The dodge should go to the only clean tile (attempt [attempt]).")

	for(var/direction in list(NORTH, SOUTH, WEST))
		allocate(/obj/structure/sawblade_trap, get_step(centre, direction))
	TEST_ASSERT_NULL(dodge_once(defender, attacker), "A mob with death on every side dodged.")
	TEST_ASSERT_EQUAL(defender.loc, centre, "A mob with death on every side moved.")

/// Free sides are used at random, never the attacker's.
/datum/unit_test/auto_dodge/spreads_over_free_sides

/datum/unit_test/auto_dodge/spreads_over_free_sides/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/list/used = list()
	for(var/attempt in 1 to 40)
		used |= get_dir(centre, dodge_once(defender, attacker))
	TEST_ASSERT(!(EAST in used), "A dodge went into the attacker.")
	TEST_ASSERT_EQUAL(length(used), 3, "Three free sides should all get used.")

/// A fixed eye retreats straight back while it can, and still dodges sideways when it cannot.
/datum/unit_test/auto_dodge/fixed_eye_goes_back

/datum/unit_test/auto_dodge/fixed_eye_goes_back/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/turf/west = get_step(centre, WEST)
	defender.setDir(EAST)
	defender.fixedeye = TRUE
	for(var/attempt in 1 to 15)
		TEST_ASSERT_EQUAL(dodge_once(defender, attacker), west, "A fixed-eye dodge should go straight back (attempt [attempt]).")
	allocate(/obj/structure/flora/grass/bush, west)
	var/turf/sideways = dodge_once(defender, attacker)
	TEST_ASSERT_NOTNULL(sideways, "A fixed-eye mob with danger behind should dodge sideways.")
	TEST_ASSERT_NOTEQUAL(sideways, west, "A fixed-eye mob backed into danger.")

/// Tiles next to another enemy, or closer to a diagonal attacker, are left for last.
/datum/unit_test/auto_dodge/keeps_away_from_enemies

/datum/unit_test/auto_dodge/keeps_away_from_enemies/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/turf/north = get_step(centre, NORTH)
	defender.set_faction(list("unit_test_defender"))
	var/mob/living/carbon/human/enemy = allocate(/mob/living/carbon/human, get_step(north, NORTH))
	enemy.set_faction(list("unit_test_enemy"))
	enemy.cmode = TRUE
	TEST_ASSERT(defender.is_dodge_threat(enemy), "An outsider in combat mode should count as a threat.")
	for(var/attempt in 1 to 20)
		TEST_ASSERT_NOTEQUAL(dodge_once(defender, attacker), north, "A dodge went next to a second enemy (attempt [attempt]).")

	enemy.set_faction(list("unit_test_defender"))
	TEST_ASSERT(!defender.is_dodge_threat(enemy), "Someone of our own faction should not count as a threat.")

	attacker.forceMove(get_step(centre, NORTHEAST))
	for(var/attempt in 1 to 20)
		var/turf/landed = dodge_once(defender, attacker)
		TEST_ASSERT_NOTNULL(landed, "A dodge from a diagonal attacker failed (attempt [attempt]).")
		TEST_ASSERT(!(get_dir(centre, landed) & NORTHEAST), "A dodge closed in on a diagonal attacker (attempt [attempt]).")

/// Speed must never leave the dodger standing in place.
/datum/unit_test/auto_dodge/moves_at_any_speed

/datum/unit_test/auto_dodge/moves_at_any_speed/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	for(var/speed in list(1, 10, 22, 30))
		set_speed(defender, speed)
		var/turf/landed = dodge_once(defender, attacker)
		TEST_ASSERT_NOTNULL(landed, "No dodge at speed [speed].")
		TEST_ASSERT_NOTEQUAL(landed, centre, "A dodge at speed [speed] did not move the mob.")

/// Only a dodge that works costs stamina.
/datum/unit_test/auto_dodge/failed_dodge_is_free

/datum/unit_test/auto_dodge/failed_dodge_is_free/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	defender.stamina = 0
	TEST_ASSERT(defender.attempt_dodge(null, attacker), "Test setup: an evasive mob should win its roll.")
	TEST_ASSERT(defender.stamina > 0, "A dodge that worked should cost stamina.")
	QDEL_NULL(defender.throwing)
	defender.forceMove(centre)

	REMOVE_TRAIT(defender, TRAIT_EVASIVE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(defender, TRAIT_UNDODGING, TRAIT_SOURCE_UNIT_TESTS)
	defender.stamina = 0
	defender.last_dodge = -INFINITY
	TEST_ASSERT(!defender.attempt_dodge(null, attacker), "Test setup: a hopeless mob should lose its roll.")
	TEST_ASSERT_EQUAL(defender.stamina, 0, "A failed dodge should cost no stamina.")

/// Dodging in a row slows the next dodges down, and a lull restores them, sooner for a dodge expert.
/datum/unit_test/auto_dodge/cooldown_recovers

/datum/unit_test/auto_dodge/cooldown_recovers/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/rested = defender.get_dodge_cooldown()
	defender.dodge_buildup = DEFENSE_CD_BUILDUP * 6
	defender.last_dodge = world.time
	TEST_ASSERT(defender.get_dodge_cooldown() > rested, "Dodging in a row should lengthen the cooldown.")
	defender.dodge_buildup = 1000
	TEST_ASSERT_EQUAL(defender.get_dodge_cooldown(), DEFENSE_CD_MAX, "The cooldown should stop growing at its ceiling.")
	defender.dodgetime = DEFENSE_CD_MAX * 2
	TEST_ASSERT_EQUAL(defender.get_dodge_cooldown(), DEFENSE_CD_MAX * 2, "A slow dodger's own baseline should stay as it is.")
	defender.dodgetime = initial(defender.dodgetime)

	defender.last_dodge = world.time - 3 SECONDS
	TEST_ASSERT(defender.get_dodge_cooldown() > rested, "Three seconds should not be enough to recover.")
	ADD_TRAIT(defender, TRAIT_DODGEEXPERT, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT_EQUAL(defender.get_dodge_cooldown(), rested, "A dodge expert should recover within three seconds.")
	REMOVE_TRAIT(defender, TRAIT_DODGEEXPERT, TRAIT_SOURCE_UNIT_TESTS)
	defender.last_dodge = world.time - 6 SECONDS
	TEST_ASSERT_EQUAL(defender.get_dodge_cooldown(), rested, "Six seconds should be enough to recover.")

/// Being held stops dodging instead of the dodge breaking the hold.
/datum/unit_test/auto_dodge/held_mob_stays

/datum/unit_test/auto_dodge/held_mob_stays/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	attacker.start_pulling(defender, suppress_message = TRUE)
	TEST_ASSERT_EQUAL(defender.pulledby, attacker, "Test setup: the grab did not start.")
	TEST_ASSERT_NULL(dodge_once(defender, attacker), "A held mob dodged.")
	TEST_ASSERT_EQUAL(defender.pulledby, attacker, "A held mob slipped the grip.")
	attacker.stop_pulling()
	TEST_ASSERT_NOTNULL(dodge_once(defender, attacker), "A mob let go should dodge again.")

/// Sidestepping NPCs use the same safe tiles.
/datum/unit_test/auto_dodge/npc_sidestep_is_safe

/datum/unit_test/auto_dodge/npc_sidestep_is_safe/Run()
	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	allocate(/obj/structure/flora/grass/bush, get_step(centre, NORTH))
	var/list/tiles = defender.get_dodge_destinations(attacker)
	TEST_ASSERT_EQUAL(length(tiles), 2, "Two of the three tiles are safe.")
	TEST_ASSERT(!(get_step(centre, NORTH) in tiles), "A bush was offered as a sidestep.")

/// Weapon balance counts only when it favours the faster side, up to a limit.
/datum/unit_test/auto_dodge/weapon_balance

/datum/unit_test/auto_dodge/weapon_balance/Run()
	var/mob/living/carbon/human/unit_test_dodge_score/defender = allocate(/mob/living/carbon/human/unit_test_dodge_score, centre)
	defender.d_intent = INTENT_DODGE
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/obj/item/weapon/knife/dagger/blade = allocate(/obj/item/weapon/knife/dagger, attacker.loc)
	set_speed(defender, 10)
	set_speed(attacker, 16)
	var/list/expected = list(
		"[DODGE_CHANCE_NORMAL]" = 0,
		"[HARD_TO_DODGE]" = -3,
		"[VERY_HARD_TO_DODGE]" = -6,
		"[GREAT_PARRY]" = -6,
		"[EASY_TO_DODGE]" = 0,
	)
	for(var/balance in expected)
		blade.wbalance = text2num(balance)
		TEST_ASSERT_EQUAL(defender.get_weapon_balance_dodge_modifier(attacker, blade), expected[balance], "Wrong shift for balance [balance] in faster hands.")
	set_speed(attacker, 5)
	expected = list(
		"[DODGE_CHANCE_NORMAL]" = 0,
		"[HARD_TO_DODGE]" = 0,
		"[EASY_TO_DODGE]" = 2,
		"[VERY_EASY_TO_DODGE]" = 5,
	)
	for(var/balance in expected)
		blade.wbalance = text2num(balance)
		TEST_ASSERT_EQUAL(defender.get_weapon_balance_dodge_modifier(attacker, blade), expected[balance], "Wrong shift for balance [balance] in slower hands.")

	TEST_ASSERT(attacker.put_in_active_hand(blade), "Test setup: the attacker could not hold the blade.")
	attacker.update_a_intents()
	attacker.used_intent = attacker.possible_a_intents[1]
	TEST_ASSERT_EQUAL(attacker.used_intent.get_master_item(), blade, "Test setup: the attack does not use the blade.")
	set_speed(attacker, 16)
	blade.wbalance = DODGE_CHANCE_NORMAL
	var/plain_score = get_score(defender, attacker)
	TEST_ASSERT_NOTNULL(plain_score, "Test setup: no dodge was rolled.")
	blade.wbalance = HARD_TO_DODGE
	TEST_ASSERT_EQUAL(get_score(defender, attacker), plain_score - 3, "The shift should reach the dodge roll.")

/// Fast Reflexes raise a player's dodge score, unless the blow is unseen or the armor too heavy.
/datum/unit_test/auto_dodge/fast_reflexes_bonus

/datum/unit_test/auto_dodge/fast_reflexes_bonus/Run()
	var/mob/living/carbon/human/unit_test_dodge_score/defender = allocate(/mob/living/carbon/human/unit_test_dodge_score, centre)
	defender.d_intent = INTENT_DODGE
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/plain_score = get_score(defender, attacker)
	var/plain_unseen_score = get_score(defender, attacker, FALSE)
	TEST_ASSERT_NOTNULL(plain_score, "Test setup: no dodge was rolled.")
	ADD_TRAIT(defender, TRAIT_DODGEEXPERT, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT_EQUAL(get_score(defender, attacker), plain_score, "A mindless mob should gain no bonus.")

	defender.mind = allocate(/datum/mind, "auto-dodge-test")
	var/sharp_score = get_score(defender, attacker)
	var/unseen_score = get_score(defender, attacker, FALSE)
	defender.worn_armor_class = AC_LIGHT
	var/light_ok = defender.has_sharp_reflexes()
	defender.worn_armor_class = AC_MEDIUM
	var/medium_ok = defender.has_sharp_reflexes()
	defender.mind = null
	TEST_ASSERT_EQUAL(sharp_score, plain_score + 2, "Fast Reflexes should raise a player's dodge score.")
	TEST_ASSERT_EQUAL(unseen_score, plain_unseen_score, "Fast Reflexes should not help against an unseen blow.")
	TEST_ASSERT(light_ok, "Light armor should not dull Fast Reflexes.")
	TEST_ASSERT(!medium_ok, "Medium armor should dull Fast Reflexes.")

/// Four dodges in a row wind a beast; it dodges again after a rest. People tire through stamina instead.
/datum/unit_test/auto_dodge/beasts_get_winded

/datum/unit_test/auto_dodge/beasts_get_winded/proc/dodges_in_a_row(mob/living/defender, mob/living/attacker)
	. = 0
	for(var/attempt in 1 to 8)
		defender.last_dodge = world.time - DEFENSE_CD_MAX - 1
		defender.stamina = 0
		if(defender.checkdefense(attack, attacker) != DEFENSE_DODGE)
			return
		.++
		QDEL_NULL(defender.throwing)
		defender.forceMove(centre)

/datum/unit_test/auto_dodge/beasts_get_winded/Run()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	var/mob/living/simple_animal/hostile/retaliate/beast = allocate(/mob/living/simple_animal/hostile/retaliate/bigrat, centre)
	ADD_TRAIT(beast, TRAIT_EVASIVE, TRAIT_SOURCE_UNIT_TESTS)
	beast.cmode = TRUE
	beast.d_intent = INTENT_DODGE
	beast.candodge = TRUE
	TEST_ASSERT_EQUAL(dodges_in_a_row(beast, attacker), 4, "A beast should be winded after four dodges in a row.")
	TEST_ASSERT_EQUAL(beast.loc, centre, "A winded beast moved.")
	beast.last_dodge = world.time - 6 SECONDS
	TEST_ASSERT_EQUAL(beast.checkdefense(attack, attacker), DEFENSE_DODGE, "A rested beast should dodge again.")
	qdel(beast)

	var/mob/living/carbon/human/person = make_defender()
	TEST_ASSERT_EQUAL(dodges_in_a_row(person, attacker), 8, "A person with stamina to spare should not be winded.")

/// A balance outside its own scale is a value meant for another field.
/datum/unit_test/auto_dodge/weapon_balance_in_range

/datum/unit_test/auto_dodge/weapon_balance_in_range/Run()
	var/list/misplaced = list()
	for(var/obj/item/item_type as anything in subtypesof(/obj/item))
		var/balance = initial(item_type.wbalance)
		if(balance < VERY_EASY_TO_DODGE || balance > VERY_HARD_TO_DODGE)
			misplaced += "[item_type] ([balance])"
	TEST_ASSERT(!length(misplaced), "Weapon balance outside its scale: [english_list(misplaced)]")

/// Mantraps and snares catch whoever comes down on them, by a dodge or a throw, and spare whoever flies over.
/datum/unit_test/auto_dodge/traps_catch_landings

/datum/unit_test/auto_dodge/traps_catch_landings/Run()
	var/turf/west = get_step(centre, WEST)
	var/turf/far_west = get_step(west, WEST)
	var/obj/item/restraints/legcuffs/beartrap/trap = allocate(/obj/item/restraints/legcuffs/beartrap, west)

	// Fast enough to finish within one call.
	var/mob/living/carbon/human/flier = allocate(/mob/living/carbon/human, centre)
	trap.armed = TRUE
	flier.throw_at(far_west, 2, 10, spin = FALSE)
	TEST_ASSERT_EQUAL(flier.loc, far_west, "Test setup: the throw should pass over the trap.")
	TEST_ASSERT(trap.armed, "A mantrap snapped on someone flying over it.")

	flier.forceMove(centre)
	flier.throw_at(far_west, 1, 10, spin = FALSE)
	TEST_ASSERT_EQUAL(flier.loc, west, "Test setup: the throw should fall short, onto the trap.")
	TEST_ASSERT(!trap.armed, "A mantrap ignored someone thrown onto it.")
	qdel(trap)
	qdel(flier)

	for(var/snare_type in list(/obj/structure/mothbug_snare, /obj/structure/succubus_infernal_snare))
		var/obj/snare = new snare_type(west)
		var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, centre)
		victim.throw_at(west, 1, 10, spin = FALSE)
		TEST_ASSERT(QDELETED(snare), "[snare_type] ignored someone thrown onto it.")
		TEST_ASSERT_NOTNULL(victim.legcuffed, "[snare_type] did not bind the legs of its victim.")
		allocated -= victim
		qdel(victim)

	var/mob/living/carbon/human/defender = make_defender()
	var/mob/living/carbon/human/attacker = make_attacker(EAST)
	allocate(/obj/effect/mine, get_step(centre, NORTH))
	allocate(/obj/effect/mine, get_step(centre, SOUTH))
	trap = allocate(/obj/item/restraints/legcuffs/beartrap, west)
	trap.armed = TRUE
	TEST_ASSERT_EQUAL(defender.checkdefense(attack, attacker), DEFENSE_DODGE, "Test setup: the defender should dodge.")
	TEST_ASSERT_EQUAL(defender.loc, west, "Test setup: the dodge should go onto the mantrap.")
	defender.throwing?.finalize()
	TEST_ASSERT(!trap.armed, "A mantrap ignored someone who dodged onto it.")
