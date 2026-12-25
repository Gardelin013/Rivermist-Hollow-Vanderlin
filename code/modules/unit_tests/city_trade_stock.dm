/datum/unit_test/city_trade_stock
	abstract_type = /datum/unit_test/city_trade_stock
	var/previous_flag
	var/mode_saved = FALSE

/datum/unit_test/city_trade_stock/Destroy()
	if(mode_saved)
		SStreasury.city_virtual_enabled = previous_flag
	return ..()

/datum/unit_test/city_trade_stock/proc/use_virtual_city(enabled)
	if(!mode_saved)
		previous_flag = SStreasury.city_virtual_enabled
		mode_saved = TRUE
	SStreasury.city_virtual_enabled = enabled

/datum/unit_test/city_trade_stock/amounts_and_limits/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/stone/stock = allocate(/datum/stock/stockpile/stone)
	TEST_ASSERT_EQUAL(stock.get_held_count(), initial(stock.held_items), "Virtual CITY starts with the declared initial count.")
	TEST_ASSERT(!length(stock.tracked_items) && !length(stock.pending_items), "Virtual CITY must not allocate an original for each starting unit.")

	stock.payout_price = 4
	TEST_ASSERT_EQUAL(stock.quote_deposit(3), 12, "All CITY units retain the advertised fixed payout.")
	TEST_ASSERT(!stock.set_city_limit(stock.get_held_count() - 1), "Lowering capacity below the existing quantity must fail.")
	TEST_ASSERT(stock.set_city_limit(stock.get_held_count() + 1), "A limit above existing stock is valid.")
	TEST_ASSERT(!stock.accepts_units(2), "A batch crossing the limit must be refused as one operation.")
	TEST_ASSERT(!stock.accepts_units(0.5), "Only positive whole units can enter CITY.")

	use_virtual_city(FALSE)
	var/datum/stock/stockpile/stone/legacy_stock = allocate(/datum/stock/stockpile/stone)
	var/obj/item/natural/stone/physical_stone = allocate(/obj/item/natural/stone)
	TEST_ASSERT(!legacy_stock.auto_eligible && !legacy_stock.update_auto_order_settings("enabled", TRUE), "Physical stock has no CITY auto-import policy.")
	TEST_ASSERT_EQUAL(jointext(rmh_city_category_labels(), ","), "Materials,Food,Ore", "Legacy category labels are unchanged.")
	var/previous = legacy_stock.get_held_count()
	TEST_ASSERT(legacy_stock.register_item(physical_stone), "Legacy round must still register physical items.")
	TEST_ASSERT_EQUAL(legacy_stock.get_held_count(), previous + 1, "The legacy branch reads physical stock.")

/datum/unit_test/city_trade_stock/stock_conservation/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/stone/stock = allocate(/datum/stock/stockpile/stone)
	var/obj/structure/fake_machine/stockpile/machine = allocate(/obj/structure/fake_machine/stockpile)
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/turf/destination = get_turf(machine)
	var/obj/item/natural/stone/original = allocate(/obj/item/natural/stone, destination, FALSE)
	var/opening_quantity = stock.get_held_count()
	var/opening_treasury = SStreasury.treasury_value
	TEST_ASSERT(!stock.deposit_units(original, customer, machine, TRUE), "Paid intake without a bank account must fail.")
	TEST_ASSERT(!QDELETED(original) && original.loc == destination, "Rejected payout leaves the original in place.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), opening_quantity, "Rejected payout must not change quantity.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, opening_treasury, "Rejected payout must not touch the Treasury.")

	original.name = "engraved stone"
	TEST_ASSERT(!stock.deposit_units(original, customer, machine, FALSE), "Distinctive goods cannot be converted into ordinary equivalents.")
	original.name = initial(original.name)
	original.throwforce++
	TEST_ASSERT(!stock.admission_units(original), "A stone with extra throwing damage must remain a physical original.")
	original.throwforce--
	TEST_ASSERT(stock.deposit_units(original, customer, machine, FALSE), "Donation accepts a standard resource without an account.")
	TEST_ASSERT(QDELETED(original), "Successful donation consumes the original exactly once.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), opening_quantity + 1, "Donation contributes one virtual unit.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, opening_treasury, "Donation does not touch the Treasury.")

	stock.remove_city_units(stock.get_city_amount() - 1)
	TEST_ASSERT(!stock.withdraw_city_unit(null), "Invalid destinations must fail without decrementing stock.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), 1, "A failed purchase leaves the last unit available.")
	var/obj/item/natural/stone/delivered = stock.withdraw_city_unit(destination)
	TEST_ASSERT(delivered && delivered.loc == destination, "A withdrawal produces the standard item exactly once.")
	TEST_ASSERT_EQUAL(delivered.name, initial(delivered.name), "A City stone must not roll a collectible or magical name.")
	TEST_ASSERT_EQUAL(delivered.throwforce, initial(delivered.throwforce), "Reselling City stone must not reroll increased throwforce.")
	TEST_ASSERT_EQUAL(stock.admission_units(delivered), 1, "The exact, normally scaled stone dispensed by City is a standard unit.")
	TEST_ASSERT(delivered.has_city_trade_origin(), "A City withdrawal marks the dispatched object before it enters the world.")
	TEST_ASSERT(!stock.withdraw_city_unit(destination), "A second withdrawal cannot buy the last unit again.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), 0, "Exhaustion should stop at zero.")

/obj/item/natural/stone/city_delivery_failure

/obj/item/natural/stone/city_delivery_failure/forceMove(atom/destination)
	return FALSE

/datum/unit_test/city_trade_stock/failed_delivery/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/stone/stock = allocate(/datum/stock/stockpile/stone)
	stock.item_type = /obj/item/natural/stone/city_delivery_failure
	stock.city_buckets["q1"]["type"] = stock.item_type
	var/initial_quantity = stock.get_held_count()
	TEST_ASSERT(!stock.withdraw_city_unit(run_loc_floor_bottom_left), "A failed move cannot confirm delivery.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), initial_quantity, "A failed move restores the reserved City unit.")

/datum/unit_test/city_trade_stock/teardown_refund/Run()
	var/obj/structure/fake_machine/stockpile_withdraw/machine = allocate(/obj/structure/fake_machine/stockpile_withdraw)
	var/turf/destination = get_turf(machine)
	var/datum/withdraw_tab/cash = machine.withdraw_tab
	cash.budget = 37
	cash.transaction_active = TRUE
	qdel(machine)
	TEST_ASSERT(!QDELETED(cash), "The cash datum must survive a terminal deletion during delivery.")
	TEST_ASSERT_EQUAL(cash.budget, 37, "Teardown must wait for the in-flight reservation.")
	cash.budget += 3
	cash.complete_transaction()
	TEST_ASSERT(QDELETED(cash), "The detached cash datum must be destroyed after settlement.")
	var/change = 0
	for(var/obj/item/coin/stack in destination)
		change += stack.get_real_price()
	TEST_ASSERT_EQUAL(change, 40, "Teardown returns the complete balance exactly once after a failed reservation.")

/datum/unit_test/city_trade_stock/paid_intake
	var/mob/recipient
	var/treasury_before
	var/finance_entries_before
	var/log_entries_before
	var/expenses_before
	var/list/stockpile_datums_before

/datum/unit_test/city_trade_stock/paid_intake/Destroy()
	if(stockpile_datums_before)
		SStreasury.stockpile_datums = stockpile_datums_before
	if(recipient)
		SStreasury.bank_accounts -= recipient
		if(recipient.mind)
			SStreasury.bank_account_owner_by_mind -= recipient.mind
		SStreasury.treasury_value = treasury_before
		SStreasury.finance_ledger.Cut(finance_entries_before + 1)
		SStreasury.log_entries.Cut(log_entries_before + 1)
		GLOB.vanderlin_round_stats[STATS_STOCKPILE_EXPANSES] = expenses_before
		recipient = null
	return ..()

/datum/unit_test/city_trade_stock/paid_intake/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/catalog/vegetable/wheat/stock = allocate(/datum/stock/stockpile/catalog/vegetable/wheat)
	stockpile_datums_before = SStreasury.stockpile_datums
	SStreasury.stockpile_datums = list(stock)
	var/obj/structure/fake_machine/stockpile/machine = allocate(/obj/structure/fake_machine/stockpile)
	recipient = allocate(/mob/living/carbon/human)
	var/obj/item/reagent_containers/food/snacks/produce/grain/wheat/original = allocate(/obj/item/reagent_containers/food/snacks/produce/grain/wheat, get_turf(machine))
	original.source_genetics = allocate(/datum/plant_genetics)
	original.source_genetics.yield_trait += 20
	original.set_quality(2)
	original.flags_1 |= ADMIN_SPAWNED_1
	var/opening_quantity = stock.get_held_count()
	treasury_before = SStreasury.treasury_value
	finance_entries_before = length(SStreasury.finance_ledger)
	log_entries_before = length(SStreasury.log_entries)
	expenses_before = GLOB.vanderlin_round_stats[STATS_STOCKPILE_EXPANSES]
	SStreasury.bank_accounts[recipient] = 3
	SStreasury.treasury_value = SStreasury.city_intake_reserve + 10
	stock.payout_price = 4
	TEST_ASSERT(recipient.put_in_active_hand(original), "The seller holds harvested wheat.")
	TEST_ASSERT(machine.attackby(original, recipient, list()), "Applying a fresh harvest to the terminal should handle the sale.")
	TEST_ASSERT(QDELETED(original), "The stockpile accepts the harvested original despite normal quality and trait variation.")
	TEST_ASSERT(!stock.deposit_units(original, recipient, machine, TRUE), "A consumed item cannot be submitted again.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, SStreasury.city_intake_reserve + 5, "The Treasury is debited exactly the quoted amount.")
	TEST_ASSERT_EQUAL(SStreasury.bank_accounts[recipient], 8, "The account is credited exactly once.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), opening_quantity + 1, "The original funds only one virtual unit.")
	var/obj/item/reagent_containers/food/snacks/produce/grain/wheat/withdrawn = allocate(/obj/item/reagent_containers/food/snacks/produce/grain/wheat, get_turf(machine))
	withdrawn.mark_city_trade_origin()
	TEST_ASSERT(!stock.deposit_units(withdrawn, recipient, machine, TRUE), "Paid intake rejects a purchased City good even with an affordable, valid account.")
	TEST_ASSERT(!QDELETED(withdrawn), "A rejected paid submission leaves the original intact.")
	TEST_ASSERT(stock.deposit_units(withdrawn, recipient, machine, FALSE), "City-origin goods can still be donated.")
	TEST_ASSERT_EQUAL(stock.city_buckets["q1"]["imported"], 1, "A returned City resource keeps its trade provenance in the stock balance.")
	TEST_ASSERT_EQUAL(stock.city_buckets["q1"]["cost"], 0, "A donation does not mint a paid export cost basis.")
	TEST_ASSERT_EQUAL(SStreasury.bank_accounts[recipient], 8, "Donating a City good does not pay another bounty.")

	SStreasury.treasury_value = SStreasury.city_intake_reserve + 20
	var/obj/item/held = allocate(stock.item_type, get_turf(machine))
	TEST_ASSERT(recipient.put_in_active_hand(held), "The seller holds an unrelated original during bulk intake.")
	var/obj/item/first_floor_good = allocate(stock.item_type, get_turf(machine))
	var/obj/item/second_floor_good = allocate(stock.item_type, get_turf(machine))
	TEST_ASSERT_EQUAL(machine.attackby_secondary(held, recipient, list()), SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN, "Right-click with an occupied hand should perform a floor sale.")
	TEST_ASSERT(QDELETED(first_floor_good) && QDELETED(second_floor_good), "Bulk intake accepts both eligible originals on the terminal's tile.")
	TEST_ASSERT_EQUAL(recipient.get_active_held_item(), held, "Right-click only sells from the floor.")
	TEST_ASSERT_EQUAL(SStreasury.bank_accounts[recipient], 16, "Bulk intake pays for both floor goods.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), opening_quantity + 4, "Both floor goods are added to stock.")

	var/datum/stock/stockpile/catalog/material/fibers/fibers = allocate(/datum/stock/stockpile/catalog/material/fibers)
	SStreasury.stockpile_datums += fibers
	var/obj/item/natural/bundle/fibers/bundle = allocate(/obj/item/natural/bundle/fibers, get_turf(machine))
	bundle.amount = 5
	TEST_ASSERT(fibers.set_city_limit(12), "A fixture cap leaves space for two fibers.")
	TEST_ASSERT(machine.city_intake(bundle, recipient, TRUE), "The terminal takes the units that fit.")
	TEST_ASSERT(!QDELETED(bundle) && bundle.amount == 3 && bundle.loc == get_turf(machine), "The three unsold fibers stay in their bundle.")
	TEST_ASSERT_EQUAL(fibers.get_city_amount(), 12, "Exactly two units enter stock.")
	TEST_ASSERT_EQUAL(SStreasury.bank_accounts[recipient], 18, "Only the two accepted fibers are paid for.")
	TEST_ASSERT(fibers.set_city_limit(14), "Open room for two more fibers.")
	TEST_ASSERT(machine.city_intake(bundle, recipient, TRUE), "The next partial sale also succeeds.")
	var/obj/item/natural/fibers/remaining = locate() in get_turf(machine)
	TEST_ASSERT(QDELETED(bundle) && remaining, "One remaining fiber returns as a loose original.")
	TEST_ASSERT_EQUAL(SStreasury.bank_accounts[recipient], 20, "The seller receives payment for four fibers.")

	for(var/stock_path in list(/datum/stock/stockpile/catalog/refined/plank, /datum/stock/stockpile/catalog/refined/stoneblock))
		var/datum/stock/stockpile/catalog/refined/material = allocate(stock_path)
		SStreasury.stockpile_datums += material
		var/obj/item/natural/single = allocate(material.item_type, get_turf(machine))
		var/obj/item/natural/bundle/stack = allocate(single.bundletype, get_turf(machine))
		stack.amount = stack.maxamount
		stack.update_bundle()
		var/units = 1 + stack.amount
		var/balance = SStreasury.bank_accounts[recipient]
		SStreasury.treasury_value = SStreasury.city_intake_reserve + 100
		TEST_ASSERT(machine.city_intake(single, recipient, TRUE), "[material.name] is accepted loose.")
		TEST_ASSERT(machine.city_intake(stack, recipient, TRUE), "[material.name] is accepted in a full bundle.")
		TEST_ASSERT_EQUAL(material.get_city_amount(), 4 + units, "[material.name] counts every unit exactly once.")
		TEST_ASSERT_EQUAL(SStreasury.bank_accounts[recipient], balance + 3 * units, "[material.name] pays per unit.")
		var/obj/item/purchase = material.withdraw_city_unit(get_turf(machine))
		TEST_ASSERT_NOTNULL(purchase, "[material.name] can be withdrawn.")
		TEST_ASSERT(!machine.city_intake(purchase, recipient, TRUE), "The terminal refuses to buy back [material.name].")
		qdel(purchase)

/datum/unit_test/city_trade_stock/item_normalization/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/grain/grain = allocate(/datum/stock/stockpile/grain)
	var/obj/item/reagent_containers/food/snacks/produce/grain/wheat/wheat = allocate(/obj/item/reagent_containers/food/snacks/produce/grain/wheat)
	TEST_ASSERT_EQUAL(grain.admission_units(wheat), 1, "An untouched wheat grain is an ordinary unit.")
	wheat.reagents.remove_reagent(/datum/reagent/consumable/nutriment, 1)
	TEST_ASSERT(!grain.admission_units(wheat), "Grain with reduced nutriment cannot be refreshed by City stock.")
	wheat.reagents.add_reagent(/datum/reagent/consumable/nutriment, 1)
	wheat.reagents.add_reagent(/datum/reagent/water, 1)
	TEST_ASSERT(!grain.admission_units(wheat), "Grain with an additional reagent cannot enter City stock.")
	wheat.reagents.remove_reagent(/datum/reagent/water, 1)
	TEST_ASSERT_EQUAL(grain.admission_units(wheat), 1, "Restoring the original reagent composition makes grain eligible again.")
	wheat.update_integrity(wheat.max_integrity - 1)
	TEST_ASSERT(!grain.admission_units(wheat), "The scaled maximum must not hide damage.")
	wheat.update_integrity(wheat.max_integrity)
	wheat.modify_max_integrity(wheat.max_integrity + 1)
	wheat.update_integrity(wheat.max_integrity)
	TEST_ASSERT(!grain.admission_units(wheat), "An enhanced maximum must not be accepted as ordinary integrity.")
	wheat.modify_max_integrity(wheat.max_integrity - 1)
	wheat.update_integrity(wheat.max_integrity)
	wheat.bitecount = 1
	TEST_ASSERT(!grain.admission_units(wheat), "Bitten food must not be refreshed by virtual stock.")
	wheat.bitecount = 0
	wheat.source_genetics = allocate(/datum/plant_genetics)
	wheat.source_genetics.variety_name = "test cultivar"
	TEST_ASSERT(!grain.admission_units(wheat), "A named cultivar must remain a physical original.")

	var/datum/stock/stockpile/salt/salt_stock = allocate(/datum/stock/stockpile/salt)
	var/obj/item/reagent_containers/powder/salt/salt = allocate(/obj/item/reagent_containers/powder/salt)
	TEST_ASSERT_EQUAL(salt_stock.admission_units(salt), 1, "A standard powder with declared reagents should be accepted.")
	salt.reagents.clear_reagents()
	TEST_ASSERT(!salt_stock.admission_units(salt), "An emptied powder must not be refilled by virtual stock.")

	var/datum/stock/stockpile/cloth/cloth = allocate(/datum/stock/stockpile/cloth)
	var/obj/item/natural/bundle/cloth/bundle = allocate(/obj/item/natural/bundle/cloth)
	TEST_ASSERT_EQUAL(cloth.admission_units(bundle), bundle.amount, "A valid bundle is counted in commodity units.")
	bundle.amount = 0
	TEST_ASSERT(!cloth.admission_units(bundle), "Invalid bundle counts must be rejected.")

/datum/unit_test/city_trade_stock/daily_import
	var/list/previous_settings

/datum/unit_test/city_trade_stock/daily_import/Destroy()
	if(previous_settings)
		SStreasury.stockpile_datums = previous_settings["stocks"]
		SStreasury.city_auto_import_history = previous_settings["history"]
		SStreasury.city_auto_import_enabled = previous_settings["enabled"]
		SStreasury.city_auto_import_reserve = previous_settings["reserve"]
		SStreasury.city_auto_import_cap = previous_settings["cap"]
		SStreasury.city_auto_import_spent = previous_settings["spent"]
		SStreasury.city_auto_import_day = previous_settings["day"]
		SStreasury.treasury_value = previous_settings["treasury"]
		SStreasury.queens_tax = previous_settings["queens_tax"]
		SStreasury.finance_ledger.Cut(previous_settings["finance_length"] + 1)
		SStreasury.log_entries.Cut(previous_settings["log_length"] + 1)
		GLOB.vanderlin_round_stats[STATS_STOCKPILE_IMPORTS_VALUE] = previous_settings["import_stats"]
	return ..()

/datum/unit_test/city_trade_stock/daily_import/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/catalog/material/clay/stock = allocate(/datum/stock/stockpile/catalog/material/clay)
	var/datum/stock/stockpile/catalog/refined/plank/planks = allocate(/datum/stock/stockpile/catalog/refined/plank)
	var/datum/stock/stockpile/catalog/refined/stoneblock/blocks = allocate(/datum/stock/stockpile/catalog/refined/stoneblock)
	previous_settings = list(
		"stocks" = SStreasury.stockpile_datums,
		"history" = SStreasury.city_auto_import_history,
		"enabled" = SStreasury.city_auto_import_enabled,
		"reserve" = SStreasury.city_auto_import_reserve,
		"cap" = SStreasury.city_auto_import_cap,
		"spent" = SStreasury.city_auto_import_spent,
		"day" = SStreasury.city_auto_import_day,
		"treasury" = SStreasury.treasury_value,
		"queens_tax" = SStreasury.queens_tax,
		"finance_length" = length(SStreasury.finance_ledger),
		"log_length" = length(SStreasury.log_entries),
		"import_stats" = GLOB.vanderlin_round_stats[STATS_STOCKPILE_IMPORTS_VALUE],
	)
	SStreasury.stockpile_datums = list(stock, planks, blocks)
	SStreasury.city_auto_import_history = null
	SStreasury.city_auto_import_enabled = TRUE
	SStreasury.city_auto_import_reserve = 0
	SStreasury.city_auto_import_cap = 0
	SStreasury.city_auto_import_day = 0
	SStreasury.treasury_value = 200
	SStreasury.queens_tax = 0.15
	TEST_ASSERT_EQUAL(stock.quote_city_import(stock.importexport_amt), 23, "A clay import quotes one full lot at its published baseline.")
	TEST_ASSERT_EQUAL(stock.quote_city_import(2, automatic = TRUE), 5, "Automatic clay orders round partial lot costs up.")
	TEST_ASSERT(stock.update_auto_order_settings("enabled", TRUE), "A registered raw material can opt in.")
	TEST_ASSERT(stock.set_city_limit(stock.get_held_count() + 1), "Leave room for only one unit.")
	var/stock_before = stock.get_held_count()
	SStreasury.run_city_auto_import(1)
	TEST_ASSERT_EQUAL(stock.get_held_count(), stock_before, "The daily cap prevents an automatic import.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, 200, "Skipped orders spend nothing.")

	SStreasury.city_auto_import_cap = 100
	SStreasury.run_city_auto_import(1)
	TEST_ASSERT_EQUAL(stock.get_held_count(), stock_before, "The same dawn cannot be processed twice.")
	SStreasury.run_city_auto_import(2)
	TEST_ASSERT_EQUAL(stock.get_held_count(), stock.city_limit, "Only the unit within remaining capacity is imported.")
	TEST_ASSERT(SStreasury.city_auto_import_spent > 0, "A partial order must have a positive price.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, 200 - SStreasury.city_auto_import_spent, "The delivered import is charged exactly once.")

	SStreasury.city_auto_import_reserve = SStreasury.treasury_value
	stock.city_limit++
	SStreasury.run_city_auto_import(3)
	TEST_ASSERT_EQUAL(stock.get_held_count(), stock_before + 1, "The protected Treasury reserve prevents another order.")

	TEST_ASSERT_EQUAL(planks.get_city_amount(), 4, "A disabled product is skipped even when funds are available.")
	TEST_ASSERT(stock.update_auto_order_settings("enabled", FALSE), "The steward can disable one product.")
	TEST_ASSERT(planks.update_auto_order_settings("floor", 7) && planks.update_auto_order_settings("batch", 2), "The steward can set an individual target and batch.")
	TEST_ASSERT(!planks.update_auto_order_settings("floor", 41) && !planks.update_auto_order_settings("batch", 11), "Out-of-range settings are rejected.")
	TEST_ASSERT(planks.update_auto_order_settings("enabled", TRUE) && blocks.update_auto_order_settings("enabled", TRUE), "Both new products can opt in.")
	SStreasury.city_auto_import_reserve = 0
	SStreasury.city_auto_import_enabled = FALSE
	var/funds = SStreasury.treasury_value
	SStreasury.run_city_auto_import(4)
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, funds, "The global switch prevents all purchases.")
	SStreasury.city_auto_import_enabled = TRUE
	SStreasury.run_city_auto_import(4)
	TEST_ASSERT_EQUAL(stock.get_city_amount(), stock_before + 1, "Disabling clay stops its purchases.")
	TEST_ASSERT_EQUAL(planks.get_city_amount(), 6, "Planks use the configured batch.")
	TEST_ASSERT_EQUAL(blocks.get_city_amount(), 9, "Stone blocks retain their own batch.")
	TEST_ASSERT_EQUAL(SStreasury.city_auto_import_spent, 33, "Both partial orders count towards the daily budget.")
	SStreasury.run_city_auto_import(5)
	TEST_ASSERT_EQUAL(planks.get_city_amount(), 7, "The next order stops at the configured target.")
	TEST_ASSERT_EQUAL(blocks.get_city_amount(), 10, "The default target remains independent.")
	TEST_ASSERT_EQUAL(SStreasury.city_auto_import_spent, 10, "Daily spending resets before the next pair of orders.")

/datum/unit_test/city_trade_stock/remote_market
	var/list/previous_finance

/datum/unit_test/city_trade_stock/remote_market/Destroy()
	if(previous_finance)
		SStreasury.treasury_value = previous_finance["treasury"]
		SStreasury.queens_tax = previous_finance["queens_tax"]
		SStreasury.finance_ledger.Cut(previous_finance["finance_length"] + 1)
		SStreasury.log_entries.Cut(previous_finance["log_length"] + 1)
		GLOB.vanderlin_round_stats[STATS_STOCKPILE_IMPORTS_VALUE] = previous_finance["import_stats"]
		GLOB.vanderlin_round_stats[STATS_STOCKPILE_EXPORTS_VALUE] = previous_finance["export_stats"]
	return ..()

/datum/unit_test/city_trade_stock/remote_market/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/wood/stock = allocate(/datum/stock/stockpile/wood)
	previous_finance = list(
		"treasury" = SStreasury.treasury_value,
		"queens_tax" = SStreasury.queens_tax,
		"finance_length" = length(SStreasury.finance_ledger),
		"log_length" = length(SStreasury.log_entries),
		"import_stats" = GLOB.vanderlin_round_stats[STATS_STOCKPILE_IMPORTS_VALUE],
		"export_stats" = GLOB.vanderlin_round_stats[STATS_STOCKPILE_EXPORTS_VALUE],
	)
	SStreasury.queens_tax = 0.15
	SStreasury.treasury_value = 200
	stock.remove_city_units(stock.get_city_amount())
	stock.demand = 10
	var/quantity = stock.importexport_amt
	var/import_price = stock.quote_city_import(quantity)
	TEST_ASSERT(!stock.import_city_units(0, import_price), "Zero quantity cannot charge for a manual import.")
	TEST_ASSERT(!stock.import_city_units(quantity - 1, import_price), "A manual import cannot forge a smaller quantity.")
	TEST_ASSERT(!stock.import_city_units(quantity, import_price - 1), "A stale or forged manual price cannot purchase stock.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, 200, "Rejected imports have no monetary side effects.")

	TEST_ASSERT(stock.import_city_units(quantity, import_price), "A valid ordinary manual batch settles immediately.")
	TEST_ASSERT_EQUAL(stock.get_held_count(), quantity, "A paid batch enters the numeric stock.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, 200 - import_price, "The treasury pays exactly the quoted price.")
	stock.demand = 200
	var/market_price = stock.get_export_price()
	var/export_price = stock.quote_city_export(quantity)
	TEST_ASSERT(market_price > import_price, "The fixture must exercise a demand change large enough to expose arbitrage.")
	TEST_ASSERT_EQUAL(export_price, import_price, "Remote re-export cannot pay above the imported batch's actual cost.")
	TEST_ASSERT(!stock.export_city_batch(quantity - 1, export_price), "Export rejects a forged smaller quantity.")
	TEST_ASSERT(!stock.export_city_batch(quantity, market_price), "The current market price alone cannot bypass the paid-cost limit.")
	TEST_ASSERT(stock.export_city_batch(quantity, export_price), "Export accepts its published, cost-limited lot quote.")
	TEST_ASSERT_EQUAL(SStreasury.treasury_value, 200, "A remote round trip at later high demand cannot mint treasury funds.")
	TEST_ASSERT_EQUAL(stock.city_buckets["q1"]["imported"], 0, "The exported lot leaves no imported units.")
	TEST_ASSERT_EQUAL(stock.city_buckets["q1"]["cost"], 0, "The exported lot leaves no usable cost basis.")

	for(var/stock_path in list(/datum/stock/stockpile/catalog/refined/plank, /datum/stock/stockpile/catalog/refined/stoneblock))
		var/datum/stock/stockpile/catalog/refined/material = allocate(stock_path)
		TEST_ASSERT(material.import_city_units(10, 46), "[material.name] imports at the taxed lot price.")
		TEST_ASSERT_EQUAL(material.get_city_amount(), 14, "The full imported lot is available.")
		TEST_ASSERT(material.export_city_batch(10, 34), "[material.name] exports at the taxed lot price.")
		TEST_ASSERT_EQUAL(material.get_city_amount(), 4, "Trading a full lot preserves the opening balance.")

/datum/unit_test/city_trade_stock/catalog_and_factories/Run()
	use_virtual_city(TRUE)
	var/total_units = 0
	var/total_limit = 0
	var/list/categories = rmh_city_category_labels()
	TEST_ASSERT(("Raw Materials" in categories) && ("Refined Materials" in categories), "CITY publishes both material categories.")
	var/list/paths = list()
	for(var/datum/stock/stockpile/catalog/stock_path as anything in subtypesof(/datum/stock/stockpile/catalog))
		if(!initial(stock_path.item_type))
			continue
		var/datum/stock/stockpile/catalog/stock = allocate(stock_path)
		TEST_ASSERT(!(stock.item_type in paths), "Every CITY item appears once in the canonical catalogue.")
		paths += stock.item_type
		total_units += stock.get_city_amount()
		total_limit += stock.city_limit
		TEST_ASSERT(stock.auto_eligible && !stock.auto_enabled, "[stock.name] is configurable but starts disabled.")
		TEST_ASSERT_EQUAL(stock.auto_batch, min(5, stock.importexport_amt, stock.city_limit), "[stock.name] starts with a valid batch.")
		TEST_ASSERT_EQUAL(stock.auto_floor, min(10, stock.city_limit), "[stock.name] starts with a valid target.")
		TEST_ASSERT(stock.update_auto_order_settings("enabled", TRUE), "[stock.name] accepts the steward's auto-import setting.")
		if(istype(stock, /datum/stock/stockpile/catalog/material))
			TEST_ASSERT_EQUAL(stock.city_category, "Raw Materials", "Raw materials use the public category name.")
		if(istype(stock, /datum/stock/stockpile/catalog/refined))
			TEST_ASSERT_EQUAL(stock.city_category, "Refined Materials", "Refined materials use the public category name.")
		for(var/quality in stock.city_min_quality to stock.city_max_quality)
			var/obj/item/sample = rmh_city_create_unit(stock.item_type, quality)
			if(!sample)
				TEST_FAIL("[stock.name] q[quality] has no factory output.")
				continue
			if(sample.recipe_quality != quality || !stock.admission_units(sample))
				TEST_FAIL("[stock.name] q[quality] has an inadmissible factory state.")
			qdel(sample)
	TEST_ASSERT_EQUAL(length(paths), 83, "The catalogue contains 83 unique goods.")
	TEST_ASSERT_EQUAL(total_units, 294, "Roundstart stock is 294 units of base quality.")
	TEST_ASSERT_EQUAL(total_limit, 2744, "Shared city caps total 2744 units.")
	var/datum/stock/stockpile/stone/unregistered = allocate(/datum/stock/stockpile/stone)
	TEST_ASSERT(!unregistered.auto_eligible && !unregistered.update_auto_order_settings("enabled", TRUE), "Unknown CITY categories cannot opt in.")
	TEST_ASSERT_NULL(unregistered.quote_city_import(1, automatic = TRUE), "Unknown categories have no automatic quote.")

/datum/unit_test/city_trade_stock/quality_buckets/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/catalog/vegetable/wheat/stock = allocate(/datum/stock/stockpile/catalog/vegetable/wheat)
	var/obj/structure/fake_machine/stockpile/machine = allocate(/obj/structure/fake_machine/stockpile)
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/turf/destination = get_turf(machine)
	var/obj/item/reagent_containers/food/snacks/produce/grain/wheat/wheat = allocate(stock.item_type, destination)
	wheat.set_quality(2)
	wheat.warming = -100
	TEST_ASSERT_EQUAL(stock.admission_units(wheat), 1, "The temperature timer does not exclude nonperishable wheat.")
	var/datum/stock/stockpile/catalog/fruit/apple/apple_stock = allocate(/datum/stock/stockpile/catalog/fruit/apple)
	var/obj/item/reagent_containers/food/snacks/produce/fruit/apple/apple = allocate(apple_stock.item_type)
	apple.warming = -apple.rotprocess
	TEST_ASSERT_EQUAL(apple_stock.admission_units(apple), 1, "Fresh stock at the rot boundary is still eligible.")
	apple.warming--
	TEST_ASSERT_EQUAL(apple_stock.admission_units(apple), 0, "Expired stock is ineligible before its processing tick.")
	wheat.warming = 100
	TEST_ASSERT(stock.set_quality_limit("q2", 0), "An empty quality can be closed.")
	TEST_ASSERT(!stock.deposit_units(wheat, customer, machine, FALSE), "Closing the quality preserves the rejected original.")
	TEST_ASSERT(stock.set_quality_limit("q2", 2), "An empty quality can be reopened.")
	TEST_ASSERT(stock.deposit_units(wheat, customer, machine, FALSE), "Fresh warm wheat can enter its own bucket.")
	TEST_ASSERT_EQUAL(stock.get_city_amount(), 15, "Depositing second-tier wheat leaves the baseline amount.")
	TEST_ASSERT_EQUAL(stock.get_city_amount("q2"), 1, "The second-tier bucket contains the donation.")
	TEST_ASSERT_EQUAL(stock.city_buy_price(2), 5, "Quality pricing rounds each unit upward.")
	TEST_ASSERT_EQUAL(stock.city_payout(2), 2, "Quality payout rounds per unit.")
	TEST_ASSERT(!stock.set_quality_limit("q0", 2), "A nonexistent grade cannot be configured.")
	TEST_ASSERT(!stock.withdraw_city_unit(destination, "q99"), "An invented variant cannot withdraw anything.")
	TEST_ASSERT(stock.set_city_limit(16), "The general cap may equal the combined stock.")
	TEST_ASSERT(!stock.accepts_units(1, 2), "A quality cap cannot override the general cap.")
	stock.city_buckets["q1"]["imported"] = 2
	stock.city_buckets["q1"]["cost"] = 7
	var/obj/item/item = stock.withdraw_city_unit(destination, "q2")
	TEST_ASSERT_NOTNULL(item, "The requested quality can be withdrawn.")
	TEST_ASSERT_EQUAL(item.recipe_quality, 2, "Quality survives the round trip.")
	TEST_ASSERT_EQUAL(stock.get_city_amount(), 15, "Second-tier withdrawals do not consume base stock.")
	TEST_ASSERT_EQUAL(stock.city_buckets["q1"]["cost"], 7, "Withdrawing q2 does not touch the cost basis of base quality.")
	TEST_ASSERT_EQUAL(stock.get_city_amount("q2"), 0, "The last second-tier unit empties its own bucket.")
	TEST_ASSERT_EQUAL(stock.get_quality_limit(2), 2, "The quality cap survives an empty bucket.")
	qdel(item)

/datum/unit_test/city_trade_stock/refined_origin/Run()
	use_virtual_city(TRUE)
	var/turf/destination = run_loc_floor_bottom_left
	var/datum/stock/stockpile/catalog/material/gold_ore/stock = allocate(/datum/stock/stockpile/catalog/material/gold_ore)
	stock.city_buckets["q1"]["amount"] = 1
	stock.city_amount = 1
	var/obj/item/ore/gold/ore = stock.withdraw_city_unit(destination)
	TEST_ASSERT_NOTNULL(ore, "The City dispenses gold ore.")
	TEST_ASSERT(rmh_trade_has_city_cargo(ore), "The ore cannot be exported.")
	var/list/refined_goods = list(
		/datum/stock/stockpile/catalog/refined/glass = /obj/item/natural/glass,
		/datum/stock/stockpile/catalog/refined/plank = /obj/item/natural/wood/plank,
		/datum/stock/stockpile/catalog/refined/stoneblock = /obj/item/natural/stoneblock,
		/datum/stock/stockpile/catalog/refined/iron_ingot = /obj/item/ingot/iron,
	)
	for(var/stock_path in refined_goods)
		var/datum/stock/stockpile/catalog/refined/material = allocate(stock_path)
		var/obj/item/product = material.withdraw_city_unit(destination)
		TEST_ASSERT_NOTNULL(product, "The City dispenses [material.name].")
		TEST_ASSERT_EQUAL(product.type, refined_goods[stock_path], "[material.name] issues the registered item.")
		TEST_ASSERT(rmh_trade_has_city_cargo(product), "City-issued [material.name] cannot be resold.")
		TEST_ASSERT_EQUAL(product.city_origin_for_refining(), ore.city_origin_for_refining(), "[material.name] shares the refining restriction of smeltable ore.")
		qdel(product)
	var/obj/item/ore/dust/gold/dust = allocate(/obj/item/ore/dust/gold)
	dust.inherit_city_trade_origin(ore)
	TEST_ASSERT_EQUAL(dust.city_origin_for_refining(), ore.city_origin_for_refining(), "Grinding City ore retains the refining source.")
	var/obj/machinery/light/fueled/smelter/furnace = allocate(/obj/machinery/light/fueled/smelter, destination)
	ore.forceMove(furnace)
	furnace.ore[ore] = 2
	furnace.cooking = 20
	furnace.process()
	var/obj/item/ingot/gold/metal = locate() in furnace
	TEST_ASSERT_NOTNULL(metal, "The stone furnace produces an ingot.")
	TEST_ASSERT(rmh_trade_has_city_cargo(metal), "The ingot remains restricted before forging.")
	furnace.ore -= metal

	var/mob/living/carbon/human/smith = allocate(/mob/living/carbon/human)
	var/obj/machinery/anvil/anvil = allocate(/obj/machinery/anvil, destination)
	metal.forceMove(anvil)
	anvil.hingot = metal
	metal.currecipe = new /datum/anvil_recipe/tools/gold/platter(metal)
	anvil.complete_recipe(smith, 60)
	TEST_ASSERT(!QDELETED(metal) && metal.has_city_trade_origin(), "An unfinished recipe preserves both the ingot and its restriction.")
	var/forge_origin = metal.city_origin_for_forging()
	metal.currecipe.progress = 100
	anvil.complete_recipe(smith, 60)
	TEST_ASSERT(QDELETED(metal), "Completing the recipe consumes the original ingot.")
	var/list/plates = list()
	for(var/obj/item/plate/gold/plate in destination)
		plates += plate
	TEST_ASSERT_EQUAL(length(plates), 2, "Both platters are produced by the real anvil recipe.")
	var/obj/item/bin/quench_bin = allocate(/obj/item/bin)
	quench_bin.reagents.add_reagent(/datum/reagent/water, 10)
	for(var/obj/item/plate/gold/plate as anything in plates)
		TEST_ASSERT(rmh_trade_has_city_cargo(plate), "Unfinished platters remain restricted.")
		TEST_ASSERT(quench_bin.quench(plate, smith), "The normal quenching action completes each platter.")
		TEST_ASSERT(!rmh_trade_has_city_cargo(plate), "The Navigator accepts the finished platter's provenance.")
	var/obj/item/plate/gold/first = plates[1]
	var/obj/item/ingot/gold/salvaged = allocate(/obj/item/ingot/gold)
	salvaged.apply_city_refining_origin(first.city_origin_for_refining())
	TEST_ASSERT(salvaged.has_city_trade_origin(), "Returning the finished item to raw metal restores provenance.")
	first.apply_city_forging_origin(forge_origin | salvaged.city_origin_for_forging())
	first.add_quench_requirement("anvil")
	first.remove_quench("anvil")
	TEST_ASSERT(first.has_city_trade_origin(), "Quenching cannot clear an independent provenance restriction.")
	for(var/obj/item/plate/gold/plate as anything in plates)
		qdel(plate)

/datum/unit_test/city_trade_stock/special_goods/Run()
	use_virtual_city(TRUE)
	var/datum/stock/stockpile/catalog/seafood/carp/fish_stock = allocate(/datum/stock/stockpile/catalog/seafood/carp)
	var/obj/item/reagent_containers/food/snacks/fish/fish = allocate(fish_stock.item_type, null, FALSE)
	fish.fish_traits |= /datum/fish_trait/wary
	fish.apply_traits(FALSE)
	fish.update_size_and_weight()
	TEST_ASSERT_EQUAL(fish_stock.admission_units(fish), 1, "An untouched spawned fish can be sold alive.")
	fish.update_size_and_weight(fish.average_size - 10, fish.average_weight - 100)
	fish.set_quality(2)
	TEST_ASSERT_EQUAL(fish_stock.admission_units(fish), 1, "A small catch can be sold alive.")
	var/datum/stock/stockpile/catalog/animal/egg/egg_stock = allocate(/datum/stock/stockpile/catalog/animal/egg)
	var/obj/item/reagent_containers/food/snacks/egg/egg = allocate(egg_stock.item_type)
	egg.fertile = TRUE
	TEST_ASSERT(!egg_stock.admission_units(egg), "The stockpile cannot accept fertilized eggs.")
	var/datum/stock/stockpile/catalog/alchemy/small_mana_crystal/crystal_stock = allocate(/datum/stock/stockpile/catalog/alchemy/small_mana_crystal)
	var/obj/item/mana_battery/mana_crystal/small/crystal = allocate(crystal_stock.item_type)
	crystal.mana_pool.amount = crystal.mana_pool.maximum_mana_capacity
	TEST_ASSERT(!crystal_stock.admission_units(crystal), "CITY cannot silently discard a crystal's stored mana.")
	var/datum/stock/stockpile/catalog/material/fur/fur_stock = allocate(/datum/stock/stockpile/catalog/material/fur)
	var/obj/item/natural/fur/fox/fur = allocate(/obj/item/natural/fur/fox)
	TEST_ASSERT_EQUAL(fur_stock.admission_units(fur), 1, "The canonical Fur entry accepts a real matching subtype.")
	var/obj/structure/fake_machine/stockpile/machine = allocate(/obj/structure/fake_machine/stockpile)
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/turf/destination = get_turf(machine)
	fish.forceMove(destination)
	var/caught_size = fish.size
	var/caught_weight = fish.weight
	TEST_ASSERT(fish_stock.deposit_units(fish, customer, machine, FALSE), "The live catch enters its grade bucket.")
	var/obj/item/reagent_containers/food/snacks/fish/withdrawn_fish = fish_stock.withdraw_city_unit(destination, "q2")
	TEST_ASSERT_NOTNULL(withdrawn_fish, "The catch can be withdrawn.")
	TEST_ASSERT_EQUAL(withdrawn_fish.status, FISH_DEAD, "Virtual stock cannot release live fish.")
	TEST_ASSERT_EQUAL(withdrawn_fish.size, caught_size, "The catch is not upgraded in size.")
	TEST_ASSERT_EQUAL(withdrawn_fish.weight, caught_weight, "The catch is not upgraded in weight.")
	TEST_ASSERT(/datum/fish_trait/wary in withdrawn_fish.fish_traits, "The catch retains its naturally occurring trait.")
	qdel(withdrawn_fish)
	var/obj/item/reagent_containers/food/snacks/fish/large_fish = allocate(fish_stock.item_type, null, FALSE)
	large_fish.apply_traits(FALSE)
	large_fish.update_size_and_weight()
	large_fish.update_size_and_weight(large_fish.average_size + 20, large_fish.average_weight + 900)
	TEST_ASSERT_EQUAL(fish_stock.admission_units(large_fish), 1, "A larger catch has the correct scaled reagents.")
	large_fish.bites_amount = 1
	TEST_ASSERT(!fish_stock.admission_units(large_fish), "The terminal refuses partially eaten fish.")
	large_fish.bites_amount = 0
	large_fish.fish_traits |= /datum/fish_trait/treasure_hunter
	TEST_ASSERT(!fish_stock.admission_units(large_fish), "Stockpile delivery cannot reset treasure-bearing fish.")

	var/datum/stock/stockpile/catalog/animal/bone/bone_stock = allocate(/datum/stock/stockpile/catalog/animal/bone)
	var/datum/stock/stockpile/catalog/alchemy/bone/tail_stock = allocate(/datum/stock/stockpile/catalog/alchemy/bone)
	var/obj/item/natural/bundle/bone/bones = allocate(/obj/item/natural/bundle/bone)
	var/obj/item/alch/bone/tail = allocate(/obj/item/alch/bone)
	TEST_ASSERT_EQUAL(bone_stock.admission_units(bones), 2, "Animal stock accepts ordinary bone bundles.")
	TEST_ASSERT(!tail_stock.admission_units(bones) && !bone_stock.admission_units(tail), "The two stocks cannot accept each other's items.")
	TEST_ASSERT_EQUAL(tail_stock.admission_units(tail), 1, "Alchemy stock accepts tail bones.")
	TEST_ASSERT(!length(bone_stock.city_quality_settings()) && !bone_stock.set_quality_limit("q1", 0), "Base-only goods have only the main cap.")
	fur.forceMove(destination)
	TEST_ASSERT(fur_stock.deposit_units(fur, customer, machine, FALSE), "Fur enters its concrete subtype bucket.")
	var/list/variants = fur_stock.city_variant_rows(TRUE)
	var/list/fox_row = variants[1]
	TEST_ASSERT_EQUAL(fox_row["name"], "Fox fur", "The concrete subtype is named in the catalogue.")
	TEST_ASSERT_NULL(fox_row["grade"], "A subtype row does not pretend to be a grade.")
	var/obj/item/recovered_fur = fur_stock.withdraw_city_unit(destination, "q1:[/obj/item/natural/fur/fox]")
	TEST_ASSERT(istype(recovered_fur, /obj/item/natural/fur/fox), "The recovered fur keeps the original subtype.")
	qdel(recovered_fur)
	var/datum/stock/stockpile/catalog/material/clay/clay_stock = allocate(/datum/stock/stockpile/catalog/material/clay)
	var/obj/item/natural/clay/porcelain = allocate(/obj/item/natural/clay, destination, /datum/material/clay/porcelain)
	TEST_ASSERT(clay_stock.deposit_units(porcelain, customer, machine, FALSE), "Normal porcelain clay enters the catalogue.")
	var/obj/item/natural/clay/recovered_clay = clay_stock.withdraw_city_unit(destination, "q1:[/datum/material/clay/porcelain]")
	TEST_ASSERT_NOTNULL(recovered_clay, "Porcelain can be purchased explicitly.")
	TEST_ASSERT_EQUAL(recovered_clay.main_material, /datum/material/clay/porcelain, "The material survives delivery.")
	qdel(recovered_clay)
	var/datum/stock/stockpile/catalog/material/coal/coal_stock = allocate(/datum/stock/stockpile/catalog/material/coal)
	var/obj/item/ore/coal/charcoal/charcoal = allocate(/obj/item/ore/coal/charcoal)
	TEST_ASSERT(!coal_stock.admission_units(charcoal), "Coal and charcoal have separate stock records.")

/datum/unit_test/city_trade_stock/harvested_quality/Run()
	use_virtual_city(TRUE)
	var/turf/destination = run_loc_floor_bottom_left
	var/obj/structure/soil/soil = allocate(/obj/structure/soil, destination)
	var/datum/plant_def/apple/plant = allocate(/datum/plant_def/apple)
	var/datum/plant_genetics/genetics = allocate(/datum/plant_genetics)
	soil.insert_plant(plant, genetics)
	soil.crop_quality = 2
	soil.produce_ready = TRUE
	soil.yield_produce()
	var/obj/item/reagent_containers/food/snacks/produce/fruit/apple/apple = locate() in destination
	TEST_ASSERT_NOTNULL(apple, "The normal soil harvest creates apples.")
	TEST_ASSERT_EQUAL(apple.recipe_quality, 2, "The harvested apple receives the soil grade.")
	var/datum/stock/stockpile/catalog/fruit/apple/stock = allocate(/datum/stock/stockpile/catalog/fruit/apple)
	TEST_ASSERT_EQUAL(stock.admission_units(apple), 1, "The harvest with ordinary genetics is eligible for the matching grade.")

/// Catalogue tooltips travel once as static data; the rows sent with every update carry none.
/datum/unit_test/city_trade_stock/static_tooltips/Run()
	use_virtual_city(TRUE)
	var/obj/structure/fake_machine/stockpile/machine = allocate(/obj/structure/fake_machine/stockpile)
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/list/static_data = machine.ui_static_data(customer)
	var/list/tooltips = static_data["tooltips"]
	var/list/data = machine.ui_data(customer)
	var/list/rows = data["items"]
	TEST_ASSERT(length(rows), "The stockpile lists the city stock.")
	for(var/list/row as anything in rows)
		TEST_ASSERT_NULL(row["tooltip"], "A stock row must not repeat its tooltip in every update.")
		TEST_ASSERT(islist(tooltips[row["ref"]]), "Every stock row finds its tooltip in the static data by its ref.")
