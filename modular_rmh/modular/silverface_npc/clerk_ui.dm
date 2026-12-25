/mob/living/simple_animal/silverface_merchant/proc/open_clerk_service(mob/living/carbon/human/customer)
	if(!istype(customer))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return FALSE
	var/director = can_direct(customer)
	if(duty_state == SILVERFACE_DUTY_COUNTER && !director && !attend_counter(customer))
		return FALSE
	if(duty_state != SILVERFACE_DUTY_COUNTER && duty_state != SILVERFACE_DUTY_FETCHING && duty_state != SILVERFACE_DUTY_BUYBACK && !director)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return FALSE
	set_reaction(customer, (duty_state == SILVERFACE_DUTY_FETCHING) ? "order_accepted" : ((duty_state == SILVERFACE_DUTY_COUNTER || duty_state == SILVERFACE_DUTY_BUYBACK) ? "greeting" : ((duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty")), speak_in_world = FALSE)
	ui_interact(customer)
	return TRUE

// ----------------------------------------------------------------------------
// TGUI
// ----------------------------------------------------------------------------
/mob/living/simple_animal/silverface_merchant/ui_status(mob/user, datum/ui_state/state)
	if(!ishuman(user) || user.stat)
		return UI_CLOSE
	var/busy_away = (duty_state == SILVERFACE_DUTY_FETCHING || duty_state == SILVERFACE_DUTY_BUYBACK)
	var/max_range = busy_away ? 10 : (can_direct(user) ? 5 : 4)
	var/turf/ref_turf = (busy_away && counter_turf) ? counter_turf : get_turf(src)
	if(!ref_turf || ref_turf.z != user.z || get_dist(ref_turf, user) > max_range)
		return UI_CLOSE
	if(user.real_name in GLOB.outlawed_players)
		return UI_CLOSE
	if(duty_state != SILVERFACE_DUTY_COUNTER && !busy_away && !can_direct(user))
		return UI_CLOSE
	return UI_INTERACTIVE

/mob/living/simple_animal/silverface_merchant/ui_state(mob/user)
	return GLOB.physical_state

/mob/living/simple_animal/silverface_merchant/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		var/lang = get_preferred_ui_language(user)
		var/is_manage_win = (customer_open_tab[REF(user)] == "manage" && can_direct(user))
		var/win_title = is_manage_win ? ((lang == "ru") ? "[name] - Настройки" : "[name] - Settings") : ((lang == "ru") ? "[name] - Торговая лавка" : "[name] - Guild Shop")
		ui = new(user, src, "SilverfaceMerchant", win_title, 900, 760)
		// Sales, duty transitions, warehouse changes and market rotations push updates.
		// TGUI still checks distance and closes out-of-range windows on each tick.
		ui.set_autoupdate(FALSE)
		ui.open()

/mob/living/simple_animal/silverface_merchant/ui_close(mob/user)
	. = ..()
	if(ishuman(user))
		// Like the public SILVERFACE, keep the balance until an explicit refund.
		customer_open_tab -= REF(user)
		customer_reaction -= REF(user)

/mob/living/simple_animal/silverface_merchant/ui_data(mob/user)
	if(!ishuman(user))
		return list()
	var/mob/living/carbon/human/customer = user
	var/lang = get_preferred_ui_language(customer)
	var/proprietor = is_proprietor(customer)
	var/cash = get_customer_cash(customer)
	var/can_read = customer.can_read(src, TRUE) ? TRUE : FALSE
	var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()

	var/list/order_info = null
	if(islist(active_order))
		var/list/order_names = list()
		for(var/list/line as anything in active_order["items"])
			order_names += (line["qty"] > 1) ? "[line["name"]] x[line["qty"]]" : line["name"]
		order_info = list(
			"buyer_name" = active_order["buyer_name"],
			"phase" = active_order["phase"],
			"total_qty" = active_order["total_qty"],
			"total_cost" = active_order["total_cost"],
			"items" = order_names,
		)

	var/haggle_mod = get_haggle_mod_pct(customer)
	var/list/rec = customer_reaction[REF(customer)]
	var/mood = (islist(rec)) ? personality.get_event_mood(rec["event"]) : "idle"
	if(haggle_mod > 0)
		mood = "annoyed"
	else if(haggle_mod < 0)
		mood = "happy"
	var/portrait_url = get_portrait_url(mood)
	var/window_mode = (customer_open_tab[REF(customer)] == "manage" && can_direct(customer)) ? "manage" : "trade"
	var/list/data = list(
		"lang" = lang,
		"clerk_name" = personality.get_text("name", lang),
		"clerk_title" = personality.get_text("title", lang),
		"personality_id" = personality.id,
		"duty_state" = duty_state,
		"active_order" = order_info,
		"line" = get_user_reaction_line(customer, lang),
		"portrait" = portrait_url ? null : ensure_fallback_portrait(),
		"portrait_url" = portrait_url,
		"cash" = cash,
		"can_read" = can_read,
		"is_proprietor" = proprietor ? TRUE : FALSE,
		"window_mode" = window_mode,
		"initial_tab" = (window_mode == "manage") ? "manage" : "counter",
		"haggle_mod_pct" = haggle_mod,
		"haggle_seconds_left" = get_haggle_seconds_left(customer),
		"gift_bonus" = get_gift_bonus(customer),
		"gift_seconds_left" = get_gift_seconds_left(customer),
		"dossier" = can_view_dossier(customer) ? personality.get_dossier(lang) : null,
		"tariff_rate_pct" = round(SStreasury.tax_value * 100),
		"markup_pct" = markup_pct,
		"sell_imports" = sell_imports ? TRUE : FALSE,
	)

	if(window_mode == "trade")
		var/list/catalog = get_trade_catalog(can_read, cash, warehouse, customer)
		data += catalog

	if(window_mode == "manage")
		var/obj/structure/table/bound_table = counter_table_ref?.resolve()
		data["management"] = list(
			"has_custom_rest" = rest_turf ? TRUE : FALSE,
			"shop_area_name" = shop_area ? shop_area.name : "",
			"counter_table_detected" = is_counter_table(bound_table) ? TRUE : FALSE,
			"schedule_mode" = schedule_mode,
		)
		if(proprietor)
			var/tax_est = round(shift_earnings * (shift_treasury_tax_pct / 100))
			var/list/cat_toggles = list()
			for(var/cat in all_public_cats)
				cat_toggles += list(list(
					"id" = cat,
					"enabled" = (cat in enabled_cats) ? TRUE : FALSE,
				))
			data["management"] += list(
				"markup_min" = SILVERFACE_MARKUP_MIN,
				"markup_max" = SILVERFACE_MARKUP_MAX,
				"shift_earnings" = shift_earnings,
				"shift_tax_pct" = shift_treasury_tax_pct,
				"shift_tax_est" = tax_est,
				"shift_net_est" = max(0, shift_earnings - tax_est),
				"sales_count" = sales_count,
				"total_gross_sales" = total_gross_sales,
				"total_paid_to_merchant" = total_paid_to_merchant,
				"total_tax_to_treasury" = total_tax_to_treasury,
				"sales_log" = sales_log,
				"category_toggles" = cat_toggles,
			)
			if(warehouse)
				data["warehouse"] = warehouse.owner_data(can_read)

	return data

/mob/living/simple_animal/silverface_merchant/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(ui?.user != usr || !ishuman(usr) || ui_status(usr, GLOB.physical_state) != UI_INTERACTIVE)
		return FALSE
	var/mob/living/carbon/human/customer = usr
	var/static/list/customer_actions = list("import_preview", "deposit", "refund", "checkout_cart")
	var/static/list/shift_orders = list("cmd_counter", "cmd_rest", "cmd_sleep", "set_counter_post", "rescan_shop", "set_rest_spot", "toggle_schedule")
	// Everything not listed here concerns the Merchant's money or stock.
	if(!(action in customer_actions) && !((action in shift_orders) ? can_direct(customer) : is_proprietor(customer)))
		return FALSE

	switch(action)
		if("import_preview")
			var/datum/supply_pack/pack = rmh_trade_import_pack(params["row_id"])
			if(pack && pack_in_stock(pack))
				rmh_trade_send_import_preview(ui, pack)
			return FALSE

		if("deposit")
			if(customer_open_tab[REF(customer)] == "manage")
				return FALSE
			deposit_held_coins(customer)
			ui.send_update()
			return FALSE

		if("refund")
			if(customer_open_tab[REF(customer)] == "manage" || !isturf(customer.loc) || IS_DEAD_OR_INCAP(customer))
				return FALSE
			return_customer_cash(customer)
			ui.send_update()
			return FALSE

		if("checkout_cart")
			if(sale_in_progress)
				return FALSE
			var/list/result = start_cart_order(customer, params["items"])
			// The window closes on success. Otherwise refresh the prices, so the cart can be tried again.
			if(!result["ok"])
				ui.send_update()
			return FALSE

		// --- Shift orders and discussions ---
		if("cmd_counter")
			// Duty procs already notify every open window, including callers outside TGUI.
			call_to_counter(customer)
			return FALSE

		if("cmd_rest")
			send_to_rest(customer)
			return FALSE

		if("cmd_sleep")
			send_to_sleep(customer)
			return FALSE

		if("set_counter_post")
			var/turf/T = get_turf(src)
			if(!T || T.density)
				return FALSE
			if(!can_change_duty(customer))
				return FALSE
			if(!bind_shop_area(T))
				counter_dir = customer.dir ? turn(customer.dir, 180) : dir
				setDir(counter_dir)
			set_reaction(customer, "arrived_counter", speak_in_world = TRUE,
				custom_en = "Noted! I'm bound to this shop and will mind the counter table here.",
				custom_ru = "Хорошо! Буду стоять за прилавком в этой лавке.")
			return TRUE

		if("rescan_shop")
			if(!can_change_duty(customer))
				return FALSE
			var/found_table = bind_shop_area(get_turf(src))
			set_reaction(customer, "arrived_counter", speak_in_world = TRUE,
				custom_en = found_table ? "Looked around the shop - found the counter table and got my bearings." : "Bound to this shop area, though I don't see a counter table nearby yet.",
				custom_ru = found_table ? "Вижу прилавок, теперь знаю, где стоять." : "Остаюсь в этой лавке, но прилавка рядом пока не вижу.")
			return TRUE

		if("set_rest_spot")
			var/turf/T = get_turf(customer)
			if(!T || T.density || isopenspace(T) || istype(get_area(T), /area/outdoors) || !can_change_duty(customer))
				set_reaction(customer, "sent_sleep", custom_en = "Choose a bedroom indoors when I'm free.", custom_ru = "Выберите спальню внутри здания, когда я освобожусь.")
				return TRUE
			if(duty_state == SILVERFACE_DUTY_SLEEPING)
				stop_pathing()
				unbuckle_from_bed()
				next_wander_time = 0
			rest_turf = T
			rest_area = get_area(T)
			set_reaction(customer, "sent_sleep", custom_en = "I'll sleep in this room.", custom_ru = "Буду спать в этой комнате.")
			return TRUE

		if("set_markup")
			var/val = guild_ui_number(params["markup"])
			if(!isnum(val))
				return FALSE
			markup_pct = clamp(round(val), SILVERFACE_MARKUP_MIN, SILVERFACE_MARKUP_MAX)
			set_reaction(customer, "prices_updated", speak_in_world = TRUE)
			return TRUE

		if("toggle_imports")
			sell_imports = !sell_imports
			set_reaction(customer, "goods_updated", speak_in_world = TRUE)
			return TRUE

		if("toggle_schedule")
			schedule_mode = (schedule_mode == SILVERFACE_SCHEDULE_DAY) ? SILVERFACE_SCHEDULE_ALWAYS : SILVERFACE_SCHEDULE_DAY
			apply_shift_schedule(GLOB.tod)
			set_reaction(customer, "arrived_counter", speak_in_world = TRUE,
				custom_en = (schedule_mode == SILVERFACE_SCHEDULE_DAY) ? "Noted - I'll sleep upstairs at night and open shop at dawn." : "Got it - I'll keep the counter open day and night.",
				custom_ru = (schedule_mode == SILVERFACE_SCHEDULE_DAY) ? "Хорошо, ночью буду спать, а на рассвете открывать лавку." : "Принято - работаю круглосуточно.")
			return TRUE

		if("toggle_category")
			var/cat = params["category"]
			if(!istext(cat) || !(cat in all_public_cats))
				return FALSE
			if(cat in enabled_cats)
				enabled_cats -= cat
			else
				enabled_cats |= cat
			set_reaction(customer, "goods_updated", speak_in_world = FALSE)
			return TRUE

		if("collect_shift_earnings")
			collect_shift_earnings(customer)
			return TRUE

		if("chat_business")
			var/tax_est = round(shift_earnings * (shift_treasury_tax_pct / 100))
			var/net_est = max(0, shift_earnings - tax_est)
			set_reaction(customer, "greeting", speak_in_world = TRUE,
				custom_en = "So far I've closed [sales_count] sale(s) totaling [total_gross_sales] amna. Shift earnings sitting in the box: [shift_earnings] amna (after [shift_treasury_tax_pct]% treasury tax you'd pocket [net_est] amna).",
				custom_ru = "На данный момент закрыто сделок: [sales_count] на общую сумму [total_gross_sales] амнов. В сменной кассе лежит [shift_earnings] амнов - после [shift_treasury_tax_pct]% налога в казну тебе на руки выйдет [net_est] амнов.")
			return TRUE

		if("chat_prices")
			var/town_tax = round(SStreasury.tax_value * 100)
			var/resale = get_resale_tax_rate(get_merchant_warehouse())
			set_reaction(customer, "prices_updated", speak_in_world = TRUE,
				custom_en = "Right now my counter markup is [markup_pct]%, town import tax is [town_tax]%, local resale tax is [resale]%, and the city treasury takes [shift_treasury_tax_pct]% when you cash out my shift box.",
				custom_ru = "Сейчас наценка прилавка - [markup_pct]%, городской налог на импорт - [town_tax]%, налог на перепродажу - [resale]%, а при выдаче моей сменной выручки казна забирает [shift_treasury_tax_pct]%.")
			return TRUE

		if("chat_goods")
			var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()
			var/local_count = warehouse ? length(warehouse.public_rows(TRUE)) : 0
			set_reaction(customer, "goods_updated", speak_in_world = TRUE,
				custom_en = "Imports are [sell_imports ? "OPEN ([length(enabled_cats)]/[length(all_public_cats)] categories)" : "PAUSED"], and we have [local_count] local warehouse listing(s) published.",
				custom_ru = "Импорт [sell_imports ? "ОТКРЫТ ([length(enabled_cats)] из [length(all_public_cats)] категорий)" : "ПРИОСТАНОВЛЕН"], а со склада торговца выставлено позиций: [local_count].")
			return TRUE

		if("warehouse_resale_tax")
			var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()
			if(!warehouse)
				return FALSE
			var/rate = guild_ui_number(params["rate"])
			if(!isnum(rate) || rate < 0 || rate > 100 || floor(rate) != rate)
				return FALSE
			warehouse.resale_tax_rate = rate
			warehouse.invalidate_listing_quotes()
			set_reaction(customer, "prices_updated", speak_in_world = TRUE)
			SSmerchant.refresh_trade_uis()
			return FALSE

	var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()
	return warehouse?.owner_action(action, params, customer)
