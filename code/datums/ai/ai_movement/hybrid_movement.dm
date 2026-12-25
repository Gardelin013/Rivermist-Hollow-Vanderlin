///Uses Byond's basic obstacle avoidance movement unless the target is on a z-level different to ours
/datum/ai_movement/hybrid_pathing/gnome
	max_path_distance = 100 //gnomes are psydon's smartest genetic freak
	max_basic_failures = 2
	always_advanced = TRUE

/datum/ai_movement/hybrid_pathing/wave_defense
	max_path_distance = WAVE_DEFENSE_MAX_TRAVEL_DISTANCE
	max_path_expansions = WAVE_DEFENSE_PATH_EXPANSIONS
	path_to_closest_on_fail = TRUE
	always_advanced = TRUE

/// First wait after a search found no step toward an out-of-reach target; it doubles with each such search.
#define HYBRID_STALLED_REPATH_DELAY (2 SECONDS)
/// Longest wait between searches toward an out-of-reach target.
#define HYBRID_STALLED_REPATH_DELAY_MAX (16 SECONDS)

/datum/ai_movement/hybrid_pathing
	requires_processing = TRUE
	max_pathing_attempts = 12
	max_path_distance = 30

	var/list/fallback_fail = list()
	var/list/falling_back = list()

	// Variables for asynchronous path generation
	var/repath_anticipation_distance = 5 // Start generating new path when this close to the end
	var/future_path_blackboard_key = BB_FUTURE_MOVEMENT_PATH

	var/next_resolve = 0
	var/max_basic_failures = 3 // How many consecutive basic movement failures before switching to A*
	var/always_advanced = FALSE
	/// Most nodes one path search may expand; 0 means no cap.
	var/max_path_expansions = 0
	/// Every search settles for the reachable turf closest to the target when the target itself is out of reach.
	var/path_to_closest_on_fail = FALSE
	/// Controllers whose target is out of reach: weakref -> world.time before which they do not search again.
	var/list/using_closest_approach = list()
	/// Controllers whose path search sleeps right now; process() calls that start meanwhile skip them.
	var/list/searching = list()

/datum/ai_movement/hybrid_pathing/process(delta_time)
	if(world.time >= next_resolve)
		next_resolve = world.time + 5 MINUTES

		for(var/datum/weakref/weakref in falling_back)
			if(!weakref.resolve())
				fallback_fail -= weakref
				falling_back -= weakref
		for(var/datum/weakref/weakref in using_closest_approach)
			if(!weakref.resolve())
				using_closest_approach -= weakref

	for(var/datum/ai_controller/controller as anything in moving_controllers)
		if(searching[controller])
			continue
		if(!(future_path_blackboard_key in controller.blackboard))
			controller.add_blackboard_key(future_path_blackboard_key, null)
		if(!COOLDOWN_FINISHED(controller, movement_cooldown))
			continue
		COOLDOWN_START(controller, movement_cooldown, controller.movement_delay)

		if(!controller.can_move())
			continue

		var/atom/movable/movable_pawn = controller.pawn
		var/turf/target_turf = get_step_towards(movable_pawn, controller.current_movement_target)
		var/turf/end_turf = get_turf(controller.current_movement_target)
		var/advanced = TRUE
		var/turf/current_turf = get_turf(movable_pawn)

		var/mob/cliented_mob = controller.current_movement_target
		var/cliented = FALSE
		if(istype(cliented_mob))
			if(cliented_mob.client)
				cliented = TRUE

		// Check if we've moved to a lower Z-level (possibly thrown) and our path expects us to be higher
		if(length(controller.movement_path) && controller.movement_path[1])
			var/turf/next_step = controller.movement_path[1]

			// If the next step is on a higher Z-level than our current position,
			// verify that there are stairs at our current position leading up
			if(next_step.z > current_turf.z)
				// Check if there's a valid stair to go up
				var/turf/above = GET_TURF_ABOVE(current_turf)
				var/can_go_up = FALSE

				if(above && !above.density)
					// Look for stairs at current location
					for(var/obj/structure/stairs/S in current_turf.contents)
						var/turf/dest = get_step(above, S.dir)
						if(dest == next_step || get_step(dest, S.dir) == next_step)
							can_go_up = TRUE
							break

				// If we can't go up but our path expects us to, we've likely been thrown down
				// So regenerate the path from our current position
				if(!can_go_up)
					controller.movement_path = null
					controller.clear_blackboard_key(future_path_blackboard_key)
					var/datum/weakref/weak = WEAKREF(controller)
					if(weak in falling_back)
						falling_back[weak] = FALSE
					if(weak in fallback_fail)
						fallback_fail[weak] = FALSE
					continue

		// Basic movement for targets on the same z-level with no existing path
		if(end_turf?.z == movable_pawn?.z && !length(controller.movement_path) && !cliented && !always_advanced)
			advanced = FALSE
			var/can_move = controller.can_move()

			var/current_loc = get_turf(movable_pawn)
			var/hazard_ahead = ai_turf_is_hazardous(target_turf, end_turf, movable_pawn)

			// A hazard on the direct step: build a full path round it at once instead of standing still.
			if(hazard_ahead && can_move)
				advanced = TRUE
				controller.movement_path = null
				controller.clear_blackboard_key(future_path_blackboard_key)
				falling_back[WEAKREF(controller)] = TRUE

			if(!hazard_ahead && can_move)
				step_to(movable_pawn, target_turf, controller.blackboard[BB_CURRENT_MIN_MOVE_DISTANCE], controller.movement_delay)

				// Check if movement was successful
				if(current_loc != get_turf(movable_pawn))
					// Successful basic movement - reset failure counter and clear fallback state
					controller.pathing_attempts = 0
					var/datum/weakref/weak = WEAKREF(controller)
					falling_back -= weak
					fallback_fail -= weak
				else
					// Movement failed - increment failure counter
					controller.pathing_attempts++

					// Only switch to A* after multiple consecutive failures
					if(controller.pathing_attempts >= max_basic_failures)
						advanced = TRUE
						controller.movement_path = null
						controller.clear_blackboard_key(future_path_blackboard_key)
						var/datum/weakref/weak = WEAKREF(controller)
						if(!(weak in falling_back))
							falling_back |= weak
							falling_back[weak] = FALSE
						falling_back[weak] = TRUE
						SEND_SIGNAL(movable_pawn, COMSIG_AI_GENERAL_CHANGE, "Unable to Basic Move after [max_basic_failures] attempts, swapping to AStar.")

					// Check if we've exceeded maximum pathing attempts
					if(controller.pathing_attempts >= max_pathing_attempts)
						controller.CancelActions()
						SEND_SIGNAL(movable_pawn, COMSIG_AI_GENERAL_CHANGE, "Failed pathfinding cancelling.")

		if(advanced)
			var/minimum_distance = controller.max_target_distance
			// Get the minimum distance required by current behaviors
			for(var/datum/ai_behavior/iter_behavior as anything in controller.current_behaviors)
				if(iter_behavior.required_distance < minimum_distance)
					minimum_distance = iter_behavior.required_distance
			if(istype(controller.movement_target_source, /datum/action_state_manager))
				minimum_distance = 1

			if(get_dist(movable_pawn, controller.current_movement_target) <= minimum_distance)
				using_closest_approach -= WEAKREF(controller)
				continue

			var/generate_path = FALSE
			var/list/future_path = controller.blackboard[future_path_blackboard_key]
			// A path toward an out-of-reach target ends short of it and is walked to its end before the next search.
			var/out_of_reach = path_to_closest_on_fail && (WEAKREF(controller) in using_closest_approach)

			// Path following logic
			if(length(controller.movement_path))
				var/turf/last_turf = controller.movement_path[length(controller.movement_path)]
				var/turf/next_step = controller.movement_path[1]
				var/remaining_path_length = length(controller.movement_path)

				// Move to the next step in the path
				if(next_step.z != movable_pawn.z)
					// Don't teleport across Z-levels - check if there's a valid transition
					var/can_transition = FALSE

					// Check for stairs going up
					if(next_step.z > movable_pawn.z)
						for(var/obj/structure/stairs/S in current_turf.contents)
							var/turf/above = GET_TURF_ABOVE(current_turf)
							if(above)
								var/turf/dest = get_step(above, S.dir)
								if(dest == next_step)
									can_transition = TRUE
									break

					// Check for stairs going down or falling
					else if(next_step.z < movable_pawn.z)
						var/turf/below = GET_TURF_BELOW(current_turf)
						if(below == next_step)
							can_transition = TRUE
						else
							// Check if there are stairs leading down at current position
							for(var/obj/structure/stairs/S in current_turf.contents)
								var/turf/dest = get_step(below, turn(S.dir, 180))
								if(dest == next_step)
									can_transition = TRUE
									break

					// Only move if we can legitimately transition, otherwise regenerate path
					if(can_transition)
						movable_pawn.Move(next_step)
					else
						// Can't reach next step legitimately, need new path
						generate_path = TRUE
						controller.clear_blackboard_key(future_path_blackboard_key)
				else
					step_to(movable_pawn, next_step, controller.blackboard[BB_CURRENT_MIN_MOVE_DISTANCE], controller.movement_delay)

				// The path still serves while it ends within reach of the target; otherwise the target has moved away from it
				if(!out_of_reach && !path_reaches(last_turf, end_turf, minimum_distance))
					// If we have a pre-generated future path and it's relevant, use it
					if(future_path && length(future_path) && future_path[length(future_path)] == end_turf)
						controller.movement_path = future_path.Copy()
						controller.clear_blackboard_key(future_path_blackboard_key)
						SEND_SIGNAL(controller.pawn, COMSIG_AI_PATH_SWAPPED, controller.movement_path)
					else
						generate_path = TRUE
						controller.clear_blackboard_key(future_path_blackboard_key)

				// Update current path - remove steps we've completed
				var/datum/weakref/used_ref = WEAKREF(controller)
				if(!(used_ref in falling_back))
					falling_back |= used_ref
					falling_back[used_ref] = TRUE
				if(get_turf(movable_pawn) == next_step || (istype(next_step, /turf/open/openspace) && get_turf(movable_pawn) == GET_TURF_BELOW(next_step)))
					controller.movement_path.Cut(1,2)
					if(length(controller.movement_path))
						var/turf/double_checked = controller.movement_path[1]

						if(get_turf(movable_pawn) == double_checked) // Handle z-level stack issues
							controller.movement_path.Cut(1,2)

					if(!length(controller.movement_path) && falling_back[used_ref])
						falling_back[used_ref] = FALSE
						// Successfully completed A* path - allow basic movement again on next iteration
						controller.pathing_attempts = 0
				else
					if(!falling_back[used_ref])
						generate_path = TRUE
						controller.clear_blackboard_key(future_path_blackboard_key)
					else
						fallback_fail[used_ref]++
						if(fallback_fail[used_ref] >= 2)
							fallback_fail[used_ref] = 0
							generate_path = TRUE
							if(!(used_ref in falling_back))
								falling_back |= used_ref
								falling_back[used_ref] = FALSE
							falling_back[used_ref] = FALSE
							controller.clear_blackboard_key(future_path_blackboard_key)

				// If we're nearing the end of a path that ends on the target itself, preemptively generate the next path
				// Only do this if we have a valid current path and aren't already generating a future path
				if(!generate_path && last_turf == end_turf && remaining_path_length <= repath_anticipation_distance && !future_path && COOLDOWN_FINISHED(controller, repath_cooldown))
					// Target doesnt exist anymore or we picked it up already
					if(QDELETED(controller.current_movement_target) || controller.current_movement_target.loc == movable_pawn)
						continue
					COOLDOWN_START(controller, repath_cooldown, 1 SECONDS) // Shorter cooldown for anticipatory pathing
					// Generate the future path and store it in the controller's blackboard
					var/list/new_future_path = search_path(controller, minimum_distance)
					if(QDELETED(controller.pawn)) // pathfinding can sleep, and the pawn may be gone after
						continue
					controller.set_blackboard_key(future_path_blackboard_key, new_future_path)
					SEND_SIGNAL(controller.pawn, COMSIG_AI_FUTURE_PATH_GENERATED, new_future_path)
			else
				generate_path = TRUE

			// Generate a new primary path if needed
			if(generate_path)
				if(!COOLDOWN_FINISHED(controller, repath_cooldown))
					continue

				if(path_to_closest_on_fail)
					plan_closest_approach(controller, minimum_distance)
					continue

				controller.pathing_attempts++
				if(controller.pathing_attempts >= max_pathing_attempts)
					controller.CancelActions()
					SEND_SIGNAL(controller, COMSIG_AI_PATHING_FAILED)
					continue
				// Target doesnt exist anymore or we picked it up already
				if(QDELETED(controller.current_movement_target) || controller.current_movement_target.loc == movable_pawn)
					continue
				COOLDOWN_START(controller, repath_cooldown, 1.5 SECONDS) // Reduced from 2 seconds
				controller.movement_path = search_path(controller, minimum_distance)
				if(QDELETED(controller.pawn))
					continue
				// Only failed builds count toward giving up; chasing a moving target rebuilds often.
				if(length(controller.movement_path))
					controller.pathing_attempts = 0
				controller.clear_blackboard_key(future_path_blackboard_key) // Clear any future path as we have a fresh main path
				SEND_SIGNAL(controller.pawn, COMSIG_AI_PATH_GENERATED, controller.movement_path)

/// TRUE if a path ending on path_end brings the pawn as close to target_turf as AStar's mintargetdist asks.
/datum/ai_movement/hybrid_pathing/proc/path_reaches(turf/path_end, turf/target_turf, minimum_distance)
	if(!path_end || !target_turf)
		return FALSE
	if(path_end == target_turf)
		return TRUE
	return minimum_distance && path_end.z == target_turf.z && path_end.Distance3D(target_turf) <= minimum_distance

/// One A* search from the controller's pawn to its movement target, within this movement's node budget. Can sleep.
/datum/ai_movement/hybrid_pathing/proc/search_path(datum/ai_controller/controller, minimum_distance, closest_approach = FALSE)
	searching[controller] = TRUE
	var/list/path
	if(closest_approach)
		path = get_path_to_closest_approach(controller.pawn, controller.current_movement_target, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d),
			max_path_distance + 1, max_path_distance + 1, minimum_distance, adjacent = TYPE_PROC_REF(/turf, reachable_turf_ai_safe), id = controller.get_access(), max_expansions = max_path_expansions)
	else
		path = get_path_to(controller.pawn, controller.current_movement_target, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d),
			max_path_distance + 1, max_path_distance + 1, minimum_distance, adjacent = TYPE_PROC_REF(/turf, reachable_turf_ai_safe), id = controller.get_access(), max_expansions = max_path_expansions)
	searching -= controller
	return path

/**
 * Paths toward the controller's target, or toward the reachable turf closest to it when the target is out of reach.
 *
 * Such a partial path is walked to its end before the next search. Where no step brings the pawn closer, it stays,
 * waiting longer after each fruitless search, so its behaviors can break through whatever blocks the way.
 */
/datum/ai_movement/hybrid_pathing/proc/plan_closest_approach(datum/ai_controller/controller, minimum_distance)
	var/atom/movable/movable_pawn = controller.pawn
	var/atom/target = controller.current_movement_target
	// Target doesnt exist anymore or we picked it up already
	if(QDELETED(target) || target.loc == movable_pawn)
		return
	var/datum/weakref/weak_controller = WEAKREF(controller)
	if(using_closest_approach[weak_controller] > world.time)
		return
	COOLDOWN_START(controller, repath_cooldown, 1.5 SECONDS)
	var/list/path = search_path(controller, minimum_distance, closest_approach = TRUE)
	// The search can sleep; its result is stale if the pawn, the target or the controller's goal changed meanwhile.
	if(QDELETED(movable_pawn) || QDELETED(target) || controller.current_movement_target != target)
		return
	controller.clear_blackboard_key(future_path_blackboard_key)
	if(!length(path))
		controller.movement_path = null
		controller.pathing_attempts++
		using_closest_approach[weak_controller] = world.time + min(HYBRID_STALLED_REPATH_DELAY * 2 ** (controller.pathing_attempts - 1), HYBRID_STALLED_REPATH_DELAY_MAX)
		if(controller.pathing_attempts >= max_pathing_attempts)
			controller.CancelActions()
			SEND_SIGNAL(controller, COMSIG_AI_PATHING_FAILED)
		return
	controller.pathing_attempts = 0
	controller.movement_path = path
	if(path_reaches(path[length(path)], get_turf(target), minimum_distance))
		using_closest_approach -= weak_controller
	else
		using_closest_approach[weak_controller] = 0
	SEND_SIGNAL(movable_pawn, COMSIG_AI_PATH_GENERATED, path)

#undef HYBRID_STALLED_REPATH_DELAY
#undef HYBRID_STALLED_REPATH_DELAY_MAX
