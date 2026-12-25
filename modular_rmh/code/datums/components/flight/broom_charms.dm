#define BROOM_CHARM_SLOTS 2
/// Size of a hanging charm next to the item itself.
#define BROOM_CHARM_SCALE 0.4
#define BROOM_CHARM_TIE_TIME (2 SECONDS)
#define BROOM_JINGLE_DELAY (1.5 SECONDS)

/// What can be tied to a flying broom.
GLOBAL_LIST_INIT(broom_charms, typecacheof(list(
	/obj/item/flashlight/flare/torch/lantern,
	/obj/item/jingle_bells,
	/obj/item/catbell,
	/obj/item/natural/feather,
	/obj/item/natural/cloth,
	/obj/item/clothing/neck/psycross,
)))

// Strips of cloth hang from brooms as ribbons, so they can be dyed.
/obj/item/natural/cloth
	dyeable = TRUE

/obj/item/broom/flying
	dyeable = TRUE
	/// Trinkets tied to the broom, kept inside it. The first hangs from the handle, the second from the bristles.
	var/list/obj/item/charms = list()
	COOLDOWN_DECLARE(jingle)

// A broom sweeps whatever it is used on, which would keep it out of the dye.
/obj/item/broom/flying/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(istype(interacting_with, /obj/structure/dye_bin))
		return NONE
	return ..()

/obj/item/broom/flying/proc/tie_charm(obj/item/charm, mob/living/user)
	if(length(charms) >= BROOM_CHARM_SLOTS)
		to_chat(user, span_warning("There is no room for another charm on [src]."))
		return
	if(length(charm.contents))
		to_chat(user, span_warning("Something is inside [charm]. I had better not tie it to a broom."))
		return
	user.visible_message(span_notice("[user] starts to tie [charm] to [src]."), span_notice("I start to tie [charm] to [src]."))
	if(!do_after(user, BROOM_CHARM_TIE_TIME, src) || length(charms) >= BROOM_CHARM_SLOTS || length(charm.contents))
		return
	if(!user.transferItemToLoc(charm, src))
		return
	var/obj/item/flashlight/flare/torch/lantern/lantern = charm
	if(istype(lantern) && lantern.on)
		lantern.turn_off()
	charms += charm
	update_charms()

/obj/item/broom/flying/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. != SECONDARY_ATTACK_CALL_NORMAL || !length(charms))
		return
	var/obj/item/charm = charms[length(charms)]
	user.visible_message(span_notice("[user] unties [charm] from [src]."), span_notice("I untie [charm] from [src]."))
	user.put_in_hands(charm)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/item/broom/flying/Exited(atom/movable/gone, direction)
	. = ..()
	if(!(gone in charms))
		return
	charms -= gone
	if(!QDELETED(src))
		update_charms()

/obj/item/broom/flying/proc/update_charms()
	update_appearance(UPDATE_OVERLAYS)
	var/datum/component/flight/broom/ride = get_ride()
	ride?.show_charms()

/obj/item/broom/flying/update_overlays()
	. = ..()
	. += get_charm_overlays(list(list(7, -1), list(-1, -9)))

/// The charms drawn small at the given list(x, y) spots, one spot for each slot.
/obj/item/broom/flying/proc/get_charm_overlays(list/spots, lit = FALSE)
	. = list()
	for(var/i in 1 to length(charms))
		var/obj/item/charm = charms[i]
		var/state = charm.icon_state
		if(lit && istype(charm, /obj/item/flashlight/flare/torch/lantern))
			state = "[initial(charm.icon_state)]-on"
		var/mutable_appearance/hanging = mutable_appearance(charm.icon, state)
		hanging.color = charm.color
		hanging.appearance_flags = RESET_COLOR
		hanging.transform = matrix().Scale(BROOM_CHARM_SCALE)
		var/list/spot = spots[i]
		hanging.pixel_x = spot[1]
		hanging.pixel_y = spot[2]
		. += hanging

/// Bells on the broom ring as it flies.
/obj/item/broom/flying/proc/jingle()
	if(!COOLDOWN_FINISHED(src, jingle))
		return
	for(var/obj/item/charm as anything in charms)
		if(!istype(charm, /obj/item/jingle_bells) && !istype(charm, /obj/item/catbell))
			continue
		COOLDOWN_START(src, jingle, BROOM_JINGLE_DELAY)
		playsound(src, SFX_JINGLE_BELLS, 30, TRUE)
		return

/datum/component/flight/broom
	/// Light of a lantern tied to the broom. The broom keeps it burning, and only in flight.
	var/obj/effect/dummy/lighting_obj/moblight/lantern_light

/datum/component/flight/broom/proc/show_charms()
	var/mob/living/rider = parent
	draw_broom(rider.dir)
	QDEL_NULL(lantern_light)
	var/obj/item/flashlight/flare/torch/lantern/lantern = locate() in broom.charms
	if(lantern)
		lantern_light = rider.mob_light(lantern.light_color, lantern.light_outer_range, lantern.light_power)

#undef BROOM_CHARM_SLOTS
#undef BROOM_CHARM_SCALE
#undef BROOM_CHARM_TIE_TIME
#undef BROOM_JINGLE_DELAY
