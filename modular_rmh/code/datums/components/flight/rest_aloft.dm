#define REST_ALOFT_TIME (1 SECONDS)
#define REST_ALOFT_FILTER "rest_aloft"
#define REST_ALOFT_GLOW "#ffe9a8"

/datum/component/flight/winged
	/// Hanging still on spread wings to rest. It ends with the first step, gust or blow, and the time limit runs on.
	var/resting_aloft = FALSE
	var/obj/effect/dummy/lighting_obj/moblight/rest_glow

/datum/component/flight/winged/proc/rest_aloft()
	var/mob/living/flier = parent
	if(!do_after(flier, REST_ALOFT_TIME, flier) || QDELETED(src) || perched || resting_aloft)
		return
	resting_aloft = TRUE
	weary = FALSE
	set_airborne(TRUE)
	ADD_TRAIT(flier, TRAIT_RESTING_ALOFT, REF(src))
	wings.set_open(TRUE)
	flier.add_filter(REST_ALOFT_FILTER, 1, drop_shadow_filter(0, 0, 3, 0, REST_ALOFT_GLOW))
	rest_glow = flier.mob_light(REST_ALOFT_GLOW, 2, 0.6)
	perch_action?.build_all_button_icons(UPDATE_BUTTON_BACKGROUND)
	playsound(flier, 'sound/mobs/wingflap.ogg', 40, TRUE)
	flier.visible_message(span_notice("[flier] spreads [flier.p_their()] wings wide and hangs still in the air, softly aglow."), \
		span_notice("I spread my wings wide and let the air hold me. My breath comes back, if slowly."))

/datum/component/flight/winged/proc/stop_resting_aloft()
	if(!resting_aloft)
		return
	resting_aloft = FALSE
	var/mob/living/flier = parent
	REMOVE_TRAIT(flier, TRAIT_RESTING_ALOFT, REF(src))
	wings.set_open(FALSE)
	flier.remove_filter(REST_ALOFT_FILTER)
	QDEL_NULL(rest_glow)
	set_airborne(TRUE)
	perch_action?.build_all_button_icons(UPDATE_BUTTON_BACKGROUND)

/datum/component/flight/winged/is_resting()
	return ..() || resting_aloft

/datum/component/flight/winged/on_moved(mob/living/flier, atom/old_loc, dir, forced)
	stop_resting_aloft()
	return ..()

/datum/component/flight/winged/on_damaged(mob/living/flier, damage, damagetype, def_zone)
	if(resting_aloft && damage > 0)
		stop_resting_aloft()
		to_chat(flier, span_warning("The blow breaks my rest!"))
	return ..()

#undef REST_ALOFT_TIME
#undef REST_ALOFT_FILTER
#undef REST_ALOFT_GLOW
