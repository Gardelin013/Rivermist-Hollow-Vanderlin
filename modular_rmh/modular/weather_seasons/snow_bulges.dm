/obj
	/// Whether snow buries this, shown as a snow bulge drawn over it.
	var/snow_bulged = FALSE

/// Whether snow lies on this turf, as a pile or as snowy ground.
/turf/proc/has_snow_cover()
	return !isnull(snow)

/turf/open/floor/has_snow_cover()
	return snow || rmh_snowy || istype(src, /turf/open/floor/snow)

/// Buries or uncovers the objects here to match the snow. fresh_snow is TRUE while new snow settles.
/turf/proc/update_snow_bulges(fresh_snow = FALSE)
	for(var/obj/thing in src)
		thing.update_snow_bulge(fresh_snow)

/turf/AfterChange(flags)
	..()
	update_snow_bulges()

/// Whether the snow on where buries this. fresh_snow is TRUE while new snow settles on where.
/obj/proc/is_buried_by_snow(turf/where, fresh_snow)
	return FALSE

/obj/structure/flora/grass/herb/is_buried_by_snow(turf/where, fresh_snow)
	return where.has_snow_cover()

/obj/structure/wild_plant/is_buried_by_snow(turf/where, fresh_snow)
	return where.has_snow_cover()

/// Big items are buried by falling snow, not by being dropped into it, and stay buried while the pile lasts.
/obj/item/is_buried_by_snow(turf/where, fresh_snow)
	if(!where.snow || w_class < WEIGHT_CLASS_BULKY || (item_flags & ABSTRACT))
		return FALSE
	return fresh_snow || snow_bulged

/obj/proc/update_snow_bulge(fresh_snow = FALSE)
	set_snow_bulge(isturf(loc) && !!is_buried_by_snow(loc, fresh_snow))

/obj/proc/set_snow_bulge(buried)
	if(buried == snow_bulged)
		return
	snow_bulged = buried
	if(buried)
		RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(on_snow_bulge_moved))
	else
		UnregisterSignal(src, COMSIG_MOVABLE_MOVED)
	update_appearance(UPDATE_OVERLAYS)

/// Whatever is moved comes out of the snow; a plant set down on snow is buried again.
/obj/proc/on_snow_bulge_moved(datum/source)
	SIGNAL_HANDLER
	set_snow_bulge(FALSE)
	update_snow_bulge()

/obj/update_overlays()
	. = ..()
	if(!snow_bulged)
		return
	var/static/mutable_appearance/bulge
	if(!bulge)
		bulge = mutable_appearance('modular_rmh/icons/turf/snow_bulge.dmi', "snow_bulge", appearance_flags = RESET_COLOR | RESET_TRANSFORM)
	. += bulge

/obj/examine(mob/user)
	. = ..()
	if(snow_bulged)
		. += span_notice("It is half buried in the snow.")

/obj/structure/flora/grass/herb/Initialize(mapload)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		update_snow_bulge()

/obj/structure/wild_plant/Initialize(mapload, incoming_type, incoming_spread)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		update_snow_bulge()
