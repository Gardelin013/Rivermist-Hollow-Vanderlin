/// Seconds of warning before a limited flight runs out.
#define FLIGHT_LIMIT_WARNING (5 SECONDS)
/// Time to settle on a perch.
#define FLIGHT_PERCH_TIME (0.8 SECONDS)
/// Perches at least this high can be reached from the level above, and only by light fliers.
#define FLIGHT_TALL_PERCH 24
#define FLIGHT_PERCH_OFFSET "flight_perch"

/**
 * One flight of a living mob, from take-off to landing. Wings and other means of flying add it and pay for it
 * through spend_effort(); end_flight() is the only way out.
 */
/datum/component/flight
	dupe_mode = COMPONENT_DUPE_UNIQUE
	dupe_type = /datum/component/flight
	/// Movement trait that holds the flier up.
	var/movement_trait = TRAIT_MOVE_FLYING
	/// Whether the flier can settle somewhere to rest without ending the flight.
	var/can_perch = TRUE
	/// Heavy fliers rest on floors, roofs and low furniture, but cannot balance on statues or lamp posts.
	var/heavy = FALSE
	/// Longest stretch in the air between rests; null for no limit.
	var/time_limit
	var/limit_timer
	var/limit_warning_timer
	/// Resting on something without having ended the flight.
	var/perched = FALSE
	/// The object the flier rests on; null on a bare floor.
	var/obj/perch
	/// The perch was reached from the level above, so the flier climbs back up before moving on.
	var/climbs_back = FALSE
	/// Plane and layer to restore after a perch.
	var/old_plane
	var/old_layer
	/// Told to the flier when spend_effort() can't pay any more.
	var/spent_message = "I'm too exhausted to keep flying!"
	/// A controlled descent is under way; its steps are not flying.
	var/descending = FALSE
	var/obj/effect/flyer_shadow/shadow
	var/datum/action/flight_toggle/perch/perch_action
	/// Added to the description of the perch button.
	var/perch_hint
	COOLDOWN_DECLARE(refusal_cooldown)

/datum/component/flight/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/flight/RegisterWithParent()
	var/mob/living/flier = parent
	ADD_TRAIT(flier, movement_trait, REF(src))
	RegisterSignal(flier, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))
	RegisterSignal(flier, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_damaged))
	RegisterSignal(flier, COMSIG_LIVING_SET_BODY_POSITION, PROC_REF(on_body_position))
	RegisterSignal(flier, SIGNAL_ADDTRAIT(TRAIT_IMMOBILIZED), PROC_REF(on_immobilized))
	RegisterSignal(flier, COMSIG_MOVABLE_UNBUCKLE, PROC_REF(on_passenger_lost))
	if(movement_trait == TRAIT_MOVE_FLYING)
		ADD_TRAIT(flier, TRAIT_ON_THE_WING, REF(src))
		RegisterSignal(flier, COMSIG_CAN_Z_MOVE, PROC_REF(on_can_z_move))
		RegisterSignal(flier, COMSIG_MOB_CLIENT_PRE_MOVE, PROC_REF(on_pre_move))
		RegisterSignal(flier, COMSIG_LIVING_MOVE_DOWN, PROC_REF(on_move_down))
		shadow = new(null, flier)
		START_PROCESSING(SSobj, src)
		if(can_perch)
			perch_action = new(src)
			perch_action.Grant(flier)
	set_airborne(TRUE)
	start_time_limit()

/datum/component/flight/UnregisterFromParent()
	var/mob/living/flier = parent
	STOP_PROCESSING(SSobj, src)
	leave_perch(resume_flight = FALSE)
	stop_time_limit()
	QDEL_NULL(shadow)
	QDEL_NULL(perch_action)
	UnregisterSignal(flier, list(
		COMSIG_MOVABLE_MOVED,
		COMSIG_MOB_APPLY_DAMAGE,
		COMSIG_LIVING_SET_BODY_POSITION,
		SIGNAL_ADDTRAIT(TRAIT_IMMOBILIZED),
		COMSIG_MOVABLE_UNBUCKLE,
		COMSIG_CAN_Z_MOVE,
		COMSIG_MOB_CLIENT_PRE_MOVE,
		COMSIG_LIVING_MOVE_DOWN,
	))
	set_airborne(FALSE)
	REMOVE_TRAIT(flier, TRAIT_ON_THE_WING, REF(src))
	REMOVE_TRAIT(flier, movement_trait, REF(src))

/// Stops flying on the spot. Over open space that means falling; land() is the gentle way down.
/datum/component/flight/proc/end_flight()
	if(QDELETED(src))
		return
	var/mob/living/flier = parent
	qdel(src)
	SEND_SIGNAL(flier, COMSIG_LIVING_FLIGHT_ENDED)
	if(QDELETED(flier) || !isopenspace(flier.loc))
		return
	var/turf/open/openspace/air = flier.loc
	air.zFall(flier)

/// Flies down to the first thing that holds weight and ends the flight there, however far below it is.
/datum/component/flight/proc/land()
	if(QDELETED(src))
		return
	var/mob/living/flier = parent
	leave_perch(resume_flight = FALSE)
	// A carried flier would drag their carrier down.
	if(isturf(flier.loc) && !flier.buckled)
		descending = TRUE
		if(flier.fly_down_to_ground())
			animate_landing(flier)
		descending = FALSE
	end_flight()

/// The flier landing on their own terms: takes a moment, and is refused over lava and bottomless air.
/datum/component/flight/proc/try_land()
	var/mob/living/flier = parent
	var/turf/ground = perched ? null : flier.get_flight_landing()
	if(ground && !ground.holds_flier() && !istype(ground, /turf/open/water))
		flier.balloon_alert(flier, "nowhere to land!")
		return FALSE
	if(!do_after(flier, 1 SECONDS, flier) || QDELETED(src))
		return FALSE
	playsound(flier, 'sound/mobs/wingflap.ogg', 75, FALSE)
	to_chat(flier, span_notice("I stop flying."))
	land()
	return TRUE

/// Leaves the ground, climbing one level where the air above is open.
/datum/component/flight/proc/take_off()
	var/mob/living/flier = parent
	release_dragged()
	if(movement_trait != TRAIT_MOVE_FLYING)
		return
	var/turf/above = GET_TURF_ABOVE(get_turf(flier))
	if(!isopenspace(above) || !flier.can_z_move(UP, null, above, ZMOVE_FLIGHT_FLAGS))
		return
	animate_take_off(flier)
	flier.set_currently_z_moving(CURRENTLY_Z_ASCENDING)
	flier.zMove(UP, above, ZMOVE_FLIGHT_FLAGS)

/datum/component/flight/proc/animate_take_off(mob/living/flier)
	var/matrix/original = flier.transform
	var/prev_alpha = flier.alpha
	var/prev_pixel_z = flier.pixel_z
	animate(flier, pixel_z = 156, alpha = 0, time = 1.5 SECONDS, easing = EASE_IN, flags = ANIMATION_PARALLEL|ANIMATION_RELATIVE)
	animate(flier, transform = matrix() * 6, time = 1 SECONDS, easing = EASE_IN, flags = ANIMATION_PARALLEL)
	animate(transform = original, time = 0.5 SECONDS, EASE_OUT)
	flier.pixel_z = prev_pixel_z
	flier.alpha = prev_alpha

/datum/component/flight/proc/animate_landing(mob/living/flier)
	var/matrix/original = flier.transform
	var/prev_alpha = flier.alpha
	var/prev_pixel_z = flier.pixel_z
	flier.alpha = 0
	flier.pixel_z = 156
	flier.transform = matrix() * 8
	animate(flier, pixel_z = prev_pixel_z, alpha = prev_alpha, time = 1.2 SECONDS, easing = EASE_IN, flags = ANIMATION_PARALLEL)
	animate(flier, transform = original, time = 1.2 SECONDS, easing = EASE_IN, flags = ANIMATION_PARALLEL)

/// A dragged thing would be yanked into the air every step, since get_dist() ignores z. Passengers stay.
/datum/component/flight/proc/release_dragged()
	var/mob/living/flier = parent
	var/atom/movable/dragged = flier.pulling
	if(!dragged || (dragged in flier.buckled_mobs))
		return
	flier.stop_pulling()
	to_chat(flier, span_warning("I lose my grip on [dragged] as I leave the ground."))

// Effort

/// Why this mob can't be in the air right now, as a short alert; null when they can.
/mob/living/proc/get_flight_refusal()
	if(encumbrance >= ENCUMBRANCE_HEAVY && !can_lift_passenger())
		return "too heavy!"
	if(!isturf(loc) || buckled || body_position != STANDING_UP)
		return "can't fly like this!"
	if(stat != CONSCIOUS || incapacitated())
		return "incapacitated!"

/// Why this mob can't take off from here, as a short alert; null when they can.
/mob/living/proc/get_takeoff_refusal()
	if(GetComponent(/datum/component/flight))
		return "already flying!"
	. = get_flight_refusal()
	if(.)
		return
	if(pulledby && !(pulledby in buckled_mobs))
		return "held down!"
	// The top level has nothing above it, and taking off there is fine.
	var/turf/above = GET_TURF_ABOVE(get_turf(src))
	if(above && (!isopenspace(above) || !can_z_move(UP, null, above, ZMOVE_INCAPACITATED_CHECKS | ZMOVE_LYING_CHECKS)))
		return "can't fly up!"

/// Why this flight can't go on, as a short alert; null when it can.
/datum/component/flight/proc/get_grounding_reason()
	var/mob/living/flier = parent
	return flier.get_flight_refusal()

/// Pays for movement in the air; tiles may be a fraction. FALSE means the flier has nothing left and must come down.
/datum/component/flight/proc/spend_effort(tiles = 0, levels = 0)
	return TRUE

/// Whether staying aloft tires the flier. Those who do tire cannot catch their breath in mid-air.
/datum/component/flight/proc/is_strenuous()
	return FALSE

/// Called whenever the flier takes to the air or comes to rest, and once per step in the air.
/datum/component/flight/proc/set_airborne(airborne)
	if(airborne && !perched && is_strenuous())
		ADD_TRAIT(parent, TRAIT_FLIGHT_STRAIN, REF(src))
	else
		REMOVE_TRAIT(parent, TRAIT_FLIGHT_STRAIN, REF(src))

/datum/component/flight/proc/start_time_limit()
	stop_time_limit()
	if(!time_limit)
		return
	limit_timer = addtimer(CALLBACK(src, PROC_REF(on_time_out)), time_limit, TIMER_STOPPABLE)
	if(time_limit > FLIGHT_LIMIT_WARNING * 2)
		limit_warning_timer = addtimer(CALLBACK(src, PROC_REF(warn_time_out)), time_limit - FLIGHT_LIMIT_WARNING, TIMER_STOPPABLE)

/datum/component/flight/proc/stop_time_limit()
	deltimer(limit_timer)
	deltimer(limit_warning_timer)
	limit_timer = null
	limit_warning_timer = null

/datum/component/flight/proc/warn_time_out()
	to_chat(parent, span_warning("My wings are failing me. I must set down[can_perch ? " or perch" : ""] at once!"))

/datum/component/flight/proc/on_time_out()
	to_chat(parent, span_userdanger("I can't fly anymore!"))
	land()

// Signals

/datum/component/flight/proc/on_moved(mob/living/flier, atom/old_loc, dir, forced)
	SIGNAL_HANDLER
	if(descending)
		return
	// Landing would pull the flier back out of whatever holds them now.
	if(!isturf(flier.loc))
		end_flight()
		return
	leave_perch()
	if(movement_trait != TRAIT_MOVE_FLYING)
		return
	var/reason = get_grounding_reason()
	if(reason)
		flier.balloon_alert(flier, reason)
		come_down(forced)
		return
	set_airborne(TRUE)
	var/paid = TRUE
	if(!forced)
		// A diagonal step is two moves; it counts once.
		if(flier.moving_diagonally != SECOND_DIAG_STEP)
			paid = spend_effort(tiles = get_tile_effort(dir))
	else if(isturf(old_loc) && (get_dir_multiz(old_loc, flier.loc) & UP))
		paid = spend_effort(levels = 1)
	if(!paid)
		to_chat(flier, span_warning(spent_message))
		come_down(forced)
		return
	flier.provoke_guards_below()

/// Lands because the flight can't go on. In the middle of a climb the passengers are still a level behind, so that waits.
/datum/component/flight/proc/come_down(mid_climb)
	if(mid_climb)
		addtimer(CALLBACK(src, PROC_REF(land)), 1, TIMER_UNIQUE)
	else
		land()

/datum/component/flight/proc/on_damaged(mob/living/flier, damage, damagetype, def_zone)
	SIGNAL_HANDLER
	if(damagetype != BRUTE && damagetype != BURN)
		return
	if(!prob(damage / 4))
		return
	to_chat(flier, span_warning("The blow knocks me out of the air!"))
	flier.knock_out_of_air()

/datum/component/flight/proc/on_body_position(mob/living/flier, new_position, old_position)
	SIGNAL_HANDLER
	if(new_position != STANDING_UP)
		end_flight()

/datum/component/flight/proc/on_immobilized(mob/living/flier)
	SIGNAL_HANDLER
	// Running out of breath immobilizes too, but it does not fold the wings.
	if(flier.stamina >= flier.maximum_stamina && !flier.incapacitated())
		land()
	else
		end_flight()

/// A passenger who stops being carried mid-air has nothing holding them up any more.
/datum/component/flight/proc/on_passenger_lost(mob/living/flier, mob/living/passenger, force)
	SIGNAL_HANDLER
	var/turf/air = get_turf(passenger)
	if(isopenspace(air))
		INVOKE_ASYNC(air, TYPE_PROC_REF(/turf, zFall), passenger)

/// Rising is refused while something holds the flier down.
/datum/component/flight/proc/on_can_z_move(mob/living/flier, turf/start, turf/destination)
	SIGNAL_HANDLER
	if(!(get_dir_multiz(start, destination) & UP))
		return
	var/reason = get_grounding_reason()
	if(!reason)
		if(flier.pulledby && flier.pulledby != flier && !(flier.pulledby in flier.buckled_mobs))
			reason = "held down!"
		else if(flier.pulling && !(flier.pulling in flier.buckled_mobs))
			reason = "can't lift [flier.pulling]!"
		else
			return
	if(COOLDOWN_FINISHED(src, refusal_cooldown))
		COOLDOWN_START(src, refusal_cooldown, 1 SECONDS)
		flier.balloon_alert(flier, reason)
	return COMPONENT_CANT_Z_MOVE

/datum/component/flight/proc/on_move_down(mob/living/flier)
	SIGNAL_HANDLER
	var/turf/here = flier.loc
	if(!perched && isopenspace(here) && !here.holds_flier())
		return
	INVOKE_ASYNC(src, PROC_REF(try_land))
	return COMPONENT_MOVE_DOWN_HANDLED

/datum/component/flight/proc/on_pre_move(mob/living/flier)
	SIGNAL_HANDLER
	if(!climbs_back)
		return
	INVOKE_ASYNC(src, PROC_REF(climb_back))
	return COMSIG_MOB_CLIENT_BLOCK_PRE_MOVE

// Perching

/// Whether the flier is catching their breath without having ended the flight.
/datum/component/flight/proc/is_resting()
	return perched

/// Settles somewhere to rest, or takes to the air again.
/datum/component/flight/proc/toggle_perch()
	var/mob/living/flier = parent
	if(perched)
		if(climbs_back)
			climb_back()
		else
			leave_perch()
		return
	if(!find_perch())
		flier.balloon_alert(flier, "nothing to rest on!")
		return
	if(!do_after(flier, FLIGHT_PERCH_TIME, flier) || QDELETED(src) || perched)
		return
	var/list/spot = find_perch()
	if(spot)
		settle(spot[1], spot[2])

/// The best resting place in reach as list(turf, object or null): an object here, something tall below or ahead, then the bare floor.
/datum/component/flight/proc/find_perch()
	var/mob/living/flier = parent
	var/turf/here = flier.loc
	if(!isturf(here))
		return
	var/obj/found = here.get_flight_perch(heavy)
	if(found)
		return list(here, found)
	if(!heavy)
		if(isopenspace(here))
			var/turf/below = flier.can_z_move(DOWN, here, null, ZMOVE_FLIGHT_FLAGS)
			found = below && below.get_flight_perch(heavy, FLIGHT_TALL_PERCH)
			if(found)
				return list(below, found)
		var/turf/ahead = get_step(here, flier.dir)
		// Only tall things: low furniture ahead includes window sills, which would be a way through the wall.
		found = isopenturf(ahead) && ahead.get_flight_perch(heavy, FLIGHT_TALL_PERCH)
		if(found && found.Adjacent(flier))
			return list(ahead, found)
	if(here.holds_flier())
		return list(here, null)

/datum/component/flight/proc/settle(turf/spot, obj/support)
	var/mob/living/flier = parent
	var/turf/old_turf = flier.loc
	var/from_above = GET_TURF_ABOVE(spot) == old_turf
	if(spot != old_turf)
		descending = TRUE
		var/arrived = from_above ? flier.zMove(DOWN, spot, ZMOVE_FLIGHT_FLAGS) : flier.forceMove(spot)
		descending = FALSE
		if(!arrived || QDELETED(src) || flier.loc != spot)
			return
	perched = TRUE
	climbs_back = from_above
	stop_time_limit()
	set_airborne(FALSE)
	ADD_TRAIT(flier, TRAIT_NO_FLOATING_ANIM, REF(src))
	if(support)
		perch = support
		RegisterSignals(perch, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED), PROC_REF(on_perch_lost))
		flier.set_mob_offsets(FLIGHT_PERCH_OFFSET, _y = perch.get_perch_offset())
		if(perch.perch_height)
			old_plane = flier.plane
			old_layer = flier.layer
			flier.plane = perch.plane
			flier.layer = max(flier.layer, perch.layer + 0.01)
	shadow?.update_shadow()
	perch_action?.build_all_button_icons(UPDATE_BUTTON_BACKGROUND)
	playsound(flier, 'sound/mobs/wingflap.ogg', 40, TRUE)
	announce_perch(flier)

/datum/component/flight/proc/announce_perch(mob/living/flier)
	var/atom/resting_on = perch || flier.loc
	if(heavy)
		flier.visible_message(span_notice("[flier] touches down on [resting_on], wings half spread."), \
			span_notice("I touch down on [resting_on] and catch my breath, wings half spread."))
	else
		flier.visible_message(span_notice("[flier] perches on [resting_on]."), \
			span_notice("I perch on [resting_on] and catch my breath."))

/// Back into the air. resume_flight is FALSE when the whole flight is ending.
/datum/component/flight/proc/leave_perch(resume_flight = TRUE)
	if(!perched)
		return
	var/mob/living/flier = parent
	perched = FALSE
	climbs_back = FALSE
	if(perch)
		UnregisterSignal(perch, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED))
		perch = null
		if(!QDELETED(flier))
			flier.reset_offsets(FLIGHT_PERCH_OFFSET)
	if(!isnull(old_plane))
		flier.plane = old_plane
		flier.layer = old_layer
		old_plane = null
		old_layer = null
	REMOVE_TRAIT(flier, TRAIT_NO_FLOATING_ANIM, REF(src))
	if(!resume_flight)
		return
	set_airborne(TRUE)
	start_time_limit()
	perch_action?.build_all_button_icons(UPDATE_BUTTON_BACKGROUND)

/// Lifts off a perch below the flier's own level. When something is in the way they stay on the lower level.
/datum/component/flight/proc/climb_back()
	var/mob/living/flier = parent
	leave_perch()
	flier.zMove(UP, null, ZMOVE_FLIGHT_FLAGS)

/datum/component/flight/proc/on_perch_lost(datum/source)
	SIGNAL_HANDLER
	leave_perch()

/// A button for something that is on or off during a flight; its target is the flight.
/datum/action/flight_toggle
	check_flags = AB_CHECK_CONSCIOUS
	var/active_background_icon_state = "spell1"

/datum/action/flight_toggle/apply_button_background(atom/movable/screen/movable/action_button/current_button, force = FALSE)
	background_icon_state = is_action_active(current_button) ? active_background_icon_state : initial(background_icon_state)
	return ..()

/datum/action/flight_toggle/perch
	name = "Perch"
	desc = "Settle on a roof, a floor or something sturdy to catch my breath without ending the flight. Light fliers can also use a statue, tree or lamp post, ahead of them or right below them."
	button_icon_state = "invisible_chair"

/datum/action/flight_toggle/perch/New(Target)
	. = ..()
	var/datum/component/flight/flight = target
	if(flight.perch_hint)
		desc += " [flight.perch_hint]"

/datum/action/flight_toggle/perch/Trigger(trigger_flags)
	. = ..()
	if(!.)
		return
	var/datum/component/flight/flight = target
	INVOKE_ASYNC(flight, TYPE_PROC_REF(/datum/component/flight, toggle_perch))

/datum/action/flight_toggle/perch/is_action_active(atom/movable/screen/movable/action_button/current_button)
	var/datum/component/flight/flight = target
	return flight?.is_resting()

// Ground

/// The first turf down from here that a flier would come to rest on.
/mob/living/proc/get_flight_landing()
	var/turf/here = get_turf(src)
	return here?.get_ground_below()

/// What one sees looking down through this turf: itself, or the first thing below that holds weight.
/turf/proc/get_ground_below()
	. = src
	var/turf/ground = src
	while(isopenspace(ground) && !ground.holds_flier())
		ground = GET_TURF_BELOW(ground)
		if(!ground)
			return
		. = ground

/// Glides down level by level until something holds weight. Returns how many levels were crossed.
/mob/living/proc/fly_down_to_ground()
	. = 0
	while(isopenspace(loc))
		var/turf/here = loc
		if(here.holds_flier())
			return
		var/turf/below = can_z_move(DOWN, here, null, ZMOVE_FLIGHT_FLAGS)
		if(!below || !zMove(DOWN, below, ZMOVE_FLIGHT_FLAGS))
			return
		.++

/// Whether a flier can come to rest on this turf: solid ground, or something here that people walk on.
/turf/proc/holds_flier()
	for(var/obj/support in src)
		if(support.obj_flags & BLOCK_Z_OUT_DOWN)
			return TRUE
	return !density && !isgroundlessturf(src)

/// The highest object here that a flier can rest on.
/turf/proc/get_flight_perch(heavy = FALSE, minimum_height = 0)
	var/best_height = -1
	for(var/obj/candidate in src)
		if(!candidate.can_be_perched_on() || candidate.perch_height < minimum_height)
			continue
		if(heavy && candidate.perch_height >= FLIGHT_TALL_PERCH)
			continue
		if(candidate.perch_height > best_height)
			best_height = candidate.perch_height
			. = candidate

#undef FLIGHT_LIMIT_WARNING
#undef FLIGHT_PERCH_TIME
#undef FLIGHT_TALL_PERCH
#undef FLIGHT_PERCH_OFFSET
