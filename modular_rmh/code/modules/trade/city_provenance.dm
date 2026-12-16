#define TRAIT_CITY_TRADE_ORIGIN "rmh_city_trade_origin"
#define CITY_TRADE_ORIGIN_SOURCE "rmh_city_trade"

#define CITY_TRADE_REFINED_SOURCE "rmh_city_refined"
#define CITY_TRADE_ANVIL_SOURCE "rmh_city_refined_anvil"
#define CITY_TRADE_FORGE_REFINED (1<<0)
#define CITY_TRADE_FORGE_OTHER (1<<1)

/obj/item
	/// Only transformations back into materials read this. Finished goods can still be traded normally.
	var/city_refined_salvage = FALSE

/datum/anvil_recipe
	var/city_ingredient_origin = NONE

/// Only the marked metal source is released by completing an anvil recipe.
/obj/item/proc/city_origin_for_forging()
	if(istype(src, /obj/item/ingot))
		return city_origin_for_refining()
	return city_origin_for_salvage() ? CITY_TRADE_FORGE_OTHER : NONE

/obj/item/proc/city_origin_for_refining()
	var/origin = NONE
	if(HAS_TRAIT_FROM(src, TRAIT_CITY_TRADE_ORIGIN, CITY_TRADE_REFINED_SOURCE))
		origin |= CITY_TRADE_FORGE_REFINED
	if(city_refined_salvage || HAS_TRAIT_NOT_FROM(src, TRAIT_CITY_TRADE_ORIGIN, CITY_TRADE_REFINED_SOURCE))
		origin |= CITY_TRADE_FORGE_OTHER
	return origin

/// Refining preserves the restriction on the intermediate instead of completing the craft.
/obj/item/proc/apply_city_refining_origin(origin)
	if(origin & CITY_TRADE_FORGE_REFINED)
		mark_city_trade_origin(refined = TRUE)
	if(origin & CITY_TRADE_FORGE_OTHER)
		mark_city_trade_origin()

/obj/item/proc/apply_city_forging_origin(origin)
	if(!origin)
		return
	if(origin & CITY_TRADE_FORGE_OTHER)
		mark_city_trade_origin()
	if(!(origin & CITY_TRADE_FORGE_REFINED))
		return
	var/static/list/intermediates = typecacheof(list(
		/obj/item/ingot,
		/obj/item/ore,
		/obj/item/gear/metal,
		/obj/item/rope/chain,
		/obj/item/augment_kit/blank,
		/obj/item/key/custom,
		/obj/item/coin,
	))
	if(is_type_in_typecache(src, intermediates))
		apply_city_refining_origin(origin)
		return
	ADD_TRAIT(src, TRAIT_CITY_TRADE_ORIGIN, CITY_TRADE_ANVIL_SOURCE)
	city_refined_salvage = TRUE

/obj/item/proc/finish_city_forging()
	REMOVE_TRAIT(src, TRAIT_CITY_TRADE_ORIGIN, CITY_TRADE_ANVIL_SOURCE)

/obj/item/proc/city_origin_for_salvage()
	return has_city_trade_origin() || city_refined_salvage

/// City-issued goods remain available for use and physical trade, with no public buyback or airlift payout.
/obj/item/proc/mark_city_trade_origin(refined = FALSE)
	ADD_TRAIT(src, TRAIT_CITY_TRADE_ORIGIN, refined ? CITY_TRADE_REFINED_SOURCE : CITY_TRADE_ORIGIN_SOURCE)

/obj/item/proc/has_city_trade_origin()
	return HAS_TRAIT(src, TRAIT_CITY_TRADE_ORIGIN)

/// Retain provenance when repacking or directly refining the same commodity.
/obj/item/proc/inherit_city_trade_origin(atom/movable/original)
	if(!isitem(original))
		return
	var/obj/item/original_item = original
	if(istype(src, /obj/item/ore/dust) && istype(original_item, /obj/item/ore))
		apply_city_refining_origin(original_item.city_origin_for_refining())
		return
	if(original_item.city_origin_for_salvage())
		mark_city_trade_origin()

/// A storage container can be exported once its city-issued cargo is removed.
/proc/rmh_trade_has_city_cargo(atom/movable/load)
	if(QDELETED(load))
		return FALSE
	if(isitem(load))
		var/obj/item/item = load
		if(item.has_city_trade_origin())
			return TRUE
	for(var/atom/movable/content as anything in load.contents)
		if(rmh_trade_has_city_cargo(content))
			return TRUE
	return FALSE

#undef TRAIT_CITY_TRADE_ORIGIN
#undef CITY_TRADE_ORIGIN_SOURCE
#undef CITY_TRADE_REFINED_SOURCE
#undef CITY_TRADE_ANVIL_SOURCE
#undef CITY_TRADE_FORGE_REFINED
#undef CITY_TRADE_FORGE_OTHER
