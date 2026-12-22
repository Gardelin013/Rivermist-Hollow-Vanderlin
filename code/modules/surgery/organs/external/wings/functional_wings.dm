/obj/item/organ/wings/flight
	/// Flight datum
	var/datum/action/item_action/organ_action/use/flight/fly
	/// What species ids get flight from these wings
	var/list/flight_for_species
	/// Cannot fly upwards
	var/hover_only = FALSE
	/// Longest stretch in the air before these wings need a rest; null for no limit
	var/flight_time = null
	/// Carries someone too large to balance on statues and lamp posts
	var/heavy_flier = FALSE
	/// In the air the owner's feet take over from the hands
	var/talon_feet = FALSE
	/// Can hang still in the air to recover, with nothing underfoot
	var/rests_aloft = FALSE

/obj/item/organ/wings/flight/Destroy()
	QDEL_NULL(fly)
	return ..()

/obj/item/organ/wings/flight/Insert(mob/living/carbon/M, special, drop_if_replaced, new_zone = null)
	. = ..()
	if(length(flight_for_species) && !(M.dna?.species.id in flight_for_species))
		return
	if(QDELETED(fly))
		fly = new(src)
	fly.Grant(M)

/// Whether flying costs this flier no stamina.
/obj/item/organ/wings/flight/proc/is_effortless(mob/living/flier)
	return FALSE

/obj/item/organ/wings/flight/Remove(mob/living/carbon/M, special, drop_if_replaced)
	var/datum/component/flight/flight = fly?.get_flight()
	flight?.end_flight()
	. = ..()
	if(QDELETED(fly))
		return
	fly.Remove(M)

/obj/item/organ/wings/flight/harpy
	name = "harpy wings"
	accessory_type = /datum/sprite_accessory/wings/large/harpyswept
	flight_for_species = list(SPEC_ID_HARPY)
	talon_feet = TRUE

/obj/item/organ/wings/flight/kobold
	name = "kobold wings"
	accessory_type = /datum/sprite_accessory/wings/kobold
	flight_for_species = list(SPEC_ID_KOBOLD, SPEC_ID_KOBOLD_FORMIKRAG)
	hover_only = TRUE
	flight_time = 5 SECONDS

/obj/item/organ/wings/flight/dragonborn
	name = "dragonborn wings"
	accessory_type = /datum/sprite_accessory/wings/huge/dragon
	flight_for_species = list(SPEC_ID_DRAGONBORN)
	flight_time = 20 SECONDS
	heavy_flier = TRUE

/obj/item/organ/wings/flight/aasimar
	name = "aasimar wings"
	accessory_type = /datum/sprite_accessory/wings/huge/angel
	flight_for_species = list(SPEC_ID_AASIMAR)
	flight_time = 1 MINUTES
	can_open = TRUE
	heavy_flier = TRUE
	rests_aloft = TRUE

/datum/action/item_action/organ_action/use/flight
	name = "Toggle Flying"
	desc = "Take to the skies or return to the ground."
	button_icon_state = "flight"
	var/active_background_icon_state = "spell1"

/datum/action/item_action/organ_action/use/flight/Grant(mob/grant_to)
	. = ..()
	if(owner)
		RegisterSignal(owner, COMSIG_LIVING_FLIGHT_ENDED, PROC_REF(on_flight_ended), override = TRUE)

/datum/action/item_action/organ_action/use/flight/Remove(mob/remove_from)
	UnregisterSignal(remove_from, COMSIG_LIVING_FLIGHT_ENDED)
	return ..()

/// The flight these wings are keeping up, if any.
/datum/action/item_action/organ_action/use/flight/proc/get_flight()
	return owner?.GetComponent(/datum/component/flight/winged)

/datum/action/item_action/organ_action/use/flight/do_effect(trigger_flags)
	. = ..()
	var/datum/component/flight/flight = get_flight()
	if(trigger_flags & TRIGGER_SECONDARY_ACTION)
		owner.balloon_alert(owner, "[flight ? "" : "not "]flying.")
		return

	if(flight)
		flight.try_land()
		return

	if(!can_takeoff())
		return
	if(do_after(owner, 5 SECONDS, owner, extra_checks = CALLBACK(src, PROC_REF(can_takeoff))))
		start_flying()

/datum/action/item_action/organ_action/use/flight/proc/can_takeoff()
	if(!isliving(owner))
		return FALSE
	var/mob/living/flier = owner
	var/reason = flier.get_takeoff_refusal()
	if(reason)
		flier.balloon_alert(flier, reason)
		return FALSE
	return TRUE

/datum/action/item_action/organ_action/use/flight/apply_button_background(atom/movable/screen/movable/action_button/current_button)
	if(active_background_icon_state)
		background_icon_state = is_action_active(current_button) ? active_background_icon_state : initial(src.background_icon_state)
	return ..()

/datum/action/item_action/organ_action/use/flight/is_action_active(atom/movable/screen/movable/action_button/current_button)
	return !!get_flight()

/datum/action/item_action/organ_action/use/flight/proc/start_flying()
	var/obj/item/organ/wings/flight/wings = target
	var/datum/component/flight/winged/flight = owner.AddComponent(/datum/component/flight/winged, wings)
	if(!flight)
		return
	to_chat(owner, span_notice("I start flying."))
	if(wings.flight_time)
		to_chat(owner, span_notice("My wings can carry me for about [DisplayTimeText(wings.flight_time)][flight.can_perch ? " before I need to rest" : ""]."))
	playsound(owner, 'sound/mobs/wingflap.ogg', 75, FALSE)
	flight.take_off()
	build_all_button_icons(update_flags = UPDATE_BUTTON_BACKGROUND)

/datum/action/item_action/organ_action/use/flight/proc/on_flight_ended(datum/source)
	SIGNAL_HANDLER
	build_all_button_icons(update_flags = UPDATE_BUTTON_BACKGROUND)
