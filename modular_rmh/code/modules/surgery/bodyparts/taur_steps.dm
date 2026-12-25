// The attached body decides the gait, independently of the rider and the species.
#define TAUR_STEP_HOOF "hoof"
#define TAUR_STEP_SLITHER "slither"
#define TAUR_STEP_WET "wet"
#define TAUR_STEP_CHITIN "chitin"
#define TAUR_STEP_HEAVY "heavy"
#define TAUR_STEP_PAW "paw"

/obj/item/bodypart/taur
	var/step_profile
	/// Only a sound resource is retained, never the wearer.
	var/tmp/last_taur_step

/obj/item/bodypart/taur/horse
	step_profile = TAUR_STEP_HOOF

/obj/item/bodypart/taur/equine
	step_profile = TAUR_STEP_HOOF

/obj/item/bodypart/taur/deer
	step_profile = TAUR_STEP_HOOF

/obj/item/bodypart/taur/jdeer
	step_profile = TAUR_STEP_HOOF

/obj/item/bodypart/taur/cow
	step_profile = TAUR_STEP_HOOF

/obj/item/bodypart/taur/goat
	step_profile = TAUR_STEP_HOOF

/obj/item/bodypart/taur/satyr
	step_profile = TAUR_STEP_HOOF

/obj/item/bodypart/taur/lamia
	step_profile = TAUR_STEP_SLITHER

/obj/item/bodypart/taur/lamiastriped
	step_profile = TAUR_STEP_SLITHER

/obj/item/bodypart/taur/fatlamia
	step_profile = TAUR_STEP_SLITHER

/obj/item/bodypart/taur/altnagatailmaw
	step_profile = TAUR_STEP_SLITHER

/obj/item/bodypart/taur/fatnaga
	step_profile = TAUR_STEP_SLITHER

/obj/item/bodypart/taur/mermaid
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/orca
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/tentacle
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/tent
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/slug
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/sloog
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/frog
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/alraune
	step_profile = TAUR_STEP_WET

/obj/item/bodypart/taur/spider
	step_profile = TAUR_STEP_CHITIN

/obj/item/bodypart/taur/arachne
	step_profile = TAUR_STEP_CHITIN

/obj/item/bodypart/taur/centipede
	step_profile = TAUR_STEP_CHITIN

/obj/item/bodypart/taur/ant
	step_profile = TAUR_STEP_CHITIN

/obj/item/bodypart/taur/wasp
	step_profile = TAUR_STEP_CHITIN

/obj/item/bodypart/taur/insect
	step_profile = TAUR_STEP_CHITIN

/obj/item/bodypart/taur/dragon
	step_profile = TAUR_STEP_HEAVY

/obj/item/bodypart/taur/drake
	step_profile = TAUR_STEP_HEAVY

/obj/item/bodypart/taur/noodle
	step_profile = TAUR_STEP_HEAVY

/obj/item/bodypart/taur/mammoth
	step_profile = TAUR_STEP_HEAVY

/obj/item/bodypart/taur/lizard
	step_profile = TAUR_STEP_HEAVY

/obj/item/bodypart/taur/otie
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/canine
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/venard
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/redpanda
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/rat
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/skunk
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/kitsune
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/feline
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/snep
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/tiger
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/biglegs
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/biglegsstanced
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/bunny
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/wolf
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/fatwolf
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/fatfeline
	step_profile = TAUR_STEP_PAW

/obj/item/bodypart/taur/proc/has_hooves()
	return step_profile == TAUR_STEP_HOOF

/obj/item/bodypart/taur/set_owner(mob/living/carbon/new_owner)
	var/mob/living/carbon/previous = owner
	. = ..()
	if(previous == owner)
		return
	if(previous)
		UnregisterSignal(previous, COMSIG_MOB_PLAY_PREPARED_STEP)
		REMOVE_TRAIT(previous, TRAIT_TAUR_CARRIER, BODY_ZONE_TAUR)
		refresh_passenger_load(previous)
	last_taur_step = null
	if(!ishuman(owner))
		return
	ADD_TRAIT(owner, TRAIT_TAUR_CARRIER, BODY_ZONE_TAUR)
	refresh_passenger_load(owner)
	if(step_profile)
		RegisterSignal(owner, COMSIG_MOB_PLAY_PREPARED_STEP, PROC_REF(play_taur_step))

/// A body can change while someone is already being carried.
/obj/item/bodypart/taur/proc/refresh_passenger_load(mob/living/carbon/carrier)
	if(QDELETED(carrier))
		return
	if(length(carrier.buckled_mobs) && HAS_TRAIT(carrier, TRAIT_TAUR_CARRIER))
		carrier.remove_movespeed_modifier(MOVESPEED_ID_HUMAN_CARRYING)
	if(length(carrier.buckled_mobs) || ismobholder(carrier.head) || carrier.is_holding_item_of_type(/obj/item/mob_holder))
		carrier.update_carry_weight()

/// Use the turf's original splash in water and mud, including terrain overrides.
/obj/item/bodypart/taur/proc/step_samples(mob/living/carbon/human/wearer, surface)
	if(surface in list(FOOTSTEP_WATER, FOOTSTEP_MUD, FOOTSTEP_SHALLOW, FOOTSTEP_LAVA))
		return GLOB.footstep[surface]
	switch(step_profile)
		if(TAUR_STEP_HOOF)
			if(istype(wearer.shoes, /obj/item/clothing/shoes/horseshoes))
				// Bad-Drakian has no dedicated shoe strike. Use its hard heel clicks.
				var/static/list/shod = list(list('modular_rmh/sound/foley/taur/highheel1.ogg', 'modular_rmh/sound/foley/taur/highheel2.ogg', 'modular_rmh/sound/foley/taur/highheel3.ogg', 'modular_rmh/sound/foley/taur/highheel4.ogg'), 52, 1)
				return shod
			if(wearer.m_intent == MOVE_INTENT_RUN)
				var/static/list/gallop = list(list('sound/foley/footsteps/hoof/horserun (1).ogg', 'sound/foley/footsteps/hoof/horserun (2).ogg', 'sound/foley/footsteps/hoof/horserun (3).ogg'), 48, 0)
				return gallop
			var/static/list/walk = list(list('sound/foley/footsteps/hoof/horsewalk (1).ogg', 'sound/foley/footsteps/hoof/horsewalk (2).ogg', 'sound/foley/footsteps/hoof/horsewalk (3).ogg'), 45, 0)
			return walk
		if(TAUR_STEP_PAW)
			return GLOB.barefootstep[FOOTSTEP_SOFT_BAREFOOT]
		if(TAUR_STEP_HEAVY)
			return GLOB.heavyfootstep[FOOTSTEP_GENERIC_HEAVY]
		if(TAUR_STEP_SLITHER)
			var/static/list/scales = list(list('modular_rmh/sound/foley/taur/lamia_slither (1).ogg', 'modular_rmh/sound/foley/taur/lamia_slither (2).ogg', 'modular_rmh/sound/foley/taur/lamia_slither (3).ogg'), 30, -1)
			return scales
		if(TAUR_STEP_WET)
			var/static/list/wet
			if(!wet)
				wet = list(GLOB.footstep[FOOTSTEP_SHALLOW][1], 32, 0)
			return wet
		if(TAUR_STEP_CHITIN)
			var/static/list/chitin = list(list('modular_rmh/sound/foley/taur/woodarmor (1).ogg', 'modular_rmh/sound/foley/taur/woodarmor (2).ogg', 'modular_rmh/sound/foley/taur/woodarmor (3).ogg'), 36, 0)
			return chitin

/// Called after the regular footstep element checks cadence, posture, stealth and buckling.
/obj/item/bodypart/taur/proc/play_taur_step(mob/living/carbon/human/source, list/steps)
	SIGNAL_HANDLER
	if(source != owner || !isturf(source.loc) || istype(source.loc, /turf/open/openspace) || (source.movement_type & FLOATING))
		return COMPONENT_HANDLED_FOOTSTEP
	var/surface = steps[FOOTSTEP_MOB_SHOE]
	if(!surface)
		return NONE
	var/list/sample = step_samples(source, surface)
	if(!sample)
		return NONE
	var/list/choices = sample[1]
	var/previous = choices.Find(last_taur_step)
	var/index = rand(1, length(choices) - (previous && length(choices) > 1))
	if(previous && index >= previous && length(choices) > 1)
		index++
	last_taur_step = choices[index]
	var/volume = min(sample[2], 55)
	var/range_bonus = sample[3]
	if(surface == FOOTSTEP_CARPET)
		volume *= 0.35
	else if(surface in list(FOOTSTEP_GRASS, FOOTSTEP_SAND))
		volume *= 0.65
	if(source.m_intent == MOVE_INTENT_RUN)
		volume *= 1.15
	var/light_step = HAS_TRAIT(source, TRAIT_LIGHT_STEP)
	if(light_step)
		volume *= 0.6
		range_bonus -= 2
	var/list/listeners = playsound(source.loc, last_taur_step, volume, TRUE, range_bonus - 6, falloff_distance = 1)
	if(length(listeners) && !source.rogue_sneaking && !light_step)
		play_fov_effect(source, 5, "footstep", source.dir, ignore_self = TRUE, override_list = listeners)
	return COMPONENT_HANDLED_FOOTSTEP

#undef TAUR_STEP_HOOF
#undef TAUR_STEP_SLITHER
#undef TAUR_STEP_WET
#undef TAUR_STEP_CHITIN
#undef TAUR_STEP_HEAVY
#undef TAUR_STEP_PAW
