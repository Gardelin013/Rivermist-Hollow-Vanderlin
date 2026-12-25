/// How high low furniture without its own standing height lifts whoever rests on it.
#define FLIGHT_LOW_PERCH_OFFSET 8

/// Pixels above the floor at which a flier sits on this; 0 when it is no tall perch.
/obj/var/perch_height = 0

/// Whether a flier can come to rest on this.
/obj/proc/can_be_perched_on()
	return perch_height || (obj_flags & BLOCK_Z_OUT_DOWN)

/obj/structure/can_be_perched_on()
	return ..() || climbable

/// Pixels the flier is lifted by on this perch.
/obj/proc/get_perch_offset()
	return perch_height

// Structures with a climb offset already lift whoever stands on them.
/obj/structure/get_perch_offset()
	if(perch_height || climb_offset || !climbable)
		return perch_height
	return FLIGHT_LOW_PERCH_OFFSET

/obj/structure/fluff/statue
	perch_height = 36

/obj/structure/fluff/statue/knight
	perch_height = 48

/obj/structure/fluff/statue/knightalt
	perch_height = 54

/obj/structure/fluff/statue/aasimar
	perch_height = 54

/obj/structure/fluff/statue/astrata
	perch_height = 54

/obj/structure/fluff/statue/noc
	perch_height = 54

/obj/structure/fluff/statue/noc/tall
	perch_height = 70

/obj/structure/fluff/statue/psy
	perch_height = 78

/obj/structure/fluff/statue/small
	perch_height = 26

/obj/structure/fluff/statue/pillar
	perch_height = 28

/obj/structure/fluff/statue/femalestatue
	perch_height = 60

/obj/structure/fluff/statue/femalestatue1
	perch_height = 60

/obj/structure/fluff/statue/femalestatue2
	perch_height = 32

/obj/structure/statue
	perch_height = 26

/obj/structure/flora/tree
	perch_height = 40

/obj/structure/flora/newtree
	perch_height = 26

/obj/machinery/light/fueledstreet
	perch_height = 50

#undef FLIGHT_LOW_PERCH_OFFSET
