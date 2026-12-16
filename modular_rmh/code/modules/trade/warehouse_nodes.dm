#define TRADE_WAREHOUSE_MAX_NODE_RANGE 8

/obj/structure/stockpile_storage/trade_warehouse
	desc = "A marker for a secured trade room. Goods remain on the floor until collected or sold."
	var/trade_warehouse_id
	var/warehouse_scope
	var/datum/rmh_trade_warehouse/warehouse
	var/list/turf/watch_turfs = list()
	var/list/turf/covered_turfs = list()
	var/geometry_timer

/obj/structure/stockpile_storage/waterdeep_banker
	parent_type = /obj/structure/stockpile_storage/trade_warehouse
	name = "Banker warehouse marker"
	warehouse_scope = "banker"
	trade_warehouse_id = "waterdeep_banker_main"

/obj/structure/stockpile_storage/waterdeep_merchant
	parent_type = /obj/structure/stockpile_storage/trade_warehouse
	name = "Merchant warehouse marker"
	warehouse_scope = "merchant"
	trade_warehouse_id = "waterdeep_merchant_main"

/obj/structure/stockpile_storage/trade_warehouse/Initialize(mapload)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	return INITIALIZE_HINT_LATELOAD

/obj/structure/stockpile_storage/trade_warehouse/LateInitialize()
	. = ..()
	warehouse = rmh_trade_warehouse(trade_warehouse_id, warehouse_scope)
	if(!warehouse)
		log_mapping("Trade warehouse marker at [AREACOORD(src)] requires a nonempty ID and a Banker or Merchant scope.")
		return
	warehouse.nodes |= src
	set_geometry_watch()
	warehouse.queue_refresh()

/obj/structure/stockpile_storage/trade_warehouse/Destroy()
	detach_trade_warehouse()
	return ..()

/obj/structure/stockpile_storage/trade_warehouse/Moved(atom/old_location, direction, forced = FALSE)
	. = ..()
	if(warehouse && old_location != loc)
		set_geometry_watch()

/obj/structure/stockpile_storage/trade_warehouse/examine(mob/user)
	. = ..()
	. += span_notice("Warehouse: [warehouse_scope]:[trade_warehouse_id]. This marker covers [length(covered_turfs)] tiles within range [storage_range].")

/obj/structure/stockpile_storage/trade_warehouse/proc/detach_trade_warehouse()
	if(geometry_timer)
		deltimer(geometry_timer)
		geometry_timer = null
	clear_geometry_watch()
	if(!warehouse)
		return
	for(var/turf/tile as anything in covered_turfs)
		warehouse.change_turf_claim(tile, -1)
	covered_turfs.Cut()
	warehouse.nodes -= src
	warehouse.queue_refresh()
	warehouse = null

/obj/structure/stockpile_storage/trade_warehouse/proc/clear_geometry_watch()
	for(var/turf/tile as anything in watch_turfs)
		UnregisterSignal(tile, list(COMSIG_TURF_CHANGE, COMSIG_ATOM_ENTERED, COMSIG_ATOM_EXITED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON))
	watch_turfs.Cut()

/obj/structure/stockpile_storage/trade_warehouse/proc/set_geometry_watch()
	clear_geometry_watch()
	var/turf/center = loc
	if(isturf(center))
		var/area/room = get_area(center)
		var/scan_range = clamp(round(storage_range), 0, TRADE_WAREHOUSE_MAX_NODE_RANGE)
		for(var/turf/tile in range(scan_range, center))
			if(tile.z != center.z || get_area(tile) != room)
				continue
			watch_turfs += tile
			RegisterSignal(tile, COMSIG_TURF_CHANGE, PROC_REF(on_turf_changed))
			RegisterSignal(tile, list(COMSIG_ATOM_ENTERED, COMSIG_ATOM_EXITED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON), PROC_REF(on_barrier_moved))
	rebuild_trade_coverage()

/obj/structure/stockpile_storage/trade_warehouse/proc/on_turf_changed(turf/source)
	SIGNAL_HANDLER
	queue_geometry_refresh()

/obj/structure/stockpile_storage/trade_warehouse/proc/on_barrier_moved(turf/source, atom/movable/moving)
	SIGNAL_HANDLER
	if(istype(moving, /obj/structure/door))
		queue_geometry_refresh()

/obj/structure/stockpile_storage/trade_warehouse/proc/queue_geometry_refresh()
	if(!geometry_timer)
		geometry_timer = addtimer(CALLBACK(src, PROC_REF(refresh_trade_geometry)), 1, TIMER_STOPPABLE)

/obj/structure/stockpile_storage/trade_warehouse/proc/refresh_trade_geometry()
	geometry_timer = null
	rebuild_trade_coverage()

/// A marker covers only tiles it can reach orthogonally in the same room and range.
/// Door tiles stop the search even while open, so normal access never expands the room.
/obj/structure/stockpile_storage/trade_warehouse/proc/rebuild_trade_coverage()
	var/list/turf/next_coverage = list()
	var/turf/center = loc
	if((center in watch_turfs) && can_cover(center))
		next_coverage += center
		for(var/index = 1, index <= length(next_coverage), index++)
			var/turf/tile = next_coverage[index]
			for(var/direction in GLOB.cardinals)
				var/turf/adjacent = get_step(tile, direction)
				if((adjacent in watch_turfs) && !(adjacent in next_coverage) && can_cover(adjacent))
					next_coverage += adjacent
	var/list/turf/old_coverage = covered_turfs
	covered_turfs = next_coverage
	for(var/turf/tile as anything in old_coverage - next_coverage)
		warehouse.change_turf_claim(tile, -1)
	for(var/turf/tile as anything in next_coverage - old_coverage)
		warehouse.change_turf_claim(tile, 1)
	warehouse.queue_refresh()

/obj/structure/stockpile_storage/trade_warehouse/proc/can_cover(turf/tile)
	return !tile.density && !isopenspace(tile) && !(locate(/obj/structure/door) in tile)

#undef TRADE_WAREHOUSE_MAX_NODE_RANGE
