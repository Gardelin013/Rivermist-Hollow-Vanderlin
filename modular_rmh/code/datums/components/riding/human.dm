/// Distances from the human torso's origin in pixels. East and west mirror each other.
/// The vertical lift for the Large Deer is already included in its seat coordinates.
/obj/item/bodypart/taur
	var/seat_back = 9
	var/seat_height = 6
	var/seat_north = 6
	var/seat_south = 8
	var/tether_back = 8
	var/tether_height = -9
	var/tether_width = 4
	var/tether_style = "under"

/obj/item/bodypart/taur/proc/seat_offsets()
	var/side_layer = tether_style == "front" ? OBJ_LAYER : ABOVE_MOB_LAYER
	return list(
		TEXT_NORTH = list(0, seat_north, ABOVE_MOB_LAYER),
		TEXT_SOUTH = list(0, seat_south, OBJ_LAYER),
		TEXT_EAST = list(-seat_back, seat_height, side_layer),
		TEXT_WEST = list(seat_back, seat_height, side_layer),
	)

/// Capture the passenger's own scale after buckling has straightened them.
/// Cosmetic rotation can change independently while they are being carried.
/mob/living/carbon/human/proc/lower_passenger_base_transform()
	var/matrix/base = matrix(transform)
	if(pixel_rotation)
		base.Turn(-pixel_rotation)
	return base

/// Use the current posture, including any new floor angle chosen by set_buckled(null).
/mob/living/carbon/human/proc/lower_passenger_transform(matrix/base)
	var/matrix/pose = matrix(base)
	if(rotate_on_lying && lying_angle)
		pose.Turn(lying_angle)
	if(pixel_rotation)
		pose.Turn(pixel_rotation)
	return pose

/mob/living/carbon/human/proc/restore_lower_passenger_pose(matrix/base)
	if(!base || QDELETED(src))
		return
	transform = lower_passenger_transform(base)
	reset_offsets("bellyride")

/// Share the pose between the rope and the existing harness, without sharing their restrictions.
/mob/living/proc/place_lower_passenger(mob/living/carbon/human/passenger, matrix/baseline, direction)
	var/obj/item/bodypart/taur/body = get_taur_tail()
	var/front = body?.tether_style == "front"
	var/alongside = body?.tether_style == "curl"
	var/distance = body ? body.tether_back : 2
	var/side = (direction & EAST) ? 1 : ((direction & WEST) ? -1 : 0)
	var/x_offset = side * (front ? distance : -distance)
	var/y_offset = body ? body.tether_height : -9
	var/matrix/pose = passenger.lower_passenger_transform(baseline)
	if(front)
		pose.Scale(0.88)
		y_offset += 2
		if(!side)
			x_offset = direction == SOUTH ? body.tether_width : -body.tether_width - 4
			y_offset += direction == SOUTH ? -1 : 3
		passenger.layer = direction == NORTH ? OBJ_LAYER : ABOVE_MOB_LAYER
	else
		var/width = body ? body.tether_width : 4
		if(side)
			pose.Scale(alongside ? 0.78 : 0.8)
			pose.Turn(side * (alongside ? 60 : 80))
		else if(alongside)
			pose.Scale(0.78)
			x_offset = (direction == SOUTH ? 1 : -1) * width
			pose.Turn(direction == SOUTH ? -30 : 30)
		else
			pose.Scale(0.68, 0.72)
			pose.Turn(direction == SOUTH ? 90 : -90)
			x_offset = (direction == SOUTH ? 1 : -1) * round(width / 2)
		// Keep the lower pose below the rider, but visible against short legs and long coats.
		if(!alongside)
			y_offset -= 1
		passenger.layer = MOB_LAYER + 0.01
	passenger.setDir(turn(direction, 180))
	passenger.transform = pose
	passenger.set_mob_offsets("bellyride", _x = x_offset, _y = y_offset)

// Body, back, height, north, south, lower back, lower height, lower lateral offset, pose.
#define MOUNT_FIT(BODY, BACK, HEIGHT, N, S, REACH, DROP, WIDTH, STYLE) \
/obj/item/bodypart/taur/BODY { \
	seat_back = BACK; seat_height = HEIGHT; seat_north = N; seat_south = S; \
	tether_back = REACH; tether_height = DROP; tether_width = WIDTH; tether_style = STYLE; \
}

MOUNT_FIT(lamia, 9, 5, 5, 7, 14, -6, 10, "curl")
MOUNT_FIT(lamiastriped, 9, 5, 5, 7, 14, -6, 10, "curl")
MOUNT_FIT(fatlamia, 12, 9, 7, 10, 19, -5, 14, "curl")
MOUNT_FIT(mermaid, 10, 6, 6, 8, 15, -5, 10, "curl")
MOUNT_FIT(orca, 11, 7, 6, 9, 18, -5, 12, "curl")
MOUNT_FIT(tentacle, 7, 6, 5, 7, 12, -7, 11, "curl")
MOUNT_FIT(otie, 10, 6, 5, 8, 9, -10, 4, "under")
MOUNT_FIT(canine, 9, 6, 6, 8, 8, -10, 4, "under")
MOUNT_FIT(venard, 10, 5, 5, 7, 9, -10, 4, "under")
MOUNT_FIT(drake, 11, 7, 6, 8, 10, -9, 5, "under")
MOUNT_FIT(dragon, 12, 8, 7, 9, 11, -9, 6, "under")
MOUNT_FIT(noodle, 10, 8, 7, 8, 14, -6, 10, "curl")
MOUNT_FIT(horse, 10, 7, 6, 9, 9, -9, 4, "under")
MOUNT_FIT(deer, 8, 8, 7, 9, 7, -8, 4, "under")
MOUNT_FIT(redpanda, 10, 6, 6, 8, 9, -10, 5, "under")
MOUNT_FIT(rat, 9, 5, 5, 7, 8, -10, 4, "under")
MOUNT_FIT(skunk, 9, 6, 6, 8, 8, -10, 4, "under")
MOUNT_FIT(kitsune, 10, 6, 6, 8, 9, -10, 5, "under")
MOUNT_FIT(feline, 10, 5, 5, 7, 9, -10, 4, "under")
MOUNT_FIT(snep, 10, 5, 5, 7, 9, -10, 4, "under")
MOUNT_FIT(tiger, 10, 5, 5, 7, 9, -10, 4, "under")
MOUNT_FIT(spider, 10, 6, 5, 8, 8, -10, 5, "under")
MOUNT_FIT(arachne, 13, 10, 9, 11, 10, -7, 6, "under")
MOUNT_FIT(centipede, 11, 7, 6, 9, 10, -9, 6, "under")
MOUNT_FIT(sloog, 10, 7, 6, 8, 15, -6, 10, "curl")
MOUNT_FIT(ant, 10, 6, 5, 8, 7, -10, 6, "under")
MOUNT_FIT(wasp, 11, 7, 6, 9, 8, -9, 6, "under")
MOUNT_FIT(insect, 9, 6, 5, 7, 7, -10, 5, "under")
MOUNT_FIT(jdeer, 13, 24, 23, 25, 12, 1, 5, "under")
MOUNT_FIT(goat, 7, 8, 7, 9, 9, -3, 4, "front")
MOUNT_FIT(biglegs, 8, 8, 7, 9, 10, -3, 5, "front")
MOUNT_FIT(biglegsstanced, 8, 9, 8, 10, 11, -2, 5, "front")
MOUNT_FIT(bunny, 9, 7, 6, 8, 8, -9, 4, "under")
MOUNT_FIT(spider/weaver, 13, 11, 9, 12, 11, -7, 7, "under")
MOUNT_FIT(equine, 11, 8, 7, 9, 10, -8, 4, "under")
MOUNT_FIT(cow, 9, 7, 6, 8, 8, -9, 4, "under")
MOUNT_FIT(lizard, 10, 6, 5, 7, 9, -10, 5, "under")
MOUNT_FIT(tent, 6, 7, 6, 8, 10, -6, 9, "curl")
MOUNT_FIT(slug, 10, 5, 5, 7, 15, -6, 10, "curl")
MOUNT_FIT(wolf, 9, 6, 6, 8, 8, -10, 4, "under")
MOUNT_FIT(alraune, 8, 7, 6, 8, 12, -6, 12, "curl")
MOUNT_FIT(frog, 8, 5, 4, 7, 7, -10, 5, "under")
MOUNT_FIT(fatwolf, 10, 7, 7, 9, 9, -9, 5, "under")
MOUNT_FIT(fatfeline, 11, 6, 6, 8, 10, -9, 5, "under")
MOUNT_FIT(altnagatailmaw, 10, 6, 5, 8, 16, -6, 12, "curl")
MOUNT_FIT(fatnaga, 12, 9, 7, 10, 19, -5, 14, "curl")
MOUNT_FIT(mammoth, 8, 7, 6, 8, 7, -9, 5, "under")
MOUNT_FIT(satyr, 7, 8, 7, 9, 9, -2, 4, "front")

#undef MOUNT_FIT
