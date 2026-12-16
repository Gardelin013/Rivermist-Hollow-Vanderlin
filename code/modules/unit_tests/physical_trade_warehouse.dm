/obj/structure/stockpile_storage/waterdeep_banker/unit_test_trade
	trade_warehouse_id = "unit_test_banker"
	storage_range = 0

/obj/structure/stockpile_storage/waterdeep_merchant/unit_test_trade
	trade_warehouse_id = "unit_test_merchant"
	storage_range = 0

/obj/item/unit_test_trade_original
	var/refuse_delivery = FALSE
	var/datum/weakref/reentry_warehouse
	var/reentry_listing_id
	var/reentry_revision
	var/reentry_succeeded = FALSE

/obj/item/unit_test_trade_original/forceMove(atom/destination)
	if(refuse_delivery)
		return FALSE
	if(reentry_listing_id)
		var/listing_id = reentry_listing_id
		reentry_listing_id = null
		var/datum/rmh_trade_warehouse/warehouse = reentry_warehouse.resolve()
		reentry_succeeded = !!warehouse.take_listing(listing_id, reentry_revision, 30, destination)
	return ..()

/datum/unit_test/physical_trade_warehouse
	var/datum/rmh_trade_warehouse/banker
	var/datum/rmh_trade_warehouse/merchant

/datum/unit_test/physical_trade_warehouse/Destroy()
	QDEL_NULL(banker)
	QDEL_NULL(merchant)
	return ..()

/datum/unit_test/physical_trade_warehouse/Run()
	var/turf/warehouse_floor = run_loc_floor_bottom_left
	var/turf/delivery_floor = run_loc_floor_top_right
	var/obj/structure/stockpile_storage/waterdeep_banker/unit_test_trade/marker = allocate(/obj/structure/stockpile_storage/waterdeep_banker/unit_test_trade, warehouse_floor)
	var/obj/structure/stockpile_storage/waterdeep_banker/unit_test_trade/second_marker = allocate(/obj/structure/stockpile_storage/waterdeep_banker/unit_test_trade, warehouse_floor)
	banker = marker.warehouse
	TEST_ASSERT_NOTNULL(banker, "A physical marker creates its warehouse network.")
	var/obj/item/unit_test_trade_original/original = allocate(/obj/item/unit_test_trade_original, delivery_floor)
	original.name = "original sample"
	original.forceMove(warehouse_floor)
	var/datum/weakref/original_ref = WEAKREF(original)
	var/item_id = banker.item_ids[original_ref]
	TEST_ASSERT_NOTNULL(item_id, "A floor original entering the network gets a member ID.")
	TEST_ASSERT_EQUAL(length(banker.items_by_id), 1, "Two overlapping nodes on the same network index the original once.")
	qdel(second_marker)
	TEST_ASSERT_EQUAL(banker.item_ids[original_ref], item_id, "Removing one of two same-network nodes does not remove original membership.")

	TEST_ASSERT_NULL(banker.change_category("warehouse_category_create", list("name" = " Local Goods ")), "Create a new category.")
	TEST_ASSERT_NOTNULL(banker.change_category("warehouse_category_create", list("name" = "LOCAL GOODS")), "Category labels must be unique regardless of case.")
	var/category_id = banker.categories[1]
	TEST_ASSERT_NOTNULL(banker.change_category("warehouse_category_create", list("name" = "Local Goods", "category_id" = category_id)), "A forged category ID cannot bypass label uniqueness when creating a category.")
	TEST_ASSERT_NULL(banker.create_listing(list("item_id" = item_id, "category_id" = category_id), null), "Register the exact original for a draft.")
	var/listing_id = banker.listings[1]
	var/datum/rmh_trade_listing/listing = banker.listings[listing_id]
	TEST_ASSERT_EQUAL(length(banker.public_rows()), 0, "Public data excludes drafts.")
	TEST_ASSERT_NOTNULL(banker.change_category("warehouse_category_delete", list("category_id" = category_id)), "A category containing a draft cannot be removed.")
	TEST_ASSERT_NOTNULL(banker.change_listing("warehouse_listing_publish", list("listing_id" = listing_id, "revision" = listing.revision)), "An unpriced draft cannot be published.")
	TEST_ASSERT_NULL(banker.change_listing("warehouse_listing_edit", list("listing_id" = listing_id, "revision" = listing.revision, "category_id" = category_id, "name" = "public label", "price" = 30)), "Set a valid display label and price.")
	TEST_ASSERT_EQUAL(original.name, "original sample", "The listing label does not rename the source object.")
	TEST_ASSERT_NULL(banker.change_listing("warehouse_listing_publish", list("listing_id" = listing_id, "revision" = listing.revision)), "Publish the completed draft.")
	var/previous_revision = listing.revision
	var/list/public_rows = banker.public_rows()
	TEST_ASSERT_EQUAL(length(public_rows), 1, "Publication exposes one public listing.")
	var/list/public_row = public_rows[1]
	var/list/tooltip = public_row["tooltip"]
	TEST_ASSERT_EQUAL(tooltip?["name"], original.name, "The tooltip identifies the actual item behind a custom listing label.")
	var/list/obscured_rows = banker.public_rows(can_read = FALSE)
	var/list/obscured_row = obscured_rows[1]
	TEST_ASSERT_NULL(obscured_row["tooltip"], "A customer who cannot read the listing does not receive its tooltip data.")

	var/obj/structure/stockpile_storage/waterdeep_merchant/unit_test_trade/conflicting_marker = allocate(/obj/structure/stockpile_storage/waterdeep_merchant/unit_test_trade, warehouse_floor)
	merchant = conflicting_marker.warehouse
	TEST_ASSERT_NOTNULL(merchant, "A second scope uses a separate warehouse.")
	TEST_ASSERT_EQUAL(length(banker.public_rows()), 0, "The Banker listing becomes unavailable on ambiguous tiles.")
	TEST_ASSERT_EQUAL(length(merchant.item_ids), 0, "The Merchant network cannot claim originals from ambiguous tiles.")
	TEST_ASSERT_NULL(merchant.take_listing(listing_id, previous_revision, 30, delivery_floor), "A listing ID is scoped to its own warehouse.")
	qdel(conflicting_marker)
	TEST_ASSERT_NOTNULL(banker.item_ids[original_ref], "The remaining network rediscovers the original.")
	TEST_ASSERT_EQUAL(length(banker.public_rows()), 0, "Reappearing originals require owner review.")
	TEST_ASSERT_NULL(banker.change_listing("warehouse_listing_unpublish", list("listing_id" = listing_id, "revision" = listing.revision)), "Owner can return an available original to draft.")
	TEST_ASSERT_NULL(banker.change_listing("warehouse_listing_publish", list("listing_id" = listing_id, "revision" = listing.revision)), "Republish the reviewed original.")
	TEST_ASSERT_NULL(banker.take_listing(listing_id, previous_revision, 30, delivery_floor), "A stale revision cannot claim a republished listing.")
	TEST_ASSERT_NULL(banker.take_listing(listing_id, listing.revision, 29, delivery_floor), "A forged price cannot claim the original.")
	original.refuse_delivery = TRUE
	TEST_ASSERT_NULL(banker.take_listing(listing_id, listing.revision, 30, delivery_floor), "Failed delivery returns failure.")
	TEST_ASSERT_EQUAL(original.loc, warehouse_floor, "Failed delivery leaves the original in place.")
	TEST_ASSERT_EQUAL(listing.state, "published", "Failed delivery releases the reservation.")
	original.refuse_delivery = FALSE
	var/sale_revision = listing.revision
	original.reentry_warehouse = WEAKREF(banker)
	original.reentry_listing_id = listing_id
	original.reentry_revision = sale_revision
	TEST_ASSERT_EQUAL(banker.take_listing(listing_id, sale_revision, 30, delivery_floor), original, "Only the exact original is delivered.")
	TEST_ASSERT(!original.reentry_succeeded, "A second purchase cannot claim a listing during the first delivery callbacks.")
	TEST_ASSERT_EQUAL(original.loc, delivery_floor, "A purchase delivers the item at the destination.")
	TEST_ASSERT_NULL(banker.take_listing(listing_id, sale_revision, 30, delivery_floor), "A sold lot cannot be purchased a second time.")
	TEST_ASSERT_EQUAL(length(banker.public_rows()), 0, "Sold listings are removed from the live catalog.")

	original.forceMove(warehouse_floor)
	TEST_ASSERT_NULL(banker.create_listing(list("item_id" = banker.item_ids[original_ref], "category_id" = category_id), null), "A reshelved original can be listed again.")
	original.forceMove(delivery_floor)
	qdel(original)
	TEST_ASSERT_EQUAL(length(banker.listings), 0, "Queued deletion cleans an unavailable listing.")
	TEST_ASSERT_NULL(GLOB.rmh_trade_item_listings[original_ref], "Deleted originals are removed from the shared active-listing index.")

	var/obj/item/unit_test_trade_original/second_original = allocate(/obj/item/unit_test_trade_original, warehouse_floor)
	TEST_ASSERT_NOTNULL(banker.item_ids[WEAKREF(second_original)], "Objects constructed directly on a covered tile are indexed after initialization.")
	qdel(marker)
	TEST_ASSERT_EQUAL(second_original.loc, warehouse_floor, "Removing the last marker leaves its physical stock untouched.")
	TEST_ASSERT_EQUAL(length(banker.items_by_id), 0, "Removing the last marker stops indexing its floor.")

/datum/unit_test/trade_armor_tooltip/Run()
	var/armor_type = /obj/item/clothing/armor/chainmail/hauberk
	var/list/tooltip = rmh_trade_tooltip(armor_type)
	var/list/coverage = tooltip["coverage"]
	var/list/ratings = tooltip["armor"]
	TEST_ASSERT_EQUAL(tooltip["name"], "hauberk", "The catalogue describes the requested merchandise.")
	TEST_ASSERT(findtext(tooltip["icon"], "data:image/png;base64,") == 1, "The tooltip includes the world sprite.")
	TEST_ASSERT("chest" in coverage, "The catalogue tooltip lists covered body zones.")
	var/list/block = ratings[2]
	var/datum/armor/default_armor = get_armor_by_type(/datum/armor/maille)
	TEST_ASSERT_EQUAL(block["value"], get_real_armor_tier(SLASH, default_armor.get_rating(SLASH)), "Trade protection uses the combat armor tier.")

	var/obj/item/clothing/armor = allocate(armor_type)
	armor.body_parts_covered = HEAD | HAND_LEFT
	var/datum/armor/modified_armor = armor.get_armor().generate_new_with_specific(list(SLASH = 0))
	armor.set_armor(modified_armor)
	var/list/live_tooltip = rmh_trade_tooltip(item = armor)
	var/list/live_coverage = live_tooltip["coverage"]
	var/list/live_ratings = live_tooltip["armor"]
	var/list/live_block = live_ratings[2]
	TEST_ASSERT_EQUAL(length(live_coverage), 2, "The warehouse tooltip has the original item's current coverage.")
	TEST_ASSERT("head" in live_coverage, "The warehouse tooltip lists the currently protected head.")
	TEST_ASSERT("left hand" in live_coverage, "The warehouse tooltip distinguishes a hand from the arm.")
	TEST_ASSERT_EQUAL(live_block["value"], 0, "The warehouse tooltip uses the actual item's altered armor.")

/datum/unit_test/trade_weapon_tooltip/Run()
	var/datum/supply_pack/pack = allocate(/datum/supply_pack/weapons/steel/dadao)
	var/list/pack_tooltips = rmh_trade_pack_tooltips(pack.contains)
	TEST_ASSERT_EQUAL(length(pack_tooltips), 1, "The steel dadao import exposes one item card.")
	var/list/catalogue_tooltip = pack_tooltips[1]
	TEST_ASSERT(catalogue_tooltip["isWeapon"], "The imported dadao uses the weapon card.")
	TEST_ASSERT_EQUAL(catalogue_tooltip["weaponCategory"], "Sabre", "Trade and Examine Closer use the same weapon class.")
	var/list/damage = catalogue_tooltip["weaponDamage"]
	TEST_ASSERT_EQUAL(damage["force"], DAMAGE_SWORD + 1, "The catalogue card shows the weapon's default damage.")
	var/list/tags = catalogue_tooltip["tags"]
	TEST_ASSERT("Versatile" in tags, "Default component properties appear on the imported item.")
	var/list/intents = catalogue_tooltip["intents"]
	var/chop_grip
	for(var/list/intent as anything in intents)
		if(intent["name"] == "chop")
			chop_grip = intent["grip"]
	TEST_ASSERT_EQUAL(chop_grip, "gripped", "The catalogue knows which attacks require wielding.")
	TEST_ASSERT_EQUAL(rmh_trade_tooltip(/obj/item/weapon/sword/sabre/dadao), catalogue_tooltip, "The catalogue reuses its serialized preview.")

	var/obj/item/weapon/sword/sabre/dadao/original = allocate(/obj/item/weapon/sword/sabre/dadao)
	original.force += 5
	original.name = "renamed dadao"
	var/list/physical_tooltip = rmh_trade_tooltip(item = original)
	var/list/physical_damage = physical_tooltip["weaponDamage"]
	TEST_ASSERT(physical_tooltip["isWeapon"], "A warehouse dadao also uses the weapon card.")
	TEST_ASSERT_EQUAL(physical_tooltip["name"], original.name, "The warehouse describes the original item.")
	TEST_ASSERT_EQUAL(physical_damage["force"], original.force, "The warehouse reports the original weapon's modified damage.")
	TEST_ASSERT_EQUAL(damage["force"], DAMAGE_SWORD + 1, "Physical changes do not affect the catalogue defaults.")

/obj/structure/fake_machine/steward/unit_test_trade
	var/trade_access_checks = 0
	var/allow_trade = FALSE

/obj/structure/fake_machine/steward/unit_test_trade/can_use_steward_trade(mob/user)
	trade_access_checks++
	return allow_trade

/datum/unit_test/steward_trade_ui/Run()
	var/obj/structure/fake_machine/steward/unit_test_trade/terminal = allocate(/obj/structure/fake_machine/steward/unit_test_trade)
	var/mob/living/carbon/human/viewer = allocate(/mob/living/carbon/human)
	terminal.interact(viewer)
	TEST_ASSERT_EQUAL(terminal.trade_access_checks, 0, "Ordinary interaction should leave the trade window alone.")
	terminal.open_banker_warehouse(viewer)
	TEST_ASSERT_EQUAL(terminal.trade_access_checks, 1, "The explicit trade entry point should check access.")
	var/datum/tgui/warehouse_ui = allocate(/datum/tgui, viewer, terminal, "TradeWarehouse")
	terminal.ui_interact(viewer, warehouse_ui)
	TEST_ASSERT_EQUAL(terminal.trade_access_checks, 2, "Refreshing an existing trade window should still check access.")

	TEST_ASSERT(!terminal.can_manage_city_trade(viewer), "City trade must respect the terminal access check.")
	terminal.allow_trade = TRUE
	TEST_ASSERT(terminal.can_manage_city_trade(viewer), "City trade remains accessible through the unlocked terminal without the Banker role.")
	var/list/trade_data = terminal.ui_data(viewer)
	TEST_ASSERT_EQUAL(trade_data["can_manage_city"], SStreasury.city_virtual_enabled, "An authorized terminal user gets the City tabs when virtual stock is enabled.")
	TEST_ASSERT_NULL(trade_data["warehouse"], "An authorized terminal user still needs the Banker role for the physical warehouse editor.")

/datum/unit_test/physical_trade_warehouse/groups/Run()
	var/turf/warehouse_floor = run_loc_floor_bottom_left
	var/turf/delivery_floor = run_loc_floor_top_right
	var/obj/structure/stockpile_storage/waterdeep_banker/unit_test_trade/marker = allocate(/obj/structure/stockpile_storage/waterdeep_banker/unit_test_trade, warehouse_floor)
	banker = marker.warehouse
	var/list/originals = list()
	for(var/index in 1 to 5)
		var/obj/item/log = allocate(/obj/item/grown/log/tree/small, warehouse_floor)
		log.flags_1 |= ADMIN_SPAWNED_1
		originals += log
	TEST_ASSERT_NULL(banker.change_category("warehouse_category_create", list("name" = "Logs")), "Create the public goods category.")
	var/list/data = banker.owner_data()
	var/list/unlisted = data["unlisted"]
	TEST_ASSERT_EQUAL(length(unlisted), 1, "Five equivalent admin-created originals are grouped in the editor.")
	var/list/choice = unlisted[1]
	TEST_ASSERT_EQUAL(choice["available_count"], 5, "The editor reports all five originals.")
	TEST_ASSERT_NULL(banker.create_listing(list("item_id" = choice["id"], "category_id" = banker.categories[1], "quantity" = 3, "price" = 8), null), "The owner can list a subset at a unit price.")
	var/listing_id = banker.listings[1]
	var/datum/rmh_trade_listing/listing = banker.listings[listing_id]
	TEST_ASSERT_EQUAL(length(banker.public_rows()), 0, "The group stays private until published.")
	TEST_ASSERT_NULL(banker.change_listing("warehouse_listing_publish", list("listing_id" = listing_id, "revision" = listing.revision)), "The owner publishes the group.")
	var/stale_revision = listing.revision
	var/datum/weakref/removing = listing.item_refs[1]
	var/obj/item/removed = removing.resolve()
	removed.forceMove(delivery_floor)
	removed.forceMove(warehouse_floor)
	TEST_ASSERT_EQUAL(length(listing.item_refs), 2, "A removed original does not automatically rejoin.")
	TEST_ASSERT_NULL(banker.take_listing(listing_id, stale_revision, 8, delivery_floor), "The original quote is stale after a member leaves.")
	for(var/remaining in 2 to 1 step -1)
		var/list/public_rows = banker.public_rows()
		var/list/public_row = public_rows[1]
		TEST_ASSERT_EQUAL(public_row["available_count"], remaining, "The public count tracks the unsold originals.")
		var/obj/item/sold = banker.take_listing(listing_id, listing.revision, 8, delivery_floor)
		TEST_ASSERT(sold in originals, "The original is delivered instead of a copy.")
		TEST_ASSERT(sold != removed && sold.flags_1 & ADMIN_SPAWNED_1, "The sold original retains its flag and the removed unit stays shelved.")
		originals -= sold
	TEST_ASSERT_EQUAL(length(banker.public_rows()), 0, "An empty group disappears from the public catalogue.")
