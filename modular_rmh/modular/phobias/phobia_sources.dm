// Phobia sources: what a character can fear and how the fear is noticed.

#define PHOBIA_WORDS_FILE "phobia.json"

#define PHOBIA_CATEGORY_ANIMALS "animals"
#define PHOBIA_CATEGORY_MONSTERS "monsters"
#define PHOBIA_CATEGORY_RACES "races"
#define PHOBIA_CATEGORY_PEOPLES "peoples"
#define PHOBIA_CATEGORY_ENVIRONMENT "environment"
#define PHOBIA_CATEGORY_OTHER "other"

/// Category id = display name, in display order.
GLOBAL_LIST_INIT(phobia_categories, list(
	PHOBIA_CATEGORY_ANIMALS = "Animals",
	PHOBIA_CATEGORY_MONSTERS = "Monsters",
	PHOBIA_CATEGORY_RACES = "Races",
	PHOBIA_CATEGORY_PEOPLES = "Peoples",
	PHOBIA_CATEGORY_ENVIRONMENT = "Environment",
	PHOBIA_CATEGORY_OTHER = "Other",
))

// Globals initialize in declaration order, so the lists init_phobia_sources() reads come first.
/// Old id = current id, for brain traumas and old saves.
GLOBAL_LIST_EMPTY(phobia_source_aliases)

/// Race fears, one per playable race as players know it: id suffix = list(name, species with
/// subtypes, subtypes to leave out, old ids). Related species share one fear.
GLOBAL_LIST_INIT(phobia_race_species, list(
	"human" = list("Humans", list(/datum/species/human), list(/datum/species/human/halfelf, /datum/species/human/halfdrow)),
	"elf" = list("Elves", list(/datum/species/elf), list(/datum/species/elf/dark)),
	"drow" = list("Drow", list(/datum/species/elf/dark)),
	"halfelf" = list("Half-elves", list(/datum/species/human/halfelf, /datum/species/human/halfdrow)),
	"dwarf" = list("Dwarves", list(/datum/species/dwarf)),
	"gnome" = list("Gnomes", list(/datum/species/gnome)),
	"halfling" = list("Halflings", list(/datum/species/halfling)),
	"goblin" = list("Goblins", list(/datum/species/goblin)),
	"halforc" = list("Half-orcs", list(/datum/species/halforc)),
	"kobold" = list("Kobolds", list(/datum/species/kobold)),
	"lizardfolk" = list("Lizardfolk", list(/datum/species/lizardfolk, /datum/species/yuanti)),
	"tabaxi" = list("Tabaxi", list(/datum/species/tabaxi, /datum/species/rakshari), null, list("race_rakshari")),
	"beastkin" = list("Beast-kin", list(
		/datum/species/anthromorph,
		/datum/species/anthromorphsmall,
		/datum/species/half_anthromorphsmall,
		/datum/species/demihuman,
		/datum/species/taur_kin,
	), null, list("race_demihuman")),
	"harpy" = list("Harpies", list(/datum/species/harpy)),
	"kenku" = list("Kenku", list(/datum/species/medicator)),
	"triton" = list("Tritons", list(/datum/species/triton)),
	"tiefling" = list("Tieflings", list(/datum/species/tieberian)),
	"aasimar" = list("Aasimar", list(/datum/species/aasimar)),
	"dragonborn" = list("Dragonborn", list(/datum/species/dragonborn)),
	"warforged" = list("Warforged", list(/datum/species/automaton), null, list("constructs", "robots")),
	"fluvian" = list("Fluvians", list(/datum/species/fluvian)),
	"seelie" = list("Pixies", list(/datum/species/seelie)),
	"dullahan" = list("Dullahans", list(/datum/species/dullahan)),
	"ooze" = list("Oozes", list(/datum/species/ooze)),
))

/// Source id = source, in display order.
GLOBAL_LIST_INIT(phobia_sources, init_phobia_sources())

/// Phobias a random brain trauma can give.
GLOBAL_LIST_INIT(phobia_types, list(
	"birds",
	"doctors",
	"heights",
	"jesters",
	"lizards",
	"race_warforged",
	"religion",
	"snakes",
	"spiders",
	"strangers",
	"undead",
	"wolves",
))

/proc/init_phobia_sources()
	var/list/sources = list()
	for(var/datum/phobia_source/source_type as anything in subtypesof(/datum/phobia_source))
		if(IS_ABSTRACT(source_type) || source_type == /datum/phobia_source/race)
			continue
		var/datum/phobia_source/source = new source_type()
		sources[source.id] = source
	for(var/suffix in GLOB.phobia_race_species)
		var/list/race_data = GLOB.phobia_race_species[suffix]
		var/datum/phobia_source/race/race = new(suffix, race_data)
		sources[race.id] = race
	for(var/source_id in sources)
		var/datum/phobia_source/source = sources[source_id]
		source.post_build(sources)
		for(var/alias in source.aliases)
			GLOB.phobia_source_aliases[alias] = source.id
	return sortTim(sources, GLOBAL_PROC_REF(cmp_phobia_sources), associative = TRUE)

/proc/cmp_phobia_sources(datum/phobia_source/a, datum/phobia_source/b)
	var/list/order = GLOB.phobia_categories
	var/category_diff = order.Find(a.category) - order.Find(b.category)
	if(category_diff)
		return category_diff
	return a.sort_order - b.sort_order || sorttext(b.name, a.name)

/// The source for [id], following old ids. Null when unknown.
/proc/get_phobia_source(id)
	if(!istext(id))
		return null
	var/datum/phobia_source/source = GLOB.phobia_sources[id]
	if(source)
		return source
	var/new_id = GLOB.phobia_source_aliases[id]
	return new_id ? GLOB.phobia_sources[new_id] : null

/// Matches the words listed for [id] in strings/phobia.json. Group 2 is the word, group 3 a suffix.
/proc/build_phobia_word_regex(id)
	load_strings_file(PHOBIA_WORDS_FILE)
	var/list/words = LAZYACCESS(GLOB.string_cache[PHOBIA_WORDS_FILE], id)
	if(!length(words))
		return null
	var/list/quoted = list()
	for(var/word in words)
		quoted += REGEX_QUOTE(word)
	return regex("(\\b|\\A)([jointext(quoted, "|")])('?s*)(\\b|\\|)", "i")

/// Mob types whose AI belongs to any of the ERP mob families in [flags].
/proc/phobia_family_mob_types(flags)
	var/static/list/types_by_family
	if(!types_by_family)
		types_by_family = list()
		for(var/mob/living/mob_type as anything in subtypesof(/mob/living))
			var/datum/ai_controller/controller = initial(mob_type.ai_controller)
			if(!ispath(controller, /datum/ai_controller))
				continue
			var/family = initial(controller.horny_pref_family_flag)
			if(!family)
				continue
			if(!types_by_family["[family]"])
				types_by_family["[family]"] = list()
			types_by_family["[family]"] += mob_type
	var/list/found = list()
	for(var/family in types_by_family)
		if(text2num(family) & flags)
			found += types_by_family[family]
	return found

/// Adds the keys of typecache [extra] to [cache] and returns it. Either may be null.
/proc/merge_phobia_typecache(list/cache, list/extra)
	if(!length(extra))
		return cache
	if(!cache)
		cache = list()
	for(var/path in extra)
		cache[path] = TRUE
	return cache

/datum/phobia_source
	abstract_type = /datum/phobia_source
	/// Saved id; also the key of the words in strings/phobia.json.
	var/id
	var/name
	var/desc = ""
	var/category = PHOBIA_CATEGORY_OTHER
	/// Order inside the category; ties sort by name.
	var/sort_order = 0
	/// Typecaches of what scares on sight or examine. Null when unused.
	var/list/mob_types
	var/list/obj_types
	var/list/turf_types
	var/list/species_types
	/// Also look at what people in view wear and hold.
	var/check_gear = FALSE
	/// Look at every living mob in view through mob_scares(), even without typecaches.
	var/scans_mobs = FALSE
	/// PHOBIA_EVENT_* ids that scare.
	var/list/events
	/// Matches the feared words in speech.
	var/regex/word_regex
	/// Old ids that load as this source.
	var/list/aliases
	/// surroundings_scare() can fire, so sight reactions work without anything to look at.
	var/uses_surroundings = FALSE
	/// A living being: the fear may turn into a Philia.
	var/philia_capable = FALSE

/datum/phobia_source/New()
	. = ..()
	build_types()
	word_regex = build_phobia_word_regex(id)

/// Fills the typecaches.
/datum/phobia_source/proc/build_types()
	return

/// Runs once every source exists.
/datum/phobia_source/proc/post_build(list/sources)
	return

/// TRUE when anything in view can scare, so the sight scan needs view().
/datum/phobia_source/proc/watches_view()
	return scans_mobs || mob_types || species_types || obj_types || turf_types

/// PHOBIA_TRIGGER_* flags that can ever fire for this fear.
/datum/phobia_source/proc/usable_triggers()
	. = NONE
	if(watches_view())
		. |= PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_EXAMINE
	if(uses_surroundings || length(events))
		. |= PHOBIA_TRIGGER_SIGHT
	if(word_regex)
		. |= PHOBIA_TRIGGER_HEARING

/// TRUE when [target] scares [owner]. [examining] is TRUE for a close look, FALSE for a glance.
/datum/phobia_source/proc/atom_scares(atom/target, mob/living/carbon/human/owner, examining)
	if(isliving(target))
		return mob_scares(target, owner)
	if(isobj(target))
		return obj_scares(target, owner, examining)
	if(isturf(target))
		return turf_types && is_type_in_typecache(target, turf_types)
	return FALSE

/datum/phobia_source/proc/mob_scares(mob/living/target, mob/living/carbon/human/owner)
	if(target == owner)
		return FALSE
	if(mob_types && is_type_in_typecache(target, mob_types))
		return TRUE
	if(species_types && ishuman(target))
		var/mob/living/carbon/human/human = target
		return human.dna?.species && is_type_in_typecache(human.dna.species, species_types)
	return FALSE

/datum/phobia_source/proc/obj_scares(obj/target, mob/living/carbon/human/owner, examining)
	return obj_types && is_type_in_typecache(target, obj_types)

/// The worn or held item of [wearer] that scares, or null.
/datum/phobia_source/proc/gear_scares(mob/living/carbon/human/wearer, mob/living/carbon/human/owner)
	if(!obj_types)
		return null
	for(var/obj/item/item as anything in wearer.get_all_gear())
		if(is_type_in_typecache(item, obj_types))
			return item
	return null

/// First scary thing in [seen], or null. A corpse comes back only when nothing else scares.
/datum/phobia_source/proc/find_in_view(list/seen, mob/living/carbon/human/owner)
	var/mob/living/corpse
	if(scans_mobs || mob_types || species_types)
		for(var/mob/living/target in seen)
			if(!phobia_can_see_mob(owner, target) || !mob_scares(target, owner))
				continue
			if(target.stat != DEAD)
				return target
			corpse ||= target
	if(obj_types)
		for(var/obj/thing in seen)
			if(obj_scares(thing, owner, FALSE))
				return thing
		if(check_gear)
			for(var/mob/living/carbon/human/wearer in seen)
				if(wearer == owner || !phobia_can_see_mob(owner, wearer))
					continue
				var/obj/item/scary_item = gear_scares(wearer, owner)
				if(!scary_item)
					continue
				if(wearer.stat != DEAD)
					return scary_item
				corpse ||= wearer
	if(turf_types)
		for(var/turf/seen_turf in seen)
			if(is_type_in_typecache(seen_turf, turf_types))
				return seen_turf
	return corpse

/// What [owner] feels from their surroundings rather than one thing in view: the private
/// line to show, or null when nothing scares. [moved] is TRUE when they reached a new turf.
/datum/phobia_source/proc/surroundings_scare(mob/living/carbon/human/owner, moved)
	return null

/// Private line for a scare from [event].
/datum/phobia_source/proc/event_notice(event)
	return "My heart lurches."

// ---- Creatures ----

/// A kind of living creature. Its mobs come from ERP mob families and from its own lists.
/datum/phobia_source/creature
	abstract_type = /datum/phobia_source/creature
	category = PHOBIA_CATEGORY_MONSTERS
	philia_capable = TRUE
	/// HORNY_MOB_TYPE_* flags of the ERP mob families that count. Only for families of one kind.
	var/family_flag = NONE
	var/list/extra_mobs
	var/list/extra_objs
	var/list/extra_species
	/// Bodyparts that make anyone wearing them count, such as a lamia's tail.
	var/list/bodypart_types

/datum/phobia_source/creature/build_types()
	if(family_flag)
		mob_types = merge_phobia_typecache(mob_types, typecacheof(phobia_family_mob_types(family_flag), only_root_path = TRUE))
	if(length(extra_mobs))
		mob_types = merge_phobia_typecache(mob_types, typecacheof(extra_mobs))
	if(length(extra_objs))
		obj_types = typecacheof(extra_objs)
	if(length(extra_species))
		species_types = typecacheof(extra_species)
	if(length(bodypart_types))
		bodypart_types = typecacheof(bodypart_types)

/datum/phobia_source/creature/mob_scares(mob/living/target, mob/living/carbon/human/owner)
	if(..())
		return TRUE
	if(!bodypart_types || target == owner || !iscarbon(target))
		return FALSE
	var/mob/living/carbon/carbon = target
	for(var/obj/item/bodypart/part as anything in carbon.bodyparts)
		if(bodypart_types[part.type])
			return TRUE
	return FALSE

/// A broad fear made of other creature fears plus its own lists.
/datum/phobia_source/creature/group
	abstract_type = /datum/phobia_source/creature/group
	sort_order = 20
	/// Ids of the fears it takes mobs from. Null takes every other fear of its category.
	var/list/members
	/// Also takes their objects, species and bodyparts, not only their mobs.
	var/takes_everything = FALSE

/datum/phobia_source/creature/group/post_build(list/sources)
	for(var/source_id in sources)
		var/datum/phobia_source/creature/member = sources[source_id]
		if(member == src || !istype(member))
			continue
		if(members ? !(source_id in members) : member.category != category)
			continue
		mob_types = merge_phobia_typecache(mob_types, member.mob_types)
		if(!takes_everything)
			continue
		obj_types = merge_phobia_typecache(obj_types, member.obj_types)
		species_types = merge_phobia_typecache(species_types, member.species_types)
		bodypart_types = merge_phobia_typecache(bodypart_types, member.bodypart_types)

/// Taur lower bodies of lamias.
#define PHOBIA_LAMIA_TAILS list(/obj/item/bodypart/taur/lamia, /obj/item/bodypart/taur/lamiastriped, /obj/item/bodypart/taur/fatlamia)

// Animals

/datum/phobia_source/creature/spiders
	id = "spiders"
	name = "Spiders"
	desc = "Spiders, mire spiders and cobwebs."
	category = PHOBIA_CATEGORY_ANIMALS
	family_flag = HORNY_MOB_TYPE_SPIDERS
	extra_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/spider,
		/mob/living/simple_animal/hostile/retaliate/mirespider,
		/mob/living/simple_animal/hostile/mirespider_lurker,
		/mob/living/simple_animal/hostile/mirespider_paralytic,
	)
	extra_objs = list(/obj/structure/spider)

/datum/phobia_source/creature/bog_bugs
	id = "bog_bugs"
	name = "Bog bugs"
	desc = "The giant insects of the bogs."
	category = PHOBIA_CATEGORY_ANIMALS
	family_flag = HORNY_MOB_TYPE_BOG_BUGS

/datum/phobia_source/creature/wolves
	id = "wolves"
	name = "Wolves"
	desc = "Wolves, living or risen."
	category = PHOBIA_CATEGORY_ANIMALS
	extra_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/wolf,
		/mob/living/simple_animal/hostile/retaliate/wolf_undead,
	)

/datum/phobia_source/creature/bears
	id = "bears"
	name = "Bears"
	desc = "Dire bears."
	category = PHOBIA_CATEGORY_ANIMALS
	extra_mobs = list(/mob/living/simple_animal/hostile/retaliate/direbear)

/datum/phobia_source/creature/rats
	id = "rats"
	name = "Rats"
	desc = "Rats, from the small to the giant."
	category = PHOBIA_CATEGORY_ANIMALS
	extra_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/bigrat,
		/mob/living/simple_animal/hostile/retaliate/smallrat,
	)

/datum/phobia_source/creature/snakes
	id = "snakes"
	name = "Snakes"
	desc = "Yuan-ti, lamia tails and the lamia, and talk of snakes."
	category = PHOBIA_CATEGORY_ANIMALS
	extra_mobs = list(/mob/living/simple_animal/hostile/retaliate/lamia)
	extra_species = list(/datum/species/yuanti)
	bodypart_types = PHOBIA_LAMIA_TAILS

/datum/phobia_source/creature/lizards
	id = "lizards"
	name = "Lizards"
	desc = "Gators and other great lizards."
	category = PHOBIA_CATEGORY_ANIMALS
	extra_mobs = list(/mob/living/simple_animal/hostile/retaliate/gator)

/datum/phobia_source/creature/birds
	id = "birds"
	name = "Birds"
	desc = "Chickens, harpies and kenku, wings and beaks."
	category = PHOBIA_CATEGORY_ANIMALS
	extra_mobs = list(/mob/living/simple_animal/hostile/retaliate/chicken)
	extra_objs = list(
		/obj/item/reagent_containers/food/snacks/crow,
		/obj/item/organ/wings,
		/obj/item/organ/snout/beak,
	)
	extra_species = list(/datum/species/harpy, /datum/species/medicator)

/datum/phobia_source/creature/group/beasts
	id = "beasts"
	name = "Wild beasts"
	desc = "Every animal above except birds and snakes, and other wild hunters: lynxes, boars, moles, sharks and snappers."
	category = PHOBIA_CATEGORY_ANIMALS
	members = list("spiders", "bog_bugs", "wolves", "bears", "rats", "lizards")
	extra_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/bobcat,
		/mob/living/simple_animal/hostile/retaliate/boar,
		/mob/living/simple_animal/hostile/retaliate/mole,
		/mob/living/simple_animal/hostile/retaliate/shark,
		/mob/living/simple_animal/hostile/retaliate/snapper,
	)

// Monsters

/datum/phobia_source/creature/trolls
	id = "trolls"
	name = "Trolls"
	family_flag = HORNY_MOB_TYPE_TROLLS

/datum/phobia_source/creature/minotaurs
	id = "minotaurs"
	name = "Minotaurs"
	family_flag = HORNY_MOB_TYPE_MINOTAURS
	extra_species = list(/datum/species/minotaur)

/datum/phobia_source/creature/werewolves
	id = "werewolves"
	name = "Werewolves"
	desc = "Werewolves in beast form."
	extra_mobs = list(/mob/living/simple_animal/hostile/werewolf)
	extra_species = list(/datum/species/werewolf)
	aliases = list("lycans", "race_werewolf")

/datum/phobia_source/creature/dragons
	id = "dragons"
	name = "Dragons"
	desc = "Dragons and their spawn."
	extra_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/voiddragon,
		/mob/living/simple_animal/hostile/dragon_clone,
	)

/datum/phobia_source/creature/undead
	id = "undead"
	name = "Undead"
	desc = "The walking dead, restless spirits and bones."
	family_flag = HORNY_MOB_TYPE_UNDEAD
	extra_mobs = list(
		/mob/living/simple_animal/hostile/haunt,
		/mob/living/simple_animal/hostile/retaliate/poltergeist,
		/mob/living/simple_animal/hostile/retaliate/shade,
		/mob/living/simple_animal/hostile/skeleton,
		/mob/living/simple_animal/hostile/retaliate/wolf_undead,
	)
	extra_objs = list(
		/obj/effect/decal/remains/human,
		/obj/item/alch/bone,
		/obj/item/weapon/axe/boneaxe,
		/obj/item/dice/d6/bone,
		/obj/structure/statue/bone,
		/obj/item/weapon/polearm/spear/bonespear,
		/obj/item/natural/bundle/bone,
	)
	extra_species = list(/datum/species/zizombie)

/datum/phobia_source/creature/tentacles
	id = "tentacles"
	name = "Tentacles"
	desc = "Tentacled horrors and the kraken."
	family_flag = HORNY_MOB_TYPE_TENTACLES
	extra_mobs = list(
		/mob/living/simple_animal/hostile/kraken_tentacle,
		/mob/living/simple_animal/hostile/retaliate/swamp_kraken,
	)

/datum/phobia_source/creature/maneaters
	id = "maneaters"
	name = "Maneaters"
	desc = "Plants that eat people."
	family_flag = HORNY_MOB_TYPE_MANEATERS
	extra_mobs = list(/mob/living/simple_animal/hostile/retaliate/maneater_tendrils)
	extra_objs = list(/obj/structure/flora/grass/maneater/real)

/datum/phobia_source/creature/orcs
	id = "orcs"
	name = "Orcs"
	desc = "Full-blooded orcs. Half-orcs are under Races."
	extra_mobs = list(/mob/living/simple_animal/hostile/orc)
	extra_species = list(/datum/species/orc)
	aliases = list("race_orc")

/datum/phobia_source/creature/ogres
	id = "ogres"
	name = "Ogres"
	extra_species = list(/datum/species/ogre)
	aliases = list("race_ogre")

/datum/phobia_source/creature/gnolls
	id = "gnolls"
	name = "Gnolls"
	extra_species = list(/datum/species/gnoll, /datum/species/gnoll_champion)
	aliases = list("race_gnoll")

/datum/phobia_source/creature/group/all_monsters
	id = "all_monsters"
	name = "All monsters"
	desc = "Every monster above, and mimics, fiends, deep ones, elementals and other horrors."
	takes_everything = TRUE
	extra_mobs = list(
		/mob/living/simple_animal/hostile/deepone,
		/mob/living/simple_animal/hostile/dreamfiend,
		/mob/living/simple_animal/hostile/retaliate/elemental,
		/mob/living/simple_animal/hostile/retaliate/headless,
		/mob/living/simple_animal/hostile/retaliate/infernal,
		/mob/living/simple_animal/hostile/retaliate/leylinelycan,
		/mob/living/simple_animal/hostile/retaliate/meatvine,
		/mob/living/simple_animal/hostile/retaliate/mimic,
		/mob/living/simple_animal/hostile/retaliate/ooze_blob,
	)

// Races that are not one species

/datum/phobia_source/creature/lamias
	id = "lamias"
	name = "Lamias"
	desc = "Anyone with a lamia's snake tail, and the lamia."
	category = PHOBIA_CATEGORY_RACES
	extra_mobs = list(/mob/living/simple_animal/hostile/retaliate/lamia)
	bodypart_types = PHOBIA_LAMIA_TAILS

#undef PHOBIA_LAMIA_TAILS

// ---- Races ----

/datum/phobia_source/race
	category = PHOBIA_CATEGORY_RACES
	philia_capable = TRUE

/// [race_data] is an entry of GLOB.phobia_race_species.
/datum/phobia_source/race/New(suffix, list/race_data)
	id = "race_[suffix]"
	name = race_data[1]
	species_types = typecacheof(race_data[2])
	var/list/left_out = length(race_data) >= 3 ? race_data[3] : null
	if(length(left_out))
		for(var/species_type in typecacheof(left_out))
			species_types -= species_type
	if(length(race_data) >= 4)
		aliases = race_data[4]
	return ..()

/// Lists the playable species this fear covers. Needs GLOB.roundstart_species, so it runs late.
/datum/phobia_source/race/proc/describe_species()
	var/list/species_names = list()
	for(var/species_id in GLOB.roundstart_species)
		var/datum/species/species_type = GLOB.species_list[species_id]
		if(species_type && species_types[species_type])
			species_names |= initial(species_type.name)
	desc = length(species_names) ? "Covers: [jointext(species_names, ", ")]." : ""

// ---- Peoples ----

/datum/phobia_source/nobles
	id = "nobles"
	name = "Nobles"
	desc = "People of noble blood."
	category = PHOBIA_CATEGORY_PEOPLES
	scans_mobs = TRUE
	philia_capable = TRUE

/datum/phobia_source/nobles/mob_scares(mob/living/target, mob/living/carbon/human/owner)
	if(target == owner || !ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human = target
	return human.is_noble()

/datum/phobia_source/strangers
	id = "strangers"
	name = "Strangers"
	desc = "Reacts only to talk of strangers."
	category = PHOBIA_CATEGORY_PEOPLES

/datum/phobia_source/creature/humanoids
	id = "humanoids"
	name = "Bandits and raiders"
	desc = "Bandits, raiders and other hostile folk of the wilds."
	category = PHOBIA_CATEGORY_PEOPLES
	family_flag = HORNY_MOB_TYPE_HUMANOIDS

/datum/phobia_source/doctors
	id = "doctors"
	name = "Physicians"
	desc = "Surgical tools, physicians' masks and operating tables."
	category = PHOBIA_CATEGORY_PEOPLES
	check_gear = TRUE

/datum/phobia_source/doctors/build_types()
	obj_types = typecacheof(list(
		/obj/item/weapon/surgery,
		/obj/item/clothing/face/feld,
		/obj/item/clothing/face/phys,
		/obj/item/clothing/face/courtphysician,
		/obj/structure/table/optable,
	))

/datum/phobia_source/jesters
	id = "jesters"
	name = "Jesters"
	desc = "A jester's motley."
	category = PHOBIA_CATEGORY_PEOPLES
	check_gear = TRUE

/datum/phobia_source/jesters/build_types()
	obj_types = typecacheof(list(
		/obj/item/clothing/shoes/jester,
		/obj/item/clothing/shirt/jester,
		/obj/item/clothing/head/jester,
		/obj/item/clothing/pants/tights/colored/jester,
	))

/datum/phobia_source/clergy
	id = "clergy"
	name = "Clergy"
	desc = "Priests, nuns and templars in their vestments, and anyone wearing a holy symbol."
	category = PHOBIA_CATEGORY_PEOPLES
	check_gear = TRUE
	philia_capable = TRUE

/datum/phobia_source/clergy/build_types()
	obj_types = typecacheof(list(
		/obj/item/clothing/cloak/stabard/templar,
		/obj/item/clothing/head/priestmask,
		/obj/item/clothing/head/roguehood/priest,
		/obj/item/clothing/neck/psycross,
		/obj/item/clothing/shirt/robe/abyssor,
		/obj/item/clothing/shirt/robe/astrata,
		/obj/item/clothing/shirt/robe/dendor,
		/obj/item/clothing/shirt/robe/eora,
		/obj/item/clothing/shirt/robe/necra,
		/obj/item/clothing/shirt/robe/noc,
		/obj/item/clothing/shirt/robe/nun,
		/obj/item/clothing/shirt/robe/pestra,
		/obj/item/clothing/shirt/robe/priest,
	))
	// A profane amulet is no holy symbol.
	obj_types -= typesof(/obj/item/clothing/neck/psycross/zizo)

// ---- Other ----

/datum/phobia_source/weapons
	id = "weapons"
	name = "Drawn weapons"
	desc = "Weapons in someone's hands. On examine, any weapon."
	category = PHOBIA_CATEGORY_OTHER
	scans_mobs = TRUE

/datum/phobia_source/weapons/build_types()
	obj_types = typecacheof(list(/obj/item/weapon))

/datum/phobia_source/weapons/watches_view()
	return TRUE

/datum/phobia_source/weapons/mob_scares(mob/living/target, mob/living/carbon/human/owner)
	// The dead wield nothing.
	if(target == owner || target.stat == DEAD)
		return FALSE
	for(var/obj/item/held in target.held_items)
		if(is_type_in_typecache(held, obj_types))
			return TRUE
	return FALSE

/datum/phobia_source/weapons/obj_scares(obj/target, mob/living/carbon/human/owner, examining)
	if(!is_type_in_typecache(target, obj_types))
		return FALSE
	if(examining)
		return TRUE
	var/mob/living/holder = target.loc
	return isliving(holder) && holder != owner && (target in holder.held_items)

/datum/phobia_source/weapons/find_in_view(list/seen, mob/living/carbon/human/owner)
	for(var/mob/living/target in seen)
		if(target == owner || target.stat == DEAD || !phobia_can_see_mob(owner, target))
			continue
		for(var/obj/item/held in target.held_items)
			if(is_type_in_typecache(held, obj_types))
				return held
	return null

/datum/phobia_source/blood
	id = "blood"
	uses_surroundings = TRUE
	name = "Blood"
	desc = "Blood on the ground or on clothes, and bleeding wounds, your own included."
	category = PHOBIA_CATEGORY_OTHER
	scans_mobs = TRUE

/datum/phobia_source/blood/build_types()
	obj_types = typecacheof(list(/obj/effect/decal/cleanable/blood))

/datum/phobia_source/blood/mob_scares(mob/living/target, mob/living/carbon/human/owner)
	if(target == owner)
		return FALSE
	return phobia_mob_is_bloody(target)

/datum/phobia_source/blood/obj_scares(obj/target, mob/living/carbon/human/owner, examining)
	if(is_type_in_typecache(target, obj_types))
		return TRUE
	return examining && HAS_BLOOD_DNA(target)

/datum/phobia_source/blood/surroundings_scare(mob/living/carbon/human/owner, moved)
	if(phobia_mob_is_bloody(owner))
		return "The blood on me makes my head spin."
	return null

/// TRUE when [target] bleeds or wears bloodied clothing.
/proc/phobia_mob_is_bloody(mob/living/target)
	if(target.stat == DEAD && !ishuman(target))
		return FALSE
	if(target.get_bleed_rate() > 0)
		return TRUE
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human = target
	for(var/obj/item/worn as anything in human.get_equipped_items())
		if(HAS_BLOOD_DNA(worn))
			return TRUE
	return FALSE

/datum/phobia_source/leeches
	id = "leeches"
	uses_surroundings = TRUE
	name = "Leeches"
	desc = "Leeches on the ground or on a body, your own included."
	category = PHOBIA_CATEGORY_OTHER
	scans_mobs = TRUE

/datum/phobia_source/leeches/build_types()
	obj_types = typecacheof(list(/obj/item/natural/worms/leech))

/datum/phobia_source/leeches/mob_scares(mob/living/target, mob/living/carbon/human/owner)
	if(target == owner)
		return FALSE
	return !!phobia_embedded_leech(target)

/datum/phobia_source/leeches/surroundings_scare(mob/living/carbon/human/owner, moved)
	var/obj/item/leech = phobia_embedded_leech(owner)
	if(leech)
		return "There is \a [leech] on me!"
	return null

/// A leech stuck in any bodypart of [target], or null.
/proc/phobia_embedded_leech(mob/living/target)
	if(!iscarbon(target))
		return null
	var/mob/living/carbon/carbon = target
	for(var/obj/item/bodypart/part as anything in carbon.bodyparts)
		for(var/obj/item/natural/worms/leech/leech in part.embedded_objects)
			return leech
	return null

// ---- Environment ----

/datum/phobia_source/darkness
	id = "darkness"
	uses_surroundings = TRUE
	name = "Darkness"
	desc = "Being in the dark."
	category = PHOBIA_CATEGORY_ENVIRONMENT

/datum/phobia_source/darkness/surroundings_scare(mob/living/carbon/human/owner, moved)
	var/turf/here = get_turf(owner)
	if(!here || here.get_lumcount() >= 0.15)
		return null
	if(here.can_see_sky() && GLOB.tod != "night")
		return null
	return "The darkness presses in around me."

/datum/phobia_source/sunlight
	id = "sunlight"
	uses_surroundings = TRUE
	name = "Sunlight"
	desc = "Being outdoors in daylight."
	category = PHOBIA_CATEGORY_ENVIRONMENT

/datum/phobia_source/sunlight/surroundings_scare(mob/living/carbon/human/owner, moved)
	var/turf/here = get_turf(owner)
	if(!here || GLOB.tod != "day" || !here.can_see_sky())
		return null
	return "The sun glares down on me."

/datum/phobia_source/heights
	id = "heights"
	uses_surroundings = TRUE
	name = "Heights"
	desc = "Standing at a drop, or looking down."
	category = PHOBIA_CATEGORY_ENVIRONMENT
	aliases = list("falling")

/datum/phobia_source/heights/surroundings_scare(mob/living/carbon/human/owner, moved)
	if(owner.looking_vertically == DOWN)
		return "Looking down makes my stomach drop."
	var/turf/here = get_turf(owner)
	if(!here)
		return null
	for(var/turf/open/openspace/drop in orange(1, here))
		return "The drop beside me makes my knees weak."
	return null

/datum/phobia_source/claustrophobia
	id = "claustrophobia"
	uses_surroundings = TRUE
	name = "Claustrophobia"
	desc = "Closets, chests and tiny rooms."
	category = PHOBIA_CATEGORY_ENVIRONMENT

/datum/phobia_source/claustrophobia/surroundings_scare(mob/living/carbon/human/owner, moved)
	if(istype(owner.loc, /obj/structure/closet))
		return "The walls of \the [owner.loc] close in on me."
	var/turf/here = get_turf(owner)
	if(!isturf(owner.loc) || !here)
		return null
	if(phobia_is_tiny_room(here))
		return "This room is far too small."
	return null

/// TRUE when the open space reachable from [start] through cardinal moves is tiny.
/proc/phobia_is_tiny_room(turf/start, limit = 9)
	var/list/reached = list(start = TRUE)
	var/list/queue = list(start)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(!next || reached[next] || next.density || istype(next, /turf/open/openspace))
				continue
			var/blocked = FALSE
			for(var/obj/thing in next)
				if(thing.density && thing.opacity)
					blocked = TRUE
					break
			if(blocked)
				continue
			if(next.can_see_sky())
				return FALSE
			reached[next] = TRUE
			queue += next
			if(length(queue) > limit)
				return FALSE
	return TRUE

/datum/phobia_source/agoraphobia
	id = "agoraphobia"
	uses_surroundings = TRUE
	name = "Agoraphobia"
	desc = "Open ground under the sky."
	category = PHOBIA_CATEGORY_ENVIRONMENT

/datum/phobia_source/agoraphobia/surroundings_scare(mob/living/carbon/human/owner, moved)
	var/turf/here = get_turf(owner)
	if(!isturf(owner.loc) || !here?.can_see_sky())
		return null
	var/walls = 0
	for(var/turf/nearby in range(3, here))
		if(nearby.density)
			walls++
			if(walls >= 3)
				return null
	return "There is nothing around me but open sky."

/datum/phobia_source/thalassophobia
	id = "thalassophobia"
	uses_surroundings = TRUE
	name = "Deep water"
	desc = "Water deep enough to swim in, and the sea. Not baths or swamps."
	category = PHOBIA_CATEGORY_ENVIRONMENT

/datum/phobia_source/thalassophobia/surroundings_scare(mob/living/carbon/human/owner, moved)
	var/turf/here = get_turf(owner)
	if(!here)
		return null
	if(phobia_is_deep_water(here))
		return "The deep water beneath me fills me with dread."
	var/deep = 0
	for(var/turf/open/water/nearby in range(2, here))
		if(phobia_is_deep_water(nearby))
			deep++
			if(deep >= 6)
				return "So much deep water all around me..."
	return null

/// TRUE for sea water and any water deep enough to swim in, except baths and swamps.
/proc/phobia_is_deep_water(turf/checked)
	if(!istype(checked, /turf/open/water))
		return FALSE
	if(istype(checked, /turf/open/water/ocean))
		return TRUE
	var/static/list/calm_water = typecacheof(list(
		/turf/open/water/bath,
		/turf/open/water/swamp,
		/turf/open/water/marsh,
		/turf/open/water/sewer,
	))
	if(is_type_in_typecache(checked, calm_water))
		return FALSE
	var/turf/open/water/water = checked
	return water.swim_skill

/datum/phobia_source/thunderstorm
	id = "thunderstorm"
	uses_surroundings = TRUE
	name = "Thunderstorms"
	desc = "Storms overhead and lightning strikes nearby."
	category = PHOBIA_CATEGORY_ENVIRONMENT
	events = list(PHOBIA_EVENT_LIGHTNING)

/datum/phobia_source/thunderstorm/surroundings_scare(mob/living/carbon/human/owner, moved)
	var/datum/particle_weather/weather = SSParticleWeather.runningWeather
	if(!weather?.running || !(istype(weather, /datum/particle_weather/rain/rain_storm) || istype(weather, /datum/particle_weather/dry_thunderstorm) || istype(weather, /datum/particle_weather/rain/hurricane)))
		return null
	var/turf/here = get_turf(owner)
	if(!here?.can_see_sky())
		return null
	return "The storm rages overhead."

/datum/phobia_source/thunderstorm/event_notice(event)
	return "Lightning! The thunder shakes me to the bone."

/datum/phobia_source/fog
	id = "fog"
	uses_surroundings = TRUE
	name = "Fog"
	desc = "Being out in the fog."
	category = PHOBIA_CATEGORY_ENVIRONMENT

/datum/phobia_source/fog/surroundings_scare(mob/living/carbon/human/owner, moved)
	var/datum/particle_weather/weather = SSParticleWeather.runningWeather
	if(!weather?.running || !istype(weather, /datum/particle_weather/fog) || !weather.can_weather(owner))
		return null
	return "Anything could be hiding in this fog."

// ---- Other: events and talk ----

/datum/phobia_source/explosions
	id = "explosions"
	name = "Explosions"
	desc = "Explosions nearby."
	category = PHOBIA_CATEGORY_OTHER
	events = list(PHOBIA_EVENT_EXPLOSION)

/datum/phobia_source/explosions/event_notice(event)
	return "That blast! My ears ring and my heart pounds."

/datum/phobia_source/magic
	id = "magic"
	name = "Magic"
	desc = "Spells and miracles cast nearby."
	category = PHOBIA_CATEGORY_OTHER
	events = list(PHOBIA_EVENT_MAGIC)

/datum/phobia_source/magic/event_notice(event)
	return "Magic, so close to me! My skin crawls."

/datum/phobia_source/religion
	id = "religion"
	name = "Gods and faith"
	desc = "Reacts only to talk of gods and faith."
	category = PHOBIA_CATEGORY_OTHER

#undef PHOBIA_WORDS_FILE
