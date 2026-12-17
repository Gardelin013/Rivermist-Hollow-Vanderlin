/datum/action/cooldown/spell/undirected/shapeshift/smallrat
	name = "Smallrat Form"
	desc = "Transform into a smallrat. Damage is not inherited between forms. DON'T YOU FUCKING DARE TO CRAWL IN THERE!"

	attunements = list(
		/datum/attunement/dark = 0.4,
		/datum/attunement/polymorph = 0.5,
		/datum/attunement/aeromancy = 0.3,
	)

	charge_required = FALSE
	cooldown_time = 50 SECONDS

	possible_shapes = list(/mob/living/simple_animal/hostile/retaliate/smallrat)
	die_with_shapeshifted_form = FALSE
	convert_damage = FALSE

/datum/action/cooldown/spell/undirected/shapeshift/smallrat/do_shapeshift(mob/living/caster)
	. = ..()
	if(!.)
		return
	var/mob/living/new_shape = .
	// Druid forms never get hungry, so they also leave no droppings.
	qdel(new_shape.GetComponent(/datum/component/generic_mob_hunger))
	new_shape.adjust_stat_modifier("[REF(src)]", STATKEY_SPD, 15 - GET_MOB_ATTRIBUTE_VALUE(new_shape, STAT_SPEED))
