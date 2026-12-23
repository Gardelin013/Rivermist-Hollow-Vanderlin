/// Kick factor of a talon slash, the same as a standing kick.
#define TALON_KICK_FACTOR 1.4
/// Pixels below the hands at which talons hold things.
#define TALON_HELD_OFFSET -11
/// Heaviest passenger talons can hold, gear included.
#define TALON_PASSENGER_WEIGHT 90
/// Share of the carry capacity at which a flier is too heavy to fly.
#define TALON_OWN_LOAD_SHARE 0.6

/// On the wing: the arms are busy beating, so the feet hold, grab and strike through the two hand slots.
/datum/component/talon_feet
	dupe_mode = COMPONENT_DUPE_UNIQUE
	/// Wings whose dive the flier can use while the talons are free to strike.
	var/obj/item/organ/wings/flight/wings

/datum/component/talon_feet/Initialize(obj/item/organ/wings/flight/new_wings)
	if(!iscarbon(parent) || !istype(new_wings))
		return COMPONENT_INCOMPATIBLE
	wings = new_wings

/datum/component/talon_feet/Destroy(force)
	. = ..()
	wings = null

/datum/component/talon_feet/RegisterWithParent()
	if(QDELETED(wings.dive))
		wings.dive = new(wings)
	wings.dive.Grant(parent)
	ADD_TRAIT(parent, TRAIT_TALON_GRIP, REF(src))
	RegisterSignal(parent, COMSIG_MOB_ATTACK_RANGED, PROC_REF(on_reach))
	RegisterSignal(parent, COMSIG_HUMAN_EARLY_UNARMED_ATTACK, PROC_REF(on_reach_down))
	RegisterSignal(parent, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_swing))
	RegisterSignals(parent, list(COMSIG_MOB_EQUIPPED_ITEM, COMSIG_MOB_UNEQUIPPED_ITEM), PROC_REF(on_gear_changed))
	loosen_grips()
	refresh_grip()

/datum/component/talon_feet/UnregisterFromParent()
	wings.dive?.Remove(parent)
	UnregisterSignal(parent, list(COMSIG_MOB_ATTACK_RANGED, COMSIG_HUMAN_EARLY_UNARMED_ATTACK, COMSIG_MOB_ITEM_ATTACK, COMSIG_MOB_EQUIPPED_ITEM, COMSIG_MOB_UNEQUIPPED_ITEM))
	REMOVE_TRAIT(parent, TRAIT_TALON_GRIP, REF(src))
	if(!QDELETED(parent))
		refresh_grip()

/// Feet can't share a grip. Things that always take both hands stay clutched in both feet.
/datum/component/talon_feet/proc/loosen_grips()
	var/mob/living/carbon/flier = parent
	for(var/obj/item/held in flier.held_items)
		if(QDELETED(held))
			continue
		var/datum/component/two_handed/grip = held.GetComponent(/datum/component/two_handed)
		if(grip && !grip.require_twohands)
			grip.unwield(flier)
		held.toggle_altgrip(flier, FALSE)
	drop_from_missing_legs()

/// A leg lost before or during the flight holds nothing.
/datum/component/talon_feet/proc/drop_from_missing_legs()
	var/mob/living/carbon/flier = parent
	for(var/index in 1 to length(flier.held_items))
		if(flier.held_items[index] && !flier.has_hand_for_held_index(index))
			flier.dropItemToGround(flier.held_items[index])

/// Redraws everything that depends on whether hands or feet do the holding.
/datum/component/talon_feet/proc/refresh_grip()
	var/mob/living/carbon/flier = parent
	flier.update_a_intents()
	flier.update_inv_hands()
	for(var/index in flier.hud_used?.hand_slots)
		var/atom/movable/screen/inventory/hand/box = flier.hud_used.hand_slots[index]
		box.name = flier.get_held_index_name(box.held_index)
		box.update_appearance(UPDATE_OVERLAYS)
	var/datum/component/riding/riding = flier.GetComponent(/datum/component/riding)
	riding?.update_parent_layer_and_offsets(flier.dir)

/// Boots cover the talons.
/datum/component/talon_feet/proc/on_gear_changed(mob/living/carbon/flier, obj/item/gear)
	SIGNAL_HANDLER
	if(istype(gear, /obj/item/clothing/shoes))
		flier.update_a_intents()

/datum/component/talon_feet/proc/on_swing(mob/living/carbon/flier, mob/living/target)
	SIGNAL_HANDLER
	var/obj/item/weapon = flier.get_active_held_item()
	if(!weapon || !HAS_TRAIT(weapon, TRAIT_WIELDED))
		return
	to_chat(flier, span_warning("I can carry [weapon] in my talons, but not swing it."))
	return COMPONENT_CANCEL_ATTACK_CHAIN

// Snatching

/datum/component/talon_feet/proc/on_reach(mob/living/carbon/flier, atom/target, list/modifiers)
	SIGNAL_HANDLER
	if(!isitem(target) || flier.get_active_held_item() || !can_snatch(target))
		return
	INVOKE_ASYNC(src, PROC_REF(snatch), target)
	return COMPONENT_CANCEL_ATTACK_CHAIN

/// Clicks on anything seen through open air land on the air itself, so take the topmost thing lying beneath it.
/datum/component/talon_feet/proc/on_reach_down(mob/living/carbon/flier, atom/target)
	SIGNAL_HANDLER
	var/turf/air = target
	if(!isopenspace(air) || air.holds_flier())
		return
	var/obj/item/prey
	for(var/obj/item/candidate in GET_TURF_BELOW(air))
		if(can_snatch(candidate) && (!prey || candidate.layer >= prey.layer))
			prey = candidate
	if(prey)
		INVOKE_ASYNC(src, PROC_REF(snatch), prey)
	else
		flier.balloon_alert(flier, "nothing to snatch!")
	return COMPONENT_CANCEL_ATTACK_CHAIN

/// Whether this lies loose on the level below, with nothing between it and the flier.
/datum/component/talon_feet/proc/can_snatch(obj/item/prey)
	var/mob/living/carbon/flier = parent
	var/turf/spot = prey.loc
	if(!isturf(spot) || !isturf(flier.loc) || prey.anchored || prey.w_class >= WEIGHT_CLASS_GIGANTIC)
		return FALSE
	var/turf/above = GET_TURF_ABOVE(spot)
	if(!isopenspace(above) || (above != flier.loc && !above.Adjacent(flier)))
		return FALSE
	return above.zPassOut(prey, DOWN, spot)

/// Dips down for something on the level below.
/datum/component/talon_feet/proc/snatch(obj/item/prey)
	var/mob/living/carbon/flier = parent
	var/turf/spot = prey.loc
	flier.changeNext_move(CLICK_CD_MELEE)
	animate(flier, pixel_z = -12, time = 0.2 SECONDS, easing = EASE_OUT, flags = ANIMATION_PARALLEL|ANIMATION_RELATIVE)
	animate(pixel_z = 12, time = 0.3 SECONDS, easing = EASE_IN, flags = ANIMATION_RELATIVE)
	prey.attempt_pickup(flier)
	if(QDELETED(src) || QDELETED(prey) || flier.get_active_held_item() != prey)
		return
	playsound(spot, 'sound/mobs/wingflap.ogg', 50, TRUE)
	spot.visible_message(span_warning("[flier] swoops down and snatches [prey]!"))
	to_chat(flier, span_notice("I swoop down and snatch [prey]."))
	var/datum/component/flight/flight = flier.GetComponent(/datum/component/flight)
	if(flight && !flight.spend_effort(levels = 1))
		to_chat(flier, span_warning(flight.spent_message))
		flight.land()

// What changes while the feet do the holding

/mob/living/carbon/has_hand_for_held_index(i, extra_checks)
	if(!HAS_TRAIT(src, TRAIT_TALON_GRIP))
		return ..()
	var/obj/item/bodypart/leg = get_bodypart((i % 2) ? BODY_ZONE_L_LEG : BODY_ZONE_R_LEG)
	return (leg && !leg.bodypart_disabled) ? leg : FALSE

/mob/living/carbon/get_held_index_name(i)
	if(!HAS_TRAIT(src, TRAIT_TALON_GRIP))
		return ..()
	return (i % 2) ? "left talon" : "right talon"

/datum/species/harpy/get_held_item_offset(mob/living/carbon/holder, hand_index)
	var/static/list/foot_offset = list(0, TALON_HELD_OFFSET)
	if(HAS_TRAIT(holder, TRAIT_TALON_GRIP))
		return foot_offset
	return ..()

/mob/living/carbon/human/get_punch_dmg()
	if(HAS_TRAIT(src, TRAIT_TALON_GRIP))
		return get_kick_damage(TALON_KICK_FACTOR)
	return ..()

/// Bare talons slash; booted feet only kick.
/datum/intent/unarmed/punch/New(Mastermob, Masteritem)
	. = ..()
	var/mob/living/carbon/human/flier = Mastermob
	if(!istype(flier) || !HAS_TRAIT(flier, TRAIT_TALON_GRIP))
		return
	if(flier.shoes && !flier.shoes.leaves_feet_bare())
		name = "kick"
		icon_state = "instrike"
		attack_verb = list("kicks", "stamps on")
		blade_class = BCLASS_BLUNT
		miss_text = "kicks at the air!"
		return
	name = "talons"
	icon_state = "inclaw"
	attack_verb = list("rakes", "slashes", "rips at")
	animname = "claw"
	hitsound = "smallslash"
	blade_class = BCLASS_CUT
	item_damage_type = "slash"
	miss_text = "rakes the air!"
	miss_sound = "blunthwoosh"

/datum/component/two_handed/wield(mob/living/carbon/user)
	if(!require_twohands && HAS_TRAIT(user, TRAIT_TALON_GRIP))
		to_chat(user, span_warning("My talons can't share a grip on [parent]."))
		return
	return ..()

/obj/item/gun/ballistic/can_trigger_gun(mob/living/user)
	if(HAS_TRAIT(user, TRAIT_TALON_GRIP))
		to_chat(user, span_warning("I can't aim [src] with my feet. I need to perch first."))
		return FALSE
	return ..()

/obj/item/weapon/shield/hit_reaction(mob/living/carbon/human/owner, atom/movable/hitby, attack_text = "the projectile", final_block_chance = 0, damage = 0, attack_type = MELEE_ATTACK)
	if(HAS_TRAIT(owner, TRAIT_TALON_GRIP))
		return 0
	return ..()

/mob/living/get_shield_block_chance()
	if(HAS_TRAIT(src, TRAIT_TALON_GRIP))
		return 0
	return ..()

/mob/living/calculate_parry_values(obj/item/mainhand, obj/item/offhand)
	if(HAS_TRAIT(src, TRAIT_TALON_GRIP))
		if(istype(mainhand, /obj/item/weapon/shield))
			mainhand = null
		if(istype(offhand, /obj/item/weapon/shield))
			offhand = null
	return ..(mainhand, offhand)

/// Marks the hand boxes that stand for feet.
/atom/movable/screen/inventory/hand/update_overlays()
	. = ..()
	var/static/mutable_appearance/talon_overlay
	if(!talon_overlay)
		talon_overlay = mutable_appearance('icons/mob/roguehud.dmi', "inclaw", alpha = 140)
	if(hud?.mymob && HAS_TRAIT(hud.mymob, TRAIT_TALON_GRIP))
		. += talon_overlay

// Passengers

/// Whether a passenger is all that makes this mob too heavy to fly, and one they can lift anyway.
/mob/living/proc/can_lift_passenger()
	return FALSE

// People only end up on someone's back by climbing on themselves or by being too helpless to stand.
/mob/living/carbon/human/can_lift_passenger()
	var/obj/item/organ/wings/flight/wings = getorganslot(ORGAN_SLOT_WINGS)
	if(!istype(wings) || !wings.talon_feet || length(buckled_mobs) != 1)
		return FALSE
	var/mob/living/passenger = buckled_mobs[1]
	var/passenger_weight = passenger.get_mob_weight() + passenger.carry_weight
	if(passenger_weight > TALON_PASSENGER_WEIGHT)
		return FALSE
	return carry_weight - passenger_weight < maximum_carry_weight * TALON_OWN_LOAD_SHARE

/// Someone held in talons hangs below the flier. Tiny folk keep their seat on the shoulder.
/datum/component/riding/creature/human/get_rider_offsets_and_layers(pass_index, mob/offsetter)
	if(!HAS_TRAIT(parent, TRAIT_TALON_GRIP) || HAS_TRAIT(offsetter, TRAIT_TINY))
		return ..()
	return list(
		TEXT_NORTH = list(0, -16, BELOW_MOB_LAYER),
		TEXT_SOUTH = list(0, -16, BELOW_MOB_LAYER),
		TEXT_EAST = list(0, -16, BELOW_MOB_LAYER),
		TEXT_WEST = list(0, -16, BELOW_MOB_LAYER),
	)

#undef TALON_KICK_FACTOR
#undef TALON_HELD_OFFSET
#undef TALON_PASSENGER_WEIGHT
#undef TALON_OWN_LOAD_SHARE
