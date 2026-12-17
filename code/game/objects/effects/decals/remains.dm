/obj/effect/decal/remains
	name = "remains"
	gender = PLURAL
	icon = 'icons/effects/blood.dmi'

//RMH EDITED START
/// Time between two rain washing steps on one pile of remains.
#define REMAINS_RAIN_WASH_INTERVAL (7.5 SECONDS)
/// Washing progress per step that even the lightest rain makes.
#define REMAINS_RAIN_WASH_BASE_STEP 5
/// Largest washing progress per step, reached in heavy storms.
#define REMAINS_RAIN_WASH_MAX_STEP 25

/obj/effect/decal/remains
	/// How much of the remains rain has washed away, 0 to 100.
	var/rain_wash_progress = 0
	/// Alpha the remains had when rain began washing them; the fade scales down from it.
	var/rain_base_alpha
	COOLDOWN_DECLARE(rain_wash_cooldown)

/obj/effect/decal/remains/Initialize(mapload)
	. = ..()
	var/static/list/loc_connections = list(COMSIG_COMPONENT_CLEAN_ACT = PROC_REF(on_floor_washed))
	AddElement(/datum/element/connect_loc, loc_connections)
	// Mapped remains are decoration, so only remains left outdoors during play feel the rain.
	var/turf/our_turf = get_turf(src)
	if(!mapload && our_turf?.is_weather_exposed())
		GLOB.weather_act_upon_list += src

/obj/effect/decal/remains/Destroy()
	GLOB.weather_act_upon_list -= src
	return ..()

/// Rain fades the remains a step at a time until they wash away.
/obj/effect/decal/remains/weather_act_on(weather_trait, severity)
	if(weather_trait != PARTICLEWEATHER_RAIN || !COOLDOWN_FINISHED(src, rain_wash_cooldown))
		return
	COOLDOWN_START(src, rain_wash_cooldown, REMAINS_RAIN_WASH_INTERVAL)
	if(isnull(rain_base_alpha))
		rain_base_alpha = alpha
	rain_wash_progress += min(REMAINS_RAIN_WASH_MAX_STEP, REMAINS_RAIN_WASH_BASE_STEP + severity / 2)
	if(rain_wash_progress >= 100)
		qdel(src)
		return
	alpha = round(rain_base_alpha * (100 - rain_wash_progress) / 100)

#undef REMAINS_RAIN_WASH_INTERVAL
#undef REMAINS_RAIN_WASH_BASE_STEP
#undef REMAINS_RAIN_WASH_MAX_STEP

/// Remains wash away like other floor mess, with a wet rag or a cleaning spell.
/obj/effect/decal/remains/wash(clean_types)
	. = ..()
	if(. || (clean_types & CLEAN_TYPE_LIGHT_DECAL))
		qdel(src)
		return TRUE

/// Washing the floor under the remains washes them too.
/obj/effect/decal/remains/proc/on_floor_washed(datum/source, clean_types)
	SIGNAL_HANDLER
	wash(clean_types)
//RMH EDITED END

/obj/effect/decal/remains/acid_act()
	visible_message("<span class='warning'>[src] dissolve[gender==PLURAL?"":"s"] into a puddle of sizzling goop!</span>")
	playsound(src, 'sound/blank.ogg', 150, TRUE)
	new /obj/effect/decal/cleanable/greenglow(drop_location())
	qdel(src)

/obj/effect/decal/remains/human
	desc = ""
	icon_state = "remains"

/obj/effect/decal/remains/plasma
	icon_state = "remainsplasma"

/obj/effect/decal/remains/xeno
	desc = ""
	icon_state = "remainsxeno"

/obj/effect/decal/remains/xeno/larva
	icon_state = "remainslarva"
