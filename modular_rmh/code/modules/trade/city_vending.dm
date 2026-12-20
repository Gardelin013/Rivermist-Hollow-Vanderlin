/datum/withdraw_tab
	var/transaction_active = FALSE
	var/refund_after_transaction = FALSE
	var/delete_after_transaction = FALSE
	var/turf/teardown_refund_turf

/datum/withdraw_tab/Destroy()
	parent_structure = null
	teardown_refund_turf = null
	return ..()

/datum/withdraw_tab/proc/buy_city_stock(stock_id, expected_price, mob/user, key, revision)
	var/datum/stock/stockpile/stock = SStreasury.find_city_trade_stock(stock_id)
	if(transaction_active || !istype(stock))
		return FALSE
	var/virtual = SStreasury.city_virtual_enabled
	var/list/bucket = istext(key) ? stock.city_buckets?[key] : null
	var/price = virtual ? (bucket ? stock.city_buy_price(bucket["quality"]) : null) : stock.withdraw_price
	if((virtual && (!bucket || revision != stock.city_revision)) || price != expected_price || !rmh_city_integer(expected_price, 0, budget))
		parent_structure.say("The quote changed or the balance is insufficient.")
		return FALSE
	transaction_active = TRUE
	budget -= expected_price
	var/turf/destination = get_turf(user)
	var/obj/item/item
	if(SStreasury.city_virtual_enabled)
		item = stock.withdraw_city_unit(destination, key)
	else if(rmh_city_valid_turf(destination) && !stock.withdraw_disabled)
		item = stock.withdraw_item()
		if(!QDELETED(item))
			var/atom/origin = item.loc
			item.forceMove(destination)
			if(QDELETED(item) || item.loc != destination)
				if(!QDELETED(item))
					if(origin && item.loc != origin)
						item.forceMove(origin)
					if(item.loc == origin)
						stock.register_item(item)
				item = null
	if(QDELETED(item))
		budget += expected_price
		if(!QDELETED(parent_structure))
			parent_structure.say("Could not dispense an item from the stockpile.")
		complete_transaction()
		return FALSE
	if(!SStreasury.city_virtual_enabled)
		item.mark_city_trade_origin()
	finish_purchase(item, user, expected_price, "City stock withdrawal: [stock.name]")
	return TRUE

/datum/withdraw_tab/proc/buy_banker_lot(list/params, mob/user)
	var/datum/rmh_trade_warehouse/warehouse = rmh_trade_warehouse(parent_structure.trade_warehouse_id, "banker", parent_structure)
	var/price = params["price"]
	if(transaction_active || !warehouse || !rmh_city_integer(price, 1, budget))
		parent_structure.say("This lot is unavailable or the balance is insufficient.")
		return FALSE
	transaction_active = TRUE
	budget -= price
	var/obj/item/item = warehouse.take_listing(params["listing_id"], params["revision"], price, get_turf(user))
	if(!item)
		budget += price
		if(!QDELETED(parent_structure))
			parent_structure.say("This lot or its price changed.")
		complete_transaction()
		return FALSE
	// finish_purchase() pushes every stockpile and steward window, and those are all the banker terminals.
	finish_purchase(item, user, price, "Banker warehouse sale: [warehouse.id], lot [params["listing_id"]]")
	warehouse.drop_queued_refresh()
	return TRUE

/datum/withdraw_tab/proc/finish_purchase(obj/item/item, mob/user, price, treasury_source)
	if(price)
		record_round_statistic(STATS_STOCKPILE_REVENUE, price)
		SStreasury.give_money_treasury(price, treasury_source)
	complete_transaction()
	if(!QDELETED(user) && !QDELETED(item) && item.loc == get_turf(user))
		user.put_in_hands(item, merge_stacks = FALSE)
	SStreasury.refresh_city_trade_uis()

/datum/withdraw_tab/proc/refund(turf/destination)
	if(transaction_active || budget <= 0 || !rmh_city_valid_turf(destination))
		return FALSE
	transaction_active = TRUE
	var/amount = budget
	budget = 0
	var/delivered = rmh_trade_dispense_coins(amount, destination)
	if(!delivered)
		budget += amount
	complete_transaction()
	return delivered

/// Keep the cash datum alive until any in-progress synchronous delivery or mint settles.
/datum/withdraw_tab/proc/settle_teardown(turf/destination, delete_cash_datum = FALSE)
	if(transaction_active)
		refund_after_transaction = TRUE
		delete_after_transaction |= delete_cash_datum
		if(destination)
			teardown_refund_turf = destination
		return
	refund(destination)
	if(delete_cash_datum && !QDELETED(src))
		qdel(src)

/datum/withdraw_tab/proc/complete_transaction()
	transaction_active = FALSE
	if(!refund_after_transaction)
		return
	var/delete_cash_datum = delete_after_transaction
	var/turf/destination = teardown_refund_turf
	refund_after_transaction = FALSE
	delete_after_transaction = FALSE
	teardown_refund_turf = null
	settle_teardown(destination, delete_cash_datum)
