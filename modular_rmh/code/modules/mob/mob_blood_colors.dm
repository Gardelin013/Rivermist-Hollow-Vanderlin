// Blood colours per creature family. Chimeric organs still count these types as their parent.

/datum/blood_type/animal/tentacle
	name = "Tentacle"
	color = "#6a2c91"
	greyscale_decals = TRUE
	chimeric_as_parent = TRUE

/datum/blood_type/animal/abyssal
	name = "Abyssal"
	color = "#1f3a8a"
	greyscale_decals = TRUE
	chimeric_as_parent = TRUE

/datum/blood_type/human/triton/abyssal
	name = "Deep One"
	color = "#1f3a8a"
	greyscale_decals = TRUE
	chimeric_as_parent = TRUE

/datum/blood_type/animal/ichor
	name = "Ichor"
	color = "#9bb52a"
	greyscale_decals = TRUE
	chimeric_as_parent = TRUE

/datum/blood_type/animal/ooze
	name = "Ooze"
	color = "#3fa34d"
	greyscale_decals = TRUE
	chimeric_as_parent = TRUE

/datum/blood_type/animal/infernal
	name = "Infernal"
	color = "#d9480f"
	greyscale_decals = TRUE
	chimeric_as_parent = TRUE

/datum/blood_type/putrid
	color = "#3b2416"
	greyscale_decals = TRUE

/datum/blood_type/human/corrupted/zizombie
	color = "#3b2416"
	greyscale_decals = TRUE

/datum/blood_type/fey
	color = "#d27cff"
	greyscale_decals = TRUE

/datum/blood_type/oil
	greyscale_decals = TRUE

/mob/living/simple_animal/hostile/retaliate/tentacle
	animal_type = /datum/blood_type/animal/tentacle

/mob/living/simple_animal/hostile/kraken_tentacle
	animal_type = /datum/blood_type/animal/tentacle

/mob/living/simple_animal/hostile/retaliate/swamp_kraken
	animal_type = /datum/blood_type/animal/tentacle

/mob/living/simple_animal/hostile/dreamfiend
	animal_type = /datum/blood_type/animal/abyssal

/mob/living/simple_animal/hostile/deepone
	animal_type = /datum/blood_type/human/triton/abyssal

/mob/living/simple_animal/hostile/boss/fishboss
	animal_type = /datum/blood_type/human/triton/abyssal

/mob/living/simple_animal/hostile/retaliate/spider
	animal_type = /datum/blood_type/animal/ichor

/mob/living/simple_animal/hostile/retaliate/spider/robotic
	animal_type = /datum/blood_type/animal

/mob/living/simple_animal/hostile/retaliate/mirespider
	animal_type = /datum/blood_type/animal/ichor

/mob/living/simple_animal/hostile/mirespider_lurker
	animal_type = /datum/blood_type/animal/ichor

/mob/living/simple_animal/hostile/mirespider_paralytic
	animal_type = /datum/blood_type/animal/ichor

/mob/living/simple_animal/hostile/retaliate/bogbug
	animal_type = /datum/blood_type/animal/ichor

/mob/living/simple_animal/mothbug
	animal_type = /datum/blood_type/animal/ichor

/mob/living/simple_animal/hostile/retaliate/ooze_blob
	animal_type = /datum/blood_type/animal/ooze

/mob/living/simple_animal/hostile/retaliate/infernal
	animal_type = /datum/blood_type/animal/infernal

/mob/living/simple_animal/hostile/retaliate/wolf_undead
	animal_type = /datum/blood_type/putrid

// Elementals have no blood: no stains on the floor or on weapons.
/mob/living/simple_animal/hostile/retaliate/elemental/get_blood_dna_list()
	return null

/mob/living/simple_animal/hostile/retaliate/elemental/add_splatter_floor(turf/T)
	return

/mob/living/simple_animal/hostile/retaliate/elemental/add_drip_floor(turf/T, amt)
	return

/// Ooze bodies bleed in their own body colour.
/datum/species/ooze/get_blood_tint(mob/living/carbon/human/owner)
	var/body_color = owner?.dna?.features["mcolor"]
	if(!body_color)
		return "#00FFFF"
	if(copytext(body_color, 1, 2) == "#")
		return body_color
	return "#[body_color]"
