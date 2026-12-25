// ============================================================================
// GUILD CLERK: BUYBACK FROM COUNTER TABLE
// Appraises items laid on the counter table using the clerk's personality,
// picks them up (parcel overlay), carries them via A* to a shippingcrate or
// GOLDFACE, stows them, returns, and hands the coin payout into the seller's hands.
// The price comes out of the shift earnings, so goods taken back out of storage
// and sold again only move the shop's own coin.
// ============================================================================

#define SILVERFACE_DUTY_BUYBACK "buyback"
#define SILVERFACE_MAX_BUYBACK_ITEMS 10
#define SILVERFACE_BUYBACK_CUTOFF 2

/// Use the price of a single-instrument supply pack, before market fluctuations.
/// Unlisted instruments use the cheapest standard instrument (the flute).
/datum/clerk_personality/proc/instrument_base_value(obj/item/instrument/instrument)
	if(instrument.not_held)
		return 0
	var/static/list/prices
	if(!prices)
		prices = list()
		for(var/pack_type in subtypesof(/datum/supply_pack/instruments))
			var/datum/supply_pack/pack = SSmerchant.supply_packs[pack_type]
			if(length(pack?.contains) == 1 && ispath(pack.contains[1], /obj/item/instrument))
				prices[pack.contains[1]] = initial(pack.cost)
	for(var/instrument_type in prices)
		if(istype(instrument, instrument_type))
			return prices[instrument_type]
	return prices[/obj/item/instrument/flute]

/// A zero value rejects the item, both at appraisal and when collecting an accepted quote.
/// Check the minimum guaranteed book price here so pickup never rerolls the offer.
/mob/living/simple_animal/silverface_merchant/proc/buyback_base_value(obj/item/I)
	if(!isitem(I) || QDELETED(I) || I.anchored)
		return 0
	if(I.item_flags & (ABSTRACT | DROPDEL))
		return 0
	if(HAS_TRAIT(I, TRAIT_NODROP))
		return 0
	if(istype(I, /obj/item/coin))
		return 0
	if(I.GetComponent(/datum/component/quest_object))
		return 0
	if(length(I.contents))
		return 0

	var/value = I.get_real_price()
	if(istype(I, /obj/item/book) && personality.book_flat_max)
		value = personality.book_flat_min
	else if(!value && personality.instrument_buyback_mult > 1 && istype(I, /obj/item/instrument))
		value = personality.instrument_base_value(I)
	return value > SILVERFACE_BUYBACK_CUTOFF ? value : 0

/// Goods set down for another customer are not the seller's to sell.
/mob/living/simple_animal/silverface_merchant/proc/awaits_other_customer(obj/item/good, mob/seller)
	var/datum/weakref/buyer_ref = good.weak_reference ? goods_awaiting[good.weak_reference] : null
	var/mob/buyer = buyer_ref?.resolve()
	return buyer && buyer != seller

/mob/living/simple_animal/silverface_merchant/proc/on_awaited_goods_moved(obj/item/good)
	SIGNAL_HANDLER
	goods_awaiting -= WEAKREF(good)
	UnregisterSignal(good, COMSIG_MOVABLE_MOVED)

/// What a payout takes from the shift earnings. The treasury tax applies here as well,
/// or the Merchant could empty the box untaxed by selling to their own clerk.
/mob/living/simple_animal/silverface_merchant/proc/get_buyback_cost(payout)
	return CEILING(payout * 100 / (100 - min(shift_treasury_tax_pct, 99)), 1)

/mob/living/simple_animal/silverface_merchant/proc/appraise_buyback_item(obj/item/I, mob/living/carbon/human/seller)
	var/base_value = buyback_base_value(I)
	if(!base_value)
		return 0
	if(istype(I, /obj/item/book) && personality.book_flat_max)
		return rand(base_value, personality.book_flat_max)

	var/mult = personality.get_item_mult(I)
	var/datum/job/role = seller?.mind?.assigned_role
	if(istype(role, /datum/job/towner) || istype(role, /datum/job/advclass/towner))
		mult *= personality.towner_buyback_mult
	else if(is_adventurer(role))
		mult *= personality.adventurer_buyback_mult
	return max(1, round(base_value * mult))

/mob/living/simple_animal/silverface_merchant/proc/get_table_buyback_quote(mob/living/carbon/human/seller)
	var/obj/structure/table/table = counter_table_ref?.resolve()
	var/turf/table_turf = get_counter_turf(seller)
	var/list/items = list()
	var/total = 0
	if(!table_turf || !is_counter_table(table) || table.loc != table_turf)
		return list("items" = items, "total" = 0)
	for(var/obj/item/I in table_turf)
		if(awaits_other_customer(I, seller))
			continue
		var/val = appraise_buyback_item(I, seller)
		if(val <= 0)
			continue
		items[I] = val
		total += val
		if(length(items) >= SILVERFACE_MAX_BUYBACK_ITEMS)
			break
	return list("items" = items, "total" = total)

/// Names a price for the goods on the counter and takes nothing until the seller agrees.
/mob/living/simple_animal/silverface_merchant/proc/offer_buyback(mob/living/carbon/human/seller)
	if(!istype(seller) || trade_in_progress() || !attend_counter(seller))
		return
	var/list/quote = get_table_buyback_quote(seller)
	if(buyback_refused(quote))
		return
	var/list/items = quote["items"]
	var/list/lines = list()
	for(var/obj/item/good as anything in items)
		lines += "[good.name] - [items[good]]"
	var/ru = get_preferred_ui_language(seller) == "ru"
	var/agree = ru ? "Продать" : "Sell"
	var/question = ru ? "Даю [quote["total"]] амнов за всё:" : "I'll pay [quote["total"]] amna for all of it:"
	if(tgui_alert(seller, "[question] [lines.Join(", ")].", name, list(agree, ru ? "Не сейчас" : "Not now"), 30 SECONDS) == agree && check_radial_menu(seller))
		start_buyback_order(seller, quote)

/// Explains aloud why there is nothing to buy, or why the shop cannot afford it.
/mob/living/simple_animal/silverface_merchant/proc/buyback_refused(list/quote)
	if(!length(quote["items"]) || quote["total"] <= 0)
		show_overhead_line("I only buy goods worth more than [SILVERFACE_BUYBACK_CUTOFF] amna apiece. Lay them on the counter and empty any bags.", "Беру вещи дороже [SILVERFACE_BUYBACK_CUTOFF] амнов за штуку. Выложите их на стол, а сумки сначала опустошите.")
		return "no_items"
	if(get_buyback_cost(quote["total"]) > shift_earnings)
		show_overhead_line("That's [quote["total"]] amna, more than I have in the box. Bring less, or come back later.", "Тут на [quote["total"]] амнов, столько в кассе нет. Принесите меньше или зайдите позже.")
		return "no_funds"

/mob/living/simple_animal/silverface_merchant/proc/start_buyback_order(mob/living/carbon/human/seller, list/quote = null)
	if(!istype(seller) || sale_in_progress)
		return list("ok" = FALSE, "error" = "busy")
	if(trade_in_progress() || !attend_counter(seller))
		set_reaction(seller, "order_busy", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "busy")

	if(!quote)
		quote = get_table_buyback_quote(seller)
	var/refusal = buyback_refused(quote)
	if(refusal)
		return list("ok" = FALSE, "error" = refusal)
	var/list/items = quote["items"]
	var/total_payout = quote["total"]

	// Secure a destination before taking anything from the table.
	var/list/storages = find_shop_storages(2)
	if(!length(storages))
		show_overhead_line("I have nowhere to store these goods.", "Мне некуда убрать этот товар.")
		return list("ok" = FALSE, "error" = "no_storage")
	var/atom/storage = storages[1]
	var/atom/alternate = length(storages) > 1 ? storages[2] : null
	stop_pathing()
	duty_state = SILVERFACE_DUTY_BUYBACK
	// Keep strong references while the goods are in transit, with their original quotes.
	var/list/carried = list()
	var/reserved = get_buyback_cost(total_payout)
	shift_earnings -= reserved
	active_buyback = list(
		"seller_ref" = WEAKREF(seller),
		"seller_name" = seller.real_name,
		"items" = carried,
		"payout" = 0,
		"reserved" = reserved,
		"storage_ref" = WEAKREF(storage),
		"alternate_ref" = alternate ? WEAKREF(alternate) : null,
		"phase" = "to_storage",
	)
	set_trip_deadline(active_buyback)
	for(var/obj/item/item as anything in items)
		if(QDELETED(item) || item.loc != get_counter_turf(seller) || !buyback_base_value(item) || awaits_other_customer(item, seller))
			cancel_active_buyback()
			return list("ok" = FALSE, "error" = "move_failed")
		item.moveToNullspace()
		if(QDELETED(item) || !isnull(item.loc))
			cancel_active_buyback()
			return list("ok" = FALSE, "error" = "move_failed")
		carried[item] = items[item]

	set_carrying_parcel(TRUE)
	show_overhead_line("[total_payout] amna. [get_dialogue_line("buyback_accept", 1, "en")]", "[total_payout] амнов. [get_dialogue_line("buyback_accept", 1, "ru")]")
	SStgui.close_user_uis(seller, src)
	SStgui.update_uis(src)
	tick_buyback_order()
	return list("ok" = TRUE, "payout" = total_payout, "count" = length(items))

/mob/living/simple_animal/silverface_merchant/proc/tick_buyback_order(list/expected_order)
	if(!active_buyback || (expected_order && expected_order != active_buyback) || sale_in_progress)
		return
	var/phase = active_buyback["phase"]
	if(phase == "to_counter")
		tick_order_return(active_buyback)
		return
	var/datum/weakref/storage_ref = active_buyback["storage_ref"]
	var/atom/storage = storage_ref?.resolve()
	if(phase == "stowing")
		if(world.time < active_buyback["rummage_until"])
			return
		if(is_shop_storage(storage))
			playsound(storage, 'sound/misc/cupboard_close.ogg', 75, TRUE, -1)
		return_from_stockroom(active_buyback)
		return
	var/valid_storage = is_shop_storage(storage)
	if(!valid_storage || !at_destination(get_turf(storage), 1))
		if(valid_storage && walk_order_route(active_buyback, get_turf(storage), 1))
			return
		// Only one fallback, sharing the original deadline even if furniture moves.
		var/datum/weakref/alternate_ref = active_buyback["alternate_ref"]
		if(world.time < active_buyback["travel_deadline"] && is_shop_storage(alternate_ref?.resolve()))
			stop_pathing()
			active_buyback["storage_ref"] = alternate_ref
			active_buyback["alternate_ref"] = null
			tick_buyback_order()
			return
		cancel_active_buyback()
		return

	stop_pathing()
	face_atom(storage)
	playsound(storage, 'sound/misc/cupboard_open.ogg', 75, TRUE, -1)
	var/atom/destination = istype(storage, /obj/structure/closet/crate/chest/shippingcrate) ? storage : get_turf(storage)
	var/list/carried = active_buyback["items"]
	for(var/obj/item/item as anything in carried)
		if(QDELETED(item) || !isnull(item.loc))
			continue
		item.forceMove(destination)
		if(!QDELETED(item) && item.loc == destination)
			active_buyback["payout"] += carried[item]
		else if(!QDELETED(item) && isnull(item.loc))
			item.forceMove(get_counter_turf())
	carried.Cut()
	if(!active_buyback["payout"])
		cancel_active_buyback()
		return
	set_carrying_parcel(FALSE)
	active_buyback["phase"] = "stowing"
	active_buyback["rummage_until"] = world.time + 1.8 SECONDS
	show_overhead_line("*sets the items inside the crate*", "*убирает вещи в ящик*")
	addtimer(CALLBACK(src, PROC_REF(tick_buyback_order), active_buyback), 1.9 SECONDS)

/mob/living/simple_animal/silverface_merchant/proc/finish_buyback_order()
	if(!active_buyback || !active_buyback["payout"] || length(active_buyback["items"]))
		return FALSE
	var/list/order = active_buyback
	active_buyback = null
	var/datum/weakref/seller_ref = order["seller_ref"]
	var/mob/living/carbon/human/seller = seller_ref?.resolve()
	var/payout = order["payout"]
	// Goods lost on the way are not paid for, so their share of the reserve goes back.
	var/cost = get_buyback_cost(payout)
	shift_earnings += order["reserved"] - cost
	if(cost > payout)
		SStreasury.give_money_treasury(cost - payout, "guild clerk purchase tax")
		record_round_statistic(STATS_TAXES_COLLECTED, cost - payout)
		total_tax_to_treasury += cost - payout
	dispense_coins_to_hands_or_counter(payout, seller)
	record_shift_sale(order["seller_name"], "Goods bought for the shop", -payout)
	if(!QDELETED(src))
		set_reaction(seller, "buyback_done", speak_in_world = TRUE)
		acknowledge_payment()
	end_stockroom_trip()
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/cancel_active_buyback(silent = FALSE)
	if(!active_buyback)
		return FALSE
	if(active_buyback["payout"] > 0)
		return finish_buyback_order()
	var/list/order = active_buyback
	active_buyback = null
	shift_earnings += order["reserved"]
	var/datum/weakref/seller_ref = order["seller_ref"]
	var/mob/living/carbon/human/seller = seller_ref?.resolve()
	var/turf/drop = get_counter_turf(seller)
	for(var/obj/item/item as anything in order["items"])
		if(!QDELETED(item) && isnull(item.loc))
			item.forceMove(drop)
	if(!silent && seller)
		to_chat(seller, span_warning("[name] sets the items back on the counter."))
	end_stockroom_trip()
	return TRUE
