/// Grades of flying broom, from the plainest up. Each better ointment lifts a broom by one.
#define BROOM_GRADE_WITCH 1
#define BROOM_GRADE_GALE 2
#define BROOM_GRADE_TEMPEST 3
/// Ointment that covers a whole broom.
#define BROOM_OINTMENT_NEEDED 25

/// Flying ointment turns a plain broom into one that flies.
/obj/item/broom/attackby(obj/item/I, mob/living/user, list/modifiers)
	if(type != /obj/item/broom || !I.reagents?.has_reagent(/datum/reagent/flying_ointment) || !I.is_drainable())
		return ..()
	if(!can_take_ointment(I))
		to_chat(user, span_warning("There is not enough ointment here to cover a whole broom."))
		return TRUE
	user.visible_message(span_notice("[user] starts to rub ointment into [src]."), span_notice("I start to rub the ointment into [src]."))
	if(!do_after(user, 5 SECONDS, src) || !can_take_ointment(I))
		return TRUE
	I.reagents.remove_reagent(/datum/reagent/flying_ointment, BROOM_OINTMENT_NEEDED)
	var/mob/living/holder = isliving(loc) ? loc : null
	var/obj/item/broom/flying/enchanted = new(drop_location())
	user.visible_message(span_notice("[src] twitches and rises by itself."), span_notice("[src] twitches and rises to meet my hand."))
	qdel(src)
	holder?.put_in_hands(enchanted)
	return TRUE

/obj/item/broom/proc/can_take_ointment(obj/item/container, ointment = /datum/reagent/flying_ointment)
	return !QDELETED(src) && !QDELETED(container) && container.reagents?.has_reagent(ointment, BROOM_OINTMENT_NEEDED)

/datum/reagent/flying_ointment
	name = "Flying Ointment"
	description = "A greasy salve that forgets which way is down. Rubbed into a broom, it teaches the broom to fly."
	reagent_state = LIQUID
	color = "#8f7fc4"
	taste_description = "soot and cold wind"
	scent_description = "soot and crushed herbs"
	metabolization_rate = REAGENTS_METABOLISM
	price_per_unit = 3

/datum/alch_cauldron_recipe/flying_ointment
	recipe_name = "Flying Ointment"
	smells_like = "soot and crushed herbs"
	output_reagents = list(/datum/reagent/flying_ointment = 25)
	required_essences = list(
		/datum/thaumaturgical_essence/air = 18,
		/datum/thaumaturgical_essence/motion = 9,
		/datum/thaumaturgical_essence/magic = 12,
	)

/obj/item/broom/flying
	var/grade = BROOM_GRADE_WITCH

/obj/item/broom/flying/gale
	name = "gale broom"
	grade = BROOM_GRADE_GALE

/obj/item/broom/flying/tempest
	name = "tempest broom"
	grade = BROOM_GRADE_TEMPEST

/// Sets how fast the broom flies and how much power it holds. A dyed or renamed broom keeps its looks.
/obj/item/broom/flying/proc/set_grade(new_grade)
	var/static/list/names = list("witch's broom", "gale broom", "tempest broom")
	var/static/list/tints = list("#c8b8e8", "#a9cdee", "#8fa0f0")
	var/static/list/charges = list(100, 150, 200)
	var/static/list/speeds = list(0.5, 0.65, 0.8)
	if(name == names[grade])
		name = names[new_grade]
	var/current_tint = LAZYACCESS(atom_colours, FIXED_COLOUR_PRIORITY)
	if(!current_tint || current_tint == tints[grade])
		add_atom_colour(tints[new_grade], FIXED_COLOUR_PRIORITY)
	grade = new_grade
	max_charge = charges[new_grade]
	speed_bonus = speeds[new_grade]

/// Rubs in a stronger ointment. FALSE when the container holds none.
/obj/item/broom/flying/proc/try_upgrade(obj/item/container, mob/living/user)
	var/static/list/ointments = list(
		/datum/reagent/flying_ointment/gale = BROOM_GRADE_GALE,
		/datum/reagent/flying_ointment/tempest = BROOM_GRADE_TEMPEST,
	)
	if(!container.reagents || !container.is_drainable())
		return FALSE
	for(var/ointment in ointments)
		if(!container.reagents.has_reagent(ointment))
			continue
		. = TRUE
		var/new_grade = ointments[ointment]
		if(get_ride())
			to_chat(user, span_warning("Not while someone is riding [src]."))
		else if(grade >= new_grade)
			to_chat(user, span_warning("This ointment has nothing left to teach [src]."))
		else if(grade < new_grade - 1)
			to_chat(user, span_warning("The ointment beads and runs off. It is too wild for [src], which needs a gentler one first."))
		else if(can_take_ointment(container, ointment))
			user.visible_message(span_notice("[user] starts to rub ointment into [src]."), span_notice("I start to rub the ointment into [src]."))
			if(!do_after(user, 5 SECONDS, src) || get_ride() || !can_take_ointment(container, ointment))
				return
			recount_charge()
			container.reagents.remove_reagent(ointment, BROOM_OINTMENT_NEEDED)
			set_grade(new_grade)
			user.visible_message(span_notice("[src] bucks and whistles as the ointment sinks in."), span_notice("[src] bucks in my hands and whistles as the ointment sinks in. It is a [name] now."))
		else
			to_chat(user, span_warning("There is not enough ointment here to cover a whole broom."))
		return
	return FALSE

/datum/reagent/flying_ointment/gale
	name = "Gale Ointment"
	description = "A salve that never lies flat in its jar. It teaches a flying broom to fly faster and farther."
	color = "#7fb0dc"
	taste_description = "cold rain and tin"
	scent_description = "rain on hot stone"
	price_per_unit = 6

/datum/reagent/flying_ointment/tempest
	name = "Tempest Ointment"
	description = "A dark salve that crackles when stirred. Only a broom used to the gale can bear it."
	color = "#4f5fc8"
	taste_description = "lightning"
	scent_description = "a storm about to break"
	price_per_unit = 12

/datum/alch_cauldron_recipe/gale_ointment
	recipe_name = "Gale Ointment"
	smells_like = "rain on hot stone"
	output_reagents = list(/datum/reagent/flying_ointment/gale = 25)
	required_essences = list(
		/datum/thaumaturgical_essence/air = 24,
		/datum/thaumaturgical_essence/motion = 15,
		/datum/thaumaturgical_essence/magic = 15,
		/datum/thaumaturgical_essence/energia = 9,
	)
	skill_required = SKILL_RANK_JOURNEYMAN

/datum/alch_cauldron_recipe/tempest_ointment
	recipe_name = "Tempest Ointment"
	smells_like = "a storm about to break"
	output_reagents = list(/datum/reagent/flying_ointment/tempest = 25)
	required_essences = list(
		/datum/thaumaturgical_essence/air = 27,
		/datum/thaumaturgical_essence/motion = 21,
		/datum/thaumaturgical_essence/magic = 18,
		/datum/thaumaturgical_essence/energia = 18,
		/datum/thaumaturgical_essence/chaos = 9,
	)
	skill_required = SKILL_RANK_EXPERT

#undef BROOM_GRADE_WITCH
#undef BROOM_GRADE_GALE
#undef BROOM_GRADE_TEMPEST
#undef BROOM_OINTMENT_NEEDED
