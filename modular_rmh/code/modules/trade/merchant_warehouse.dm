#define MERCHANT_MAX_WAREHOUSE_PROFIT 16000000

/// Initial resale policy for Merchant networks. GOLDFACE can adjust its own network during the round.
/datum/config_entry/number/merchant_resale_tax_rate
	config_entry_value = 0
	min_val = 0
	max_val = 100

/// Temporarily holds a complete off-screen delivery on the buyer's turf, where initialization can still resolve the area.
/obj/effect/abstract/rmh_trade_staging
	name = ""
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	invisibility = INVISIBILITY_ABSTRACT

/obj/structure/fake_machine/merchantvend/proc/can_trade(mob/user)
	return !QDELETED(src) && !obj_broken && ishuman(user) && !QDELETED(user) && (is_public || !locked()) && user.can_perform_action(src, NEED_DEXTERITY | FORBID_TELEKINESIS_REACH)

/obj/structure/fake_machine/merchantvend/proc/can_manage_warehouse(mob/user)
	return !is_public && trade_warehouse_id && is_merchant_job(user?.mind?.assigned_role) && can_trade(user)

/obj/structure/fake_machine/merchantvend/proc/get_merchant_warehouse()
	return rmh_trade_warehouse(trade_warehouse_id, "merchant", src)

/obj/structure/fake_machine/merchantvend/proc/get_resale_tax_rate(datum/rmh_trade_warehouse/warehouse)
	if(!is_public)
		return 0
	if(!warehouse)
		warehouse = rmh_trade_warehouse("waterdeep_merchant_main", "merchant")
	return warehouse.resale_tax_rate

/// Resolve only current market offers. Each seller must still check its own stock rules.
/proc/rmh_trade_import_pack(row_id)
	if(!istext(row_id) || length(row_id) > 80 || findtext(row_id, "merchant_import:") != 1)
		return null
	var/pack_ref = copytext(row_id, length("merchant_import:") + 1)
	var/datum/supply_pack/pack = locate(pack_ref)
	if(!istype(pack) || QDELETED(pack) || pack_ref != REF(pack))
		return null
	var/datum/world_faction/faction = SSmerchant.active_faction
	if(!faction || faction.faction_supply_packs[pack.type] != pack)
		return null
	return pack

/// Only the requesting window needs these icons. Do not re-send every viewer's catalog.
/proc/rmh_trade_send_import_preview(datum/tgui/ui, datum/supply_pack/pack)
	if(!ui || ui.user != usr || !ui.user.can_read(ui.src_object, TRUE))
		return
	ui.send_update(list("import_preview" = list(
		"id" = "merchant_import:[REF(pack)]",
		"items" = rmh_trade_pack_tooltips(pack.contains),
	)))

/obj/structure/fake_machine/merchantvend/proc/get_trade_catalog(can_read, datum/rmh_trade_warehouse/warehouse)
	var/list/categories = list()
	var/list/rows = list()
	var/list/displayed_categories = list()
	for(var/unlocked_category in unlocked_cats)
		displayed_categories |= rmh_trade_display_pack_category(unlocked_category)

	var/resale_rate = get_resale_tax_rate(warehouse)
	var/list/market_packs = list()
	var/datum/world_faction/faction = SSmerchant.active_faction
	for(var/pack_type in faction?.faction_supply_packs)
		var/datum/supply_pack/pack = faction.faction_supply_packs[pack_type]
		if(pack_in_stock(pack))
			market_packs += pack
	for(var/datum/supply_pack/pack as anything in sortList(market_packs))
		var/source_category = get_pack_category(pack)
		var/equipment_group = rmh_trade_pack_equipment_group(pack.contains) || rmh_trade_default_equipment_group(source_category)
		var/pack_category = rmh_trade_display_pack_category(source_category, equipment_group)
		displayed_categories |= pack_category
		var/list/quote = get_pack_quote(pack, resale_rate)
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
			"can_buy" = budget >= full_price && full_price > 0,
		)
		if(can_read)
			rmh_trade_apply_equipment_subcategory(row, equipment_group)
		rows += list(row)

	for(var/category in displayed_categories)
		categories += list(list(
			"id" = "pack:[category]",
			"name" = can_read ? category : stars(category),
			"kind" = "builtin",
			"order" = length(categories),
		))

	if(is_public && warehouse)
		for(var/list/category as anything in warehouse.public_categories(can_read))
			category["kind"] = "custom"
			category["order"] = length(categories)
			categories += list(category)
		for(var/list/row as anything in warehouse.public_rows(can_read))
			var/price = row["price"]
			var/resale_tax = round(price * (resale_rate / 100))
			row["source_kind"] = "merchant_physical"
			row["price_resale"] = resale_tax
			row["price_revision"] = row["revision"]
			row["can_buy"] = budget >= price
			rows += list(row)

	return list("categories" = categories, "rows" = rows, "resale_tax_rate" = resale_rate)

/obj/structure/fake_machine/merchantvend/proc/claim_refundable_cash(turf/destination)
	if(budget <= 0)
		return FALSE
	var/amount = budget
	budget = 0
	if(rmh_trade_dispense_coins(amount, destination))
		return TRUE
	budget += amount
	return FALSE

/obj/structure/fake_machine/merchantvend/proc/restore_reserved_cash(price, turf/machine_turf)
	budget += price
	if(QDELETED(src) || obj_broken)
		claim_refundable_cash(machine_turf)
	sale_in_progress = FALSE

/obj/structure/fake_machine/merchantvend/proc/buy_import(mob/living/carbon/human/customer, row_id, expected_revision, expected_price)
	var/datum/supply_pack/pack = rmh_trade_import_pack(row_id)
	if(!pack || !pack_in_stock(pack))
		to_chat(customer, span_warning("That offer is no longer available."))
		return FALSE

	var/datum/world_faction/faction = SSmerchant.active_faction
	var/resale_rate = get_resale_tax_rate(get_merchant_warehouse())
	var/list/quote = get_pack_quote(pack, resale_rate)
	var/price = quote["price"]
	if(quote["price_revision"] != expected_revision || price != expected_price)
		to_chat(customer, span_warning("The offer changed. Check the current price."))
		return FALSE
	if(price <= 0 || budget < price)
		to_chat(customer, span_warning("Not enough loaded amna."))
		return FALSE

	var/turf/destination = get_turf(customer)
	if(!destination || destination.density || !length(pack.contains))
		return FALSE

	var/turf/machine_turf = get_turf(src)
	sale_in_progress = TRUE
	budget -= price
	var/obj/effect/abstract/rmh_trade_staging/staging
	var/list/prepared = list()
	var/delivered = FALSE
	try
		staging = new(destination)
		if(!QDELETED(staging) && rmh_trade_prepare_import_pack(pack, faction, staging, prepared) && can_trade(customer) && get_turf(customer) == destination && get_market_pack(pack) == pack && pack_in_stock(pack))
			var/list/current_quote = get_pack_quote(pack, get_resale_tax_rate(get_merchant_warehouse()))
			if(current_quote["price_revision"] == expected_revision)
				delivered = rmh_trade_deliver_prepared(prepared, destination)
	catch(var/exception/error)
		stack_trace("Merchant import delivery failed: [error]")
	if(!delivered)
		QDEL_LIST(prepared)
	qdel(staging)
	if(!delivered)
		restore_reserved_cash(price, machine_turf)
		to_chat(customer, span_warning("The delivery could not be completed."))
		return FALSE

	settle_import_sale(customer, pack, faction, quote)
	sale_in_progress = FALSE
	playsound(src, 'sound/misc/beep.ogg', 100, FALSE, -1)
	return TRUE

/// Creates the goods of a pack in the staging area, with the quality the faction is known for.
/proc/rmh_trade_prepare_import_pack(datum/supply_pack/pack, datum/world_faction/faction, obj/effect/abstract/rmh_trade_staging/staging, list/prepared)
	for(var/spawn_type in pack.contains)
		if(!ispath(spawn_type, /atom/movable))
			return FALSE
		var/atom/movable/good = new spawn_type(staging)
		if(QDELETED(good))
			return FALSE
		prepared += good
		if(good.loc != staging)
			return FALSE
		if(pack.admin_spawned)
			good.flags_1 |= ADMIN_SPAWNED_1
		if(isitem(good))
			var/list/quality_result = faction.get_faction_quality_calculator(good)
			if(quality_result)
				create_quality_item(good, quality_result[1], quality_override = quality_result[2])
	return TRUE

/obj/structure/fake_machine/merchantvend/proc/settle_import_sale(mob/living/carbon/human/customer, datum/supply_pack/pack, datum/world_faction/faction, list/quote)
	var/import_tax = quote["price_tariff"]
	var/avoided_tax = quote["avoided_tariff"]
	var/resale_tax = quote["price_resale"]
	record_round_statistic(value_record_key, quote["price"])
	if(import_tax)
		SStreasury.give_money_treasury(import_tax, "goldface import tax")
		record_featured_stat(FEATURED_STATS_TAX_PAYERS, customer, import_tax)
		record_round_statistic(STATS_TAXES_COLLECTED, import_tax)
		tariff_paid += import_tax
	if(avoided_tax)
		record_round_statistic(STATS_TAXES_EVADED, avoided_tax)
		tariff_evaded += avoided_tax
	if(resale_tax)
		SStreasury.give_money_treasury(resale_tax, "silverface import resale tax")
	faction.apply_purchase_demand_pressure(pack, 1)
	faction.handle_supply_purchase(pack)
	SSmerchant.refresh_ledger_uis()

/obj/structure/fake_machine/merchantvend/proc/buy_warehouse_listing(mob/living/carbon/human/customer, listing_id, revision, price)
	var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()
	var/turf/destination = get_turf(customer)
	if(!warehouse || !isnum(price) || price <= 0 || floor(price) != price || !isnum(revision))
		return FALSE
	if(budget < price)
		to_chat(customer, span_warning("Not enough loaded amna."))
		return FALSE

	var/resale_tax = round(price * (warehouse.resale_tax_rate / 100))
	if(warehouse.merchant_profit > MERCHANT_MAX_WAREHOUSE_PROFIT - (price - resale_tax))
		to_chat(customer, span_warning("The merchant's revenue must be collected before this sale."))
		return FALSE
	var/turf/machine_turf = get_turf(src)
	sale_in_progress = TRUE
	budget -= price
	var/obj/item/sold_item = warehouse.take_listing(listing_id, revision, price, destination)
	if(!sold_item)
		restore_reserved_cash(price, machine_turf)
		to_chat(customer, span_warning("That listing is no longer available at this price."))
		return FALSE

	warehouse.merchant_profit += price - resale_tax
	if(resale_tax)
		SStreasury.give_money_treasury(resale_tax, "silverface local resale tax")
	SStreasury.record_financial_transaction(list(
		"transaction_type" = "merchant_warehouse_sale",
		"source" = warehouse.id,
		"amount" = price,
		"resale_tax" = resale_tax,
		"profit" = price - resale_tax,
		"listing_id" = listing_id,
		"buyer" = customer.ckey,
		"status" = "completed",
	))
	sale_in_progress = FALSE
	warehouse.queue_refresh()
	playsound(src, 'sound/misc/beep.ogg', 100, FALSE, -1)
	return TRUE

/obj/structure/fake_machine/merchantvend/proc/perform_merchant_warehouse_action(action, list/params, mob/living/carbon/human/owner)
	var/datum/rmh_trade_warehouse/warehouse = get_merchant_warehouse()
	if(!warehouse)
		return FALSE
	switch(action)
		if("warehouse_collect")
			if(warehouse.merchant_profit <= 0)
				return FALSE
			var/proceeds = warehouse.merchant_profit
			warehouse.merchant_profit = 0
			if(!rmh_trade_dispense_coins(proceeds, get_turf(owner)))
				warehouse.merchant_profit += proceeds
				return FALSE
			SStreasury.record_financial_transaction(list(
				"transaction_type" = "merchant_warehouse_collect",
				"source" = warehouse.id,
				"amount" = proceeds,
				"merchant" = owner.ckey,
				"status" = "completed",
			))
			warehouse.queue_refresh()
			return TRUE
		if("warehouse_resale_tax")
			var/rate = params["rate"]
			if(!isnum(rate) || rate < 0 || rate > 100 || rate != floor(rate) || rate == warehouse.resale_tax_rate)
				return FALSE
			warehouse.resale_tax_rate = rate
			warehouse.invalidate_listing_quotes()
			SSmerchant.refresh_trade_uis()
			return TRUE
	return warehouse.owner_action(action, params, owner)

#undef MERCHANT_MAX_WAREHOUSE_PROFIT
