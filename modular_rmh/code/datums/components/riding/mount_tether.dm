/// A single physical restraint, independent of the passenger's hand and leg slots.
/datum/component/mount_tether
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/mob/living/carbon/human/passenger
	var/obj/item/rope/fastener
	var/matrix/base_transform
	var/releasing = FALSE

/// The shared human mob_size does not include the size of a taur's lower body.
/mob/living/proc/tether_size()
	return mob_size

/mob/living/carbon/human/tether_size()
	var/obj/item/bodypart/taur/body = get_taur_tail()
	if(istype(body, /obj/item/bodypart/taur/jdeer) || istype(body, /obj/item/bodypart/taur/mammoth))
		return max(mob_size, MOB_SIZE_LARGE)
	if(HAS_TRAIT(src, TRAIT_TINY))
		return min(mob_size, MOB_SIZE_SMALL)
	return mob_size

/obj/item/rope/proc/can_secure(mob/living/mount, mob/living/carbon/human/passenger, mob/living/user, client/mount_player)
	if(QDELETED(mount) || QDELETED(passenger) || QDELETED(user) || QDELETED(src))
		return FALSE
	if(!mount.supports_mount_seats() || mount.lower_passenger || mount.buckled || mount.stat != CONSCIOUS || mount.body_position != STANDING_UP)
		return FALSE
	if(ishuman(mount) && (!mount.client || mount.client != mount_player))
		return FALSE
	if(user == passenger || passenger == mount || passenger.anchored || passenger.buckled || passenger.has_buckled_mobs())
		return FALSE
	if(passenger.tether_size() > mount.tether_size())
		return FALSE
	if(!user.Adjacent(mount) || !user.Adjacent(passenger) || !mount.Adjacent(passenger) || !isturf(mount.loc) || !isturf(passenger.loc))
		return FALSE
	if(user.incapacitated(IGNORE_GRAB) || user.get_active_held_item() != src || user.pulling != passenger || passenger.pulledby != user)
		return FALSE
	for(var/obj/item/grabbing/grip in user.held_items)
		if(grip.grabbed == passenger && grip.grabbee == user && grip.grab_state >= GRAB_AGGRESSIVE)
			return TRUE
	return FALSE

/obj/item/rope/proc/tie_to_mount(mob/living/mount, mob/living/user)
	var/mob/living/carbon/human/passenger = user.pulling
	var/client/mount_player = mount.client
	if(!istype(passenger) || !can_secure(mount, passenger, user, mount_player))
		if(ishuman(mount) && !mount_player)
			to_chat(user, span_warning("[mount] cannot agree to carry a passenger right now."))
		else if(istype(passenger) && passenger.tether_size() > mount.tether_size())
			to_chat(user, span_warning("[passenger] is too large to fit under [mount]."))
		else
			to_chat(user, span_warning("I need a free attachment and a strong grab on someone beside [mount]."))
		return
	// Fastening someone to your own body is already an explicit choice.
	if(ishuman(mount) && user != mount)
		if(tgui_alert(mount, "Allow [user] to fasten [passenger] under you with [src]?", "Carry passenger", list("Decline", "Allow"), timeout = 15 SECONDS) != "Allow")
			to_chat(user, span_warning("[mount] did not agree to carry [passenger]."))
			return
		if(!can_secure(mount, passenger, user, mount_player))
			return
	user.visible_message(span_warning("[user] begins fastening [passenger] to [mount] with [src]."))
	playsound(src, tie_sound, 75, TRUE)
	var/datum/callback/checks = CALLBACK(src, PROC_REF(can_secure), mount, passenger, user, mount_player)
	if(!do_after(user, 6 SECONDS, mount, extra_checks = checks) || !checks.Invoke())
		return
	if(!user.transferItemToLoc(src, mount) || loc != mount)
		return
	var/datum/component/mount_tether/tether = mount.AddComponent(/datum/component/mount_tether, passenger, src)
	if(!tether || tether.fastener != src || !tether.secure())
		if(loc == mount)
			forceMove(get_turf(mount))
		return
	user.stop_pulling()
	log_combat(user, passenger, "secured to [mount]", src)
	mount.visible_message(span_notice("[user] secures [passenger] to [mount] with [src]."))
	to_chat(passenger, span_warning("I can resist to work myself free."))

/datum/component/mount_tether/Initialize(mob/living/carbon/human/target, obj/item/rope/rope)
	var/mob/living/mount = parent
	if(!istype(mount) || !mount.supports_mount_seats() || mount.lower_passenger || !istype(target) || target.tether_size() > mount.tether_size() || !istype(rope) || rope.loc != mount)
		return COMPONENT_INCOMPATIBLE
	passenger = target
	fastener = rope
	RegisterSignal(mount, COMSIG_MOVABLE_UNBUCKLE, PROC_REF(on_unbuckle))
	RegisterSignal(mount, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_turn))
	RegisterSignal(mount, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	RegisterSignal(mount, COMSIG_LIVING_SET_BODY_POSITION, PROC_REF(on_posture))
	RegisterSignals(mount, list(COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(release))
	RegisterSignals(fastener, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED), PROC_REF(release))
	RegisterSignal(passenger, COMSIG_PARENT_QDELETING, PROC_REF(release))

/datum/component/mount_tether/proc/secure()
	var/mob/living/mount = parent
	mount.lower_passenger = passenger
	ADD_TRAIT(passenger, TRAIT_CANT_RIDE, REF(src))
	if(!mount.buckle_mob(passenger, force = TRUE, check_loc = FALSE) || QDELETED(src) || passenger.buckled != mount)
		if(!QDELETED(src))
			qdel(src)
		return FALSE
	base_transform = passenger.lower_passenger_base_transform()
	ADD_TRAIT(passenger, TRAIT_RESTRAINED, REF(src))
	position()
	return TRUE

/datum/component/mount_tether/proc/on_turn(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	position(new_dir)

/datum/component/mount_tether/proc/on_move()
	SIGNAL_HANDLER
	position()

/datum/component/mount_tether/proc/position(direction)
	var/mob/living/mount = parent
	if(base_transform && passenger?.buckled == mount)
		mount.place_lower_passenger(passenger, base_transform, direction || mount.dir)

/datum/component/mount_tether/proc/on_posture(datum/source, posture)
	SIGNAL_HANDLER
	if(posture == LYING_DOWN)
		release()

/datum/component/mount_tether/proc/on_unbuckle(datum/source, mob/living/rider)
	SIGNAL_HANDLER
	if(rider == passenger)
		release()

/datum/component/mount_tether/proc/release()
	SIGNAL_HANDLER
	if(!QDELETED(src))
		qdel(src)

/datum/component/mount_tether/proc/untie(mob/living/user)
	if(!istype(user) || user == passenger || user.incapacitated() || !user.Adjacent(parent) || user.get_active_held_item() || DOING_INTERACTION_WITH_TARGET(user, parent))
		return
	user.visible_message(span_notice("[user] starts unfastening [passenger] from [parent]."))
	if(do_after(user, 2.5 SECONDS, parent) && !QDELETED(src) && !user.incapacitated() && user.Adjacent(parent))
		playsound(parent, fastener.untie_sound, 75, TRUE)
		release()

/datum/component/mount_tether/proc/struggle()
	if(releasing || !passenger || !fastener)
		return
	releasing = TRUE
	var/mob/living/user = passenger
	user.visible_message(span_warning("[user] struggles against [fastener]."))
	if(do_after(user, fastener.breakouttime, parent, IGNORE_HELD_ITEM | IGNORE_USER_LOC_CHANGE | IGNORE_TARGET_LOC_CHANGE | IGNORE_USER_DIR_CHANGE) && !QDELETED(src) && user.buckled == parent)
		release()
	else if(!QDELETED(src))
		releasing = FALSE

/datum/component/mount_tether/Destroy(force)
	var/mob/living/mount = parent
	if(passenger)
		if(mount.lower_passenger == passenger)
			mount.lower_passenger = null
		if(passenger.buckled == mount)
			mount.unbuckle_mob(passenger, force = TRUE)
		REMOVE_TRAIT(passenger, TRAIT_RESTRAINED, REF(src))
		REMOVE_TRAIT(passenger, TRAIT_CANT_RIDE, REF(src))
		passenger.restore_lower_passenger_pose(base_transform)
	// An externally moved or destroyed fastener must never be recreated.
	if(!QDELETED(fastener) && fastener.loc == mount)
		fastener.forceMove(get_turf(mount) || get_turf(passenger))
	fastener = null
	passenger = null
	base_transform = null
	return ..()

/mob/living/user_unbuckle_mob(mob/living/target, mob/user)
	if(target == lower_passenger && target)
		var/datum/component/mount_tether/tether = GetComponent(/datum/component/mount_tether)
		if(tether)
			if(target != user)
				tether.untie(user)
			return FALSE
	return ..()

/mob/living/proc/try_untie_mount(mob/living/user)
	var/mob/living/mount = src
	if(isliving(buckled))
		var/mob/living/host = buckled
		if(host.lower_passenger == src)
			mount = host
	if(!mount.lower_passenger || mount.lower_passenger == user || user.get_active_held_item() || !user.Adjacent(mount))
		return FALSE
	var/datum/component/mount_tether/tether = mount.GetComponent(/datum/component/mount_tether)
	if(!tether)
		return FALSE
	tether.untie(user)
	return TRUE
