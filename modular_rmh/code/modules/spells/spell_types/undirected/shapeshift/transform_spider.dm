/datum/action/cooldown/spell/undirected/shapeshift/spider
	name = "Spider Form"
	desc = "Transform into a spider. Damage is not inherited between forms!"

	attunements = list(
		/datum/attunement/dark = 0.4,
		/datum/attunement/polymorph = 0.5,
		/datum/attunement/aeromancy = 0.3,
	)

	charge_required = FALSE
	cooldown_time = 50 SECONDS

	possible_shapes = list(/mob/living/simple_animal/hostile/retaliate/spider)
	die_with_shapeshifted_form = FALSE
	convert_damage = FALSE

/datum/action/cooldown/spell/undirected/shapeshift/spider/do_shapeshift(mob/living/caster)
	. = ..()
	if(!.)
		return
	var/mob/living/new_shape = .
	// Druid forms never get hungry, so they also leave no droppings.
	qdel(new_shape.GetComponent(/datum/component/generic_mob_hunger))
	// The spider form still spins a web now and then, on its own timer.
	var/mob/living/simple_animal/spider_form = new_shape
	if(istype(spider_form))
		spider_form.drops_without_meals = TRUE
	new_shape.adjust_stat_modifier("[REF(src)]", STATKEY_SPD, 15 - GET_MOB_ATTRIBUTE_VALUE(new_shape, STAT_SPEED))
