/mob/living/simple_animal/silverface_merchant/proc/get_haggle_mod_pct(mob/user)
	if(!user)
		return 0
	var/key = REF(user)
	var/list/rec = customer_haggle[key]
	if(!islist(rec))
		return 0
	if(world.time >= rec["expires"])
		rec["mod_pct"] = 0
		if(world.time >= rec["cooldown"])
			customer_haggle -= key
		return 0
	return rec["mod_pct"] || 0

/mob/living/simple_animal/silverface_merchant/proc/is_adventurer(datum/job/role)
	return istype(role) && ((role.department_flag & ADVENTURERS) || istype(role, /datum/job/advclass/combat))

/// Haggling together with the clerk's standing discount. Every quote and every sale uses this figure.
/mob/living/simple_animal/silverface_merchant/proc/get_price_mod_pct(mob/living/carbon/human/customer)
	. = get_haggle_mod_pct(customer)
	if(personality.young_adventurer_discount_pct && istype(customer) && customer.age == AGE_ADULT && is_adventurer(customer.mind?.assigned_role))
		. -= personality.young_adventurer_discount_pct

/mob/living/simple_animal/silverface_merchant/proc/get_gift_bonus(mob/user)
	if(!user)
		return 0
	var/key = REF(user)
	var/list/rec = customer_gift_bonus[key]
	if(!islist(rec))
		return 0
	if(world.time >= rec["expires"])
		customer_gift_bonus -= key
		return 0
	return rec["bonus"] || 0

/mob/living/simple_animal/silverface_merchant/proc/get_gift_seconds_left(mob/user)
	if(!user)
		return 0
	var/list/rec = customer_gift_bonus[REF(user)]
	if(!islist(rec) || world.time >= rec["expires"])
		return 0
	return max(0, round((rec["expires"] - world.time) / (1 SECONDS)))

/mob/living/simple_animal/silverface_merchant/proc/get_haggle_seconds_left(mob/user)
	if(!user)
		return 0
	var/list/rec = customer_haggle[REF(user)]
	if(!islist(rec) || !rec["mod_pct"] || world.time >= rec["expires"])
		return 0
	return max(0, round((rec["expires"] - world.time) / (1 SECONDS)))

/mob/living/simple_animal/silverface_merchant/proc/apply_haggle_price(base_price, mod_pct = 0)
	if(!isnum(base_price) || base_price <= 0)
		return 0
	if(!mod_pct)
		return base_price
	return max(1, round(base_price * (100 + mod_pct) / 100))

/// Computes racial, gender, noble trait, and mathematics skill modifiers for charisma haggling.
/// Returns list("blocked" = TRUE/FALSE, "bonus" = int).
/mob/living/simple_animal/silverface_merchant/proc/get_haggle_compatibility(mob/living/carbon/human/customer, style = "charm")
	var/bonus = 0
	var/blocked = FALSE
	var/datum/species/cust_species = customer?.dna?.species
	if(is_type_in_list(cust_species, personality.refused_species))
		blocked = TRUE
	else if(cust_species)
		if(is_type_in_list(cust_species, personality.favored_species))
			bonus += 3
		if(is_type_in_list(cust_species, personality.disliked_species))
			bonus -= 4
		if(istype(cust_species, personality.species_path))
			bonus += 2

	if(!blocked)
		// Opposite gender eases "charm" approach slightly; noble poise helps charm as well
		if(style == "charm")
			if(customer.gender && gender && customer.gender != gender && (customer.gender == MALE || customer.gender == FEMALE))
				bonus += 2
			if(HAS_TRAIT(customer, TRAIT_NOBLE))
				bonus += personality.dislikes_nobles ? -2 : 2
			if(personality.dislikes_drunks && customer.drunkenness > 20)
				bonus -= 4
			bonus += get_gift_bonus(customer)
		// Mathematics skill sharpens "hard_bargain" (+1 per 25 points, up to +4)
		else if(style == "hard_bargain")
			var/math_skill = GET_MOB_SKILL_VALUE(customer, /datum/attribute/skill/labor/mathematics) || 0
			bonus += min(4, floor(math_skill / 25))

	return list("blocked" = blocked, "bonus" = bonus)

/// Exact integer percentage chance (0..100) for an opposed d10 haggle check.
/mob/living/simple_animal/silverface_merchant/proc/estimate_haggle_chance(mob/living/carbon/human/customer, style = "charm")
	if(!istype(customer))
		return 0
	var/list/compat = get_haggle_compatibility(customer, style)
	if(compat["blocked"] && style != "apologize")
		return 0
	var/player_cha = GET_MOB_ATTRIBUTE_VALUE(customer, STAT_CHARISMA)
	var/style_offset = (style == "hard_bargain") ? -2 : 0
	var/p_base = player_cha + (compat["bonus"] || 0) + style_offset
	var/wins = 0
	for(var/p_roll in 1 to 10)
		for(var/c_roll in 1 to 10)
			var/target = (style == "apologize") ? (clerk_charisma + max(1, c_roll - 2)) : (clerk_charisma + c_roll)
			if(p_base + p_roll >= target)
				wins++
	return wins

/// Runs an opposed Charisma check against the clerk's bargaining skill.
/// Styles: "charm" (safe: -10%/-15% vs +10%), "hard_bargain" (risky: -20% vs +25%), "apologize" (clear penalty -> 0%).
/mob/living/simple_animal/silverface_merchant/proc/attempt_charisma_haggle(mob/living/carbon/human/customer, style = "charm", forced_player_roll = null, forced_clerk_roll = null)
	if(!istype(customer))
		return list("ok" = FALSE, "error" = "invalid")
	if(trade_in_progress() || !attend_counter(customer))
		return list("ok" = FALSE, "error" = "busy")
	var/key = REF(customer)
	var/list/rec = customer_haggle[key]
	if(style == "apologize")
		return apologize(customer, rec, forced_player_roll, forced_clerk_roll)
	if(islist(rec) && world.time < rec["cooldown"])
		set_reaction(customer, "haggle_cooldown", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "cooldown", "mod_pct" = get_haggle_mod_pct(customer))

	var/list/compat = get_haggle_compatibility(customer, style)
	if(compat["blocked"])
		set_reaction(customer, "haggle_refused", speak_in_world = TRUE)
		customer_haggle[key] = list(
			"mod_pct" = get_haggle_mod_pct(customer),
			"expires" = world.time + SILVERFACE_HAGGLE_DURATION,
			"cooldown" = world.time + SILVERFACE_HAGGLE_COOLDOWN,
		)
		return list("ok" = FALSE, "error" = "refused", "mod_pct" = get_haggle_mod_pct(customer))

	var/cur_mod = get_haggle_mod_pct(customer)
	var/player_cha = GET_MOB_ATTRIBUTE_VALUE(customer, STAT_CHARISMA)
	var/p_roll = isnum(forced_player_roll) ? forced_player_roll : rand(1, 10)
	var/c_roll = isnum(forced_clerk_roll) ? forced_clerk_roll : rand(1, 10)
	var/player_total = player_cha + p_roll + (compat["bonus"] || 0)
	var/clerk_total = clerk_charisma + c_roll

	var/new_mod = cur_mod
	var/outcome = "fail"

	if(style == "hard_bargain")
		player_total -= 2
		if(player_total >= clerk_total)
			new_mod = -20
			outcome = "crit"
			set_reaction(customer, "haggle_crit", speak_in_world = TRUE)
		else
			new_mod = min(25, max(15, cur_mod + 15))
			outcome = "fail"
			set_reaction(customer, "haggle_fail", speak_in_world = TRUE)
	else
		// "charm"
		customer_gift_bonus -= key
		var/diff = player_total - clerk_total
		if(diff >= 6)
			new_mod = -15
			outcome = "crit"
			set_reaction(customer, "haggle_crit", speak_in_world = TRUE)
		else if(diff >= 0)
			new_mod = -10
			outcome = "win"
			set_reaction(customer, "haggle_win", speak_in_world = TRUE)
		else
			new_mod = min(25, max(10, cur_mod + 10))
			outcome = "fail"
			set_reaction(customer, "haggle_fail", speak_in_world = TRUE)

	customer_haggle[key] = list(
		"mod_pct" = new_mod,
		"expires" = world.time + SILVERFACE_HAGGLE_DURATION,
		"cooldown" = world.time + SILVERFACE_HAGGLE_COOLDOWN,
	)
	SStgui.update_uis(src)
	return list(
		"ok" = TRUE,
		"outcome" = outcome,
		"mod_pct" = new_mod,
		"player_total" = player_total,
		"clerk_total" = clerk_total,
	)

/// One attempt per penalty. The bargaining cooldown does not apply, or the penalty would always run out first.
/mob/living/simple_animal/silverface_merchant/proc/apologize(mob/living/carbon/human/customer, list/rec, forced_player_roll = null, forced_clerk_roll = null)
	if(get_haggle_mod_pct(customer) <= 0 || rec["apologized"] || !personality.can_apologize)
		return list("ok" = FALSE, "error" = "nothing_to_forgive", "mod_pct" = get_haggle_mod_pct(customer))
	rec["apologized"] = TRUE
	var/list/compat = get_haggle_compatibility(customer, "apologize")
	var/player_total = GET_MOB_ATTRIBUTE_VALUE(customer, STAT_CHARISMA) + (forced_player_roll || rand(1, 10)) + compat["bonus"]
	var/clerk_total = clerk_charisma + max(1, (forced_clerk_roll || rand(1, 10)) - 2)
	var/forgiven = player_total >= clerk_total
	if(forgiven)
		rec["mod_pct"] = 0
	set_reaction(customer, forgiven ? "haggle_apology_win" : "haggle_apology_fail", speak_in_world = TRUE)
	SStgui.update_uis(src)
	return list("ok" = TRUE, "outcome" = forgiven ? "apology_win" : "apology_fail", "mod_pct" = rec["mod_pct"], "player_total" = player_total, "clerk_total" = clerk_total)

/mob/living/simple_animal/silverface_merchant/proc/check_radial_menu(mob/customer)
	if(!ishuman(customer) || IS_DEAD_OR_INCAP(customer) || z != customer.z)
		return FALSE
	var/max_range = can_direct(customer) ? 4 : 2
	return get_dist(src, customer) <= max_range

/// Opens a faction-trader style radial menu (Trade / Sell / Haggle, and Settings for those who may give orders).
/mob/living/simple_animal/silverface_merchant/proc/open_radial_menu(mob/living/carbon/human/customer)
	if(!istype(customer) || !check_radial_menu(customer))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return FALSE
	var/director = can_direct(customer)
	var/on_duty = duty_state == SILVERFACE_DUTY_COUNTER && !trade_in_progress()
	if(on_duty && !director && !attend_counter(customer))
		return FALSE
	if(!director && trade_in_progress())
		set_reaction(customer, "order_busy", speak_in_world = TRUE)
		return FALSE
	if(!on_duty && return_customer_cash(customer))
		return TRUE
	if(!on_duty && !director)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return FALSE

	face_atom(customer)
	var/lang = get_preferred_ui_language(customer)
	var/opt_trade = (lang == "ru") ? "Торговля" : "Trade"
	var/opt_sell = (lang == "ru") ? "Выкуп" : "Sell"
	var/opt_haggle = (lang == "ru") ? "Торг (Харизма)" : "Haggle (Charisma)"
	var/opt_manage = (lang == "ru") ? "Настройки" : "Settings"

	var/list/options = list()
	if(on_duty)
		options[opt_trade] = radial_icons_cache["trade"]
		options[opt_sell] = radial_icons_cache["sell"]
		options[opt_haggle] = radial_icons_cache["haggle"]
	if(director)
		options[opt_manage] = radial_icons_cache["manage"]
	if(!length(options))
		return FALSE

	var/choice = show_radial_menu(customer, src, options, custom_check = CALLBACK(src, PROC_REF(check_radial_menu), customer), require_near = FALSE, radial_slice_icon = "radial_thaum")
	if(!choice || !check_radial_menu(customer))
		return FALSE

	if(choice != opt_manage && (trade_in_progress() || !attend_counter(customer)))
		return FALSE
	if(choice == opt_trade)
		customer_open_tab[REF(customer)] = "counter"
		return open_clerk_service(customer)
	if(choice == opt_sell)
		INVOKE_ASYNC(src, PROC_REF(offer_buyback), customer)
		return TRUE
	if(choice == opt_manage)
		customer_open_tab[REF(customer)] = "manage"
		return open_clerk_service(customer)
	if(choice == opt_haggle)
		return open_haggle_radial(customer)
	return FALSE

/mob/living/simple_animal/silverface_merchant/proc/open_haggle_radial(mob/living/carbon/human/customer)
	if(!istype(customer) || !check_radial_menu(customer))
		return FALSE
	var/lang = get_preferred_ui_language(customer)
	var/cur_mod = get_haggle_mod_pct(customer)

	var/charm_pct = estimate_haggle_chance(customer, "charm")
	var/hard_pct = estimate_haggle_chance(customer, "hard_bargain")
	var/apology_pct = estimate_haggle_chance(customer, "apologize")

	var/opt_charm = (lang == "ru") ? "Лесть (~[charm_pct]%)" : "Charm (~[charm_pct]%)"
	var/opt_hard = (lang == "ru") ? "Жёсткий торг (~[hard_pct]%)" : "Hard Bargain (~[hard_pct]%)"
	var/opt_apology = (lang == "ru") ? "Извиниться (~[apology_pct]%)" : "Apologize (~[apology_pct]%)"

	var/list/options = list()
	options[opt_charm] = radial_icons_cache["charm"]
	options[opt_hard] = radial_icons_cache["hard_bargain"]
	if(cur_mod > 0 && personality.can_apologize && !customer_haggle[REF(customer)]["apologized"])
		options[opt_apology] = radial_icons_cache["apologize"]

	var/choice = show_radial_menu(customer, src, options, custom_check = CALLBACK(src, PROC_REF(check_radial_menu), customer), require_near = FALSE, radial_slice_icon = "radial_thaum")
	if(!choice || !check_radial_menu(customer))
		return FALSE

	if(choice == opt_charm)
		attempt_charisma_haggle(customer, "charm")
		return TRUE
	if(choice == opt_hard)
		attempt_charisma_haggle(customer, "hard_bargain")
		return TRUE
	if(choice == opt_apology)
		attempt_charisma_haggle(customer, "apologize")
		return TRUE
	return FALSE
