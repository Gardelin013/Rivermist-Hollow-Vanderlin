// The emote registry shares one instance of each type across the world.
// Poses and activities belong to the performer, never the emote.
#define SOCIAL_GLYPHS 'modular_rmh/modular/social_emotes/expressions.dmi'
#define SOCIAL_GLYPH_TIME (1.4 SECONDS)
#define SOCIAL_MOTION_TAG "social_gesture"

/mob/living/carbon/human/proc/social_hands_available()
	if(HAS_TRAIT(src, TRAIT_HANDS_BLOCKED) || HAS_TRAIT(src, TRAIT_RESTRAINED))
		return 0
	var/free = 0
	for(var/i in 1 to length(held_items))
		if(!held_items[i] && has_hand_for_held_index(i, TRUE))
			free++
	return free

/mob/living/carbon/human/proc/can_show_social_gesture()
	return !stat && !rogue_sneaking && m_intent != MOVE_INTENT_SNEAK && !HAS_TRAIT(src, TRAIT_NO_TRANSFORM)

/mob/living/carbon/human/proc/can_start_social_emote()
	return !stat && !incapacitated() && !HAS_TRAIT(src, TRAIT_EMOTEMUTE) && !(client?.prefs?.muted & MUTE_IC) && !GLOB.say_disabled

/datum/emote/living/social
	mob_type_allowed_typecache = /mob/living/carbon/human
	incapacitated_check = TRUE
	show_runechat = TRUE
	snd_vol = 55
	mute_time = SOCIAL_GLYPH_TIME
	var/free_hands = 0
	var/standing = FALSE
	var/needs_tail = FALSE
	var/kobold_only = FALSE
	var/vocal = FALSE
	var/voice_key
	var/pose = FALSE

/// Return the reason for blocking the gesture, so the player knows what to change.
/datum/emote/living/social/proc/blocked_reason(mob/living/carbon/human/performer)
	if(kobold_only && !iskobold(performer))
		return "Only kobolds know this gesture."
	if(needs_tail && !performer.getorganslot(ORGAN_SLOT_TAIL))
		return "I need a tail for that."
	if(vocal && (!performer.getorganslot(ORGAN_SLOT_TONGUE) || !performer.can_speak_vocal()))
		return "I can't use my mouth right now."
	if(standing && (performer.body_position != STANDING_UP || performer.buckled || performer.get_num_legs() < 2))
		return "I need to be on my feet."
	if(free_hands && performer.social_hands_available() < free_hands)
		return free_hands == 2 ? "I need two free hands." : "I need a free hand."
	switch(key)
		if("salutecup")
			if(!istype(performer.get_active_held_item(), /obj/item/reagent_containers/glass/cup))
				return "I need a cup in my active hand."
		if("inspectrock")
			if(!istype(performer.get_active_held_item(), /obj/item/natural/stone))
				return "I need a stone in my active hand."
		if("treasure")
			if(!performer.get_active_held_item())
				return "I need something to treasure in my active hand."
		if("fsalute")
			if(!performer.patron || istype(performer.patron, /datum/patron/godless) || HAS_TRAIT(performer, TRAIT_ATHEISM_CURSE))
				return "I have no patron to salute."

/datum/emote/living/social/can_run_emote(mob/user, status_check = TRUE, intentional = FALSE)
	if(!..() || !ishuman(user))
		return FALSE
	var/mob/living/carbon/human/performer = user
	if(!performer.can_start_social_emote() || performer.social_session)
		return FALSE
	var/reason = blocked_reason(performer)
	if(reason)
		if(intentional)
			to_chat(performer, span_warning(reason))
		return FALSE
	return TRUE

/datum/emote/living/social/get_sound(mob/living/user)
	if(vocal && !user.can_speak_vocal())
		return null
	if(voice_key)
		for(var/datum/emote/source as anything in GLOB.emote_list[voice_key])
			if(source.key == voice_key)
				return source.get_sound(user)
	return sound

/datum/emote/living/social/select_message_type(mob/user, intentional)
	if(key == "treasure" || key == "inspectrock" || key == "salutecup")
		var/obj/item/held = user.get_active_held_item()
		if(held)
			switch(key)
				if("treasure")
					return "clutches \the [held] close to their chest."
				if("inspectrock")
					return "turns \the [held] over and gives it a discerning sniff."
				if("salutecup")
					return "raises \the [held] in a toast."
	return ..()

/datum/emote/living/social/run_emote(mob/user, params, type_override, intentional = FALSE, targetted = FALSE)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/performer = user
	var/datum/status_effect/social_pose/current = performer.has_status_effect(/datum/status_effect/social_pose)
	if(current && current.gesture == src)
		qdel(current)
		return TRUE
	if(!..(user, null, type_override, intentional, FALSE))
		return FALSE
	performer.remove_status_effect(/datum/status_effect/social_pose)
	if(!performer.can_show_social_gesture())
		return TRUE
	if(pose)
		performer.apply_status_effect(/datum/status_effect/social_pose, null, src)
		to_chat(performer, span_notice("Move or repeat the gesture to stop."))
	else if(key == "fsalute")
		performer.show_faith_sign()
	else if(icon_exists(SOCIAL_GLYPHS, key))
		performer.social_glyph(key)
	performer.social_motion(key)
	return TRUE

/// Public salute text is generic. The sign itself is visible only to fellow worshippers.
/mob/living/carbon/human/proc/show_faith_sign()
	if(!patron)
		return
	var/list/witnesses = list()
	for(var/mob/living/carbon/human/witness in viewers(DEFAULT_MESSAGE_RANGE, src))
		if(witness.client && witness.patron?.type == patron.type && !witness.is_blind() && !HAS_TRAIT(witness, TRAIT_ATHEISM_CURSE))
			witnesses |= witness.client
	if(!length(witnesses))
		return
	var/image/sign = image(SOCIAL_GLYPHS, src, "fsalute", ABOVE_ALL_MOB_LAYER)
	sign.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	sign.pixel_y = 32
	sign.appearance_flags = RESET_COLOR | RESET_TRANSFORM
	apply_offset(sign, OFFSET_HEAD)
	flick_overlay(sign, witnesses, SOCIAL_GLYPH_TIME)

/mob/living/carbon/human/proc/social_appearance(symbol)
	var/mutable_appearance/marker = mutable_appearance(SOCIAL_GLYPHS, symbol, ABOVE_ALL_MOB_LAYER, appearance_flags = RESET_COLOR | RESET_TRANSFORM)
	marker.pixel_y = 32
	marker.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	apply_offset(marker, OFFSET_HEAD)
	return marker

/mob/living/carbon/human/proc/social_glyph(symbol, duration = SOCIAL_GLYPH_TIME)
	if(!can_show_social_gesture())
		return
	var/atom/movable/flick_visual/marker = flick_overlay_view(social_appearance(""), duration)
	marker.vis_flags = VIS_INHERIT_ID | VIS_INHERIT_PLANE
	flick(symbol, marker)

/mob/living/carbon/human/var/tmp/social_turning = FALSE

/mob/living/carbon/human/proc/can_turn_slowly()
	return isturf(loc) && body_position == STANDING_UP && (mobility_flags & MOBILITY_MOVE) && !cmode && !pulledby && !social_session && canface() && can_show_social_gesture()

/// Both pivots use the original facing. No target, invitation or activity lock.
/// Change direction halfway through each 2.2 second pivot, at its narrowest frame.
/mob/living/carbon/human/proc/social_slow_turn()
	if(social_turning || !can_turn_slowly())
		return
	social_turning = TRUE
	var/halfway = turn(dir, 90)
	var/destination = turn(dir, 180)
	var/atom/origin = loc
	var/last_step = last_move_time
	var/was_online = !!client
	sleep(0.5 SECONDS)
	for(var/phase in 1 to 4)
		if(QDELETED(src) || loc != origin || last_move_time != last_step || (was_online && !client) || !can_turn_slowly())
			break
		var/next_dir = phase <= 2 ? halfway : destination
		if(phase % 2)
			var/side = next_dir == WEST || dir == EAST ? -1 : 1
			social_motion("pivot", side)
		else
			setDir(next_dir)
		sleep(1.1 SECONDS)
	if(!QDELETED(src))
		social_turning = FALSE

/// Snap to each side, crossing the starting direction between glances.
/// Stop on movement or manual input, even when the character hasn't left the tile.
/mob/living/carbon/human/proc/social_look_around()
	var/atom/origin = loc
	var/facing = dir
	var/expected = facing
	var/list/delays = list(1, 3, 1, 4)
	var/list/directions = list(turn(facing, 90), facing, turn(facing, -90), facing)
	for(var/i in 1 to length(directions))
		sleep(delays[i])
		if(QDELETED(src) || loc != origin || dir != expected || cmode || pulledby || !canface() || !can_show_social_gesture() || body_position != STANDING_UP)
			return
		expected = directions[i]
		setDir(expected)

/// Each keyframe is (deciseconds, horizontal offset, lift, clockwise degrees[, width, height]).
/// All frames, including the return to rest, are relative to the pose at the start.
/mob/living/carbon/human/proc/social_motion(gesture_key, side)
	if(!can_show_social_gesture())
		return
	if(gesture_key == "blep" && is_human_part_visible(src, HIDEFACE))
		show_visual_emote_overlay(/datum/bodypart_feature/visual_emote/tongue, 1 SECONDS)
	if(body_position != STANDING_UP)
		return
	if(buckled || !(mobility_flags & MOBILITY_MOVE))
		return
	if(gesture_key == "slowturn")
		INVOKE_ASYNC(src, PROC_REF(social_slow_turn))
		return
	if(gesture_key == "tailchase")
		spin(8, 1)
		return
	if(gesture_key == "doubletake" && !cmode && !pulledby)
		INVOKE_ASYNC(src, PROC_REF(social_look_around))

	var/static/list/motions = list(
		"tilt" = list(list(3, -1, 0, -3), list(3, -3, 0, -12), list(4, -3, 0, -12), list(3, 0, 0, 0)),
		"ponder" = list(list(5, 1, 0, 3), list(5, 2, -1, 7), list(9, 2, -1, 7), list(4, 1, 0, 4), list(5, 0, 0, 0)),
		"rubhands" = list(list(3, 1, 0, 3), list(2, 1, -1, 4), list(2, 1, 0, 3), list(2, 1, -1, 4), list(4, 0, 0, 0)),
		"foottap" = list(list(2, 1, 0, 3), list(1, 1, 1, 3), list(2, 1, 0, 3), list(1, 1, 1, 3), list(2, 1, 0, 3), list(1, 1, 1, 3), list(3, 0, 0, 0)),
		"sideeye" = list(list(2, -1, 0, -3), list(2, -2, 0, -6, 0.93, 1), list(5, -2, 0, -6, 0.93, 1), list(3, 0, 0, 0)),
		"dustoff" = list(list(3, 1, 0, 4), list(2, -1, -1, -4), list(3, 1, 0, 3), list(2, -1, -1, -3), list(3, 0, 0, 0)),
		"scratchhead" = list(list(4, -2, 0, -7), list(2, -1, 0, -4), list(2, -2, 0, -7), list(2, -1, 0, -4), list(3, 0, 0, 0)),
		"handheart" = list(list(3, 0, 0, 0, 1, 1.03), list(3, 1, -1, 5, 1, 0.95), list(3, 1, -1, 5, 1, 0.95), list(4, 0, 0, 0)),
		"beg" = list(list(5, 1, -1, 4, 1, 0.94), list(4, 2, -2, 8, 1, 0.88), list(9, 2, -2, 8, 1, 0.88), list(3, 2, -1, 6, 1, 0.93), list(7, 0, 0, 0)),
		"flinch" = list(list(1, -3, 1, -11), list(2, -4, -1, -14, 1, 0.93), list(2, -2, 0, -7), list(2, 1, 0, 2), list(4, 0, 0, 0)),
		"hideface" = list(list(3, 0, -1, 0, 1, 0.96), list(3, 2, -1, 8, 1, 0.94), list(4, 2, -1, 8, 1, 0.94), list(3, 0, 0, 0)),
		"tsk" = list(list(1, 1, 0, 4), list(2, -1, 0, -4), list(3, 0, 0, 0)),
		"snicker" = list(list(2, 1, 0, 4), list(2, 1, -1, 5, 1, 0.96), list(1, 1, 0, 3), list(2, 1, -1, 6, 1, 0.95), list(2, 1, 0, 5), list(4, 0, 0, 0)),
		"doubletake" = list(list(1, 0, 0, 0, 0.82, 1), list(1, 2, 0, 7), list(2, 2, 0, 6), list(1, 0, 0, 0, 0.8, 1), list(1, -2, 0, -8), list(3, -2, 0, -6), list(1, 0, 0, 0, 0.85, 1), list(2, 0, 0, 0)),
		"flex" = list(list(3, 0, -1, 0, 1, 0.96), list(3, 0, 1, 0, 1.06, 1.04), list(4, 0, 1, 0, 1.06, 1.04), list(3, 0, 0, 0)),
		"crackneck" = list(list(3, -2, 0, -9), list(1, -3, 0, -13), list(2, 0, -1, 0, 1, 0.94), list(3, 2, 0, 9), list(1, 3, 0, 13), list(3, 0, 0, 0)),
		"surrender" = list(list(4, -1, 0, -3), list(5, -1, 1, -4, 1, 1.05), list(9, -1, 1, -4, 1, 1.05), list(4, -1, 0, -3), list(6, 0, 0, 0)),
		"fingerwag" = list(list(3, 1, 0, 3), list(3, 0, 0, 0), list(3, 1, 0, 3), list(4, 0, 0, 0)),
		"money" = list(list(4, 1, 0, 4), list(4, 1, 0, 4), list(5, 0, 0, 0)),
		"blowkiss" = list(list(3, -1, 0, -3), list(3, 2, 0, 7), list(3, 2, 0, 7), list(4, 0, 0, 0)),
		"salutecup" = list(list(3, -1, 0, -4), list(3, -1, 1, -5, 1, 1.04), list(4, -1, 1, -5, 1, 1.04), list(3, 0, 0, 0)),
		"slowblink" = list(list(4, 0, -1, 0, 1, 0.96), list(4, 0, -1, 0, 1, 0.96), list(4, 0, 0, 0)),
		"crossfingers" = list(list(4, 0, -1, 0, 1, 0.96), list(4, 0, -1, 0, 1, 0.96), list(4, 0, 0, 0)),
		"dramatic" = list(list(2, 1, 0, 3), list(4, -3, 0, -13), list(3, -3, 0, -13), list(4, 0, 0, 0)),
		"pant" = list(list(3, 1, -1, 4, 1, 0.93), list(3, 0, 0, 1), list(3, 1, -1, 4, 1, 0.93), list(3, 0, 0, 0)),
		"fsalute" = list(list(3, 0, 1, 0, 1, 1.04), list(4, 1, -1, 5, 1, 0.96), list(3, 0, 0, 0)),
		"iwhistle" = list(list(3, 1, 1, 3, 1, 1.03), list(3, 1, 1, 3, 1, 1.03), list(4, 0, 0, 0)),
		"wwhistle" = list(list(3, 2, 0, 6), list(3, 2, 0, 6), list(4, 0, 0, 0)),
		"tailhug" = list(list(4, 0, -1, 0, 1, 0.96), list(5, -2, -1, -7, 1, 0.93), list(6, -2, -1, -7, 1, 0.93), list(6, 1, -1, 4, 1, 0.95), list(7, 0, 0, 0)),
		"tailthump" = list(list(3, 1, 0, 5), list(1, -1, -1, -4, 1, 0.95), list(3, 1, 0, 5), list(1, -1, -1, -4, 1, 0.95), list(4, 0, 0, 0)),
		"proud" = list(list(2, 0, -1, 0, 1, 0.93), list(4, 0, 1, 0, 1.1, 1.08), list(4, 0, 1, 0, 1.1, 1.08), list(3, 0, 0, 0)),
		"yap" = list(list(2, 1, -1, 4, 1, 0.94), list(1, -2, 1, -9), list(2, -1, 0, -5), list(4, 0, 0, 0)),
		"tiptoe" = list(list(4, 0, 3, 0, 0.94, 1.08), list(5, 0, 3, 0, 0.94, 1.08), list(4, 0, 0, 0)),
		"happyhops" = list(list(1, 0, -1, 0, 1.05, 0.93), list(2, 0, 4, 0), list(1, 0, 0, 0), list(2, 0, 6, 0), list(2, 0, 0, 0), list(2, 0, 4, 0), list(2, 0, -1, 0, 1.05, 0.93), list(1, 0, 0, 0)),
		"inspectrock" = list(list(3, 1, 0, 4), list(3, 2, -1, 9, 1, 0.96), list(2, 2, -1, 7, 1, 0.96), list(2, 2, -1, 9, 1, 0.96), list(3, 0, 0, 0)),
		"treasure" = list(list(3, 0, -1, 0, 1, 0.95), list(3, -1, 0, -5), list(3, 1, 0, 4), list(4, 0, 0, 0)),
		"pat" = list(list(3, 2, 0, 7), list(2, 2, -1, 8), list(2, 2, 0, 7), list(2, 2, -1, 8), list(4, 0, 0, 0)),
		"highfive" = list(list(2, -1, -1, -3, 1, 0.96), list(3, 4, 2, 7), list(1, 4, 2, 7), list(3, 1, -1, 3, 1, 0.96), list(4, 0, 0, 0)),
		"fistbump" = list(list(3, -1, 0, -3), list(2, 4, 0, 9), list(2, 4, 0, 9), list(3, 1, 0, 3), list(3, 0, 0, 0)),
		"slaphands" = list(list(3, 1, 0, 4), list(2, 3, -1, 8), list(3, 1, 0, 3), list(2, 3, -1, 8), list(3, 1, 0, 3), list(2, 3, -1, 8), list(4, 0, 0, 0)),
		"thumbwar" = list(list(3, 1, 0, 4), list(3, 2, -1, 7), list(3, 1, 0, 3), list(3, 2, -1, 7), list(3, 1, 0, 3), list(4, 0, 0, 0)),
		"armwrestle" = list(list(3, 2, 0, 6), list(3, 4, -1, 12), list(4, 1, 0, 3), list(4, 3, -1, 11), list(4, 0, 0, 0)),
		"winner" = list(list(2, 0, -1, 0, 1.03, 0.95), list(3, 0, 3, 0, 1, 1.04), list(2, 0, 1, 0), list(3, 0, 0, 0)),
		"pivot" = list(list(4, -1, 0, -3), list(4, 0, -1, 0, 0.92, 0.96), list(3, 1, 0, 3, 0.76, 1), list(3, 2, 0, 5, 0.85, 1), list(4, 2, 0, 6, 0.96, 1), list(4, 0, 0, 0)),
	)
	var/list/frames = motions[gesture_key]
	if(!frames)
		return
	if(!side)
		side = (dir & WEST) ? -1 : 1
	var/rest_x = pixel_w
	var/rest_z = pixel_z
	var/matrix/rest = matrix(transform)
	for(var/i in 1 to length(frames))
		var/list/frame = frames[i]
		var/matrix/pose = matrix(rest)
		if(length(frame) == 6)
			pose.Scale(frame[5], frame[6])
		if(frame[4])
			pose.Turn(side * frame[4])
		var/shift = rest_x + side * frame[2]
		var/rise = rest_z + frame[3]
		if(i == 1)
			animate(src, transform = pose, pixel_w = shift, pixel_z = rise, time = frame[1], easing = SINE_EASING, tag = SOCIAL_MOTION_TAG)
		else
			animate(transform = pose, pixel_w = shift, pixel_z = rise, time = frame[1], easing = SINE_EASING)

/datum/status_effect/social_pose
	id = "social_pose"
	alert_type = null
	tick_interval = 0.5 SECONDS
	on_remove_on_mob_delete = TRUE
	var/datum/emote/living/social/gesture
	var/next_motion

/datum/status_effect/social_pose/on_creation(mob/living/new_owner, duration_override, datum/emote/living/social/chosen)
	gesture = chosen
	return ..()

/datum/status_effect/social_pose/on_apply()
	if(!..() || !ishuman(owner) || !gesture?.pose)
		return FALSE
	// Repeat self-contained body movements. Never replace the wearer's limbs or gear.
	next_motion = world.time + 4 SECONDS
	RegisterSignal(owner, list(COMSIG_MOVABLE_MOVED, COMSIG_LIVING_SET_BODY_POSITION, COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_SPECIES_LOSS), PROC_REF(end_pose))
	return TRUE

/datum/status_effect/social_pose/proc/end_pose()
	SIGNAL_HANDLER
	qdel(src)

/datum/status_effect/social_pose/tick()
	var/mob/living/carbon/human/performer = owner
	if(!performer.can_show_social_gesture() || !gesture.can_run_emote(performer))
		qdel(src)
		return
	if(world.time >= next_motion)
		next_motion = world.time + 4 SECONDS
		performer.social_motion(gesture.key)

/datum/status_effect/social_pose/on_remove()
	UnregisterSignal(owner, list(COMSIG_MOVABLE_MOVED, COMSIG_LIVING_SET_BODY_POSITION, COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_SPECIES_LOSS))
	gesture = null
	return ..()

#undef SOCIAL_GLYPHS
#undef SOCIAL_GLYPH_TIME
#undef SOCIAL_MOTION_TAG
