#ifdef UNIT_TESTS

// Local asserts, as in character_creator_menus.dm.
#define PH_ASSERT(assertion, reason) if(!(assertion)) { return Fail("Assertion failed: [reason]", __FILE__, __LINE__) }
#define PH_ASSERT_EQUAL(a, b, message) if((a) != (b)) { return Fail("Expected [a] to be equal to [b]. [message]", __FILE__, __LINE__) }

/// Saved phobias are cleaned on load: unknown ids, old ids, triggers, emotes, text and cooldown.
/datum/unit_test/phobia_prefs_sanitize/Run()
	var/datum/preferences/prefs = allocate(/datum/preferences)
	prefs.phobias = list(
		"lycans" = list(
			"reactions" = list("stupor" = PHOBIA_TRIGGER_ALL, "avert_gaze" = PHOBIA_TRIGGER_SIGHT, "nonsense" = 1),
			"emotes" = list("scream", "dance", "scream", "cry", "gasp", "whimper", "shiver"),
			"custom" = "<b>clutches</b> a charm.",
			"cooldown" = 1,
			"philia" = 1,
		),
		"werewolves" = list(),
		"no_such_fear" = list(),
		"strangers" = list("reactions" = list("stupor" = PHOBIA_TRIGGER_ALL), "progression" = 1, "philia" = 1),
	)
	prefs.validate_phobias()
	PH_ASSERT_EQUAL(length(prefs.phobias), 2, "Unknown and repeated fears are dropped")
	var/list/werewolves = prefs.phobias["werewolves"]
	PH_ASSERT(islist(werewolves), "The old lycans id loads as werewolves")
	var/list/reactions = werewolves["reactions"]
	PH_ASSERT_EQUAL(reactions["stupor"], PHOBIA_TRIGGER_ALL, "Allowed triggers stay")
	PH_ASSERT(isnull(reactions["avert_gaze"]), "A reaction left with no allowed trigger is dropped")
	PH_ASSERT(isnull(reactions["nonsense"]), "Unknown reactions are dropped")
	var/list/emotes = werewolves["emotes"]
	PH_ASSERT_EQUAL(length(emotes), PHOBIA_MAX_EMOTES, "Emotes are capped")
	PH_ASSERT(!("dance" in emotes), "Emotes outside the list are dropped")
	PH_ASSERT_EQUAL(werewolves["custom"], "clutches a charm.", "Markup is stripped from the custom emote")
	PH_ASSERT_EQUAL(werewolves["cooldown"], PHOBIA_COOLDOWN_MIN, "The cooldown is clamped")
	PH_ASSERT_EQUAL(werewolves["philia"], 0, "A Philia needs progression")
	var/list/strangers = prefs.phobias["strangers"]
	var/list/stranger_reactions = strangers["reactions"]
	PH_ASSERT_EQUAL(stranger_reactions["stupor"], PHOBIA_TRIGGER_HEARING, "A fear known only by words keeps only the hearing trigger")
	PH_ASSERT_EQUAL(strangers["progression"], 1, "Progression is kept")
	PH_ASSERT_EQUAL(strangers["philia"], 0, "Only living fears can become a Philia")

	var/list/renamed = sanitize_phobia_config(list(
		"reactions" = list("stumble" = PHOBIA_TRIGGER_SIGHT, "hesitation" = PHOBIA_TRIGGER_HEARING),
		"emotes" = list("shiver", "groan"),
	), get_phobia_source("spiders"))
	var/list/renamed_reactions = renamed["reactions"]
	PH_ASSERT_EQUAL(renamed_reactions["hesitation"], PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_HEARING, "Stop running merged into hesitation, keeping both triggers")
	var/list/renamed_emotes = renamed["emotes"]
	PH_ASSERT(length(renamed_emotes) == 1 && renamed_emotes[1] == "tremble", "The shiver emote became tremble and groan was dropped")

	prefs.phobias = list()
	var/count = 0
	for(var/source_id in GLOB.phobia_sources)
		prefs.phobias[source_id] = list()
		if(++count > PHOBIA_MAX)
			break
	prefs.validate_phobias()
	PH_ASSERT_EQUAL(length(prefs.phobias), PHOBIA_MAX, "No more than the maximum number of phobias load")

/// Points follow the harshest involuntary reaction of each phobia, between the minimum and the cap;
/// the window's actions change the settings and refuse changes the quirk balance cannot pay for.
/datum/unit_test/phobia_points_and_actions/Run()
	var/datum/preferences/prefs = allocate(/datum/preferences)
	prefs.quirks = list()
	prefs.quirk_customizations = list()
	prefs.phobias = list()
	var/base_balance = prefs.calculate_quirk_balance()
	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "add", "source" = "spiders")), "A phobia should be addable")
	PH_ASSERT_EQUAL(prefs.phobia_point_value(), PHOBIA_POINTS_MIN, "A phobia with flavour reactions gives the minimum")
	prefs.character_creator_phobia_act(null, list("op" = "add", "source" = "darkness"))
	prefs.character_creator_phobia_act(null, list("op" = "add", "source" = "magic"))
	PH_ASSERT_EQUAL(length(prefs.phobias), 3, "Three phobias are stored")
	PH_ASSERT_EQUAL(prefs.phobia_point_value(), PHOBIA_POINTS_MIN, "Flavour-only phobias add nothing past the minimum")
	PH_ASSERT(!prefs.character_creator_phobia_act(null, list("op" = "add", "source" = "spiders")), "A phobia may only be taken once")

	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "reaction", "source" = "spiders", "reaction" = "panic", "triggers" = PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_HEARING)), "A reaction should be settable")
	PH_ASSERT_EQUAL(prefs.phobia_point_value(), PHOBIA_SEVERITY_STRONG, "A strong reaction scores its severity")
	prefs.character_creator_phobia_act(null, list("op" = "reaction", "source" = "darkness", "reaction" = "faint", "triggers" = PHOBIA_TRIGGER_SIGHT))
	PH_ASSERT_EQUAL(prefs.phobia_point_value(), PHOBIA_SEVERITY_STRONG + PHOBIA_SEVERITY_SEVERE, "Phobia scores add up")
	prefs.character_creator_phobia_act(null, list("op" = "reaction", "source" = "magic", "reaction" = "stupor", "triggers" = PHOBIA_TRIGGER_SIGHT))
	PH_ASSERT_EQUAL(prefs.phobia_point_value(), PHOBIA_POINTS_MAX, "The total is capped")
	PH_ASSERT_EQUAL(prefs.calculate_quirk_balance(), base_balance + PHOBIA_POINTS_MAX, "The points reach the quirk balance")
	prefs.character_creator_phobia_act(null, list("op" = "reaction", "source" = "spiders", "reaction" = "faint", "triggers" = PHOBIA_TRIGGER_EXAMINE))
	var/list/spiders = prefs.phobias["spiders"]
	PH_ASSERT_EQUAL(phobia_config_points(spiders, get_phobia_source("spiders")), PHOBIA_SEVERITY_STRONG, "An examine-only reaction scores nothing")

	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "reaction", "source" = "spiders", "reaction" = "avert_gaze", "triggers" = "[PHOBIA_TRIGGER_ALL]")), "Triggers sent as text should be accepted")
	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "emote", "source" = "spiders", "emote" = "whimper", "on" = 1)), "An emote should be addable")
	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "custom", "source" = "spiders", "text" = "backs away slowly.")), "A custom emote should be settable")
	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "cooldown", "source" = "spiders", "seconds" = 9000)), "A cooldown should be settable")
	PH_ASSERT(!prefs.character_creator_phobia_act(null, list("op" = "philia", "source" = "spiders", "on" = 1)), "A Philia needs progression first")
	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "progression", "source" = "spiders", "on" = 1)), "Progression should be settable")
	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "philia", "source" = "spiders", "on" = 1)), "A living fear can become a Philia")
	PH_ASSERT(prefs.character_creator_phobia_act(null, list("op" = "progression", "source" = "darkness", "on" = 1)), "Any fear can fade")
	PH_ASSERT(!prefs.character_creator_phobia_act(null, list("op" = "philia", "source" = "darkness", "on" = 1)), "Darkness cannot become a Philia")
	spiders = prefs.phobias["spiders"]
	var/list/reactions = spiders["reactions"]
	PH_ASSERT_EQUAL(reactions["panic"], PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_HEARING, "The reaction's triggers are stored")
	PH_ASSERT_EQUAL(reactions["avert_gaze"], PHOBIA_TRIGGER_EXAMINE, "Only allowed triggers are stored")
	PH_ASSERT("whimper" in spiders["emotes"], "The emote is stored")
	PH_ASSERT_EQUAL(spiders["custom"], "backs away slowly.", "The custom emote is stored")
	PH_ASSERT_EQUAL(spiders["cooldown"], PHOBIA_COOLDOWN_MAX, "The cooldown is clamped")
	PH_ASSERT_EQUAL(spiders["philia"], 1, "The Philia choice is stored")

	// A positive quirk paid for with phobia points keeps those points from being taken back.
	var/datum/quirk/boon
	for(var/datum/quirk/quirk_type as anything in GLOB.quirk_singletons)
		var/datum/quirk/singleton = GLOB.quirk_singletons[quirk_type]
		if(singleton.quirk_category == QUIRK_POSITIVE && singleton.point_value <= -2 && singleton.point_value >= -PHOBIA_POINTS_MAX && !length(singleton.customization_options))
			boon = singleton
			break
	if(boon)
		prefs.quirks = list(boon.type)
		PH_ASSERT(prefs.calculate_quirk_balance() >= 0, "The boon is affordable with the phobia points")
		prefs.character_creator_phobia_act(null, list("op" = "remove", "source" = "magic"))
		prefs.character_creator_phobia_act(null, list("op" = "remove", "source" = "darkness"))
		prefs.character_creator_phobia_act(null, list("op" = "remove", "source" = "spiders"))
		PH_ASSERT(prefs.calculate_quirk_balance() >= 0, "Removals the balance cannot pay for are refused")
		PH_ASSERT(length(prefs.phobias) >= 1, "The phobia paying for the boon stays")
		prefs.quirks = list()

	for(var/source_id in prefs.phobias.Copy())
		prefs.character_creator_phobia_act(null, list("op" = "remove", "source" = source_id))
	PH_ASSERT_EQUAL(length(prefs.phobias), 0, "Every phobia should be removable without boons")
	PH_ASSERT_EQUAL(prefs.calculate_quirk_balance(), base_balance, "With no phobia the points go away")

	var/savefile/save = new
	prefs.phobias = list("blood" = phobia_preset_freeze())
	WRITE_FILE(save["phobias"], prefs.phobias)
	var/list/loaded
	save["phobias"] >> loaded
	PH_ASSERT(islist(loaded) && islist(loaded["blood"]), "Phobias survive a savefile")

/// The old fear quirks become phobias, in exported files and in savefiles.
/datum/unit_test/phobia_legacy_quirks/Run()
	var/list/exported = list(
		list("type" = "/datum/quirk/negative/traumatized", "value" = list("/datum/species/goblin", "Nobles")),
		list("type" = "/datum/quirk/negative/fear_darkness"),
		list("type" = "/datum/quirk/negative/jesterphobia"),
		list("type" = "/datum/quirk/negative/bad_sight"),
	)
	var/list/found = phobias_from_legacy_quirks(exported)
	PH_ASSERT_EQUAL(length(found), 4, "Each old fear becomes one phobia")
	PH_ASSERT(found["race_goblin"] && found["nobles"] && found["darkness"] && found["jesters"], "The right phobias are made")
	var/list/expected = list(
		"/datum/species/orc" = "orcs",
		"/datum/species/halforc" = "race_halforc",
		"/datum/species/ogre" = "ogres",
		"/datum/species/halfling" = "race_halfling",
		"/datum/species/demihuman" = "race_beastkin",
		"/datum/species/dwarf" = "race_dwarf",
		"/datum/species/elf" = "race_elf",
		"/datum/species/triton" = "race_triton",
		"/datum/species/rakshari" = "race_tabaxi",
		"/datum/species/kobold" = "race_kobold",
		"/datum/species/werewolf" = "werewolves",
	)
	for(var/species_text in expected)
		PH_ASSERT_EQUAL(legacy_traumatized_source(species_text), expected[species_text], "Every old Traumatized fear maps to a phobia")
	PH_ASSERT_EQUAL(get_phobia_source("race_rakshari")?.id, "race_tabaxi", "Old race ids still load")
	PH_ASSERT_EQUAL(get_phobia_source("constructs")?.id, "race_warforged", "Constructs load as warforged")
	PH_ASSERT_EQUAL(get_phobia_source("race_orc")?.id, "orcs", "The old orc fear loads as Orcs")
	PH_ASSERT_EQUAL(get_phobia_source("race_gnoll")?.id, "gnolls", "Old race ids of monsters load")

	var/savefile/save = new
	// ImportText takes the ". = value" form ExportText writes; a removed type then reads back as null, as in old saves.
	save.ImportText("quirks", {". = list(list("type" = /datum/quirk/negative/traumatized, "value" = list(/datum/species/elf, "Nobles")), list("type" = /datum/quirk/negative/fear_darkness), list("type" = /datum/quirk/negative/bad_sight, "value" = /obj/item/clothing/face/spectacles/monocle))"})
	var/datum/preferences/prefs = allocate(/datum/preferences)
	prefs.migrate_fear_quirk_save(save)
	var/list/saved_phobias
	save["phobias"] >> saved_phobias
	PH_ASSERT(islist(saved_phobias) && saved_phobias["race_elf"] && saved_phobias["nobles"] && saved_phobias["darkness"], "The savefile gets the phobias")
	var/list/saved_quirks
	save["quirks"] >> saved_quirks
	PH_ASSERT_EQUAL(length(saved_quirks), 1, "The fear quirks leave the quirk list")
	var/list/kept = saved_quirks[1]
	PH_ASSERT_EQUAL(kept["type"], /datum/quirk/negative/bad_sight, "Other quirks stay")

/// Reactions follow their triggers, the cooldowns and the shared stun lock.
/datum/unit_test/phobia_reactions_fire/Run()
	var/datum/phobia_source/spiders = get_phobia_source("spiders")
	PH_ASSERT(spiders.mob_types[/mob/living/simple_animal/hostile/retaliate/spider], "Spiders fear spiders")
	var/datum/phobia_source/beasts = get_phobia_source("beasts")
	PH_ASSERT(beasts.mob_types[/mob/living/simple_animal/hostile/retaliate/spider], "Wild beasts covers spiders")
	var/datum/phobia_source/tabaxi = get_phobia_source("race_tabaxi")
	PH_ASSERT(tabaxi.species_types[/datum/species/tabaxi] && tabaxi.species_types[/datum/species/rakshari], "Tabaxi covers tabaxi and rakshari")
	var/datum/phobia_source/humans = get_phobia_source("race_human")
	PH_ASSERT(!humans.species_types[/datum/species/human/halfelf], "Half-elves are not humans")
	PH_ASSERT(spiders.word_regex.Find("Did you see that spider?"), "Feared words are found in speech")
	PH_ASSERT(!spiders.word_regex.Find("He spied on us."), "Other words are not")
	for(var/source_id in GLOB.phobia_sources)
		var/datum/phobia_source/source = GLOB.phobia_sources[source_id]
		PH_ASSERT(source.word_regex, "[source_id] has words in strings/phobia.json")

	var/mob/living/carbon/human/scared = allocate(/mob/living/carbon/human)
	var/datum/phobia/phobia = scared.add_phobia("spiders", list(
		"reactions" = list("stupor" = PHOBIA_TRIGGER_SIGHT, "close_eyes" = PHOBIA_TRIGGER_EXAMINE),
		"cooldown" = 30,
	), "test")
	PH_ASSERT(phobia, "The phobia is added")
	phobia.trigger(PHOBIA_TRIGGER_SIGHT, null, "test")
	PH_ASSERT(scared.IsImmobilized(), "Stupor freezes on sight")
	PH_ASSERT(scared.has_stress_type(/datum/stress_event/phobia), "Every scare adds stress")
	scared.SetImmobilized(0)
	phobia.trigger(PHOBIA_TRIGGER_SIGHT, null, "test")
	PH_ASSERT(!scared.IsImmobilized(), "The cooldown stops a second freeze")
	phobia.trigger(PHOBIA_TRIGGER_EXAMINE, null, "test")
	PH_ASSERT(scared.eyesclosed, "Examining reacts during the cooldown")
	scared.set_eyes_closed(FALSE)

	var/datum/phobia/other = scared.add_phobia("darkness", list("reactions" = list("faint" = PHOBIA_TRIGGER_SIGHT)), "test")
	other.trigger(PHOBIA_TRIGGER_SIGHT, null, "test")
	PH_ASSERT_EQUAL(scared.stat, CONSCIOUS, "The shared stun lock stops another phobia's faint")

	ADD_TRAIT(scared, TRAIT_FEARLESS, TRAIT_GENERIC)
	var/datum/component/phobia_holder/holder = scared.GetComponent(/datum/component/phobia_holder)
	PH_ASSERT(!holder.can_be_scared(scared), "The fearless are not scared")
	REMOVE_TRAIT(scared, TRAIT_FEARLESS, TRAIT_GENERIC)

	scared.remove_phobias_from("test")
	PH_ASSERT(!scared.GetComponent(/datum/component/phobia_holder), "The holder goes away with its last phobia")
	phobia = null
	other = null
	holder = null

	scared.gain_trauma(/datum/brain_trauma/mild/phobia/religion)
	holder = scared.GetComponent(/datum/component/phobia_holder)
	PH_ASSERT(holder && length(holder.phobias) == 1, "A phobia trauma adds its phobia")
	holder = null
	scared.cure_trauma_type(/datum/brain_trauma/mild/phobia/religion)
	PH_ASSERT(!scared.GetComponent(/datum/component/phobia_holder), "Curing the trauma removes its phobia")

/// Bravery rolls end a fear or turn it into a Philia; a Philia spares its object.
/datum/unit_test/phobia_progression_and_philia/Run()
	var/mob/living/carbon/human/brave = allocate(/mob/living/carbon/human)
	var/datum/phobia/fading = brave.add_phobia("darkness", list(
		"reactions" = list("stupor" = PHOBIA_TRIGGER_SIGHT),
		"progression" = 1,
	), "test")
	for(var/attempt in 1 to 500)
		if(fading.overcome)
			break
		fading.roll_progress(brave)
	PH_ASSERT(fading.overcome, "Enough bravery rolls end the fear")
	PH_ASSERT_EQUAL(fading.progress, PHOBIA_PROGRESS_STEPS, "The fear ends after the set number of successes")
	fading.trigger(PHOBIA_TRIGGER_SIGHT, null, "test")
	PH_ASSERT(!brave.IsImmobilized(), "A faded fear no longer reacts")

	var/datum/phobia/longing = brave.add_phobia("race_elf", list(
		"reactions" = list("stupor" = PHOBIA_TRIGGER_SIGHT),
		"progression" = 1,
		"philia" = 1,
	), "test")
	var/mob/living/carbon/human/elf = allocate(/mob/living/carbon/human)
	elf.set_species(/datum/species/elf/wood)
	PH_ASSERT(!phobia_has_philia_for(brave, elf), "A fear is not yet a Philia")
	for(var/attempt in 1 to 500)
		if(longing.philia)
			break
		longing.roll_progress(brave)
	PH_ASSERT(longing.philia && !longing.overcome, "Enough bravery rolls turn the fear into a Philia")
	PH_ASSERT(phobia_has_philia_for(brave, elf), "The Philia is for elves")
	PH_ASSERT(brave.spares_ally(elf), "A Philia keeps its owner from harming its object")
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human)
	stranger.set_species(/datum/species/dwarf/mountain)
	PH_ASSERT(!brave.spares_ally(stranger), "Others can still be harmed")
	longing.trigger(PHOBIA_TRIGGER_SIGHT, elf, "test")
	PH_ASSERT(!brave.IsImmobilized(), "A Philia does not run fear reactions")
	brave.remove_phobias_from("test")
	fading = null
	longing = null

/// Drink keeps scares away, and leaning on it can grow into a vice.
/datum/unit_test/phobia_coping_and_addiction/Run()
	var/mob/living/carbon/human/drinker = allocate(/mob/living/carbon/human)
	var/datum/phobia/phobia = drinker.add_phobia("darkness", list("reactions" = list("stupor" = PHOBIA_TRIGGER_SIGHT)), "test")
	var/datum/component/phobia_holder/holder = drinker.GetComponent(/datum/component/phobia_holder)
	drinker.drunkenness = 50
	var/list/coping = phobia_active_coping(drinker)
	PH_ASSERT(coping && coping[2] == 100, "Heavy drinking keeps every scare away")
	phobia.trigger(PHOBIA_TRIGGER_SIGHT, null, "test")
	PH_ASSERT(!drinker.IsImmobilized(), "A drunk character does not freeze")
	PH_ASSERT_EQUAL(LAZYACCESS(holder.coping_uses, "alcohol"), 1, "The kept-away scare is counted")
	var/datum/phobia_coping/alcohol = GLOB.phobia_coping_methods["alcohol"]
	for(var/attempt in 1 to 100)
		if(drinker.has_quirk(/datum/quirk/negative/addiction/alcoholic))
			break
		holder.note_coping(alcohol)
	PH_ASSERT(drinker.has_quirk(/datum/quirk/negative/addiction/alcoholic), "Leaning on drink grows into alcoholism")
	drinker.drunkenness = 0
	PH_ASSERT(!phobia_active_coping(drinker), "Sober, nothing keeps the fear away")
	drinker.remove_phobias_from("test")
	phobia = null
	holder = null

/// The Weak Knees alert draws bare, clothed or armoured legs.
/datum/unit_test/phobia_weak_knees_icon/Run()
	var/mob/living/carbon/human/shaky = allocate(/mob/living/carbon/human)
	PH_ASSERT_EQUAL(phobia_legs_icon_state(shaky), "legs", "Bare legs")
	PH_ASSERT(shaky.equip_to_slot_or_del(new /obj/item/clothing/legwears(shaky), ITEM_SLOT_SOCKS), "Stockings go on")
	PH_ASSERT_EQUAL(phobia_legs_icon_state(shaky), "legs_stockings", "Stockings count as clothed legs")
	PH_ASSERT(shaky.equip_to_slot_or_del(new /obj/item/clothing/pants/chainlegs(shaky), ITEM_SLOT_PANTS), "Chausses go on")
	PH_ASSERT_EQUAL(phobia_legs_icon_state(shaky), "legs_armor", "Leg armour wins over clothes")
	shaky.apply_status_effect(/datum/status_effect/phobia_weak_knees)
	var/atom/movable/screen/alert/alert = shaky.alerts["phobia_weak_knees"]
	PH_ASSERT(alert, "The alert shows")
	PH_ASSERT_EQUAL(alert.icon_state, "legs_armor", "The alert draws the armoured legs")
	qdel(shaky.wear_pants)
	shaky.apply_status_effect(/datum/status_effect/phobia_weak_knees)
	PH_ASSERT_EQUAL(alert.icon_state, "legs_stockings", "A repeat redraws the legs")

/// Fears sit in the right categories and cover the right creatures and gear.
/datum/unit_test/phobia_catalog_layout/Run()
	var/list/expected_categories = list(
		"wolves" = "animals",
		"snakes" = "animals",
		"beasts" = "animals",
		"werewolves" = "monsters",
		"dragons" = "monsters",
		"ogres" = "monsters",
		"gnolls" = "monsters",
		"orcs" = "monsters",
		"lamias" = "races",
		"race_halforc" = "races",
		"humanoids" = "peoples",
		"clergy" = "peoples",
		"fog" = "environment",
		"thunderstorm" = "environment",
		"magic" = "other",
		"weapons" = "other",
	)
	for(var/source_id in expected_categories)
		var/datum/phobia_source/source = get_phobia_source(source_id)
		PH_ASSERT(source, "[source_id] exists")
		PH_ASSERT_EQUAL(source.category, expected_categories[source_id], "[source_id] is in its category")
	for(var/source_id in GLOB.phobia_sources)
		var/datum/phobia_source/source = GLOB.phobia_sources[source_id]
		PH_ASSERT(GLOB.phobia_categories[source.category], "[source_id] has a shown category")

	var/datum/phobia_source/trolls = get_phobia_source("trolls")
	var/datum/phobia_source/werewolves = get_phobia_source("werewolves")
	PH_ASSERT(werewolves.mob_types[/mob/living/simple_animal/hostile/werewolf], "The werewolf beast scares those afraid of werewolves")
	PH_ASSERT(!trolls.mob_types[/mob/living/simple_animal/hostile/werewolf], "The werewolf beast is not a troll")
	var/datum/ai_controller/werewolf_controller = /datum/ai_controller/troll/werewolf
	PH_ASSERT_EQUAL(initial(werewolf_controller.horny_pref_family_flag), HORNY_MOB_TYPE_LYCANS, "The werewolf beast is a lycan among the ERP mob families")
	var/datum/phobia_source/spiders = get_phobia_source("spiders")
	PH_ASSERT(spiders.mob_types[/mob/living/simple_animal/hostile/mirespider_lurker], "Mire spiders are spiders")
	var/datum/phobia_source/beasts = get_phobia_source("beasts")
	PH_ASSERT(beasts.mob_types[/mob/living/simple_animal/hostile/retaliate/wolf] && beasts.mob_types[/mob/living/simple_animal/hostile/retaliate/bobcat], "Wild beasts take the animal fears and their own")
	PH_ASSERT(!beasts.mob_types[/mob/living/simple_animal/hostile/dragon_clone], "Dragon spawn are not wild beasts")
	var/datum/phobia_source/all_monsters = get_phobia_source("all_monsters")
	PH_ASSERT(all_monsters.mob_types[/mob/living/simple_animal/hostile/retaliate/voiddragon] && all_monsters.mob_types[/mob/living/simple_animal/hostile/retaliate/mimic], "All monsters takes the monster fears and its own")
	PH_ASSERT(all_monsters.species_types[/datum/species/ogre], "All monsters takes monster races too")
	PH_ASSERT(!all_monsters.mob_types[/mob/living/simple_animal/hostile/retaliate/wolf], "Animals are not monsters")
	var/datum/phobia_source/creature/lamias = get_phobia_source("lamias")
	PH_ASSERT(lamias.bodypart_types[/obj/item/bodypart/taur/fatlamia], "A lamia tail makes a lamia")

	var/mob/living/carbon/human/fearful = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/priest = allocate(/mob/living/carbon/human)
	PH_ASSERT(priest.equip_to_slot_or_del(new /obj/item/clothing/neck/psycross/silver(priest), ITEM_SLOT_NECK), "The holy symbol goes on")
	var/datum/phobia_source/clergy = get_phobia_source("clergy")
	PH_ASSERT(clergy.gear_scares(priest, fearful), "A holy symbol marks the clergy")
	qdel(priest.wear_neck)
	PH_ASSERT(priest.equip_to_slot_or_del(new /obj/item/clothing/neck/psycross/zizo(priest), ITEM_SLOT_NECK), "The profane amulet goes on")
	PH_ASSERT(!clergy.gear_scares(priest, fearful), "A profane amulet is not a holy symbol")
	PH_ASSERT(!get_phobia_source("cultists"), "Cultists are not a fear until cultist mobs exist")

/// Weak knees trips a runner once per scare and shares the stun lock; hesitation stops a run.
/datum/unit_test/phobia_weak_knees_and_hesitation/Run()
	var/mob/living/carbon/human/runner = allocate(/mob/living/carbon/human)
	runner.add_phobia("darkness", list("reactions" = list("legs_buckle" = PHOBIA_TRIGGER_SIGHT)), "test")
	var/datum/component/phobia_holder/holder = runner.GetComponent(/datum/component/phobia_holder)
	runner.apply_status_effect(/datum/status_effect/phobia_weak_knees)
	var/datum/status_effect/phobia_weak_knees/knees = runner.has_status_effect(/datum/status_effect/phobia_weak_knees)
	PH_ASSERT(knees.try_trip(), "Weak knees can trip")
	PH_ASSERT(runner.IsKnockdown(), "A trip knocks down")
	PH_ASSERT(holder.next_hard_cc_at > world.time, "A trip starts the stun lock")
	runner.SetKnockdown(0)
	knees.tripped = FALSE
	PH_ASSERT(!knees.try_trip(), "The stun lock stops a second fall")
	runner.remove_status_effect(/datum/status_effect/phobia_weak_knees)
	knees = null

	var/datum/phobia_reaction/hesitation = GLOB.phobia_reactions["hesitation"]
	runner.m_intent = MOVE_INTENT_RUN
	hesitation.react(runner, null, holder)
	PH_ASSERT_EQUAL(runner.m_intent, MOVE_INTENT_WALK, "Hesitation stops a run")
	PH_ASSERT(isnull(GLOB.phobia_reactions["stumble"]), "Stop running is gone")
	phobia_play_emote(runner, "clutch_chest")
	runner.remove_phobias_from("test")
	holder = null

/// Someone sneaking in the shadows, faded out or magically invisible scares no one: not by kind,
/// gear or drawn weapon.
/datum/unit_test/phobia_unseen_sources/Run()
	var/mob/living/carbon/human/fearful = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human)
	var/obj/item/weapon/knife/dagger/blade = allocate(/obj/item/weapon/knife/dagger)
	PH_ASSERT(stranger.put_in_hands(blade), "The stranger draws a dagger")
	PH_ASSERT(stranger.equip_to_slot_or_del(new /obj/item/clothing/neck/psycross/silver(stranger), ITEM_SLOT_NECK), "The holy symbol goes on")
	var/datum/phobia_source/kin
	for(var/source_id in GLOB.phobia_sources)
		var/datum/phobia_source/source = GLOB.phobia_sources[source_id]
		if(istype(source, /datum/phobia_source/race) && source.mob_scares(stranger, fearful))
			kin = source
			break
	PH_ASSERT(kin, "Some race fear covers the stranger")
	var/datum/phobia_source/weapons = get_phobia_source("weapons")
	var/datum/phobia_source/clergy = get_phobia_source("clergy")
	var/list/seen = list(stranger)

	PH_ASSERT_EQUAL(kin.find_in_view(seen, fearful), stranger, "A stranger in plain sight scares")
	PH_ASSERT_EQUAL(weapons.find_in_view(seen, fearful), blade, "A dagger in plain sight scares")
	PH_ASSERT(clergy.find_in_view(seen, fearful), "A holy symbol in plain sight scares")

	stranger.rogue_sneaking = TRUE
	PH_ASSERT(!kin.find_in_view(seen, fearful) && !weapons.find_in_view(seen, fearful) && !clergy.find_in_view(seen, fearful), "Someone hidden in the shadows is not seen")
	stranger.rogue_sneaking = FALSE
	stranger.alpha = 0
	PH_ASSERT(!kin.find_in_view(seen, fearful) && !weapons.find_in_view(seen, fearful) && !clergy.find_in_view(seen, fearful), "Someone faded out is not seen")
	stranger.alpha = 255
	ADD_TRAIT(stranger, TRAIT_IMPERCEPTIBLE, TRAIT_GENERIC)
	PH_ASSERT(!kin.find_in_view(seen, fearful) && !weapons.find_in_view(seen, fearful) && !clergy.find_in_view(seen, fearful), "The magically invisible are not seen")
	REMOVE_TRAIT(stranger, TRAIT_IMPERCEPTIBLE, TRAIT_GENERIC)
	stranger.invisibility = INVISIBILITY_ABSTRACT
	PH_ASSERT(!kin.find_in_view(seen, fearful), "Something beyond the eye's reach is not seen")
	stranger.invisibility = initial(stranger.invisibility)
	PH_ASSERT_EQUAL(kin.find_in_view(seen, fearful), stranger, "Back in sight, the stranger scares again")

	fearful.add_phobia(kin.id, list("reactions" = list("close_eyes" = PHOBIA_TRIGGER_EXAMINE)), "test")
	var/datum/component/phobia_holder/holder = fearful.GetComponent(/datum/component/phobia_holder)
	PH_ASSERT(holder, "The phobia is added")
	stranger.rogue_sneaking = TRUE
	holder.on_examinate(fearful, stranger)
	sleep(1)
	PH_ASSERT(!fearful.eyesclosed, "Examining someone hidden does not scare")
	stranger.rogue_sneaking = FALSE
	holder.on_examinate(fearful, stranger)
	sleep(1)
	PH_ASSERT(fearful.eyesclosed, "Examining someone in sight scares")
	holder = null

/// A dead body of a feared kind weighs on the mood instead of setting off the reactions.
/datum/unit_test/phobia_corpse_unease/Run()
	var/mob/living/carbon/human/fearful = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	var/datum/phobia_source/kin
	for(var/source_id in GLOB.phobia_sources)
		var/datum/phobia_source/source = GLOB.phobia_sources[source_id]
		if(istype(source, /datum/phobia_source/race) && source.mob_scares(body, fearful))
			kin = source
			break
	PH_ASSERT(kin, "Some race fear covers the body")
	var/datum/phobia/phobia = fearful.add_phobia(kin.id, list(
		"reactions" = list("stupor" = PHOBIA_TRIGGER_SIGHT, "close_eyes" = PHOBIA_TRIGGER_EXAMINE),
		"progression" = TRUE,
	), "test")
	var/datum/component/phobia_holder/holder = fearful.GetComponent(/datum/component/phobia_holder)
	PH_ASSERT(phobia && holder, "The phobia is added")
	var/obj/item/weapon/knife/dagger/blade = allocate(/obj/item/weapon/knife/dagger)
	PH_ASSERT(body.put_in_hands(blade), "The body-to-be draws a dagger")
	body.death()
	PH_ASSERT_EQUAL(body.stat, DEAD, "The body is dead")

	PH_ASSERT_EQUAL(kin.find_in_view(list(body), fearful), body, "A corpse of the feared kind is still noticed")
	var/datum/phobia_source/weapons = get_phobia_source("weapons")
	PH_ASSERT(!weapons.find_in_view(list(body), fearful) && !weapons.mob_scares(body, fearful), "The dead wield nothing")

	PH_ASSERT(body in view(PHOBIA_SIGHT_RANGE, fearful), "The body is in sight of the fearful")
	holder.scan()
	PH_ASSERT(!fearful.IsImmobilized(), "A corpse in sight sets off no reaction")
	PH_ASSERT(fearful.has_stress_type(/datum/stress_event/phobia_corpse), "A corpse in sight weighs on the mood")
	PH_ASSERT(!fearful.has_stress_type(/datum/stress_event/phobia), "A corpse is not a full scare")
	PH_ASSERT_EQUAL(phobia.next_trigger_at, 0, "A corpse does not use up the cooldown")
	PH_ASSERT_EQUAL(phobia.next_progress_roll_at, 0, "A corpse gives no bravery roll")

	fearful.remove_stress(/datum/stress_event/phobia_corpse)
	holder.on_examinate(fearful, body)
	sleep(1)
	PH_ASSERT(!fearful.eyesclosed, "Examining a corpse sets off no reaction")
	PH_ASSERT(fearful.has_stress_type(/datum/stress_event/phobia_corpse), "Examining a corpse weighs on the mood")

	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human)
	PH_ASSERT_EQUAL(kin.find_in_view(list(body, stranger), fearful), stranger, "The living come before the dead")
	phobia = null
	holder = null

#undef PH_ASSERT
#undef PH_ASSERT_EQUAL

#endif
