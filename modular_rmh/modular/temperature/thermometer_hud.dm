/// Right of the inventory, above the heart.
#define THERMOMETER_SCREEN_LOC "WEST-1:0,CENTER+5:17"

/datum/hud
	/// Gem that shows how warm the body feels. Only human HUDs have one.
	var/atom/movable/screen/thermometer/thermometer

/datum/hud/human/New(mob/living/carbon/human/owner)
	. = ..()
	thermometer = new /atom/movable/screen/thermometer(null, src)
	infodisplay += thermometer
	// The owner gets this HUD only after it is built.
	if(istype(owner))
		owner.update_thermometer(thermometer)

/datum/hud/Destroy()
	thermometer = null
	return ..()

/atom/movable/screen/thermometer
	name = "body warmth"
	icon = 'modular_rmh/icons/mob/thermometer.dmi'
	icon_state = "frame"
	screen_loc = THERMOMETER_SCREEN_LOC
	/// Gem state shown in the frame.
	var/reading
	/// Whether the flame for a tile warmed by a heat source shows.
	var/heated = FALSE

/atom/movable/screen/thermometer/update_overlays()
	. = ..()
	if(reading)
		. += reading
	if(heated)
		. += "heated"

/// Sets the gem and the flame, redrawing only when one of them changed.
/atom/movable/screen/thermometer/proc/set_reading(new_reading, new_heated)
	if(new_reading == reading && new_heated == heated)
		return
	reading = new_reading
	heated = new_heated
	update_appearance(UPDATE_OVERLAYS)

/atom/movable/screen/thermometer/Click(location, control, params)
	var/mob/living/carbon/human/user = usr
	if(!istype(user) || hud?.mymob != user)
		return
	user.check_body_warmth()

/mob/living/carbon/human/adjust_bodytemperature(amount, min_temp = BODYTEMP_MIN_TEMPERATURE, max_temp = BODYTEMP_MAX_TEMPERATURE)
	. = ..()
	update_thermometer()

/// Gem state for how warm this body feels, in the same bands as the self-check sentence.
/mob/living/carbon/human/proc/get_thermometer_reading()
	var/felt = get_felt_body_temperature()
	if(felt < BODYTEMP_COLD_DAMAGE_LIMIT)
		return "very_cold"
	if(felt < BODYTEMP_FEELS_CHILLY)
		return "cold"
	if(felt < BODYTEMP_FEELS_HOT)
		return "normal"
	if(felt <= BODYTEMP_HEATSTROKE_LIMIT)
		return "hot"
	return "very_hot"

/mob/living/carbon/human/proc/update_thermometer(atom/movable/screen/thermometer/thermometer = hud_used?.thermometer)
	if(!thermometer || stat == DEAD)
		return
	var/turf/here = loc
	thermometer.set_reading(get_thermometer_reading(), isturf(here) && here.temperature_modification > 0)

/// Tells the owner how warm they feel and what the air around them is like.
/mob/living/carbon/human/proc/check_body_warmth()
	var/body_warmth = get_body_warmth_text()
	if(!body_warmth)
		return
	var/list/lines = list(body_warmth)
	var/turf/here = get_turf(src)
	if(here)
		lines += describe_air_warmth(here.return_temperature())
		if(here.temperature_modification > 0)
			lines += span_notice("Heat from something nearby keeps the cold off me.")
	to_chat(src, examine_block(lines.Join("\n")))

/// One sentence on how the air at this temperature, in degrees, feels.
/proc/describe_air_warmth(air_temperature)
	if(air_temperature <= -10)
		return span_boldnotice("The air bites with a bitter cold.")
	if(air_temperature < 0)
		return span_notice("The air is freezing.")
	if(air_temperature < 10)
		return span_notice("The air is cold.")
	if(air_temperature < AMBIENT_COMFORT_MIN)
		return span_info("The air is cool.")
	if(air_temperature <= AMBIENT_COMFORT_MAX)
		return span_info("The air is mild.")
	if(air_temperature < 35)
		return span_info("The air is warm.")
	return span_warning("The air is sweltering.")

#undef THERMOMETER_SCREEN_LOC
