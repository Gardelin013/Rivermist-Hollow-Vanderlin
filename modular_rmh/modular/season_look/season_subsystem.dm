/// Keeps the ground and tree leaves of the weather levels in the look of the current season.
SUBSYSTEM_DEF(season)
	name = "Season Look"
	init_order = INIT_ORDER_OUTDOOR_EFFECTS - 1
	flags = SS_BACKGROUND
	wait = 1
	runlevels = RUNLEVEL_LOBBY | RUNLEVELS_DEFAULT

	/// Z-levels whose look follows the season.
	var/list/look_levels = list()
	/// Whether the ground has the snowy look; null until a sweep finishes.
	var/applied_snowy
	/// SEASON_LEAVES_* look of the leaves; null until a sweep finishes.
	var/applied_leaves

	/// While TRUE the map keeps the look it has, whatever the season becomes.
	var/look_frozen = FALSE
	var/sweeping = FALSE
	/// Ground look the running sweep applies.
	var/target_snowy
	/// Leaf look the running sweep applies.
	var/target_leaves
	/// Whether the running sweep changes the ground, the leaves, or both.
	var/sweep_ground = FALSE
	var/sweep_leaves = FALSE
	/// Levels the running sweep has not started yet.
	var/list/levels_left
	/// Level being swept, and the next turf on it.
	var/sweep_z
	var/sweep_x
	var/sweep_y
	/// REALTIMEOFDAY when the running sweep did its first work; null while it waits. The world sleeps with nobody connected.
	var/sweep_started
	var/converted_snowy = 0
	var/converted_green = 0
	var/leaves_changed = 0

	/// Natural floor type to its snowy sibling. Paving is left out: streets stay as mapped in winter.
	var/list/snowy_types = list(
		/turf/open/floor/grass = /turf/open/floor/grass/cold/winter,
		/turf/open/floor/grass/healthy = /turf/open/floor/grass/cold/winter,
		/turf/open/floor/grass/mixyel = /turf/open/floor/grass/cold/winter,
		/turf/open/floor/grass/red = /turf/open/floor/grass/cold/winter,
		/turf/open/floor/grass/yel = /turf/open/floor/grass/cold/winter,
		/turf/open/floor/grass/cold = /turf/open/floor/grass/cold/winter,
		/turf/open/floor/dirt = /turf/open/floor/dirt/snowy,
		/turf/open/floor/dirt/road = /turf/open/floor/dirt/road/snowy,
	)
	/// Snowy floor type to the type it takes in the green look when it does not remember one. Includes snowy paving.
	var/list/bare_types = list(
		/turf/open/floor/grass/cold/winter = /turf/open/floor/grass/healthy,
		/turf/open/floor/dirt/snowy = /turf/open/floor/dirt,
		/turf/open/floor/dirt/road/snowy = /turf/open/floor/dirt/road,
		/turf/open/floor/cobblerock/snow = /turf/open/floor/cobblerock,
		/turf/open/floor/cobble/snow = /turf/open/floor/cobble,
	)
	/// Leaf kind to leaf look to list(icon, icon state, ...).
	var/list/leaf_appearances = list(
		SEASON_LEAF_CENTER = list(
			SEASON_LEAVES_GREEN = list('icons/roguetown/misc/tree.dmi', "center-leaf1", "center-leaf2"),
			SEASON_LEAVES_COLD = list('icons/roguetown/misc/tree.dmi', "center-leaf-cold1"),
			SEASON_LEAVES_AUTUMN = list('modular_rmh/icons/roguetown/misc/tree_seasons.dmi', "leaf-fall-1", "leaf-fall-2"),
		),
		SEASON_LEAF_CORNER = list(
			SEASON_LEAVES_GREEN = list('icons/roguetown/misc/tree.dmi', "corner-leaf1", "corner-leaf2"),
			SEASON_LEAVES_COLD = list('icons/roguetown/misc/tree.dmi', "corner-leaf-cold1"),
			SEASON_LEAVES_AUTUMN = list('modular_rmh/icons/roguetown/misc/tree_seasons.dmi', "cornerleaf-fall-1", "cornerleaf-fall-2"),
		),
	)

/datum/controller/subsystem/season/Initialize(start_timeofday)
	for(var/z in SSmapping.levels_by_trait(ZTRAIT_WEATHER_STUFF))
		if(SSmapping.level_trait(z, ZTRAIT_IGNORE_WEATHER_TRAIT) || SSmapping.level_trait(z, ZTRAIT_SEASON_LOCKED))
			continue
		look_levels += z
	. = ..()
	if(!length(look_levels))
		can_fire = FALSE
		log_world("Season look: off on [SSmapping.config.map_name]. No z-level has the \"[ZTRAIT_WEATHER_STUFF]\" trait in [SSmapping.config.config_filename], so the ground and leaves keep their mapped look and snow does not settle.")
		return
	check_season()

/datum/controller/subsystem/season/Recover()
	look_levels = SSseason.look_levels
	applied_snowy = SSseason.applied_snowy
	applied_leaves = SSseason.applied_leaves

/datum/controller/subsystem/season/stat_entry(msg)
	if(!length(look_levels))
		msg = "Off: no level with the weather trait"
	else if(sweeping)
		msg = "Sweeping Z[sweep_z || "-"] row [sweep_y || "-"], [length(levels_left)] levels left"
	else
		msg = "Ground: [isnull(applied_snowy) ? "-" : (applied_snowy ? "snowy" : "green")], leaves: [applied_leaves || "-"]"
	return ..()

/// SEASON_LEAVES_* look for a SEASON_* value.
/datum/controller/subsystem/season/proc/get_leaf_look(season)
	switch(season)
		if(SEASON_WINTER)
			return SEASON_LEAVES_COLD
		if(SEASON_AUTUMN)
			return SEASON_LEAVES_AUTUMN
	return SEASON_LEAVES_GREEN

/// The holiday whose decorations stand now, as a /datum/decor_holiday, or null when there is none.
/// It follows the real date unless the config or the Set Holiday Decorations verb says otherwise.
/datum/controller/subsystem/season/proc/get_active_holiday()
	RETURN_TYPE(/datum/decor_holiday)
	for(var/id in GLOB.decor_holidays)
		if(is_decor_holiday_active(id))
			return GLOB.decor_holidays[id]
	return null

/// Starts a sweep when the current season wants a look that is neither applied nor being applied.
/datum/controller/subsystem/season/proc/check_season()
	if(!initialized || look_frozen || !length(look_levels))
		return
	var/season = get_current_season()
	var/snowy = season == SEASON_WINTER
	var/leaves = get_leaf_look(season)
	if(sweeping)
		if(snowy == target_snowy && leaves == target_leaves)
			return
		// The swept part has the old target, so the restarted sweep does both passes everywhere.
		applied_snowy = null
		applied_leaves = null
	else if(snowy == applied_snowy && leaves == applied_leaves)
		return
	start_sweep(snowy, leaves)

/datum/controller/subsystem/season/proc/start_sweep(snowy, leaves)
	sweep_ground = isnull(applied_snowy) || snowy != applied_snowy
	sweep_leaves = isnull(applied_leaves) || leaves != applied_leaves
	target_snowy = snowy
	target_leaves = leaves
	levels_left = look_levels.Copy()
	sweep_z = null
	sweep_started = null
	converted_snowy = 0
	converted_green = 0
	leaves_changed = 0
	sweeping = TRUE
	can_fire = TRUE

/datum/controller/subsystem/season/fire(resumed)
	if(!sweeping)
		can_fire = FALSE
		return
	if(isnull(sweep_started))
		sweep_started = REALTIMEOFDAY
	var/max_x = world.maxx
	var/max_y = world.maxy
	while(sweeping)
		if(!sweep_z)
			if(!length(levels_left))
				finish_sweep()
				return
			sweep_z = levels_left[length(levels_left)]
			levels_left.len--
			sweep_x = 1
			sweep_y = 1
		while(sweep_y <= max_y)
			var/turf/target = locate(sweep_x, sweep_y, sweep_z)
			if(++sweep_x > max_x)
				sweep_x = 1
				sweep_y++
			sweep_turf(target)
			if(MC_TICK_CHECK)
				return
		sweep_z = null

/datum/controller/subsystem/season/proc/sweep_turf(turf/target)
	if(sweep_leaves)
		for(var/obj/structure/flora/flora in target)
			if(flora.apply_season_leaves(target_leaves))
				leaves_changed++
	if(sweep_ground && apply_ground_look(target, target_snowy))
		if(target_snowy)
			converted_snowy++
		else
			converted_green++

/datum/controller/subsystem/season/proc/finish_sweep()
	sweeping = FALSE
	can_fire = FALSE
	applied_snowy = target_snowy
	applied_leaves = target_leaves
	levels_left = null
	var/seconds = (REALTIMEOFDAY - sweep_started) / 10
	log_world("Season look: [target_snowy ? "snowy" : "green"] ground, [target_leaves] leaves on [length(look_levels)] levels: [converted_snowy] turfs made snowy, [converted_green] made green, [leaves_changed] tree parts changed in [seconds] seconds.")

/// Gives flora made after the map loaded the leaves of the season.
/datum/controller/subsystem/season/proc/catch_up_flora(obj/structure/flora/flora)
	var/leaves = sweeping ? target_leaves : applied_leaves
	if(leaves && (flora.z in look_levels))
		flora.apply_season_leaves(leaves)
