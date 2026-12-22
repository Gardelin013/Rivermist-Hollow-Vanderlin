/// Charge spent per tile at a steady pace.
#define BROOM_CRUISE_COST 0.25
/// Charge spent per tile when the rider urges it on.
#define BROOM_BOOST_COST 0.75
/// Charge spent to climb a level.
#define BROOM_CLIMB_COST 2
/// Charge that seeps back each second while nobody rides.
#define BROOM_CHARGE_REGEN (1 / 6)
/// Share of the charge at which the broom warns its rider.
#define BROOM_LOW_SHARE 0.2
#define BROOM_MOUNT_TIME (2 SECONDS)
#define MOVESPEED_ID_FLYING_BROOM "flying_broom"

/// A broom that carries a rider through the air on its own charge.
/obj/item/broom/flying
	name = "witch's broom"
	desc = "A crooked broom rubbed with flying ointment. It tugs upward in the hand, as if it had somewhere to be."
	var/charge = 100
	var/max_charge = 100
	/// Move delay taken off the rider's own pace: at a walk 0.5 is a little faster than walking.
	var/speed_bonus = 0.5
	/// world.time up to which idle recharging has been counted.
	var/charge_counted_at = 0

/obj/item/broom/flying/Initialize(mapload)
	. = ..()
	set_grade(grade)
	charge = max_charge
	charge_counted_at = world.time

/obj/item/broom/flying/Destroy()
	if(bond?.owner)
		to_chat(bond.owner, span_warning("Something in me goes quiet. My broom is gone."))
	QDEL_NULL(bond)
	charms = null
	return ..()

// Used in hand it is mounted, so it cannot be gripped for sweeping.
/obj/item/broom/flying/apply_components()
	AddElement(/datum/element/walking_stick)

/obj/item/broom/flying/examine(mob/user)
	. = ..()
	recount_charge()
	switch(charge / max_charge)
		if(0.75 to INFINITY)
			. += span_notice("It hums with power.")
		if(0.4 to 0.75)
			. += span_notice("It hums quietly.")
		if(BROOM_LOW_SHARE to 0.4)
			. += span_notice("Its hum comes and goes.")
		else
			. += span_warning("It barely stirs.")
	if(length(charms))
		var/list/charm_names = list()
		for(var/obj/item/charm as anything in charms)
			charm_names += charm.name
		. += span_notice("Tied to it: [english_list(charm_names)].")
	if(bond?.owner)
		. += bond.owner == user ? span_notice("It answers to me.") : span_notice("It seems to listen for someone else.")
	if(can_ride(user))
		. += span_info("I can use it in hand to mount it, and again to land. Rest or a mana potion restores its power.")
		if(bond?.owner != user)
			. += span_info("A right click in hand starts a short rite that binds it to me, so that it comes when I call.")
	. += span_info("A lantern, bells, a feather, an amulet or a strip of cloth can be tied to it, and a right click with an empty hand unties them.")

/// Only trained magic users can wake the broom. Everyone else has a small untrained value, so "above none" is not enough.
/obj/item/broom/flying/proc/can_ride(mob/living/rider)
	if(!isliving(rider))
		return FALSE
	return GET_MOB_SKILL_VALUE(rider, /datum/attribute/skill/magic/arcane) >= SKILL_LEVEL_NOVICE \
		|| GET_MOB_SKILL_VALUE(rider, /datum/attribute/skill/magic/druidic) >= SKILL_LEVEL_NOVICE

/// Adds what has seeped back since the last count. Nothing does while the broom is ridden.
/obj/item/broom/flying/proc/recount_charge()
	if(get_ride())
		return
	charge = min(max_charge, charge + (world.time - charge_counted_at) / (1 SECONDS) * BROOM_CHARGE_REGEN)
	charge_counted_at = world.time

/obj/item/broom/flying/proc/get_ride()
	var/mob/living/rider = loc
	if(!istype(rider))
		return
	var/datum/component/flight/broom/ride = rider.GetComponent(/datum/component/flight/broom)
	if(ride?.broom == src)
		return ride

/obj/item/broom/flying/attack_self(mob/user, list/modifiers)
	. = ..()
	var/datum/component/flight/broom/ride = get_ride()
	if(ride)
		ride.try_land()
		return
	mount(user)

/obj/item/broom/flying/proc/mount(mob/living/rider)
	if(!can_ride(rider))
		to_chat(rider, span_warning("[src] hangs in my hand like any other broom."))
		return
	recount_charge()
	if(charge <= max_charge * 0.05)
		to_chat(rider, span_warning("[src] barely stirs. It needs rest, or a mana potion."))
		return
	if(!check_takeoff(rider))
		return
	rider.visible_message(span_notice("[rider] swings a leg over [src]."), span_notice("I swing a leg over [src]."))
	if(!do_after(rider, BROOM_MOUNT_TIME, src, extra_checks = CALLBACK(src, PROC_REF(check_takeoff), rider)))
		return
	recount_charge()
	var/datum/component/flight/broom/ride = rider.AddComponent(/datum/component/flight/broom, src)
	if(!ride)
		return
	playsound(rider, 'sound/mobs/wingflap.ogg', 40, TRUE)
	to_chat(rider, span_notice("[src] lifts me off the ground."))
	ride.take_off()

/obj/item/broom/flying/proc/check_takeoff(mob/living/rider)
	var/reason = rider.is_holding(src) ? rider.get_takeoff_refusal() : "must be in hand!"
	if(!reason && rider.encumbrance >= ENCUMBRANCE_HEAVY)
		reason = "too heavy!"
	if(!reason)
		return TRUE
	rider.balloon_alert(rider, reason)
	return FALSE

/// Mana potions poured on the broom restore its charge, stronger ointments improve it, and trinkets are tied on.
/obj/item/broom/flying/attackby(obj/item/I, mob/living/user, list/modifiers)
	var/static/list/charge_per_unit = list(
		/datum/reagent/medicine/manapot/weak = 0.5,
		/datum/reagent/medicine/manapot = 1,
		/datum/reagent/medicine/strongmana = 3,
	)
	if(is_type_in_typecache(I, GLOB.broom_charms))
		tie_charm(I, user)
		return TRUE
	if(try_upgrade(I, user))
		return TRUE
	if(!I.reagents?.total_volume || !I.is_drainable())
		return ..()
	for(var/reagent_type in charge_per_unit)
		var/available = I.reagents.get_reagent_amount(reagent_type)
		if(!available)
			continue
		recount_charge()
		if(charge >= max_charge)
			to_chat(user, span_warning("[src] is brimming with power already."))
			return TRUE
		var/used = min(available, (max_charge - charge) / charge_per_unit[reagent_type])
		I.reagents.remove_reagent(reagent_type, used)
		charge = min(max_charge, charge + used * charge_per_unit[reagent_type])
		user.visible_message(span_notice("[user] pours [I] over [src]."), span_notice("I pour [I] over [src], and its hum grows stronger."))
		return TRUE
	return ..()

/datum/supply_pack/tools/flying_broom
	name = "Witch's Broom"
	desc = "Carries a rider with a gift for magic. No refunds for those without."
	cost = 600
	contains = /obj/item/broom/flying
	allowed_start = FALSE

// The ride

/// Flight on a broom held in hand. The broom pays; the rider only has to hold on.
/datum/component/flight/broom
	can_perch = FALSE
	spent_message = "The broom shudders and sinks. Its power is spent!"
	var/obj/item/broom/flying/broom
	/// The broom drawn between the rider's legs, and the charms that hang from it.
	var/list/drawn_broom
	/// The rider has been warned that the charge is low.
	var/low_told = FALSE

/datum/component/flight/broom/Initialize(obj/item/broom/flying/new_broom)
	. = ..()
	if(. == COMPONENT_INCOMPATIBLE)
		return
	if(!istype(new_broom))
		return COMPONENT_INCOMPATIBLE
	broom = new_broom

/datum/component/flight/broom/RegisterWithParent()
	var/mob/living/rider = parent
	RegisterSignals(broom, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING), PROC_REF(on_broom_lost))
	RegisterSignal(rider, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_rider_turned))
	rider.add_movespeed_modifier(MOVESPEED_ID_FLYING_BROOM, multiplicative_slowdown = -broom.speed_bonus)
	broom.hide_inhand_icon = TRUE
	rider.update_inv_hands()
	show_charms()
	. = ..()
	grant_hum(rider)

/datum/component/flight/broom/UnregisterFromParent()
	. = ..()
	var/mob/living/rider = parent
	UnregisterSignal(broom, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING))
	UnregisterSignal(rider, COMSIG_ATOM_DIR_CHANGE)
	rider.remove_movespeed_modifier(MOVESPEED_ID_FLYING_BROOM)
	stop_hum(rider)
	QDEL_NULL(lantern_light)
	rider.cut_overlay(drawn_broom)
	drawn_broom = null
	broom.hide_inhand_icon = initial(broom.hide_inhand_icon)
	broom.charge_counted_at = world.time
	broom = null
	if(!QDELETED(rider))
		rider.update_inv_hands()

/// Talons are no help to someone sitting on a broom.
/datum/component/flight/broom/get_grounding_reason()
	var/mob/living/rider = parent
	if(rider.encumbrance >= ENCUMBRANCE_HEAVY)
		return "too heavy!"
	return ..()

/datum/component/flight/broom/spend_effort(tiles = 0, levels = 0)
	var/mob/living/rider = parent
	var/tile_cost = rider.m_intent == MOVE_INTENT_RUN ? BROOM_BOOST_COST : BROOM_CRUISE_COST
	broom.charge = max(0, broom.charge - tiles * tile_cost - levels * BROOM_CLIMB_COST)
	if(!broom.charge)
		return FALSE
	if(!low_told && broom.charge <= broom.max_charge * BROOM_LOW_SHARE)
		low_told = TRUE
		to_chat(rider, span_warning("[broom] coughs under me. It won't carry me much farther."))
	return TRUE

/datum/component/flight/broom/on_moved(mob/living/flier, atom/old_loc, dir, forced)
	. = ..()
	if(QDELETED(src))
		return
	tiles_flown++
	broom.jingle()

/datum/component/flight/broom/proc/on_broom_lost(datum/source)
	SIGNAL_HANDLER
	to_chat(parent, span_userdanger("The broom is gone from under me!"))
	end_flight()

/datum/component/flight/broom/proc/on_rider_turned(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	draw_broom(new_dir)

/// Lays the broom level under the rider, bristles behind.
/datum/component/flight/broom/proc/draw_broom(direction)
	var/mob/living/rider = parent
	if(drawn_broom)
		rider.cut_overlay(drawn_broom)
	var/mutable_appearance/stick = mutable_appearance(broom.icon, broom.icon_state)
	stick.color = broom.color
	// The sprite points its handle up and to the right.
	var/matrix/pose = matrix()
	var/list/charm_spots
	switch(direction)
		if(WEST, NORTHWEST, SOUTHWEST)
			pose.Turn(-135)
			stick.pixel_x = -2
			stick.pixel_y = -7
			charm_spots = list(list(-15, -13), list(5, -13))
		if(NORTH)
			pose.Turn(-45)
			pose.Scale(0.8, 0.6)
			stick.pixel_y = -6
			charm_spots = list(list(7, -13), list(-7, -13))
		if(SOUTH)
			pose.Turn(135)
			pose.Scale(0.8, 0.6)
			stick.pixel_y = -12
			charm_spots = list(list(5, -19), list(-5, -15))
		else
			pose.Turn(45)
			stick.pixel_x = 2
			stick.pixel_y = -7
			charm_spots = list(list(15, -13), list(-5, -13))
	stick.transform = pose
	drawn_broom = list(stick) + broom.get_charm_overlays(charm_spots, lit = TRUE)
	// The bristles trail behind the rider, so only from the back are they nearer to the viewer.
	for(var/mutable_appearance/part as anything in drawn_broom)
		part.layer = direction == NORTH ? -HANDS_LAYER : -BODY_BEHIND_LAYER
	rider.add_overlay(drawn_broom)

#undef BROOM_CRUISE_COST
#undef BROOM_BOOST_COST
#undef BROOM_CLIMB_COST
#undef BROOM_CHARGE_REGEN
#undef BROOM_LOW_SHARE
#undef BROOM_MOUNT_TIME
#undef MOVESPEED_ID_FLYING_BROOM
