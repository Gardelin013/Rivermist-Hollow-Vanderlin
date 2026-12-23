// Armory elixirs: +2 to one stat for 30 minutes per 5u sip, five sips in a vial.

#define ELITE_ELIXIR_DOSE 5

/atom/movable/screen/alert/status_effect/buff/elite_elixir
	desc = "A steady, refined alchemical boon courses through you."

/datum/status_effect/buff/elite_elixir
	duration = 30 MINUTES
	status_type = STATUS_EFFECT_REFRESH
	tick_interval = STATUS_EFFECT_NO_TICK
	processing_speed = STATUS_EFFECT_NORMAL_PROCESS
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir

/datum/reagent/elite_elixir
	name = "Refined Elixir"
	reagent_state = LIQUID
	metabolization_rate = REAGENTS_INSANELY_SLOW_METABOLISM
	var/buff_status_type

/// Consume complete doses directly from the receiving stomach, because swallowed liquid trickles into the blood slowly.
/datum/reagent/elite_elixir/on_transfer(atom/target, method = TOUCH, trans_volume, mob/transfered_by = null)
	. = ..()
	var/obj/item/organ/stomach/stomach = target
	if(method != INGEST || !buff_status_type || !istype(stomach) || QDELETED(stomach.owner) || QDELETED(stomach.reagents))
		return
	if(stomach.reagents.has_reagent(type, ELITE_ELIXIR_DOSE))
		stomach.owner.apply_status_effect(buff_status_type)
		stomach.reagents.remove_reagent(type, ELITE_ELIXIR_DOSE)

/// Fallback if injected directly into the bloodstream.
/datum/reagent/elite_elixir/on_mob_life(mob/living/carbon/M, efficiency)
	if(buff_status_type && M.has_reagent(type, ELITE_ELIXIR_DOSE))
		M.apply_status_effect(buff_status_type)
		M.remove_reagent(type, ELITE_ELIXIR_DOSE)
	return ..()

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir
	name = "Treasury Elixir"
	desc = "A gilded apothecary vial sealed by the town treasury. Each 5u sip grants a lasting boon for a quarter of a day."
	amount_per_transfer_from_this = ELITE_ELIXIR_DOSE
	sellprice = 80

/// Defines the vial, reagent, status effect and alert of one elixir.
#define ELITE_ELIXIR(path, stat, stat_label, title, tint, taste) \
/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/##path { \
	name = title; \
	list_reagents = list(/datum/reagent/elite_elixir/##path = 25); \
} \
/datum/reagent/elite_elixir/##path { \
	name = title; \
	color = tint; \
	taste_description = taste; \
	buff_status_type = /datum/status_effect/buff/elite_elixir/##path; \
} \
/datum/status_effect/buff/elite_elixir/##path { \
	id = "elite_elixir_" + #path; \
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/##path; \
	effectedstats = list(stat = 2); \
} \
/atom/movable/screen/alert/status_effect/buff/elite_elixir/##path { \
	name = title + " (+2 " + stat_label + ")"; \
}

ELITE_ELIXIR(strength, STAT_STRENGTH, "STR", "Elixir of Vigor", "#c85010", "warm spiced iron")
ELITE_ELIXIR(speed, STAT_SPEED, "SPD", "Elixir of Swiftness", "#d8d840", "crisp citrus and static")
ELITE_ELIXIR(constitution, STAT_CONSTITUTION, "CON", "Elixir of Vitality", "#7a1c1c", "rich dark honey")
ELITE_ELIXIR(endurance, STAT_ENDURANCE, "END", "Elixir of Stamina", "#4e7a28", "bitter herbs and salt")
ELITE_ELIXIR(perception, STAT_PERCEPTION, "PER", "Elixir of Clarity", "#50b4d8", "cold mint and pine")
ELITE_ELIXIR(intelligence, STAT_INTELLIGENCE, "INT", "Elixir of Acumen", "#3258a8", "cool spring water")
ELITE_ELIXIR(charisma, STAT_CHARISMA, "CHA", "Elixir of Presence", "#c450a8", "rosewater and spiced wine")
ELITE_ELIXIR(fortune, STAT_FORTUNE, "LCK", "Elixir of Fortune", "#e0b830", "liquid sunlight")

#undef ELITE_ELIXIR
#undef ELITE_ELIXIR_DOSE
