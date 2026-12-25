/// Prepare exact change in nullspace. A bank withdrawal can request just one denomination.
/proc/rmh_trade_prepare_coins(amount, only_denomination = null)
	if(!isnum(amount) || amount <= 0 || amount >= INFINITY || floor(amount) != amount)
		return null

	var/static/list/denominations = list(
		/obj/item/coin/platinum,
		/obj/item/coin/gold,
		/obj/item/coin/electrum,
		/obj/item/coin/silver,
		/obj/item/coin/copper,
	)
	var/list/coins = list()
	var/remaining = amount
	for(var/obj/item/coin/coin_type as anything in denominations)
		if(only_denomination && coin_type != only_denomination)
			continue
		var/coin_price = initial(coin_type.sellprice)
		var/quantity = floor(remaining / coin_price)
		if(!quantity)
			continue
		var/obj/item/coin/stack = new coin_type(null, quantity)
		if(QDELETED(stack) || stack.get_real_price() != quantity * coin_price)
			qdel(stack)
			QDEL_LIST(coins)
			return null
		coins += stack
		remaining -= quantity * coin_price

	if(remaining)
		QDEL_LIST(coins)
		return null
	return coins

/proc/rmh_trade_dispense_coins(amount, turf/destination, silent = FALSE)
	if(QDELETED(destination) || destination.density)
		return FALSE
	var/list/coins = rmh_trade_prepare_coins(amount)
	if(!length(coins))
		return FALSE
	if(!rmh_trade_deliver_prepared(coins, destination))
		return FALSE
	if(!silent)
		playsound(destination, 'sound/misc/coindispense.ogg', 100, FALSE, -1)
	return TRUE

/// Deliver a staged batch in one tick. On failure reclaim every created member, including ones already moved.
/proc/rmh_trade_deliver_prepared(list/goods, turf/destination)
	if(QDELETED(destination) || destination.density || !length(goods))
		QDEL_LIST(goods)
		return FALSE
	try
		for(var/atom/movable/good as anything in goods)
			if(QDELETED(good) || !good.forceMove(destination))
				QDEL_LIST(goods)
				return FALSE
		for(var/atom/movable/good as anything in goods)
			if(QDELETED(good) || good.loc != destination)
				QDEL_LIST(goods)
				return FALSE
	catch(var/exception/error)
		QDEL_LIST(goods)
		stack_trace("Could not deliver trade goods: [error]")
		return FALSE
	return TRUE
