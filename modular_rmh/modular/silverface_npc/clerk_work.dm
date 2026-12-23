/// Higher priorities (danger, paid orders, duty changes and customers) are
/// dispatched by tick_duty_routine before selecting optional work.
#define CLERK_SIT "sit"
#define CLERK_STOCK "stock"
#define CLERK_BOOKS "books"
#define CLERK_WINDOW "window"

/datum/silverface_layout/proc/available(obj/structure/fixture, mob/living/simple_animal/silverface_merchant/clerk)
	if(QDELETED(fixture) || !isturf(fixture.loc) || (fixture.resistance_flags & ON_FIRE))
		return FALSE
	if(length(fixture.buckled_mobs) && !(clerk in fixture.buckled_mobs))
		return FALSE
	var/datum/weakref/owner = claims[WEAKREF(fixture)]
	var/mob/worker = owner?.resolve()
	return !worker || worker == clerk

/datum/silverface_layout/proc/reserve(obj/structure/fixture, mob/living/simple_animal/silverface_merchant/clerk)
	if(!available(fixture, clerk))
		return FALSE
	claims[WEAKREF(fixture)] = WEAKREF(clerk)
	return TRUE

/datum/silverface_layout/proc/release(datum/weakref/fixture, mob/living/simple_animal/silverface_merchant/clerk)
	if(fixture)
		var/datum/weakref/owner = claims[fixture]
		if(!owner?.resolve() || owner.resolve() == clerk)
			claims -= fixture

/mob/living/simple_animal/silverface_merchant/proc/cancel_work_action()
	if(!work_action)
		return
	if(buckled && work_action == CLERK_SIT)
		buckled.unbuckle_mob(src, force = TRUE)
	shop_layout?.release(work_target, src)
	work_target = null
	work_action = null
	work_until = 0
	next_work_time = world.time + rand(18 SECONDS, 32 SECONDS)
	stop_pathing()

/// Return to the actual post before looking for seating on the staff side.
/// A repeated ring or a lost chair never extends the original waiting time.
/mob/living/simple_animal/silverface_merchant/proc/tick_await_orders()
	if(world.time >= await_orders_until)
		if(schedule_mode == SILVERFACE_SCHEDULE_DAY && GLOB.tod == "night")
			send_to_sleep()
		else
			send_to_rest()
		return
	if(work_action)
		if(buckled && buckled == work_target?.resolve() && !(buckled.resistance_flags & ON_FIRE))
			return
		if(!path_target_turf || world.time >= path_progress_deadline || !continue_work_action())
			cancel_work_action()
		return
	if(world.time < next_work_time)
		return
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout?.ready)
		return
	next_work_time = world.time + 10 SECONDS
	var/obj/structure/chair/nearest
	var/best = INFINITY
	for(var/datum/weakref/fixture_ref as anything in layout.fixtures)
		var/obj/structure/chair/seat = fixture_ref.resolve()
		if(!istype(seat) || !seat.can_buckle || seat.buckle_lying || !layout.available(seat, src))
			continue
		if(!layout.same_room(counter_turf, seat.loc) || !is_free_clerk_turf(seat.loc))
			continue
		if(seat.loc != counter_turf && (get_dir(counter_turf, seat) & counter_dir))
			continue
		var/distance = counter_turf.Distance_cardinal(seat.loc)
		if(distance < best && distance <= SILVERFACE_STROLL_RADIUS)
			best = distance
			nearest = seat
	if(!nearest || !layout.reserve(nearest, src))
		if(loc != counter_turf)
			start_path_to(counter_turf)
		else
			setDir(counter_dir)
		return
	work_action = CLERK_SIT
	work_target = WEAKREF(nearest)
	work_until = await_orders_until
	if(loc == nearest.loc)
		perform_work_action()
	else if(!start_path_to(nearest.loc))
		cancel_work_action()

/// Choose a real fixture on the staff side. A nearby job wins ties.
/mob/living/simple_animal/silverface_merchant/proc/choose_work_action()
	if(work_action || trade_in_progress() || world.time < next_work_time)
		return FALSE
	next_work_time = world.time + rand(12 SECONDS, 20 SECONDS)
	var/datum/silverface_layout/layout = get_shop_layout()
	if(!layout?.ready)
		return FALSE
	var/on_break = duty_state == SILVERFACE_DUTY_RESTING
	if(!on_break && duty_state != SILVERFACE_DUTY_COUNTER)
		return FALSE
	var/obj/structure/best_target
	var/best_action
	var/best_score = 0
	for(var/datum/weakref/fixture_ref as anything in layout.fixtures)
		var/obj/structure/fixture = fixture_ref.resolve()
		if(!fixture || fixture.z != z || get_dist(src, fixture) > SILVERFACE_STROLL_RADIUS)
			continue
		if(!layout.available(fixture, src) || !layout.accessible_fixture(fixture.loc, loc))
			continue
		var/action
		var/score
		if(istype(fixture, /obj/structure/chair) && fixture.can_buckle && !fixture.buckle_lying)
			if(!layout.same_room(loc, fixture.loc) || !is_free_clerk_turf(fixture.loc))
				continue
			action = CLERK_SIT
			score = (personality.id == "dorgar" || on_break) ? 55 : 20
		else if(istype(fixture, /obj/structure/bookcase))
			action = CLERK_BOOKS
			score = personality.id == "seraphina" ? 65 : 20
		else if(istype(fixture, /obj/structure/window))
			action = CLERK_WINDOW
			score = personality.id == "mirella" ? 55 : 15
		else if(!on_break && (istype(fixture, /obj/structure/rack) || is_shop_storage(fixture)))
			action = CLERK_STOCK
			score = (personality.id == "skrix" || personality.id == "albrecht") ? 60 : 25
		else
			continue
		score += rand(0, 8) - get_dist(src, fixture)
		if(score > best_score)
			best_score = score
			best_target = fixture
			best_action = action
	if(!best_target || !layout.reserve(best_target, src))
		return FALSE
	work_action = best_action
	work_target = WEAKREF(best_target)
	work_until = world.time + 10 SECONDS
	var/tolerance = best_action == CLERK_SIT ? 0 : 1
	if(at_destination(best_target.loc, tolerance))
		perform_work_action()
	else if(!start_path_to(best_target.loc, tolerance))
		cancel_work_action()
	return !!work_action

/// Never take ownership of player goods, change stock, or interact through a wall.
/mob/living/simple_animal/silverface_merchant/proc/perform_work_action()
	var/obj/structure/fixture = work_target?.resolve()
	if(!work_action || !shop_layout?.ready || !shop_layout.available(fixture, src) || !at_destination(fixture.loc, 1))
		cancel_work_action()
		return
	if(loc != fixture.loc)
		face_atom(fixture)
	work_until = duty_state == SILVERFACE_DUTY_WAITING ? await_orders_until : world.time + rand(4 SECONDS, 8 SECONDS)
	switch(work_action)
		if(CLERK_SIT)
			if(loc != fixture.loc || !fixture.buckle_mob(src, force = TRUE))
				cancel_work_action()
		if(CLERK_STOCK)
			if(personality.id == "skrix")
				show_overhead_line("*counts the parcels twice*", "*дважды пересчитывает свёртки*")
			else
				show_overhead_line("*checks the stock against the ledger*", "*сверяет запасы с торговой книгой*")
		if(CLERK_BOOKS)
			show_overhead_line("*runs a finger along the book spines*", "*проводит пальцем по корешкам книг*")
		if(CLERK_WINDOW)
			show_overhead_line("*peers out of the window*", "*выглядывает в окно*")

/mob/living/simple_animal/silverface_merchant/proc/continue_work_action()
	if(!work_action)
		return FALSE
	var/obj/structure/fixture = work_target?.resolve()
	if(world.time >= work_until || path_failures || !shop_layout?.ready || !shop_layout.available(fixture, src))
		cancel_work_action()
		return FALSE
	return TRUE

/// Movement takes one step only. The interrupted order retains its reservation
/// and its original deadline, and will resume on the next safe Life tick.
/mob/living/simple_animal/silverface_merchant/proc/leave_hazard()
	var/turf/open/here = loc
	if(!istype(here) || !here.active_hotspot)
		return FALSE
	cancel_work_action()
	stop_pathing()
	unbuckle_from_bed()
	for(var/direction in GLOB.cardinals)
		var/turf/open/safe = get_step(here, direction)
		if(!istype(safe) || safe.active_hotspot || !is_free_clerk_turf(safe) || !here.reachableTurftest(src, safe))
			continue
		step(src, direction)
		if(loc == safe)
			break
	return TRUE

#undef CLERK_SIT
#undef CLERK_STOCK
#undef CLERK_BOOKS
#undef CLERK_WINDOW
