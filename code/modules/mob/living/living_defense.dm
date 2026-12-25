
/proc/normalize_armor_attack_flag(attack_flag)
	switch(attack_flag)
		if(BCLASS_BLUNT, BCLASS_SMASH, BCLASS_PUNCH, BCLASS_BITE)
			return BLUNT
		if(BCLASS_CUT, BCLASS_CHOP, BCLASS_LASHING)
			return SLASH
		if(BCLASS_STAB, BCLASS_PICK, BCLASS_DRILL, BCLASS_TWIST)
			return STAB
		if(BCLASS_PIERCE, BCLASS_SHOT)
			return PIERCE
		if(BCLASS_BURN)
			return FIRE
	return attack_flag

/proc/legacy_armor_rating_to_tier(rating, max_tier = ARMOR_TIER_BSTEEL)
	if(!isnum(rating) || rating <= 0)
		return ARMOR_TIER_NONE
	if(rating < 25)
		return min(ARMOR_TIER_LIGHT, max_tier)
	if(rating < 50)
		return min(ARMOR_TIER_MEDIUM, max_tier)
	if(rating < 75)
		return min(ARMOR_TIER_HEAVY, max_tier)
	return max_tier

/proc/normalize_armor_rating(attack_flag, rating)
	attack_flag = normalize_armor_attack_flag(attack_flag)
	if(!isnum(rating) || rating <= 0)
		return ARMOR_TIER_NONE
	if(attack_flag in ARMOR_DBLOCK_TYPES)
		return legacy_armor_rating_to_tier(rating, ARMOR_TIER_BSTEEL)
	if(attack_flag in ARMOR_DR_TYPES)
		if(rating == DR_SUPER)
			return ARMOR_TIER_SUPER
		return legacy_armor_rating_to_tier(rating, ARMOR_TIER_ULTRA)
	return rating

/proc/normalize_penetration(armor_penetration)
	if(!isnum(armor_penetration) || armor_penetration < PEN_LIGHT)
		return PEN_NONE
	if(armor_penetration < PEN_MEDIUM)
		return ARMOR_TIER_LIGHT
	if(armor_penetration < PEN_HEAVY)
		return ARMOR_TIER_MEDIUM
	if(armor_penetration < PEN_BSTEEL)
		return ARMOR_TIER_HEAVY
	return ARMOR_TIER_BSTEEL

/proc/get_pen_info(mob/living/attacker, obj/item/used_weapon, datum/intent/used_intent, armor_penetration = PEN_NONE, armor_rating = 0)
	// TA-style: passthrough dots = legacy-scale (pen - protection) + stat bonus,
	// adjusted by sharpness, clamped 1..PEN_PASSTHROUGH_CAP. The result is only
	// consumed on the penetrating DBLOCK path, hence the clamp floor of 1.
	var/pen_total = 1
	if(isnum(armor_penetration) && isnum(armor_rating))
		// 10 legacy armor points per extra passthrough dot; +1 = baseline dot for penetrating at all
		pen_total = round((armor_penetration - armor_rating) / 10) + 1
	var/balance_bonus = 0
	var/sharpness_bonus = 0
	if(attacker && used_weapon)
		if(used_weapon.wbalance >= HARD_TO_DODGE)
			balance_bonus = max(GET_MOB_ATTRIBUTE_VALUE(attacker, STAT_SPEED) - 10, 0)
		else
			balance_bonus = max(GET_MOB_ATTRIBUTE_VALUE(attacker, STAT_STRENGTH) - 10, 0)
		if(used_weapon.max_blade_int && used_weapon.sharpness != IS_BLUNT)
			var/dullness_ratio = used_weapon.blade_int / used_weapon.max_blade_int
			if(dullness_ratio <= SHARPNESS_TIER2_THRESHOLD)
				sharpness_bonus = -2
			else if(dullness_ratio < SHARPNESS_TIER1_THRESHOLD)
				sharpness_bonus = -1
	if(used_intent?.damfactor > 1)
		pen_total += round((used_intent.damfactor - 1) * 2)
	// Don't let a dull blade penalize us below what raw stats would give (TA edge-case rule)
	if(sharpness_bonus < 0 && balance_bonus >= 0 && abs(balance_bonus) <= abs(sharpness_bonus))
		balance_bonus = 0
		sharpness_bonus = 0
	pen_total += balance_bonus + sharpness_bonus
	return CLAMP(pen_total, 1, PEN_PASSTHROUGH_CAP)

/proc/get_armor_blocked_damage(attack_flag, armor_rating, armor_penetration = PEN_NONE, damage, pen_info)
	attack_flag = normalize_armor_attack_flag(attack_flag)
	var/block_damage = damage || 999
	var/armor_tier = normalize_armor_rating(attack_flag, armor_rating)
	if(armor_tier <= ARMOR_TIER_NONE)
		return 0
	if(attack_flag in ARMOR_DR_ABSORB_TYPES)
		return block_damage
	if(attack_flag in ARMOR_DR_PIERCE_TYPES)
		var/dr_multiplier = 1 / (1 + (0.2 * armor_tier))
		return block_damage * (1 - dr_multiplier)
	if(attack_flag in ARMOR_DBLOCK_TYPES)
		var/penetration_tier = normalize_penetration(armor_penetration)
		if(penetration_tier < armor_tier)
			return block_damage * 10
		if(attack_flag == PIERCE)
			if(penetration_tier == armor_tier)
				return block_damage * PEN_PROJECTILE_EQUAL_BLOCK_RATIO
			return block_damage * PEN_PROJECTILE_OVERMATCH_BLOCK_RATIO
		pen_info = isnull(pen_info) ? 1 : CLAMP(pen_info, 1, PEN_PASSTHROUGH_CAP)
		return block_damage * max(0, 1 - (pen_info * PEN_PASSTHROUGH_RATIO))

	var/legacy_penetration = isnum(armor_penetration) ? armor_penetration : 0
	return max(0, armor_rating - legacy_penetration)

/mob/living/proc/run_armor_check(def_zone = null, attack_flag = "blunt", absorb_text = null, soften_text = null, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor = 1, used_weapon, pen_info, mob/living/attacker, datum/intent/used_intent)
	attack_flag = normalize_armor_attack_flag(attack_flag)
	var/armor = getarmor(def_zone, attack_flag, damage, armor_penetration, blade_dulling, intdamfactor, used_weapon, attacker)
	var/blocked = get_armor_blocked_damage(attack_flag, armor, armor_penetration, damage, isnull(pen_info) ? get_pen_info(attacker, used_weapon, used_intent, armor_penetration, armor) : pen_info)
	var/block_damage = damage || 999

	if(alpha <= 100 || rogue_sneaking)
		apply_status_effect(/datum/status_effect/debuff/stealthcd)
		mob_timers[MT_SNEAKATTACK] = world.time //Stops you from sneaking after being hit. (Should work!)

	if(armor > 0)
		if(blocked < block_damage && armor_penetration)
			to_chat(src, "<span class='danger'>[penetrated_text || "My armor was penetrated!"]</span>")
			balloon_alert_to_viewers("<font color='#d07171'>armor pierced</font>", balloon_flag = DISABLE_BALLOON_COMBAT, y_offset = -8)
		else if(blocked > 0)
			if(damage - blocked >= 5)
				to_chat(src, "<span class='warning'>[soften_text || "My armor softens the blow!"]</span>")
				balloon_alert_to_viewers("<font color='#d4d36c'>armor softened</font>", balloon_flag = DISABLE_BALLOON_COMBAT, y_offset = -8)
			else
				to_chat(src, "<span class='notice'>[absorb_text || "My armor absorbs the blow!"]</span>")
				balloon_alert_to_viewers("<font color='#8aaa4d'>armor held</font>", balloon_flag = DISABLE_BALLOON_COMBAT, y_offset = -8)

	return blocked


/mob/living/proc/getarmor(def_zone, type, damage, armor_penetration, blade_dulling, intdamfactor = 1, used_weapon, mob/living/attacker)
	return 0

//this returns the mob's protection against eye damage (number between -1 and 2) from bright lights
/mob/living/proc/get_eye_protection()
	return 0

/// Applies both lasting ear damage and temporary deafness where supported.
/mob/living/proc/sound_damage(damage, deafen)
	return

/// Returns additive protection against sound trauma.
/mob/living/proc/get_ear_protection(ignore_deafness = FALSE)
	if(!ignore_deafness && HAS_TRAIT(src, TRAIT_DEAF))
		return EAR_PROTECTION_FULL
	var/list/signal_protection = list(EAR_PROTECTION_NONE)
	SEND_SIGNAL(src, COMSIG_LIVING_GET_EAR_PROTECTION, signal_protection)
	return signal_protection[EAR_PROTECTION_ARG]

/**
 * Checks if our mob has their mouth covered.
 *
 * Note that we only care about [ITEM_SLOT_HEAD] and [ITEM_SLOT_MASK].
 *  (so if you check all slots, it'll return head, then mask)
 *That is also the priority order
 * Arguments
 * * check_flags: What item slots should we check?
 *
 * Retuns a truthy value (a ref to what is covering mouth), or a falsy value (null)
 */
/mob/living/proc/is_mouth_covered(check_flags)
	return FALSE

/mob/living/proc/is_eyes_covered(check_flags)
	return FALSE

/mob/living/proc/is_pepper_proof(check_head = TRUE, check_mask = TRUE)
	return FALSE

/mob/living/proc/on_hit(obj/projectile/P)
	return BULLET_ACT_HIT

/// Guard (clash) or parry-buffer spell counterplay: deflect marked projectiles.
/// Returns TRUE if deflected (caller should return early).
/mob/living/proc/guard_deflect_projectile(obj/projectile/P)
	if(!P.guard_deflectable)
		return FALSE
	var/datum/status_effect/buff/clash/guard = has_status_effect(/datum/status_effect/buff/clash)
	if(guard)
		if(P.on_guard_deflect(src))
			apply_status_effect(/datum/status_effect/buff/parry_buffer)
			guard.deflected_spell = TRUE
			remove_status_effect(/datum/status_effect/buff/clash)
			return TRUE
		return FALSE
	if(has_status_effect(/datum/status_effect/buff/parry_buffer))
		// silent: the fanfare already played on the initial deflect.
		// Deliberately not refreshed - the volley window can't be chained indefinitely.
		return P.on_guard_deflect(src, silent = TRUE)
	return FALSE

/mob/living/bullet_act(obj/projectile/P, def_zone = BODY_ZONE_CHEST)
	// Also hooked in /mob/living/carbon/human/bullet_act so deflection outranks
	// species/martial-art/reflect handling there; safe to run twice.
	if(guard_deflect_projectile(P))
		return BULLET_ACT_BLOCK

	if(!prob(P.accuracy + P.bonus_accuracy)) //if your accuracy check fails, you wont hit your intended target
		def_zone = ran_zone(BODY_ZONE_CHEST, 65)//Hits a random part of the body, geared towards the chest

	var/mob/living/projectile_firer
	if(isliving(P.firer))
		projectile_firer = P.firer
	var/armor = run_armor_check(def_zone, P.flag, "", "", P.armor_penetration, damage = P.damage, attacker = projectile_firer)

	next_attack_msg.Cut()

	var/on_hit_state = P.on_hit(src, armor)
	var/nodmg = FALSE
	if(!P.nodamage && on_hit_state != BULLET_ACT_BLOCK)
		if(isliving(P.firer))
			var/mob/living/living_firer = P.firer
			set_damage_attack_context(living_firer)
		var/damage_dealt = apply_damage(P.damage, P.damage_type, def_zone, armor)
		if(!damage_dealt)
			nodmg = TRUE
			next_attack_msg += " <span class='warning'>Armor stops the damage.</span>"
		clear_damage_attack_context()
		apply_effects(P.stun, 0, 0, 0,0, 0, 0, 0, armor, P.jitter, P.paralyze, 0)
		if(!nodmg)
			P.report_artifact_damage(projectile_firer, src, iscarbon(src) ? damage_dealt : max(P.damage - armor, 0)) // Rivermist artifact hit after damage and armor.
			if(P.dismemberment)
				check_projectile_dismemberment(P, def_zone,armor)
			if(P.woundclass)
				check_projectile_wounding(P, def_zone)
			if(P.embedchance && !check_projectile_embed(P, def_zone))
				P.handle_drop()
		else
			P.handle_drop()

	var/organ_hit_text = ""
	var/limb_hit = check_limb_hit(def_zone)//to get the correct message info.
	if(limb_hit)
		organ_hit_text = " in \the [parse_zone(limb_hit)]"
	if(P.hitsound && !nodmg)
		var/volume = P.vol_by_damage()
		playsound(src, pick(P.hitsound), volume, TRUE, -1)
	visible_message("<span class='danger'>[src] is hit by \a [P][organ_hit_text]![next_attack_msg.Join()]</span>", \
			"<span class='danger'>I'm hit by \a [P][organ_hit_text]![next_attack_msg.Join()]</span>", null, COMBAT_MESSAGE_RANGE)
	next_attack_msg.Cut()


	return on_hit_state ? BULLET_ACT_HIT : BULLET_ACT_BLOCK

/mob/living/proc/check_projectile_dismemberment(obj/projectile/P, def_zone)
	return 0

/mob/living/proc/check_projectile_wounding(obj/projectile/P, def_zone)
	return simple_woundcritroll(P.woundclass, P.damage, null, def_zone, crit_message = TRUE)

/mob/living/proc/check_projectile_embed(obj/projectile/P, def_zone)
	if(!prob(P.embedchance) || !P.dropped)
		return FALSE
	simple_add_embedded_object(P.dropped, crit_message = TRUE)
	return TRUE

/obj/item/proc/get_volume_by_throwforce_and_or_w_class()
	if(throwforce && w_class)
		return CLAMP((throwforce + w_class) * 5, 30, 100)// Add the item's throwforce to its weight class and multiply by 5, then clamp the value between 30 and 100
	else if(w_class)
		return CLAMP(w_class * 8, 20, 100) // Multiply the item's weight class by 8, then clamp the value between 20 and 100
	else
		return 0

/mob/living/hitby(atom/movable/AM, skipcatch, hitpush = TRUE, blocked = FALSE, datum/thrownthing/throwingdatum, damage_type = "blunt")
	if(istype(AM, /obj/item))
		var/obj/item/I = AM
		var/zone = ran_zone(BODY_ZONE_CHEST, 65)//Hits a random part of the body, geared towards the chest
		SEND_SIGNAL(I, COMSIG_MOVABLE_IMPACT_ZONE, src, zone)
		if(!blocked)
			var/mob/living/thrower = throwingdatum?.get_thrower()
			if(!istype(thrower))
				thrower = null
			var/armor = 0
			if(!I.ignore_throw_armor)
				armor = run_armor_check(zone, damage_type, "", "", I.armor_penetration, damage = I.throwforce, used_weapon = I, attacker = thrower)
			next_attack_msg.Cut()
			var/nodmg = FALSE
			var/damagetype = damage_type
			switch(damage_type)
				if("blunt", "slash", "stab", "piercing")
					damagetype = BRUTE
				if("fire", "acid")
					damagetype = BURN
			if(thrower)
				set_damage_attack_context(thrower)
			var/real_damage = apply_damage(I.throwforce, damagetype, zone, armor)
			if(!real_damage)
				nodmg = TRUE
				if(!I.ignore_throw_armor)
					next_attack_msg += span_warning(" Armor stops the damage.")
			clear_damage_attack_context()
			if(!nodmg)
				if(iscarbon(src))
					var/obj/item/bodypart/affecting = get_bodypart(zone)
					if(affecting)
						affecting.bodypart_attacked_by(I.thrown_bclass, real_damage, thrower, affecting.body_zone, crit_message = TRUE, incoming_germ = I.germ_level, pre_applied = TRUE)
					I.do_special_attack_effect(I.thrownby, affecting, null, src, zone, thrown = TRUE)
				else
					simple_woundcritroll(I.thrown_bclass, I.throwforce, null, zone, crit_message = TRUE)
					if(((throwingdatum ? throwingdatum.speed : I.throw_speed) >= EMBED_THROWSPEED_THRESHOLD) || I.embedding.embedded_ignore_throwspeed_threshold)
						if(I.can_embed() && prob(I.embedding.embed_chance) && HAS_TRAIT(src, TRAIT_SIMPLE_WOUNDS) && !HAS_TRAIT(src, TRAIT_PIERCEIMMUNE))
							simple_add_embedded_object(I, silent = FALSE, crit_message = TRUE)
					I.do_special_attack_effect(I.thrownby, null, null, src, null, thrown = TRUE)
			visible_message("<span class='danger'>[src] is hit by [I]![next_attack_msg.Join()]</span>", \
							"<span class='danger'>I'm hit by [I]![next_attack_msg.Join()]</span>")
			next_attack_msg.Cut()
			if(I.thrownby)
				log_combat(I.thrownby, src, "threw and hit", I)
		else
			return 1
	else
		playsound(src, 'sound/blank.ogg', 50, TRUE, -1) //Item sounds are handled in the item itself
	..()

/mob/living/fire_act(added, maxstacks)
	if(added > 20)
		added = 20
	if(maxstacks > 20)
		maxstacks = 20
	if(!maxstacks)
		maxstacks = 1
	if(maxstacks)
		if(fire_stacks >= maxstacks)
			return
	if(added)
		adjust_fire_stacks(added)
	else
		adjust_fire_stacks(1)
	IgniteMob()

/mob/living/proc/grabbedby(mob/living/carbon/user, suppress_message = FALSE, item_override)
	if(!user || !src || anchored || !isturf(user.loc))
		return FALSE

	if(!user.pulling || user.pulling == src)
		var/was_pulling = user.pulling == src
		user.start_pulling(src, suppress_message = suppress_message, item_override = item_override)
		if(!was_pulling && user.pulling == src)
			show_compliance_notice(user)
		return

//proc to upgrade a simple pull into a more aggressive grab.
/mob/living/proc/grippedby(mob/living/carbon/user, instant = FALSE, show_balloon = TRUE)
	user.changeNext_move(CLICK_CD_GRABBING)
	var/skill_diff = 0
	var/combat_modifier = 1
	if(user.mind)
		skill_diff += (GET_MOB_SKILL_VALUE_OLD(user, /datum/attribute/skill/combat/wrestling)) //NPCs don't use this
	if(mind)
		skill_diff -= (GET_MOB_SKILL_VALUE_OLD(src, /datum/attribute/skill/combat/wrestling))

	if(user == src)
		instant = TRUE

	if(HAS_TRAIT(user, TRAIT_NOSTRUGGLE))
		instant = TRUE

	if(surrendering)
		combat_modifier = 2

	if(HAS_TRAIT(src, TRAIT_RESTRAINED))
		combat_modifier += 0.4

	if(body_position == LYING_DOWN && user.body_position != LYING_DOWN)
		combat_modifier += 0.05
	if(user.cmode && !cmode)
		combat_modifier += 0.3
	else if(!user.cmode && cmode)
		combat_modifier -= 0.3

	if(src.dir == turn(get_dir(src,user), 180))
		combat_modifier += 0.1

	for(var/obj/item/grabbing/G in grabbedby)
		if(G.chokehold)
			combat_modifier += 0.15

	var/probby = clamp((((8 + (((GET_MOB_ATTRIBUTE_VALUE(user, STAT_STRENGTH) - GET_MOB_ATTRIBUTE_VALUE(src, STAT_STRENGTH))/4) + skill_diff)) * 5 + rand(-5, 5)) * combat_modifier), 5, 95)

	// A compliant target gives no struggle, so the grip always tightens.
	if(is_compliant())
		show_compliance_notice(user)
	else if(!prob(probby) && !instant && !stat && cmode)
		var/self_message
		if(src.client?.prefs.read_preference(/datum/preference/toggle/showrolls))
			self_message = span_warning("I struggle with [user]! ([probby]%)")
		else
			self_message = span_warning("I struggle with [user]!")
		visible_message(span_warning("[user] struggles with [src]!"), self_message, span_hear("I hear aggressive shuffling!"))
		playsound(src, 'sound/foley/struggle.ogg', 100, FALSE, -1)
		user.Immobilize(1 SECONDS)
		user.changeNext_move(1 SECONDS)
		user.adjust_stamina(rand(2,6))
		src.Immobilize(0.5 SECONDS)
		src.changeNext_move(0.5 SECONDS)
		return

	if(!instant)
		var/sound_to_play = 'sound/foley/grab.ogg'
		playsound(src, sound_to_play, 100, FALSE, -1)

	var/obj/item/grabbing/grip = user.get_active_held_item()
	if(!istype(grip) || grip.grabbed != src)
		grip = user.r_grab?.grabbed == src ? user.r_grab : user.l_grab
	user.setGrabState(GRAB_AGGRESSIVE)
	if(!QDELETED(grip) && grip.grabbed == src)
		var/was_passive = grip.grab_state < GRAB_AGGRESSIVE
		grip.grab_state = GRAB_AGGRESSIVE
		grip.update_grab_intents()
		if(was_passive && show_balloon)
			grip.show_grab_balloon()
		if(was_passive && active_partner_dance)
			qdel(active_partner_dance)

	var/add_log = ""
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		add_log = " (pacifist)"
	send_grabbed_message(user)
	if(user != src)
		if(pulling != user) // If the person we're pulling aggro grabs us don't break the grab
			stop_pulling()
		user.set_pull_offsets(src, user.grab_state)
	log_combat(user, src, "grabbed", addition="aggressive grab[add_log]")
	return 1

/turf/proc/grabbedintents(mob/living/user, atom/grabbed)
	//RTD up and down
	return list(/datum/intent/grab/move)

/obj/proc/grabbedintents(mob/living/user, atom/grabbed)
	return list(/datum/intent/grab/move)

/obj/item/grabbedintents(mob/living/user, atom/grabbed)
	return list(/datum/intent/grab/remove, /datum/intent/grab/twistitem)

/mob/proc/grabbedintents(mob/living/user, atom/grabbed, precise)
	return list(/datum/intent/grab/move)

/mob/living/proc/send_grabbed_message(mob/living/carbon/user)
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		visible_message(span_danger("[user] firmly grips [src]!"), \
						src != user ? span_danger("[user] firmly grips me!") : "", \
						span_hear("I hear aggressive shuffling!"), null, user)
		to_chat(user, span_danger("I firmly grip [src != user ? "[src]" : "myself"]!"))
	else
		visible_message(span_danger("[user] tightens [user.p_their()] grip on [src]!"), \
						src != user ? span_danger("[user] tightens [user.p_their()] grip on me!") : "", \
						span_hear("I hear aggressive shuffling!"), null, user)
		to_chat(user, span_danger("I tighten my grip on [src != user ? "[src]" : "myself"]!"))

/mob/living/attack_animal(mob/living/simple_animal/M)
	if(M.swinging)
		return
	M.swinging = TRUE
	M.face_atom(src)
	if(M.melee_damage_upper == 0)
		visible_message("<span class='notice'>\The [M] [pick(M.a_intent.attack_verb)] [src].</span>", \
						"<span class='notice'>\The [M] [pick(M.a_intent.attack_verb)] me!</span>", null, COMBAT_MESSAGE_RANGE)
		return FALSE
	if(HAS_TRAIT(M, TRAIT_PACIFISM))
		to_chat(M, "<span class='warning'>I don't want to hurt anyone!</span>")
		return FALSE

	M.do_attack_animation(src, visual_effect_icon = M.a_intent.animname)
	if(M.attack_sound)
		playsound(M, pick(M.attack_sound), 100, FALSE)

	var/cached_intent = M.used_intent

	if(!M.do_swing_windup(M.used_intent))
		M.swinging = FALSE
		return FALSE
	M.swinging = FALSE
	if(M.a_intent != cached_intent)
		return FALSE
	if(QDELETED(src) || QDELETED(M))
		return FALSE
	if(!M.Adjacent(src))
		return FALSE
	if(M.incapacitated(IGNORE_GRAB))
		return FALSE

	if(checkmiss(M))
		return FALSE

	if(checkdefense(M.a_intent, M))
		return FALSE

	if(M.attack_sound)
		playsound(src, M.a_intent.hitsound, 100, FALSE)

	set_last_attacker(M)
	log_combat(M, src, "attacked")
	SEND_SIGNAL(src, COMSIG_ATOM_ATTACK_ANIMAL, M)
	return TRUE


/mob/living/attack_paw(mob/living/carbon/M)
	if(isturf(loc) && istype(loc.loc, /area/start))
//		to_chat(M, "No attacking people at spawn, you jackass.")
		return FALSE

	if (M.used_intent.type == INTENT_HARM)
		if(HAS_TRAIT(M, TRAIT_PACIFISM))
			to_chat(M, "<span class='info'>I don't want to hurt anyone!</span>")
			return FALSE

		if(M.is_muzzled() || M.is_mouth_covered(FALSE, TRUE))
			to_chat(M, "<span class='warning'>I can't bite with my mouth covered!</span>")
			return FALSE
		M.do_attack_animation(src, ATTACK_EFFECT_BITE)
		if (prob(75))
			log_combat(M, src, "attacked")
			playsound(src, 'sound/blank.ogg', 50, TRUE, -1)
			visible_message("<span class='danger'>[M.name] bites [src]!</span>", \
							"<span class='danger'>[M.name] bites you!</span>", "<span class='hear'>I hear a chomp!</span>", COMBAT_MESSAGE_RANGE, M)
			to_chat(M, "<span class='danger'>I bite [src]!</span>")
			return TRUE
		else
			visible_message("<span class='danger'>[M.name]'s bite misses [src]!</span>", \
							"<span class='danger'>I avoid [M.name]'s bite!</span>", "<span class='hear'>I hear the sound of jaws snapping shut!</span>", COMBAT_MESSAGE_RANGE, M)
			to_chat(M, "<span class='warning'>My bite misses [src]!</span>")
	return FALSE

/mob/living/ex_act(severity, target)
	..()

/mob/living/acid_act(acidpwr, acid_volume)
	take_bodypart_damage(acidpwr * min(1, acid_volume * 0.1))
	return 1

///As the name suggests, this should be called to apply electric shocks.
/mob/living/proc/electrocute_act(shock_damage, source, siemens_coeff = 1, flags = NONE)
	SEND_SIGNAL(src, COMSIG_LIVING_ELECTROCUTE_ACT, shock_damage, source, siemens_coeff, flags)
	shock_damage *= siemens_coeff
	if((flags & SHOCK_TESLA) && (flags_1 & TESLA_IGNORE_1))
		return FALSE
	if(HAS_TRAIT(src, TRAIT_SHOCKIMMUNE))
		return FALSE
	if(shock_damage < 1)
		return FALSE
	if(!(flags & SHOCK_ILLUSION))
		adjustFireLoss(shock_damage)
	if(!istype(source, /atom))
		source = null
	visible_message(
		"<span class='danger'>[src] was shocked by [source ? "\the [source]" : "something"]!</span>", \
		"<span class='danger'>I feel a powerful shock coursing through my body!</span>", \
		"<span class='hear'>I hear a heavy electrical crack.</span>" \
	)
	playsound(src, pick('sound/misc/elec (1).ogg', 'sound/misc/elec (2).ogg', 'sound/misc/elec (3).ogg'), 100, FALSE)
	return shock_damage

//called when the mob receives a bright flash
/mob/living/proc/flash_act(intensity = 1, override_blindness_check = 0, affect_silicon = 0, visual = 0, type = /atom/movable/screen/fullscreen/flash)
	if(HAS_TRAIT(src, TRAIT_NOFLASH))
		return FALSE
	if(get_eye_protection() < intensity && (override_blindness_check || !is_blind()))
		overlay_fullscreen("flash", type)
		addtimer(CALLBACK(src, PROC_REF(clear_fullscreen), "flash", 25), 25)
		return TRUE
	return FALSE

/// Applies the physical effects of a loud noise after accounting for ear protection.
/mob/living/proc/soundbang_act(intensity = SOUNDBANG_NORMAL, stun_pwr = 2 SECONDS, damage_pwr = 5, deafen_pwr = 1.5 SECONDS, ignore_deafness = FALSE, send_sound = TRUE)
	var/protection = get_ear_protection(ignore_deafness)
	if(protection >= intensity)
		return FALSE
	var/effect_amount = protection > 0 ? 1 - (protection / intensity) : 1 - protection
	if(stun_pwr)
		Paralyze(stun_pwr * effect_amount * 0.1)
		Knockdown(stun_pwr * effect_amount)
	var/obj/item/organ/ears/ears = getorganslot(ORGAN_SLOT_EARS)
	. = effect_amount
	if(!ears || !(deafen_pwr || damage_pwr))
		return
	sound_damage(damage_pwr * effect_amount, deafen_pwr * effect_amount)
	if(send_sound)
		SEND_SOUND(src, sound('sound/flash_ring.ogg', FALSE, TRUE, FALSE, 250))
	if(ears.damage >= 15 && prob(ears.damage - 5))
		to_chat(src, span_userdanger("You can't hear anything!"))
		ears.setOrganDamage(ears.maxHealth)
	else if(ears.damage >= 5)
		to_chat(src, span_warning("Your ears start to ring[ears.damage >= 15 ? " badly!" : "!"]"))

//to damage the clothes worn by a mob
/mob/living/proc/damage_clothes(damage_amount, damage_type = BRUTE, damage_flag = 0, def_zone)
	return

/mob/living/do_attack_animation(atom/A, visual_effect_icon, obj/item/used_item, no_effect, item_animation_override = null, datum/intent/used_intent, atom_bounce)
	if(isnull(used_item) && (used_item != 0))
		used_item = get_active_held_item()
	return ..()
