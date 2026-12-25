// The five shop clerks. Their names, dossiers and lines are in strings/guild_npcs/[id].json;
// lines they all share are in strings/guild_npcs/clerk.json.

/datum/asset/simple/namespaced/clerk_portraits
	assets = list(
		"albrecht_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/albrecht_idle.png',
		"albrecht_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/albrecht_happy.png',
		"albrecht_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/albrecht_annoyed.png',
		"mirella_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/mirella_idle.png',
		"mirella_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/mirella_happy.png',
		"mirella_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/mirella_annoyed.png',
		"dorgar_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/dorgar_idle.png',
		"dorgar_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/dorgar_happy.png',
		"dorgar_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/dorgar_annoyed.png',
		"seraphina_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/seraphina_idle.png',
		"seraphina_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/seraphina_happy.png',
		"seraphina_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/seraphina_annoyed.png',
		"skrix_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/skrix_idle.png',
		"skrix_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/skrix_happy.png',
		"skrix_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/skrix_annoyed.png',
	)

// These outfits use the same clothing items and racial cuts as player characters.
/datum/outfit/silverface_clerk/albrecht
	name = "Guild Clerk - Albrecht Winter"
	head = null
	neck = null
	armor = null
	shirt = /obj/item/clothing/shirt/undershirt/fancy
	cloak = /obj/item/clothing/cloak/apron/brown
	belt = /obj/item/storage/belt/leather/plaquegold

/datum/outfit/silverface_clerk/mirella
	name = "Guild Clerk - Mirella Thistlewick"
	head = null
	neck = /obj/item/clothing/neck/roseamulet
	armor = /obj/item/clothing/shirt/dress
	shirt = null
	belt = null

/datum/outfit/silverface_clerk/dorgar
	name = "Guild Clerk - Dorgar Stonejug"
	head = null
	neck = null
	armor = /obj/item/clothing/armor/leather/vest
	shirt = /obj/item/clothing/shirt/undershirt/colored/blue
	belt = /obj/item/storage/belt/leather/plaquesilver

/datum/outfit/silverface_clerk/seraphina
	name = "Guild Clerk - Seraphina Vale"
	head = null
	neck = /obj/item/clothing/neck/psycross/silver/selune
	armor = null
	shirt = /obj/item/clothing/shirt/tunic/colored/green
	cloak = /obj/item/clothing/cloak/raincloak/colored/green
	gloves = /obj/item/clothing/gloves/leather
	belt = /obj/item/storage/belt/leather

/datum/outfit/silverface_clerk/skrix
	name = "Guild Clerk - Skrix Copperfang"
	head = null
	mask = /obj/item/clothing/face/spectacles/monocle
	neck = /obj/item/clothing/neck/mercator
	armor = /obj/item/clothing/shirt/robe/merchant
	shirt = /obj/item/clothing/shirt/undershirt/fancy
	belt = /obj/item/storage/belt/leather/plaquegold

/// Hand tools some clerks value.
#define CLERK_TOOLS /obj/item/weapon/pick, /obj/item/weapon/chisel, /obj/item/weapon/shovel, /obj/item/weapon/hoe, /obj/item/weapon/sickle, /obj/item/weapon/pitchfork

/datum/clerk_personality
	parent_type = /datum/guild_persona
	outfit_path = /datum/outfit/silverface_clerk
	var/clerk_charisma_min = 10
	var/clerk_charisma_max = 14
	var/step_delay = SILVERFACE_STEP_DELAY
	/// Whether an apology can clear a haggling penalty.
	var/can_apologize = TRUE

	// Haggling. The species lists hold typepaths.
	var/list/favored_species
	var/list/disliked_species
	var/list/refused_species
	var/dislikes_nobles = FALSE
	/// Visibly drunk customers get a penalty to Charm checks.
	var/dislikes_drunks = FALSE
	/// Standing discount (%) for adult, not yet middle-aged, adventurers.
	var/young_adventurer_discount_pct = 0
	/// Item types that help the next Charm check when given as a gift, and by how much.
	var/list/loved_gifts
	var/gift_bonus = 3

	// What the clerk pays for goods, as a share of their value.
	var/buyback_mult = 0.65
	var/tool_buyback_mult = 1
	var/alcohol_buyback_mult = 1
	var/instrument_buyback_mult = 1
	/// Rings and amulets.
	var/shiny_buyback_mult = 1
	/// Enchanted items.
	var/exotic_buyback_mult = 1
	/// Applies to crude, awful and ruined work, on top of its lower value.
	var/poor_quality_mult = 1
	var/towner_buyback_mult = 1
	var/adventurer_buyback_mult = 1
	/// Books fetch a flat price in this range if it is set.
	var/book_flat_min = 0
	var/book_flat_max = 0

/datum/clerk_personality/proc/is_loved_gift(obj/item/I)
	return is_type_in_list(I, loved_gifts)

/// How much the clerk values this kind of item. An enchantment counts only if the kind itself earns nothing extra.
/datum/clerk_personality/proc/get_item_mult(obj/item/I)
	. = buyback_mult
	if(tool_buyback_mult != 1 && is_type_in_list(I, list(CLERK_TOOLS)))
		. *= tool_buyback_mult
	else if(alcohol_buyback_mult != 1 && istype(I, /obj/item/reagent_containers/glass/bottle/beer))
		. *= alcohol_buyback_mult
	else if(instrument_buyback_mult != 1 && istype(I, /obj/item/instrument))
		. *= instrument_buyback_mult
	else if(shiny_buyback_mult != 1 && (istype(I, /obj/item/clothing/ring) || istype(I, /obj/item/clothing/neck)))
		. *= shiny_buyback_mult
	else if(length(I.enchantments))
		. *= exotic_buyback_mult
	if(I.examine_quality_tier < 0)
		. *= poor_quality_mult

/datum/clerk_personality/proc/get_dossier(lang = "en")
	. = list("can_apologize" = can_apologize)
	for(var/key in list("desc", "strengths", "weaknesses", "likes", "dislikes", "favored", "disliked", "gift_hint"))
		.[key] = get_text(key, lang)

/datum/clerk_personality/get_event_mood(event_key)
	if(lines[event_key]?["mood"])
		return lines[event_key]["mood"]
	switch(event_key)
		if("order_delivered", "haggle_crit", "haggle_apology_win", "payout")
			return "happy"
		if("no_cash", "haggle_refused", "haggle_apology_fail", "outlaw")
			return "annoyed"
	return "idle"

/// Human from the Waterdeep suburbs, a traditionalist and an honest merchant.
/datum/clerk_personality/albrecht
	id = "albrecht"
	coin_voice = 'sound/vo/male/stern/hmm (1).ogg'
	approval_voice = 'sound/vo/male/stern/chuckle (1).ogg'
	refusal_voice = 'sound/vo/male/stern/huh (1).ogg'
	idle_voices = list('sound/vo/male/stern/hmm (2).ogg', 'sound/vo/male/stern/chuckle (3).ogg', 'modular_rmh/sound/vo/speech/mmumble.ogg')
	appearance_species_path = /datum/species/human/northern
	hair_style = /datum/sprite_accessory/hair/head/azur/swept
	hair_color = "#5E4332"
	facial_hair_style = /datum/sprite_accessory/hair/facial/fullbeard
	facial_hair_color = "#856458"
	eye_color = "#4B5D67"
	outfit_path = /datum/outfit/silverface_clerk/albrecht
	clerk_charisma_min = 11
	buyback_mult = 0.7
	loved_gifts = list(/obj/item/reagent_containers/glass/bottle/beer, /obj/item/reagent_containers/food/snacks)
	favored_species = list(
		/datum/species/human,
		/datum/species/dwarf,
		/datum/species/halfling,
		/datum/species/aasimar,
	)
	disliked_species = list(
		/datum/species/elf/dark,
		/datum/species/human/halfdrow,
		/datum/species/tieberian,
		/datum/species/halforc,
		/datum/species/rakshari,
	)

/// Halfling from Amn, a warm and gossipy baker and trader.
/datum/clerk_personality/mirella
	id = "mirella"
	coin_voice = 'sound/vo/female/gen/hmm.ogg'
	approval_voice = 'sound/vo/female/gen/giggle (1).ogg'
	refusal_voice = 'sound/vo/female/gen/hmph (1).ogg'
	idle_voices = list('sound/vo/female/gen/chuckle (3).ogg', 'modular_rmh/sound/vo/speech/ftalk.ogg', 'sound/vo/female/gen/yawn (2).ogg')
	species_path = /datum/species/halfling
	gender = FEMALE
	skin_tone = SKIN_TONE_WHITE2
	hair_style = /datum/sprite_accessory/hair/head/poofycurls
	hair_color = "#B45832"
	eye_color = "#6E472B"
	outfit_path = /datum/outfit/silverface_clerk/mirella
	clerk_charisma_min = 12
	clerk_charisma_max = 15
	dislikes_nobles = TRUE
	young_adventurer_discount_pct = 2
	buyback_mult = 0.72
	exotic_buyback_mult = 1.25
	loved_gifts = list(/obj/item/reagent_containers/food/snacks)
	favored_species = list(
		/datum/species/halfling,
		/datum/species/human,
		/datum/species/elf,
		/datum/species/tieberian,
		/datum/species/tabaxi,
	)
	disliked_species = list(
		/datum/species/elf/dark,
		/datum/species/human/halfdrow,
		/datum/species/halforc,
		/datum/species/lizardfolk,
	)

/// Flowers have no common type, so they are known by name.
/datum/clerk_personality/mirella/is_loved_gift(obj/item/I)
	if(..())
		return TRUE
	var/name_text = LOWER_TEXT(I.name)
	for(var/word in list("rose", "flower", "роза", "цвет"))
		if(findtext(name_text, word))
			return TRUE

/// Dwarf from Neverwinter, grumpy and practical.
/datum/clerk_personality/dorgar
	id = "dorgar"
	coin_voice = 'sound/vo/male/dwarf/hmm.ogg'
	approval_voice = 'sound/vo/male/dwarf/chuckle.ogg'
	refusal_voice = 'sound/vo/male/gen/grumble.ogg'
	idle_voices = list('sound/vo/male/dwarf/hmm.ogg', 'sound/vo/male/gen/clearthroat (2).ogg', 'sound/vo/male/dwarf/chuckle.ogg')
	species_path = /datum/species/dwarf
	appearance_species_path = /datum/species/dwarf/mountain
	skin_tone = SKIN_TONE_TAN
	hair_style = /datum/sprite_accessory/hair/head/azur/balding
	hair_color = "#2E2420"
	facial_hair_style = /datum/sprite_accessory/hair/facial/braided
	eye_color = "#544032"
	outfit_path = /datum/outfit/silverface_clerk/dorgar
	clerk_charisma_max = 13
	tool_buyback_mult = 1.2
	alcohol_buyback_mult = 1.2
	poor_quality_mult = 0.6
	towner_buyback_mult = 1.1
	adventurer_buyback_mult = 0.85
	loved_gifts = list(/obj/item/reagent_containers/glass/bottle/beer, CLERK_TOOLS)
	favored_species = list(
		/datum/species/dwarf,
		/datum/species/halfling,
		/datum/species/human,
		/datum/species/halforc,
	)
	disliked_species = list(
		/datum/species/elf,
		/datum/species/human/halfdrow,
		/datum/species/tieberian,
		/datum/species/dragonborn,
	)

/// Half-elf from Cormyr, a calm and mysterious traveler.
/datum/clerk_personality/seraphina
	id = "seraphina"
	coin_voice = 'sound/vo/female/warrior/hmm (1).ogg'
	approval_voice = 'sound/vo/female/warrior/chuckle (2).ogg'
	refusal_voice = 'sound/vo/female/warrior/huh (1).ogg'
	idle_voices = list('sound/vo/female/warrior/sigh (1).ogg', 'sound/vo/female/warrior/hmm (2).ogg', 'modular_rmh/sound/vo/speech/fmumble.ogg')
	species_path = /datum/species/human/halfelf
	gender = FEMALE
	skin_tone = SKIN_TONE_WHITE1
	hair_style = /datum/sprite_accessory/hair/head/wavylong
	hair_color = "#C8C6B8"
	eye_color = "#5E7B8A"
	outfit_path = /datum/outfit/silverface_clerk/seraphina
	clerk_charisma_min = 12
	clerk_charisma_max = 15
	can_apologize = FALSE
	dislikes_drunks = TRUE
	buyback_mult = 0.68
	book_flat_min = 20
	book_flat_max = 34
	instrument_buyback_mult = 1.25
	exotic_buyback_mult = 1.3
	loved_gifts = list(/obj/item/book, /obj/item/instrument)
	favored_species = list(
		/datum/species/human/halfelf,
		/datum/species/elf,
		/datum/species/elf/dark,
		/datum/species/human/halfdrow,
		/datum/species/tieberian,
	)
	disliked_species = list(
		/datum/species/halforc,
		/datum/species/lizardfolk,
	)

/// Kobold, swift and obsessed with anything shiny.
/datum/clerk_personality/skrix
	id = "skrix"
	coin_voice = 'sound/vo/male/foppish/hmm (6).ogg'
	approval_voice = 'sound/vo/male/foppish/giggle (2).ogg'
	refusal_voice = 'sound/vo/male/foppish/hmph (3).ogg'
	idle_voices = list('sound/vo/male/foppish/snort (1).ogg', 'modular_rmh/sound/vo/speech/mtalk.ogg', 'sound/vo/male/foppish/giggle (3).ogg')
	species_path = /datum/species/kobold
	skin_tone = SKIN_COLOR_COPPER
	hair_color = "#B86028"
	eye_color = "#E0B830"
	outfit_path = /datum/outfit/silverface_clerk/skrix
	clerk_charisma_min = 9
	clerk_charisma_max = 13
	step_delay = 0.28 SECONDS
	dislikes_nobles = TRUE
	buyback_mult = 0.62
	shiny_buyback_mult = 1.25
	tool_buyback_mult = 0.9
	loved_gifts = list(/obj/item/clothing/ring, /obj/item/clothing/neck)
	gift_bonus = 4
	favored_species = list(
		/datum/species/kobold,
		/datum/species/dragonborn,
		/datum/species/halfling,
		/datum/species/lizardfolk,
	)
	disliked_species = list(
		/datum/species/elf,
		/datum/species/harpy,
	)

#undef CLERK_TOOLS
