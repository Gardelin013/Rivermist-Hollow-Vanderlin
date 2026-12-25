#define CITY_AUTO_IMPORT_HISTORY 24
#define CITY_IMPORT_FUNDS_LIMIT 1000000

/datum/controller/subsystem/treasury
	var/list/city_special_orders
	var/city_auto_import_enabled = FALSE
	var/city_auto_import_reserve = 200
	var/city_auto_import_cap = 150
	var/city_auto_import_spent = 0
	var/city_auto_import_day = -1
	var/list/city_auto_import_history

/datum/controller/subsystem/treasury/proc/queue_city_special_order(datum/stock/import/stock, quantity, price)
	var/stock_id = stock.city_trade_id
	if(city_special_orders?[stock_id] || stock.importexport_amt != 1 || !rmh_city_integer(quantity, 1, 1))
		return FALSE
	if(!rmh_city_integer(price, 1, treasury_value) || price != stock.get_import_price())
		return FALSE
	var/turf/destination = rmh_city_find_delivery_turf(/area/indoors/town/warehouse)
	if(!destination)
		return FALSE

	var/timer_id = addtimer(CALLBACK(src, PROC_REF(deliver_city_special_order), stock_id), 10 SECONDS, TIMER_STOPPABLE)
	if(!timer_id)
		return FALSE
	LAZYINITLIST(city_special_orders)
	city_special_orders[stock_id] = list("stock" = stock, "price" = price, "timer_id" = timer_id)
	give_money_treasury(-price, "Special import order: [stock.name]")
	return TRUE

/datum/controller/subsystem/treasury/proc/cancel_city_special_order(stock_id)
	var/list/order = city_special_orders?[stock_id]
	if(!order)
		return FALSE
	LAZYREMOVE(city_special_orders, stock_id)
	deltimer(order["timer_id"])
	var/datum/stock/import/stock = order["stock"]
	give_money_treasury(order["price"], "Special import refund: [stock.name]")
	refresh_city_trade_uis()
	return TRUE

/datum/controller/subsystem/treasury/proc/deliver_city_special_order(stock_id)
	var/list/order = city_special_orders?[stock_id]
	if(!order)
		return
	LAZYREMOVE(city_special_orders, stock_id)
	var/datum/stock/import/stock = order["stock"]
	var/price = order["price"]
	var/turf/destination = rmh_city_find_delivery_turf(/area/indoors/town/warehouse)
	if(!destination || !ispath(stock.item_type, /atom/movable))
		give_money_treasury(price, "Special import refund: [stock.name]")
		refresh_city_trade_uis()
		return
	var/import_type = stock.item_type
	var/atom/movable/delivery = new import_type()
	var/list/generated
	if(!QDELETED(delivery) && !delivery.loc)
		generated = delivery.get_all_contents()
		for(var/obj/item/item in generated)
			if(!QDELETED(item))
				item.mark_city_trade_origin()
		delivery.forceMove(destination)
	if(QDELETED(delivery) || delivery.loc != destination)
		for(var/index = length(generated), index >= 1, index--)
			var/atom/movable/undelivered = generated[index]
			if(!QDELETED(undelivered))
				qdel(undelivered)
		if(!QDELETED(delivery))
			qdel(delivery)
		give_money_treasury(price, "Special import refund: [stock.name]")
	else
		record_round_statistic(STATS_STOCKPILE_IMPORTS_VALUE, price)
		record_financial_transaction(list("transaction_type" = "city_import_delivered", "source" = stock.name, "amount" = price, "status" = "completed"))
		stock.raise_demand()
		playsound(destination, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	refresh_city_trade_uis()

/datum/controller/subsystem/treasury/proc/on_city_dawn(datum/source, phase, previous_phase)
	SIGNAL_HANDLER
	if(phase == "dawn" && city_virtual_enabled && city_auto_import_enabled)
		run_city_auto_import(GLOB.payroll_day_number)

/datum/controller/subsystem/treasury/proc/run_city_auto_import(day)
	if(!city_virtual_enabled || !city_auto_import_enabled || !rmh_city_integer(day, 0, SHORT_REAL_LIMIT) || day <= city_auto_import_day)
		return
	city_auto_import_day = day
	city_auto_import_spent = 0
	for(var/datum/stock/stockpile/stock in stockpile_datums)
		if(!stock.auto_eligible || !stock.auto_enabled)
			continue
		var/quantity = stock.projected_auto_quantity()
		var/price = stock.quote_city_import(quantity, automatic = TRUE)
		var/reason
		if(!quantity)
			reason = "Target met"
		else if(!price)
			reason = "Stock unavailable"
		else if(city_auto_import_spent + price > city_auto_import_cap)
			reason = "Daily cap"
		else if(treasury_value - price < city_auto_import_reserve)
			reason = "Treasury reserve"
		else if(stock.import_city_units(quantity, price, automatic = TRUE))
			reason = "Delivered"
		else
			reason = "Stock unavailable"
		LAZYADD(city_auto_import_history, list(list("name" = stock.name, "reason" = reason, "amount" = quantity, "price" = price || 0, "day" = day)))
		if(length(city_auto_import_history) > CITY_AUTO_IMPORT_HISTORY)
			city_auto_import_history.Cut(1, 2)
	refresh_city_trade_uis()

/obj/structure/fake_machine/steward/Initialize(mapload)
	. = ..()
	LAZYADD(SStreasury.city_trade_managers, src)

/obj/structure/fake_machine/steward/Destroy()
	LAZYREMOVE(SStreasury.city_trade_managers, src)
	return ..()

/obj/structure/fake_machine/steward/proc/get_city_trade_ui_data(mob/user)
	var/can_read = user?.can_read(src, TRUE) ? TRUE : FALSE
	var/list/data = list(
		"can_manage_city" = SStreasury.city_virtual_enabled && can_manage_city_trade(user),
		"can_read" = can_read,
	)
	if(!data["can_manage_city"])
		return data
	var/list/city_rows = list()
	var/list/import_rows = list()
	var/list/bounty_rows = list()
	for(var/datum/stock/stockpile/stock in SStreasury.stockpile_datums)
		var/next_auto_quantity = stock.auto_eligible ? stock.projected_auto_quantity() : 0
		city_rows += list(list(
			"id" = stock.city_trade_id,
			"name" = stock.name,
			"desc" = stock.desc,
			"category" = stock.city_category,
			"amount" = stock.city_amount,
			"limit" = stock.city_limit,
			"payout" = stock.payout_price,
			"price" = stock.withdraw_price,
			"quality_caps" = stock.city_quality_settings(),
			"can_import" = stock.accepts_units(stock.importexport_amt),
			"can_export" = !stock.city_stock_busy && stock.get_quality_amount(1) >= stock.importexport_amt,
			"revision" = stock.city_revision,
			"accept_enabled" = stock.accept_enabled,
			"withdraw_disabled" = stock.withdraw_disabled,
			"import_units" = stock.importexport_amt,
			"import_price" = stock.quote_city_import(stock.importexport_amt) || 0,
			"export_price" = stock.quote_city_export(stock.importexport_amt) || 0,
			"demand" = stock.demand2word(),
			"auto_eligible" = stock.auto_eligible,
			"auto_enabled" = stock.auto_enabled,
			"auto_floor" = stock.auto_floor,
			"auto_batch" = stock.auto_batch,
			"auto_quantity" = next_auto_quantity,
			"auto_price" = stock.quote_city_import(next_auto_quantity, automatic = TRUE) || 0,
		))
	for(var/datum/stock/import/stock in SStreasury.stockpile_datums)
		import_rows += list(list(
			"id" = stock.city_trade_id,
			"name" = stock.name,
			"desc" = stock.desc,
			"import_units" = stock.importexport_amt,
			"import_price" = stock.get_import_price(),
			"pending" = SStreasury.city_special_orders?[stock.city_trade_id] ? 1 : 0,
		))
	for(var/datum/stock/bounty/stock in SStreasury.stockpile_datums)
		bounty_rows += list(list(
			"id" = stock.city_trade_id,
			"name" = stock.name,
			"desc" = stock.desc,
			"payout" = stock.payout_price,
			"percent" = stock.percent_bounty,
			"collected" = stock.collected_count,
		))
	data["treasury"] = SStreasury.treasury_value
	data["tax"] = SStreasury.tax_value * 100
	data["queens_tax"] = SStreasury.queens_tax * 100
	data["city_rows"] = city_rows
	data["city_categories"] = rmh_city_category_labels()
	data["special_imports"] = import_rows
	data["city_bounties"] = bounty_rows
	data["auto_import"] = list(
		"enabled" = SStreasury.city_auto_import_enabled,
		"reserve" = SStreasury.city_auto_import_reserve,
		"cap" = SStreasury.city_auto_import_cap,
		"spent" = SStreasury.city_auto_import_spent,
		"history" = SStreasury.city_auto_import_history ? SStreasury.city_auto_import_history : list(),
	)
	return data

/obj/structure/fake_machine/steward/proc/can_manage_city_trade(mob/user)
	return can_use_steward_trade(user)

/// Returns null for an action that is not city trade, FALSE once a change has been pushed
/// to every trade window, and TRUE when this window still needs its own push.
/obj/structure/fake_machine/steward/proc/handle_city_trade_action(action, list/params, mob/user)
	switch(action)
		if("set_stock_config", "import_batch", "export_batch", "set_auto_import", "set_bounty", "cancel_special_import")
			if(!SStreasury.city_virtual_enabled || !can_manage_city_trade(user))
				return TRUE
		else
			return null
	var/succeeded = FALSE
	var/datum/stock/stock = SStreasury.find_city_trade_stock(params["id"])
	var/datum/stock/stockpile/city_stock = stock
	var/datum/stock/import/special_order = stock
	var/datum/stock/bounty/bounty = stock
	var/price = params["price"]
	var/quantity = params["quantity"]
	switch(action)
		if("set_stock_config")
			if(istype(city_stock))
				succeeded = city_stock.update_city_settings(params["field"], params["value"], params["quality_key"])
		if("set_auto_import")
			if(istype(city_stock))
				succeeded = city_stock.update_auto_order_settings(params["field"], params["value"])
			else if(isnull(params["id"]))
				succeeded = SStreasury.update_auto_order_settings(params["field"], params["value"])
		if("import_batch")
			if(istype(city_stock) && params["revision"] == city_stock.city_revision)
				succeeded = city_stock.import_city_units(quantity, price)
			else if(istype(special_order))
				succeeded = SStreasury.queue_city_special_order(special_order, quantity, price)
		if("export_batch")
			if(istype(city_stock) && params["revision"] == city_stock.city_revision)
				succeeded = city_stock.export_city_batch(quantity, price)
		if("cancel_special_import")
			if(istype(special_order))
				succeeded = SStreasury.cancel_city_special_order(special_order.city_trade_id)
		if("set_bounty")
			if(istype(bounty) && rmh_city_integer(params["payout"], bounty.percent_bounty ? 1 : 0, bounty.percent_bounty ? 99 : 999))
				bounty.payout_price = params["payout"]
				succeeded = TRUE
	if(succeeded)
		SStreasury.refresh_city_trade_uis()
		return FALSE
	say("No change made. Check the current quote, stock, Treasury, or settings.")
	return TRUE

/datum/stock/stockpile/proc/update_city_settings(field, value, quality_key)
	if(city_stock_busy)
		return FALSE
	if(field == "limit")
		return set_city_limit(value)
	if(field == "quality_limit")
		return set_quality_limit(quality_key, value)
	if(!rmh_city_integer(value, 0, 999))
		return FALSE
	switch(field)
		if("payout")
			payout_price = value
		if("price")
			withdraw_price = value
		if("accept_enabled")
			accept_enabled = !!value
		if("withdraw_disabled")
			withdraw_disabled = !!value
		else
			return FALSE
	city_revision++
	return TRUE

/datum/stock/stockpile/proc/update_auto_order_settings(field, value)
	if(!auto_eligible || !rmh_city_integer(value, 0, city_limit))
		return FALSE
	switch(field)
		if("enabled")
			auto_enabled = !!value
		if("floor")
			auto_floor = value
		if("batch")
			if(!rmh_city_integer(value, 1, importexport_amt))
				return FALSE
			auto_batch = value
		else
			return FALSE
	return TRUE

/datum/controller/subsystem/treasury/proc/update_auto_order_settings(field, value)
	if(!rmh_city_integer(value, 0, CITY_IMPORT_FUNDS_LIMIT))
		return FALSE
	switch(field)
		if("enabled")
			city_auto_import_enabled = !!value
		if("reserve")
			city_auto_import_reserve = value
		if("cap")
			city_auto_import_cap = value
		else
			return FALSE
	return TRUE

#undef CITY_AUTO_IMPORT_HISTORY
#undef CITY_IMPORT_FUNDS_LIMIT
