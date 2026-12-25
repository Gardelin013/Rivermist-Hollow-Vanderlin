/datum/asset/simple/namespaced/elite_banker_portraits
	assets = list(
		"brigitta_idle.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/brigitta_idle.png',
		"brigitta_happy.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/brigitta_happy.png',
		"brigitta_annoyed.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/brigitta_annoyed.png',
		"dave_idle.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/dave_idle.png',
		"dave_annoyed.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/dave_annoyed.png',
		"dave_drinking.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/dave_drinking.png',
	)

/// The size-four tunic uses a single worn state with separate sleeves. Preserve the cloth colours.
/obj/item/clothing/shirt/tunic/brigitta
	name = "guild banker's tunic"
	desc = "A fitted black wool tunic with burgundy piping, gold embroidery and a garnet clasp."
	misc_flags = CRAFTING_TEST_EXCLUDE
	body_parts_covered = CHEST|GROIN|ARMS|VITALS
	icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'
	color = null
	boobed = TRUE
	breast_sized_icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'
	sleeved = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'

/obj/item/clothing/face/spectacles/brigitta
	name = "gold-rimmed spectacles"
	misc_flags = CRAFTING_TEST_EXCLUDE
	mob_overlay_icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'

/datum/outfit/town_banker_brigitta
	name = "Guild Banker Brigitta"
	mask = /obj/item/clothing/face/spectacles/brigitta
	shirt = /obj/item/clothing/shirt/tunic/brigitta
	pants = /obj/item/clothing/pants/tights/colored/black
	shoes = /obj/item/clothing/shoes/nobleboot
	ring = /obj/item/clothing/ring/gold/guild_mercator

/datum/outfit/town_banker_dave
	name = "Guild Banker Dave"
	armor = /obj/item/clothing/armor/gambeson/steward/townhall
	shirt = /obj/item/clothing/shirt/undershirt/fancy
	pants = /obj/item/clothing/pants/tights/colored/white
	shoes = /obj/item/clothing/shoes/nobleboot
	belt = /obj/item/storage/belt/leather/suspenders
	ring = /obj/item/clothing/ring/gold/guild_mercator

/datum/banker_personality
	parent_type = /datum/guild_persona

/// Events without lines fall back to the greeting.
/datum/banker_personality/get_line(event_key, index = 1, lang = "en")
	return guild_pick_line(lines[event_key] || lines["greeting"], index, lang)

/// Strict, polite, bespectacled half-elf with a wooden clipboard.
/datum/banker_personality/brigitta
	id = "brigitta"
	coin_voice = 'sound/vo/female/dainty/hmm (2).ogg'
	approval_voice = 'sound/vo/female/dainty/chuckle (2).ogg'
	refusal_voice = 'sound/vo/female/dainty/huh (2).ogg'
	idle_voices = list('sound/vo/female/dainty/clearthroat (1).ogg', 'sound/vo/female/dainty/hmm (4).ogg', 'sound/vo/female/dainty/sigh (2).ogg')
	species_path = /datum/species/human/halfelf
	outfit_path = /datum/outfit/town_banker_brigitta
	gender = FEMALE
	skin_tone = SKIN_TONE_WHITE2
	hair_style = /datum/sprite_accessory/hair/head/highbun
	hair_color = "#BB5D38"
	eye_color = "#399A70"
	prop_icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'
	prop_state = "ledger"
	breast_size = 4

/// Scruffy, perpetually grumpy human clutching an iron mug.
/datum/banker_personality/dave
	id = "dave"
	coin_voice = 'sound/vo/male/gen/hmm.ogg'
	approval_voice = 'sound/vo/male/gen/chuckle.ogg'
	refusal_voice = 'sound/vo/male/gen/hmph (2).ogg'
	idle_voices = list('sound/vo/male/gen/clearthroat (1).ogg', 'sound/vo/male/gen/sigh.ogg', 'sound/vo/male/gen/grumble.ogg')
	species_path = /datum/species/human/northern
	outfit_path = /datum/outfit/town_banker_dave
	skin_tone = SKIN_TONE_TAN
	hair_style = /datum/sprite_accessory/hair/head/slightlymessy
	hair_color = "#513633"
	facial_hair_style = /datum/sprite_accessory/hair/facial/extra/stubble
	eye_color = "#80503A"
	prop_icon = 'icons/roguetown/onmob/lefthand.dmi'
	prop_state = "iron"
	default_mood = "annoyed"
