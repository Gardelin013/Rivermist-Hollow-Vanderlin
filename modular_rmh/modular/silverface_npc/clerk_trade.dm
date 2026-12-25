/mob/living/simple_animal/silverface_merchant/proc/get_customer_cash(mob/user)
	if(!user)
		return 0
	var/amt = customer_cash[REF(user)]
	return isnum(amt) ? max(0, floor(amt)) : 0

/mob/living/simple_animal/silverface_merchant/proc/can_hand_over(mob/buyer)
	return ishuman(buyer) && !QDELETED(buyer) && !buyer.stat && isturf(buyer.loc) && loc == counter_turf && z == buyer.z && get_dist(src, buyer) <= 2 && (src in dview(2, buyer.loc))

/// Unlike put_in_hands(), failed attempts must leave the item where it was.
/mob/living/simple_animal/silverface_merchant/proc/try_clerk_handover(mob/living/carbon/human/buyer, obj/item/item)
	if(QDELETED(item) || item.anchored || (item.item_flags & (ABSTRACT | DROPDEL)) || HAS_TRAIT(item, TRAIT_NODROP))
		return FALSE
	var/datum/component/two_handed/grip = item.GetComponent(/datum/component/two_handed)
	if(grip?.require_twohands && (buyer.usable_hands < 2 || buyer.get_active_held_item() || buyer.get_inactive_held_item()))
		return FALSE
	return buyer.put_in_active_hand(item) || (!QDELETED(item) && buyer.put_in_inactive_hand(item))

/// Hand over only goods from this sale, never anything already on the counter.
/// With two hands free, leave room for one purchase alongside the largest coin stack.
/mob/living/simple_animal/silverface_merchant/proc/dispense_coins_to_hands_or_counter(amount, mob/user, list/purchases = null)
	var/turf/counter = get_counter_turf(user)
	if(!counter || counter.density)
		return FALSE
	var/list/coins = amount > 0 ? rmh_trade_prepare_coins(amount) : null
	var/can_hand = can_hand_over(user)
	if(can_hand)
		if(length(coins))
			try_clerk_handover(user, coins[1])
		for(var/obj/item/good in purchases)
			if(user.get_active_held_item() && user.get_inactive_held_item())
				break
			if(!QDELETED(good) && good.loc == counter)
				try_clerk_handover(user, good)
	for(var/obj/item/coin/stack as anything in coins)
		if(QDELETED(stack) || (can_hand && stack.loc == user))
			continue
		if(can_hand && stack != coins[1] && try_clerk_handover(user, stack))
			continue
		if(!QDELETED(stack))
			stack.forceMove(counter)
	if(user)
		for(var/obj/item/good in purchases)
			if(QDELETED(good) || good.loc != counter)
				continue
			goods_awaiting[WEAKREF(good)] = WEAKREF(user)
			RegisterSignal(good, COMSIG_MOVABLE_MOVED, PROC_REF(on_awaited_goods_moved), override = TRUE)
	if(length(coins))
		playsound(counter, 'sound/misc/coindispense.ogg', 100, FALSE, -1)
	return !amount || length(coins)

/// A closed window does not cash out a SILVERFACE balance. Remove the key on
/// customer deletion so a later mob can never inherit a recycled REF.
/mob/living/simple_animal/silverface_merchant/proc/set_customer_cash(mob/customer, amount)
	var/key = REF(customer)
	if(amount > 0)
		if(!customer_cash[key])
			RegisterSignal(customer, COMSIG_PARENT_QDELETING, PROC_REF(on_cash_owner_deleted))
		customer_cash[key] = amount
	else
		UnregisterSignal(customer, COMSIG_PARENT_QDELETING)
		customer_cash -= key

/mob/living/simple_animal/silverface_merchant/proc/on_cash_owner_deleted(mob/customer)
	SIGNAL_HANDLER
	var/key = REF(customer)
	var/amount = customer_cash[key]
	customer_cash -= key
	if(amount > 0)
		rmh_trade_dispense_coins(amount, get_turf(customer) || get_counter_turf())

/// Manual withdrawals are available before a sale without closing the shop, and from a clerk met on a break.
/mob/living/simple_animal/silverface_merchant/proc/return_customer_cash(mob/customer, silent = FALSE)
	if(QDELETED(customer) || trade_in_progress())
		return 0
	var/amount = get_customer_cash(customer)
	if(amount <= 0)
		return 0
	if(duty_state != SILVERFACE_DUTY_COUNTER)
		if(IS_DEAD_OR_INCAP(customer) || !isturf(customer.loc) || customer.z != z || get_dist(src, customer) > 2 || !(src in dview(2, customer.loc)))
			return 0
		set_customer_cash(customer, 0)
		if(!rmh_trade_dispense_coins(amount, customer.loc))
			set_customer_cash(customer, amount)
			return 0
		to_chat(customer, span_notice("[src] returns the [amount] amna I left at the counter."))
		return amount
	if(!attend_counter(customer))
		return 0
	if(!can_hand_over(customer))
		if(!silent)
			set_reaction(customer, "greeting", custom_en = "Step up to collect your coins.", custom_ru = "Подойдите к прилавку за монетами.")
		return 0
	set_customer_cash(customer, 0)
	if(!dispense_coins_to_hands_or_counter(amount, customer))
		set_customer_cash(customer, get_customer_cash(customer) + amount)
		return 0
	if(!silent)
		set_reaction(customer, "greeting", custom_en = "Here's your [amount] amna.", custom_ru = "Держите ваши монеты. Возвращено [amount] амнов.")
	return amount

/// Before leaving the counter, settle with everyone close enough to take their coins.
/mob/living/simple_animal/silverface_merchant/proc/return_nearby_cash()
	if(duty_state == SILVERFACE_DUTY_COUNTER && loc != counter_turf)
		return
	for(var/key in customer_cash.Copy())
		return_customer_cash(locate(key), silent = TRUE)

/// Only removing the clerk ends all accounts. Breaks and sleep leave the absent customers' coins intact.
/mob/living/simple_animal/silverface_merchant/proc/return_all_customer_cash()
	for(var/key in customer_cash)
		var/mob/customer = locate(key)
		var/amount = customer_cash[key]
		if(customer)
			UnregisterSignal(customer, COMSIG_PARENT_QDELETING)
		if(amount > 0)
			rmh_trade_dispense_coins(amount, get_turf(customer) || get_counter_turf())
	customer_cash.Cut()

/mob/living/simple_animal/silverface_merchant/proc/pack_in_stock(datum/supply_pack/P)
	if(!sell_imports || QDELETED(P))
		return FALSE
	if(P.hidden || P.contraband || !P.unlocked || (P.special && !P.special_enabled))
		return FALSE
	return ((P.group || "Misc") in enabled_cats)

/mob/living/simple_animal/silverface_merchant/proc/get_resale_tax_rate(datum/rmh_trade_warehouse/warehouse)
	if(!warehouse)
		warehouse = get_merchant_warehouse()
	return warehouse ? warehouse.resale_tax_rate : 0

/mob/living/simple_animal/silverface_merchant/proc/get_pack_quote(datum/supply_pack/pack, resale_rate, haggle_mod_pct = 0)
	var/service_margin = round(pack.cost * (markup_pct / 100))
	var/import_tax = round(SStreasury.tax_value * pack.cost)
	var/resale_tax = round(pack.cost * (resale_rate / 100))
	var/base_total = pack.cost + service_margin + import_tax + resale_tax
	var/full_price = apply_haggle_price(base_total, haggle_mod_pct)
	var/effective_margin = max(0, full_price - pack.cost - import_tax - resale_tax)
	return list(
		"price" = full_price,
		"base_total" = base_total,
		"base_cost" = pack.cost,
		"service_margin" = effective_margin,
		"price_tariff" = import_tax,
		"price_resale" = resale_tax,
		"price_revision" = "[SSmerchant.trade_market_epoch]:[pack.cost]:[markup_pct]:[import_tax]:[resale_rate]:[haggle_mod_pct]",
	)

/// One shared ordering per market. Cache type paths and display categories only,
/// never datums, individual quotes, visibility, or account balances.
/mob/living/simple_animal/silverface_merchant/proc/import_index(list/packs)
	var/static/list/index = list()
	var/static/market_epoch
	if(!length(packs))
		return list()
	if(market_epoch == SSmerchant.trade_market_epoch && length(packs) == length(index) && !length(index - packs))
		return index
	market_epoch = SSmerchant.trade_market_epoch
	var/list/types = list()
	for(var/pack_type in packs)
		types += pack_type
	index = sortList(types)
	return index

/mob/living/simple_animal/silverface_merchant/proc/get_trade_catalog(can_read, customer_budget, datum/rmh_trade_warehouse/warehouse, mob/customer = null, haggle_mod = null)
	var/list/categories = list()
	var/list/rows = list()
	var/list/displayed_categories = list()
	var/resale_rate = get_resale_tax_rate(warehouse)
	if(isnull(haggle_mod))
		haggle_mod = get_price_mod_pct(customer)
	var/serving = duty_state == SILVERFACE_DUTY_COUNTER && loc == counter_turf && !trade_in_progress()

	if(sell_imports)
		for(var/cat in enabled_cats)
			displayed_categories |= rmh_trade_display_pack_category(cat)
		var/list/packs = SSmerchant.active_faction?.faction_supply_packs
		var/list/index = import_index(packs)
		for(var/pack_type in index)
			var/datum/supply_pack/pack = packs[pack_type]
			if(!pack_in_stock(pack))
				continue
			var/list/display = index[pack_type]
			if(!display || display["group"] != pack.group)
				var/source_category = pack.group || "Misc"
				var/equipment = rmh_trade_pack_equipment_group(pack.contains) || rmh_trade_default_equipment_group(source_category)
				display = list(
					"group" = pack.group,
					"equipment" = equipment,
					"category" = rmh_trade_display_pack_category(source_category, equipment),
				)
				index[pack_type] = display
			var/pack_category = display["category"]
			displayed_categories |= pack_category
			var/list/quote = get_pack_quote(pack, resale_rate, haggle_mod)
			var/full_price = quote["price"]
			var/list/row = list(
				"id" = "merchant_import:[REF(pack)]",
				"source_kind" = "merchant_import",
				"category_id" = "pack:[pack_category]",
				"name" = can_read ? pack.name : stars(pack.name),
				"qty" = length(pack.contains),
				"price" = full_price,
				"price_tariff" = quote["price_tariff"],
				"price_resale" = quote["price_resale"],
				"price_revision" = quote["price_revision"],
				"can_buy" = serving && (customer_budget >= full_price) && (full_price > 0),
			)
			if(can_read)
				rmh_trade_apply_equipment_subcategory(row, display["equipment"])
			rows += list(row)

	for(var/category in displayed_categories)
		categories += list(list(
			"id" = "pack:[category]",
			"name" = can_read ? category : stars(category),
			"kind" = "builtin",
			"order" = length(categories),
		))

	if(warehouse)
		for(var/list/category as anything in warehouse.public_categories(can_read))
			category["kind"] = "custom"
			category["order"] = length(categories)
			categories += list(category)
		for(var/list/row as anything in warehouse.public_rows(can_read))
			var/base_price = row["price"]
			var/price = apply_haggle_price(base_price, haggle_mod)
			var/resale_tax = round(price * (resale_rate / 100))
			row["source_kind"] = "merchant_physical"
			row["price"] = price
			row["price_resale"] = resale_tax
			row["price_revision"] = row["revision"]
			row["can_buy"] = serving && (customer_budget >= price)
			rows += list(row)

	return list("categories" = categories, "rows" = rows, "resale_tax_rate" = resale_rate)

/// Shared atomic helper that stages, delivers, taxes, and logs a single import pack sale.
/// Returns TRUE on successful delivery, FALSE if nothing was changed.
/mob/living/simple_animal/silverface_merchant/proc/deliver_import_unit(datum/supply_pack/pack, datum/world_faction/faction, turf/destination, list/quote, mob/living/carbon/human/buyer, buyer_name, list/purchases)
	if(!istype(pack) || !faction || !destination || destination.density || !length(pack.contains))
		return FALSE
	var/obj/effect/abstract/rmh_trade_staging/staging
	var/list/prepared = list()
	var/delivered = FALSE
	try
		staging = new(destination)
		if(!QDELETED(staging) && rmh_trade_prepare_import_pack(pack, faction, staging, prepared) && faction.faction_supply_packs[pack.type] == pack && pack_in_stock(pack))
			delivered = rmh_trade_deliver_prepared(prepared, destination)
	catch(var/exception/error)
		stack_trace("Silverface NPC import delivery failed: [error]")
	if(!delivered)
		QDEL_LIST(prepared)
	qdel(staging)
	if(!delivered)
		return FALSE

	var/price = quote["price"]
	var/import_tax = quote["price_tariff"]
	var/resale_tax = quote["price_resale"]
	var/margin = quote["service_margin"]
	record_round_statistic(STATS_SILVERFACE_VALUE_SPENT, price)
	if(import_tax)
		SStreasury.give_money_treasury(import_tax, "guild clerk import tax")
		if(buyer)
			record_featured_stat(FEATURED_STATS_TAX_PAYERS, buyer, import_tax)
		record_round_statistic(STATS_TAXES_COLLECTED, import_tax)
	if(resale_tax)
		SStreasury.give_money_treasury(resale_tax, "guild clerk resale tax")
	if(margin > 0)
		shift_earnings = min(SILVERFACE_MAX_SHIFT_EARNINGS, shift_earnings + margin)
	sales_count++
	total_gross_sales += price
	record_shift_sale(buyer_name || buyer?.real_name, pack.name, price)
	faction.apply_purchase_demand_pressure(pack, 1)
	faction.handle_supply_purchase(pack)
	purchases += prepared
	return TRUE

/// Shared atomic helper that delivers, taxes, and logs a single local warehouse listing sale.
/// Returns TRUE on successful delivery, FALSE if the listing is unavailable or changed.
/mob/living/simple_animal/silverface_merchant/proc/deliver_warehouse_unit(datum/rmh_trade_warehouse/warehouse, listing_id, revision, base_listing_price, effective_price, resale_rate, turf/destination, mob/living/carbon/human/buyer, buyer_name, list/purchases)
	if(!warehouse || !destination)
		return FALSE
	var/datum/rmh_trade_listing/listing = warehouse.listings[listing_id]
	var/item_name = listing ? listing.display_name : "Warehouse item"
	var/obj/item/sold_item = warehouse.take_listing(listing_id, revision, base_listing_price, destination)
	if(!sold_item)
		return FALSE
	purchases += sold_item
	var/resale_tax = round(effective_price * (resale_rate / 100))
	var/earnings_delta = max(0, effective_price - resale_tax)
	shift_earnings = min(SILVERFACE_MAX_SHIFT_EARNINGS, shift_earnings + earnings_delta)
	sales_count++
	total_gross_sales += effective_price
	record_shift_sale(buyer_name || buyer?.real_name, item_name, effective_price)
	if(resale_tax)
		SStreasury.give_money_treasury(resale_tax, "guild clerk local resale tax")
	SStreasury.record_financial_transaction(list(
		"transaction_type" = "guild_npc_warehouse_sale",
		"source" = warehouse.id,
		"amount" = effective_price,
		"resale_tax" = resale_tax,
		"shift_earnings_added" = earnings_delta,
		"listing_id" = listing_id,
		"buyer" = buyer?.ckey,
		"status" = "completed",
	))
	return TRUE

// ----------------------------------------------------------------------------
// SHOPPING CART CHECKOUT & STOCKROOM FETCHING
// The clerk holds payment and change while collecting an order. Commit each
// pack to the counter before handing over the goods and settling any refund.
// ----------------------------------------------------------------------------
/mob/living/simple_animal/silverface_merchant/proc/start_cart_order(mob/living/carbon/human/customer, list/raw_items)
	if(!istype(customer) || sale_in_progress)
		return list("ok" = FALSE, "error" = "busy")
	if(trade_in_progress() || (duty_state == SILVERFACE_DUTY_COUNTER && !attend_counter(customer)))
		set_reaction(customer, "order_busy", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "busy")
	if(duty_state != SILVERFACE_DUTY_COUNTER)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "off_duty")
	if(!islist(raw_items) || !length(raw_items) || length(raw_items) > SILVERFACE_MAX_CART_LINES)
		return list("ok" = FALSE, "error" = "invalid_cart")

	var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()
	var/resale_rate = get_resale_tax_rate(warehouse)
	var/haggle_mod = get_price_mod_pct(customer)
	var/list/validated_lines = list()
	var/list/warehouse_qty_by_id = list()
	var/total_cost = 0
	var/total_qty = 0

	for(var/list/entry as anything in raw_items)
		if(!islist(entry))
			return list("ok" = FALSE, "error" = "invalid_cart")
		var/row_id = entry["row_id"]
		if(!istext(row_id) || length(row_id) > 80)
			return list("ok" = FALSE, "error" = "invalid_cart")
		var/qty = guild_ui_number(entry["qty"])
		if(!isnum(qty) || qty < 1 || floor(qty) != qty)
			return list("ok" = FALSE, "error" = "invalid_cart")
		total_qty += qty
		if(total_qty > SILVERFACE_MAX_CART_QTY)
			return list("ok" = FALSE, "error" = "too_many_items")

		var/expected_price = guild_ui_number(entry["expected_price"])
		var/expected_revision = entry["expected_revision"]

		if(findtext(row_id, "merchant_import:") == 1)
			var/datum/supply_pack/pack = rmh_trade_import_pack(row_id)
			if(!pack || !pack_in_stock(pack))
				to_chat(customer, span_warning("One of the items in your cart is no longer available."))
				return list("ok" = FALSE, "error" = "unavailable")
			var/list/quote = get_pack_quote(pack, resale_rate, haggle_mod)
			var/unit_price = quote["price"]
			if(unit_price <= 0 || unit_price != expected_price || quote["price_revision"] != expected_revision)
				to_chat(customer, span_warning("Prices changed while you were browsing. Review your cart and try again."))
				return list("ok" = FALSE, "error" = "price_changed")
			total_cost += unit_price * qty
			validated_lines += list(list(
				"kind" = "import",
				"row_id" = row_id,
				"name" = pack.name,
				"qty" = qty,
				"unit_price" = unit_price,
				"quote" = quote,
			))
		else
			if(!warehouse)
				return list("ok" = FALSE, "error" = "unavailable")
			var/datum/rmh_trade_listing/listing = warehouse.listings[row_id]
			var/parsed_rev = guild_ui_number(expected_revision)
			var/effective_price = listing ? apply_haggle_price(listing.price, haggle_mod) : 0
			if(!listing || listing.state != "published" || listing.revision != parsed_rev || effective_price != expected_price)
				to_chat(customer, span_warning("A local warehouse item in your cart changed or sold out."))
				return list("ok" = FALSE, "error" = "price_changed")
			var/used = (warehouse_qty_by_id[row_id] || 0) + qty
			if(used > length(listing.item_refs))
				to_chat(customer, span_warning("Not enough units of [listing.display_name] left in the warehouse."))
				return list("ok" = FALSE, "error" = "unavailable")
			warehouse_qty_by_id[row_id] = used
			total_cost += effective_price * qty
			validated_lines += list(list(
				"kind" = "warehouse",
				"row_id" = row_id,
				"name" = listing.display_name,
				"qty" = qty,
				"unit_price" = effective_price,
				"base_price" = listing.price,
				"revision" = parsed_rev,
			))

	var/available = get_customer_cash(customer)
	if(total_cost <= 0 || available < total_cost)
		set_reaction(customer, "no_cash", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "insufficient_cash")

	// The order owns its change until delivery or cancellation, even after UI close.
	set_customer_cash(customer, 0)

	// Larger orders visit two stockroom stops when available.
	var/stop_count = (total_qty >= 4 || length(validated_lines) >= 3) ? 2 : 1
	var/list/storages = find_shop_storages(stop_count)
	var/list/stop_refs = list()
	for(var/atom/S as anything in storages)
		stop_refs += WEAKREF(S)

	active_order = list(
		"buyer_ref" = WEAKREF(customer),
		"buyer_name" = customer.real_name,
		"items" = validated_lines,
		"total_cost" = total_cost,
		"change" = available - total_cost,
		"resale_rate" = resale_rate,
		"total_qty" = total_qty,
		"stops" = stop_refs,
		"current_stop_ref" = null,
		"phase" = length(stop_refs) ? "to_storage" : "to_counter",
		"rummage_until" = 0,
	)
	if(length(stop_refs))
		set_trip_deadline(active_order)
	stop_pathing()
	duty_state = SILVERFACE_DUTY_FETCHING
	set_reaction(customer, "order_accepted", speak_in_world = TRUE)
	SStgui.close_user_uis(customer, src)
	SStgui.update_uis(src)
	tick_fetching_order()
	return list("ok" = TRUE, "total_cost" = total_cost, "total_qty" = total_qty)

/// SSmobs can suspend Life outside town. One cancellable timer per trip leg
/// guarantees a blocked order is settled even when the last customer leaves.
/mob/living/simple_animal/silverface_merchant/proc/set_trip_deadline(list/order)
	if(trip_deadline_timer)
		deltimer(trip_deadline_timer)
	var/duration = 30 SECONDS
	order["travel_deadline"] = world.time + duration
	trip_deadline_timer = addtimer(CALLBACK(src, PROC_REF(on_trip_deadline), order, order["travel_deadline"]), duration, TIMER_STOPPABLE)

/mob/living/simple_animal/silverface_merchant/proc/on_trip_deadline(list/order, deadline)
	if((order != active_order && order != active_buyback) || order["travel_deadline"] != deadline)
		return
	trip_deadline_timer = null
	if(order == active_order)
		tick_fetching_order(order)
	else
		tick_buyback_order(order)

/// Storage and counter legs both have a deadline even if the clerk keeps
/// finding partial routes. A blocked step alone gets a few chances to clear.
/mob/living/simple_animal/silverface_merchant/proc/walk_order_route(list/order, turf/goal, min_dist = 0)
	if(world.time >= order["travel_deadline"] || path_failures >= SILVERFACE_MAX_PATH_FAILURES)
		return FALSE
	return start_path_to(goal, min_dist)

/mob/living/simple_animal/silverface_merchant/proc/return_from_stockroom(list/order)
	stop_pathing()
	order["phase"] = "to_counter"
	if(counter_turf && loc != counter_turf)
		set_trip_deadline(order)
		if(order == active_order)
			SStgui.update_uis(src)
	tick_order_return(order)

/mob/living/simple_animal/silverface_merchant/proc/tick_order_return(list/order)
	if(counter_turf && loc != counter_turf && walk_order_route(order, counter_turf))
		return
	if(order == active_buyback)
		// Items already handed over to the warehouse must be paid for even if the way back closes.
		finish_buyback_order()
	else if(!counter_turf || loc != counter_turf)
		cancel_active_order()
	else
		finish_active_order()

/// Shared exit for delivery, payout and cancellation. Never warp through a blocked return route.
/mob/living/simple_animal/silverface_merchant/proc/end_stockroom_trip(refresh_ui = TRUE)
	if(trip_deadline_timer)
		deltimer(trip_deadline_timer)
		trip_deadline_timer = null
	stop_pathing()
	set_carrying_parcel(FALSE)
	if(QDELETED(src))
		return
	if(sleep_after_trade)
		send_to_sleep()
		return
	if(counter_turf && loc != counter_turf)
		call_to_counter()
		return
	duty_state = SILVERFACE_DUTY_COUNTER
	setDir(counter_dir)
	next_counter_stroll_time = world.time + 12 SECONDS
	if(refresh_ui)
		SStgui.update_uis(src)

/mob/living/simple_animal/silverface_merchant/proc/tick_fetching_order(list/expected_order)
	if(!active_order || (expected_order && expected_order != active_order) || sale_in_progress)
		return
	var/phase = active_order["phase"]
	if(phase == "to_counter")
		tick_order_return(active_order)
		return

	var/list/stops = active_order["stops"]
	var/datum/weakref/current_stop_ref = active_order["current_stop_ref"]
	var/atom/target_storage = current_stop_ref?.resolve()
	if(phase == "rummaging")
		if(world.time < active_order["rummage_until"])
			return
		if(is_shop_storage(target_storage))
			playsound(target_storage, 'sound/misc/cupboard_close.ogg', 75, TRUE, -1)
		target_storage = null
		active_order["current_stop_ref"] = null
		active_order["phase"] = "to_storage"
		set_carrying_parcel(TRUE)
		if(length(stops))
			set_trip_deadline(active_order)

	while(!is_shop_storage(target_storage) && length(stops))
		stop_pathing()
		var/datum/weakref/next_storage = stops[1]
		stops.Cut(1, 2)
		target_storage = next_storage?.resolve()
		active_order["current_stop_ref"] = next_storage
	if(!is_shop_storage(target_storage))
		return_from_stockroom(active_order)
		return

	// Catalog stock is validated again at delivery. A missing prop does not
	// invalidate a paid order or prevent the clerk from returning to the post.
	if(!at_destination(get_turf(target_storage), 1))
		if(!walk_order_route(active_order, get_turf(target_storage), 1))
			return_from_stockroom(active_order)
		else if(phase == "rummaging")
			SStgui.update_uis(src)
		return

	stop_pathing()
	face_atom(target_storage)
	playsound(target_storage, 'sound/misc/cupboard_open.ogg', 75, TRUE, -1)
	say_line("rummaging", 2)
	active_order["phase"] = "rummaging"
	active_order["rummage_until"] = world.time + 2.2 SECONDS
	SStgui.update_uis(src)
	addtimer(CALLBACK(src, PROC_REF(tick_fetching_order), active_order), 2.3 SECONDS)

/mob/living/simple_animal/silverface_merchant/proc/finish_active_order()
	if(!islist(active_order) || active_order["phase"] != "to_counter" || sale_in_progress || !counter_turf || loc != counter_turf)
		return FALSE
	var/list/order = active_order
	active_order = null
	stop_pathing()
	setDir(counter_dir)
	var/datum/weakref/buyer_ref = order["buyer_ref"]
	var/mob/living/carbon/human/buyer = buyer_ref?.resolve()
	var/buyer_name = order["buyer_name"]
	var/turf/drop = get_counter_turf(buyer)
	if(!drop || drop.density)
		drop = get_turf(buyer) || get_turf(src)

	var/refund_total = order["change"] || 0
	var/list/purchases = list()
	var/delivered_units = 0
	var/list/warehouse_revisions = list()
	var/datum/world_faction/faction = SSmerchant.active_faction
	var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()
	var/resale_rate = order["resale_rate"]

	sale_in_progress = TRUE
	for(var/list/line as anything in order["items"])
		var/kind = line["kind"]
		var/row_id = line["row_id"]
		var/qty = line["qty"]
		var/unit_price = line["unit_price"]
		var/rev = line["revision"]

		if(kind == "import")
			var/datum/supply_pack/pack = rmh_trade_import_pack(row_id)
			// Demand changes after each unit. Account for the price already paid.
			var/list/quote = line["quote"]
			for(var/i in 1 to qty)
				if(!pack || !pack_in_stock(pack))
					refund_total += unit_price
					continue
				if(!deliver_import_unit(pack, faction, drop, quote, buyer, buyer_name, purchases))
					refund_total += unit_price
					continue
				delivered_units++
		else if(kind == "warehouse")
			var/base_listing_price = line["base_price"] || unit_price
			for(var/i in 1 to qty)
				// Only advance the quoted revision after our own successful withdrawal.
				var/cur_rev = warehouse_revisions[row_id] || rev
				if(!deliver_warehouse_unit(warehouse, row_id, cur_rev, base_listing_price, unit_price, resale_rate, drop, buyer, buyer_name, purchases))
					refund_total += unit_price * (qty - i + 1)
					break
				warehouse_revisions[row_id] = cur_rev + 1
				delivered_units++
	settle_order_cash(buyer, refund_total, purchases)
	sale_in_progress = FALSE

	if(delivered_units > 0)
		playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
		set_reaction(null, "order_delivered", speak_in_world = TRUE)

	// The global refresh already updates this clerk. Publish only the final state.
	end_stockroom_trip(refresh_ui = FALSE)
	if(warehouse)
		warehouse.queue_refresh()
	SSmerchant.refresh_ledger_uis()
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/settle_order_cash(mob/buyer, amount, list/purchases = null)
	if(!dispense_coins_to_hands_or_counter(amount, buyer, purchases) && amount > 0 && !QDELETED(buyer))
		set_customer_cash(buyer, get_customer_cash(buyer) + amount)

/mob/living/simple_animal/silverface_merchant/proc/cancel_active_order(silent = FALSE)
	if(!islist(active_order))
		return FALSE
	var/list/order = active_order
	active_order = null
	set_carrying_parcel(FALSE)
	var/refund = order["total_cost"] + (order["change"] || 0)
	var/datum/weakref/buyer_ref = order["buyer_ref"]
	var/mob/living/carbon/human/buyer = buyer_ref?.resolve()
	settle_order_cash(buyer, refund)
	if(!silent && buyer)
		to_chat(buyer, span_warning("[name] cancelled your pending order and refunded [refund] amna."))
	end_stockroom_trip()
	return TRUE

// ----------------------------------------------------------------------------
// SHIFT EARNINGS PAYOUT (HEAVY TREASURY TAX)
// ----------------------------------------------------------------------------
/mob/living/simple_animal/silverface_merchant/proc/collect_shift_earnings(mob/living/carbon/human/merchant)
	if(!is_proprietor(merchant))
		return list("ok" = FALSE, "error" = "not_proprietor")
	if(shift_earnings <= 0)
		set_reaction(merchant, "payout_empty", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "empty")

	var/gross = shift_earnings
	var/tax = round(gross * (shift_treasury_tax_pct / 100))
	var/net = max(0, gross - tax)
	var/turf/drop = get_turf(merchant) || get_counter_turf(merchant)
	if(!drop || drop.density)
		return list("ok" = FALSE, "error" = "no_turf")

	shift_earnings = 0
	if(net > 0 && !rmh_trade_dispense_coins(net, drop))
		shift_earnings += gross
		return list("ok" = FALSE, "error" = "dispense_failed")

	if(tax > 0)
		SStreasury.give_money_treasury(tax, "Silverface clerk shift treasury tax ([name])")
		record_featured_stat(FEATURED_STATS_TAX_PAYERS, merchant, tax)
		record_round_statistic(STATS_TAXES_COLLECTED, tax)

	total_paid_to_merchant += net
	total_tax_to_treasury += tax
	SStreasury.record_financial_transaction(list(
		"transaction_type" = "silverface_npc_shift_payout",
		"source" = name,
		"amount" = gross,
		"treasury_tax" = tax,
		"merchant_net" = net,
		"collector" = merchant.ckey,
		"status" = "completed",
	))
	playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
	set_reaction(merchant, "payout", speak_in_world = TRUE)
	to_chat(merchant, span_notice("[name] hands over [net] amna from shift earnings ([tax] amna - [shift_treasury_tax_pct]% - paid directly to the City Treasury)."))
	return list("ok" = TRUE, "gross" = gross, "tax" = tax, "net" = net)
