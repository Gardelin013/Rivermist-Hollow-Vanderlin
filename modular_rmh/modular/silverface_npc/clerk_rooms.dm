// A shop may span multiple floors. Doors and stairs connect rooms, even when open.
// The graph describes permanent geometry. Occupants and locks are checked live.
#define SILVERFACE_LAYOUT_LIMIT 512
#define SILVERFACE_SCAN_BATCH 20
#define SILVERFACE_ROUTE_BATCH 48
#define SILVERFACE_ROUTE_LIMIT 24

/datum/silverface_layout
	var/turf/anchor
	var/area/shop
	var/area/quarters
	var/users = 0
	var/revision = 0
	var/ready = FALSE
	var/building = FALSE
	var/rebuild_after = 0
	/// Turf -> neighbouring floors, including verified stair transitions.
	var/list/links = list()
	var/list/rooms = list()
	var/list/portals = list()
	/// Walls across a single edge, e.g. the rails beside the guild stairs.
	var/list/blocked_edges = list()
	var/list/landings = list()
	var/list/fixtures = list()
	/// Indoor stops grouped by level. Each tile stores its window direction, or zero.
	var/list/walk_floors = list()
	var/list/routes = list()
	var/list/watched = list()
	/// Reservations are weak in both directions. A moving NPC never owns the furniture.
	var/list/claims = list()

/datum/silverface_layout/New(turf/origin, area/rest_room)
	. = ..()
	anchor = origin
	shop = get_area(origin)
	quarters = rest_room

/datum/silverface_layout/proc/accepts(turf/tile)
	if(!tile)
		return FALSE
	var/area/room = get_area(tile)
	if(room == shop || (quarters && room == quarters) || landings[tile])
		return TRUE
	return istype(shop, /area/indoors/town/rmh/merchant) && istype(room, /area/under/town/rmh/basement/merchant)

/// The guild has a short roof walkway between two doors, one tile out of alignment.
/// Only admit the strip between those doors. Other rooftop tiles are outside the shop.
/datum/silverface_layout/proc/find_landing(turf/doorstep, direction)
	if(!istype(shop, /area/indoors/town/rmh/merchant) || get_area(doorstep) != shop)
		return
	var/turf/ahead = doorstep
	for(var/gap in 1 to 5)
		ahead = get_step(ahead, direction)
		if(!istype(get_area(ahead), /area/outdoors/town/rmh/roofs))
			return
		var/turf/far_side = get_step(ahead, direction)
		for(var/turf/other as anything in list(far_side, get_step(far_side, turn(direction, 90)), get_step(far_side, turn(direction, -90))))
			if(!other || get_area(other) != shop || !(locate(/obj/structure/door) in other))
				continue
			for(var/turf/tile as anything in block(get_step(doorstep, direction), get_step(other, REVERSE_DIR(direction))))
				if(istype(get_area(tile), /area/outdoors/town/rmh/roofs))
					landings[tile] = TRUE
			return

/datum/silverface_layout/proc/invalidate()
	revision++
	ready = FALSE
	routes.Cut()
	walk_floors.Cut()
	rebuild_after = world.time + 0.5 SECONDS

/datum/silverface_layout/proc/on_structure_change(turf/source, atom/movable/changed)
	SIGNAL_HANDLER
	if(istype(changed, /obj/structure))
		invalidate()

/datum/silverface_layout/proc/on_turf_change(turf/source)
	SIGNAL_HANDLER
	invalidate()

/// Observe the boundary too, so removing a wall can expose a previously separate room.
/datum/silverface_layout/proc/inspect_tile(turf/tile)
	if(!watched[tile])
		watched[tile] = TRUE
		RegisterSignal(tile, COMSIG_TURF_CHANGE, PROC_REF(on_turf_change), override = TRUE)
		RegisterSignal(tile, list(COMSIG_ATOM_ENTERED, COMSIG_TURF_EXITED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON), PROC_REF(on_structure_change), override = TRUE)
	if(tile.density || isopenspace(tile))
		return FALSE
	var/blocked = FALSE
	for(var/obj/structure/fixture in tile)
		if(QDELETED(fixture))
			continue
		if(istype(fixture, /obj/structure/door) || istype(fixture, /obj/structure/stairs))
			portals[tile] = WEAKREF(fixture)
			continue
		if(istype(fixture, /obj/structure/fluff/railing))
			if(fixture.density && (fixture.dir in GLOB.cardinals))
				blocked_edges[tile] |= fixture.dir
			continue
		if(fixture.density)
			blocked = TRUE
		if(istype(fixture, /obj/structure/bed) || istype(fixture, /obj/structure/chair) || istype(fixture, /obj/structure/window) || istype(fixture, /obj/structure/rack) || istype(fixture, /obj/structure/bookcase) || istype(fixture, /obj/structure/closet/crate/chest/shippingcrate) || istype(fixture, /obj/structure/fake_machine/merchantvend))
			fixtures += WEAKREF(fixture)
	return !blocked

/// A single builder services every clerk sharing this shop. Never sleep inside Life().
/datum/silverface_layout/proc/prepare()
	set waitfor = FALSE
	if(ready || building || !anchor || world.time < rebuild_after)
		return
	building = TRUE
	var/version = revision
	links.Cut()
	rooms.Cut()
	portals.Cut()
	blocked_edges.Cut()
	landings.Cut()
	walk_floors.Cut()
	fixtures.Cut()
	var/list/pending = list(anchor)
	var/list/seen = list()
	seen[anchor] = TRUE
	inspect_tile(anchor)
	links[anchor] = list()
	var/index = 1
	while(index <= length(pending))
		if(QDELETED(src) || version != revision)
			building = FALSE
			return
		var/turf/current = pending[index]
		var/list/exits = links[current]
		var/datum/weakref/portal = portals[current]
		var/obj/structure/connector = portal?.resolve()
		var/obj/structure/stairs/stairs = istype(connector, /obj/structure/stairs) ? connector : null
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = stairs ? stairs.get_transit_destination(direction) : get_step(current, direction)
			if(!neighbor || (neighbor.z == current.z && (blocked_edges[current] & direction)))
				continue
			if(!accepts(neighbor))
				if(!istype(connector, /obj/structure/door) || !istype(get_area(neighbor), /area/outdoors/town/rmh/roofs))
					continue
				find_landing(current, direction)
				if(!landings[neighbor])
					continue
			if(isnull(seen[neighbor]))
				seen[neighbor] = inspect_tile(neighbor)
			if(!seen[neighbor] || (neighbor.z == current.z && (blocked_edges[neighbor] & REVERSE_DIR(direction))))
				continue
			// Discover a floor only from a passable side of its railing.
			if(!links[neighbor])
				if(length(pending) >= SILVERFACE_LAYOUT_LIMIT)
					continue
				links[neighbor] = list()
				pending += neighbor
			exits += neighbor
		if(!(index % SILVERFACE_SCAN_BATCH) || world.tick_usage > 75)
			sleep(world.tick_lag)
		index++

	// Partition connected floor tiles. A portal itself is never an idle destination.
	if(QDELETED(src) || version != revision)
		building = FALSE
		return
	var/room_id = 0
	var/processed = 0
	for(var/turf/seed as anything in pending)
		if(rooms[seed] || portals[seed])
			continue
		room_id++
		rooms[seed] = room_id
		var/list/flood = list(seed)
		var/head = 1
		while(head <= length(flood))
			var/turf/current = flood[head++]
			if(get_area(current) == shop && !landings[current] && !(locate(/obj/structure/bed) in current))
				var/list/stops = walk_floors["[current.z]"]
				if(!stops)
					stops = list()
					walk_floors["[current.z]"] = stops
				stops[current] = 0
				for(var/direction in GLOB.cardinals)
					var/obj/structure/window/pane = locate(/obj/structure/window) in get_step(current, direction)
					// The meeting room also has decorative panes offset onto a solid wall.
					if(!pane || pane.opacity || (!pane.density && !istype(pane, /obj/structure/window/openclose)))
						continue
					stops[current] = direction
					break
			for(var/turf/neighbor as anything in links[current])
				if(rooms[neighbor] || portals[neighbor])
					continue
				rooms[neighbor] = room_id
				flood += neighbor
			processed++
			if(!(processed % SILVERFACE_ROUTE_BATCH))
				sleep(world.tick_lag)
				if(QDELETED(src) || version != revision)
					building = FALSE
					return
	// A wall may have isolated part of the previous survey.
	for(var/turf/old_tile as anything in watched - seen)
		UnregisterSignal(old_tile, list(COMSIG_TURF_CHANGE, COMSIG_ATOM_ENTERED, COMSIG_TURF_EXITED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON))
		watched -= old_tile
	ready = version == revision
	building = FALSE

/datum/silverface_layout/proc/same_room(turf/first, turf/second)
	return ready && rooms[first] && rooms[first] == rooms[second]

/datum/silverface_layout/proc/accessible_fixture(turf/tile, turf/room_anchor)
	if(!ready || !tile)
		return FALSE
	if(links[tile] && (!room_anchor || same_room(room_anchor, tile)))
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(tile, direction)
		if(links[neighbor] && (!room_anchor || same_room(room_anchor, neighbor)))
			return TRUE
	return FALSE

/// Bounded breadth-first search over the shared graph. Only the first request for
/// each pair of endpoints pays for the search. Blocked-step detours are private.
/datum/silverface_layout/proc/route(mob/living/simple_animal/silverface_merchant/clerk, turf/origin, turf/goal, tolerance, turf/exclude, generation)
	if(!ready || !links[origin])
		return null
	if(!links[goal] && (!tolerance || !accessible_fixture(goal)))
		return null
	var/key = "[REF(origin)]-[REF(goal)]-[tolerance]"
	var/list/cached = routes[key]
	if(!exclude && cached)
		// A changed lock does not alter the room boundaries.
		for(var/turf/tile as anything in cached)
			var/datum/weakref/portal = portals[tile]
			var/obj/structure/door/door = portal?.resolve()
			if(istype(door) && !door.door_opened && !clerk.can_open_shop_door(door))
				routes -= key
				cached = null
				break
		if(cached)
			return cached.Copy()
	var/version = revision
	var/list/frontier = list(origin)
	var/list/parent = list()
	parent[origin] = origin
	var/index = 1
	while(index <= length(frontier))
		var/turf/current = frontier[index]
		if(current.z == goal.z && abs(current.x - goal.x) + abs(current.y - goal.y) <= tolerance)
			var/list/path = list(current)
			while(current != origin)
				current = parent[current]
				path += current
			for(var/i in 1 to round(length(path) / 2))
				path.Swap(i, length(path) - i + 1)
			if(!exclude)
				if(length(routes) >= SILVERFACE_ROUTE_LIMIT)
					routes.Cut(1, 2)
				routes[key] = path.Copy()
			return path
		for(var/turf/neighbor as anything in links[current])
			if(parent[neighbor] || neighbor == exclude)
				continue
			var/datum/weakref/portal = portals[neighbor]
			var/obj/structure/door/door = portal?.resolve()
			if(istype(door) && !door.door_opened && !clerk.can_open_shop_door(door))
				continue
			parent[neighbor] = current
			frontier += neighbor
		if(!(index % SILVERFACE_ROUTE_BATCH) || world.tick_usage > 75)
			sleep(world.tick_lag)
			if(QDELETED(src) || QDELETED(clerk) || generation != clerk.path_generation || version != revision)
				return null
		index++
	return null

/mob/living/simple_animal/silverface_merchant/proc/get_shop_layout()
	if(!counter_turf || QDELETED(src))
		return null
	var/area/quarters = rest_turf ? get_area(rest_turf) : null
	if(quarters == shop_area)
		quarters = null
	// Clerks can join an in-progress survey. Split disconnected posts once it finishes.
	if(shop_layout && (shop_layout.shop != shop_area || shop_layout.quarters != quarters || (shop_layout.ready && !shop_layout.links[counter_turf])))
		release_shop_layout()
	if(!shop_layout)
		for(var/mob/living/simple_animal/silverface_merchant/other as anything in GLOB.silverface_merchants)
			var/datum/silverface_layout/candidate = other.shop_layout
			if(!candidate || candidate.shop != shop_area || candidate.quarters != quarters)
				continue
			if(candidate.anchor == counter_turf || candidate.links[counter_turf] || (!candidate.ready && candidate.anchor.z == counter_turf.z && get_dist(candidate.anchor, counter_turf) <= SILVERFACE_STORAGE_RADIUS))
				shop_layout = candidate
				break
		if(!shop_layout)
			shop_layout = new(counter_turf, quarters)
		shop_layout.users++
	shop_layout.prepare()
	return shop_layout

/mob/living/simple_animal/silverface_merchant/proc/release_shop_layout()
	if(!shop_layout)
		return
	cancel_work_action()
	shop_layout.release(target_bed_ref, src)
	shop_layout.users--
	if(!shop_layout.users)
		qdel(shop_layout)
	shop_layout = null

#undef SILVERFACE_LAYOUT_LIMIT
#undef SILVERFACE_SCAN_BATCH
#undef SILVERFACE_ROUTE_BATCH
#undef SILVERFACE_ROUTE_LIMIT
