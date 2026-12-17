// Cave mouths in the world that lead rescuers down into the shared kidnap lairs, and the lair walls.

/// World-side mouth of one shared kidnap lair. Holds no lair reference; it looks the lair up on each use.
/obj/structure/kidnap_lair_mouth
	name = "cave mouth"
	desc = "A dark burrow mouth, trampled and scuffed. Something drags its prey down here."
	icon = 'icons/turf/floors.dmi'
	icon_state = "hole1"
	anchored = TRUE
	density = FALSE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	/// Captivity profile of the lair below. Null leads nowhere.
	var/lair_profile_type
	/// Stable key the lair's captors use.
	var/lair_key

/obj/structure/kidnap_lair_mouth/examine(mob/user)
	. = ..()
	. += span_notice("Use it with an empty hand to climb down after the captives.")

/obj/structure/kidnap_lair_mouth/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	try_enter(user)

/// Climbs down when the lair is loaded and holds a captive; otherwise it is quiet inside.
/obj/structure/kidnap_lair_mouth/proc/try_enter(mob/living/user)
	if(!isliving(user) || !user.Adjacent(src))
		return FALSE
	var/datum/pocket_dimension/defeat_captivity/lair = get_loaded_shared_kidnap_lair(lair_profile_type, lair_key)
	if(!lair || !lair.captive_count())
		to_chat(user, span_notice("I peer down into [src]. It is quiet inside."))
		return FALSE
	user.visible_message(span_notice("[user] climbs down into [src]."), span_notice("I climb down into [src]."))
	if(!lair.admit_rescuer(user, src))
		to_chat(user, span_warning("I cannot find a way down into [src]."))
		return FALSE
	return TRUE

/obj/structure/kidnap_lair_mouth/wolf_den
	name = "wolf den"
	desc = "A low burrow that reeks of wet fur. Wolves drag their prey down here."
	lair_profile_type = /datum/defeat_captivity_profile/shared/wolfden
	lair_key = "wolfden_lair"

/obj/structure/kidnap_lair_mouth/greenskin
	name = "greenskin tunnel"
	desc = "A crude tunnel mouth propped up with poles and bones. Goblins, orcs and rousmen drag captives down here."
	lair_profile_type = /datum/defeat_captivity_profile/shared/greenskin
	lair_key = "greenskin_lair"

/obj/structure/kidnap_lair_mouth/bandit
	name = "hidden cave mouth"
	desc = "A narrow cave mouth behind a screen of brush. Bandits, raiders and deserters take their captives down here."
	lair_profile_type = /datum/defeat_captivity_profile/shared/bandit
	lair_key = "bandit_lair"

/obj/structure/kidnap_lair_mouth/tentacle
	name = "slick burrow"
	desc = "A wet hole ringed with twitching tendrils. Tentacles pull their prey down here."
	color = "#c08ab0"
	lair_profile_type = /datum/defeat_captivity_profile/shared/tentacle/pocket
	lair_key = "tentacle_lair"

/obj/structure/kidnap_lair_mouth/den
	name = "beast den"
	desc = "A wide cave mouth strewn with gnawed bones. Beasts drag their prey down here."
	lair_profile_type = /datum/defeat_captivity_profile/shared/den
	lair_key = "den_lair"

/// Someone who came into a kidnap lair through a cave mouth. The lair exit takes them back to it.
/datum/component/lair_rescuer
	dupe_mode = COMPONENT_DUPE_HIGHLANDER
	/// The lair they came into.
	var/datum/weakref/lair_ref
	/// The mouth they came by.
	var/datum/weakref/mouth_ref

/datum/component/lair_rescuer/Initialize(datum/pocket_dimension/defeat_captivity/lair, obj/structure/kidnap_lair_mouth/mouth)
	if(!isliving(parent) || !istype(lair) || !istype(mouth))
		return COMPONENT_INCOMPATIBLE
	lair_ref = WEAKREF(lair)
	mouth_ref = WEAKREF(mouth)

/datum/component/lair_rescuer/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))

/datum/component/lair_rescuer/UnregisterFromParent()
	UnregisterSignal(parent, COMSIG_MOVABLE_MOVED)

/datum/component/lair_rescuer/Destroy(force)
	lair_ref = null
	mouth_ref = null
	return ..()

/// Leaving the lair by any way ends the mark.
/datum/component/lair_rescuer/proc/on_moved(datum/source)
	SIGNAL_HANDLER
	var/datum/pocket_dimension/defeat_captivity/lair = lair_ref?.resolve()
	if(!lair || QDELETED(lair) || !lair.contains_turf(get_turf(parent)))
		qdel(src)

/// The mouth's turf when this lair is the one they came into, else null.
/datum/component/lair_rescuer/proc/get_way_back(datum/pocket_dimension/defeat_captivity/lair)
	if(!lair || lair_ref?.resolve() != lair)
		return null
	var/obj/structure/kidnap_lair_mouth/mouth = mouth_ref?.resolve()
	if(!mouth || QDELETED(mouth))
		return null
	return get_turf(mouth)

/turf/closed/indestructible/maneater_stomach/flesh_lair
	name = "flesh wall"
	desc = "A heaving wall of warm flesh, threaded with slick tendrils."
	baseturfs = /turf/closed/indestructible/maneater_stomach/flesh_lair

/turf/open/floor/maneater_stomach/flesh_lair
	name = "flesh floor"
	desc = "Soft, ridged flesh slick with mucus. It flexes underfoot."
	baseturfs = /turf/open/floor/maneater_stomach/flesh_lair

/// Captives here share the tentacles' faction, so the lair's tentacles do not maul them.
/obj/effect/landmark/distress_spawner/tentacle
	name = "tentacle distress captive spawner"
	captive_faction = list("tentacles")

/// Captives in the beast den share its faction, so its residents leave them be.
/obj/effect/landmark/distress_spawner/den
	name = "beast den distress captive spawner"
	captive_faction = list(KIDNAP_DEN_FACTION)

/// Beast den resident; the den faction keeps it at peace with the den's other beasts.
/mob/living/simple_animal/hostile/retaliate/direbear/den_resident
	faction = list("bears", KIDNAP_DEN_FACTION)

/// Beast den resident; the den faction keeps it at peace with the den's other beasts.
/mob/living/simple_animal/hostile/retaliate/bigrat/den_resident
	faction = list(FACTION_RATS, KIDNAP_DEN_FACTION)
