/// Keep USE first. The normal linker still has its calibration buffer and
/// middle-click disassembly. Only the two explicit intents move equipment.
/obj/item/contraption/linker
	possible_item_intents = list(/datum/intent/use, /datum/intent/use/furniture/unanchor, /datum/intent/use/furniture/anchor)

/obj/item/contraption/linker/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_ITEM_INTERACTING_WITH_ATOM, PROC_REF(use_furniture_intent))

/obj/item/contraption/linker/get_mechanics_examine(mob/user)
	. = ..()
	. += "USE links machines. MOVE disconnects a machine so you can GRAB it with an empty hand. ATTACH reconnects it at its new location."

/obj/proc/has_engineering_fasteners()
	if(resistance_flags & INDESTRUCTIBLE)
		return FALSE
	var/static/list/workstations = typecacheof(list(
		/obj/machinery/artificer_table,
		/obj/machinery/anvil,
		/obj/machinery/light/fueled/smelter,
	))
	return type == /obj/machinery/light/fueled/forge || is_type_in_typecache(src, workstations)

/obj/structure/has_engineering_fasteners()
	if((resistance_flags & INDESTRUCTIBLE) || (flags_1 & NODECONSTRUCT_1))
		return FALSE
	if(rotation_structure || accepts_water_input || istype(src, /obj/structure/redstone))
		return TRUE
	if(redstone_structure)
		return !redstone_id && !istype(src, /obj/structure/lever/hidden) && !istype(src, /obj/structure/lever/wall) && !istype(src, /obj/structure/door/secret)
	var/static/list/other_devices = typecacheof(list(
		/obj/structure/fluid_drain,
		/obj/structure/roller_sorter,
		/obj/structure/table/wood/cooling,
		/obj/structure/chem_separator,
		/obj/structure/grindwheel,
	))
	return is_type_in_typecache(src, other_devices)

// Only player-built bars and hatches can be lifted out of the floor.
/obj/structure/bars
	var/bolted_by_builder = FALSE

/obj/structure/bars/OnCrafted(dirin, mob/user)
	. = ..()
	bolted_by_builder = TRUE

/obj/structure/bars/has_engineering_fasteners()
	return bolted_by_builder

/obj/structure/floordoor
	var/bolted_by_builder = FALSE

/obj/structure/floordoor/OnCrafted(dirin, mob/user)
	. = ..()
	bolted_by_builder = TRUE

/obj/structure/floordoor/has_engineering_fasteners()
	return bolted_by_builder

/proc/engineering_placement_blocker(turf/location, device_type, needs_pipe)
	if(needs_pipe && !installed_water_pipe(location))
		return "I need a secured pipe here."
	for(var/obj/structure/other in location)
		if(!other.anchored)
			continue
		if(other.rotation_structure && !ispath(device_type, /obj/structure/water_pipe))
			return "There is already a drive component here."
		if(other.accepts_water_input && !ispath(device_type, /obj/structure/rotation_piece))
			if(!needs_pipe || !istype(other, /obj/structure/water_pipe))
				return "The plumbing here is in the way."
		if(istype(other, device_type))
			return "There is already [other] here."

/obj/structure/furniture_placement_blocker()
	if(rotation_structure || accepts_water_input || istype(src, /obj/structure/fluid_drain))
		var/needs_pipe = istype(src, /obj/structure/pressurizer) || istype(src, /obj/structure/sprinkler) || istype(src, /obj/structure/fluid_drain)
		return engineering_placement_blocker(loc, type, needs_pipe)
	for(var/obj/structure/other in loc)
		if(other.anchored && other.type == type && has_engineering_fasteners())
			return "There is already [other] here."
	return ..()

/// Detach before travelling, not once per step. The rotation network relies on
/// the old coordinates to split a drive into its remaining connected groups.
/obj/structure/proc/on_fasteners_changed(secure)
	if(rotation_structure)
		if(secure)
			set_connection_dir()
			find_rotation_network()
			if(QDELETED(src))
				return
		else
			if(rotation_network)
				var/datum/rotation_network/previous = rotation_network
				previous.remove_connection(src)
				previous.reassess_group(src)
			dpdir = NONE
			segment = null
			if(stress_generator)
				last_stress_generation = 0
				rotation_direction = null
				rotations_per_minute = 0
	if(accepts_water_input)
		if(secure)
			setup_water()
		else
			disconnect_water()

/obj/structure/water_dam/furniture_move_blocker()
	if(blocking)
		return "I need to open the dam first."
	return ..()

/obj/structure/fake_machine/technician_workshop/has_engineering_fasteners()
	return TRUE

/obj/structure/fake_machine/technician_workshop/furniture_move_blocker()
	if(is_crafting || active_operation_kind)
		return "I need to wait for the workbench to finish."
	return ..()

/obj/structure/fake_machine/technician_workshop/on_fasteners_changed(secure)
	if(secure)
		bind_workshop_surface()
	else
		SStgui.close_uis(src)
		unbind_workshop_surface()
	..()

/obj/structure/pottery_lathe/furniture_move_blocker()
	if(in_progress)
		return "I need to finish the pottery first."
	return ..()

/obj/structure/steam_recharger/furniture_move_blocker()
	if(placed_mob || placed_atom || doing)
		return "I need to empty the injector first."
	return ..()

/obj/structure/orphan_smasher/furniture_move_blocker()
	if(working)
		return "I need to stop the auto anvil first."
	return ..()

/obj/structure/orphan_smasher/furniture_placement_blocker()
	var/turf/destination = get_step(src, EAST)
	if(bin && (!isopenturf(destination) || isopenspace(destination) || destination.is_blocked_turf(TRUE) || (locate(/obj/structure/material_bin) in destination)))
		return "I need room for the hopper to the east."
	return ..()

/obj/structure/orphan_smasher/on_fasteners_changed(secure)
	if(bin)
		bin.forceMove(secure ? get_step(src, EAST) : src)
	..()

/proc/installed_cart_rail(turf/location)
	for(var/obj/structure/minecart_rail/rail in location)
		if(rail.anchored && !QDELETED(rail))
			return rail
	return null

/obj/structure/minecart_rail/furniture_move_blocker()
	if(locate(/obj/structure/closet/crate/miningcar) in loc)
		return "I need to move the cart off the track first."
	return ..()

/obj/structure/minecart_rail/on_fasteners_changed(secure)
	if(secure)
		move_resist = initial(move_resist)
		set_minecart_dirs()
	else
		move_resist = MOVE_RESIST_DEFAULT
		minecart_dirs = NONE
	..()

/obj/structure/roller/on_fasteners_changed(secure)
	if(!secure)
		for(var/obj/structure/roller/other in connected_rollers)
			other.connected_rollers -= src
		connected_rollers.Cut()
		for(var/obj/structure/roller_sorter/sorter in loc)
			if(sorter.parent_roller == src)
				sorter.forceMove(src)
	..()
	if(secure)
		build_roller_chain()
		for(var/obj/structure/roller/other in get_step(src, REVERSE_DIR(movedir)))
			other.build_roller_chain()
		for(var/obj/structure/roller_sorter/sorter in contents)
			sorter.forceMove(loc)

/obj/structure/roller_sorter/furniture_placement_blocker()
	var/obj/structure/roller/roller = locate() in loc
	if(!roller?.anchored)
		return "I need a secured roller here."
	return ..()

/obj/structure/roller_sorter/on_fasteners_changed(secure)
	parent_roller = secure ? (locate(/obj/structure/roller) in loc) : null
	..()

/// Loose pipes can pass through an operating installation without joining it.
/proc/installed_water_pipe(turf/location)
	for(var/obj/structure/water_pipe/pipe in location)
		if(pipe.anchored && !QDELETED(pipe))
			return pipe
	return null

/obj/structure/proc/disconnect_water()
	if(output && output.taking_from == src)
		output.remove_provider(output.carrying_reagent, 0)
	for(var/direction in GLOB.cardinals)
		var/obj/structure/water_pipe/pipe = installed_water_pipe(get_step(src, direction))
		if(pipe && !installed_water_pipe(get_turf(src)))
			pipe.unset_connection(REVERSE_DIR(direction))
	input = null
	output = null

/obj/structure/water_pipe/furniture_move_blocker()
	if(anchored)
		for(var/obj/structure/fixture in range(1, src))
			if(istype(fixture, /obj/structure/pressurizer))
				var/obj/structure/pressurizer/booster = fixture
				if(booster.connected_pipe == src)
					return "I need to detach [booster] first."
			if(istype(fixture, /obj/structure/sprinkler))
				var/obj/structure/sprinkler/head = fixture
				if(head.connected_pipe == src)
					return "I need to detach [head] first."
			if(istype(fixture, /obj/structure/fluid_drain))
				var/obj/structure/fluid_drain/drain = fixture
				if(drain.connected_pipe == src)
					return "I need to detach [drain] first."
	return ..()

/obj/structure/water_pipe/on_fasteners_changed(secure)
	if(secure)
		connect_pipe()
		return
	if(taking_from)
		remove_provider(carrying_reagent, 0)
	disconnect_pipe(get_turf(src))
	for(var/connection in connected)
		connected[connection] = 0
	providers.Cut()
	carrying_reagent = null
	water_pressure = 0
	check_id = 0
	update_appearance(UPDATE_OVERLAYS)

/obj/structure/water_vent/disconnect_water()
	QDEL_NULL(water_spewer)
	..()

/obj/structure/pressurizer/on_fasteners_changed(secure)
	if(!secure && connected_pipe)
		clear_pipe()
	..()
	if(secure && !QDELETED(src))
		find_connected_pipe()

/obj/structure/fluid_drain/on_fasteners_changed(secure)
	if(secure)
		find_connected_pipe()
		active = TRUE
		START_PROCESSING(SSobj, src)
	else
		STOP_PROCESSING(SSobj, src)
		if(connected_pipe && connected_pipe.taking_from == src)
			connected_pipe.remove_provider(current_providing_reagent, 0)
		connected_pipe = null
		current_providing_reagent = null
		providing_pressure = 0
		active = FALSE
	..()

/obj/structure/sprinkler/on_fasteners_changed(secure)
	if(secure)
		connected_pipe = installed_water_pipe(get_turf(src))
		START_PROCESSING(SSobj, src)
	else
		STOP_PROCESSING(SSobj, src)
		connected_pipe = null
		current_reagent = null
		water_pressure = 0
		active = FALSE
	..()

/// Local wire networks depend on position. Explicit links stored in the
/// engineering wrench refer to objects and stay intact across a move.
/obj/structure/redstone/on_fasteners_changed(secure)
	..()
	if(secure)
		schedule_network_update()
	else
		power_level = 0
		update_queue -= src
		update_appearance(UPDATE_OVERLAYS)
	for(var/obj/structure/redstone/neighbor in get_network_neighbors() | get_power_output_neighbors())
		if(neighbor.anchored)
			neighbor.schedule_network_update()

/obj/structure/redstone/pressure_plate/on_fasteners_changed(secure)
	if(secure)
		RegisterSignal(loc, COMSIG_ATOM_ENTERED, PROC_REF(on_entered))
		RegisterSignal(loc, COMSIG_TURF_EXITED, PROC_REF(on_exited))
		for(var/atom/movable/occupant in loc)
			if(should_count_object(occupant))
				current_occupants[occupant] = TRUE
		check_activation()
	else
		UnregisterSignal(loc, list(COMSIG_ATOM_ENTERED, COMSIG_TURF_EXITED))
		current_occupants.Cut()
		active = FALSE
	..()

/obj/structure/redstone/observer/on_fasteners_changed(secure)
	if(secure)
		update_observing_turf()
		register_observation_signals()
	else
		unregister_observation_signals()
		observing_turf = null
		pulsing = FALSE
	..()

/obj/structure/redstone/tripwire_hook/on_fasteners_changed(secure)
	if(secure)
		find_connection()
	else
		if(connected_hook)
			connected_hook.connected_hook = null
			connected_hook.clear_tripwire()
			connected_hook = null
		clear_tripwire()
		triggered = FALSE
	..()

/obj/structure/redstone/piston/furniture_move_blocker()
	if(extended || extending)
		return "I need to retract the piston first."
	return ..()

/obj/structure/redstone/piston/on_fasteners_changed(secure)
	head?.forceMove(secure ? loc : src)
	..()

/obj/structure/redstone/repeater/on_fasteners_changed(secure)
	if(!secure)
		scheduled_state = -1
		pending_turn_off = FALSE
		output_active = FALSE
		last_input_state = FALSE
		locked = FALSE
	..()

/obj/structure/redstone/comparator/on_fasteners_changed(secure)
	if(!secure)
		output_power = 0
	..()
