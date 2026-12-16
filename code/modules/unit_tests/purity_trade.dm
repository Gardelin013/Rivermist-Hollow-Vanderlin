/datum/unit_test/purity_trade_catalog/Run()
	var/obj/structure/fake_machine/drugmachine/vendor = allocate(/obj/structure/fake_machine/drugmachine)
	var/datum/supply_pack/narcotic = SSmerchant.supply_packs[/datum/supply_pack/narcotics/sigs]
	var/datum/supply_pack/instrument = SSmerchant.supply_packs[/datum/supply_pack/instruments/flute]
	var/datum/supply_pack/excluded = SSmerchant.supply_packs[/datum/supply_pack/food/drinks/water]
	TEST_ASSERT(narcotic && instrument && excluded, "The fixture must use actual base supply packs.")

	var/list/catalog = vendor.purity_packs()
	TEST_ASSERT(narcotic.contraband && (narcotic in catalog), "PURITY must retain its ordinary contraband Narcotics.")
	TEST_ASSERT(instrument in catalog, "PURITY must retain its ordinary Instruments.")
	TEST_ASSERT(!(excluded in catalog), "PURITY must exclude standard goods outside its two categories.")

	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/datum/tgui/ui = allocate(/datum/tgui, customer, vendor, "Purity")
	vendor.unlock()
	vendor.budget = 500
	var/list/excluded_quote = vendor.purity_quote(excluded)
	TEST_ASSERT(!vendor.ui_act("buy", list("row_id" = "purity:[REF(excluded)]", "expected_price" = excluded_quote["price"], "expected_revision" = excluded_quote["revision"]), ui, ui.state), "The buy action must reject offers outside PURITY even when their price is valid.")

	var/previous_hidden = instrument.hidden
	instrument.hidden = TRUE
	var/list/hidden_quote = vendor.purity_quote(instrument)
	var/accepted_hidden = vendor.ui_act("buy", list("row_id" = "purity:[REF(instrument)]", "expected_price" = hidden_quote["price"], "expected_revision" = hidden_quote["revision"]), ui, ui.state)
	var/list/filtered_catalog = vendor.purity_packs()
	instrument.hidden = previous_hidden
	TEST_ASSERT(!(instrument in filtered_catalog), "PURITY must hide a hidden pack from the catalogue.")
	TEST_ASSERT(!accepted_hidden, "PURITY must reject a hidden pack ID submitted directly.")
	TEST_ASSERT_EQUAL(vendor.budget, 500, "A rejected pack must never debit the machine.")

/datum/unit_test/purity_trade_purchase/Run()
	var/obj/structure/fake_machine/drugmachine/vendor = allocate(/obj/structure/fake_machine/drugmachine)
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/datum/mind/mind = allocate(/datum/mind)
	var/datum/tgui/ui = allocate(/datum/tgui, customer, vendor, "Purity")
	customer.mind = mind
	mind.assigned_role = SSjob.GetJobType(/datum/job/advclass/town_scholar/town_physician)
	TEST_ASSERT(!vendor.can_change_purity_tax(customer), "The Town Physician must unlock PURITY before changing its tax policy.")
	vendor.unlock()
	TEST_ASSERT(vendor.can_change_purity_tax(customer), "The Town Physician must be able to administer an unlocked PURITY.")
	mind.assigned_role = SSjob.GetJobType(/datum/job/advclass/town_scholar_apprentice/physician_apprentice)
	TEST_ASSERT(!vendor.can_change_purity_tax(customer), "The clinic key must not give an apprentice authority over exemptions.")
	mind.assigned_role = SSjob.GetJobType(/datum/job/advclass/town_scholar/town_physician)
	TEST_ASSERT(vendor.ui_act("secrets", list(), ui, ui.state), "The authorized Secrets action must let the fixture purchase without a treasury transfer.")

	var/datum/supply_pack/offer = allocate(/datum/supply_pack/instruments/flute)
	offer.contains = list(/obj/item/instrument/flute, /obj/item/instrument/guitar)
	offer.cost = 50
	var/datum/supply_pack/previous_offer = SSmerchant.supply_packs[offer.type]
	SSmerchant.supply_packs[offer.type] = offer
	vendor.budget = 300

	var/list/stale_quote = vendor.purity_quote(offer)
	offer.cost = 60
	var/offer_id = "purity:[REF(offer)]"
	vendor.ui_act("buy", list("row_id" = offer_id, "expected_price" = stale_quote["price"], "expected_revision" = stale_quote["revision"]), ui, ui.state)
	var/cash_after_stale = vendor.budget
	var/items_after_stale = count_delivery(customer, get_turf(vendor))
	var/list/current_quote = vendor.purity_quote(offer)
	var/previous_spend = GLOB.vanderlin_round_stats[STATS_PURITY_VALUE_SPENT]
	var/previous_evasion = GLOB.vanderlin_round_stats[STATS_TAXES_EVADED]
	var/accepted = vendor.ui_act("buy", list("row_id" = offer_id, "expected_price" = current_quote["price"], "expected_revision" = current_quote["revision"]), ui, ui.state)
	var/offer_retained = SSmerchant.supply_packs[offer.type] == offer && !QDELETED(offer)
	SSmerchant.supply_packs[offer.type] = previous_offer
	force_set_round_statistic(STATS_PURITY_VALUE_SPENT, previous_spend)
	force_set_round_statistic(STATS_TAXES_EVADED, previous_evasion)

	TEST_ASSERT_EQUAL(cash_after_stale, 300, "The old price must never debit the terminal.")
	TEST_ASSERT_EQUAL(items_after_stale, 0, "A stale quote must not produce an item.")
	TEST_ASSERT(accepted && offer_retained, "A purchase must leave the shared pack available.")
	TEST_ASSERT_EQUAL(vendor.budget, 240, "PURITY must debit the current pack price once.")
	TEST_ASSERT_EQUAL(count_delivery(customer, get_turf(vendor)), 1, "A multi-item PURITY pack must yield exactly one of its listed instruments.")

/datum/unit_test/purity_trade_purchase/proc/count_delivery(mob/living/carbon/human/customer, turf/destination)
	var/count = 0
	for(var/obj/item/instrument/instrument in customer.contents + destination.contents)
		if(istype(instrument, /obj/item/instrument/flute) || istype(instrument, /obj/item/instrument/guitar))
			count++
	return count

/datum/unit_test/purity_trade_refund/Run()
	var/obj/structure/fake_machine/drugmachine/vendor = allocate(/obj/structure/fake_machine/drugmachine)
	var/turf/destination = get_turf(vendor)
	vendor.budget = 27
	TEST_ASSERT(!vendor.refund_purity_budget(null), "A failed refund must reject a missing destination.")
	TEST_ASSERT_EQUAL(vendor.budget, 27, "A failed refund must preserve all loaded cash.")
	vendor.atom_break()
	TEST_ASSERT_EQUAL(vendor.budget, 0, "Breaking PURITY must clear the refunded cash.")
	qdel(vendor)
	var/value = 0
	for(var/obj/item/coin/stack in destination)
		value += stack.get_real_price()
	TEST_ASSERT_EQUAL(value, 27, "Breaking then destroying PURITY must emit the refund once.")
