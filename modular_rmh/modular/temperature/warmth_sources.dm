/// Highest body temperature that arousal and hard work warm a body to.
#define FLUSHED_WARMTH_CAP (BODYTEMP_NORMAL + 1.5)
/// Highest body temperature a climax warms a body to: hot for a moment, well short of heatstroke.
#define CLIMAX_WARMTH_CAP (BODYTEMP_FEELS_HOT + 0.5)
/// Degrees a climax warms the body by.
#define CLIMAX_WARMTH 3
/// Arousal from which the body starts to warm, and the span above it over which the warmth reaches its most.
#define AROUSAL_WARMTH_START 30
#define AROUSAL_WARMTH_SPAN 90
/// Most degrees arousal warms the body by in one process.
#define AROUSAL_WARMTH_MAX 1
/// Alcohol strength below which a drink gives no warmth, and degrees per metabolism tick for each point above it.
#define ALCOHOL_WARMTH_MIN_POWER 20
#define ALCOHOL_WARMTH_PER_POWER 0.02
#define ALCOHOL_WARMTH_MAX 1.5
/// A drink warming at least this much is strong enough to mention.
#define ALCOHOL_GLOW_MIN_WARMTH 0.4
/// Degrees per metabolism tick from hot soup and from hot tea.
#define SOUP_WARMTH 0.6
#define TEA_WARMTH 0.4
/// Least time between two messages about warmth from food or drink.
#define INNER_WARMTH_MESSAGE_COOLDOWN (3 MINUTES)
/// Degrees per life tick for each point of stamina spent since the last tick, and the most per tick.
#define EXERTION_WARMTH_PER_STAMINA 0.04
#define EXERTION_WARMTH_MAX 1
/// Stamina spent between two life ticks stops counting here.
#define EXERTION_MAX 50
/// Degrees per life tick from lying on bedding, for each point of its sleepiness, and the least sleepiness that counts.
#define BEDDING_WARMTH_PER_SLEEPY 0.15
#define BEDDING_MIN_SLEEPY 2
/// Degrees per life tick from lying next to another body.
#define HUDDLE_WARMTH 0.5
/// Degrees a hug warms both bodies by.
#define HUG_WARMTH 1
/// Temperature of the water a body soaks in, in a hot spring and in a filled bath.
#define HOT_SPRING_TEMPERATURE 40
#define BATH_TEMPERATURE 36
/// Extra degrees per life tick that deep cold water draws out, for each degree it is below the comfort band, and the most per tick.
#define COLD_WATER_CHILL_PER_DEGREE 0.05
#define COLD_WATER_CHILL_MAX 1

/mob/living/carbon
	COOLDOWN_DECLARE(inner_warmth_message_cd)

/mob/living/carbon/human
	/// Degrees warm_body() and chill_body() moved the body temperature since the last life tick, for the trend.
	var/pending_warmth_change = 0
	/// Stamina spent since the last life tick.
	var/recent_exertion = 0

/// Warms the body by amount degrees, never past cap. Returns the degrees actually added.
/mob/living/proc/warm_body(amount, cap = COMFORT_WARMTH_CAP)
	if(amount <= 0 || bodytemperature >= cap)
		return 0
	var/before = bodytemperature
	adjust_bodytemperature(amount, BODYTEMP_MIN_TEMPERATURE, cap)
	return bodytemperature - before

/// Cools the body by amount degrees. Returns the degrees actually taken off, as a negative number.
/mob/living/proc/chill_body(amount)
	if(amount <= 0)
		return 0
	var/before = bodytemperature
	adjust_bodytemperature(-amount)
	return bodytemperature - before

/mob/living/carbon/human/warm_body(amount, cap = COMFORT_WARMTH_CAP)
	. = ..()
	pending_warmth_change += .

/mob/living/carbon/human/chill_body(amount)
	. = ..()
	pending_warmth_change += .

/// Tells a chilled body, once in a while, that what it just took in warms it.
/mob/living/carbon/proc/notice_inner_warmth(message)
	if(bodytemperature >= BODYTEMP_FEELS_CHILLY || !COOLDOWN_FINISHED(src, inner_warmth_message_cd))
		return
	COOLDOWN_START(src, inner_warmth_message_cd, INNER_WARMTH_MESSAGE_COOLDOWN)
	to_chat(src, span_notice(message))

// Food and drink

/// Degrees per metabolism tick this drink warms the body by: weak ale barely, spirits well.
/datum/reagent/consumable/ethanol/proc/get_drink_warmth()
	return clamp((boozepwr - ALCOHOL_WARMTH_MIN_POWER) * ALCOHOL_WARMTH_PER_POWER, 0, ALCOHOL_WARMTH_MAX)

/datum/reagent/consumable/ethanol/on_mob_life(mob/living/carbon/C, efficiency)
	var/warmth = get_drink_warmth()
	if(warmth)
		if(warmth >= ALCOHOL_GLOW_MIN_WARMTH)
			C.notice_inner_warmth("The [LOWER_TEXT(name)] spreads a warm glow through my chest.")
		C.warm_body(warmth * efficiency)
	return ..()

/datum/reagent/consumable/soup/on_mob_life(mob/living/carbon/M, efficiency)
	M.notice_inner_warmth("The hot [LOWER_TEXT(name)] warms me from the inside.")
	M.warm_body(SOUP_WARMTH * efficiency)
	return ..()

/datum/reagent/consumable/tea/on_mob_life(mob/living/carbon/M, efficiency)
	M.notice_inner_warmth("The hot [LOWER_TEXT(name)] warms my belly.")
	M.warm_body(TEA_WARMTH * efficiency)
	return ..()

// Arousal

/// Arousal flushes the body with warmth.
/datum/component/arousal/proc/handle_body_warmth()
	if(arousal <= AROUSAL_WARMTH_START)
		return
	var/mob/living/body = parent
	if(!body.client || body.stat == DEAD)
		return
	var/share = min((arousal - AROUSAL_WARMTH_START) / AROUSAL_WARMTH_SPAN, 1)
	body.warm_body(share * AROUSAL_WARMTH_MAX, FLUSHED_WARMTH_CAP)

/// A climax sends a rush of heat through the body.
/datum/component/arousal/proc/warm_after_climax(mob/living/user)
	user.warm_body(CLIMAX_WARMTH, CLIMAX_WARMTH_CAP)

// Hugs

/datum/emote/living/hug/adjacentaction(mob/user, mob/target)
	. = ..()
	var/mob/living/hugger = user
	var/mob/living/hugged = target
	if(!istype(hugger) || !istype(hugged) || HAS_TRAIT(hugged, TRAIT_EORA_CURSE))
		return
	hugger.warm_body(HUG_WARMTH)
	hugged.warm_body(HUG_WARMTH)

// What the body does and lies in, once per life tick

/mob/living/carbon/human/adjust_stamina(added, emote_override, force_emote = TRUE, internal_regen = TRUE, energy_loss_mult = 0.6)
	. = ..()
	if(added > 0)
		recent_exertion = min(recent_exertion + added, EXERTION_MAX)

/**
 * Warmth from hard work, bedding and company, and the chill of deep cold water. Runs every life tick of a living body.
 *
 * Returns the degrees that this and every other warm_body() or chill_body() since the last tick moved the body temperature.
 */
/mob/living/carbon/human/proc/handle_body_warmth_sources()
	if(recent_exertion)
		warm_body(min(recent_exertion * EXERTION_WARMTH_PER_STAMINA, EXERTION_WARMTH_MAX), FLUSHED_WARMTH_CAP)
		recent_exertion = 0
	var/turf/open/water/water = loc
	if(istype(water))
		chill_in_cold_water(water)
	if(body_position == LYING_DOWN && bodytemperature < COMFORT_WARMTH_CAP)
		var/atom/movable/bedding = get_rest_surface()
		if(bedding?.sleepy >= BEDDING_MIN_SLEEPY)
			warm_body(bedding.sleepy * BEDDING_WARMTH_PER_SLEEPY)
		if(has_huddle_partner())
			warm_body(HUDDLE_WARMTH)
	. = pending_warmth_change
	pending_warmth_change = 0

/// Whether another living body lies close enough to share its warmth.
/mob/living/carbon/human/proc/has_huddle_partner()
	for(var/mob/living/carbon/partner in range(1, src))
		if(partner != src && partner.stat != DEAD && partner.body_position == LYING_DOWN)
			return TRUE
	return FALSE

/// Deep water in cold weather draws heat out far faster than air does.
/mob/living/carbon/human/proc/chill_in_cold_water(turf/open/water/water)
	if(water.water_height < WATER_HEIGHT_DEEP || HAS_TRAIT(src, TRAIT_RESISTCOLD))
		return
	// Water that has not frozen over is never colder than this.
	var/water_temperature = max(water.return_temperature(), 0)
	if(water_temperature >= AMBIENT_COMFORT_MIN)
		return
	chill_body(min((AMBIENT_COMFORT_MIN - water_temperature) * COLD_WATER_CHILL_PER_DEGREE, COLD_WATER_CHILL_MAX))

/// Temperature of the warm water this body soaks in, or null when it soaks in none.
/mob/living/carbon/human/proc/get_soaking_temperature(turf/location)
	if(!location)
		return null
	for(var/obj/structure/hotspring/spring in location)
		if(!spring.edge)
			return HOT_SPRING_TEMPERATURE
	var/obj/structure/bath/bath = locate() in location
	if(bath?.is_bath_reagent_occupant(src) && bath.reagents?.total_volume >= bath.water_overlay_min_volume)
		return BATH_TEMPERATURE
	return null

#undef FLUSHED_WARMTH_CAP
#undef CLIMAX_WARMTH_CAP
#undef CLIMAX_WARMTH
#undef AROUSAL_WARMTH_START
#undef AROUSAL_WARMTH_SPAN
#undef AROUSAL_WARMTH_MAX
#undef ALCOHOL_WARMTH_MIN_POWER
#undef ALCOHOL_WARMTH_PER_POWER
#undef ALCOHOL_WARMTH_MAX
#undef ALCOHOL_GLOW_MIN_WARMTH
#undef SOUP_WARMTH
#undef TEA_WARMTH
#undef INNER_WARMTH_MESSAGE_COOLDOWN
#undef EXERTION_WARMTH_PER_STAMINA
#undef EXERTION_WARMTH_MAX
#undef EXERTION_MAX
#undef BEDDING_WARMTH_PER_SLEEPY
#undef BEDDING_MIN_SLEEPY
#undef HUDDLE_WARMTH
#undef HUG_WARMTH
#undef HOT_SPRING_TEMPERATURE
#undef BATH_TEMPERATURE
#undef COLD_WATER_CHILL_PER_DEGREE
#undef COLD_WATER_CHILL_MAX
