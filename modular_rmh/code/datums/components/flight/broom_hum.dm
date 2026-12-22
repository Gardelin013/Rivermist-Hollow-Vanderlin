/// Arousal per second from a humming broom that hangs still, and from one at full speed.
#define BROOM_HUM_STILL 0.5
#define BROOM_HUM_FULL 2
/// Share of that which also brings the rider closer to climax.
#define BROOM_HUM_CLIMAX_SHARE 0.6
/// Tiles per second at which the hum is at its strongest.
#define BROOM_HUM_FULL_PACE 4

/datum/component/flight/broom
	/// The rider has set the broom humming under them.
	var/humming = FALSE
	/// Tiles crossed since the hum was last felt.
	var/tiles_flown = 0
	var/datum/action/flight_toggle/broom_hum/hum_action

/// The button is only there for riders who asked for it in their preferences.
/datum/component/flight/broom/proc/grant_hum(mob/living/rider)
	hum_action = new(src)
	hum_action.Grant(rider)
	RegisterSignal(rider, COMSIG_SEX_CLIMAX, PROC_REF(on_rider_climax))

/datum/component/flight/broom/proc/stop_hum(mob/living/rider)
	humming = FALSE
	QDEL_NULL(hum_action)
	UnregisterSignal(rider, COMSIG_SEX_CLIMAX)

/datum/component/flight/broom/proc/set_humming(new_humming)
	if(humming == new_humming)
		return
	humming = new_humming
	tiles_flown = 0
	hum_action?.build_all_button_icons(UPDATE_BUTTON_BACKGROUND)
	to_chat(parent, humming ? span_love("The broom starts to purr under me.") : span_notice("The broom falls quiet under me."))

/datum/component/flight/broom/process(delta_time)
	. = ..()
	// The wind can end the flight.
	if(QDELETED(src) || !humming)
		return
	var/mob/living/rider = parent
	var/pace = min(1, tiles_flown / (delta_time * BROOM_HUM_FULL_PACE))
	tiles_flown = 0
	var/strength = LERP(BROOM_HUM_STILL, BROOM_HUM_FULL, pace) * delta_time
	SEND_SIGNAL(rider, COMSIG_SEX_GENERIC_ACTION, rider, strength, 0, strength * BROOM_HUM_CLIMAX_SHARE, broom)

/datum/component/flight/broom/proc/on_rider_climax(datum/source)
	SIGNAL_HANDLER
	if(humming)
		addtimer(CALLBACK(src, PROC_REF(dip)), 1, TIMER_UNIQUE)

/// The rider loses hold of the broom for a moment: it sinks a level where there is room, and quiets.
/datum/component/flight/broom/proc/dip()
	set_humming(FALSE)
	var/mob/living/rider = parent
	rider.visible_message(span_warning("[rider]'s broom lurches!"), span_warning("I lose hold of my thoughts, and the broom lurches under me!"))
	var/turf/below = isopenspace(rider.loc) && rider.can_z_move(DOWN, rider.loc, null, ZMOVE_FLIGHT_FLAGS)
	if(!below)
		return
	descending = TRUE
	rider.zMove(DOWN, below, ZMOVE_FLIGHT_FLAGS)
	descending = FALSE

/datum/action/flight_toggle/broom_hum
	name = "Broom's Purr"
	desc = "Let the broom purr under me, harder the faster I fly. If I lose myself in it, the broom will dip."
	button_icon = 'icons/roguetown/weapons/tools.dmi'
	button_icon_state = "broom"

/datum/action/flight_toggle/broom_hum/Trigger(trigger_flags)
	. = ..()
	if(!.)
		return
	var/datum/component/flight/broom/ride = target
	ride.set_humming(!ride.humming)

/datum/action/flight_toggle/broom_hum/is_action_active(atom/movable/screen/movable/action_button/current_button)
	var/datum/component/flight/broom/ride = target
	return ride?.humming

#undef BROOM_HUM_STILL
#undef BROOM_HUM_FULL
#undef BROOM_HUM_CLIMAX_SHARE
#undef BROOM_HUM_FULL_PACE
