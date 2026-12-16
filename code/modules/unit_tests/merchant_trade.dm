/datum/unit_test/merchant_trade_catalog
	var/datum/world_faction/previous_faction
	var/previous_epoch
	var/market_replaced = FALSE

/datum/unit_test/merchant_trade_catalog/Destroy()
	if(market_replaced)
		SSmerchant.active_faction = previous_faction
		SSmerchant.trade_market_epoch = previous_epoch
	return ..()

/datum/unit_test/merchant_trade_catalog/Run()
	var/obj/structure/fake_machine/merchantvend/private_vendor = allocate(/obj/structure/fake_machine/merchantvend)
	var/obj/structure/fake_machine/merchantvend/public/public_vendor = allocate(/obj/structure/fake_machine/merchantvend/public)
	var/obj/structure/fake_machine/merchantvend/public/smith/smith_vendor = allocate(/obj/structure/fake_machine/merchantvend/public/smith)
	var/obj/structure/fake_machine/merchantvend/public/tailor/tailor_vendor = allocate(/obj/structure/fake_machine/merchantvend/public/tailor)
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/datum/world_faction/faction = allocate(/datum/world_faction)
	var/datum/supply_pack/pack = new /datum/supply_pack/food/drinks/water
	pack.cost = 100
	faction.faction_supply_packs[pack.type] = pack

	previous_faction = SSmerchant.active_faction
	previous_epoch = SSmerchant.trade_market_epoch
	market_replaced = TRUE
	SSmerchant.active_faction = faction

	var/list/private_quote = private_vendor.get_pack_quote(pack, 0)
	var/list/public_quote = public_vendor.get_pack_quote(pack, 0)
	var/import_tax = round(SStreasury.tax_value * pack.cost)
	TEST_ASSERT_EQUAL(private_quote["price"], 100 + import_tax, "GOLDFACE must retain the market price and import tax.")
	TEST_ASSERT_EQUAL(public_quote["price"], 150 + import_tax, "Public SILVERFACE must retain its 50 percent service markup.")
	var/list/resale_quote = public_vendor.get_pack_quote(pack, 5)
	TEST_ASSERT_EQUAL(resale_quote["price"], 155 + import_tax, "The public resale tax must use the base pack cost.")

	var/offer_id = "merchant_import:[REF(pack)]"
	public_vendor.budget = 500
	var/list/public_rows = public_vendor.get_trade_catalog(TRUE, null)["rows"]
	var/offer_listed = FALSE
	for(var/list/row as anything in public_rows)
		if(row["id"] == offer_id)
			TEST_ASSERT(row["can_buy"], "A funded SILVERFACE must mark its ordinary faction offer purchasable.")
			offer_listed = TRUE
			break
	TEST_ASSERT(offer_listed, "SILVERFACE must offer eligible faction packs when no warehouse is attached.")
	TEST_ASSERT(!smith_vendor.pack_in_stock(pack), "The smith's catalogue must continue to reject drinks.")

	var/resale_rate = public_vendor.get_resale_tax_rate(null)
	var/list/previous_quote = public_vendor.get_pack_quote(pack, resale_rate)
	SSmerchant.trade_market_epoch++
	TEST_ASSERT(!public_vendor.buy_import(customer, offer_id, previous_quote["price_revision"], previous_quote["price"]), "A quote from before rotation must fail even when the offer and price match.")
	TEST_ASSERT_EQUAL(public_vendor.budget, 500, "Rejecting an old quote must leave the cash balance intact.")
	TEST_ASSERT_EQUAL(faction.faction_supply_packs[pack.type], pack, "A rejected purchase must leave the market pack intact.")

	var/datum/supply_pack/iron_helmet = new /datum/supply_pack/armor/iron/skullcap
	var/datum/supply_pack/steel_helmet = new /datum/supply_pack/armor/steel/wardenhelm
	var/datum/supply_pack/leather_bracers = new /datum/supply_pack/armor/light/leather_bracers
	faction.faction_supply_packs[iron_helmet.type] = iron_helmet
	faction.faction_supply_packs[steel_helmet.type] = steel_helmet
	faction.faction_supply_packs[leather_bracers.type] = leather_bracers

	var/list/smith_catalog = smith_vendor.get_trade_catalog(TRUE, null)
	var/list/smith_categories = smith_catalog["categories"]
	var/armor_categories = 0
	for(var/list/category as anything in smith_categories)
		if(category["id"] == "pack:Armor")
			armor_categories++
	TEST_ASSERT_EQUAL(armor_categories, 1, "Iron and steel stock share one Armour category in the smith's catalogue.")
	var/list/smith_rows = smith_catalog["rows"]
	var/helmet_rows = 0
	for(var/list/row as anything in smith_rows)
		TEST_ASSERT_NOTEQUAL(row["id"], "merchant_import:[REF(leather_bracers)]", "Presentation groups must not unlock Tailor packs in the smith's catalogue.")
		if(row["id"] == "merchant_import:[REF(iron_helmet)]" || row["id"] == "merchant_import:[REF(steel_helmet)]")
			TEST_ASSERT_EQUAL(row["category_id"], "pack:Armor", "The merged Armour category is attached only at presentation.")
			TEST_ASSERT_EQUAL(row["subcategory_id"], "helmets", "Helmets of different materials share the same equipment subgroup.")
			helmet_rows++
	TEST_ASSERT_EQUAL(helmet_rows, 2, "Both authorised helmet packs are visible exactly once.")

	var/list/unreadable_rows = smith_vendor.get_trade_catalog(FALSE, null)["rows"]
	for(var/list/row as anything in unreadable_rows)
		TEST_ASSERT(!row["subcategory_id"], "Raw item subcategory metadata must not leak on an unreadable catalogue.")

	var/datum/supply_pack/tailor_helmet = new /datum/supply_pack/apparel/tricorn
	faction.faction_supply_packs[tailor_helmet.type] = tailor_helmet
	var/list/tailor_rows = tailor_vendor.get_trade_catalog(TRUE, null)["rows"]
	var/tailor_helmet_listed = FALSE
	for(var/list/row as anything in tailor_rows)
		if(row["id"] == "merchant_import:[REF(tailor_helmet)]")
			TEST_ASSERT_EQUAL(row["category_id"], "pack:Armor", "A protective hat in the Tailor's Hats assortment appears with armor.")
			TEST_ASSERT_EQUAL(row["subcategory_id"], "helmets", "The contents of the pack determine its equipment subtype.")
			tailor_helmet_listed = TRUE
	TEST_ASSERT(tailor_helmet_listed, "Grouping protective apparel must not remove it from the Tailor's stock.")
	TEST_ASSERT(!smith_vendor.pack_in_stock(tailor_helmet), "A helmet from the Tailor's Hats assortment is still unavailable at the Smith.")

	var/datum/supply_pack/new_axe = new /datum/supply_pack/tools/hammer
	new_axe.contains = list(/obj/item/weapon/axe/trade_category_test)
	faction.faction_supply_packs[new_axe.type] = new_axe
	var/list/merchant_rows = private_vendor.get_trade_catalog(TRUE, null)["rows"]
	var/axe_listed = FALSE
	for(var/list/row as anything in merchant_rows)
		if(row["id"] == "merchant_import:[REF(new_axe)]")
			TEST_ASSERT_EQUAL(row["category_id"], "pack:Weapons", "A newly authored axe appears with weapons even in a Tools offer.")
			TEST_ASSERT_EQUAL(row["subcategory_id"], "axes", "An unlisted subtype inherits its axe family's group.")
			axe_listed = TRUE
	TEST_ASSERT(axe_listed, "The Merchant lists the new axe without a per-item category rule.")

/obj/item/weapon/axe/trade_category_test
	name = "trade test hatchet"

/datum/unit_test/merchant_trade_equipment_groups/Run()
	var/helmet = /obj/item/clothing/head/helmet/ironpot
	var/bracers = /obj/item/clothing/wrists/bracers/iron
	var/staff = /obj/item/weapon/polearm/woodstaff/quarterstaff
	TEST_ASSERT_EQUAL(rmh_trade_pack_equipment_group(helmet), "helmets", "Single-type packs use the delivered item family.")
	TEST_ASSERT_EQUAL(rmh_trade_pack_equipment_group(list(helmet, helmet)), "helmets", "Repeated items do not make a mixed pack.")
	TEST_ASSERT_EQUAL(rmh_trade_pack_equipment_group(list(helmet, bracers)), "mixed_sets", "A mixed armour pack has one mixed subgroup.")
	TEST_ASSERT_EQUAL(rmh_trade_pack_equipment_group(list(helmet, /obj/item/coin)), "mixed_sets", "A partly unclassified pack does not pass as pure gear.")
	TEST_ASSERT(!rmh_trade_pack_equipment_group(list(/obj/item/coin, /obj/item/natural/cloth)), "Unclassified packs retain their original category.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(staff), "staves", "An actual staff uses its specific subgroup rather than its polearm parent.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(/obj/item/weapon/greataxe/steel), "axes", "Heavy axes share the subgroup with one-handed axes.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow), "crossbows", "Crossbows use their specific subgroup rather than the firearm group.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(/obj/item/clothing/pants/platelegs), "greaves", "Armoured leggings belong to the leg armour subgroup.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(/obj/item/clothing/neck/bevor), "neck_guards", "An armored wearable uses its equipment slot when it falls outside the common families.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(/obj/item/weapon/polearm/halberd/bardiche/warcutter), "axes", "The Iron War Axe belongs with axes before the general halberd family.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(/obj/item/weapon/hammer/sledgehammer/war), "warhammers", "Combat hammers have their own family before the ordinary hammer branch is excluded.")
	TEST_ASSERT_EQUAL(rmh_trade_equipment_group(/obj/item/gun/ballistic/revolver/grenadelauncher/blowgun), "blowguns", "Dart blowguns are separated from other firearms.")
	TEST_ASSERT(!rmh_trade_equipment_group(/obj/item/weapon/hammer/iron), "A smithing hammer remains a tool.")
	TEST_ASSERT(!rmh_trade_equipment_group(/obj/item/weapon/scabbard), "A sheath carrying a weapon skill is still an accessory.")
	TEST_ASSERT(!rmh_trade_equipment_group(/obj/item/clothing/face/facemask/goldnosechain), "A decorative face accessory without protection is not armor.")
	TEST_ASSERT(!rmh_trade_equipment_group(/obj/item/clothing/shoes/boots), "The small baseline protection of ordinary boots is not combat armor.")

	var/datum/rmh_trade_listing/listing = allocate(/datum/rmh_trade_listing)
	listing.category_id = "private-owner-category"
	listing.display_name = "Unrelated custom sale name"
	var/obj/item/original = allocate(staff)
	var/list/row = listing.ui_row(item = original)
	TEST_ASSERT_EQUAL(row["category_id"], listing.category_id, "A physical listing keeps its proprietor's category.")
	TEST_ASSERT_EQUAL(row["subcategory_id"], "staves", "The physical listing uses the original item type even after it was renamed.")
	row = listing.ui_row(FALSE, item = original)
	TEST_ASSERT(!row["subcategory_id"], "Physical listings must suppress type metadata for unreadable viewers.")

/datum/unit_test/merchant_trade_warehouse_access/Run()
	var/obj/structure/fake_machine/merchantvend/private_vendor = allocate(/obj/structure/fake_machine/merchantvend)
	var/obj/structure/fake_machine/merchantvend/public/public_vendor = allocate(/obj/structure/fake_machine/merchantvend/public)
	var/mob/living/carbon/human/customer = allocate(/mob/living/carbon/human)
	var/datum/mind/mind = allocate(/datum/mind)
	customer.mind = mind
	mind.assigned_role = SSjob.GetJobType(/datum/job/waterdeep_merchant)
	TEST_ASSERT(!private_vendor.can_manage_warehouse(customer), "The Merchant role cannot bypass the GOLDFACE lock.")
	private_vendor.unlock()
	TEST_ASSERT(private_vendor.can_manage_warehouse(customer), "The assigned Waterdeep Guild Merchant may manage their unlocked GOLDFACE.")
	TEST_ASSERT(!public_vendor.can_manage_warehouse(customer), "No viewer can manage a warehouse from a SILVERFACE.")
	mind.assigned_role = SSjob.GetJobType(/datum/job/waterdeep_banker)
	TEST_ASSERT(!private_vendor.can_manage_warehouse(customer), "The Banker's shared guild key must not grant Merchant warehouse access.")

/datum/unit_test/merchant_trade_refund/Run()
	var/obj/structure/fake_machine/merchantvend/public/vendor = allocate(/obj/structure/fake_machine/merchantvend/public)
	var/turf/destination = get_turf(vendor)
	vendor.budget = 1174
	TEST_ASSERT(!vendor.claim_refundable_cash(null), "Refund must reject a missing destination.")
	TEST_ASSERT_EQUAL(vendor.budget, 1174, "A failed refund must restore the reserved cash.")
	vendor.atom_break()
	TEST_ASSERT_EQUAL(vendor.budget, 0, "Breaking a vendor must clear the refunded cash.")
	TEST_ASSERT(!vendor.claim_refundable_cash(destination), "The already refunded cash must not be paid a second time.")
	var/value = 0
	for(var/obj/item/coin/stack in destination)
		value += stack.get_real_price()
	TEST_ASSERT_EQUAL(value, 1174, "Refund must make exact change across all denominations.")

/obj/item/merchant_trade_delivery_test
	name = "delivery failure test item"

/obj/item/merchant_trade_delivery_test/forceMove(atom/destination)
	return FALSE

/datum/unit_test/merchant_trade_delivery_rollback/Run()
	var/turf/destination = run_loc_floor_top_right
	var/obj/item/coin/first = allocate(/obj/item/coin/copper)
	var/obj/item/merchant_trade_delivery_test/failing = allocate(/obj/item/merchant_trade_delivery_test)
	var/list/prepared = list(first, failing)
	TEST_ASSERT(!rmh_trade_deliver_prepared(prepared, destination), "A failed movement must reject the entire batch.")
	TEST_ASSERT(QDELETED(first), "A member that already moved must be reclaimed on rollback.")
	TEST_ASSERT(QDELETED(failing), "A member that refused movement must be removed on rollback.")

/obj/item/fake_machine/merchant/trade_origin_test
	var/exported_value = 0

/obj/item/fake_machine/merchant/trade_origin_test/settle_export(gross, obj/structure/fake_machine/balloon_pad/pad, guild_exempt = FALSE)
	exported_value += gross

/datum/unit_test/merchant_trade_city_airlift/Run()
	var/obj/item/fake_machine/merchant/trade_origin_test/beacon = allocate(/obj/item/fake_machine/merchant/trade_origin_test)
	var/turf/pad_turf = get_step(beacon, EAST)
	var/obj/item/natural/cloth/marked_cloth = allocate(/obj/item/natural/cloth, pad_turf)
	var/obj/item/natural/cloth/ordinary_cloth = allocate(/obj/item/natural/cloth, pad_turf)
	var/obj/item/storage/backpack/satchel/container = allocate(/obj/item/storage/backpack/satchel, pad_turf)
	var/obj/item/storage/backpack/satchel/inner_container = allocate(/obj/item/storage/backpack/satchel)
	var/obj/item/natural/cloth/nested_cloth = allocate(/obj/item/natural/cloth)
	marked_cloth.mark_city_trade_origin()
	nested_cloth.mark_city_trade_origin()
	inner_container.forceMove(container)
	nested_cloth.forceMove(inner_container)
	var/ordinary_value = ordinary_cloth.get_real_price()
	TEST_ASSERT(ordinary_value > 0, "The ordinary material has a positive export price.")
	TEST_ASSERT(rmh_trade_has_city_cargo(container), "City-issued cargo must be detected inside nested containers.")

	var/datum/world_faction/previous_faction = SSmerchant.active_faction
	SSmerchant.active_faction = null
	beacon.next_airlift = world.time - 1
	beacon.process()
	SSmerchant.active_faction = previous_faction
	TEST_ASSERT(!QDELETED(marked_cloth), "A refused item stays on the pad for its owner to collect.")
	TEST_ASSERT(!QDELETED(container) && nested_cloth.loc == inner_container, "Refused nested cargo and its containers remain intact.")
	TEST_ASSERT(QDELETED(ordinary_cloth), "The same cycle still exports ordinary goods.")
	TEST_ASSERT_EQUAL(beacon.exported_value, ordinary_value, "Only ordinary goods generated export value.")
	TEST_ASSERT_EQUAL(length(beacon.sale_history), 1, "Refused goods do not appear in sales history.")
	nested_cloth.forceMove(run_loc_floor_top_right)
	TEST_ASSERT(!rmh_trade_has_city_cargo(container), "Removing city cargo restores eligibility of the original container.")

/datum/unit_test/merchant_trade_city_bundles/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/item/natural/cloth/first = allocate(/obj/item/natural/cloth)
	var/obj/item/natural/cloth/second = allocate(/obj/item/natural/cloth)
	first.mark_city_trade_origin()
	TEST_ASSERT_EQUAL(first.item_interaction(user, second, list()), ITEM_INTERACT_BLOCKING, "Keeping city goods separate avoids tainting ordinary supplies.")
	TEST_ASSERT(!QDELETED(first) && !QDELETED(second), "Refused mixing leaves both originals intact.")
	second.mark_city_trade_origin()
	TEST_ASSERT_EQUAL(first.item_interaction(user, second, list()), ITEM_INTERACT_SUCCESS, "City goods can still be bundled with one another.")
	var/obj/item/natural/bundle/cloth/bundle = locate() in user.contents
	if(!bundle)
		bundle = locate() in get_turf(user)
	TEST_ASSERT_NOTNULL(bundle, "Bundling creates the normal cloth roll.")
	TEST_ASSERT(rmh_trade_has_city_cargo(bundle), "A bundle retains the origin of its inputs.")
	var/obj/item/unit = bundle.spawn_loose_unit(run_loc_floor_top_right)
	allocated += unit
	TEST_ASSERT(unit.has_city_trade_origin(), "A unit split from a city bundle retains its origin.")

/datum/unit_test/merchant_trade_city_resource_reissue/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/structure/fake_machine/technician_workshop/workshop = allocate(/obj/structure/fake_machine/technician_workshop)
	var/obj/item/ingot/iron/marked_iron = allocate(/obj/item/ingot/iron)
	var/obj/item/ingot/iron/ordinary_iron = allocate(/obj/item/ingot/iron)
	marked_iron.mark_city_trade_origin()
	TEST_ASSERT_EQUAL(workshop.item_interaction(user, marked_iron, list()), ITEM_INTERACT_SUCCESS, "The technician may stock city-issued material for use.")
	TEST_ASSERT_EQUAL(workshop.item_interaction(user, ordinary_iron, list()), ITEM_INTERACT_SUCCESS, "The same depot can stock unmarked material.")
	TEST_ASSERT(workshop.withdraw_resource("iron", user), "Both origins can be withdrawn from the depot.")
	var/marked_units = 0
	var/ordinary_units = 0
	for(var/obj/item/ingot/iron/output in get_turf(workshop))
		if(output.has_city_trade_origin())
			marked_units++
		else
			ordinary_units++
	TEST_ASSERT_EQUAL(marked_units, 1, "The same source type is issued with its own city provenance.")
	TEST_ASSERT_EQUAL(ordinary_units, 1, "The unmarked unit does not acquire city provenance.")

	var/turf/debris_turf = run_loc_floor_top_right
	var/obj/item/grown/log/tree/small/log_item = allocate(/obj/item/grown/log/tree/small, debris_turf)
	log_item.mark_city_trade_origin()
	log_item.deconstruct()
	var/sticks = 0
	for(var/obj/item/grown/log/tree/stick/stick in debris_turf)
		TEST_ASSERT(stick.has_city_trade_origin(), "Breaking a city log does not generate unmarked pieces.")
		sticks++
	TEST_ASSERT_EQUAL(sticks, 2, "City wood still produces the normal number of pieces.")
