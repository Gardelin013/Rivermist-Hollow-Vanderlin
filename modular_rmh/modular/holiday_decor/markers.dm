/**
 * Placed on the map where a holiday decoration belongs.
 *
 * While its holiday runs the marker keeps a decoration on its turf; the rest of the year the spot is bare.
 * The decoration faces the way the marker faces, and moving the marker's pixel_x or pixel_y in the map editor
 * moves the decoration by as much. The marker looks like its decoration in the editor and is never seen in play.
 */
/obj/effect/abstract/holiday_decor
	name = "holiday decoration"
	icon = 'modular_rmh/icons/obj/structures/girliandy.dmi'
	icon_state = "g_1"
	anchored = TRUE
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	/// Id of the /datum/decor_holiday this marker belongs to.
	var/holiday = DECOR_HOLIDAY_WINTER
	/// What stands here during the holiday.
	var/decor_type
	/// Stands here instead while the season is winter, if set.
	var/winter_decor_type
	/// The decoration this marker put up, for as long as it stands.
	var/obj/decoration

/obj/effect/abstract/holiday_decor/Initialize(mapload)
	. = ..()
	GLOB.holiday_decor_markers += src
	refresh()

/obj/effect/abstract/holiday_decor/Destroy()
	GLOB.holiday_decor_markers -= src
	take_down()
	return ..()

/// Puts the decoration up or takes it down to match whether the holiday runs.
/obj/effect/abstract/holiday_decor/proc/refresh()
	if(is_decor_holiday_active(holiday))
		put_up()
	else
		take_down()

/obj/effect/abstract/holiday_decor/proc/put_up()
	if(decoration || !decor_type || !isturf(loc))
		return
	var/used_type = decor_type
	if(winter_decor_type && get_current_season() == SEASON_WINTER)
		used_type = winter_decor_type
	decoration = new used_type(loc)
	decoration.setDir(dir)
	// The base offset moves too, so a decoration that settles back onto it stays where the mapper put it.
	decoration.set_base_pixel_x(decoration.base_pixel_x + pixel_x - initial(pixel_x))
	decoration.set_base_pixel_y(decoration.base_pixel_y + pixel_y - initial(pixel_y))
	RegisterSignal(decoration, COMSIG_PARENT_QDELETING, PROC_REF(on_decoration_deleted))

/obj/effect/abstract/holiday_decor/proc/take_down()
	if(!decoration)
		return
	UnregisterSignal(decoration, COMSIG_PARENT_QDELETING)
	QDEL_NULL(decoration)

/// Someone tore the decoration down or it burnt. A later refresh puts a new one up.
/obj/effect/abstract/holiday_decor/proc/on_decoration_deleted(datum/source)
	SIGNAL_HANDLER
	decoration = null

// Garlands: strings of lights along the top of a tile, for windows, doorways and walls.

/obj/effect/abstract/holiday_decor/garland
	name = "holiday garlands"
	decor_type = /obj/structure/fluff/festive_garlands/random

/obj/effect/abstract/holiday_decor/garland/put_up()
	. = ..()
	var/obj/structure/fluff/festive_garlands/garlands = decoration
	if(istype(garlands))
		garlands.leaves_materials = FALSE

/obj/effect/abstract/holiday_decor/garland/red
	icon_state = "g_red"
	decor_type = /obj/structure/fluff/festive_garlands/red

/obj/effect/abstract/holiday_decor/garland/blue
	icon_state = "g_blue"
	decor_type = /obj/structure/fluff/festive_garlands/blue

/obj/effect/abstract/holiday_decor/garland/yellow
	icon_state = "g_yellow"
	decor_type = /obj/structure/fluff/festive_garlands/yellow

/obj/effect/abstract/holiday_decor/garland/green
	icon_state = "g_green"
	decor_type = /obj/structure/fluff/festive_garlands/green

// A decorated fir, snowy while the season is winter.

/obj/effect/abstract/holiday_decor/fir
	name = "holiday fir"
	icon = 'modular_rmh/icons/obj/structures/firs.dmi'
	icon_state = "elka_ng"
	pixel_x = -16
	decor_type = /obj/structure/flora/tree/fir/festive
	winter_decor_type = /obj/structure/flora/tree/fir/festive_snowy

// MAP Landmarks for spawning items
// ? Maybe we should decompose this file?

#define KEY_NAME "NAME"
#define KEY_DESC "DESCRIPTION"
#define KEY_ICON_STATES "ICON_STATES"

#define QUICK_ITEM(name, desc, icon_states) \
	list(KEY_NAME = name, KEY_DESC = desc, KEY_ICON_STATES = icon_states)

// - - -

/obj/effect/landmark/holiday_spawner
	name = "holiday spawner"
	VAR_PROTECTED/icon_file

/obj/effect/landmark/holiday_spawner/proc/get_configuration()
	PROTECTED_PROC(TRUE)
	return list()

/obj/effect/landmark/holiday_spawner/proc/extract_properties()
	PROTECTED_PROC(TRUE)
	return src.get_configuration()[SSseason.get_active_holiday().id]

/obj/effect/landmark/holiday_spawner/proc/is_valid_turf()
	PROTECTED_PROC(TRUE)
	return TRUE

/obj/effect/landmark/holiday_spawner/proc/spawn_with(list/properties)
	PROTECTED_PROC(TRUE)
	return

/obj/effect/landmark/holiday_spawner/proc/try_to_execute_spawn()
	PROTECTED_PROC(TRUE)
	SHOULD_CALL_PARENT(TRUE)

	if(!src.is_valid_turf())
		return

	var/list/properties = src.extract_properties()

	if(!properties)
		return

	if(!properties.len)
		return

	src.spawn_with(pick(properties))

/obj/effect/landmark/holiday_spawner/Initialize()
	. = ..()
	src.try_to_execute_spawn()

// - - -

/obj/effect/landmark/holiday_spawner/item
	name = "holiday spawner: item"
	icon_file = 'modular_rmh/modular/holiday_decor/icons/items.dmi'


/obj/effect/landmark/holiday_spawner/item/spawn_with(list/properties)
	var/obj/item/spawned_item = new /obj/item(src.loc)
	spawned_item.name = properties[KEY_NAME]
	spawned_item.desc = properties[KEY_DESC]
	spawned_item.icon = src.icon_file
	spawned_item.icon_state = pick(properties[KEY_ICON_STATES])

/obj/effect/landmark/holiday_spawner/item/get_configuration()
	return list(
		DECOR_HOLIDAY_WINTER = list(
			QUICK_ITEM("small winter tree", "Little and beautiful tree", list("winter-1", "winter-2")),
		)
	)

// - - -

/obj/effect/landmark/holiday_spawner/door_decor
	name = "holiday spawner: door decor"
	icon_file = 'modular_rmh/modular/holiday_decor/icons/doors.dmi'

/obj/effect/landmark/holiday_spawner/door_decor/get_configuration()
	return list(
		DECOR_HOLIDAY_WINTER = list(
			QUICK_ITEM("door decoration", "So jolly!", list("winter-1", "winter-2", "winter-3")),
		)
	)

/obj/effect/landmark/holiday_spawner/door_decor/spawn_with(list/properties)
	var/obj/item/spawned_item = new /obj/item(src.loc)
	spawned_item.name = properties[KEY_NAME]
	spawned_item.desc = properties[KEY_DESC]
	spawned_item.density = FALSE
	spawned_item.anchored = TRUE
	spawned_item.layer = ABOVE_MOB_LAYER
	spawned_item.plane = SEETHROUGH_PLANE
	spawned_item.icon = src.icon_file
	spawned_item.icon_state = pick(properties[KEY_ICON_STATES])
	spawned_item.pixel_y = 1 // Prevents item pixel shifting. Look at code/game/objects/items.dm:650

// - - -

/obj/effect/landmark/holiday_spawner/window_decor
	name = "holiday spawner: window decor"
	icon_file = 'modular_rmh/modular/holiday_decor/icons/windows.dmi'


/obj/effect/landmark/holiday_spawner/window_decor/get_configuration()
	return list(
		DECOR_HOLIDAY_WINTER = list(
			QUICK_ITEM("window decoration", "So jolly!", list(
				"winter-1", "winter-2", "winter-3", "winter-4", "winter-5", "winter-6", "winter-7"
			)),
		)
	)

/obj/effect/landmark/holiday_spawner/window_decor/spawn_with(list/properties)
	var/obj/item/spawned_item = new /obj/item(src.loc)
	spawned_item.name = properties[KEY_NAME]
	spawned_item.desc = properties[KEY_DESC]
	spawned_item.density = FALSE
	spawned_item.anchored = TRUE
	spawned_item.layer = ABOVE_MOB_LAYER
	spawned_item.plane = SEETHROUGH_PLANE
	spawned_item.icon = src.icon_file
	spawned_item.icon_state = pick(properties[KEY_ICON_STATES])
	spawned_item.pixel_y = 1 // Prevents item pixel shifting. Look at code/game/objects/items.dm:650

#undef QUICK_ITEM

#undef KEY_NAME
#undef KEY_DESC
#undef KEY_ICON_STATES
