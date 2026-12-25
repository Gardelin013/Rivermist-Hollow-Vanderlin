/mob/living/carbon/human/species/medicator
	race = /datum/species/medicator

/datum/attribute_holder/sheet/job/species/medicator
	raw_attribute_list = list(
		/datum/attribute/skill/misc/medicine = 10
	)

/datum/attribute_holder/sheet/job/species/medicator/stats
	raw_attribute_list = list(
		STAT_PERCEPTION = 1,
		STAT_INTELLIGENCE = 2,
		STAT_SPEED = -1,
		STAT_CONSTITUTION = -1
	)
/datum/species/medicator
	name = "Kenku"
	id = SPEC_ID_MEDICATOR
	desc_scent = list("feathers", "swamp reeds", "fish")
	changesource_flags = WABBAJACK

	meat = list(/obj/item/reagent_containers/food/snacks/meat/strange/inhumen = 1)

	desc = "Kenkus originate from the fetid swamps and murk within the islands off the Sword Coast. Their species has historically been localized around the area, \
	although the catastrophe of Baldur's Gate has resulted in droves of their kind seeking refuge elsewhere. \
	\n\n\
	Medicators and Harpies often find themselves in conflict, mirroring the quarrels of their patrons, whether of conscious faith or not."

	possible_ages = NORMAL_AGES_LIST

	order_num = 21

	default_color = "3e3e3e"
	use_skintones = TRUE

	hygiene_mod = 1.25

	species_traits = list(NO_UNDERWEAR, HAIR, OLDGREY)
	inherent_traits = list(TRAIT_NOMOBSWAP, TRAIT_DEADNOSE, TRAIT_NASTY_EATER)
	inherent_sheet = /datum/attribute_holder/sheet/job/species/medicator

	statsheet_male = /datum/attribute_holder/sheet/job/species/medicator/stats

	limbs_icon_m = 'icons/roguetown/mob/bodies/f/medicator.dmi'
	limbs_icon_f = 'icons/roguetown/mob/bodies/f/medicator.dmi'
	body_hair_materials = BODY_HAIR_MATERIALS_FEATHERED

	soundpack_m = /datum/voicepack/male/medicator
	soundpack_f = /datum/voicepack/female/medicator

	swap_male_clothes = TRUE

	exotic_bloodtype = /datum/blood_type/human/medicator
	enflamed_icon = "widefire"

	offset_features_f = list(
		OFFSET_RING = list(0,0),\
		OFFSET_GLOVES = list(0,1),\
		OFFSET_WRISTS = list(0,1),\
		OFFSET_HANDS = list(0,1),\
		OFFSET_CLOAK = list(0,1),\
		OFFSET_FACEMASK = list(0,0),\
		OFFSET_HEAD = list(0,0),\
		OFFSET_FACE = list(0,0),\
		OFFSET_BELT = list(0,0),\
		OFFSET_BACK = list(0,0),\
		OFFSET_NECK = list(0,0),\
		OFFSET_MOUTH = list(0,0),\
		OFFSET_PANTS = list(0,1),\
		OFFSET_SHIRT = list(0,1),\
		OFFSET_ARMOR = list(0,1),\
		OFFSET_UNDIES = list(0,-1),\
	)

	offset_genitals_m = list(
		OFFSET_PENIS = list(0,0),\
		OFFSET_BREASTS = list(0,-1),\
		OFFSET_TESTICLES = list(0,0),\
		OFFSET_VAGINA = list(0,0),\
	)

	offset_genitals_f = list(
		OFFSET_PENIS = list(0,0),\
		OFFSET_BREASTS = list(0,-1),\
		OFFSET_TESTICLES = list(0,0),\
		OFFSET_VAGINA = list(0,0),\
	)

	organs = list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain,
		ORGAN_SLOT_SPLEEN = /obj/item/organ/spleen,
		ORGAN_SLOT_HEART = /obj/item/organ/heart,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes,
		ORGAN_SLOT_EARS = /obj/item/organ/ears,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach,
		ORGAN_SLOT_GUTS = /obj/item/organ/guts,
		ORGAN_SLOT_PUBIC = /obj/item/organ/genitals/pubes,
		ORGAN_SLOT_ANUS = /obj/item/organ/genitals/filling_organ/anus,
		ORGAN_SLOT_TAIL = /obj/item/organ/tail/medicator,
		ORGAN_SLOT_SNOUT = /obj/item/organ/snout/beak,
		ORGAN_SLOT_NECK_FEATURE = /obj/item/organ/neck_feature/medicator,
	)

	customizers = list(
		/datum/customizer/organ/eyes/humanoid,
		/datum/customizer/organ/tail/medicator,
		/datum/customizer/organ/snout/beak/thin,
		/datum/customizer/organ/neck_feature/medicator,
		/datum/customizer/bodypart_feature/hair/head/humanoid/medicator,
		/datum/customizer/bodypart_feature/accessory,
		/datum/customizer/bodypart_feature/face_detail,
		/datum/customizer/bodypart_feature/piercing,
		/datum/customizer/organ/genitals/penis/anthro,
		/datum/customizer/organ/genitals/vagina/anthro,
		/datum/customizer/organ/genitals/womb,
		/datum/customizer/organ/genitals/breasts/animal,
		/datum/customizer/organ/genitals/belly/animal,
		/datum/customizer/organ/genitals/butt/animal,
		/datum/customizer/organ/genitals/testicles/anthro,
		/datum/customizer/bodypart_feature/body_hair/optional,
		/datum/customizer/bodypart_feature/pubic_hair,
		/datum/customizer/bodypart_feature/armpit_hair,
	)

	body_markings = list(
		/datum/body_marking/tonage,
		/datum/body_marking/womb_tattoo,
		/datum/body_marking/butterfly,
		/datum/body_marking/waist,
		/datum/body_marking/diagonal_eyes,
		/datum/body_marking/wide_eyes,
		/datum/body_marking/stripes,
		/datum/body_marking/plain,
		/datum/body_marking/spotted,
		/datum/body_marking/tiger,
		/datum/body_marking/tiger/dark,
		/datum/body_marking/sock,
		/datum/body_marking/sock/tertiary,
		/datum/body_marking/socklonger,
		/datum/body_marking/tips,
		/datum/body_marking/bellyscale,
		/datum/body_marking/kobold_scale,
		/datum/body_marking/bellyscaleslim,
		/datum/body_marking/bellyscalesmooth,
		/datum/body_marking/bellyscaleslimsmooth,
		/datum/body_marking/buttscale,
		/datum/body_marking/belly,
		/datum/body_marking/bellyslim,
		/datum/body_marking/tie,
		/datum/body_marking/butt,
		/datum/body_marking/tiesmall,
		/datum/body_marking/backspots,
		/datum/body_marking/front,
		/datum/body_marking/flushed_cheeks,
		/datum/body_marking/eyeliner,
	)
	descriptor_choices = list(
		/datum/descriptor_choice/trait,
		/datum/descriptor_choice/stature,
		/datum/descriptor_choice/height,
		/datum/descriptor_choice/body,
		/datum/descriptor_choice/face,
		/datum/descriptor_choice/face_exp,
		/datum/descriptor_choice/skin_harpy,
		/datum/descriptor_choice/voice,
		/datum/descriptor_choice/prominent_one_wild,
		/datum/descriptor_choice/prominent_two_wild,
		/datum/descriptor_choice/prominent_three_wild,
		/datum/descriptor_choice/prominent_four_wild,
	)

	COOLDOWN_DECLARE(medicator_cough_cooldown)

/datum/species/medicator/on_species_gain(mob/living/carbon/C, datum/species/old_species, datum/preferences/pref_load)
	. = ..()
	RegisterSignal(C, COMSIG_MOB_SAY, PROC_REF(handle_speech))
	C.grant_language(/datum/language/common)

/datum/species/medicator/on_species_loss(mob/living/carbon/human/C, datum/species/new_species, pref_load)
	. = ..()
	UnregisterSignal(C, COMSIG_MOB_SAY)

/datum/species/medicator/spec_life(mob/living/carbon/human/H)
	. = ..()
	if(prob(0.1))
		if(!COOLDOWN_FINISHED(src, medicator_cough_cooldown))
			return
		var/list/emotes = list("cough", "sneeze", "clearthroat")
		if(prob(15))
			emotes = list("choke")
		H.emote(pick(emotes), forced = TRUE)

		COOLDOWN_START(src, medicator_cough_cooldown, 15 MINUTES)

/datum/species/medicator/check_roundstart_eligible()
	return TRUE

/datum/species/medicator/qualifies_for_rank(rank, list/features)
	return TRUE

/datum/species/medicator/get_skin_list()
	// Manually sorted please sort your new entries
	return list(
		"Crude" = SKIN_COLOR_OIL,
		"Scrap" = SKIN_COLOR_SCRAP,
		"Smoke" = SKIN_COLOR_SMOKE,
		"Toxin" = SKIN_COLOR_TOXIN,
		"Waste" = SKIN_COLOR_WASTE,
	)

/datum/species/medicator/get_hairc_list()
	return list(
		"Poison" = HAIR_COLOR_POISON,
		"Smog" = HAIR_COLOR_SMOG,
		"Steam" = HAIR_COLOR_STEAM,
		"Slick" = HAIR_COLOR_SLICK,
	)

/datum/species/medicator/get_oldhc_list()
	return list(
		"Concrete" = HAIR_COLOR_CONCRETE,
		"Smog" = HAIR_COLOR_SMOG,
		"Steam" = HAIR_COLOR_STEAM,
	)

/datum/species/medicator/get_possible_names(gender)
	return world.file2list('strings/rt/names/other/medicator.txt')

/datum/species/medicator/get_possible_surnames(gender)
	return null
