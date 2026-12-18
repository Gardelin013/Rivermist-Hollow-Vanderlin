/// Projected nutrition at which eating yourself stops; full is NUTRITION_LEVEL_FAT.
#define OVERFILL_FOOD_BLOCK 1900
/// Overstuffed fraction at which force-feeding makes you vomit at once.
#define OVERFILL_FORCED_LIMIT 3
/// How long Stuffed or Waterlogged lasts after the last forced swallow.
#define OVERFILL_DEBUFF_TIME (5 MINUTES)
/// How long vomiting from overeating or overdrinking stuns.
#define OVERFILL_VOMIT_STUN (2 SECONDS)
/// Extra fatigue per running step just past full and at the block level; a normal running step costs 2.
#define OVERFILL_RUN_STAMINA_MIN 1
#define OVERFILL_RUN_STAMINA_MAX 2
/// Vomit chance of a blunt belly hit just past full and at the block level.
#define OVERFILL_HIT_VOMIT_MIN 30
#define OVERFILL_HIT_VOMIT_MAX 60
/// Swallow flags: this swallow already gave Stuffed or Waterlogged, or the drunk-your-fill warning.
#define OVERFILL_FOOD (1<<0)
#define OVERFILL_DRINK (1<<1)
#define OVERFILL_DRINK_WARNED (1<<2)

// Nutrition and hydration one unit of a reagent gives once digested.

/datum/reagent/proc/food_per_unit()
	return 0

/datum/reagent/proc/drink_per_unit()
	return 0

/datum/reagent/consumable/food_per_unit()
	return nutriment_factor

/datum/reagent/consumable/drink_per_unit()
	return hydration_factor

// Milk, water and soup add a flat amount per metabolism tick.
/datum/reagent/consumable/milk/drink_per_unit()
	return ..() + (metabolization_rate > 0 ? 10 / metabolization_rate : 0)

/datum/reagent/water/drink_per_unit()
	return metabolization_rate > 0 ? hydration / metabolization_rate : 0

// Salt water takes away what the water in it gives.
/datum/reagent/water/salty/drink_per_unit()
	return 0

/datum/reagent/consumable/soup/drink_per_unit()
	return ..() + (metabolization_rate > 0 ? hydration / metabolization_rate : 0)

/// Body fluids from intimacy nourish but never count toward fullness.
/datum/reagent/proc/is_body_fluid()
	return FALSE

/datum/reagent/consumable/cum/is_body_fluid()
	return TRUE

/datum/reagent/consumable/femcum/is_body_fluid()
	return TRUE

/// Breast milk: any species milk, or farm milk stamped with a maker by a breast.
/datum/reagent/consumable/milk/is_body_fluid()
	if(islist(data) && (data[FLUID_DATA_DONOR] || data[FLUID_DATA_MIXED]))
		return TRUE
	var/static/list/farm_milk = typecacheof(list(
		/datum/reagent/consumable/milk/gote,
		/datum/reagent/consumable/milk/salted,
		/datum/reagent/consumable/milk/salted_gote,
	))
	return type != /datum/reagent/consumable/milk && !farm_milk[type]

/// Nutrition these reagents give once digested, body fluids left out.
/datum/reagents/proc/get_food_value()
	. = 0
	for(var/datum/reagent/reagent as anything in reagent_list)
		if(!reagent.is_body_fluid())
			. += reagent.volume * reagent.food_per_unit()

/// Hydration these reagents give once digested, body fluids left out.
/datum/reagents/proc/get_drink_value()
	. = 0
	for(var/datum/reagent/reagent as anything in reagent_list)
		if(!reagent.is_body_fluid())
			. += reagent.volume * reagent.drink_per_unit()

/// Nutrition now plus what the stomach and blood still hold.
/mob/living/carbon/proc/get_projected_nutrition()
	. = nutrition
	if(reagents)
		. += reagents.get_food_value()
	for(var/obj/item/organ/stomach/stomach as anything in getorganslotlist(ORGAN_SLOT_STOMACH))
		. += stomach.pending_food

/// Hydration now plus what the stomach and blood still hold.
/mob/living/carbon/proc/get_projected_hydration()
	. = hydration
	if(reagents)
		. += reagents.get_drink_value()
	for(var/obj/item/organ/stomach/stomach as anything in getorganslotlist(ORGAN_SLOT_STOMACH))
		. += stomach.pending_drink

/// Species that enjoy a full belly get no Stuffed slowdown.
/datum/species
	var/enjoys_overeating = FALSE

/datum/species/halfling
	enjoys_overeating = TRUE

/datum/species/gnome
	enjoys_overeating = TRUE

/// Past-full fraction of food: 0 at full, 1 at the self-eating block.
/mob/living/carbon/proc/get_food_overfill()
	return (get_projected_nutrition() - NUTRITION_LEVEL_FAT) / (OVERFILL_FOOD_BLOCK - NUTRITION_LEVEL_FAT)

/// Past-full fraction of drink: 0 at full, 1 at the self-drinking block.
/mob/living/carbon/proc/get_drink_overfill()
	return (get_projected_hydration() - HYDRATION_LEVEL_WATER_LOGGED) / (HYDRATION_LEVEL_FULL - HYDRATION_LEVEL_WATER_LOGGED)

/// The larger past-full fraction of food and drink; zero or less is not overfull.
/mob/living/carbon/proc/get_overfill()
	return max(get_food_overfill(), get_drink_overfill())

/// Whether a mob turns down a swallow it feeds itself; others can always force it down.
/mob/living/proc/refuses_swallow(datum/reagents/source, mob/feeder)
	return FALSE

/mob/living/carbon/refuses_swallow(datum/reagents/source, mob/feeder)
	if(feeder != src || !source)
		return FALSE
	return refuses_food_or_drink(source.get_food_value(), source.get_drink_value())

/// The same check for drinking straight from water or a fountain.
/mob/living/proc/refuses_reagent(reagent_type)
	return FALSE

/mob/living/carbon/refuses_reagent(reagent_type)
	var/datum/reagent/sample = GLOB.chemical_reagents_list[reagent_type]
	if(!sample || sample.is_body_fluid())
		return FALSE
	return refuses_food_or_drink(sample.food_per_unit(), sample.drink_per_unit())

/// A swallow counts as food or drink by which it gives more; at the block it is refused.
/mob/living/carbon/proc/refuses_food_or_drink(food_value, drink_value)
	if(HAS_TRAIT(src, TRAIT_NOHUNGER))
		return FALSE
	if(food_value > 0 && food_value >= drink_value && get_projected_nutrition() >= OVERFILL_FOOD_BLOCK)
		to_chat(src, span_warning("I can't eat another bite."))
		return TRUE
	if(drink_value > 0 && drink_value >= food_value && get_projected_hydration() >= HYDRATION_LEVEL_FULL)
		to_chat(src, span_warning("I can't drink another drop."))
		return TRUE
	return FALSE

/// Checks one swallow: past full slows the eater, force-fed to the limit vomits.
/obj/item/organ/stomach/proc/handle_swallow(food_added, drink_added)
	var/mob/living/carbon/human/eater = owner
	if(!istype(eater) || eater.stat == DEAD || HAS_TRAIT(eater, TRAIT_NOHUNGER) || vomited_at == world.time)
		return
	var/food_now = eater.get_projected_nutrition()
	var/drink_now = eater.get_projected_hydration()
	// One bite adds several reagents in the same tick; fullness before the first one decides.
	if(swallow_time != world.time)
		swallow_time = world.time
		swallow_effects = NONE
		food_before_swallow = food_now - food_added
		drink_before_swallow = drink_now - drink_added
	if((food_added > 0 && eater.get_food_overfill() >= OVERFILL_FORCED_LIMIT) || (drink_added > 0 && eater.get_drink_overfill() >= OVERFILL_FORCED_LIMIT))
		eater.overfill_vomit()
		return
	if(food_added > 0 && food_before_swallow >= NUTRITION_LEVEL_FAT && !(swallow_effects & OVERFILL_FOOD))
		swallow_effects |= OVERFILL_FOOD
		eater.force_down_food()
	if(drink_added > 0 && drink_before_swallow >= HYDRATION_LEVEL_WATER_LOGGED && !(swallow_effects & OVERFILL_DRINK))
		swallow_effects |= OVERFILL_DRINK
		eater.force_down_drink()
	else if(drink_added > 0 && drink_now >= HYDRATION_LEVEL_WATER_LOGGED && !(swallow_effects & (OVERFILL_DRINK|OVERFILL_DRINK_WARNED)))
		swallow_effects |= OVERFILL_DRINK_WARNED
		to_chat(eater, span_notice("I have drunk my fill. Any more will slosh in my belly and slow me down."))
	eater.update_overfull_state()

/// Food eaten while already full.
/mob/living/carbon/proc/force_down_food()
	if(dna?.species?.enjoys_overeating)
		return
	apply_status_effect(/datum/status_effect/debuff/overstuffed)
	to_chat(src, span_warning("I'm too full. The food sits heavy in my belly and slows me down."))

/// Drink swallowed while already full.
/mob/living/carbon/proc/force_down_drink()
	apply_status_effect(/datum/status_effect/debuff/waterlogged)
	to_chat(src, span_warning("I'm too full of drink. My belly sloshes and slows me down."))

/// Throws up everything in the stomach; food and drink drop back to full.
/mob/living/carbon/proc/overfill_vomit()
	to_chat(src, span_warning("My belly is too full. I can't keep it down!"))
	for(var/obj/item/organ/stomach/stomach as anything in getorganslotlist(ORGAN_SLOT_STOMACH))
		stomach.vomited_at = world.time
		stomach.reagents?.clear_reagents()
	// Positional: the human override of vomit() lacks the force argument name.
	vomit(0, FALSE, FALSE, 0, TRUE, FALSE, FALSE, TRUE)
	set_nutrition(min(nutrition, NUTRITION_LEVEL_FAT))
	set_hydration(min(hydration, HYDRATION_LEVEL_WATER_LOGGED))
	Stun(OVERFILL_VOMIT_STUN)
	update_overfull_state()

/// Past full: running tires faster and belly hits can make you vomit, except for species that enjoy a full belly.
/mob/living/carbon/proc/update_overfull_state(overfill = get_overfill())
	if(overfill > 0 && stat != DEAD && !HAS_TRAIT(src, TRAIT_NOHUNGER) && !dna?.species?.enjoys_overeating)
		apply_status_effect(/datum/status_effect/overfull)
	else
		remove_status_effect(/datum/status_effect/overfull)

/// Full alert, the overfull state and the well fed mood, refreshed each digestion tick.
/mob/living/carbon/proc/update_fullness_status()
	if(get_projected_nutrition() >= NUTRITION_LEVEL_FAT)
		throw_alert("full", /atom/movable/screen/alert/fat)
	else
		clear_alert("full")
	update_overfull_state()
	var/well_fed = nutrition >= NUTRITION_LEVEL_WELL_FED
	if(well_fed != !!has_stress_type(/datum/stress_event/wellfed))
		if(well_fed)
			add_stress(/datum/stress_event/wellfed)
		else
			remove_stress(/datum/stress_event/wellfed)

/// Lines about a full belly for examining oneself.
/mob/living/carbon/proc/get_fullness_examine()
	. = list()
	if(get_projected_nutrition() >= NUTRITION_LEVEL_FAT)
		. += span_notice("I am full. More food will slow me down.")
	if(get_projected_hydration() >= HYDRATION_LEVEL_WATER_LOGGED)
		. += span_notice("I have drunk my fill. More drink will slow me down.")

/// Hidden state while past full: running steps cost extra fatigue, blunt belly hits roll to vomit.
/datum/status_effect/overfull
	id = "overfull"
	alert_type = null
	tick_interval = STATUS_EFFECT_NO_TICK
	duration = -1
	/// The last blunt blow that rolled, so a kick's own damage and kick signal roll once.
	var/datum/weakref/last_blow_by
	var/last_blow_time = -1

/datum/status_effect/overfull/on_apply()
	. = ..()
	if(!iscarbon(owner))
		return FALSE
	RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))
	RegisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_damaged))
	RegisterSignal(owner, COMSIG_MOB_KICKED, PROC_REF(on_kicked))

/datum/status_effect/overfull/on_remove()
	UnregisterSignal(owner, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_APPLY_DAMAGE, COMSIG_MOB_KICKED))
	return ..()

/datum/status_effect/overfull/proc/on_moved(datum/source, atom/old_loc, movement_dir, forced)
	SIGNAL_HANDLER
	if(forced || owner.m_intent != MOVE_INTENT_RUN || owner.buckled || !isturf(owner.loc) || !isturf(old_loc))
		return
	var/mob/living/carbon/belly = owner
	var/overfill = belly.get_overfill()
	if(overfill <= 0)
		return
	belly.adjust_stamina(OVERFILL_RUN_STAMINA_MIN + (OVERFILL_RUN_STAMINA_MAX - OVERFILL_RUN_STAMINA_MIN) * min(overfill, 1))

/// Punches and blunt weapons: the attacker's intent tells the blow's kind.
/datum/status_effect/overfull/proc/on_damaged(datum/source, damage, damagetype, def_zone)
	SIGNAL_HANDLER
	if(damage <= 0 || damagetype != BRUTE || !is_belly_zone(def_zone))
		return
	var/mob/living/attacker = owner.get_damage_attack_context()
	if(!istype(attacker) || attacker == owner || !owner.Adjacent(attacker))
		return
	var/datum/intent/blow = attacker.used_intent
	if(!istype(blow) || !(blow.blade_class in list(BCLASS_BLUNT, BCLASS_SMASH, BCLASS_PUNCH)))
		return
	last_blow_by = WEAKREF(attacker)
	last_blow_time = world.time
	roll_hit_vomit()

/datum/status_effect/overfull/proc/on_kicked(datum/source, mob/living/kicker, selzone, damage_blocked)
	SIGNAL_HANDLER
	if(last_blow_time == world.time && last_blow_by == WEAKREF(kicker))
		return
	if(is_belly_zone(selzone))
		roll_hit_vomit()

/datum/status_effect/overfull/proc/is_belly_zone(zone)
	if(isbodypart(zone))
		var/obj/item/bodypart/part = zone
		zone = part.body_zone
	return istext(zone) && check_zone(zone) == BODY_ZONE_CHEST

/// Vomit chance grows from just past full to the block level, then stays.
/datum/status_effect/overfull/proc/roll_hit_vomit()
	var/mob/living/carbon/belly = owner
	var/overfill = belly.get_overfill()
	if(overfill <= 0)
		return
	var/chance = OVERFILL_HIT_VOMIT_MIN + (OVERFILL_HIT_VOMIT_MAX - OVERFILL_HIT_VOMIT_MIN) * min(overfill, 1)
	if(prob(chance))
		INVOKE_ASYNC(belly, TYPE_PROC_REF(/mob/living/carbon, overfill_vomit))

/datum/status_effect/debuff/overstuffed
	id = "overstuffed"
	tick_interval = STATUS_EFFECT_NO_TICK
	duration = OVERFILL_DEBUFF_TIME
	alert_type = /atom/movable/screen/alert/status_effect/debuff/overstuffed
	effectedstats = list(STAT_SPEED = -1)

/atom/movable/screen/alert/status_effect/debuff/overstuffed
	name = "Stuffed"
	desc = "I ate past full. My belly is heavy and I move slower. Running tires me faster, and a blow to the belly may make me vomit."

/datum/status_effect/debuff/waterlogged
	id = "waterlogged"
	tick_interval = STATUS_EFFECT_NO_TICK
	duration = OVERFILL_DEBUFF_TIME
	alert_type = /atom/movable/screen/alert/status_effect/debuff/waterlogged
	effectedstats = list(STAT_SPEED = -1)

/atom/movable/screen/alert/status_effect/debuff/waterlogged
	name = "Waterlogged"
	desc = "I drank past full. My belly sloshes and I move slower. Running tires me faster, and a blow to the belly may make me vomit."

#undef OVERFILL_FOOD_BLOCK
#undef OVERFILL_FORCED_LIMIT
#undef OVERFILL_DEBUFF_TIME
#undef OVERFILL_VOMIT_STUN
#undef OVERFILL_RUN_STAMINA_MIN
#undef OVERFILL_RUN_STAMINA_MAX
#undef OVERFILL_HIT_VOMIT_MIN
#undef OVERFILL_HIT_VOMIT_MAX
#undef OVERFILL_FOOD
#undef OVERFILL_DRINK
#undef OVERFILL_DRINK_WARNED
