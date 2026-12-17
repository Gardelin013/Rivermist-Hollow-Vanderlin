// Captors in the world: the shoulder carry or scruff drag to the lair, roadside frames, and bondage structures.

/mob/living
	/// How this mob takes prey away in the world. Lairs and tentacles keep the stationary haul.
	var/kidnap_carry_mode = KIDNAP_CARRY_NONE
	/// Humanoid packs that may bind prey in a structure on the spot instead of taking it to the lair.
	var/kidnap_builds_frames = FALSE
	/// The carry this captor is running now. Owned here, cleared when the carry ends.
	var/tmp/datum/kidnap_carry/kidnap_carry
	/// A captor whose carry broke leaves the prey alone until this time.
	var/tmp/kidnap_lift_after = 0

/mob/living/carbon/human
	kidnap_carry_mode = KIDNAP_CARRY_SHOULDER

/mob/living/simple_animal/hostile/retaliate/wolf
	kidnap_carry_mode = KIDNAP_CARRY_DRAG

/mob/living/simple_animal/hostile/werewolf
	kidnap_carry_mode = KIDNAP_CARRY_DRAG

// Orcs have no hands to lift with, so they drag like beasts.
/mob/living/simple_animal/hostile/orc
	kidnap_carry_mode = KIDNAP_CARRY_DRAG
	kidnap_builds_frames = TRUE

/mob/living/carbon/human/species/goblin/npc
	kidnap_builds_frames = TRUE

/mob/living/carbon/human/species/human/northern/highwayman
	kidnap_builds_frames = TRUE

/mob/living/carbon/human/species/human/northern/highwayman/dk_goon
	kidnap_builds_frames = FALSE

/mob/living/carbon/human/species/human/northern/thief
	kidnap_builds_frames = TRUE

/mob/living/proc/kidnap_has_lair()
	return kidnap_lair_tag || kidnap_captivity_profile

// A tamed or owned animal never carries anyone off.
/mob/living/simple_animal/kidnap_has_lair()
	if(tame || owner)
		return FALSE
	return ..()

/mob/living/proc/get_kidnap_profile_type()
	return kidnap_captivity_profile || get_defeat_captivity_profile_for_lair(kidnap_lair_tag)

/// TRUE outside every pocket: lair denizens and dungeon natives keep the old haul.
/mob/living/proc/kidnap_in_world()
	return !get_pocket_dimension_at(src)

/mob/living/proc/kidnap_can_build_frames()
	return kidnap_builds_frames && kidnap_in_world()

/// Carry mode for this kidnap; shared world lairs only, everything else hauls in place.
/mob/living/proc/get_kidnap_carry_mode()
	if(kidnap_carry_mode == KIDNAP_CARRY_NONE || !kidnap_in_world())
		return KIDNAP_CARRY_NONE
	if(!ispath(get_kidnap_profile_type(), /datum/defeat_captivity_profile/shared))
		return KIDNAP_CARRY_NONE
	return kidnap_carry_mode

/// Lair or frame, rolled once when the captor picks its prey.
/mob/living/proc/choose_kidnap_plan(mob/living/victim)
	if(!kidnap_can_build_frames())
		return KIDNAP_PLAN_LAIR
	if(!kidnap_has_lair() || world.time < kidnap_retry_after || kidnap_is_outnumbered(victim))
		return KIDNAP_PLAN_FRAME
	var/profile_type = get_kidnap_profile_type()
	var/datum/defeat_captivity_profile/profile = new profile_type(kidnap_lair_tag)
	var/full = profile.is_known_full(src, victim)
	qdel(profile)
	if(full || prob(KIDNAP_FRAME_CHANCE))
		return KIDNAP_PLAN_FRAME
	return KIDNAP_PLAN_LAIR

/// A frame or structure needs the prey at hand; rescuers about do not stop it.
/mob/living/proc/can_frame_kidnap_prey(mob/living/victim)
	return kidnap_can_build_frames() && is_kidnap_candidate(victim, allow_own_reservation = TRUE) && Adjacent(victim)

/// Starts the planned kidnap once the captor stands beside its prey. TRUE when something began.
/mob/living/proc/start_kidnap_of(mob/living/victim, plan)
	var/carry_mode = get_kidnap_carry_mode()
	if(plan == KIDNAP_PLAN_FRAME && kidnap_can_build_frames())
		var/obj/structure/spot = carry_mode == KIDNAP_CARRY_NONE ? null : find_free_world_bondage_structure(victim)
		if(spot)
			return try_lift_kidnap_prey(victim, spot)
		return try_build_roadside_frame(victim)
	if(!kidnap_has_lair())
		return FALSE
	if(carry_mode == KIDNAP_CARRY_NONE)
		return try_kidnap_defeated_prey(victim)
	return try_lift_kidnap_prey(victim, null)

/// Lifts or grabs the prey and starts a carry, to the lair or to the given structure.
/mob/living/proc/try_lift_kidnap_prey(mob/living/victim, obj/structure/destination)
	if(destination ? !can_frame_kidnap_prey(victim) : !can_kidnap_defeated_prey(victim))
		return FALSE
	if(!victim.try_reserve_kidnap(src) && victim.get_kidnap_reserver() != src)
		return FALSE
	var/carry_mode = get_kidnap_carry_mode()
	var/lifted = carry_mode == KIDNAP_CARRY_SHOULDER ? kidnap_shoulder_lift(victim) : kidnap_scruff_grab(victim)
	if(QDELETED(victim))
		return FALSE
	if(!lifted || QDELETED(src) || stat != CONSCIOUS)
		victim.clear_kidnap_reservation(src)
		if(pulling == victim)
			stop_pulling()
		return FALSE
	kidnap_carry = new /datum/kidnap_carry(src, victim, carry_mode, destination)
	return TRUE

/mob/living/proc/kidnap_shoulder_lift(mob/living/victim)
	if(!ishuman(src))
		return FALSE
	var/mob/living/carbon/human/carrier = src
	if(carrier.pulling != victim)
		carrier.start_pulling(victim, suppress_message = TRUE)
	if(carrier.pulling != victim)
		return FALSE
	ai_controller?.PauseAi(6 SECONDS)
	to_chat(victim, span_userdanger("[src] is hoisting me up to carry me off! Others have only moments to stop [p_them()]!"))
	victim.emote("scream")
	var/lifted = carrier.fireman_carry(victim)
	ai_controller?.ResumeAi()
	return lifted && !QDELETED(victim) && victim.buckled == src

/mob/living/proc/kidnap_scruff_grab(mob/living/victim)
	if(pulling != victim)
		start_handless_pull(victim, GRAB_PASSIVE, MOVE_FORCE_OVERPOWERING, suppress_message = TRUE)
	if(pulling != victim)
		return FALSE
	visible_message(
		span_userdanger("[src] seizes [victim] by the scruff and starts dragging [victim.p_them()] away!"),
		span_danger("I seize [victim] and start dragging [victim.p_them()] away..."),
	)
	victim.emote("scream")
	return TRUE

/// Walk checks: the hold, the reservation, no blow taken, and for the lair no crowd of rescuers.
/mob/living/proc/can_continue_kidnap_carry(datum/kidnap_carry/carry)
	if(stat != CONSCIOUS || !carry?.link_intact())
		return FALSE
	if(recent_damage_source_time >= carry.started_at)
		return FALSE
	if(carry.destination_ref)
		return TRUE
	return !kidnap_is_outnumbered(carry.resolve_victim())

/// A turf up to KIDNAP_CARRY_DISTANCE away, as far as possible from everything in avoid.
/mob/living/proc/pick_kidnap_retreat_turf(list/avoid)
	var/turf/here = get_turf(src)
	if(!here)
		return null
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.alldirs)
		var/turf/candidate = here
		for(var/i in 1 to KIDNAP_CARRY_DISTANCE)
			var/turf/next = get_step(candidate, direction)
			if(!next || isopenspace(next) || next.is_blocked_turf(exclude_mobs = TRUE))
				break
			candidate = next
		if(candidate == here)
			continue
		var/nearest_threat = KIDNAP_CARRY_DISTANCE * 2
		for(var/atom/threat as anything in avoid)
			nearest_threat = min(nearest_threat, get_dist(threat, candidate))
		var/score = get_dist(here, candidate) + nearest_threat * 2 + rand(0, 2)
		if(score > best_score)
			best = candidate
			best_score = score
	return best

/// Conscious people who are not of this pack and not the prey, within sight.
/mob/living/proc/get_kidnap_onlookers(mob/living/victim)
	var/list/onlookers = list()
	for(var/mob/living/nearby in view(KIDNAP_CARRY_DISTANCE, src))
		if(nearby == src || nearby == victim || nearby.stat != CONSCIOUS)
			continue
		if(!nearby.client && !nearby.mind && !iscarbon(nearby))
			continue
		if(kidnap_is_packmate(nearby))
			continue
		onlookers += nearby
	return onlookers

/// Walk over: into the lair and vanish, or bind the prey on the spot when the lair is shut.
/mob/living/proc/finish_kidnap_carry_to_lair(datum/kidnap_carry/carry)
	var/mob/living/victim = carry.release()
	if(!victim)
		return FALSE
	if(complete_kidnap_defeated_prey(victim))
		victim.clear_kidnap_reservation(src)
		kidnap_retry_after = 0
		visible_message(span_danger("[src] carries [victim] off out of sight."))
		// A lair that keeps followers takes the captor in, or leaves it outside once full.
		var/datum/component/kidnap_captivity/captivity = victim.GetComponent(/datum/component/kidnap_captivity)
		if(captivity?.profile?.max_followers)
			follow_captive_into_lair(victim)
		else
			vanish_into_lair()
		return TRUE
	kidnap_retry_after = world.time + KIDNAP_RETRY_COOLDOWN
	if(kidnap_can_build_frames() && build_frame_for(victim))
		return TRUE
	victim.clear_kidnap_reservation(src)
	visible_message(span_warning("[src] drops [victim], finding nowhere to take [victim.p_them()]."))
	return FALSE

/// A clientless captor leaves the world with its prey.
/mob/living/proc/vanish_into_lair()
	if(client || mind?.key)
		return
	ai_controller?.PauseAi(1 SECONDS)
	QDEL_IN(src, 1)

// --- Roadside frames and structures ---------------------------------------------------------------

/// TRUE when nothing dense or holding stands here, so a frame fits.
/proc/kidnap_frame_turf_ok(turf/spot)
	if(!spot || spot.density || isopenspace(spot))
		return FALSE
	for(var/obj/thing in spot)
		if(thing.density || thing.can_buckle)
			return FALSE
	return TRUE

/// The prey's own turf, else a free turf beside it.
/mob/living/proc/find_frame_turf(mob/living/victim)
	var/turf/victim_turf = get_turf(victim)
	if(kidnap_frame_turf_ok(victim_turf))
		return victim_turf
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(victim_turf, direction)
		if(kidnap_frame_turf_ok(beside))
			return beside
	return null

/// A free bondage structure in the world: unlocked, unlatched, empty. Wall glory holes and flesh walls do not count.
/proc/kidnap_structure_is_free(obj/structure/structure)
	if(QDELETED(structure) || !structure.anchored || !structure.can_buckle || length(structure.buckled_mobs))
		return FALSE
	if(istype(structure, /obj/structure/pillory))
		var/obj/structure/pillory/stocks = structure
		return !stocks.latched && !stocks.locked()
	if(!istype(structure, /obj/structure/bondage))
		return FALSE
	if(istype(structure, /obj/structure/bondage/gloryhole) || istype(structure, /obj/structure/bondage/flesh_wall))
		return FALSE
	var/obj/structure/bondage/restraint = structure
	return !restraint.latched

/// The nearest free bondage structure within KIDNAP_STRUCTURE_SEARCH_RANGE of the prey.
/mob/living/proc/find_free_world_bondage_structure(mob/living/victim)
	var/turf/center = get_turf(victim)
	if(!center)
		return null
	var/obj/structure/best
	var/best_distance = INFINITY
	// Line of sight, not light: a dark camp still has its structures.
	for(var/obj/structure/candidate in range(KIDNAP_STRUCTURE_SEARCH_RANGE, center))
		if(!kidnap_structure_is_free(candidate))
			continue
		var/distance = get_dist(center, candidate)
		if(distance < best_distance && can_see(center, candidate, KIDNAP_STRUCTURE_SEARCH_RANGE))
			best = candidate
			best_distance = distance
	return best

/mob/living/proc/try_build_roadside_frame(mob/living/victim)
	if(!can_frame_kidnap_prey(victim))
		return FALSE
	if(!victim.try_reserve_kidnap(src) && victim.get_kidnap_reserver() != src)
		return FALSE
	return build_frame_for(victim)

/// Lashes a crude X-frame beside the prey and binds it there. The caller holds the reservation.
/mob/living/proc/build_frame_for(mob/living/victim)
	if(!find_frame_turf(victim))
		victim.clear_kidnap_reservation(src)
		return FALSE
	ai_controller?.PauseAi(KIDNAP_FRAME_BUILD_TIME + 1 SECONDS)
	visible_message(
		span_danger("[src] stakes two rough poles into the ground beside [victim] and starts lashing them into an X!"),
		span_danger("I start lashing a frame together for [victim]..."),
	)
	var/built = do_after(
		src,
		KIDNAP_FRAME_BUILD_TIME,
		victim,
		timed_action_flags = IGNORE_TARGET_LOC_CHANGE | IGNORE_USER_DIR_CHANGE | IGNORE_HELD_ITEM | IGNORE_USER_DOING,
		interaction_key = "defeat_kidnap",
	)
	ai_controller?.ResumeAi()
	if(QDELETED(victim))
		return FALSE
	var/turf/spot = find_frame_turf(victim)
	if(!built || QDELETED(src) || !spot || victim.GetComponent(/datum/component/kidnap_captivity) || !victim.kidnap_can_be_taken())
		victim.clear_kidnap_reservation(src)
		return FALSE
	var/obj/structure/bondage/x_pillory/roadside/frame = new(spot)
	if(!begin_roadside_captivity(victim, frame))
		qdel(frame)
		victim.clear_kidnap_reservation(src)
		return FALSE
	return TRUE

/// The carry reached its structure: bind the prey there, or build a frame here if it was taken.
/mob/living/proc/finish_kidnap_carry_to_structure(datum/kidnap_carry/carry, obj/structure/destination)
	var/mob/living/victim = carry.release()
	if(!victim)
		return FALSE
	if(kidnap_structure_is_free(destination) && begin_roadside_captivity(victim, destination))
		return TRUE
	return build_frame_for(victim)

/// Binds the prey into the structure, attaches captivity there and starts the pack's turns.
/mob/living/proc/begin_roadside_captivity(mob/living/victim, obj/structure/anchor)
	if(QDELETED(victim) || QDELETED(anchor))
		return FALSE
	if(iscarbon(victim) && !HAS_TRAIT(victim, TRAIT_RESTRAINED))
		var/mob/living/carbon/carbon_victim = victim
		var/obj/item/rope/rope = new
		if(!rope.apply_cuffs(carbon_victim))
			qdel(rope)
	if(victim.buckled)
		victim.buckled.unbuckle_mob(victim, force = TRUE)
	if(pulling == victim)
		stop_pulling()
	victim.forceMove(get_turf(anchor))
	if(!anchor.buckle_mob(victim, force = TRUE) || victim.buckled != anchor)
		return FALSE
	if(!victim.kidnap_at_physical_anchor(/datum/defeat_captivity_profile/roadside, src, faction, "roadside", anchor))
		anchor.unbuckle_mob(victim, force = TRUE)
		return FALSE
	victim.visible_message(
		span_danger("[src] binds [victim] fast to [anchor]!"),
		span_userdanger("[src] binds me fast to [anchor]!"),
	)
	new /datum/roadside_captivity(victim, anchor, src)
	return TRUE

// --- The carry -----------------------------------------------------------------------------------

/// One captor carrying or dragging one victim. Holds weak refs only; the captor owns it.
/datum/kidnap_carry
	var/datum/weakref/captor_ref
	var/datum/weakref/victim_ref
	/// Structure the carry heads to; null means the walk ends in the lair.
	var/datum/weakref/destination_ref
	var/mode
	var/started_at
	var/turf/start_turf
	var/next_struggle = 0
	var/ending = FALSE

/datum/kidnap_carry/New(mob/living/captor, mob/living/victim, mode, obj/structure/destination)
	captor_ref = WEAKREF(captor)
	victim_ref = WEAKREF(victim)
	if(destination)
		destination_ref = WEAKREF(destination)
	src.mode = mode
	started_at = world.time
	start_turf = get_turf(captor)
	RegisterSignal(victim, COMSIG_LIVING_RESIST, PROC_REF(on_victim_resist))
	RegisterSignal(victim, COMSIG_HUMAN_DISARM_HIT, PROC_REF(on_victim_disarmed))
	RegisterSignal(victim, mode == KIDNAP_CARRY_SHOULDER ? COMSIG_MOB_UNBUCKLED : COMSIG_ATOM_NO_LONGER_PULLED, PROC_REF(on_link_lost))
	RegisterSignal(victim, COMSIG_PARENT_QDELETING, PROC_REF(on_party_deleted))
	RegisterSignal(captor, COMSIG_LIVING_SET_BODY_POSITION, PROC_REF(on_captor_position))
	RegisterSignal(captor, COMSIG_PARENT_QDELETING, PROC_REF(on_party_deleted))
	var/where = destination ? "toward [destination]" : "away"
	captor.visible_message(
		span_userdanger("[captor] makes off [where] with [victim]!"),
		span_danger("I make off [where] with [victim]..."),
	)
	to_chat(victim, span_userdanger("[captor] is carrying me off! A shove against me or a blow that floors [captor.p_them()] would free me. If I am awake, Resist to try to slip loose."))
	return ..()

/datum/kidnap_carry/Destroy(force)
	var/mob/living/victim = victim_ref?.resolve()
	if(victim)
		UnregisterSignal(victim, list(COMSIG_LIVING_RESIST, COMSIG_HUMAN_DISARM_HIT, COMSIG_MOB_UNBUCKLED, COMSIG_ATOM_NO_LONGER_PULLED, COMSIG_PARENT_QDELETING))
	var/mob/living/captor = captor_ref?.resolve()
	if(captor)
		UnregisterSignal(captor, list(COMSIG_LIVING_SET_BODY_POSITION, COMSIG_PARENT_QDELETING))
		if(captor.kidnap_carry == src)
			captor.kidnap_carry = null
	captor_ref = null
	victim_ref = null
	destination_ref = null
	start_turf = null
	return ..()

/datum/kidnap_carry/proc/resolve_captor()
	var/mob/living/captor = captor_ref?.resolve()
	return QDELETED(captor) ? null : captor

/datum/kidnap_carry/proc/resolve_victim()
	var/mob/living/victim = victim_ref?.resolve()
	return QDELETED(victim) ? null : victim

/datum/kidnap_carry/proc/resolve_destination()
	var/obj/structure/destination = destination_ref?.resolve()
	return QDELETED(destination) ? null : destination

/// TRUE while the captor still holds the prey the way this carry began.
/datum/kidnap_carry/proc/link_intact()
	if(ending)
		return FALSE
	var/mob/living/captor = resolve_captor()
	var/mob/living/victim = resolve_victim()
	if(!captor || !victim)
		return FALSE
	if(mode == KIDNAP_CARRY_SHOULDER ? victim.buckled != captor : captor.pulling != victim)
		return FALSE
	if(victim.get_kidnap_reserver() != captor || victim.GetComponent(/datum/component/kidnap_captivity))
		return FALSE
	return victim.kidnap_can_be_taken()

/// Lets go quietly for the hand-off and returns the victim. The reservation stays with the captor.
/datum/kidnap_carry/proc/release()
	if(ending)
		return null
	ending = TRUE
	var/mob/living/captor = resolve_captor()
	var/mob/living/victim = resolve_victim()
	if(captor && victim)
		if(victim.buckled == captor)
			captor.unbuckle_mob(victim, force = TRUE)
		if(captor.pulling == victim)
			captor.stop_pulling()
	qdel(src)
	return victim

/// The carry breaks: the victim drops and the captor backs off for a moment.
/datum/kidnap_carry/proc/drop_victim(drop_text)
	if(ending)
		return
	ending = TRUE
	var/mob/living/captor = resolve_captor()
	var/mob/living/victim = resolve_victim()
	if(captor && victim)
		if(victim.buckled == captor)
			captor.unbuckle_mob(victim, force = TRUE)
		if(captor.pulling == victim)
			captor.stop_pulling()
	if(victim && drop_text)
		victim.visible_message(span_warning(drop_text))
	if(captor)
		captor.kidnap_lift_after = world.time + KIDNAP_CARRY_DROP_COOLDOWN
		victim?.clear_kidnap_reservation(captor)
	qdel(src)

/datum/kidnap_carry/proc/on_victim_resist(mob/living/source)
	SIGNAL_HANDLER
	if(ending || source.stat != CONSCIOUS || source.has_status_effect(/datum/status_effect/defeat_knockout))
		return
	if(world.time < next_struggle)
		return
	next_struggle = world.time + KIDNAP_CARRY_STRUGGLE_COOLDOWN
	var/mob/living/captor = resolve_captor()
	if(!captor)
		return
	var/strength_gap = GET_MOB_ATTRIBUTE_VALUE(source, STAT_STRENGTH) - GET_MOB_ATTRIBUTE_VALUE(captor, STAT_STRENGTH)
	var/slip_chance = clamp(KIDNAP_CARRY_SLIP_CHANCE + strength_gap * KIDNAP_CARRY_SLIP_PER_STRENGTH, 5, 60)
	if(!prob(slip_chance))
		source.visible_message(
			span_warning("[source] struggles against [captor]'s hold!"),
			span_warning("I struggle against [captor]'s hold, but cannot break free."),
		)
		return
	drop_victim("[source] wrenches free of [captor]'s hold and tumbles loose!")

/datum/kidnap_carry/proc/on_victim_disarmed(mob/living/source, mob/living/attacker, zone)
	SIGNAL_HANDLER
	var/mob/living/captor = resolve_captor()
	drop_victim("[attacker] shoves [source] loose from [captor || "the captor"]'s hold!")

/datum/kidnap_carry/proc/on_link_lost(mob/living/source)
	SIGNAL_HANDLER
	var/mob/living/captor = resolve_captor()
	drop_victim("[captor || "The captor"] loses [captor?.p_their() || "its"] hold on [source]!")

/datum/kidnap_carry/proc/on_captor_position(mob/living/source, new_position)
	SIGNAL_HANDLER
	if(new_position == LYING_DOWN)
		drop_victim("[source] goes down and loses [source.p_their()] hold!")

/datum/kidnap_carry/proc/on_party_deleted(datum/source)
	SIGNAL_HANDLER
	drop_victim(null)

/// Walks the captor away with its prey, then into the lair or into the chosen structure.
/datum/ai_behavior/kidnap_carry_away
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM
	required_distance = 0
	action_cooldown = 0.5 SECONDS

/datum/ai_behavior/kidnap_carry_away/setup(datum/ai_controller/controller)
	. = ..()
	var/mob/living/pawn = controller.pawn
	var/datum/kidnap_carry/carry = istype(pawn) ? pawn.kidnap_carry : null
	if(!carry)
		return FALSE
	var/atom/goal = carry.resolve_destination()
	if(!goal && !carry.destination_ref)
		var/list/avoid = pawn.get_kidnap_onlookers(carry.resolve_victim())
		if(!length(avoid))
			avoid = list(carry.start_turf)
		goal = pawn.pick_kidnap_retreat_turf(avoid)
	set_movement_target(controller, goal || get_turf(pawn))
	return TRUE

/datum/ai_behavior/kidnap_carry_away/perform(seconds_per_tick, datum/ai_controller/controller)
	. = ..()
	var/mob/living/pawn = controller.pawn
	var/datum/kidnap_carry/carry = istype(pawn) ? pawn.kidnap_carry : null
	if(!carry)
		finish_action(controller, FALSE)
		return
	var/mob/living/victim = carry.resolve_victim()
	if(!pawn.can_continue_kidnap_carry(carry))
		carry.drop_victim("[pawn]'s attempt to carry [victim] off is broken!")
		finish_action(controller, FALSE)
		return
	if(carry.destination_ref)
		var/obj/structure/destination = carry.resolve_destination()
		if(destination && get_dist(pawn, destination) <= 1 && kidnap_structure_is_free(destination))
			finish_action(controller, pawn.finish_kidnap_carry_to_structure(carry, destination))
			return
		// The structure was taken or cannot be reached: bind the prey here instead.
		if(!destination || !kidnap_structure_is_free(destination) || world.time - carry.started_at >= KIDNAP_CARRY_TIME * 2)
			var/mob/living/released = carry.release()
			finish_action(controller, released ? pawn.build_frame_for(released) : FALSE)
			return
		set_movement_target(controller, destination)
		return
	if(get_dist(carry.start_turf, pawn) >= KIDNAP_CARRY_DISTANCE || world.time - carry.started_at >= KIDNAP_CARRY_TIME)
		finish_action(controller, pawn.finish_kidnap_carry_to_lair(carry))
		return
	// Reached a dead end early: pick another way out.
	if(get_turf(pawn) == controller.current_movement_target)
		var/list/avoid = pawn.get_kidnap_onlookers(victim)
		avoid += carry.start_turf
		var/turf/goal = pawn.pick_kidnap_retreat_turf(avoid)
		if(goal)
			set_movement_target(controller, goal)

/datum/ai_behavior/kidnap_carry_away/finish_action(datum/ai_controller/controller, succeeded)
	. = ..()
	var/mob/living/pawn = controller.pawn
	if(!succeeded && istype(pawn) && pawn.kidnap_carry)
		var/mob/living/victim = pawn.kidnap_carry.resolve_victim()
		pawn.kidnap_carry.drop_victim("[pawn] lets go of [victim || "the captive"].")

/// After the pack's turns, walk away from the bound prey for a while.
/datum/ai_behavior/kidnap_walk_off
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM
	required_distance = 0
	action_cooldown = 1 SECONDS

/datum/ai_behavior/kidnap_walk_off/setup(datum/ai_controller/controller, from_key)
	. = ..()
	var/mob/living/pawn = controller.pawn
	var/turf/from = controller.blackboard[from_key]
	var/turf/goal = istype(pawn) && from ? pawn.pick_kidnap_retreat_turf(list(from)) : null
	set_movement_target(controller, goal || get_turf(pawn))
	return TRUE

/datum/ai_behavior/kidnap_walk_off/perform(seconds_per_tick, datum/ai_controller/controller, from_key)
	. = ..()
	if(world.time >= controller.blackboard[BB_KIDNAP_WALK_OFF_UNTIL] || get_turf(controller.pawn) == controller.current_movement_target)
		finish_action(controller, TRUE, from_key)

/datum/ai_behavior/kidnap_walk_off/finish_action(datum/ai_controller/controller, succeeded, from_key)
	. = ..()
	controller.clear_blackboard_key(BB_KIDNAP_WALK_OFF_FROM)
	controller.clear_blackboard_key(BB_KIDNAP_WALK_OFF_UNTIL)

// --- The pack's turns on bound prey ---------------------------------------------------------------

/// One turn each for the pack on bound prey, then all walk off. Runs on its own looping timer.
/datum/roadside_captivity
	var/datum/weakref/victim_ref
	var/datum/weakref/anchor_ref
	/// Every pack mob that walks off at the end.
	var/list/pack_refs
	/// Pack mobs still owed a turn, in order.
	var/list/pending_refs
	var/datum/weakref/current_ref
	var/turn_started_at = 0
	var/turn_hunt_seen = FALSE
	var/timer_id
	var/finished = FALSE

/datum/roadside_captivity/New(mob/living/victim, obj/structure/anchor, mob/living/captor)
	victim_ref = WEAKREF(victim)
	anchor_ref = WEAKREF(anchor)
	pack_refs = list()
	pending_refs = list()
	add_pack_member(captor)
	for(var/mob/living/nearby in range(KIDNAP_STRUCTURE_SEARCH_RANGE, get_turf(anchor)))
		if(length(pack_refs) > KIDNAP_SESSION_MAX_TURNS)
			break
		if(nearby == captor || nearby == victim || !captor.kidnap_is_packmate(nearby))
			continue
		if(!can_see(anchor, nearby, KIDNAP_STRUCTURE_SEARCH_RANGE))
			continue
		add_pack_member(nearby)
	victim.kidnap_reservation = WEAKREF(captor)
	// finish() deletes this from inside the loop's own tick; TIMER_DELETE_ME lets Destroy() stop a timer that is mid-call.
	timer_id = addtimer(CALLBACK(src, PROC_REF(tick)), KIDNAP_SESSION_TICK, TIMER_STOPPABLE | TIMER_LOOP | TIMER_DELETE_ME)
	return ..()

/datum/roadside_captivity/Destroy(force)
	deltimer(timer_id)
	timer_id = null
	victim_ref = null
	anchor_ref = null
	current_ref = null
	pack_refs = null
	pending_refs = null
	return ..()

/datum/roadside_captivity/proc/add_pack_member(mob/living/member)
	if(QDELETED(member) || member.client || !member.ai_controller || member.stat != CONSCIOUS)
		return
	var/datum/weakref/member_ref = WEAKREF(member)
	pack_refs += member_ref
	if(length(pending_refs) < KIDNAP_SESSION_MAX_TURNS && (locate(/datum/ai_planning_subtree/horny) in member.ai_controller.planning_subtrees))
		pending_refs += member_ref

/datum/roadside_captivity/proc/tick()
	if(finished)
		return
	var/mob/living/victim = victim_ref?.resolve()
	var/obj/structure/anchor = anchor_ref?.resolve()
	if(QDELETED(victim) || QDELETED(anchor) || victim.buckled != anchor)
		finish()
		return
	var/mob/living/current = current_ref?.resolve()
	if(current)
		if(!turn_over(current, victim))
			return
		current_ref = null
	while(length(pending_refs))
		var/datum/weakref/next_ref = pending_refs[1]
		pending_refs.Cut(1, 2)
		var/mob/living/next = next_ref.resolve()
		if(!can_take_turn(next, anchor))
			continue
		give_turn(next, victim)
		return
	finish()

/datum/roadside_captivity/proc/can_take_turn(mob/living/member, obj/structure/anchor)
	if(QDELETED(member) || member.client || member.stat != CONSCIOUS || !member.ai_controller)
		return FALSE
	return get_dist(member, anchor) <= KIDNAP_STRUCTURE_SEARCH_RANGE

/datum/roadside_captivity/proc/give_turn(mob/living/member, mob/living/victim)
	current_ref = WEAKREF(member)
	turn_started_at = world.time
	turn_hunt_seen = FALSE
	victim.kidnap_reservation = WEAKREF(member)
	var/datum/ai_controller/controller = member.ai_controller
	controller.clear_blackboard_key(BB_KIDNAP_TARGET)
	controller.set_blackboard_key(BB_HORNY_SEEK_COOLDOWN, 0)
	controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_HORNY_TARGET, victim)

/// TRUE once this mob's hunt on the victim has run and ended, or it never started in time.
/datum/roadside_captivity/proc/turn_over(mob/living/member, mob/living/victim)
	var/datum/ai_controller/controller = member.ai_controller
	if(QDELETED(member) || member.stat != CONSCIOUS || !controller)
		return TRUE
	if(world.time - turn_started_at > KIDNAP_SESSION_TURN_TIMEOUT)
		return TRUE
	var/hunting = controller.blackboard[BB_BASIC_MOB_CURRENT_HORNY_TARGET] == victim
	if(hunting && controller.blackboard[BB_HORNY_TIME_START])
		turn_hunt_seen = TRUE
		return FALSE
	if(turn_hunt_seen)
		return TRUE
	if(world.time - turn_started_at > KIDNAP_SESSION_TURN_START_TIMEOUT)
		return TRUE
	if(!hunting)
		controller.set_blackboard_key(BB_HORNY_SEEK_COOLDOWN, 0)
		controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_HORNY_TARGET, victim)
	return FALSE

/// Every turn is done or the hold broke: grant the grace, send the pack off, and end.
/datum/roadside_captivity/proc/finish()
	if(finished)
		return
	finished = TRUE
	var/mob/living/victim = victim_ref?.resolve()
	var/obj/structure/anchor = anchor_ref?.resolve()
	var/turf/from = get_turf(anchor) || get_turf(victim)
	if(!QDELETED(victim))
		victim.kidnap_protected_until = max(victim.kidnap_protected_until, world.time + KIDNAP_RECAPTURE_GRACE)
		// Captive prey cannot be claimed by anyone else, so the hold here is the pack's.
		victim.kidnap_reservation = null
	for(var/datum/weakref/member_ref as anything in pack_refs)
		var/mob/living/member = member_ref.resolve()
		if(QDELETED(member) || !member.ai_controller)
			continue
		var/datum/ai_controller/controller = member.ai_controller
		if(controller.blackboard[BB_BASIC_MOB_CURRENT_HORNY_TARGET] == victim)
			controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_HORNY_TARGET)
		if(from && member.stat == CONSCIOUS)
			controller.set_blackboard_key(BB_KIDNAP_WALK_OFF_FROM, from)
			controller.set_blackboard_key(BB_KIDNAP_WALK_OFF_UNTIL, world.time + KIDNAP_WALK_OFF_TIME)
	qdel(src)
