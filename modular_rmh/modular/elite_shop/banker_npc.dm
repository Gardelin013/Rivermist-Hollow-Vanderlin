/// Immortal teller: bank accounts, coins, rune insurance and the Treasury Armory. Brigitta or Dave at random.
/mob/living/simple_animal/town_banker
	parent_type = /mob/living/simple_animal/guild_npc
	name = "Guild Banker"
	desc = "A banker of the Waterdeep Merchant's Guild. Handles town bank accounts, coin deposits and withdrawals, rune insurance, and the Treasury Elite Armory."
	speed = 0
	grab_refusal = "deftly brushes your hand aside behind the counter."
	portrait_asset = /datum/asset/simple/namespaced/elite_banker_portraits
	var/datum/banker_personality/personality
	var/datum/elite_shop_counter/banker/counter
	/// Dialogue, selected tab and first catalog delivery, cleared when the customer leaves.
	var/list/customer_sessions = list()
	var/next_idle_voice

/mob/living/simple_animal/town_banker/brigitta
	name = "Brigitta"
	personality_type = /datum/banker_personality/brigitta

/mob/living/simple_animal/town_banker/dave
	name = "Dave"
	personality_type = /datum/banker_personality/dave

/mob/living/simple_animal/town_banker/Initialize(mapload)
	. = ..()
	if(!personality_type)
		personality_type = pick(subtypesof(/datum/banker_personality))
	personality = new personality_type()
	counter = new(src)
	assume_persona()
	next_idle_voice = world.time + rand(45 SECONDS, 90 SECONDS)
	get_elite_shop_catalog()
	RegisterSignal(src, COMSIG_ATOM_CLICKEDON, PROC_REF(on_counter_click))

/mob/living/simple_animal/town_banker/Life()
	. = ..()
	if(. && world.time >= next_idle_voice)
		next_idle_voice = world.time + rand(45 SECONDS, 90 SECONDS)
		if(!length(customer_sessions))
			idle_voice()

/mob/living/simple_animal/town_banker/Destroy()
	QDEL_NULL(counter)
	QDEL_NULL(personality)
	customer_sessions.Cut()
	return ..()

/mob/living/simple_animal/town_banker/get_persona()
	return personality

/mob/living/simple_animal/town_banker/get_examine_name(mob/user, use_article = TRUE)
	return "<b>[personality.get_text("name", get_preferred_ui_language(user))]</b>"

/mob/living/simple_animal/town_banker/get_examine_desc(mob/user)
	return personality.get_text("desc", get_preferred_ui_language(user))

/// Remembers which line the banker answers this customer with, and optionally says it aloud.
/mob/living/simple_animal/town_banker/proc/set_reaction(mob/user, event_key, speak_in_world = FALSE)
	var/index = rand(1, max(1, length(personality.lines[event_key]?["en"])))
	if(user)
		var/list/session = customer_sessions[REF(user)]
		if(!session && event_key == "greeting")
			session = list()
			customer_sessions[REF(user)] = session
		if(session)
			session["event"] = event_key
			session["index"] = index
	if(speak_in_world)
		show_overhead_line(personality.get_line(event_key, index, "en"), personality.get_line(event_key, index, "ru"))

/// The counter in front of the banker, or the customer's own tile if that is a solid wall.
/mob/living/simple_animal/town_banker/proc/get_counter_turf(mob/fallback_customer)
	var/turf/front = get_step(src, dir)
	if(front && !front.density)
		return front
	return get_turf(fallback_customer) || get_turf(src)

/datum/elite_shop_counter/banker
	restock_line = "signs off on the delivery and stows the restock crate away!"

/datum/elite_shop_counter/banker/get_drop_turf(mob/customer)
	var/mob/living/simple_animal/town_banker/banker = owner
	return banker.get_counter_turf(customer)

/datum/elite_shop_counter/banker/react(event, mob/customer, item_name, cost)
	var/mob/living/simple_animal/town_banker/banker = owner
	switch(event)
		if("bought")
			banker.set_reaction(customer, cost >= 1000 ? "buy_big" : "buy", speak_in_world = TRUE)
			banker.visible_message(span_notice("[banker] places [item_name] onto the counter for [customer]."))
		if("listed")
			banker.set_reaction(customer, "custom_added", speak_in_world = TRUE)
		if("withdrawn")
			banker.visible_message(span_notice("[banker] withdraws [item_name] from sale and sets it on the counter."))
		if("insufficient_cash")
			banker.set_reaction(customer, "no_cash", speak_in_world = TRUE)
		else
			banker.set_reaction(customer, event, speak_in_world = TRUE)

/mob/living/simple_animal/town_banker/MouseDrop_T(atom/movable/O, mob/user)
	if(!istype(O, /obj/structure/closet/crate/chest/steward/elite_restock))
		return ..()
	if(!ishuman(user) || get_dist(src, O) > 2)
		return FALSE
	counter.unload_crate(O, user)
	return TRUE

/// TRUE if the banker turns the customer away: an outlaw, or someone Matthios keeps from honest money.
/mob/living/simple_animal/town_banker/proc/refuses(mob/living/carbon/human/customer)
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(HAS_TRAIT(customer, TRAIT_MATTHIOS_CURSE) && prob(33))
		to_chat(customer, span_warning("The idea repulses me!"))
		customer.cursed_freak_out()
		return TRUE

/mob/living/simple_animal/town_banker/proc/accept_coin_item(mob/living/carbon/human/customer, obj/item/coin/coin)
	if(!istype(customer) || !istype(coin) || istype(coin, /obj/item/coin/inqcoin))
		return FALSE
	// Do not take the coins if the customer cannot open a window to spend or recover them.
	if(refuses(customer) || !customer.is_holding(coin) || ui_status(customer, GLOB.physical_state) != UI_INTERACTIVE)
		return TRUE
	if(!ui_interact(customer) || QDELETED(src) || QDELETED(customer) || ui_status(customer, GLOB.physical_state) != UI_INTERACTIVE)
		return TRUE
	if(counter.credit_coin(customer, coin))
		set_reaction(customer, "coin_given")
		SStgui.update_uis(src)
	return TRUE

/// Allows interacting with the banker across a 1-tile bank counter (distance == 2).
/mob/living/simple_animal/town_banker/proc/on_counter_click(atom/source, mob/user, list/modifiers)
	SIGNAL_HANDLER
	if(!ishuman(user))
		return NONE
	var/mob/living/carbon/human/customer = user
	if(customer.cmode || customer.next_move > world.time || customer.is_swinging())
		return NONE
	if(modifiers[SHIFT_CLICKED] || modifiers[CTRL_CLICKED] || modifiers[ALT_CLICKED] || modifiers[RIGHT_CLICK] || modifiers[MIDDLE_CLICK])
		return NONE
	if(get_dist(src, customer) != 2 || ui_status(customer, GLOB.physical_state) != UI_INTERACTIVE)
		return NONE

	var/obj/item/held = customer.get_active_held_item()
	if(!held)
		INVOKE_ASYNC(src, PROC_REF(open_banker_service), customer)
	else if(istype(held, /obj/item/coin) && !istype(held, /obj/item/coin/inqcoin))
		INVOKE_ASYNC(src, PROC_REF(accept_coin_item), customer, held)
	else
		return NONE
	return COMSIG_MOB_CANCEL_CLICKON

/mob/living/simple_animal/town_banker/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(accept_coin_item(user, tool))
		return ITEM_INTERACT_SUCCESS
	return ..()

/mob/living/simple_animal/town_banker/attack_hand(mob/living/carbon/human/M)
	if(!ishuman(M))
		return ..()
	if(M.cmode || M.used_intent?.type == INTENT_HARM)
		set_reaction(M, "outlaw", speak_in_world = TRUE)
	else if(M.used_intent?.type == INTENT_GRAB)
		to_chat(M, span_warning("[src] steps back out of reach behind the counter."))
	else
		open_banker_service(M)
	return TRUE

/mob/living/simple_animal/town_banker/proc/open_banker_service(mob/living/carbon/human/customer)
	if(!istype(customer) || refuses(customer))
		return FALSE
	set_reaction(customer, "greeting")
	ui_interact(customer)
	return TRUE

/mob/living/simple_animal/town_banker/ui_status(mob/user, datum/ui_state/state)
	if(!ishuman(user) || user.stat || z != user.z || get_dist(src, user) > 2)
		return UI_CLOSE
	if((user.real_name in GLOB.outlawed_players) || !(src in view(2, user)))
		return UI_CLOSE
	// Permit the extra tile across the counter, while retaining normal client and mobility checks.
	return user.shared_ui_interaction(src)

/mob/living/simple_animal/town_banker/ui_state(mob/user)
	return GLOB.physical_state

/mob/living/simple_animal/town_banker/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(ui)
		return TRUE
	ui = new(user, src, "TownBanker", get_preferred_ui_language(user) == "ru" ? "Банк Гильдии Глубоководья" : "Waterdeep Guild Bank", 900, 760)
	if(!customer_sessions[REF(user)])
		customer_sessions[REF(user)] = list()
	if(ui.open())
		return TRUE
	if(!QDELETED(src) && user)
		customer_sessions -= REF(user)
	return FALSE

/mob/living/simple_animal/town_banker/ui_close(mob/user)
	. = ..()
	if(ishuman(user))
		counter?.refund(user)
		customer_sessions -= REF(user)

/mob/living/simple_animal/town_banker/ui_static_data(mob/user)
	if(!customer_sessions[REF(user)]?["catalog_loaded"])
		return list()
	return list("elite_shop_static" = elite_shop_build_static_data())

/mob/living/simple_animal/town_banker/ui_data(mob/user)
	if(!ishuman(user))
		return list()
	var/lang = get_preferred_ui_language(user)
	var/balance = rune_insurance_balance(user)
	var/counter_cash = counter.get_cash(user)
	var/list/session = customer_sessions[REF(user)]
	var/tab = session?["tab"] || "account"
	var/event_key = session?["event"] || "greeting"
	var/mood = personality.get_event_mood(event_key)
	var/portrait = get_portrait_url(mood)
	return list(
		"lang" = lang,
		"customer_name" = user.real_name,
		"is_noble" = HAS_TRAIT(user, TRAIT_NOBLE) ? TRUE : FALSE,
		"has_account" = !isnull(balance) ? TRUE : FALSE,
		"balance" = balance,
		"cash_on_counter" = counter_cash,
		"tax_rate_pct" = round(SStreasury.tax_value * 100),
		"banker" = list(
			"id" = personality.id,
			"name" = personality.get_text("name", lang),
			"title" = personality.get_text("title", lang),
			"mood" = mood,
			"line" = personality.get_line(event_key, session?["index"] || 1, lang),
			"portrait_url" = portrait,
			"fallback_sprite" = portrait ? null : ensure_fallback_portrait(),
		),
		"active_tab" = tab,
		"insurance" = tab == "insurance" ? rune_insurance_ui_data(user) : null,
		"elite_shop" = tab == "armory" ? elite_shop_build_ui_data(user, counter_cash) : null,
	)

/mob/living/simple_animal/town_banker/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/human/customer = ui.user
	if(customer != usr || !istype(customer) || ui_status(customer, state) != UI_INTERACTIVE)
		return FALSE

	switch(action)
		if("select_tab")
			var/tab = params["tab"]
			var/list/session = customer_sessions[REF(customer)]
			if(!session || !(tab in list("account", "insurance", "armory")))
				return FALSE
			session["tab"] = tab
			// Only the switching client needs an update. Send previews once per window.
			if(tab == "armory" && !session["catalog_loaded"])
				session["catalog_loaded"] = TRUE
				ui.send_full_update()
			else
				ui.send_update()
			return FALSE

		if("open_account")
			if(!isnull(rune_insurance_balance(customer)))
				return TRUE
			SStreasury.create_bank_account(customer)
			var/datum/job/job = customer.mind ? SSjob.GetJob(customer.mind.assigned_role) : null
			if(job?.noble_income)
				SStreasury.noble_incomes[customer] = job.noble_income
			acknowledge_payment()
			set_reaction(customer, "open_account", speak_in_world = TRUE)
			return TRUE

		if("deposit_cash")
			deposit(customer, params["amount"])
			return TRUE

		if("withdraw_cash")
			var/withdrawn = withdraw(customer, params["amount"], params["denomination"])
			if(!withdrawn)
				play_voice(personality.refusal_voice)
				to_chat(customer, span_warning("Withdrawal failed. Your account has not been charged."))
				return TRUE
			record_round_statistic(STATS_MAMMONS_WITHDRAWN, withdrawn)
			acknowledge_payment()
			set_reaction(customer, "withdraw", speak_in_world = TRUE)
			to_chat(customer, span_notice("[src] sets [withdrawn] amna in coins onto the counter."))
			return TRUE

		if("insure", "insure_all", "claim", "collect", "set_rate")
			if(!rune_insurance_act(action, params, customer, src))
				return FALSE
			if(action == "insure" || action == "insure_all")
				set_reaction(customer, "insure", speak_in_world = (action == "insure_all"))
			else if(action == "set_rate")
				show_overhead_line("The insurance premium is now [GLOB.rune_insurance_rate]% of an item's value.")
			return TRUE

	return counter.act(action, params, customer)

/// Moves coins from the counter to the customer's account, less the town's tax.
/mob/living/simple_animal/town_banker/proc/deposit(mob/living/carbon/human/customer, amount)
	var/available = counter.get_cash(customer)
	if(available <= 0)
		set_reaction(customer, "no_cash")
		return
	if(isnull(rune_insurance_balance(customer)))
		to_chat(customer, span_warning("Open a bank account first."))
		return
	var/list/result = rmh_city_integer(amount, 1, available) ? SStreasury.generate_money_account(amount, customer) : null
	if(!islist(result))
		play_voice(personality.refusal_voice)
		to_chat(customer, span_warning("Deposit declined. Check the amount and your cash on the counter."))
		return
	counter.customer_cash[REF(customer)] = available - amount
	var/tax = result[2]
	record_round_statistic(STATS_MAMMONS_DEPOSITED, result[1] - tax)
	if(tax)
		record_featured_stat(FEATURED_STATS_TAX_PAYERS, customer, tax)
		record_round_statistic(STATS_TAXES_COLLECTED, tax)
	to_chat(customer, span_notice("Deposited [amount] amna into your account ([tax ? "[tax] amna taxed" : "tax-exempt"])."))
	acknowledge_payment()
	set_reaction(customer, "deposit", speak_in_world = TRUE)

/// Pays out a number of coins of one denomination, or a sum in amna in mixed coins. Returns the sum paid.
/mob/living/simple_animal/town_banker/proc/withdraw(mob/living/carbon/human/customer, amount, denomination)
	var/static/list/coin_types = list(
		"ROLDON" = /obj/item/coin/platinum,
		"DANTER" = /obj/item/coin/gold,
		"CENTAUR" = /obj/item/coin/electrum,
		"TARAN" = /obj/item/coin/silver,
		"FANDAR" = /obj/item/coin/copper,
	)
	var/balance = rune_insurance_balance(customer)
	if(isnull(balance) || !rmh_city_integer(amount, 1, balance))
		return 0
	var/obj/item/coin/coin_type
	if(!isnull(denomination))
		coin_type = istext(denomination) ? coin_types[denomination] : null
		if(!coin_type)
			return 0
		amount *= initial(coin_type.sellprice)
	if(amount > balance || amount > SStreasury.treasury_value)
		return 0

	// Deliver and settle in one tick. A rejected debit reclaims exactly the new stacks.
	var/list/coins = rmh_trade_prepare_coins(amount, coin_type)
	if(!length(coins) || !rmh_trade_deliver_prepared(coins, get_counter_turf(customer)))
		return 0
	if(!SStreasury.withdraw_money_account(amount, customer))
		QDEL_LIST(coins)
		return 0
	return amount
