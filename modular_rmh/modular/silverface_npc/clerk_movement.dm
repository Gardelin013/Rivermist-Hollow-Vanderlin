/mob/living/simple_animal/silverface_merchant/proc/is_counter_table(obj/structure/table/T)
	if(!istype(T, /obj/structure/table) || istype(T, /obj/structure/table/wood/treestump))
		return FALSE
	return !QDELETED(T) && isturf(T.loc)

/// Only specialized shipping crates (/obj/structure/closet/crate/chest/shippingcrate) and GOLDFACE terminals.
/mob/living/simple_animal/silverface_merchant/proc/is_shop_storage(atom/A)
	if(QDELETED(A) || !isturf(A.loc) || !counter_turf || isopenspace(A.loc))
		return FALSE
	if(!istype(A, /obj/structure/closet/crate/chest/shippingcrate))
		var/obj/structure/fake_machine/merchantvend/vendor = A
		if(!istype(vendor) || vendor.is_public || vendor.loc == get_counter_turf())
			return FALSE
	if(max(abs(A.x - counter_turf.x), abs(A.y - counter_turf.y)) > SILVERFACE_STORAGE_RADIUS)
		return FALSE
	var/area/storage_area = get_area(A)
	if(storage_area != shop_area && !(istype(shop_area, /area/indoors/town/rmh/merchant) && istype(storage_area, /area/under/town/rmh/basement/merchant)))
		return FALSE
	// Other floors require a known connection through the shop's own stairs.
	if(!shop_layout?.ready)
		return A.z == counter_turf.z && storage_area == shop_area
	return shop_layout.accessible_fixture(A.loc)

/// Binding is cheap. Idle clerks never have to enumerate storage, and a missing
/// table does not invalidate either cache unless the assigned post changes.
/mob/living/simple_animal/silverface_merchant/proc/invalidate_shop_layout()
	release_shop_layout()
	cached_shop_storages.Cut()
	next_storage_scan = 0

/mob/living/simple_animal/silverface_merchant/proc/find_shop_storages(max_count = 2)
	var/list/found = list()
	if(!counter_turf || max_count < 1)
		return found
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout.ready && world.time >= next_storage_scan)
		cached_shop_storages.Cut()
		for(var/obj/structure/storage in range(SILVERFACE_STORAGE_RADIUS, counter_turf))
			if(is_shop_storage(storage))
				cached_shop_storages += WEAKREF(storage)
		next_storage_scan = world.time + (length(cached_shop_storages) ? 30 SECONDS : 5 SECONDS)

	// Choose nearby crates first. A terminal is a fallback when no crate is available.
	var/list/scores = list()
	var/list/candidates = layout.ready ? layout.fixtures : cached_shop_storages
	for(var/datum/weakref/storage_ref as anything in candidates)
		var/atom/storage = storage_ref.resolve()
		if(!is_shop_storage(storage))
			continue
		var/score = max(abs(storage.x - counter_turf.x), abs(storage.y - counter_turf.y)) + abs(storage.z - counter_turf.z) * 5
		if(istype(storage, /obj/structure/fake_machine/merchantvend))
			score += SILVERFACE_STORAGE_RADIUS + 1 + world.maxz * 5
		var/index = 1
		while(index <= length(found) && scores[found[index]] <= score)
			index++
		if(index > max_count)
			continue
		scores[storage] = score
		found.Insert(index, storage)
		if(length(found) > max_count)
			found.Cut(max_count + 1)
	if(!layout.ready && !length(found))
		next_storage_scan = min(next_storage_scan, world.time + 5 SECONDS)
	return found

/// Bind to this shop and locate the serving table. Stockroom discovery is lazy.
/mob/living/simple_animal/silverface_merchant/proc/bind_shop_area(turf/anchor_turf = null)
	var/turf/T = anchor_turf || get_turf(src)
	if(!T)
		return FALSE
	if(trade_in_progress())
		return FALSE
	stop_pathing()
	invalidate_shop_layout()
	counter_turf = T
	shop_area = get_area(T)
	if(!rest_turf)
		rest_area = shop_area
	. = auto_detect_counter_post(TRUE)
	get_shop_layout()

/// Automatically finds the counter table inside the bound shop area, sets counter_turf behind it,
/// and turns counter_dir to face the table.
/mob/living/simple_animal/silverface_merchant/proc/auto_detect_counter_post(force_rescan = FALSE)
	if(QDELETED(src) || !isturf(loc))
		return FALSE
	var/obj/structure/table/existing = counter_table_ref?.resolve()
	if(!force_rescan && is_counter_table(existing) && counter_turf && existing.loc == get_step(counter_turf, counter_dir))
		next_counter_scan = world.time + 15 SECONDS
		return TRUE

	if(trade_in_progress() || (!force_rescan && world.time < next_counter_scan))
		return FALSE
	next_counter_scan = world.time + 15 SECONDS

	// Search around the assigned post even if the clerk is out walking.
	var/turf/my_turf = counter_turf || get_turf(src)
	if(!shop_area)
		shop_area = get_area(my_turf)

	// 1. Prefer a counter table immediately adjacent to where the clerk stands
	for(var/cardinal in GLOB.cardinals)
		var/turf/adj = get_step(my_turf, cardinal)
		if(!adj)
			continue
		var/obj/structure/table/adj_table = locate(/obj/structure/table) in adj
		if(is_counter_table(adj_table))
			counter_table_ref = WEAKREF(adj_table)
			counter_turf = my_turf
			counter_dir = cardinal
			if(loc == counter_turf)
				setDir(counter_dir)
			return TRUE

	// 2. Otherwise search tables inside the bound shop area and pick the best behind-table post
	var/obj/structure/table/best_table
	var/turf/best_post
	var/best_dir = counter_dir
	var/best_score = -INFINITY
	for(var/obj/structure/table/T in range(8, my_turf))
		if(!is_counter_table(T))
			continue
		if(shop_area && get_area(T) != shop_area)
			continue
		var/turf/table_turf = get_turf(T)
		for(var/cardinal in GLOB.cardinals)
			var/turf/stand_turf = get_step(table_turf, cardinal)
			if(!stand_turf || stand_turf.density || isopenspace(stand_turf))
				continue
			if(shop_area && get_area(stand_turf) != shop_area)
				continue
			if(stand_turf != my_turf && !is_free_clerk_turf(stand_turf))
				continue
			var/face_dir = turn(cardinal, 180)
			var/turf/customer_side = get_step(table_turf, face_dir)
			var/score = 20 - get_dist(my_turf, stand_turf) * 2
			if(customer_side && !customer_side.density && !isopenspace(customer_side))
				score += 10
			if(score > best_score)
				best_score = score
				best_table = T
				best_post = stand_turf
				best_dir = face_dir

	if(best_table && best_post)
		counter_table_ref = WEAKREF(best_table)
		counter_turf = best_post
		counter_dir = best_dir
		if(get_turf(src) == counter_turf)
			setDir(counter_dir)
		if(my_turf != best_post)
			invalidate_shop_layout()
		return TRUE

	counter_table_ref = null
	if(!counter_turf)
		counter_turf = my_turf
	return FALSE

/mob/living/simple_animal/silverface_merchant/proc/get_counter_turf(mob/fallback_customer)
	// A distant buyer or a clerk in the stockroom must never become the drop point.
	if(counter_turf)
		var/turf/front = get_step(counter_turf, counter_dir)
		if(front && !front.density && !isopenspace(front))
			return front
		if(!counter_turf.density && !isopenspace(counter_turf))
			return counter_turf
	return get_turf(src) || get_turf(fallback_customer)

/// Stop a pending stroll immediately, including while the first step is still queued.
/mob/living/simple_animal/silverface_merchant/proc/attend_counter(mob/customer)
	if(duty_state != SILVERFACE_DUTY_COUNTER || !counter_turf)
		return FALSE
	cancel_work_action()
	next_counter_stroll_time = world.time + 10 SECONDS
	if(loc != counter_turf)
		start_path_to(counter_turf)
		if(customer)
			set_reaction(customer, "called_back", speak_in_world = TRUE)
		return FALSE
	if(path_target_turf)
		stop_pathing()
	if(dir != counter_dir)
		setDir(counter_dir)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/trade_in_progress()
	return sale_in_progress || islist(active_order) || islist(active_buyback)

/mob/living/simple_animal/silverface_merchant/proc/can_change_duty(mob/commander)
	if(!trade_in_progress())
		return TRUE
	if(commander)
		set_reaction(commander, "order_busy", speak_in_world = TRUE)
	return FALSE

/mob/living/simple_animal/silverface_merchant/proc/unbuckle_from_bed()
	shop_layout?.release(target_bed_ref, src)
	if(buckled)
		buckled.unbuckle_mob(src, force = TRUE)
	if(resting)
		set_resting(FALSE, instant = TRUE)
	target_bed_ref = null
	break_destination = null

/// Only use beds belonging to the connected shop or explicitly assigned quarters.
/mob/living/simple_animal/silverface_merchant/proc/find_rest_bed(include_occupied = FALSE, obj/structure/bed/skip = null)
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout?.ready)
		return null
	var/turf/origin = rest_turf || counter_turf
	var/obj/structure/bed/best
	var/best_score = INFINITY
	for(var/datum/weakref/fixture_ref as anything in layout.fixtures)
		var/obj/structure/bed/bed = fixture_ref.resolve()
		if(!istype(bed) || bed == skip || !bed.can_buckle || !layout.links[bed.loc] || (bed.resistance_flags & ON_FIRE))
			continue
		if(!include_occupied && !layout.available(bed, src))
			continue
		if(rest_turf && (bed.z != rest_turf.z || get_area(bed) != get_area(rest_turf)))
			continue
		if(rest_turf && layout.rooms[rest_turf] && !layout.same_room(rest_turf, bed.loc))
			continue
		var/score = origin.Distance3D(bed.loc)
		if(!rest_turf && layout.same_room(counter_turf, bed.loc))
			score += 20
		if(score < best_score)
			best_score = score
			best = bed
	return best

/// If the beds are occupied, wait inside the bedroom without taking anyone's place.
/mob/living/simple_animal/silverface_merchant/proc/bedroom_waiting_spot()
	var/obj/structure/bed/bed = find_rest_bed(include_occupied = TRUE)
	if(bed)
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(bed, direction)
			if(shop_layout.same_room(tile, bed.loc) && is_free_clerk_turf(tile) && !(locate(/obj/structure/bed) in tile))
				return tile
	if(rest_turf && shop_layout.rooms[rest_turf] && !shop_layout.landings[rest_turf] && is_free_clerk_turf(rest_turf) && !(locate(/obj/structure/bed) in rest_turf))
		return rest_turf
	return counter_turf

/mob/living/simple_animal/silverface_merchant/proc/begin_break(new_duty, mob/commander)
	if(!can_change_duty(commander))
		return FALSE
	return_nearby_cash()
	cancel_work_action()
	stop_pathing()
	unbuckle_from_bed()
	sleep_after_trade = FALSE
	await_orders_until = 0
	duty_state = new_duty
	move_resist = MOVE_RESIST_DEFAULT
	next_ambient_time = world.time + rand(15 SECONDS, 25 SECONDS)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/send_to_rest(mob/commander = null)
	if(!begin_break(SILVERFACE_DUTY_RESTING, commander))
		return FALSE
	stops_before_stairs = 0
	next_glance_time = world.time + rand(3 SECONDS, 6 SECONDS)
	next_wander_time = 0
	tick_break_walk()
	set_reaction(commander, "sent_rest", speak_in_world = TRUE)
	SStgui.update_uis(src)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/send_to_sleep(mob/commander = null)
	if(!begin_break(SILVERFACE_DUTY_SLEEPING, commander))
		return FALSE
	next_wander_time = 0
	choose_sleep_destination()
	set_reaction(commander, "sent_sleep", speak_in_world = TRUE)
	SStgui.update_uis(src)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/choose_sleep_destination(obj/structure/bed/skip = null)
	shop_layout?.release(target_bed_ref, src)
	target_bed_ref = null
	break_destination = null
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout?.ready)
		return
	var/obj/structure/bed/bed = find_rest_bed(skip = skip)
	if(bed && layout.reserve(bed, src))
		target_bed_ref = WEAKREF(bed)
		break_destination = bed.loc
	else
		break_destination = bedroom_waiting_spot()
		next_wander_time = world.time + 10 SECONDS
	if(break_destination && loc != break_destination)
		start_path_to(break_destination)

/// Only a successful buckle is sleep. A blocked stair or a taken bed must never
/// make a clerk lie down on a street, in a doorway or halfway up the stairs.
/mob/living/simple_animal/silverface_merchant/proc/tick_bedtime()
	var/obj/structure/bed/bed = target_bed_ref?.resolve()
	if(bed && buckled == bed && bed.loc == loc && !(bed.resistance_flags & ON_FIRE))
		if(world.time >= next_ambient_time)
			next_ambient_time = world.time + rand(30 SECONDS, 50 SECONDS)
			say_line("ambient_sleep")
		return
	if(resting || buckled)
		unbuckle_from_bed()
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout?.ready)
		return
	if(target_bed_ref && (!bed || !bed.can_buckle || bed.loc != break_destination || !layout.available(bed, src)))
		stop_pathing()
		choose_sleep_destination()
		return
	if(path_failures >= SILVERFACE_MAX_PATH_FAILURES)
		stop_pathing()
		unbuckle_from_bed()
		if(bed)
			choose_sleep_destination(bed)
		else
			next_wander_time = world.time + 10 SECONDS
		return
	if(break_destination && loc != break_destination)
		start_path_to(break_destination)
		return
	if(!target_bed_ref)
		if(world.time >= next_wander_time)
			choose_sleep_destination()
		return
	if(bed.buckle_mob(src, force = TRUE))
		set_resting(TRUE, instant = TRUE)
	else
		choose_sleep_destination(bed)

/// A bell recalls only walkers from this storefront. It never starts a shift.
/mob/living/simple_animal/silverface_merchant/proc/recall_by_bell(obj/structure/call_bell/merchant/bell)
	if(duty_state != SILVERFACE_DUTY_RESTING || trade_in_progress() || !counter_turf || !isturf(bell?.loc))
		return FALSE
	if(bell.z != counter_turf.z || get_area(bell) != shop_area || get_dist(bell, counter_turf) > SILVERFACE_STROLL_RADIUS)
		return FALSE
	if(shop_layout?.ready && !shop_layout.accessible_fixture(bell.loc, counter_turf))
		return FALSE
	cancel_work_action()
	stop_pathing()
	unbuckle_from_bed()
	duty_state = SILVERFACE_DUTY_RECALLED
	if(loc == counter_turf)
		arrive_at_counter()
	else
		start_path_to(counter_turf)
		SStgui.update_uis(src)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/call_to_counter(mob/commander = null)
	if(!can_change_duty(commander))
		return FALSE
	cancel_work_action()
	stop_pathing()
	unbuckle_from_bed()
	await_orders_until = 0
	// An explicit order overrides a bell, including when already at the post.
	duty_state = SILVERFACE_DUTY_RETURNING
	if(!counter_turf)
		counter_turf = get_turf(src)
	if(get_turf(src) == counter_turf)
		arrive_at_counter(commander)
		return TRUE
	move_resist = MOVE_RESIST_DEFAULT
	set_reaction(commander, "called_back", speak_in_world = TRUE)
	start_path_to(counter_turf)
	SStgui.update_uis(src)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/arrive_at_counter(mob/commander = null)
	if(trade_in_progress() || (counter_turf && loc != counter_turf))
		return FALSE
	stop_pathing()
	unbuckle_from_bed()
	if(duty_state == SILVERFACE_DUTY_RECALLED)
		setDir(counter_dir)
		duty_state = SILVERFACE_DUTY_WAITING
		await_orders_until = world.time + SILVERFACE_BELL_WAIT
		next_work_time = 0
		tick_await_orders()
		SStgui.update_uis(src)
		return TRUE
	auto_detect_counter_post(FALSE)
	setDir(counter_dir)
	move_resist = INFINITY
	duty_state = SILVERFACE_DUTY_COUNTER
	next_counter_stroll_time = world.time + 10 SECONDS
	set_reaction(commander, "arrived_counter", speak_in_world = TRUE)
	SStgui.update_uis(src)
	return TRUE

/// Invalidate any queued search or step, even on a second trip to the same destination.
/mob/living/simple_animal/silverface_merchant/proc/stop_pathing()
	path_generation++
	if(move_step_timer)
		deltimer(move_step_timer)
		move_step_timer = null
	current_path.Cut()
	path_index = 1
	path_target_turf = null
	path_min_dist = 0
	path_busy = FALSE
	path_failures = 0
	path_retry_at = 0
	path_progress_deadline = 0
	blocked_step = null

/mob/living/simple_animal/silverface_merchant/proc/can_open_shop_door(obj/structure/door/door)
	if(!door.anchored || door.obj_broken)
		return FALSE
	if(!door.locked())
		return TRUE
	var/datum/lock/key/key_lock = door.lock
	var/static/list/shipper_access = list(ACCESS_MERCHANT, ACCESS_WAREHOUSE)
	return istype(key_lock) && key_lock.check_access_list(shipper_access)

/// LinkBlockedWithAccess checks CanPass again after CanAStarPass. Only a door
/// the clerk can open may fail that second check. All other obstacles still apply.
/turf/proc/silverface_reachable(mob/living/simple_animal/silverface_merchant/clerk, turf/target, id)
	var/obj/structure/door/door = locate(/obj/structure/door) in target
	if(!door || !door.density || target.z != z)
		return reachableTurftest(clerk, target, id)
	if(!clerk.can_open_shop_door(door) || target.density || !target.can_traverse_safely(clerk))
		return FALSE
	var/direction = get_dir(src, target)
	for(var/obj/obstacle in src)
		if(!obstacle.CanAStarPass(id, direction, clerk))
			return FALSE
	for(var/obj/obstacle in target)
		if(obstacle == door)
			continue
		if(!obstacle.CanAStarPass(id, REVERSE_DIR(direction), clerk))
			return FALSE
		if(istype(obstacle, /obj/structure) && !obstacle.CanPass(clerk, src))
			return FALSE
	for(var/mob/living/occupant in target)
		if(!occupant.CanPass(clerk, src))
			return FALSE
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/at_destination(turf/goal, min_dist = 0)
	if(!goal || !isturf(loc) || z != goal.z)
		return FALSE
	if(!min_dist)
		return loc == goal
	// Use the same cardinal distance as AStar, including at storage corners.
	return abs(goal.x - x) + abs(goal.y - y) <= min_dist

/// A failed path can be retried by Life, never by an unbounded loop of timers.
/mob/living/simple_animal/silverface_merchant/proc/path_failed(turf/obstacle)
	path_generation++
	path_busy = FALSE
	current_path.Cut()
	blocked_step = obstacle
	path_failures++
	path_retry_at = world.time + min(path_failures, 5) SECONDS

/mob/living/simple_animal/silverface_merchant/proc/start_path_to(turf/goal, min_dist = 0)
	if(QDELETED(src) || !goal || !isturf(loc) || resting || buckled)
		return FALSE
	if(at_destination(goal, min_dist))
		stop_pathing()
		return TRUE
	if(path_target_turf != goal || path_min_dist != min_dist)
		stop_pathing()
		path_target_turf = goal
		path_min_dist = min_dist
	else if(path_busy || move_step_timer)
		if(world.time < path_progress_deadline)
			return TRUE
		stop_pathing()
		return FALSE
	else if(world.time < path_retry_at)
		return TRUE
	path_busy = TRUE
	path_progress_deadline = world.time + SILVERFACE_PATH_TIMEOUT
	compute_shop_path(goal, min_dist, path_generation, loc)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/compute_shop_path(turf/goal, min_dist, generation, turf/origin)
	set waitfor = FALSE
	if(QDELETED(src) || generation != path_generation)
		return
	var/datum/silverface_layout/layout = get_shop_layout()
	while(layout && !layout.ready && world.time < path_progress_deadline)
		sleep(world.tick_lag)
		if(QDELETED(src) || generation != path_generation)
			return
		if(QDELETED(layout) || layout != shop_layout)
			path_failed()
			return
		layout = get_shop_layout()
	if(!goal || loc != origin || !layout?.ready)
		path_failed()
		return
	var/list/new_path = layout.route(src, origin, goal, min_dist, blocked_step, generation)
	if(QDELETED(src) || generation != path_generation)
		return
	path_busy = FALSE
	if(!goal || loc != origin || length(new_path) < 2 || new_path[1] != origin)
		path_failed()
		return
	current_path = new_path
	path_index = 2
	queue_path_step()

/mob/living/simple_animal/silverface_merchant/proc/queue_path_step(delay)
	if(isnull(delay))
		delay = personality.step_delay
	move_step_timer = addtimer(CALLBACK(src, PROC_REF(step_along_path), path_generation), delay, TIMER_STOPPABLE)

/mob/living/simple_animal/silverface_merchant/proc/step_along_path(generation)
	if(QDELETED(src) || generation != path_generation)
		return
	move_step_timer = null
	if(!isturf(loc) || resting || buckled || !path_target_turf)
		stop_pathing()
		return
	if(at_destination(path_target_turf, path_min_dist))
		stop_pathing()
		on_path_arrived()
		return
	if(path_index > length(current_path) || current_path[path_index - 1] != loc || world.time >= path_progress_deadline)
		path_failed()
		return
	var/turf/next_turf = current_path[path_index]
	if(!next_turf || next_turf.density || !next_turf.can_traverse_safely(src) || (locate(/obj/effect/hotspot) in next_turf) || istype(next_turf, /turf/open/water))
		path_failed(next_turf)
		return
	if(next_turf.z != z)
		var/obj/structure/stairs/stairs = locate(/obj/structure/stairs) in loc
		if(!stairs)
			path_failed(next_turf)
			return
		var/stair_dir = next_turf.z > z ? stairs.dir : REVERSE_DIR(stairs.dir)
		if(stairs.get_target_loc(stair_dir) != next_turf || !is_free_clerk_turf(next_turf))
			path_failed(next_turf)
			return
		setDir(stair_dir)
		movable_travel_z_level(src, next_turf)
	else
		var/turf/here = loc
		if(here.Distance_cardinal(next_turf) != 1 || !here.silverface_reachable(src, next_turf))
			path_failed(next_turf)
			return
		var/obj/structure/door/door = locate(/obj/structure/door) in next_turf
		if(door && (door.switching_states || !door.door_opened))
			if(!door.switching_states)
				if(!can_open_shop_door(door))
					path_failed(next_turf)
					return
				INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/door, Open), FALSE, src)
				if(!door.close_delay)
					addtimer(CALLBACK(door, TYPE_PROC_REF(/obj/structure/door, Close)), 4 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)
			queue_path_step(0.5 SECONDS)
			return
		step(src, get_dir(src, next_turf))
	if(QDELETED(src) || generation != path_generation)
		return
	if(loc != next_turf)
		path_failed(next_turf)
		return
	path_failures = 0
	blocked_step = null
	path_progress_deadline = world.time + SILVERFACE_PATH_TIMEOUT
	path_index++
	if(at_destination(path_target_turf, path_min_dist))
		stop_pathing()
		on_path_arrived()
	else if(duty_state == SILVERFACE_DUTY_RESTING && world.time >= next_glance_time && on_walk_floor() && shop_layout?.rooms[loc])
		look_around_upstairs()
		queue_path_step(rand(1 SECONDS, 2 SECONDS))
	else
		queue_path_step()

/mob/living/simple_animal/silverface_merchant/proc/on_path_arrived()
	if(work_action)
		perform_work_action()
		return
	if((duty_state == SILVERFACE_DUTY_RETURNING || duty_state == SILVERFACE_DUTY_RECALLED) && loc == counter_turf)
		arrive_at_counter()
	else if(duty_state == SILVERFACE_DUTY_COUNTER && counter_turf && get_turf(src) == counter_turf)
		setDir(counter_dir)
	else if(duty_state == SILVERFACE_DUTY_FETCHING)
		tick_fetching_order()
	else if(duty_state == SILVERFACE_DUTY_BUYBACK)
		tick_buyback_order()
	else if(duty_state == SILVERFACE_DUTY_SLEEPING)
		tick_duty_routine()

/mob/living/simple_animal/silverface_merchant/proc/is_free_clerk_turf(turf/tile)
	if(!isopenturf(tile) || tile.density || isopenspace(tile) || !tile.can_traverse_safely(src) || (locate(/obj/effect/hotspot) in tile))
		return FALSE
	for(var/atom/movable/obstacle in tile)
		if(obstacle != src && obstacle.density && !istype(obstacle, /obj/structure/fluff/railing))
			return FALSE
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/is_valid_shop_turf(turf/T)
	if(!is_free_clerk_turf(T) || T == counter_turf || T.z != counter_turf?.z)
		return FALSE
	var/area/allowed = shop_area || get_area(counter_turf)
	if(allowed && get_area(T) != allowed)
		return FALSE
	if(counter_turf && get_dist(T, counter_turf) > SILVERFACE_STROLL_RADIUS)
		return FALSE
	return TRUE

/// The counter is the first floor, regardless of the map's absolute z levels.
/mob/living/simple_animal/silverface_merchant/proc/on_walk_floor()
	return counter_turf && (z == counter_turf.z + 1 || z == counter_turf.z + 2)

/mob/living/simple_animal/silverface_merchant/proc/pick_floor_stop(level, prefer_window)
	var/list/stops = shop_layout.walk_floors["[level]"]
	var/turf/best
	var/best_score = -1
	for(var/turf/tile as anything in stops)
		if(tile == loc)
			continue
		var/score = rand(0, 9)
		if(stops[tile] && prefer_window)
			score += 30
		if(level == z && get_dist(src, tile) >= 3)
			score += 10
		if(score > best_score && is_free_clerk_turf(tile))
			best_score = score
			best = tile
	return best

/mob/living/simple_animal/silverface_merchant/proc/pick_upstairs_stop()
	var/second = counter_turf.z + 1
	var/third = counter_turf.z + 2
	var/preferred = second
	if(on_walk_floor())
		preferred = stops_before_stairs > 0 ? z : (z == second ? third : second)
	var/turf/target = pick_floor_stop(preferred, preferred != z || prob(65))
	if(!target)
		target = pick_floor_stop(preferred == second ? third : second, TRUE)
	if(target)
		if(target.z != z)
			stops_before_stairs = rand(1, 2)
		else
			stops_before_stairs = max(0, stops_before_stairs - 1)
	return target

/// At a window, turn to face it and stop for a longer look. Never pause on stairs.
/mob/living/simple_animal/silverface_merchant/proc/look_around_upstairs(linger = FALSE)
	var/list/stops = shop_layout.walk_floors["[z]"]
	var/view_dir = stops?[loc]
	next_glance_time = world.time + rand(5 SECONDS, 9 SECONDS)
	if(view_dir)
		setDir(view_dir)
		if(linger)
			next_wander_time = world.time + rand(10 SECONDS, 18 SECONDS)
			next_glance_time = next_wander_time
			if(prob(40))
				show_overhead_line("*takes in the view from the window*", "*любуется видом из окна*")
		return
	setDir(turn(dir, pick(90, -90)))

/mob/living/simple_animal/silverface_merchant/proc/tick_break_walk()
	if(continue_work_action())
		return
	if(break_destination)
		var/arrived = loc == break_destination
		if(!arrived && path_failures < SILVERFACE_MAX_PATH_FAILURES)
			if(start_path_to(break_destination))
				return
		break_destination = null
		stop_pathing()
		next_wander_time = world.time + rand(3 SECONDS, 7 SECONDS)
		if(arrived && on_walk_floor() && shop_layout?.ready)
			look_around_upstairs(TRUE)
	if(resting || buckled)
		return
	if(world.time < next_wander_time)
		if(world.time >= next_glance_time && on_walk_floor() && shop_layout?.rooms[loc])
			look_around_upstairs()
		return
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout?.ready)
		return
	break_destination = pick_upstairs_stop()
	if(!break_destination)
		// One-storey shops keep their indoor routine. Never search the city.
		next_wander_time = world.time + rand(5 SECONDS, 10 SECONDS)
		if(on_walk_floor() || choose_work_action())
			return
		break_destination = pick_shop_stroll_target()
	if(break_destination)
		start_path_to(break_destination)

/mob/living/simple_animal/silverface_merchant/proc/has_waiting_customer()
	if(length(open_uis))
		return TRUE
	var/turf/anchor = counter_turf || get_turf(src)
	if(!anchor)
		return FALSE
	// A customer may be on the other side of a counter, but not behind a wall.
	var/turf/customer_side = get_step(get_step(anchor, counter_dir), counter_dir)
	for(var/mob/living/carbon/human/nearby in dview(4, anchor))
		if(nearby.stat || !isturf(nearby.loc))
			continue
		if(!shop_layout?.ready || nearby.loc == customer_side || shop_layout.same_room(customer_side, nearby.loc) || shop_layout.same_room(anchor, nearby.loc))
			return TRUE
	return FALSE

/mob/living/simple_animal/silverface_merchant/proc/pick_shop_stroll_target()
	if(!counter_turf)
		return null
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout.ready || !length(layout.rooms))
		return null
	for(var/attempt in 1 to 12)
		var/turf/candidate = pick(layout.rooms)
		if(candidate != loc && layout.same_room(counter_turf, candidate) && is_valid_shop_turf(candidate))
			return candidate
	return null

/mob/living/simple_animal/silverface_merchant/proc/tick_duty_routine()
	if(QDELETED(src) || !isturf(loc))
		return
	// Danger, transactions, shift orders, service, then optional work.
	if(leave_hazard() || sale_in_progress)
		return
	if(active_order)
		tick_fetching_order()
		return
	if(active_buyback)
		tick_buyback_order()
		return
	if(sleep_after_trade)
		send_to_sleep()
		return

	switch(duty_state)
		if(SILVERFACE_DUTY_COUNTER)
			if(world.time >= next_counter_scan)
				auto_detect_counter_post(FALSE)
			// While walking home, the step timer already handles arrival.
			var/walking = path_busy || move_step_timer
			if(walking && world.time >= path_progress_deadline)
				stop_pathing()
				walking = FALSE
			if(walking && path_target_turf == counter_turf)
				return
			// The post is already staffed. No nearby-mob scan until there is a decision to make.
			if(!work_action && !walking && loc == counter_turf && world.time < next_counter_stroll_time && world.time < next_ambient_time)
				return
			var/waiting = has_waiting_customer()
			if(waiting)
				attend_counter()
			else if(continue_work_action())
				return
			else if(loc != counter_turf && !path_busy && !move_step_timer)
				attend_counter()
			else if(!walking && world.time >= next_counter_stroll_time)
				next_counter_stroll_time = world.time + rand(12 SECONDS, 22 SECONDS)
				if(choose_work_action())
					return
				var/turf/stroll_goal = pick_shop_stroll_target()
				if(stroll_goal)
					start_path_to(stroll_goal)
			if(world.time >= next_ambient_time)
				next_ambient_time = world.time + rand(35 SECONDS, 55 SECONDS)
				if(waiting)
					say_line("ambient_counter")

		if(SILVERFACE_DUTY_WAITING)
			if(world.time >= next_ambient_time)
				next_ambient_time = world.time + rand(45 SECONDS, 90 SECONDS)
				idle_voice()
			tick_await_orders()

		if(SILVERFACE_DUTY_RETURNING, SILVERFACE_DUTY_RECALLED)
			if(!counter_turf || loc == counter_turf)
				arrive_at_counter()
			else
				start_path_to(counter_turf)

		if(SILVERFACE_DUTY_SLEEPING)
			tick_bedtime()

		if(SILVERFACE_DUTY_RESTING)
			tick_break_walk()
			if(world.time >= next_ambient_time)
				next_ambient_time = world.time + rand(25 SECONDS, 45 SECONDS)
				say_line("ambient_rest", 4)

/mob/living/simple_animal/silverface_merchant/proc/on_time_of_day_changed(datum/source, phase, previous_phase)
	SIGNAL_HANDLER
	if(schedule_mode != SILVERFACE_SCHEDULE_DAY || QDELETED(src))
		return
	apply_shift_schedule(phase)

/mob/living/simple_animal/silverface_merchant/proc/apply_shift_schedule(phase)
	sleep_after_trade = FALSE
	if(duty_state == SILVERFACE_DUTY_RECALLED || duty_state == SILVERFACE_DUTY_WAITING)
		return
	if(schedule_mode == SILVERFACE_SCHEDULE_DAY && phase == "night")
		if(trade_in_progress())
			sleep_after_trade = TRUE
		else if(duty_state != SILVERFACE_DUTY_SLEEPING)
			send_to_sleep()
	else if(phase == "dawn" || phase == "day" || schedule_mode == SILVERFACE_SCHEDULE_ALWAYS)
		if(duty_state == SILVERFACE_DUTY_SLEEPING || duty_state == SILVERFACE_DUTY_RESTING)
			call_to_counter()

/mob/living/simple_animal/silverface_merchant/Life()
	. = ..()
	if(.)
		tick_duty_routine()
