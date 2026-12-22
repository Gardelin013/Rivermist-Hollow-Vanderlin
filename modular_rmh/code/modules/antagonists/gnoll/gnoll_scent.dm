/// Lets the marking gnoll follow its scent to the nearest marked mate.
/datum/action/innate/gnoll_sniff_mark
	name = "Sniff Pack Mark"
	desc = "Taste the wind for the scent of prey marked for the pack mating."
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_PHASED
	button_icon_state = "dream_track"

/datum/action/innate/gnoll_sniff_mark/IsAvailable()
	. = ..()
	if(!.)
		return FALSE
	return !!get_gnoll_antag(owner)

/datum/action/innate/gnoll_sniff_mark/Activate()
	. = ..()
	sniff_gnoll_pack_marks(owner)

/datum/action/innate/gnoll_sniff_mark/proc/get_target_map_file(turf/target_turf)
	if(!target_turf)
		return null

	var/map_file = SSmapping.level_trait(target_turf.z, ZTRAIT_MAP_FILE)
	if(!map_file)
		return null

	return LOWER_TEXT("[map_file]")

/// The nearest mob the given mind marked, or prey marked for gnolls, on the sniffer's map, or null.
/datum/action/innate/gnoll_sniff_mark/proc/find_nearest_gnoll_mark(mob/living/sniffer)
	var/datum/antagonist/gnoll/gnoll = get_gnoll_antag(sniffer)
	var/turf/sniffer_turf = get_turf(sniffer)
	if(!gnoll || !sniffer_turf)
		return null
	var/list/scented = get_antag_mark_targets(/datum/erp_preference/boolean/marked_by_gnolls, /datum/antagonist/gnoll)
	var/mob/living/closest
	var/closest_distance = INFINITY
	var/sniffer_map = get_target_map_file(sniffer_turf)

	for(var/mob/living/scent_owner as anything in scented)
		var/turf/mark_turf = get_turf(scent_owner)
		if(!mark_turf)
			continue
		// A map without a map file only counts its own z-level.
		var/mark_map = get_target_map_file(mark_turf)
		if((sniffer_map || mark_map) ? (sniffer_map != mark_map) : (mark_turf.z != sniffer_turf.z))
			continue

		var/distance = get_dist(sniffer_turf, mark_turf)
		if(distance < closest_distance)
			closest_distance = distance
			closest = scent_owner
	return closest

/// Tells the sniffer which way and how far the nearest mob they marked is.
/datum/action/innate/gnoll_sniff_mark/proc/sniff_gnoll_pack_marks(mob/living/sniffer)
	var/datum/antagonist/gnoll/gnoll = get_gnoll_antag(sniffer)
	var/turf/sniffer_turf = get_turf(sniffer)
	if(!gnoll || !sniffer_turf)
		return FALSE
	playsound(sniffer, 'sound/items/sniff.ogg', 70, TRUE)
	var/mob/living/closest = find_nearest_gnoll_mark(sniffer)
	if(!closest)
		to_chat(sniffer, span_notice("No marked prey walks this land."))
		return FALSE
	var/turf/mark_turf = get_turf(closest)

	var/distance = get_dist(sniffer_turf, mark_turf)
	var/distance_text = "about [max(5, round(distance, 5))] paces away"

	var/direction_text = get_precise_direction_between(sniffer_turf, mark_turf) || dir2text(get_dir(sniffer_turf, mark_turf))
	var/level_text = ""
	if(mark_turf.z != sniffer_turf.z)
		if(mark_turf.z > sniffer_turf.z)
			level_text = ", above you"
		else
			level_text = ", below you"
	var/scent_text = "The scent of marked prey, [closest],"
	if(direction_text)
		to_chat(sniffer, span_notice("[scent_text] is [distance_text] to the [direction_text][level_text]."))
	else
		to_chat(sniffer, span_notice("[scent_text] is [distance_text][level_text]."))
	return TRUE
