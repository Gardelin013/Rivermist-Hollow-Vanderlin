/**
 * Tests that all expected items are mapped in roundstart.
 *
 * How to add an item to this test:
 * - Add the typepath(s) to setup_expected_types
 * - In the type's initialize, REGISTER_REQUIRED_MAP_ITEM() a minimum and maximum
 */
/datum/unit_test/required_map_items
	/// A list of all typepaths that we expect to be in the required items list
	var/list/expected_types = list()
	/// Subtypes to ignore.
	var/list/ignored_types = list()

/// Used to fill the expected types list with all the types we look for on the map.
/// This list will just be full of typepaths that we expect.
/// More detailed information about each item (mainly, how much of each should exist) is set on a per item basis
/datum/unit_test/required_map_items/proc/setup_expected_types()
	// Legacy maps may still register these markers. Keep enforcing their registered limits.
	// Dedicated trade warehouses are optional and have their own coverage checks below.
	for(var/legacy_type in list(/obj/structure/stockpile_storage, /obj/structure/stockpile_storage/food, /obj/structure/stockpile_storage/metal))
		if(!CONFIG_GET(flag/rmh_virtual_city_stockpile) || GLOB.required_map_items[legacy_type])
			expected_types += legacy_type
	expected_types += /obj/structure/fake_machine/titan

/datum/unit_test/required_map_items/Run()
	if((SSmapping.config.map_name == "Kalypso") || SSmapping.config.map_name == "Roguetest")
		return
	setup_expected_types()

	var/list/required_map_items = GLOB.required_map_items.Copy()
	for(var/got_type in expected_types)
		var/datum/required_item/item = required_map_items[got_type]
		var/items_found = item?.total_amount || 0
		required_map_items -= got_type
		if(items_found <= 0)
			TEST_FAIL("Item [got_type] was not found, but is expected to be mapped in on mapload!")
			continue

		if(items_found < item.minimum_amount)
			TEST_FAIL("Item [got_type] should have at least [item.minimum_amount] mapped in but only had [items_found] on mapload!")
			continue

		if(items_found > item.maximum_amount)
			TEST_FAIL("Item [got_type] should have at most [item.maximum_amount] mapped in but had [items_found] on mapload!")
			continue
	required_map_items -= ignored_types

	// This primarily serves as a reminder to include the typepath in the expected types list above.
	// However we can easily delete this line in the future if it runs into false positives.
	TEST_ASSERT(length(required_map_items) == 0, "The following paths were found in required map items, but weren't checked: [english_list(required_map_items)]")
	check_trade_warehouse_coverage()

/datum/unit_test/required_map_items/proc/check_trade_warehouse_coverage()
	for(var/network_key in GLOB.rmh_trade_warehouses)
		var/datum/rmh_trade_warehouse/warehouse = GLOB.rmh_trade_warehouses[network_key]
		for(var/obj/structure/stockpile_storage/trade_warehouse/node as anything in warehouse.nodes)
			if(!length(node.covered_turfs))
				TEST_FAIL("Trade warehouse marker for [network_key] at [AREACOORD(node)] has no eligible floor tiles.")
			for(var/turf/tile as anything in node.covered_turfs)
				var/list/claims = GLOB.rmh_trade_turf_claims[tile]
				if(length(claims) != 1 || !claims[warehouse])
					TEST_FAIL("Trade warehouse marker for [network_key] covers an ambiguous tile at [AREACOORD(tile)].")

/// Datum for tracking required map items
/datum/required_item
	/// Type (exact) being tracked
	var/tracked_type
	/// How many exist in the world
	var/total_amount = 0
	/// Min. amount of this type that should exist roundstart (inclusive)
	var/minimum_amount = 1
	/// Max. amount of this type that should exist roundstart (inclusive)
	var/maximum_amount = 1

/datum/required_item/New(tracked_type, minimum_amount = 1, maximum_amount = 1)
	src.tracked_type = tracked_type
	src.minimum_amount = minimum_amount
	src.maximum_amount = maximum_amount
	total_amount += 1
