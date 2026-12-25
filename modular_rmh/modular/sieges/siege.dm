/// Sieges still gathering; their horde jobs join at the staging turfs.
GLOBAL_LIST_EMPTY(active_sieges)

#define SIEGE_POLL_TIME (45 SECONDS)
/// Procedural staging lies this many tiles from the objective.
#define SIEGE_STAGING_MIN_DISTANCE 35
#define SIEGE_STAGING_MAX_DISTANCE 65
#define SIEGE_STAGING_ATTEMPTS 50
/// Raiders spread over open turfs this far from the rally point.
#define SIEGE_STAGING_SPREAD 3
/// Nobody living with a client may stand this close to a procedural rally point.
#define SIEGE_STAGING_UNSEEN_RANGE 10
/// How long the AI raiders hold the objective before breaking ranks.
#define SIEGE_OCCUPY_TIME (3 MINUTES)
/// Longest route, in steps, planned from the gathering point to the objective.
#define SIEGE_ROUTE_MAX_STEPS 400
/// Most nodes the route search may expand. A shut objective would otherwise have it search everything within SIEGE_ROUTE_MAX_STEPS.
#define SIEGE_ROUTE_MAX_EXPANSIONS 20000
/// Steps between march waypoints; raider pathing gives up past about a hundred tiles.
#define SIEGE_ROUTE_LEG 30

/// Where a siege horde gathers. Each siege picks one; without any, a quiet spot in the open land around the town is used.
/obj/effect/landmark/siege_start
	name = "siege staging point"
	icon_state = MAP_SWITCH("", "generic_event")

/// What a siege horde marches on. Without one, the horde marches on the middle of the town streets.
/obj/effect/landmark/siege_objective
	name = "siege objective"
	icon_state = MAP_SWITCH("", "generic_event")

/// One horde: calls ghosts and the lobby, gathers outside the town, and sends AI raiders marching on it.
/datum/siege
	/// How announcements name the horde.
	var/horde_name
	/// Job given to those who answer the call.
	var/datum/job/horde_job
	/// AI raider typepaths and their pick weights.
	var/list/npc_types
	/// Living defenders per raider when sizing the horde.
	var/defenders_per_raider = 3
	/// Horde size bounds, counting volunteers and AI raiders.
	var/min_horde = 3
	var/max_horde = 10
	/// AI raiders spawned however many volunteer, so the march always has a core.
	var/min_npcs = 2
	/// Turf the horde marches on.
	var/turf/objective
	/// Turfs the horde gathers on.
	var/list/turf/staging_turfs

/datum/siege/New(horde_name, datum/world_trait/siege_trait, datum/job/horde_job_type, list/npc_types, join_window)
	src.horde_name = horde_name
	horde_job = SSjob.GetJobType(horde_job_type)
	if(!horde_job)
		stack_trace("Siege [horde_name] has no job datum for [horde_job_type].")
		qdel(src)
		return
	src.npc_types = npc_types
	objective = find_siege_objective()
	staging_turfs = find_siege_staging(objective)
	if(!length(staging_turfs))
		message_admins("The [horde_name] found no place to gather. Volunteers will arrive at the usual arrival points and no AI raiders will spawn. Map a siege staging point to fix this.")
		log_game("Siege: [horde_name] found no staging turfs.")
	GLOB.active_sieges += src
	// The trait opens the horde job in the latejoin menu for as long as the horde gathers.
	SSmapping.add_world_trait(siege_trait, join_window)
	addtimer(CALLBACK(src, PROC_REF(stop_gathering)), join_window, TIMER_DELETE_ME)
	INVOKE_ASYNC(src, PROC_REF(call_horde))

/datum/siege/Destroy(force)
	GLOB.active_sieges -= src
	horde_job = null
	npc_types = null
	objective = null
	staging_turfs = null
	return ..()

/datum/siege/proc/stop_gathering()
	qdel(src)

/// Polls ghosts and the lobby, then spawns volunteers and AI raiders and sends the raiders marching.
/datum/siege/proc/call_horde()
	var/list/volunteers = pollCandidates(
		"The [horde_name] gathers to march on [SSmapping.config.map_name]. Will you join it?",
		horde_job.title,
		poll_time = SIEGE_POLL_TIME,
		ignore_category = POLL_IGNORE_SIEGE,
		group = get_siege_candidates(),
	)
	if(QDELETED(src))
		return
	var/defenders = get_active_player_count(alive_check = TRUE, afk_check = TRUE, human_check = TRUE)
	for(var/mob/dead/volunteer as anything in volunteers)
		INVOKE_ASYNC(src, PROC_REF(spawn_volunteer), volunteer)
	if(!length(staging_turfs))
		return

	var/horde_size = clamp(CEILING(defenders / defenders_per_raider, 1), min_horde, max_horde)
	var/list/mob/living/npc_raiders = spawn_npc_raiders(max(horde_size - length(volunteers), min_npcs))
	announce_arrival()
	var/list/turf/route = list()
	if(length(npc_raiders) && objective)
		route = plan_siege_route(npc_raiders[1], objective)
		new /datum/wave_defense_coordinator(
			wave_mobs = npc_raiders,
			occupy_duration = SIEGE_OCCUPY_TIME,
			on_complete = CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(report_siege_march), horde_name, TRUE),
			on_failed = CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(report_siege_march), horde_name, FALSE),
			points = route,
			pass_through_waypoints = TRUE,
		)
	message_admins("The [horde_name] gathered at [ADMIN_VERBOSEJMP(staging_turfs[1])] with [length(volunteers)] volunteer(s) and [length(npc_raiders)] AI raider(s), marching on [ADMIN_VERBOSEJMP(objective)] by [length(route)] waypoint(s).")
	log_game("Siege: [horde_name] gathered at [AREACOORD(staging_turfs[1])] with [length(volunteers)] volunteer(s) and [length(npc_raiders)] AI raider(s), [length(route)] waypoint(s).")

/// Ghosts and lobby players who take role calls, minus ghosts whose bodies still live.
/datum/siege/proc/get_siege_candidates()
	var/list/candidates = list()
	for(var/mob/dead/candidate as anything in get_ghost_poll_pool())
		if(isobserver(candidate) && !ghost_can_join_siege(candidate))
			continue
		candidates += candidate
	return candidates

/// Takes a volunteer through the lobby into the horde job; spectating does not hold them back.
/datum/siege/proc/spawn_volunteer(mob/dead/volunteer)
	if(QDELETED(volunteer) || !volunteer.client)
		return
	var/client/volunteer_client = volunteer.client
	var/job_title = horde_job.title
	var/marching_dir = (objective && length(staging_turfs)) ? dir2text(get_dir(staging_turfs[1], objective)) : null
	var/mob/dead/new_player/lobby_mob = volunteer
	if(isobserver(volunteer))
		var/mob/dead/observer/ghost = volunteer
		lobby_mob = ghost.send_to_lobby()
	if(!istype(lobby_mob))
		return
	// Login can wait on the database before the lobby mob gets its mind.
	for(var/i in 1 to 10)
		if(QDELETED(lobby_mob) || lobby_mob.mind)
			break
		sleep(0.5 SECONDS)
	if(QDELETED(lobby_mob) || !lobby_mob.mind)
		return
	lobby_mob.AttemptLateSpawn(job_title, ignore_spectate_delay = TRUE)
	if(marching_dir && isliving(volunteer_client?.mob))
		to_chat(volunteer_client.mob, span_userdanger("The horde gathers here. [SSmapping.config.map_name] lies to the [marching_dir]."))

/datum/siege/proc/spawn_npc_raiders(count)
	var/list/mob/living/raiders = list()
	if(!length(npc_types))
		return raiders
	for(var/i in 1 to count)
		var/raider_type = pickweight(npc_types)
		var/mob/living/raider = new raider_type(pick(staging_turfs))
		if(raider.ai_controller)
			raiders += raider
	return raiders

/datum/siege/proc/announce_arrival()
	var/direction = objective && dir2text(get_dir(objective, staging_turfs[1]))
	priority_announce("The [horde_name] has been sighted [direction ? "to the [direction]" : "nearby"]!", "", 'sound/misc/evilevent.ogg')

/// Waypoints every SIEGE_ROUTE_LEG steps along the raider's path to the objective, ending on it.
/// A shut objective yields a path to the closest reachable turf, where the raiders start breaking in.
/// The route avoids the same hazards as the raiders' own pathing, so they can follow it.
/proc/plan_siege_route(mob/living/raider, turf/objective)
	var/list/turf/path = get_path_to_closest_approach(raider, objective, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d),
		SIEGE_ROUTE_MAX_STEPS, SIEGE_ROUTE_MAX_STEPS, 1, adjacent = TYPE_PROC_REF(/turf, reachable_turf_ai_safe),
		id = raider.ai_controller?.get_access(), max_expansions = SIEGE_ROUTE_MAX_EXPANSIONS)
	var/list/turf/route = list()
	for(var/index in SIEGE_ROUTE_LEG to length(path) - SIEGE_ROUTE_LEG step SIEGE_ROUTE_LEG)
		route += path[index]
	route += objective
	return route

/proc/report_siege_march(horde_name, reached_objective, datum/wave_defense_coordinator/coordinator)
	var/outcome = reached_objective ? "took and held their objective" : "were wiped out or lost"
	message_admins("The AI raiders of the [horde_name] [outcome].")
	log_game("Siege: AI raiders of the [horde_name] [outcome].")

/// Scrying eyes, admin ghosts and anyone whose body still lives stay out of the horde.
/proc/ghost_can_join_siege(mob/dead/observer/ghost)
	if(istype(ghost, /mob/dead/observer/rogue/arcaneeye) || CONFIG_GET(flag/norespawn))
		return FALSE
	var/mob/living/body = ghost.mind?.current
	return !(isliving(body) && body.stat != DEAD)

/// A staging turf of the gathering siege whose horde job is exactly this type, or null.
/proc/get_siege_spawn_turf(job_type)
	for(var/datum/siege/siege as anything in GLOB.active_sieges)
		if(siege.horde_job?.type == job_type && length(siege.staging_turfs))
			return pick(siege.staging_turfs)
	return null

/// The town's ground level: the z-level holding most arrival points.
/proc/get_siege_town_z()
	var/list/arrivals_by_z = list()
	for(var/turf/arrival as anything in SSjob.latejoin_trackers)
		arrivals_by_z["[arrival.z]"] += 1
	var/town_z
	var/most_arrivals = 0
	for(var/z_text in arrivals_by_z)
		if(arrivals_by_z[z_text] > most_arrivals)
			most_arrivals = arrivals_by_z[z_text]
			town_z = text2num(z_text)
	if(town_z)
		return town_z
	var/obj/effect/landmark/observer_start/observer_spot = locate() in GLOB.landmarks_list
	return observer_spot?.z

/// A mapped objective, else the open street nearest the middle of the town's outdoor streets.
/proc/find_siege_objective()
	var/list/turf/marked = list()
	for(var/obj/effect/landmark/siege_objective/mark in GLOB.landmarks_list)
		marked += get_turf(mark)
	if(length(marked))
		return pick(marked)

	var/town_z = get_siege_town_z()
	if(!town_z)
		return null
	var/list/turf/streets = list()
	var/sum_x = 0
	var/sum_y = 0
	for(var/area/outdoors/town/town_area in GLOB.areas)
		for(var/turf/open/floor/street in town_area.get_turfs_by_zlevel(town_z))
			streets += street
			sum_x += street.x
			sum_y += street.y
	if(!length(streets))
		return null

	var/mid_x = sum_x / length(streets)
	var/mid_y = sum_y / length(streets)
	var/turf/objective
	var/best_distance = INFINITY
	for(var/turf/street as anything in streets)
		var/distance = (street.x - mid_x) ** 2 + (street.y - mid_y) ** 2
		if(distance < best_distance && !street.is_blocked_turf(TRUE))
			objective = street
			best_distance = distance
	return objective

/// Around a mapped staging point, else around a quiet spot in the open land at marching distance from the objective.
/proc/find_siege_staging(turf/objective)
	var/list/turf/marked = list()
	for(var/obj/effect/landmark/siege_start/mark in GLOB.landmarks_list)
		marked += get_turf(mark)
	if(length(marked))
		return get_siege_staging_spread(pick(marked))
	if(!objective)
		return list()

	for(var/attempt in 1 to SIEGE_STAGING_ATTEMPTS)
		var/angle = rand(0, 359)
		var/distance = rand(SIEGE_STAGING_MIN_DISTANCE, SIEGE_STAGING_MAX_DISTANCE)
		var/turf/rally = locate(objective.x + round(distance * cos(angle)), objective.y + round(distance * sin(angle)), objective.z)
		if(is_siege_staging_turf(rally))
			return get_siege_staging_spread(rally)
	return list()

/// Open land outside the town, out of reach of anyone living with a client.
/proc/is_siege_staging_turf(turf/candidate)
	if(!isfloorturf(candidate) || candidate.is_blocked_turf(TRUE))
		return FALSE
	var/area/candidate_area = get_area(candidate)
	if(!istype(candidate_area, /area/outdoors) || candidate_area.town_area)
		return FALSE
	if(istype(candidate_area, /area/outdoors/town) || istype(candidate_area, /area/outdoors/exposed) || istype(candidate_area, /area/outdoors/mountains))
		return FALSE
	for(var/mob/living/watcher in GLOB.player_list)
		if(watcher.z == candidate.z && get_dist(watcher, candidate) <= SIEGE_STAGING_UNSEEN_RANGE)
			return FALSE
	return TRUE

/// The rally point and the open turfs around it.
/proc/get_siege_staging_spread(turf/rally)
	var/list/turf/spread = list(rally)
	for(var/turf/open/floor/nearby in range(SIEGE_STAGING_SPREAD, rally))
		if(nearby != rally && !nearby.is_blocked_turf(TRUE))
			spread += nearby
	return spread

/datum/job/skeleton/get_latejoin_spawn_point()
	return get_siege_spawn_turf(type) || ..()

/datum/job/goblin/get_latejoin_spawn_point()
	return get_siege_spawn_turf(type) || ..()

/datum/job/rousman/get_latejoin_spawn_point()
	return get_siege_spawn_turf(type) || ..()

#undef SIEGE_POLL_TIME
#undef SIEGE_STAGING_MIN_DISTANCE
#undef SIEGE_STAGING_MAX_DISTANCE
#undef SIEGE_STAGING_ATTEMPTS
#undef SIEGE_STAGING_SPREAD
#undef SIEGE_STAGING_UNSEEN_RANGE
#undef SIEGE_OCCUPY_TIME
#undef SIEGE_ROUTE_MAX_STEPS
#undef SIEGE_ROUTE_MAX_EXPANSIONS
#undef SIEGE_ROUTE_LEG
