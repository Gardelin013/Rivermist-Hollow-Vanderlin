/obj/structure/fake_machine/stockpile
	name = "stockpile"
	desc = ""
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = "stockpile_vendor"
	density = FALSE
	blade_dulling = DULLING_BASH
	SET_BASE_PIXEL(0, 32)
	var/datum/withdraw_tab/withdraw_tab = null
	var/stockpile_title = "TOWN STOCKPILE"
	var/extractor_only = FALSE
	trade_warehouse_id = "waterdeep_banker_main"

/obj/structure/fake_machine/stockpile/Initialize()
	. = ..()
	SSroguemachine.stock_machines += src
	withdraw_tab = new(src)

/obj/structure/fake_machine/stockpile/Destroy()
	var/datum/withdraw_tab/cash = withdraw_tab
	withdraw_tab = null
	cash?.settle_teardown(get_turf(src), delete_cash_datum = TRUE)
	SSroguemachine.stock_machines -= src
	return ..()

//RMH EDITED START
/obj/structure/fake_machine/stockpile/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(!ishuman(user) || obj_broken || !withdraw_tab)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(src, 'sound/misc/keyboard_enter.ogg', 100, FALSE, -1)
	ui_interact(user)

/obj/structure/fake_machine/stockpile/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/fake_machine/stockpile/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Stockpile", stockpile_title, 780, 720)
		if(SStreasury.city_virtual_enabled)
			ui.set_autoupdate(FALSE)
		ui.open()

/// Catalogue tooltips never change in a round, so they go out once and not with every update.
/obj/structure/fake_machine/stockpile/ui_static_data(mob/user)
	var/list/data = list()
	if(withdraw_tab && user.can_read(src, TRUE))
		data["tooltips"] = SStreasury.city_trade_tooltips()
	return data

/obj/structure/fake_machine/stockpile/ui_data(mob/user)
	var/list/data = list()
	data["title"] = stockpile_title
	if(!withdraw_tab)
		return data
	data["budget"] = withdraw_tab.budget
	var/can_read = user.can_read(src, TRUE)
	data["can_read"] = can_read ? TRUE : FALSE
	data["is_full"] = !extractor_only
	data["categories"] = rmh_city_category_labels()
	data["items"] = withdraw_tab.get_ui_items(can_read)
	var/datum/rmh_trade_warehouse/warehouse = rmh_trade_warehouse(trade_warehouse_id, "banker", src)
	if(warehouse)
		data["local_categories"] = warehouse.public_categories(can_read)
		data["local_rows"] = warehouse.public_rows(can_read)
	if(!extractor_only)
		var/list/bounties = list()
		for(var/datum/stock/bounty/R in SStreasury.stockpile_datums)
			bounties += list(list(
				"id" = R.city_trade_id,
				"name" = can_read ? R.name : stars(R.name),
				"payout" = R.payout_price,
				"percent" = R.percent_bounty ? TRUE : FALSE,
			))
		data["bounties"] = bounties
	return data

/obj/structure/fake_machine/stockpile/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(!ishuman(usr))
		return
	if(!withdraw_tab || obj_broken || !usr.can_perform_action(src, NEED_DEXTERITY|FORBID_TELEKINESIS_REACH))
		return
	if(!extractor_only && (usr.real_name in GLOB.outlawed_players))
		return
	switch(action)
		if("change")
			if(!withdraw_tab.refund(get_turf(usr)) && withdraw_tab.budget)
				say("Could not dispense the balance.")
			return TRUE
		// A completed sale has already pushed every trade window, this one included.
		// Only a refused sale needs the push from returning TRUE, to replace the stale quote.
		if("withdraw")
			if(!withdraw_tab.buy_city_stock(params["ref"], params["price"], usr, params["quality_key"], params["revision"]))
				return TRUE
			if(!QDELETED(src))
				play_stockpile_delivery()
			return FALSE
		if("buy_local")
			if(!withdraw_tab.buy_banker_lot(params, usr))
				return TRUE
			if(!QDELETED(src))
				play_stockpile_delivery()
			return FALSE
//RMH EDITED END

/obj/structure/fake_machine/stockpile/proc/play_stockpile_delivery()
	playsound(src, 'sound/misc/disposalflush.ogg', 100, FALSE, -1)

/obj/structure/fake_machine/stockpile/atom_break(damage_flag)
	. = ..()
	withdraw_tab?.settle_teardown(get_turf(src))
	SStgui.update_uis(src)

/obj/structure/fake_machine/stockpile/proc/attemptsell(obj/item/I, mob/H, message = TRUE, sound = TRUE)
	if(SStreasury.city_virtual_enabled || QDELETED(I) || I.has_city_trade_origin())
		return
	for(var/datum/stock/R in SStreasury.stockpile_datums)
		if(istype(I, /obj/item/natural/bundle))
			var/obj/item/natural/bundle/B = I
			if(B.stacktype == R.item_type)
				var/amt = 0
				if(istype(R, /datum/stock/stockpile))
					for(var/i in 1 to B.amount)
						amt += R.get_payout_price(I)
				else
					amt = R.get_payout_price(I)

				// Move to stockpile instead of deleting
				if(R.add_item_to_stockpile(B))
					if(message == TRUE)
						stock_announce("[B.amount] units of [R.name] has been stockpiled.")
					if(sound == TRUE)
						playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
					if(!SStreasury.give_money_account(amt, H, "+[amt] from [R.name] bounty") && message == TRUE)
						say("No account found. Submit your fingers to a Meister for inspection.")
					record_round_statistic(STATS_STOCKPILE_EXPANSES, amt)
					return amt
			continue
		else if(I.type == R.item_type)
			if(!R.check_item(I))
				continue
			var/amt = R.get_payout_price(I)
			if(!R.transport_item)
				// Move to stockpile instead of deleting
				if(R.add_item_to_stockpile(I))
					if(message == TRUE)
						stock_announce("[R.name] has been stockpiled.")
					if(sound == TRUE)
						playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
				else
					say("Stockpile area not accessible.")
					return
			else
				var/area/A = GLOB.areas_by_type[R.transport_item]
				if(!A && message == TRUE)
					say("Couldn't find where to send the submission.")
					return
				var/list/turfs = list()
				for(var/turf/T in A.get_turfs_from_all_zlevels())
					turfs += T
				var/turf/T = pick(turfs)
				I.forceMove(T)
				if(sound == TRUE)
					playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
					playsound(src, 'sound/misc/disposalflush.ogg', 100, FALSE, -1)
			if(amt)
				if(!SStreasury.give_money_account(amt, H, "+[amt] from [R.name] bounty") && message == TRUE)
					say("No account found. Submit your fingers to a Meister for inspection.")
				record_round_statistic(STATS_STOCKPILE_REVENUE, amt)
			return amt

/obj/structure/fake_machine/stockpile/attackby(obj/item/P, mob/user, list/modifiers)
	if(ishuman(user))
		if(obj_broken || !withdraw_tab || !user.can_perform_action(src, NEED_DEXTERITY|FORBID_TELEKINESIS_REACH))
			return
		if(user.real_name in GLOB.outlawed_players)
			say("OUTLAW DETECTED! REFUSING SERVICE!")
			return
		if(istype(P, /obj/item/coin))
			if(withdraw_tab.insert_coins(P, user))
				SStgui.update_uis(src)
				return attack_hand(user)
			return
		if(extractor_only)
			return
		if(!SStreasury.city_virtual_enabled)
			attemptsell(P, user, TRUE, TRUE)
			SStgui.update_uis(src)
			return TRUE
		var/list/sale = city_intake(P, user, TRUE)
		if(sale)
			var/payout = sale["payout"]
			if(payout)
				to_chat(user, span_notice("[payout] amna was credited to your bank account."))
			else
				to_chat(user, span_notice("The stockpile accepted your goods without payment."))
			if(!QDELETED(src))
				playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
			SStreasury.refresh_city_trade_uis()
		return TRUE

/obj/structure/fake_machine/stockpile/attack_hand_secondary(mob/user, list/modifiers)
	if(extractor_only)
		return ..()
	sell_goods_on_tile(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/structure/fake_machine/stockpile/attackby_secondary(obj/item/weapon, mob/user, list/modifiers)
	if(extractor_only)
		return ..()
	sell_goods_on_tile(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/structure/fake_machine/stockpile/proc/sell_goods_on_tile(mob/user)
	if(extractor_only || obj_broken || !withdraw_tab || !ishuman(user) || !user.can_perform_action(src, NEED_DEXTERITY|FORBID_TELEKINESIS_REACH))
		return
	if(user.real_name in GLOB.outlawed_players)
		say("OUTLAW DETECTED! REFUSING SERVICE!")
		return
	if(SStreasury.city_virtual_enabled)
		city_bulk_intake(user, TRUE, max_items = 0)
		return
	var/total_value = 0
	for(var/obj/item/item in get_turf(src))
		total_value += attemptsell(item, user, FALSE, FALSE)
	playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	playsound(src, 'sound/misc/disposalflush.ogg', 100, FALSE, -1)
	if(user in SStreasury.bank_accounts)
		say("Bulk sold for [total_value] amna...")
	else
		say("No account found. Submit your fingers to a Meister for inspection.")
	SStgui.update_uis(src)

/datum/withdraw_tab
	var/budget = 0
	var/obj/structure/fake_machine/parent_structure = null

/datum/withdraw_tab/New(obj/structure/fake_machine/structure_param)
	. = ..()
	parent_structure = structure_param

//RMH EDITED START
/// Builds the list of withdrawable stockpile entries for the TGUI.
/datum/withdraw_tab/proc/get_ui_items(can_read)
	var/list/items = list()
	for(var/datum/stock/stockpile/A in SStreasury.stockpile_datums)
		var/virtual = SStreasury.city_virtual_enabled
		var/price = virtual ? A.city_buy_price() : A.withdraw_price
		var/list/row = list(
			"ref" = A.city_trade_id,
			"name" = can_read ? A.name : stars(A.name),
			"desc" = can_read ? A.desc : stars(A.desc),
			"category" = A.city_category,
			"held" = virtual ? A.get_city_amount() : A.get_held_count(),
			"limit" = virtual ? A.get_quality_limit(1) : null,
			"price" = price,
			"payout" = A.get_payout_price(),
			"accept_enabled" = A.accept_enabled,
			"oversupply" = virtual ? null : A.oversupply_amount,
			"disabled" = A.withdraw_disabled ? TRUE : FALSE,
			"affordable" = budget >= price ? TRUE : FALSE,
		)
		if(virtual)
			row["quality_key"] = "q1"
			row["revision"] = A.city_revision
			row["variants"] = A.city_variant_rows(can_read)
		items += list(row)
	return items
//RMH EDITED END

/datum/withdraw_tab/proc/insert_coins(obj/item/coin/coins, mob/user)
	if(transaction_active || coins.loc != user || !rmh_city_integer(coins.get_real_price(), 1, 1000000 - budget))
		return FALSE
	transaction_active = TRUE
	var/amount = coins.get_real_price()
	if(!rmh_city_secure_item(coins, user, parent_structure) || coins.get_real_price() != amount)
		rmh_city_restore_item(coins, user, get_turf(user), TRUE)
		complete_transaction()
		return FALSE
	budget += amount
	qdel(coins)
	if(!QDELETED(parent_structure))
		playsound(parent_structure, 'sound/misc/coininsert.ogg', 100, TRUE, -1)
	complete_transaction()
	return TRUE

/proc/stock_announce(message)
	for(var/obj/structure/fake_machine/stockpile/S in SSroguemachine.stock_machines)
		if(!S.extractor_only)
			S.say(message, spans = list("info"))
