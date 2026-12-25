/// A small shop: storage crate, clerk, counter table, customer. Uses the clerk without random dislikes.
/datum/unit_test/guild_clerk
	abstract_type = /datum/unit_test/guild_clerk
	var/mob/living/simple_animal/silverface_merchant/guild_test/clerk
	var/mob/living/carbon/human/customer
	var/turf/counter
	var/obj/structure/closet/crate/chest/shippingcrate/crate
	var/treasury_before

/datum/unit_test/guild_clerk/New()
	. = ..()
	treasury_before = SStreasury.treasury_value

/datum/unit_test/guild_clerk/Destroy()
	SStreasury.treasury_value = treasury_before
	return ..()

/mob/living/simple_animal/silverface_merchant/guild_test
	personality_type = /datum/clerk_personality/dorgar

/datum/unit_test/guild_clerk/proc/open_shop()
	var/turf/corner = run_loc_floor_bottom_left
	var/turf/post = locate(corner.x + 2, corner.y + 2, corner.z)
	counter = get_step(post, SOUTH)
	allocate(/obj/structure/table/wood, counter)
	crate = allocate(/obj/structure/closet/crate/chest/shippingcrate, run_loc_floor_top_right)
	customer = make_customer(get_step(counter, SOUTH))
	clerk = allocate(/mob/living/simple_animal/silverface_merchant/guild_test, post)
	clerk.get_shop_layout()
	UNTIL(clerk.shop_layout?.ready)

/datum/unit_test/guild_clerk/proc/make_customer(turf/spot, job_type)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/species/human/northern, spot)
	person.mind_initialize()
	if(job_type)
		person.mind.assigned_role = SSjob.GetJobType(job_type)
	return person

/datum/unit_test/guild_clerk/proc/put_on_counter(item_type, price)
	var/obj/item/good = allocate(item_type, counter)
	good.sellprice = price
	return good

/// Runs an order to its end without waiting for the mob subsystem.
/datum/unit_test/guild_clerk/proc/finish_trip()
	var/deadline = world.time + 30 SECONDS
	while((clerk.active_buyback || clerk.duty_state != "counter") && world.time < deadline)
		sleep(world.tick_lag)
	TEST_ASSERT_NULL(clerk.active_buyback, "The clerk must finish a trip to storage.")

/// Coins in the customer's hands and on the counter, where the third and later stacks go.
/datum/unit_test/guild_clerk/proc/coins_handed_over()
	. = 0
	for(var/obj/item/coin/coin in customer.GetAllContents() + counter.GetAllContents())
		. += coin.get_real_price()

/// Bought goods are paid for from the shop's own earnings.
/datum/unit_test/guild_clerk/buyback_funds/Run()
	open_shop()
	var/obj/item/good = put_on_counter(/obj/item/weapon/knife, 100)
	clerk.shift_earnings = 10
	var/list/result = clerk.start_buyback_order(customer)
	TEST_ASSERT_EQUAL(result["error"], "no_funds", "A clerk without coin must refuse to buy.")
	TEST_ASSERT_EQUAL(good.loc, counter, "A refused sale must leave the goods on the counter.")
	TEST_ASSERT_EQUAL(clerk.shift_earnings, 10, "A refused sale must not touch the earnings.")

	clerk.shift_earnings = 1000
	result = clerk.start_buyback_order(customer)
	TEST_ASSERT(result["ok"], "A funded clerk must buy ordinary goods.")
	finish_trip()
	var/payout = result["payout"]
	var/tax = SStreasury.treasury_value - treasury_before
	TEST_ASSERT_EQUAL(good.loc, crate, "Bought goods must end up in storage.")
	TEST_ASSERT_EQUAL(coins_handed_over(), payout, "The seller must receive the quoted price.")
	TEST_ASSERT_EQUAL(clerk.shift_earnings, 1000 - payout - tax, "The price and its tax must both leave the earnings.")
	TEST_ASSERT(tax >= payout * 0.6, "Selling to the clerk must not be a way around the payout tax.")

	// Selling the same item over and over must run out of coin.
	clerk.shift_earnings = 250
	var/sales = 0
	while(sales < 5)
		good.forceMove(counter)
		result = clerk.start_buyback_order(customer)
		if(!result["ok"])
			break
		finish_trip()
		sales++
	TEST_ASSERT_EQUAL(result["error"], "no_funds", "Reselling one item must drain the shop, not create coin.")
	TEST_ASSERT(clerk.shift_earnings >= 0, "The earnings must never go below zero.")

/// The cutoff applies per item, before any bonuses and again after the seller confirms.
/datum/unit_test/guild_clerk/buyback_minimum/Run()
	open_shop()
	clerk.shift_earnings = 100
	clerk.personality.buyback_mult = 2
	var/obj/item/cheap = put_on_counter(/obj/item/weapon/knife, 2)
	put_on_counter(/obj/item/weapon/knife, 1)
	put_on_counter(/obj/item/weapon/knife, 0)
	var/list/result = clerk.start_buyback_order(customer)
	TEST_ASSERT_EQUAL(result["error"], "no_items", "Cheap items must not qualify together or with a bonus.")
	TEST_ASSERT_EQUAL(clerk.shift_earnings, 100, "Refusing cheap goods must not reserve funds.")

	var/obj/item/good = put_on_counter(/obj/item/weapon/knife, 3)
	var/list/quote = clerk.get_table_buyback_quote(customer)
	var/list/items = quote["items"]
	TEST_ASSERT(length(items) == 1 && (good in items), "Only the item worth 3 should qualify.")
	good.sellprice = 2
	result = clerk.start_buyback_order(customer, quote)
	TEST_ASSERT(!result["ok"], "A stale quote must not bypass the cutoff.")
	TEST_ASSERT_EQUAL(clerk.shift_earnings, 100, "The stale quote must release its reserve.")
	TEST_ASSERT_EQUAL(good.loc, counter, "Repriced goods must stay on the counter.")
	TEST_ASSERT_EQUAL(cheap.loc, counter, "Cheap goods must stay on the counter.")

/// Only a specialist can appraise unpriced books and instruments. The quote survives pickup.
/datum/unit_test/guild_clerk/seraphina_buyback/Run()
	open_shop()
	var/obj/item/book/book = put_on_counter(/obj/item/book, 0)
	var/obj/item/instrument/lute/lute = put_on_counter(/obj/item/instrument/lute, 0)
	var/obj/item/cheap = put_on_counter(/obj/item/weapon/knife, 2)
	TEST_ASSERT_EQUAL(clerk.get_table_buyback_quote(customer)["total"], 0, "A regular clerk must still apply the cutoff.")

	qdel(clerk.personality)
	clerk.personality = new /datum/clerk_personality/seraphina()
	clerk.shift_earnings = 1000
	var/list/quote = clerk.get_table_buyback_quote(customer)
	var/list/items = quote["items"]
	TEST_ASSERT(items[book] >= 20 && items[book] <= 34, "An ordinary book must get Seraphina's flat offer.")
	var/datum/supply_pack/instruments/lute/pack = /datum/supply_pack/instruments/lute
	TEST_ASSERT_EQUAL(items[lute], round(initial(pack.cost) * clerk.personality.buyback_mult * 1.25), "The music bonus needs a nonzero base.")
	TEST_ASSERT(!(cheap in items), "Specialty prices must not apply to ordinary cheap goods.")
	var/list/result = clerk.start_buyback_order(customer, quote)
	TEST_ASSERT(result["ok"], "The clerk must accept the book and lute at pickup.")
	finish_trip()
	TEST_ASSERT(book.loc == crate && lute.loc == crate && cheap.loc == counter, "Only the quoted goods should move.")
	TEST_ASSERT_EQUAL(coins_handed_over(), quote["total"], "The book's price must not be rerolled.")

/// The clerk buys only what the seller may sell, and never a full bag.
/datum/unit_test/guild_clerk/buyback_goods/Run()
	open_shop()
	var/obj/item/own = put_on_counter(/obj/item/weapon/knife, 50)
	var/obj/item/delivered = put_on_counter(/obj/item/weapon/knife, 50)
	var/obj/item/bag = put_on_counter(/obj/item/storage/backpack/satchel, 50)
	allocate(/obj/item/weapon/knife, bag)
	var/mob/living/carbon/human/other = make_customer(get_step(counter, EAST))
	other.put_in_active_hand(allocate(/obj/item/weapon/knife))
	other.put_in_inactive_hand(allocate(/obj/item/weapon/knife))
	clerk.dispense_coins_to_hands_or_counter(0, other, list(delivered))
	TEST_ASSERT_EQUAL(delivered.loc, counter, "A buyer with full hands leaves the goods on the counter.")

	var/list/items = clerk.get_table_buyback_quote(customer)["items"]
	TEST_ASSERT(own in items, "The seller's own goods must be quoted.")
	TEST_ASSERT(!(delivered in items), "Goods delivered to another customer must not be for sale.")
	TEST_ASSERT(!(bag in items), "A bag with something inside must be emptied first.")
	items = clerk.get_table_buyback_quote(other)["items"]
	TEST_ASSERT(delivered in items, "The buyer may sell back their own delivery.")

	delivered.forceMove(get_turf(other))
	delivered.forceMove(counter)
	items = clerk.get_table_buyback_quote(customer)["items"]
	TEST_ASSERT(delivered in items, "Goods that were collected and laid down again belong to whoever sells them.")

/// Only the Merchant touches the money and the stock. Officials may still give shift orders.
/datum/unit_test/guild_clerk/authority/Run()
	open_shop()
	var/mob/living/carbon/human/merchant = make_customer(get_step(counter, EAST), /datum/job/waterdeep_merchant)
	var/mob/living/carbon/human/banker = make_customer(get_step(counter, WEST), /datum/job/waterdeep_banker)
	TEST_ASSERT(clerk.is_proprietor(merchant), "The Merchant owns the shop.")
	TEST_ASSERT(!clerk.is_proprietor(banker), "The Banker must not own the Merchant's earnings.")
	TEST_ASSERT(clerk.can_direct(banker), "The Banker may give the clerk shift orders.")
	TEST_ASSERT(!clerk.can_direct(customer), "An ordinary customer may not give orders.")

	clerk.shift_earnings = 100
	clerk.collect_shift_earnings(banker)
	TEST_ASSERT_EQUAL(clerk.shift_earnings, 100, "The Banker must not collect the earnings.")
	clerk.customer_open_tab[REF(banker)] = "manage"
	clerk.customer_open_tab[REF(merchant)] = "manage"
	var/list/banker_view = clerk.ui_data(banker)["management"]
	var/list/merchant_view = clerk.ui_data(merchant)["management"]
	TEST_ASSERT(banker_view && !("shift_earnings" in banker_view), "The Banker's window must not show the Merchant's money.")
	TEST_ASSERT_EQUAL(merchant_view["shift_earnings"], 100, "The Merchant's window must show the earnings.")
	clerk.collect_shift_earnings(merchant)
	TEST_ASSERT_EQUAL(clerk.shift_earnings, 0, "The Merchant must be able to collect the earnings.")

/datum/unit_test/guild_clerk/haggling/Run()
	open_shop()
	clerk.attempt_charisma_haggle(customer, "hard_bargain", 1, 10)
	var/penalty = clerk.get_haggle_mod_pct(customer)
	TEST_ASSERT(penalty > 0, "A lost bargain must raise the price.")
	var/list/result = clerk.attempt_charisma_haggle(customer, "charm", 10, 1)
	TEST_ASSERT_EQUAL(result["error"], "cooldown", "A second bargain must wait for the cooldown.")
	result = clerk.attempt_charisma_haggle(customer, "apologize", 10, 1)
	TEST_ASSERT_EQUAL(result["outcome"], "apology_win", "A good apology must work during the cooldown.")
	TEST_ASSERT_EQUAL(clerk.get_haggle_mod_pct(customer), 0, "A good apology must clear the penalty.")

	clerk.customer_haggle.Cut()
	clerk.clerk_charisma = 40
	clerk.attempt_charisma_haggle(customer, "hard_bargain", 1, 10)
	clerk.attempt_charisma_haggle(customer, "apologize", 1, 10)
	result = clerk.attempt_charisma_haggle(customer, "apologize", 10, 1)
	TEST_ASSERT(!result["ok"], "Each penalty allows one apology.")
	TEST_ASSERT_EQUAL(clerk.get_haggle_mod_pct(customer), penalty, "A bad apology must leave the penalty as it was.")

	customer.set_skillrank(/datum/attribute/skill/labor/mathematics, 0, TRUE)
	var/untrained = clerk.get_haggle_compatibility(customer, "hard_bargain")["bonus"]
	customer.set_skillrank(/datum/attribute/skill/labor/mathematics, 6, TRUE)
	TEST_ASSERT(clerk.get_haggle_compatibility(customer, "hard_bargain")["bonus"] > untrained, "Mathematics must help a hard bargain.")

/// Nobody answers a question without a client, so an unconfirmed gift must stay in hand.
/datum/unit_test/guild_clerk/gifts/Run()
	open_shop()
	var/obj/item/weapon/pick/pick = allocate(/obj/item/weapon/pick)
	customer.put_in_active_hand(pick)
	clerk.offer_gift(customer, pick)
	TEST_ASSERT(!QDELETED(pick) && customer.is_holding(pick), "The clerk must not take a gift without a yes.")
	clerk.accept_gift_item(customer, pick)
	TEST_ASSERT(QDELETED(pick), "A confirmed gift must be taken.")
	TEST_ASSERT(clerk.get_gift_bonus(customer) > 0, "A loved gift must help the next charm attempt.")

/datum/unit_test/guild_clerk/coins_on_break/Run()
	open_shop()
	clerk.set_customer_cash(customer, 75)
	clerk.send_to_rest()
	TEST_ASSERT_EQUAL(clerk.get_customer_cash(customer), 0, "The clerk must settle with a customer at the counter before a break.")
	TEST_ASSERT_EQUAL(coins_handed_over(), 75, "The customer must get the whole deposit.")

	customer.forceMove(run_loc_floor_bottom_left)
	clerk.set_customer_cash(customer, 40)
	customer.forceMove(get_step(clerk, WEST))
	TEST_ASSERT_EQUAL(clerk.return_customer_cash(customer), 40, "A clerk met on a break must hand the deposit back.")

/datum/unit_test/elite_shop_restock/Run()
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	catalog.restock_standard_offers()
	var/datum/stock/import/elite_armory_restock/import = /datum/stock/import/elite_armory_restock
	var/price = initial(import.export_price)
	TEST_ASSERT_EQUAL(price, 50000, "The restock crate has a fixed price.")
	TEST_ASSERT_EQUAL(catalog.get_missing_value(), 0, "Full shelves miss nothing.")

	allocate(/obj/structure/fake_machine/elite_vault_depot, run_loc_floor_bottom_left)
	var/obj/structure/closet/crate/chest/steward/elite_restock/crate = allocate(/obj/structure/closet/crate/chest/steward/elite_restock, run_loc_floor_bottom_left)
	var/datum/elite_shop_offer/sold = catalog.offers[1]
	sold.stock--
	TEST_ASSERT(!crate.try_auto_deliver(), "One missing ring must not use up a whole crate.")
	for(var/datum/elite_shop_offer/offer as anything in catalog.offers)
		if(!offer.is_custom)
			offer.stock = 0
	TEST_ASSERT(catalog.get_missing_value() > price, "A full restock must be worth more than the crate.")
	TEST_ASSERT(crate.try_auto_deliver(), "Bare shelves must take the crate at once.")
	TEST_ASSERT_EQUAL(sold.stock, sold.starting_stock, "The crate must refill the shelves.")

/// Exercise the types the counter actually sells, including the worn helmet's blood mask.
/datum/unit_test/guild_armory/Run()
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/datum/elite_shop_offer/arm_coat = catalog.get_offer("arm_coat")
	var/obj/item/clothing/coat = allocate(arm_coat.item_path)
	TEST_ASSERT(!length(ALL_EXCEPT_BLUNT - coat.prevent_crits), "The coat must protect against the same criticals as steel plate.")
	var/datum/elite_shop_offer/wep_skikudic = catalog.get_offer("wep_skikudic")
	var/obj/item/weapon/flail/flail = allocate(wep_skikudic.item_path)
	TEST_ASSERT((flail.slot_flags & ITEM_SLOT_BACK) && !(flail.resistance_flags & FLAMMABLE), "The greatflail must be wearable on the back and nonflammable.")
	TEST_ASSERT_EQUAL(flail.anvilrepair, /datum/attribute/skill/craft/weapon_repair, "The greatflail needs a weaponsmith.")
	var/datum/elite_shop_offer/arm_barbaric = catalog.get_offer("arm_barbaric")
	var/obj/item/clothing/head/helm = allocate(arm_barbaric.item_path)
	TEST_ASSERT(icon_exists(helm.bloody_icon, helm.bloody_icon_state), "The stechhelm needs a blood mask.")
	var/icon/mask = icon(helm.bloody_icon, helm.bloody_icon_state)
	TEST_ASSERT(mask.Width() == helm.worn_x_dimension && mask.Height() == helm.worn_y_dimension, "The blood mask must match the worn stechhelm.")

/// The set is a single purchase, even if there's enough cash for two.
/datum/unit_test/guild_clerk/knight_kit/Run()
	var/turf/spot = run_loc_floor_bottom_left
	customer = make_customer(spot)
	var/obj/structure/fake_machine/elite_vault_depot/depot = allocate(/obj/structure/fake_machine/elite_vault_depot, get_step(spot, NORTH))
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/datum/elite_shop_offer/kit = catalog.get_offer("arm_knight_kit")
	TEST_ASSERT_EQUAL(kit.starting_stock, 1, "One set per shipment.")
	depot.counter.customer_cash[REF(customer)] = 7000
	TEST_ASSERT_NULL(depot.counter.try_buy(customer, kit.id, 3500), "Could not buy a knight's kit.")
	TEST_ASSERT_EQUAL(depot.counter.try_buy(customer, kit.id, 3500), "out_of_stock", "The same set sold twice.")
	TEST_ASSERT_EQUAL(depot.counter.get_cash(customer), 3500, "The set must only cost 3500 amna.")
	depot.counter.customer_cash.Cut()
	catalog.restock_standard_offers()
	TEST_ASSERT_EQUAL(kit.stock, 1, "Restock must replace one set.")
	var/obj/item/knight_kit/box = locate() in customer
	TEST_ASSERT_NOTNULL(box, "Missing sealed kit.")
	box.attack_self(customer)
	TEST_ASSERT(QDELETED(box), "Unpacking must consume the seal.")
	var/list/parts = list(
		/obj/item/clothing/head/helmet/visored/sallet/burgeonet,
		/obj/item/clothing/armor/plate/full/legacy,
		/obj/item/clothing/wrists/bracers/armharness,
		/obj/item/clothing/gloves/plate,
		/obj/item/clothing/pants/platelegs/poleyns,
	)
	for(var/obj/item/clothing/piece in spot)
		TEST_ASSERT(piece.type in parts, "Unexpected or duplicate kit item [piece.type].")
		if(istype(piece, /obj/item/clothing/armor/plate/full/legacy))
			TEST_ASSERT_EQUAL(piece.name, initial(piece.name), "The kit must keep the original Luskanian name.")
		parts -= piece.type
		qdel(piece)
	TEST_ASSERT_EQUAL(length(parts), 0, "Missing kit pieces.")

/// Every guild NPC has a name and a full set of lines in both languages.
/datum/unit_test/guild_npc_texts/Run()
	var/list/files = list("clerk")
	for(var/datum/guild_persona/path as anything in subtypesof(/datum/clerk_personality) + subtypesof(/datum/banker_personality))
		var/datum/guild_persona/persona = new path()
		files += persona.id
		TEST_ASSERT(persona.coin_voice && persona.approval_voice && persona.refusal_voice, "[persona.id] lacks transaction sounds.")
		TEST_ASSERT(length(persona.idle_voices), "[persona.id] lacks idle sounds.")
		for(var/lang in list("en", "ru"))
			for(var/key in list("name", "title", "desc"))
				TEST_ASSERT(length(persona.get_text(key, lang)), "[persona.id] has no [lang] [key].")
	for(var/file in files)
		var/list/lines = strings("guild_npcs/[file].json", "lines")
		TEST_ASSERT(length(lines["greeting"]), "[file] has no greeting.")
		for(var/event_key in lines)
			TEST_ASSERT(length(lines[event_key]["en"]) && length(lines[event_key]["ru"]), "[file] lacks a language for [event_key].")
