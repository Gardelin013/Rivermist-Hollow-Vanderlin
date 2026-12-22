/// Opacity of a shadow in full sun, cast from one level up.
#define FLYER_SHADOW_ALPHA 140
/// Opacity of the shadow of a flier about to dive.
#define FLYER_SHADOW_LOOMING_ALPHA 230
/// Blur of the shadow, and how much each further level of height adds.
#define FLYER_SHADOW_BLUR 1.5
/// Share of its opacity a shadow keeps for each further level of height.
#define FLYER_SHADOW_HEIGHT_FADE 0.75

/// Direct sunlight in the open, 0 to 1: none at night or while weather covers the sky.
/proc/get_open_sky_sunlight()
	var/static/list/clear_skies = list(
		PARTICLEWEATHER_LEAVES,
		PARTICLEWEATHER_PETALS,
		PARTICLEWEATHER_FIREFLIES,
		PARTICLEWEATHER_HEATWAVE,
	)
	var/datum/particle_weather/weather = SSParticleWeather.runningWeather
	if(weather?.running && !(weather.target_trait in clear_skies))
		return 0
	switch(GLOB.tod)
		if(TOD_DAY)
			return 1
		if(TOD_DAWN, TOD_DUSK)
			return 0.5
	return 0

/// The dark outline a flier casts on the ground below. Follows them, and is only there while the sun reaches both.
/obj/effect/flyer_shadow
	name = "shadow"
	desc = "Something is flying overhead."
	icon = null
	icon_state = null
	anchored = TRUE
	layer = BELOW_MOB_LAYER
	color = "#000000"
	appearance_flags = KEEP_TOGETHER | LONG_GLIDE
	mouse_opacity = MOUSE_OPACITY_ICON
	var/mob/living/flyer
	/// Levels between the flier and this shadow when the blur was last set.
	var/shown_height = 0
	/// The flier is about to dive: the shadow turns dark and sharp.
	var/looming = FALSE

/obj/effect/flyer_shadow/Initialize(mapload, mob/living/new_flyer)
	. = ..()
	if(!istype(new_flyer))
		return INITIALIZE_HINT_QDEL
	flyer = new_flyer
	// Flattened, as something lying on the ground.
	transform = matrix().Scale(0.9, 0.7)
	RegisterSignal(flyer, COMSIG_PARENT_QDELETING, PROC_REF(on_flyer_deleted))
	RegisterSignal(flyer, COMSIG_MOVABLE_MOVED, PROC_REF(on_flyer_moved))
	RegisterSignal(flyer, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_flyer_turned))
	// Sent after every change to how the flier looks.
	RegisterSignal(flyer, COMSIG_LIVING_REFLECTION_CHANGED, PROC_REF(on_flyer_redrawn))
	setDir(flyer.dir)
	update_silhouette()
	update_shadow()
	// The hour, the weather and roofs change without the flier moving.
	START_PROCESSING(SSobj, src)

/obj/effect/flyer_shadow/Destroy()
	STOP_PROCESSING(SSobj, src)
	if(flyer)
		UnregisterSignal(flyer, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED, COMSIG_ATOM_DIR_CHANGE, COMSIG_LIVING_REFLECTION_CHANGED))
		flyer = null
	return ..()

/obj/effect/flyer_shadow/process()
	update_shadow()

/obj/effect/flyer_shadow/proc/on_flyer_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/obj/effect/flyer_shadow/proc/on_flyer_moved(datum/source)
	SIGNAL_HANDLER
	update_shadow()

/obj/effect/flyer_shadow/proc/on_flyer_turned(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	setDir(new_dir)

/obj/effect/flyer_shadow/proc/on_flyer_redrawn(datum/source)
	SIGNAL_HANDLER
	update_silhouette()

/// Copies the flier's current look; our own colour turns it black.
/obj/effect/flyer_shadow/proc/update_silhouette()
	if(QDELETED(src))
		return
	var/mutable_appearance/silhouette = copy_appearance_filter_overlays(flyer.appearance)
	silhouette.render_target = null
	silhouette.filters = null
	silhouette.plane = FLOAT_PLANE
	silhouette.layer = FLOAT_LAYER
	silhouette.pixel_x = flyer.base_pixel_x
	silhouette.pixel_y = flyer.base_pixel_y
	silhouette.pixel_z = 0
	// South overlays turn with whatever carries them.
	silhouette.dir = SOUTH
	cut_overlays()
	add_overlay(silhouette)

/// Moves to the ground under the flier, or out of the world when nothing is cast there.
/obj/effect/flyer_shadow/proc/update_shadow()
	// The flier's last move can end the flight and delete us before it reaches us.
	if(QDELETED(src))
		return
	var/sunlight = get_open_sky_sunlight()
	var/turf/air = flyer.loc
	var/turf/ground = sunlight && isturf(air) && air.has_open_sky() ? air : null
	var/height = 0
	while(ground && istransparentturf(ground))
		ground = GET_TURF_BELOW(ground)
		height++
	if(!height || !ground?.has_open_sky())
		if(loc)
			moveToNullspace()
		return
	alpha = looming ? FLYER_SHADOW_LOOMING_ALPHA : FLYER_SHADOW_ALPHA * sunlight * (FLYER_SHADOW_HEIGHT_FADE ** (height - 1))
	if(height != shown_height)
		shown_height = height
		add_filter("shadow_blur", 1, gauss_blur_filter(looming ? 1 : FLYER_SHADOW_BLUR * height))
	if(loc != ground)
		set_glide_size(flyer.glide_size)
		forceMove(ground)

/obj/effect/flyer_shadow/proc/set_looming(new_looming)
	looming = new_looming
	shown_height = 0
	update_shadow()

/// Whether nothing stands between this turf and the sky.
/turf/proc/has_open_sky()
	return outdoor_effect && outdoor_effect.state != SKY_BLOCKED

/obj/effect/flyer_shadow/examine(mob/user)
	. = ..()
	. += span_info("Whoever casts it could be struck with a long weapon, through the shadow or by looking up.")

/// Striking at a shadow takes a moment to judge where the flier is, then it is an ordinary attack on them.
/obj/effect/flyer_shadow/attackby(obj/item/I, mob/living/user, list/modifiers)
	if(!can_be_struck_by(user))
		return ..()
	user.visible_message(span_warning("[user] raises [I] at the sky."), span_warning("I raise [I] and follow the shadow."))
	if(do_after(user, 1 SECONDS, src) && user.get_active_held_item() == I && can_be_struck_by(user))
		I.melee_attack_chain(user, flyer, modifiers)
	return TRUE

/obj/effect/flyer_shadow/proc/can_be_struck_by(mob/living/user)
	return !QDELETED(src) && !QDELETED(flyer) && istype(user) && user.can_reach_overhead(flyer, user.used_intent?.reach)

#undef FLYER_SHADOW_ALPHA
#undef FLYER_SHADOW_LOOMING_ALPHA
#undef FLYER_SHADOW_BLUR
#undef FLYER_SHADOW_HEIGHT_FADE
