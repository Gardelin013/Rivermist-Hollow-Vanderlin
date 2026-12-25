/// What the Guild Banker and the Treasury Armory Depot share: coins handed over by customers,
/// purchases, items that officials put up for sale, and restock crates.
/datum/elite_shop_counter
	var/atom/movable/owner
	/// Coins handed over and not yet spent, keyed by REF(customer).
	var/list/customer_cash = list()
	/// Goods go into the buyer's hands instead of onto a counter.
	var/into_hands = FALSE
	/// Restock crates unloaded here.
	var/restocks_loaded = 0
	/// What bystanders see when a crate is unloaded.
	var/restock_line
	var/restock_sound

/datum/elite_shop_counter/New(atom/movable/owner)
	. = ..()
	src.owner = owner

/datum/elite_shop_counter/Destroy()
	for(var/customer_ref in customer_cash)
		rmh_trade_dispense_coins(customer_cash[customer_ref], get_drop_turf(), silent = istype(owner, /mob/living/simple_animal/guild_npc))
	customer_cash.Cut()
	owner = null
	return ..()

/// Where change and goods are put down.
/datum/elite_shop_counter/proc/get_drop_turf(mob/customer)
	return get_turf(customer) || get_turf(owner)

/// How the owner comments on a sale. Events are "bought", "listed", "withdrawn", "restock", "outlaw", "insufficient_cash" and "out_of_stock".
/datum/elite_shop_counter/proc/react(event, mob/customer, item_name, cost)
	return

/datum/elite_shop_counter/proc/get_cash(mob/customer)
	return customer ? (customer_cash[REF(customer)] || 0) : 0

/// Takes a coin stack from the customer's hand. Returns its value, or 0 if it was not taken.
/datum/elite_shop_counter/proc/credit_coin(mob/living/carbon/human/customer, obj/item/coin/coin)
	// Opening the window before this call can yield while the customer changes hands.
	if(QDELETED(customer) || QDELETED(coin) || !istype(coin) || istype(coin, /obj/item/coin/inqcoin) || !customer.is_holding(coin))
		return 0
	var/amount = coin.get_real_price()
	if(!rmh_city_integer(amount, 1, SHORT_REAL_LIMIT - get_cash(customer)))
		return 0
	customer_cash[REF(customer)] += amount
	qdel(coin)
	if(istype(owner, /mob/living/simple_animal/guild_npc))
		var/mob/living/simple_animal/guild_npc/staff = owner
		var/datum/guild_persona/persona = staff.get_persona()
		staff.play_voice(persona?.coin_voice)
	else
		playsound(owner, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
	to_chat(customer, span_info("I hand over [amount] amna. My coins at [owner]: [get_cash(customer)] amna."))
	return amount

/// Hands back everything the customer has not spent. It stays claimable if it cannot be delivered.
/datum/elite_shop_counter/proc/refund(mob/customer)
	var/key = REF(customer)
	var/amount = customer_cash[key]
	customer_cash -= key
	if(!amount)
		return 0
	var/is_clerk = istype(owner, /mob/living/simple_animal/guild_npc)
	if(!rmh_trade_dispense_coins(amount, get_drop_turf(customer), silent = is_clerk))
		customer_cash[key] += amount
		to_chat(customer, span_warning("Your change could not be delivered. It is still available here."))
		return 0
	if(is_clerk)
		guild_transaction_feedback(owner)
	to_chat(customer, span_notice("[owner] returns [amount] amna in coins."))
	return amount

/// Runs the Armory actions of a window. Returns null for any other action.
/datum/elite_shop_counter/proc/act(action, list/params, mob/living/carbon/human/customer)
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	switch(action)
		if("return_cash")
			refund(customer)
			return TRUE
		if("elite_shop_buy")
			buy(customer, params["id"], params["price"])
			return TRUE
		if("add_custom_offer", "remove_custom_offer")
			if(!can_manage_elite_custom_stock(customer))
				to_chat(customer, span_warning("Only the Merchant, Banker, Burgmeister, or a Councilor may manage custom Armory wares."))
				return FALSE
			var/list/result
			if(action == "remove_custom_offer")
				result = catalog.remove_custom_offer(params["id"], get_drop_turf(customer), customer)
			else
				var/obj/item/held = locate(params["ref"]) in customer.held_items
				if(!held)
					to_chat(customer, span_warning("Hold the item in your hand to stock it."))
					return FALSE
				result = catalog.add_custom_item_offer(held, guild_ui_number(params["cost"]), customer, params["desc"])
			if(!result["ok"])
				guild_transaction_feedback(owner, FALSE)
				to_chat(customer, span_warning(result["error"]))
				return FALSE
			guild_transaction_feedback(owner)
			if(action == "remove_custom_offer")
				react("withdrawn", customer, result["name"])
				return TRUE
			var/datum/elite_shop_offer/added = result["offer"]
			react("listed", customer, added.name)
			to_chat(customer, span_notice("Added [added.name] to Custom Armory stock for [added.cost] amna."))
			return TRUE

/// Sells an offer for the customer's own coins, at exactly the price their window shows.
/datum/elite_shop_counter/proc/buy(mob/living/carbon/human/buyer, offer_id, expected_cost)
	var/error = try_buy(buyer, offer_id, expected_cost)
	if(!error)
		guild_transaction_feedback(owner)
		return TRUE
	guild_transaction_feedback(owner, FALSE)
	if(error == "stale_offer")
		to_chat(buyer, span_warning("This offer has changed. Review the new listing before buying."))
	else if(error == "delivery_failed")
		to_chat(buyer, span_warning("The item could not be delivered. Your coins remain available here."))
	else
		react(error, buyer)
	return FALSE

/// Returns null after a sale, or what went wrong. Nothing changes on failure.
/datum/elite_shop_counter/proc/try_buy(mob/living/carbon/human/buyer, offer_id, expected_cost)
	if(buyer.real_name in GLOB.outlawed_players)
		return "outlaw"
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/datum/elite_shop_offer/picked = catalog.get_offer(offer_id)
	if(!picked || !isnum(expected_cost) || picked.cost != expected_cost)
		return "stale_offer"
	if(picked.stock == 0)
		return "out_of_stock"
	if(get_cash(buyer) < picked.cost)
		return "insufficient_cash"
	var/turf/drop_turf = get_drop_turf(buyer)
	if(QDELETED(drop_turf) || drop_turf.density)
		return "delivery_failed"

	var/key = REF(buyer)
	var/item_name = picked.name
	var/cost = picked.cost
	var/is_custom = picked.is_custom
	var/obj/item/purchased
	var/delivered = FALSE
	customer_cash[key] -= cost
	if(picked.stock > 0)
		picked.stock--
	try
		if(is_custom)
			purchased = picked.stored_item
			delivered = catalog.deliver_custom_item(picked, drop_turf)
		else if(ispath(picked.item_path, /obj/item))
			purchased = new picked.item_path(drop_turf)
			delivered = !QDELETED(purchased) && purchased.loc == drop_turf
	catch(var/exception/error)
		stack_trace("Armory delivery failed for [offer_id]: [error]")

	if(!delivered)
		customer_cash[key] += cost
		if(!QDELETED(picked) && picked.stock >= 0)
			picked.stock++
		if(!is_custom && !QDELETED(purchased))
			qdel(purchased)
		return "delivery_failed"

	SStreasury.give_money_treasury(cost, "Treasury Elite Armory[is_custom ? " (Custom)" : ""]: [item_name]")
	to_chat(buyer, span_notice("Purchased [item_name] for [cost] amna. All coin goes to the city treasury."))
	react("bought", buyer, item_name, cost)
	if(into_hands)
		buyer.put_in_hands(purchased)

/// Refills the standard shelves from a crate. A crate is never used up on full shelves.
/datum/elite_shop_counter/proc/unload_crate(obj/structure/closet/crate/chest/steward/elite_restock/crate, mob/user)
	if(QDELETED(crate))
		return FALSE
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/list/summary = catalog.restock_standard_offers()
	var/units = summary["units"]
	if(!units)
		if(user)
			to_chat(user, span_warning("The Armory's standard shelves are already full. Keep [crate] until wares are sold."))
		return FALSE
	restocks_loaded++
	qdel(crate)
	if(restock_sound)
		playsound(owner, 'sound/misc/hiss.ogg', 100, FALSE, -1)
		playsound(owner, restock_sound, 100, FALSE, -1)
	else
		guild_transaction_feedback(owner)
	owner.visible_message(span_boldnotice("[owner] [restock_line] Standard Armory stock replenished (+[units] items across [summary["entries"]] entries)."))
	react("restock", user)
	SStreasury.log_to_steward("Treasury Armory restocked at [owner.name] by [user ? user.real_name : "delivery"] (+[units] standard items).")
	scom_announce("The Treasury Armory has been restocked with fresh wares from Waterdeep!")
	SStgui.update_uis(owner)
	return TRUE
