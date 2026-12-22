#define BROOM_BIND_TIME (10 SECONDS)
/// A broom this close flies straight to the hand; from farther away it has to be called for longer.
#define BROOM_CALL_NEAR 7
#define BROOM_CALL_TIME (5 SECONDS)
/// Charge a broom spends to come from afar.
#define BROOM_CALL_COST 25
#define BROOM_CALL_COOLDOWN (1 MINUTES)
/// Shorter wait after a call that something held back.
#define BROOM_CALL_HELD_COOLDOWN (10 SECONDS)
/// Time the broom takes to fly the last stretch.
#define BROOM_ARRIVAL_TIME (0.5 SECONDS)

/obj/item/broom/flying
	/// The bond with whoever can call this broom. Its owner is null once they are gone.
	var/datum/action/cooldown/call_broom/bond

/obj/item/broom/flying/attack_self_secondary(mob/user, list/modifiers)
	if(get_ride() || !can_ride(user))
		return ..()
	bind_to(user)
	return TRUE

/// The rite that makes a broom answer to one person.
/obj/item/broom/flying/proc/bind_to(mob/living/rider)
	if(bond?.owner == rider)
		to_chat(rider, span_notice("[src] answers to me already."))
		return
	rider.visible_message(span_notice("[rider] starts to whisper into the bristles of [src]."), span_notice("I whisper my name into the bristles of [src], over and over."))
	if(do_after(rider, BROOM_BIND_TIME, src) && rider.is_holding(src) && bond?.owner != rider)
		bond_with(rider)

/// The rider gives up any earlier broom, and the broom forgets any earlier rider.
/obj/item/broom/flying/proc/bond_with(mob/living/rider)
	var/datum/action/cooldown/call_broom/old_bond = locate() in rider.actions
	if(old_bond)
		to_chat(rider, span_notice("My old broom forgets me."))
		qdel(old_bond)
	if(bond)
		if(bond.owner)
			to_chat(bond.owner, span_warning("My broom no longer knows my name. It answers to someone else now."))
		qdel(bond)
	bond = new(src)
	bond.Grant(rider)
	to_chat(rider, span_notice("[src] shivers and goes still. It knows me now, and will come when I call."))

/// Brings the broom to its rider: gliding over when near, dropping out of the sky when not.
/obj/item/broom/flying/proc/fly_to_hand(mob/living/rider, near)
	var/turf/here = get_turf(rider)
	var/turf/origin = get_turf(src)
	if(isopenspace(here))
		if(!rider.put_in_hands(src))
			to_chat(rider, span_warning("My hands are full, and [src] tumbles past me!"))
		return
	if(origin == here)
		arrive(rider)
		return
	origin.visible_message(span_notice("[src] leaps up and streaks away."))
	var/shift_x = near ? (origin.x - here.x) * ICON_SIZE_X : 0
	var/shift_y = near ? (origin.y - here.y) * ICON_SIZE_Y : ICON_SIZE_Y * 6
	forceMove(here)
	pixel_x += shift_x
	pixel_y += shift_y
	animate(src, pixel_x = pixel_x - shift_x, pixel_y = pixel_y - shift_y, time = BROOM_ARRIVAL_TIME, easing = SINE_EASING|EASE_OUT)
	addtimer(CALLBACK(src, PROC_REF(arrive), rider), BROOM_ARRIVAL_TIME)

/obj/item/broom/flying/proc/arrive(mob/living/rider)
	if(QDELETED(rider) || !isturf(loc) || !Adjacent(rider))
		return
	playsound(rider, 'sound/mobs/wingflap.ogg', 40, TRUE)
	if(rider.put_in_hands(src))
		rider.visible_message(span_notice("[src] flies into [rider]'s hand."), span_notice("[src] flies into my hand."))
	else
		to_chat(rider, span_notice("[src] settles at my feet."))

/// Calls a bound broom; its target is the broom.
/datum/action/cooldown/call_broom
	name = "Call Broom"
	desc = "Call my broom to my hand. If it is close it comes at once. From afar it takes longer and costs it some of its power. It cannot leave another's hands or a closed chest, but I will feel where it pulls."
	button_icon = 'icons/roguetown/weapons/tools.dmi'
	button_icon_state = "broom"
	check_flags = AB_CHECK_CONSCIOUS|AB_CHECK_HANDS_BLOCKED
	cooldown_time = BROOM_CALL_COOLDOWN
	/// A long call is under way.
	var/calling = FALSE

/datum/action/cooldown/call_broom/Destroy()
	var/obj/item/broom/flying/broom = target
	if(broom?.bond == src)
		broom.bond = null
	return ..()

/datum/action/cooldown/call_broom/Activate(atom/target)
	var/mob/living/rider = owner
	var/obj/item/broom/flying/broom = src.target
	if(calling || !can_come(rider, broom))
		return FALSE
	var/near = broom.z == rider.z && get_dist(broom, rider) <= BROOM_CALL_NEAR
	if(!near)
		broom.recount_charge()
		if(broom.charge < BROOM_CALL_COST)
			to_chat(rider, span_warning("I feel my broom stir and sink back. It is too spent to come this far."))
			return FALSE
		rider.visible_message(span_notice("[rider] holds out a hand and whistles at the sky."), span_notice("I hold out my hand and whistle for my broom."))
		calling = TRUE
		var/called = do_after(rider, BROOM_CALL_TIME, rider)
		calling = FALSE
		if(!called || QDELETED(src) || owner != rider || !can_come(rider, broom))
			return FALSE
		broom.charge = max(0, broom.charge - BROOM_CALL_COST)
	StartCooldown()
	broom.fly_to_hand(rider, near)
	return TRUE

/// Whether the broom is free to come. When someone or something holds it, the caller learns where it is.
/datum/action/cooldown/call_broom/proc/can_come(mob/living/rider, obj/item/broom/flying/broom)
	var/turf/broom_turf = get_turf(broom)
	var/area/here = get_area(rider)
	var/area/there = get_area(broom)
	if(!broom_turf || !isturf(rider.loc) || ((here.area_flags | there.area_flags) & NO_TELEPORT))
		to_chat(rider, span_warning("I call my broom, but nothing answers."))
		return FALSE
	if(isturf(broom.loc))
		return TRUE
	var/mob/living/carrier = recursive_loc_check(broom, /mob/living)
	if(carrier == rider)
		rider.balloon_alert(rider, "already with me!")
		return FALSE
	StartCooldown(BROOM_CALL_HELD_COOLDOWN)
	var/whereabouts = "somewhere above or below"
	if(broom_turf.z == rider.z)
		var/direction = get_dir(rider, broom_turf)
		whereabouts = direction ? "to the [dir2text(direction)]" : "right beside me"
	if(carrier)
		to_chat(rider, span_warning("I feel my broom pull toward me, but someone holds it fast, [whereabouts]."))
		to_chat(carrier, span_warning("[broom] strains against me. Someone is calling it."))
		return FALSE
	var/atom/movable/holder = get_atom_on_turf(broom)
	to_chat(rider, span_warning("I feel my broom pull toward me, but it is shut in, [whereabouts]."))
	holder.visible_message(span_warning("Something rattles inside [holder]."))
	return FALSE

#undef BROOM_BIND_TIME
#undef BROOM_CALL_NEAR
#undef BROOM_CALL_TIME
#undef BROOM_CALL_COST
#undef BROOM_CALL_COOLDOWN
#undef BROOM_CALL_HELD_COOLDOWN
#undef BROOM_ARRIVAL_TIME
