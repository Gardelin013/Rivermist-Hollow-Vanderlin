/// Units of nectar a full stomach pool holds.
#define NECTAR_POOL_UNITS 60
/// A pool someone has drawn from is full again after this long.
#define NECTAR_SEEP_TIME (5 MINUTES)

/turf/open/floor/maneater_stomach
	name = "stomach lining"
	desc = "Soft, ridged flesh slick with mucus. It flexes and squeezes underfoot."
	icon = 'modular_rmh/icons/turf/maneater_stomach.dmi'
	icon_state = "floor_0_0"
	baseturfs = /turf/open/floor/maneater_stomach
	heelstep = HEELSTEP_MUD
	footstep = FOOTSTEP_MUD
	barefootstep = FOOTSTEP_MUD
	heavyfootstep = FOOTSTEP_MUD
	// The claw sound list has no mud entry.
	clawfootstep = FOOTSTEP_GRASS

/turf/open/floor/maneater_stomach/Initialize(mapload)
	. = ..()
	// Nine cuts of one seamless texture; choosing by position keeps every seam matched.
	icon_state = "floor_[x % 3]_[y % 3]"

/turf/open/floor/maneater_stomach/puddle
	name = "pool of digestive nectar"
	desc = "Warm, syrupy nectar seeps up between the folds. It smells sweet and clings to skin. Any open cup or bowl could scoop it up."
	heelstep = HEELSTEP_WATER
	footstep = FOOTSTEP_WATER
	barefootstep = FOOTSTEP_WATER
	heavyfootstep = FOOTSTEP_WATER
	clawfootstep = FOOTSTEP_WATER
	/// Which of the pool sprites this tile shows while it holds nectar.
	var/pool_state

/turf/open/floor/maneater_stomach/puddle/Initialize(mapload)
	. = ..()
	pool_state = "puddle_[rand(1, 3)]"
	create_reagents(NECTAR_POOL_UNITS, DRAINABLE | AMOUNT_VISIBLE)
	seep_nectar()

/// Fills the pool to the brim.
/turf/open/floor/maneater_stomach/puddle/proc/seep_nectar()
	reagents.add_reagent(/datum/reagent/consumable/maneater_nectar, reagents.maximum_volume - reagents.total_volume)

/turf/open/floor/maneater_stomach/puddle/on_reagent_change(changetype)
	. = ..()
	update_appearance(UPDATE_OVERLAYS)
	if(!reagents.holder_full())
		addtimer(CALLBACK(src, PROC_REF(seep_nectar)), NECTAR_SEEP_TIME, TIMER_UNIQUE)

/turf/open/floor/maneater_stomach/puddle/update_overlays()
	. = ..()
	if(reagents?.total_volume)
		. += mutable_appearance(icon, pool_state)

/turf/open/floor/maneater_stomach/puddle/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/obj/item/reagent_containers/vessel = tool
	return istype(vessel) ? vessel.try_scoop_nectar(user, src) : ..()

/turf/open/floor/maneater_stomach/puddle/get_lickable_liquids()
	return reagents?.total_volume ? reagents : ..()

/turf/closed/indestructible/maneater_stomach
	name = "stomach wall"
	desc = "A heaving wall of wet, muscular flesh. It squeezes back when pushed."
	icon = 'modular_rmh/icons/turf/maneater_stomach_wall.dmi'
	icon_state = MAP_SWITCH("stomach_wall", "stomach_wall-0")
	// The 44px sprite spills 6px of fleshy folds over each neighbouring floor.
	transform = MAP_SWITCH(TRANSLATE_MATRIX(-6, -6), matrix())
	smoothing_flags = SMOOTH_BITMASK
	baseturfs = /turf/closed/indestructible/maneater_stomach

#undef NECTAR_POOL_UNITS
#undef NECTAR_SEEP_TIME
