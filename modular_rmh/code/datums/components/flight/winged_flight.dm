/// Stamina spent per tile at a steady pace.
#define WING_CRUISE_COST 0.75
/// Stamina spent per tile at full speed.
#define WING_SPRINT_COST 1.5
/// Stamina spent to climb a level.
#define WING_CLIMB_COST 4
/// How much harder it is to fly with someone in the talons.
#define WING_LADEN_FACTOR 2
/// Share of spent stamina at which the flier is told to rest.
#define WING_WEARY_SHARE 0.75

/// Flight on the flier's own wings, paid for in stamina.
/datum/component/flight/winged
	var/obj/item/organ/wings/flight/wings
	/// The flier has been told to rest since they last did.
	var/weary = FALSE

/datum/component/flight/winged/Initialize(obj/item/organ/wings/flight/new_wings)
	. = ..()
	if(. == COMPONENT_INCOMPATIBLE)
		return
	if(!istype(new_wings))
		return COMPONENT_INCOMPATIBLE
	wings = new_wings
	heavy = wings.heavy_flier
	time_limit = wings.flight_time
	if(wings.hover_only)
		movement_trait = TRAIT_MOVE_FLOATING
		can_perch = FALSE
	if(wings.rests_aloft)
		perch_hint = "With nothing to rest on, I can hang still on spread wings and recover more slowly."

/datum/component/flight/winged/UnregisterFromParent()
	stop_resting_aloft()
	return ..()

/datum/component/flight/winged/Destroy(force)
	. = ..()
	wings = null

/datum/component/flight/winged/is_strenuous()
	return movement_trait == TRAIT_MOVE_FLYING && !resting_aloft && !wings.is_effortless(parent)

/datum/component/flight/winged/spend_effort(tiles = 0, levels = 0)
	if(!is_strenuous())
		return TRUE
	var/mob/living/flier = parent
	var/effort = tiles * (flier.m_intent == MOVE_INTENT_RUN ? WING_SPRINT_COST : WING_CRUISE_COST) + levels * WING_CLIMB_COST
	if(is_laden())
		effort *= WING_LADEN_FACTOR
	if(!flier.adjust_stamina(effort))
		return FALSE
	if(!weary && flier.stamina >= flier.maximum_stamina * WING_WEARY_SHARE)
		weary = TRUE
		to_chat(flier, span_warning("My wings ache. I need to perch or land soon."))
	return TRUE

/// Carrying someone who would ground any other flier.
/datum/component/flight/winged/proc/is_laden()
	var/mob/living/flier = parent
	return flier.encumbrance >= ENCUMBRANCE_HEAVY

/datum/component/flight/winged/set_airborne(airborne)
	. = ..()
	if(!wings.talon_feet)
		return
	var/mob/living/carbon/flier = parent
	var/datum/component/talon_feet/talons = flier.GetComponent(/datum/component/talon_feet)
	if(!airborne)
		if(talons)
			qdel(talons)
			to_chat(flier, span_notice("My hands are free again."))
	else if(talons)
		talons.drop_from_missing_legs()
	else if(!perched && (flier.get_bodypart(BODY_ZONE_L_LEG) || flier.get_bodypart(BODY_ZONE_R_LEG)))
		to_chat(flier, span_notice("My arms are busy flying. My talons take over from my hands."))
		flier.AddComponent(/datum/component/talon_feet, wings)

/datum/component/flight/winged/toggle_perch()
	var/mob/living/flier = parent
	if(resting_aloft)
		stop_resting_aloft()
		return
	if(!perched && is_laden())
		flier.balloon_alert(flier, "not while carrying someone!")
		return
	if(!perched && wings.rests_aloft && !find_perch())
		rest_aloft()
		return
	return ..()

/datum/component/flight/winged/settle(turf/spot, obj/support)
	. = ..()
	weary = FALSE

#undef WING_CRUISE_COST
#undef WING_SPRINT_COST
#undef WING_CLIMB_COST
#undef WING_LADEN_FACTOR
#undef WING_WEARY_SHARE
