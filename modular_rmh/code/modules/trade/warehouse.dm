GLOBAL_LIST_EMPTY(rmh_trade_warehouses)
GLOBAL_LIST_EMPTY(rmh_trade_turf_claims)
GLOBAL_LIST_EMPTY(rmh_trade_item_listings)
GLOBAL_VAR_INIT(rmh_trade_next_id, 0)

#define TRADE_WAREHOUSE_MAX_PRICE 100000
#define TRADE_WAREHOUSE_MAX_LABEL 64

/obj/structure/fake_machine
	/// A mapper-assigned ID in the terminal's own trade scope.
	var/trade_warehouse_id

/// Only trusted map configuration provides a network ID. UI input always resolves inside that network.
/proc/rmh_trade_warehouse(warehouse_id, scope, atom/terminal)
	if(!istext(warehouse_id) || !length(warehouse_id) || (scope != "banker" && scope != "merchant"))
		return null
	var/warehouse_key = "[scope]:[warehouse_id]"
	var/datum/rmh_trade_warehouse/warehouse = GLOB.rmh_trade_warehouses[warehouse_key]
	if(!warehouse)
		warehouse = new(warehouse_id, scope)
		GLOB.rmh_trade_warehouses[warehouse_key] = warehouse
	if(terminal)
		warehouse.terminals |= WEAKREF(terminal)
	return warehouse

/proc/rmh_trade_next_id(prefix)
	GLOB.rmh_trade_next_id++
	return "[prefix]-[GLOB.rmh_trade_next_id]"

/datum/rmh_trade_listing
	var/id
	var/category_id
	var/display_name
	var/price
	var/revision = 1
	var/state = "draft"
	var/created_by
	var/list/item_refs = list()
	var/group_key
	var/datum/weakref/reserved_ref

/datum/rmh_trade_listing/proc/ui_row(can_read = TRUE, include_state = FALSE, obj/item/item)
	var/list/row = list(
		"id" = id,
		"category_id" = category_id,
		"name" = can_read ? display_name : stars(display_name),
		"price" = price,
		"revision" = revision,
		"available_count" = QDELETED(item) ? 0 : length(item_refs),
	)
	if(include_state)
		row["state"] = state
	if(can_read && !QDELETED(item))
		row["tooltip"] = rmh_trade_tooltip(item = item)
		rmh_trade_apply_equipment_subcategory(row, rmh_trade_equipment_group(item.type))
	return row

/datum/rmh_trade_warehouse
	var/id
	var/scope
	var/list/obj/structure/stockpile_storage/trade_warehouse/nodes = list()
	var/list/datum/weakref/terminals = list()
	/// Shared category IDs stay stable through renames and preserve creation order.
	var/list/categories = list()
	/// The member IDs are assigned to individual objects, never to item types.
	var/list/items_by_id = list()
	var/list/item_ids = list()
	var/list/datum/rmh_trade_listing/listings = list()
	var/merchant_profit = 0
	var/resale_tax_rate = 0
	var/refresh_timer

/datum/rmh_trade_warehouse/New(warehouse_id, warehouse_scope)
	. = ..()
	id = warehouse_id
	scope = warehouse_scope
	if(scope == "merchant")
		resale_tax_rate = CONFIG_GET(number/merchant_resale_tax_rate)

/datum/rmh_trade_warehouse/Destroy()
	for(var/obj/structure/stockpile_storage/trade_warehouse/node as anything in nodes)
		node.detach_trade_warehouse()
	if(refresh_timer)
		deltimer(refresh_timer)
		refresh_timer = null
	for(var/listing_id in listings)
		remove_listing(listings[listing_id])
	for(var/datum/weakref/item_ref as anything in item_ids)
		var/obj/item/item = item_ref.resolve()
		if(item)
			UnregisterSignal(item, list(COMSIG_MOVABLE_MOVED, COMSIG_MOVABLE_SET_ANCHORED, COMSIG_PARENT_QDELETING))
	GLOB.rmh_trade_warehouses -= "[scope]:[id]"
	return ..()

/datum/rmh_trade_warehouse/proc/queue_refresh()
	if(!refresh_timer && length(terminals) && !QDELETED(src))
		refresh_timer = addtimer(CALLBACK(src, PROC_REF(run_refresh)), 1, TIMER_STOPPABLE)

/// For a caller that has just pushed every terminal itself.
/datum/rmh_trade_warehouse/proc/drop_queued_refresh()
	if(refresh_timer)
		deltimer(refresh_timer)
		refresh_timer = null

/datum/rmh_trade_warehouse/proc/run_refresh()
	refresh_timer = null
	refresh_terminals()

/datum/rmh_trade_warehouse/proc/refresh_terminals()
	for(var/datum/weakref/terminal_ref as anything in terminals)
		var/atom/terminal = terminal_ref.resolve()
		if(!terminal)
			terminals -= terminal_ref
			continue
		SStgui.update_uis(terminal)

/datum/rmh_trade_warehouse/proc/change_turf_claim(turf/tile, delta)
	var/list/claims = GLOB.rmh_trade_turf_claims[tile]
	if(!claims)
		if(delta < 0)
			return
		claims = list()
		GLOB.rmh_trade_turf_claims[tile] = claims
	var/previous_count = length(claims)
	var/new_count = claims[src] + delta
	if(new_count > 0)
		if(!claims[src])
			RegisterSignal(tile, list(COMSIG_ATOM_ENTERED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON), PROC_REF(on_turf_entered))
		claims[src] = new_count
	else
		UnregisterSignal(tile, list(COMSIG_ATOM_ENTERED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON))
		claims -= src
	if(length(claims) == previous_count)
		return
	if(length(claims) == 2 && previous_count == 1)
		log_mapping("Trade warehouse [scope]:[id] overlaps another warehouse at [AREACOORD(tile)]. Neither network can list items from this tile.")
	for(var/obj/item/item in tile)
		sync_item(item)
		for(var/datum/rmh_trade_warehouse/other as anything in claims)
			if(other != src)
				other.sync_item(item)
	if(!length(claims))
		GLOB.rmh_trade_turf_claims -= tile

/datum/rmh_trade_warehouse/proc/on_turf_entered(turf/source, atom/movable/entering)
	SIGNAL_HANDLER
	if(isitem(entering))
		sync_item(entering)

/datum/rmh_trade_warehouse/proc/on_item_moved(obj/item/source)
	SIGNAL_HANDLER
	sync_item(source)

/datum/rmh_trade_warehouse/proc/on_item_deleted(obj/item/source)
	SIGNAL_HANDLER
	var/datum/weakref/item_ref = source.weak_reference
	var/datum/rmh_trade_listing/listing = GLOB.rmh_trade_item_listings[item_ref]
	if(listing && listings[listing.id] == listing)
		if(listing.reserved_ref == item_ref)
			return
		drop_listing_member(listing, item_ref)
		if(!length(listing.item_refs))
			remove_listing(listing)
	forget_item(item_ref, source)

/datum/rmh_trade_warehouse/proc/is_eligible(obj/item/item)
	if(QDELETED(item) || !isturf(item.loc) || item.loc.density || isopenspace(item.loc) || item.anchored || (item.item_flags & DROPDEL))
		return FALSE
	if(length(item.contents) || item.GetComponent(/datum/component/storage) || istype(item, /obj/item/coin) || HAS_TRAIT(item, TRAIT_NODROP))
		return FALSE
	var/obj/item/reagent_containers/food/snacks/food = item
	if(istype(food) && (food.rot_away_timer || food.eat_effect == /datum/status_effect/debuff/rotfood))
		return FALSE
	var/list/claims = GLOB.rmh_trade_turf_claims[item.loc]
	return length(claims) == 1 && claims[src] > 0

/datum/rmh_trade_warehouse/proc/sync_item(obj/item/item)
	if(QDELETED(item))
		return
	var/datum/weakref/item_ref = item.weak_reference
	var/datum/rmh_trade_listing/listing = item_ref ? GLOB.rmh_trade_item_listings[item_ref] : null
	if(listing && listings[listing.id] == listing && listing.reserved_ref == item_ref)
		return
	if(!is_eligible(item))
		if(item_ref)
			forget_item(item_ref, item)
		return
	item_ref = WEAKREF(item)
	if(item_ids[item_ref])
		return
	var/item_id = rmh_trade_next_id("warehouse-item")
	items_by_id[item_id] = item_ref
	item_ids[item_ref] = item_id
	RegisterSignal(item, COMSIG_MOVABLE_MOVED, PROC_REF(on_item_moved))
	RegisterSignal(item, COMSIG_MOVABLE_SET_ANCHORED, PROC_REF(on_item_moved))
	RegisterSignal(item, COMSIG_PARENT_QDELETING, PROC_REF(on_item_deleted), override = TRUE)
	queue_refresh()

/datum/rmh_trade_warehouse/proc/forget_item(datum/weakref/item_ref, obj/item/item)
	var/item_id = item_ids[item_ref]
	if(!item_id)
		return
	items_by_id -= item_id
	item_ids -= item_ref
	if(item)
		UnregisterSignal(item, list(COMSIG_MOVABLE_MOVED, COMSIG_MOVABLE_SET_ANCHORED))
	var/datum/rmh_trade_listing/listing = GLOB.rmh_trade_item_listings[item_ref]
	if(listing && listings[listing.id] == listing)
		if(listing.group_key)
			drop_listing_member(listing, item_ref)
			if(item)
				UnregisterSignal(item, COMSIG_PARENT_QDELETING)
		else if(listing.state != "unavailable")
			listing.state = "unavailable"
			listing.revision++
	else if(item)
		UnregisterSignal(item, COMSIG_PARENT_QDELETING)
	queue_refresh()

/// Only audited simple resources can share a row. Unique state stays with singleton originals.
/proc/rmh_trade_group_key(obj/item/item)
	if(QDELETED(item))
		return null
	switch(item.type)
		if(/obj/item/grown/log/tree/small, /obj/item/natural/clay, /obj/item/natural/cloth, /obj/item/natural/fibers, /obj/item/natural/silk)
			if(!rmh_city_standard_goods(item) || item.reagents?.total_volume || item._datum_components || length(item.status_traits) > (item.has_city_trade_origin() ? 1 : 0) || item.city_refined_salvage)
				return null
		else
			return null
	return json_encode(list(
		"[item.type]", item.name, item.desc, "[item.icon]", item.icon_state, item.color, item.alpha,
		item.recipe_quality, item.examine_quality_tier, item.max_integrity, item.get_integrity(), item.force, item.throwforce,
		item.item_weight, item.w_class, item.heat, item.firefuel, item.melt_amount, "[item.smeltresult]", "[item.main_material]", item.sellprice,
		item.has_city_trade_origin(), !!(item.flags_1 & ADMIN_SPAWNED_1),
	))

/datum/rmh_trade_warehouse/proc/drop_listing_member(datum/rmh_trade_listing/listing, datum/weakref/item_ref)
	if(GLOB.rmh_trade_item_listings[item_ref] != listing)
		return
	GLOB.rmh_trade_item_listings -= item_ref
	listing.item_refs -= item_ref
	listing.revision++
	if(!length(listing.item_refs) && listing.state != "reserved")
		listing.state = "unavailable"
	queue_refresh()

/// Recheck mutable properties at catalogue access and immediately before reservation.
/datum/rmh_trade_warehouse/proc/validate_listing(datum/rmh_trade_listing/listing)
	if(listing.state == "reserved")
		return null
	var/obj/item/representative
	for(var/datum/weakref/item_ref as anything in listing.item_refs.Copy())
		var/obj/item/item = item_ref.resolve()
		if(!is_eligible(item))
			forget_item(item_ref, item)
			continue
		if(listing.group_key && listing.group_key != rmh_trade_group_key(item))
			drop_listing_member(listing, item_ref)
			continue
		if(!representative)
			representative = item
	return representative

/datum/rmh_trade_warehouse/proc/public_categories(can_read = TRUE, include_disconnected = FALSE)
	var/list/rows = list()
	if(!length(nodes) && !include_disconnected)
		return rows
	for(var/category_id in categories)
		var/category_name = categories[category_id]
		rows += list(list("id" = category_id, "name" = can_read ? category_name : stars(category_name)))
	return rows

/datum/rmh_trade_warehouse/proc/public_rows(can_read = TRUE)
	var/list/rows = list()
	for(var/listing_id in listings)
		var/datum/rmh_trade_listing/listing = listings[listing_id]
		if(listing.state != "published")
			continue
		var/obj/item/item = validate_listing(listing)
		if(item && listing.state == "published")
			rows += list(listing.ui_row(can_read, item = item))
	return rows

/datum/rmh_trade_warehouse/proc/owner_data(can_read = TRUE)
	var/list/unlisted = list()
	var/list/grouped = list()
	for(var/item_id in items_by_id)
		var/datum/weakref/item_ref = items_by_id[item_id]
		var/obj/item/item = item_ref.resolve()
		if(GLOB.rmh_trade_item_listings[item_ref] || !is_eligible(item))
			continue
		var/group_key = rmh_trade_group_key(item)
		var/list/row = group_key ? grouped[group_key] : null
		if(row)
			row["available_count"]++
			continue
		row = list("id" = item_id, "name" = item.name, "available_count" = 1, "tooltip" = can_read ? rmh_trade_tooltip(item = item) : null)
		if(group_key)
			grouped[group_key] = row
		unlisted += list(row)
	var/list/listing_rows = list()
	for(var/listing_id in listings)
		var/datum/rmh_trade_listing/listing = listings[listing_id]
		var/obj/item/item = validate_listing(listing)
		var/list/row = listing.ui_row(can_read, include_state = TRUE, item = item)
		var/item_present = !QDELETED(item)
		row["item_present"] = item_present
		row["original_name"] = item?.name
		if(!item_present && listing.state != "reserved")
			row["state"] = "unavailable"
		listing_rows += list(row)
	return list(
		"id" = id,
		"connected" = !!length(nodes),
		"node_count" = length(nodes),
		"categories" = public_categories(include_disconnected = TRUE),
		"unlisted" = unlisted,
		"listings" = listing_rows,
		"profit" = merchant_profit,
		"resale_tax_rate" = resale_tax_rate,
	)

/datum/rmh_trade_warehouse/proc/label(value)
	var/static/carriage_return = ascii2text(13)
	if(!istext(value) || length(value) > TRADE_WAREHOUSE_MAX_LABEL || findtext(value, "\n") || findtext(value, carriage_return))
		return null
	return trim(value)

/datum/rmh_trade_warehouse/proc/category_name_available(display_name, except)
	if(!display_name)
		return FALSE
	var/normalized_name = LOWER_TEXT(display_name)
	for(var/category_id in categories)
		if(category_id != except && LOWER_TEXT(categories[category_id]) == normalized_name)
			return FALSE
	return TRUE

/datum/rmh_trade_warehouse/proc/category_is_empty(category_id)
	for(var/listing_id in listings)
		var/datum/rmh_trade_listing/listing = listings[listing_id]
		if(listing.category_id == category_id)
			return FALSE
	return TRUE

/datum/rmh_trade_warehouse/proc/owner_action(action, list/params, mob/user)
	var/reason
	if(action == "warehouse_category_create" || action == "warehouse_category_rename" || action == "warehouse_category_delete")
		reason = change_category(action, params)
	else if(action == "warehouse_listing_create")
		reason = create_listing(params, user)
	else if(action == "warehouse_listing_edit" || action == "warehouse_listing_publish" || action == "warehouse_listing_unpublish" || action == "warehouse_listing_remove")
		reason = change_listing(action, params)
	else
		return FALSE
	if(reason)
		to_chat(user, span_warning(reason))
	else
		queue_refresh()
	return TRUE

/datum/rmh_trade_warehouse/proc/change_category(action, list/params)
	var/category_id = action == "warehouse_category_create" ? null : params["category_id"]
	if(action != "warehouse_category_create" && (!istext(category_id) || !categories[category_id]))
		return "That category does not exist in this warehouse."
	if(action == "warehouse_category_delete")
		if(!category_is_empty(category_id))
			return "Move or remove every listing in that category first."
		categories -= category_id
		return
	var/display_name = label(params["name"])
	if(!category_name_available(display_name, category_id))
		return "Enter a unique category name of up to [TRADE_WAREHOUSE_MAX_LABEL] characters."
	if(action == "warehouse_category_create")
		category_id = rmh_trade_next_id("warehouse-category")
	categories[category_id] = display_name

/datum/rmh_trade_warehouse/proc/create_listing(list/params, mob/user)
	var/item_id = params["item_id"]
	var/category_id = params["category_id"]
	if(!istext(category_id) || !categories[category_id])
		return "Choose a category in this warehouse first."
	if(!istext(item_id))
		return "Choose an item from the warehouse."
	var/datum/weakref/item_ref = items_by_id[item_id]
	var/obj/item/item = item_ref?.resolve()
	if(!is_eligible(item) || GLOB.rmh_trade_item_listings[item_ref])
		return "That original is no longer available for a new listing."
	var/quantity = isnull(params["quantity"]) ? 1 : params["quantity"]
	if(!rmh_city_integer(quantity, 1, length(items_by_id)))
		return "Choose a whole number of available originals."
	var/group_key = rmh_trade_group_key(item)
	var/list/chosen = list()
	if(quantity == 1)
		chosen += item_ref
	else if(group_key)
		for(var/available_id in items_by_id)
			var/datum/weakref/available_ref = items_by_id[available_id]
			var/obj/item/available = available_ref.resolve()
			if(!GLOB.rmh_trade_item_listings[available_ref] && is_eligible(available) && group_key == rmh_trade_group_key(available))
				chosen += available_ref
				if(length(chosen) == quantity)
					break
	if(length(chosen) != quantity)
		return "That many equivalent originals are no longer available."
	var/display_name = isnull(params["name"]) ? copytext(item.name, 1, TRADE_WAREHOUSE_MAX_LABEL + 1) : label(params["name"])
	var/price = params["price"]
	if(!display_name || (!isnull(price) && !rmh_city_integer(price, 1, TRADE_WAREHOUSE_MAX_PRICE)))
		return "Enter a valid listing name and whole unit price."
	var/datum/rmh_trade_listing/listing = new
	listing.id = rmh_trade_next_id("warehouse-listing")
	listing.category_id = category_id
	listing.display_name = display_name
	listing.price = price
	listing.created_by = user?.ckey
	listing.item_refs = chosen
	listing.group_key = quantity > 1 ? group_key : null
	listings[listing.id] = listing
	for(var/datum/weakref/chosen_ref as anything in chosen)
		GLOB.rmh_trade_item_listings[chosen_ref] = listing

/datum/rmh_trade_warehouse/proc/change_listing(action, list/params)
	var/listing_id = params["listing_id"]
	if(!istext(listing_id))
		return "That listing does not exist."
	var/datum/rmh_trade_listing/listing = listings[listing_id]
	if(!listing || listing.revision != params["revision"] || listing.state == "reserved")
		return "This listing changed. Review the current listing and try again."
	if(action == "warehouse_listing_remove")
		remove_listing(listing)
		return
	if(!validate_listing(listing) || listing.revision != params["revision"])
		return "Review the current originals on the floor of this warehouse."
	if(action == "warehouse_listing_unpublish")
		listing.state = "draft"
		listing.revision++
		return
	if(listing.state != "draft")
		return "Return the listing to draft before editing or publishing."
	if(action == "warehouse_listing_publish")
		if(!listing.price || !listing.display_name || !categories[listing.category_id])
			return "Save the listing's name, category and price before publishing."
		listing.state = "published"
		listing.revision++
		return
	var/category_id = params["category_id"]
	var/display_name = label(params["name"])
	var/price = params["price"]
	if(!istext(category_id) || !categories[category_id] || !display_name || !isnum(price) || !(price >= 1 && price <= TRADE_WAREHOUSE_MAX_PRICE) || price != round(price))
		return "Choose a category and enter a name and a whole price from 1 to [TRADE_WAREHOUSE_MAX_PRICE]."
	listing.category_id = category_id
	listing.display_name = display_name
	listing.price = price
	listing.revision++

/datum/rmh_trade_warehouse/proc/remove_listing(datum/rmh_trade_listing/listing)
	listings -= listing.id
	for(var/datum/weakref/item_ref as anything in listing.item_refs)
		GLOB.rmh_trade_item_listings -= item_ref
		var/obj/item/item = item_ref.resolve()
		if(item && !item_ids[item_ref])
			UnregisterSignal(item, COMSIG_PARENT_QDELETING)
	qdel(listing)

/// Call only after reserving the quoted budget. There are no waits between validation and delivery.
/datum/rmh_trade_warehouse/proc/take_listing(listing_id, revision, price, turf/destination)
	if(!istext(listing_id) || !rmh_city_valid_turf(destination) || isopenspace(destination))
		return null
	var/datum/rmh_trade_listing/listing = listings[listing_id]
	if(!listing || listing.state != "published" || listing.revision != revision || listing.price != price)
		return null
	var/obj/item/item = validate_listing(listing)
	if(!item || listing.revision != revision || item.loc == destination)
		return null
	var/turf/origin = item.loc
	var/datum/weakref/item_ref = WEAKREF(item)
	listing.state = "reserved"
	listing.reserved_ref = item_ref
	item.forceMove(destination)
	var/delivered = !QDELETED(item) && item.loc == destination
	if(!delivered && !QDELETED(item) && item.loc != origin)
		item.forceMove(origin)
	listing.reserved_ref = null
	listing.state = "published"
	if(!delivered && !QDELETED(item) && item.loc == origin && is_eligible(item))
		return null
	drop_listing_member(listing, item_ref)
	forget_item(item_ref, item)
	if(!length(listing.item_refs))
		remove_listing(listing)
	if(is_eligible(item))
		sync_item(item)
	return delivered ? item : null

/datum/rmh_trade_warehouse/proc/invalidate_listing_quotes()
	for(var/listing_id in listings)
		var/datum/rmh_trade_listing/listing = listings[listing_id]
		listing.revision++
	queue_refresh()

#undef TRADE_WAREHOUSE_MAX_PRICE
#undef TRADE_WAREHOUSE_MAX_LABEL
