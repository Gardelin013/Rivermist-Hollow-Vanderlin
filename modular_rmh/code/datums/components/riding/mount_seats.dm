/// The lower slot is reserved before buckle_mob() and never enters riding.riders.
/mob/living
	var/mob/living/carbon/human/lower_passenger

/mob/living/proc/supports_mount_seats()
	return FALSE

/mob/living/carbon/human/supports_mount_seats()
	return HAS_TRAIT_FROM(src, TRAIT_PONYGIRL_RIDEABLE, BODY_ZONE_TAUR)

/mob/living/simple_animal/hostile/retaliate/saiga/horse/supports_mount_seats()
	return tame && can_buckle

/mob/living/proc/upper_rider()
	RETURN_TYPE(/mob/living)
	for(var/mob/living/rider as anything in buckled_mobs)
		if(rider != lower_passenger && !HAS_TRAIT(rider, TRAIT_CANT_RIDE))
			return rider

/mob/living/is_buckle_possible(mob/living/target, force = FALSE, check_loc = TRUE)
	if(supports_mount_seats() && (buckled || stat != CONSCIOUS || body_position != STANDING_UP))
		return FALSE
	return ..()

/// Move() can make passengers face the direction of travel after the mount's turn signal.
/mob/living/handle_buckled_mob_movement(newloc, direct, glide_size_override)
	. = ..()
	if(!.)
		return
	var/datum/component/riding/ride = GetComponent(/datum/component/riding)
	if(ride && (ride.reverse_seat || ride.carry_in_front))
		for(var/mob/living/rider as anything in ride.riders)
			rider.setDir(turn(dir, 180))
	if(lower_passenger && supports_mount_seats())
		lower_passenger.setDir(turn(dir, 180))

/datum/component/riding
	/// Only set by the ordinary piggyback interaction. Grapples also use RIDER_NEEDS_ARMS.
	var/voluntary_carry = FALSE
	var/carry_in_front = FALSE
	var/reverse_seat = FALSE

/datum/component/riding/creature/handle_buckle(mob/living/rider)
	. = ..()
	var/mob/living/mount = parent
	if(!mount.supports_mount_seats() || (ride_check_flags & CARRIER_NEEDS_ARM))
		return
	add_verb(rider, /mob/living/proc/turn_in_saddle)
	if(ishuman(mount))
		add_verb(mount, /mob/living/proc/toggle_taur_reins)
		RegisterSignals(rider, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_LIVING_STATUS_KNOCKDOWN, COMSIG_LIVING_STATUS_UNCONSCIOUS), PROC_REF(revoke_reins))
		RegisterSignals(mount, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH), PROC_REF(revoke_reins))

/datum/component/riding/creature/handle_unbuckle(mob/living/rider)
	var/mob/living/mount = parent
	remove_verb(rider, /mob/living/proc/turn_in_saddle)
	remove_verb(rider, /mob/living/proc/switch_carry_position)
	remove_verb(mount, /mob/living/proc/toggle_taur_reins)
	revoke_reins()
	reverse_seat = FALSE
	carry_in_front = FALSE
	voluntary_carry = FALSE
	return ..()

/// Belongs to this ride only, never to the taur's equipment, the player or the passenger list index.
/datum/component/riding/creature
	var/mob/living/delegated_driver

/datum/component/riding/creature/proc/revoke_reins()
	SIGNAL_HANDLER
	if(!delegated_driver)
		return
	delegated_driver = null
	REMOVE_TRAIT(parent, TRAIT_MOVEMENT_BLOCKED, REF(src))

/datum/component/riding/creature/proc/is_current_driver(mob/living/rider)
	var/mob/living/mount = parent
	if(!rider || rider.buckled != mount || !(rider in riders) || rider == mount.lower_passenger)
		return FALSE
	if(!ishuman(mount) || !mount.supports_mount_seats())
		return can_be_driven
	return delegated_driver == rider && rider.client && rider.stat == CONSCIOUS && mount.stat == CONSCIOUS && !rider.incapacitated()

/mob/living/proc/toggle_taur_reins()
	set name = "Pass or Reclaim Reins"
	set category = "IC.Interaction"
	var/datum/component/riding/creature/ride = GetComponent(/datum/component/riding/creature)
	if(!ride || !ishuman(src) || !supports_mount_seats())
		return
	if(ride.delegated_driver)
		ride.revoke_reins()
		visible_message(span_notice("[src] takes back the reins."))
		return
	var/mob/living/rider = upper_rider()
	if(!rider?.client || rider.buckled != src || !(rider in ride.riders) || incapacitated() || rider.incapacitated())
		to_chat(src, span_warning("I need an alert rider to take the reins."))
		return
	ride.delegated_driver = rider
	ADD_TRAIT(src, TRAIT_MOVEMENT_BLOCKED, REF(ride))
	visible_message(span_notice("[src] hands control to [rider]."))

/mob/living/proc/turn_in_saddle()
	set name = "Turn in Saddle"
	set category = "IC.Interaction"
	var/mob/living/mount = buckled
	if(!istype(mount) || !mount.supports_mount_seats() || incapacitated())
		return
	var/datum/component/riding/ride = mount.GetComponent(/datum/component/riding)
	if(!ride || !(src in ride.riders) || mount.upper_rider() != src || (ride.ride_check_flags & CARRIER_NEEDS_ARM))
		return
	ride.reverse_seat = !ride.reverse_seat
	ride.update_parent_layer_and_offsets(mount.dir)
	balloon_alert(src, ride.reverse_seat ? "facing backward" : "facing forward")

/mob/living/proc/switch_carry_position()
	set name = "Switch Carry Position"
	set category = "IC.Interaction"
	if(ishuman(buckled))
		var/mob/living/carrier = buckled
		carrier.toggle_front_carry(src, src)

/mob/living/proc/toggle_front_carry(mob/living/passenger, mob/living/user)
	if(!istype(passenger) || passenger.buckled != src || (user != src && user != passenger))
		return FALSE
	var/datum/component/riding/ride = GetComponent(/datum/component/riding)
	if(!ride?.voluntary_carry || !(passenger in ride.riders) || supports_mount_seats())
		return FALSE
	if(cmode || passenger.cmode || incapacitated(IGNORE_GRAB) || passenger.incapacitated(IGNORE_GRAB))
		return FALSE
	ride.carry_in_front = !ride.carry_in_front
	ride.update_parent_layer_and_offsets(dir)
	return TRUE
