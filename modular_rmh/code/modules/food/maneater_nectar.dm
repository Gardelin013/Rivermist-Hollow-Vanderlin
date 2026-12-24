// Nectar from a maneater's stomach pools or its slain maw: a sweet drink that warms the blood, and a base for love brews.

/// Arousal the drinker gains per tick.
#define NECTAR_AROUSAL_STEP 1
/// Nectar alone never raises arousal past this.
#define NECTAR_AROUSAL_LIMIT 40

/datum/reagent/consumable/maneater_nectar
	name = "Maneater Nectar"
	description = "Golden nectar from a maneater's stomach, sweeter than honey. It leaves a slow warmth behind."
	taste_description = "honeyed flowers and a slow warmth"
	color = "#e2a034"
	metabolization_rate = 0.25 * REAGENTS_METABOLISM
	nutriment_factor = 6
	hydration_factor = 4
	quality = DRINK_NICE
	sexual_sensitivity = 1.1
	lubricity = 0.5
	lube_fade = 0.5
	lube_warming = 0.1

/datum/reagent/consumable/maneater_nectar/on_mob_life(mob/living/carbon/M, efficiency)
	// Lust-fed beings taste only the sweetness.
	if(!HAS_TRAIT(M, TRAIT_LUSTFUL_STAMINA))
		stir_desire(M)
	return ..()

/// Warms the drinker a little, up to the limit.
/datum/reagent/consumable/maneater_nectar/proc/stir_desire(mob/living/drinker)
	var/list/arousal_data = list()
	SEND_SIGNAL(drinker, COMSIG_SEX_GET_AROUSAL, arousal_data)
	var/room = NECTAR_AROUSAL_LIMIT - (arousal_data["arousal"] || 0)
	if(room > 0)
		SEND_SIGNAL(drinker, COMSIG_SEX_ADJUST_AROUSAL, min(NECTAR_AROUSAL_STEP, room))
	if(prob(4))
		to_chat(drinker, span_aphrodisiac(pick(
			"The sweetness lingers on my tongue.",
			"A lazy warmth spreads through my belly.",
			"My cheeks feel hot.",
			"My skin tingles pleasantly.",
		)))

/// Fills this vessel from a nectar source. Vessels default to the feed intent, so any intent but splashing works.
/obj/item/reagent_containers/proc/try_scoop_nectar(mob/living/user, atom/source)
	if(user.cmode || user.used_intent?.type == INTENT_SPLASH)
		return NONE
	return try_fill(user, source) ? ITEM_INTERACT_SUCCESS : NONE

/// Nectar boiled down with rose petals.
/datum/container_craft/cooking/alchemical_refinement/nectar_aphrodisiac
	name = "Aphrodisiac (nectar)"
	created_reagent = /datum/reagent/consumable/aphrodisiac
	minimum_skill = SKILL_RANK_JOURNEYMAN
	reagent_requirements = list(
		/datum/reagent/consumable/maneater_nectar = 20,
	)
	requirements = list(
		/obj/item/alch/herb/rosa = 1,
	)
	required_chem_temp = 320
	finished_smell = /datum/pollutant/food/flower
	complete_message = "The nectar boils down to a sticky pink cordial that smells of roses."

/// Table wine mulled with nectar.
/datum/container_craft/cooking/alchemical_refinement/nectar_emberwine
	name = "Emberwine (nectar)"
	created_reagent = /datum/reagent/consumable/ethanol/beer/emberwine
	created_volume = 20
	minimum_skill = SKILL_RANK_APPRENTICE
	reagent_requirements = list(
		/datum/reagent/consumable/maneater_nectar = 10,
		/datum/reagent/consumable/ethanol/wine = 20,
	)
	required_chem_temp = 320
	finished_smell = /datum/pollutant/food/flower
	complete_message = "The nectar melts into the wine, which darkens to an ember red."

#undef NECTAR_AROUSAL_STEP
#undef NECTAR_AROUSAL_LIMIT
