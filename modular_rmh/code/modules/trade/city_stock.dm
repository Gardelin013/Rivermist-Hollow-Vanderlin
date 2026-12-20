#define CITY_STOCK_MAX_UNITS 10000
#define CITY_INTAKE_BATCH_SIZE 64
// Match the reagent holder's precision when comparing initialized volumes.
#define CITY_REAGENT_VOLUME_TOLERANCE 0.0001

/// Round-start compatibility switch. Existing on-map inventories stay physical when disabled.
/datum/config_entry/flag/rmh_virtual_city_stockpile
	config_entry_value = TRUE

/// Numeric stock is keyed by a server-issued variant ID. Management caps apply across subtypes.
/datum/stock/stockpile
	var/city_min_quality = 1
	var/city_max_quality = 1
	var/city_subtypes = FALSE
	var/city_revision = 1
	var/list/city_buckets
	var/list/city_quality_caps

/datum/stock/stockpile/proc/initialize_city_stock()
	city_amount = max(0, held_items)
	city_limit = max(city_amount, city_limit)
	auto_eligible = (city_category in rmh_city_category_labels())
	auto_batch = clamp(auto_batch, 1, min(importexport_amt, city_limit))
	auto_floor = clamp(auto_floor, 0, city_limit)
	city_buckets = list()
	for(var/quality in city_min_quality to city_max_quality)
		city_buckets["q[quality]"] = list("type" = item_type, "quality" = quality, "amount" = quality == 1 ? city_amount : 0, "imported" = 0, "cost" = 0)

/datum/stock/stockpile/proc/get_city_amount(key = "q1")
	return city_buckets?[key]?["amount"] || 0

/datum/stock/stockpile/proc/get_quality_amount(quality)
	var/total = 0
	for(var/key in city_buckets)
		var/list/bucket = city_buckets[key]
		if(bucket["quality"] == quality)
			total += bucket["amount"]
	return total

/datum/stock/stockpile/proc/get_quality_limit(quality)
	if(city_min_quality == city_max_quality)
		return city_limit
	var/configured = city_quality_caps?["q[quality]"]
	if(!isnull(configured))
		return min(city_limit, configured)
	return quality == 1 ? city_limit : max(1, floor(city_limit / 4))

/datum/stock/stockpile/proc/set_quality_limit(key, value)
	if(city_stock_busy || city_min_quality == city_max_quality || !istext(key) || !rmh_city_integer(value, 0, CITY_STOCK_MAX_UNITS))
		return FALSE
	for(var/quality in city_min_quality to city_max_quality)
		if(key != "q[quality]")
			continue
		if(value && value < get_quality_amount(quality))
			return FALSE
		LAZYINITLIST(city_quality_caps)
		city_quality_caps[key] = value
		city_revision++
		return TRUE
	return FALSE

/datum/stock/stockpile/proc/accepts_units(quantity, quality = 1)
	return !city_stock_busy && rmh_city_integer(quality, city_min_quality, city_max_quality) && rmh_city_integer(quantity, 1, available_city_room(quality))

/datum/stock/stockpile/proc/available_city_room(quality)
	return max(0, min(city_limit - city_amount, get_quality_limit(quality) - get_quality_amount(quality)))

/datum/stock/stockpile/proc/has_units(quantity, key = "q1")
	return !city_stock_busy && istext(key) && rmh_city_integer(quantity, 1, CITY_STOCK_MAX_UNITS) && get_city_amount(key) >= quantity

/datum/stock/stockpile/proc/set_city_limit(new_limit)
	if(city_stock_busy || !rmh_city_integer(new_limit, max(1, city_amount), CITY_STOCK_MAX_UNITS))
		return FALSE
	city_limit = new_limit
	city_revision++
	return TRUE

/proc/rmh_city_quality_multiplier(quality)
	switch(quality)
		if(0)
			return 0.75
		if(2)
			return 1.15
		if(3)
			return 1.30
		if(4)
			return 1.50
	return 1

/datum/stock/stockpile/proc/city_payout(quality = 1)
	return max(0, round(payout_price * rmh_city_quality_multiplier(quality) + 0.5))

/datum/stock/stockpile/proc/city_buy_price(quality = 1)
	if(!withdraw_price)
		return 0
	return max(city_payout(quality) + 1, CEILING(withdraw_price * rmh_city_quality_multiplier(quality), 1))

/datum/stock/stockpile/proc/quote_deposit(quantity, quality = 1)
	return city_payout(quality) * quantity

/datum/stock/stockpile/proc/admission_units(obj/item/item)
	if(QDELETED(item) || !accept_enabled || !check_item(item) || !rmh_city_integer(item.recipe_quality, city_min_quality, city_max_quality))
		return 0
	var/quantity = 1
	if(istype(item, /obj/item/natural/bundle))
		var/obj/item/natural/bundle/bundle = item
		if(bundle.stacktype != item_type || bundle.stacktype != initial(bundle.stacktype) || bundle.maxamount != initial(bundle.maxamount) || !rmh_city_integer(bundle.amount, 2, bundle.maxamount))
			return 0
		quantity = bundle.amount
	else if(!matches_city_type(item.type))
		return 0
	if(!rmh_city_standard_goods(item))
		return 0
	return quantity

/datum/stock/stockpile/proc/matches_city_type(candidate_type)
	if(candidate_type == item_type)
		return TRUE
	if(!city_subtypes || !ispath(candidate_type, item_type) || candidate_type == /obj/item/natural/worms/leech/wild)
		return FALSE
	var/obj/item/candidate = candidate_type
	return initial(candidate.abstract_type) != candidate_type

/// Paid and free City intake share the same validation, inventory transfer and stock commit.
/datum/stock/stockpile/proc/deposit_units(obj/item/item, mob/user, obj/structure/fake_machine/terminal, paid)
	if(QDELETED(item) || (paid && rmh_trade_has_city_cargo(item)))
		return null
	var/offered = admission_units(item)
	if(!offered)
		return null
	var/quality = item.recipe_quality
	var/obj/item/natural/bundle/bundle = item
	var/quantity = istype(bundle) ? min(offered, available_city_room(quality)) : offered
	if(!accepts_units(quantity, quality))
		return null
	var/remainder = offered - quantity
	var/payout = paid ? quote_deposit(quantity, quality) : 0
	if(payout && !SStreasury.can_pay_city_intake(user, payout, SStreasury.city_intake_reserve))
		return null
	city_stock_busy = TRUE
	var/turf/origin = get_turf(item)
	var/was_held = item.loc == user
	var/secured = rmh_city_secure_item(item, user, terminal)
	var/valid = secured && !QDELETED(terminal) && !QDELETED(user) && item.recipe_quality == quality && admission_units(item) == offered
	var/obj/item/loose_remainder
	if(valid && remainder == 1)
		loose_remainder = bundle.spawn_loose_unit(null)
		valid = !QDELETED(loose_remainder) && !loose_remainder.loc
	var/returned_city_goods = valid && item.has_city_trade_origin()
	if(paid && valid && rmh_trade_has_city_cargo(item))
		valid = FALSE
	if(valid && payout)
		valid = SStreasury.can_pay_city_intake(user, payout, SStreasury.city_intake_reserve) && SStreasury.give_money_account(payout, user, "City stock intake: [name]", transaction_type = "city_stock_payout")
	if(!valid)
		if(!QDELETED(loose_remainder))
			qdel(loose_remainder)
		rmh_city_restore_item(item, user, origin, was_held)
		city_stock_busy = FALSE
		return null

	var/list/bucket = bucket_for_deposit(item, quality)
	bucket["amount"] += quantity
	city_amount += quantity
	var/obj/item/reagent_containers/food/snacks/fish/fish = item
	if(istype(fish))
		if(!bucket["fish_sizes"])
			bucket["fish_sizes"] = list()
		var/list/fish_sizes = bucket["fish_sizes"]
		fish_sizes += list(list("size" = fish.size, "weight" = fish.weight, "traits" = fish.fish_traits.Copy()))
	if(returned_city_goods)
		// Redonation adds units without creating locally sourced export credit.
		bucket["imported"] += quantity
	city_revision++
	if(remainder > 1)
		bundle.amount = remainder
		bundle.update_bundle()
		rmh_city_restore_item(bundle, user, origin, was_held)
	else
		qdel(item)
		if(loose_remainder)
			rmh_city_restore_item(loose_remainder, user, origin, was_held)
	city_stock_busy = FALSE
	if(payout)
		record_round_statistic(STATS_STOCKPILE_EXPANSES, payout)
	return list("quantity" = quantity, "payout" = payout)

/datum/stock/stockpile/proc/bucket_for_deposit(obj/item/item, quality)
	var/key = "q[quality]"
	var/obj/item/natural/worms/leech/leech = item
	var/clay_material
	if(item.type == /obj/item/natural/clay && item.main_material != /datum/material/clay)
		clay_material = item.main_material
		key += ":[clay_material]"
	if(city_subtypes && (item.type != item_type || istype(leech)))
		key += ":[item.type]"
		if(istype(leech))
			key += ":[leech.blood_sucking]:[leech.toxin_healing]"
	var/list/bucket = city_buckets[key]
	if(!bucket)
		bucket = list("type" = item.type, "quality" = quality, "amount" = 0, "imported" = 0, "cost" = 0)
		if(clay_material)
			bucket["clay_material"] = clay_material
		if(istype(leech))
			bucket["blood_sucking"] = leech.blood_sucking
			bucket["toxin_healing"] = leech.toxin_healing
		city_buckets[key] = bucket
	return bucket

/datum/stock/stockpile/proc/withdraw_city_unit(turf/destination, key = "q1")
	if(withdraw_disabled || !has_units(1, key) || !rmh_city_valid_turf(destination))
		return null
	city_stock_busy = TRUE
	var/list/bucket = city_buckets[key]
	var/obj/item/item = rmh_city_create_unit(bucket["type"], bucket["quality"], bucket)
	if(!QDELETED(item) && !item.loc)
		item.mark_city_trade_origin(refined = istype(src, /datum/stock/stockpile/catalog/refined) || (istype(item, /obj/item/ore) && ispath(item.smeltresult, /obj/item/ingot)))
		item.forceMove(destination)
	if(QDELETED(item) || item.loc != destination)
		if(!QDELETED(item))
			qdel(item)
		city_stock_busy = FALSE
		return null
	remove_city_units(1, key)
	city_stock_busy = FALSE
	return item

/proc/rmh_city_create_unit(item_path, quality, list/variant)
	var/obj/item/item
	if(item_path == /obj/item/natural/stone)
		item = new /obj/item/natural/stone(null, FALSE)
	else if(item_path == /obj/item/natural/clay)
		var/clay_material = variant?["clay_material"]
		item = new /obj/item/natural/clay(null, clay_material ? clay_material : /datum/material/clay)
	else if(ispath(item_path, /obj/item/ingot))
		item = new item_path(null, quality, FALSE)
	else if(ispath(item_path, /obj/item/natural/worms/leech))
		var/obj/item/natural/worms/leech/leech = new item_path(null, TRUE)
		if(!QDELETED(leech) && !isnull(variant?["blood_sucking"]))
			leech.blood_sucking = variant["blood_sucking"]
			leech.toxin_healing = variant["toxin_healing"]
		item = leech
	else if(ispath(item_path, /obj/item/reagent_containers/food/snacks/fish))
		var/obj/item/reagent_containers/food/snacks/fish/fish = new item_path(null, FALSE)
		if(QDELETED(fish))
			return null
		var/list/fish_sizes = variant?["fish_sizes"]
		var/list/catch_data = length(fish_sizes) && length(fish_sizes) == variant["amount"] ? fish_sizes[1] : null
		if(catch_data)
			var/list/traits = catch_data["traits"]
			fish.fish_traits = traits.Copy()
		fish.set_status(FISH_DEAD, silent = TRUE)
		fish.apply_traits(FALSE)
		fish.update_size_and_weight(catch_data ? catch_data["size"] : fish.average_size, catch_data ? catch_data["weight"] : fish.average_weight)
		item = fish
	else
		item = new item_path()
	if(QDELETED(item))
		return null
	if(!istype(item, /obj/item/ingot) && item.recipe_quality != quality)
		item.set_quality(quality)
	if(item.recipe_quality != quality)
		qdel(item)
		return null
	return item

/// Quote each visible variant without generating an item or sending any instance references.
/datum/stock/stockpile/proc/city_variant_rows(can_read)
	var/list/rows = list()
	for(var/quality in city_min_quality to city_max_quality)
		for(var/key in city_buckets)
			var/list/bucket = city_buckets[key]
			if(bucket["quality"] != quality || !bucket["amount"] || key == "q1")
				continue
			var/obj/item/item_path = bucket["type"]
			var/variant_name = item_path == item_type ? name : initial(item_path.name)
			if(ispath(item_path, /obj/item/natural/fur) && item_path != item_type)
				var/path_text = "[item_path]"
				variant_name = "[capitalize(copytext(path_text, findlasttext(path_text, "/") + 1))] fur"
			if(bucket["clay_material"])
				var/datum/material/material = bucket["clay_material"]
				variant_name = "[initial(material.name)] clay"
			if(!isnull(bucket["blood_sucking"]))
				variant_name += " ([bucket["blood_sucking"]] blood, [bucket["toxin_healing"]] cleansing)"
			rows += list(list(
				"key" = key,
				"name" = can_read ? variant_name : stars(variant_name),
				"grade" = quality == 1 ? null : quality,
				"held" = bucket["amount"],
				"limit" = get_quality_limit(quality),
				"payout" = city_payout(quality),
				"price" = city_buy_price(quality),
			))
	return rows

/datum/stock/stockpile/proc/city_quality_settings()
	var/list/rows = list()
	if(city_min_quality == city_max_quality)
		return rows
	for(var/quality in city_min_quality to city_max_quality)
		var/key = "q[quality]"
		var/configured = city_quality_caps?[key]
		rows += list(list(
			"key" = key,
			"grade" = quality,
			"amount" = get_quality_amount(quality),
			"limit" = get_quality_limit(quality),
			"configured" = isnull(configured) ? get_quality_limit(quality) : configured,
		))
	return rows

/datum/stock/stockpile/proc/projected_auto_quantity()
	return max(0, min(auto_batch, importexport_amt, auto_floor - get_city_amount(), city_limit - city_amount, get_quality_limit(1) - get_quality_amount(1)))

/datum/stock/stockpile/proc/quote_city_import(quantity, automatic = FALSE)
	if(!rmh_city_integer(importexport_amt, 1, CITY_STOCK_MAX_UNITS) || !rmh_city_integer(quantity, 1, importexport_amt))
		return null
	if(!automatic)
		return quantity == importexport_amt ? get_import_price() : null
	if(!auto_eligible)
		return null
	var/import_total = CEILING(get_import_price() * quantity / importexport_amt, 1)
	var/export_total = CEILING(get_export_price() * quantity / importexport_amt, 1)
	return max(import_total, export_total, 1)

/datum/stock/stockpile/proc/import_city_units(quantity, expected_price, automatic = FALSE)
	if(!accepts_units(quantity) || !rmh_city_integer(expected_price, 1, SStreasury.treasury_value))
		return FALSE
	if(expected_price != quote_city_import(quantity, automatic))
		return FALSE
	if(automatic && (!SStreasury.city_auto_import_enabled || !auto_enabled || quantity != projected_auto_quantity()))
		return FALSE
	if(automatic && (SStreasury.city_auto_import_spent + expected_price > SStreasury.city_auto_import_cap || SStreasury.treasury_value - expected_price < SStreasury.city_auto_import_reserve))
		return FALSE
	var/source = automatic ? "City auto-import" : "City manual import"
	var/list/bucket = city_buckets["q1"]
	bucket["amount"] += quantity
	bucket["imported"] += quantity
	bucket["cost"] += expected_price
	city_amount += quantity
	city_revision++
	SStreasury.give_money_treasury(-expected_price, "[source]: [quantity] [name]")
	record_round_statistic(STATS_STOCKPILE_IMPORTS_VALUE, expected_price)
	if(automatic)
		SStreasury.city_auto_import_spent += expected_price
	raise_demand()
	return TRUE

/// Use baseline units in the same bucket order for quoting and settlement.
/datum/stock/stockpile/proc/city_export_buckets(quantity)
	var/list/selection = list()
	for(var/key in city_buckets)
		var/list/bucket = city_buckets[key]
		if(bucket["quality"] != 1 || !bucket["amount"])
			continue
		var/units = min(quantity, bucket["amount"])
		selection[key] = units
		quantity -= units
		if(!quantity)
			return selection
	return null

/datum/stock/stockpile/proc/quote_city_export(quantity)
	if(!rmh_city_integer(quantity, 1, CITY_STOCK_MAX_UNITS) || quantity != importexport_amt)
		return null
	var/list/selection = city_export_buckets(quantity)
	if(!selection)
		return null
	var/market_price = get_export_price()
	var/imported_quantity = 0
	var/import_credit = 0
	for(var/key in selection)
		var/list/bucket = city_buckets[key]
		var/units = min(selection[key], bucket["imported"])
		imported_quantity += units
		import_credit += min(imported_cost_share(bucket, units), floor(market_price * units / quantity))
	return market_price - max(0, floor(market_price * imported_quantity / quantity) - import_credit)

/datum/stock/stockpile/proc/imported_cost_share(list/bucket, quantity)
	if(!quantity || !bucket["imported"])
		return 0
	return floor(bucket["cost"] * quantity / bucket["imported"])

/datum/stock/stockpile/proc/remove_city_units(quantity, key = "q1")
	var/list/bucket = city_buckets[key]
	var/imported_quantity = min(quantity, bucket["imported"])
	bucket["cost"] -= imported_cost_share(bucket, imported_quantity)
	bucket["imported"] -= imported_quantity
	var/list/fish_sizes = bucket["fish_sizes"]
	var/catches_removed = max(0, quantity - (bucket["amount"] - length(fish_sizes)))
	if(catches_removed)
		fish_sizes.Cut(1, catches_removed + 1)
	bucket["amount"] -= quantity
	if(!bucket["amount"] && key != "q[bucket["quality"]]")
		city_buckets -= key
	city_amount -= quantity
	city_revision++

/datum/stock/stockpile/proc/export_city_batch(quantity, expected_price)
	if(city_stock_busy)
		return FALSE
	var/quote = quote_city_export(quantity)
	if(!isnum(quote) || !isnum(expected_price) || expected_price != quote)
		return FALSE
	var/list/selection = city_export_buckets(quantity)
	for(var/key in selection)
		remove_city_units(selection[key], key)
	if(expected_price)
		SStreasury.give_money_treasury(expected_price, "City export: [quantity] [name]")
		record_round_statistic(STATS_STOCKPILE_EXPORTS_VALUE, expected_price)
	lower_demand()
	return TRUE

/proc/rmh_city_integer(value, minimum, maximum)
	return isnum(value) && value >= minimum && value <= maximum && value == round(value)

/proc/rmh_city_standard_goods(obj/item/item)
	if(item.item_flags & (DROPDEL|IN_STORAGE) || HAS_TRAIT(item, TRAIT_NODROP))
		return FALSE
	var/obj/item/ingot/ingot = item
	var/obj/item/natural/worms/leech/leech = item
	var/obj/item/reagent_containers/food/snacks/fish/fish = item
	if(item.anchored || (item.obj_broken && !istype(fish)) || length(item.contents))
		return FALSE
	if(item.type == /obj/item/natural/clay)
		var/datum/material/material = item.main_material
		if(!ispath(material, /datum/material/clay) || item.name != "[LOWER_TEXT(initial(material.name))] clay lump")
			return FALSE
	else if(!istype(ingot) && !istype(leech) && item.name != initial(item.name))
		return FALSE
	var/obj/item/reagent_containers/food/snacks/produce/produce = item
	if(item.heat != initial(item.heat) || item.melting_material != initial(item.melting_material))
		return FALSE
	if(item.uses_integrity)
		if(item.max_integrity != initial(item.max_integrity) || (!istype(fish) && item.get_integrity() != item.max_integrity))
			return FALSE
	if(length(item.enchantments))
		if(item.type != /obj/item/ore/silver && item.type != /obj/item/ingot/silver)
			return FALSE
		if(length(item.enchantments) != 1 || !SSenchantment.has_enchantment(item, /datum/enchantment/silver))
			return FALSE
	var/obj/item/natural/natural = item
	if(istype(natural) && natural.quality != initial(natural.quality))
		return FALSE
	var/obj/item/natural/stone/stone = item
	if(istype(stone))
		if(stone.magic_power || stone.magicstone || stone.throwforce != initial(stone.throwforce))
			return FALSE
		if(length(stone.possible_item_intents) != 1 || !(/datum/intent/hit in stone.possible_item_intents))
			return FALSE
	var/obj/item/grown/log/tree/log = item
	if(istype(log) && log.quality != initial(log.quality))
		return FALSE
	var/obj/item/ore/ore = item
	if(istype(ore) && (ore.mill_yield_bonus != (ore.recipe_quality - 1) * 0.2 || ore.melt_amount != ore.melt_amount_at_quality(ore.recipe_quality)))
		return FALSE
	if(istype(ingot) && !rmh_city_standard_ingot(ingot))
		return FALSE
	if(istype(leech))
		if(leech.blood_storage || leech.reagents?.total_volume || leech.giving || leech.max_storage != initial(leech.max_storage) || leech.blood_maximum != initial(leech.blood_maximum) || leech.drainage != initial(leech.drainage))
			return FALSE
		if(leech.blood_sucking < 0 || leech.blood_sucking > max(1, initial(leech.blood_sucking) * 2) || leech.toxin_healing < 0 || leech.toxin_healing > max(1, initial(leech.toxin_healing)))
			return FALSE
	var/obj/item/mana_battery/mana_crystal/small/crystal = item
	if(istype(crystal))
		if(crystal.mana_pool?.type != /datum/mana_pool/mana_battery/mana_crystal/small || crystal.mana_pool.maximum_mana_capacity != MANA_CRYSTAL_BASE_MANA_CAPACITY / 2 || crystal.mana_pool.amount != 0)
			return FALSE
	var/obj/item/reagent_containers/food/snacks/egg/egg = item
	if(istype(egg) && egg.fertile)
		return FALSE
	if(istype(fish) && !rmh_city_standard_fish(fish))
		return FALSE
	var/obj/item/reagent_containers/container = item
	if(istype(container))
		if(!istype(fish) && !rmh_city_standard_reagents(container))
			return FALSE
	else if(item.type == /obj/item/alch/bone)
		var/static/list/bone_marrow = list(/datum/reagent/consumable/nutriment/bone_marrow = 20)
		if(!rmh_city_matches_reagents(item.reagents, bone_marrow))
			return FALSE
	else if(item.reagents?.total_volume)
		return FALSE
	var/obj/item/reagent_containers/food/snacks/food = item
	if(istype(food))
		if(food.bitecount || food.modified || food.dry != initial(food.dry) || food.burning || (food.cooktime && food.cooking >= food.cooktime) || food.rotprocess != initial(food.rotprocess))
			return FALSE
		if(food.nutrition != initial(food.nutrition) || food.vitamin != initial(food.vitamin) || food.ingredient_size != initial(food.ingredient_size) || food.bitesize != initial(food.bitesize) || (!istype(fish) && food.slices_num != initial(food.slices_num)))
			return FALSE
		if(istype(food, /obj/item/reagent_containers/food/snacks/rotten) || food.eat_effect == /datum/status_effect/debuff/rotfood || (food.rotprocess && food.warming < -food.rotprocess))
			return FALSE
	if(istype(produce) && !rmh_city_standard_produce(produce))
		return FALSE
	return TRUE

/proc/rmh_city_standard_ingot(obj/item/ingot/ingot)
	if(ingot.currecipe || ingot.melt_amount != initial(ingot.melt_amount))
		return FALSE
	var/quality = ingot.recipe_quality
	if(quality <= 1 && ingot.name == initial(ingot.name) && ingot.desc == initial(ingot.desc))
		return TRUE
	var/static/datum/quality_calculator/metallurgy/calculator = new
	var/base_name = initial(ingot.name)
	var/base_desc = initial(ingot.desc)
	for(var/grade in (quality == 0 ? list(-1, 0) : list(quality)))
		var/list/descriptor = calculator.get_quality_data(grade)
		var/prefix = descriptor["name_prefix"]
		var/suffix = descriptor["description"]
		var/list/prefixes = islist(prefix) ? prefix : list(prefix)
		var/list/suffixes = islist(suffix) ? suffix : list(suffix)
		for(var/allowed_prefix in prefixes)
			if(ingot.name != (allowed_prefix ? "[allowed_prefix] [base_name]" : base_name))
				continue
			for(var/allowed_suffix in suffixes)
				if(ingot.desc == (allowed_suffix ? "[base_desc]\n[allowed_suffix]" : base_desc))
					return TRUE
	return FALSE

/proc/rmh_city_standard_fish(obj/item/reagent_containers/food/snacks/fish/fish)
	if(fish.get_integrity() <= 0 || fish.bites_amount)
		return FALSE
	// These traits carry a special appraisal or trigger additional loot on death.
	if((/datum/fish_trait/prehistoric in fish.fish_traits) || (/datum/fish_trait/treasure_hunter in fish.fish_traits))
		return FALSE
	if(fish.average_size != initial(fish.average_size) || fish.average_weight != initial(fish.average_weight))
		return FALSE
	if(!rmh_city_integer(fish.size, max(1, round(fish.average_size / MAX_FISH_DEVIATION_COEFF)), round(fish.average_size * MAX_FISH_DEVIATION_COEFF)) || !rmh_city_integer(fish.weight, max(1, round(fish.average_weight / MAX_FISH_DEVIATION_COEFF)), round(fish.average_weight * MAX_FISH_DEVIATION_COEFF)))
		return FALSE
	var/list/native_traits = SSfishing.fish_properties?[fish.type]?["native_traits"]
	if(!islist(native_traits) || length(native_traits - fish.fish_traits))
		return FALSE
	var/list/spontaneous_traits = GLOB.spontaneous_fish_traits[fish.type]
	for(var/trait_path in fish.fish_traits)
		if(!(trait_path in native_traits) && !spontaneous_traits?[trait_path])
			return FALSE
	var/expected_slices = max(round(fish.size / fish.average_size * initial(fish.slices_num), 1), 1)
	if(fish.slices_num != expected_slices)
		return FALSE
	var/list/expected_reagents = fish.get_edible_reagents_to_add(fish.weight / FISH_WEIGHT_BITE_DIVISOR)
	return rmh_city_matches_reagents(fish.reagents, expected_reagents, tolerance = 0.01)

/proc/rmh_city_standard_reagents(obj/item/reagent_containers/container)
	// This is the instance's reagent recipe. Mixing changes the separate holder.
	var/list/declared_reagents = container.list_reagents
	var/list/expected_reagents = declared_reagents
	var/obj/item/reagent_containers/food/snacks/food = container
	if(istype(food) && initial(food.nutrition))
		// Snacks add their nutritional reagents before the declared list at initialization.
		expected_reagents = islist(declared_reagents) ? declared_reagents.Copy() : list()
		var/food_yield = SOLID_FOOD_NUTRITION(initial(food.nutrition))
		var/vitamin_fraction = initial(food.vitamin)
		var/nutriment = food_yield * (1 - vitamin_fraction)
		if(nutriment > 0)
			expected_reagents[/datum/reagent/consumable/nutriment] += nutriment
		if(vitamin_fraction > 0)
			expected_reagents[/datum/reagent/consumable/nutriment/vitamin] += food_yield * vitamin_fraction
	return rmh_city_matches_reagents(container.reagents, expected_reagents)

/proc/rmh_city_matches_reagents(datum/reagents/holder, list/expected_reagents, tolerance = CITY_REAGENT_VOLUME_TOLERANCE)
	var/list/actual_reagents = holder?.reagent_list
	if(length(expected_reagents) != length(actual_reagents))
		return FALSE
	for(var/datum/reagent/reagent as anything in actual_reagents)
		var/expected_volume = expected_reagents[reagent.type]
		if(!isnum(expected_volume) || abs(reagent.volume - expected_volume) > tolerance)
			return FALSE
	return TRUE

/proc/rmh_city_standard_produce(obj/item/reagent_containers/food/snacks/produce/produce)
	if(produce.seed != initial(produce.seed))
		return FALSE
	var/datum/plant_genetics/genetics = produce.source_genetics
	// Ordinary crops naturally acquire trait variations when harvested. Named varieties and hybrids keep their originals.
	return !genetics || !(genetics.variety_name || genetics.seed_identity_modifier || genetics.parent_a || genetics.parent_b)

/proc/rmh_city_valid_turf(turf/destination)
	return istype(destination, /turf/open) && !destination.density

/proc/rmh_city_secure_item(obj/item/item, mob/user, obj/structure/fake_machine/terminal)
	if(QDELETED(item) || item.anchored || item.item_flags & DROPDEL || HAS_TRAIT(item, TRAIT_NODROP))
		return FALSE
	if(item.loc == user)
		if(!user.get_held_index_of_item(item) || !user.transferItemToLoc(item))
			return FALSE
	else if(item.loc == get_turf(terminal))
		item.moveToNullspace()
	else
		return FALSE
	return !QDELETED(item) && !item.loc

/proc/rmh_city_restore_item(obj/item/item, mob/user, turf/origin, was_held)
	if(QDELETED(item) || item.loc)
		return
	if(was_held && !QDELETED(user) && user.put_in_hands(item, merge_stacks = FALSE))
		return
	if(origin)
		item.forceMove(origin)

/datum/controller/subsystem/treasury
	var/city_virtual_enabled = FALSE
	var/city_intake_reserve = 200
	var/list/city_trade_managers
	var/list/city_inflight_items

/datum/controller/subsystem/treasury/proc/can_pay_city_intake(mob/user, payout, reserve = 0)
	var/account_key = resolve_bank_account_key(user)
	return payout <= treasury_value - reserve && (account_key in bank_accounts)

/datum/controller/subsystem/treasury/proc/find_city_trade_stock(stock_id)
	if(!istext(stock_id))
		return null
	for(var/datum/stock/stock as anything in stockpile_datums)
		if(stock.city_trade_id == stock_id)
			return stock
	return null

/// Catalogue tooltips keyed by city trade id. They never change in a round, so a window sends them once as static data.
/datum/controller/subsystem/treasury/proc/city_trade_tooltips(include_imports = FALSE)
	var/list/tooltips = list()
	for(var/datum/stock/stock as anything in stockpile_datums)
		if(!istype(stock, /datum/stock/stockpile) && !(include_imports && istype(stock, /datum/stock/import)))
			continue
		var/list/tooltip = rmh_trade_tooltip(stock.item_type)
		if(tooltip)
			tooltips[stock.city_trade_id] = tooltip
	return tooltips

/datum/controller/subsystem/treasury/proc/refresh_city_trade_uis()
	for(var/obj/structure/fake_machine/machine as anything in SSroguemachine.stock_machines)
		SStgui.update_uis(machine)
	for(var/obj/structure/fake_machine/steward/terminal as anything in city_trade_managers)
		SStgui.update_uis(terminal)

/// Standard resources are normalized. Bounties retain their originals and remain physically delivered.
/obj/structure/fake_machine/proc/city_intake(obj/item/item, mob/user, paid, announce = TRUE)
	if(QDELETED(item) || !ishuman(user) || !user.can_perform_action(src, NEED_DEXTERITY|FORBID_TELEKINESIS_REACH) || obj_broken)
		return null
	if(istype(item, /obj/item/coin) || (item in SStreasury.city_inflight_items))
		return null
	if(paid && rmh_trade_has_city_cargo(item))
		if(announce)
			say("The City does not pay bounties on goods withdrawn from its stockpile.")
		return null
	LAZYADD(SStreasury.city_inflight_items, item)
	var/list/result
	var/datum/stock/matched_stock
	var/obj/item/natural/bundle/bundle = item
	var/item_path = istype(bundle) ? bundle.stacktype : item.type
	var/datum/stock/stockpile/family
	for(var/datum/stock/stockpile/stock in SStreasury.stockpile_datums)
		if(stock.item_type == item_path)
			matched_stock = stock
			break
		if(stock.matches_city_type(item_path) && (!family || ispath(stock.item_type, family.item_type)))
			family = stock
	var/datum/stock/stockpile/ordinary = matched_stock ? matched_stock : family
	if(ordinary)
		matched_stock = ordinary
		result = ordinary.deposit_units(item, user, src, paid)
	if(!matched_stock && !(item.flags_1 & ADMIN_SPAWNED_1))
		for(var/datum/stock/bounty/bounty in SStreasury.stockpile_datums)
			if(!istype(item, bounty.item_type) || !bounty.check_item(item))
				continue
			matched_stock = bounty
			result = bounty.transport_bounty(item, user, src, paid)
			break
	LAZYREMOVE(SStreasury.city_inflight_items, item)
	if(!result)
		if(announce)
			say(matched_stock ? "Could not accept this item. Check the stock limit, condition and payment account." : "This is not a stockpile item or bounty.")
		return null
	if(announce)
		stock_announce("[result["quantity"]] [matched_stock.name] received.")
	return result

/obj/structure/fake_machine/proc/city_bulk_intake(mob/user, paid, max_items = CITY_INTAKE_BATCH_SIZE)
	var/turf/destination = get_turf(src)
	if(!destination)
		return
	var/list/prepared = list()
	for(var/obj/item/item in destination)
		prepared += item
		if(max_items && length(prepared) >= max_items)
			break
	var/units = 0
	var/payout = 0
	for(var/obj/item/item as anything in prepared)
		var/list/result = city_intake(item, user, paid, announce = FALSE)
		if(result)
			units += result["quantity"]
			payout += result["payout"]
	if(!units)
		say("No goods accepted.")
		return
	if(paid)
		say("Accepted [units] units for [payout] amna.")
	else
		say("Accepted [units] donated units.")
	playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	SStreasury.refresh_city_trade_uis()

/datum/stock/bounty
	var/collected_count = 0

/datum/stock/bounty/get_held_count()
	return collected_count

/datum/stock/bounty/proc/transport_bounty(obj/item/item, mob/user, obj/structure/fake_machine/terminal, paid)
	if(QDELETED(item) || (paid && rmh_trade_has_city_cargo(item)))
		return null
	var/turf/destination = rmh_city_find_delivery_turf(transport_item)
	var/payout = paid ? get_payout_price(item) : 0
	if(!destination || (payout && !SStreasury.can_pay_city_intake(user, payout)))
		return null
	var/turf/origin = get_turf(item)
	var/was_held = item.loc == user
	if(!rmh_city_secure_item(item, user, terminal))
		rmh_city_restore_item(item, user, origin, was_held)
		return null
	item.forceMove(destination)
	var/delivered = !QDELETED(item) && item.loc == destination && (!paid || !rmh_trade_has_city_cargo(item))
	if(!delivered || (payout && !SStreasury.give_money_account(payout, user, "Bounty: [name]", transaction_type = "city_bounty_payout")))
		if(!QDELETED(item) && item.loc == destination)
			item.moveToNullspace()
		rmh_city_restore_item(item, user, origin, was_held)
		return null
	collected_count++
	if(payout)
		record_round_statistic(STATS_STOCKPILE_EXPANSES, payout)
	return list("quantity" = 1, "payout" = payout)

/proc/rmh_city_find_delivery_turf(area_type)
	var/area/delivery_area = GLOB.areas_by_type[area_type]
	if(!delivery_area)
		return null
	var/list/eligible = list()
	for(var/turf/tile in delivery_area.get_turfs_from_all_zlevels())
		if(rmh_city_valid_turf(tile))
			eligible += tile
	if(length(eligible))
		return pick(eligible)
	return null

#undef CITY_STOCK_MAX_UNITS
#undef CITY_INTAKE_BATCH_SIZE
#undef CITY_REAGENT_VOLUME_TOLERANCE
