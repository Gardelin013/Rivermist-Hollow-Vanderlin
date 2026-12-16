/obj/item/fake_machine/drugtrade
	name = "NARCOS"
	desc = "A machine that exports drugs throughout a network of pneumatic pipes."
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = "ballooner"
	density = TRUE
	blade_dulling = DULLING_BASH
	var/next_canister
	var/accepted_items
	anchored = TRUE
	w_class = WEIGHT_CLASS_GIGANTIC

/obj/structure/fake_machine/drug_chute
	name = ""
	desc = ""
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = ""
	density = FALSE
	layer = BELOW_OBJ_LAYER
	anchored = TRUE

/obj/item/fake_machine/drugtrade/attack_hand(mob/living/user)
	if(!anchored)
		return ..()
	user.changeNext_move(CLICK_CD_MELEE)

	var/contents

	contents += "<center>THE DEN<BR>"
	contents += "--------------<BR>"
	//contents += "Guild's Tax: [SStreasury.queens_tax*100]%<BR>"
	contents += "Next Canister: [time2text((next_canister - world.time), "mm:ss")]</center><BR>"

	if(!user.can_read(src, TRUE))
		contents = stars(contents)
	var/datum/browser/popup = new(user, "VENDORTHING", "", 370, 220)
	popup.set_content(contents)
	popup.open()

/obj/item/fake_machine/drugtrade/Initialize()
	. = ..()
	if(anchored)
		START_PROCESSING(SSroguemachine, src)
	set_light(2, 2, 2, l_color =  "#9C37B5")
	for(var/X in GLOB.alldirs)
		var/T = get_step(src, X)
		if(!T)
			continue
		new /obj/structure/fake_machine/drug_chute(T)

/obj/item/fake_machine/drugtrade/Destroy()
	STOP_PROCESSING(SSroguemachine, src)
	set_light(0)
	return ..()

/obj/item/fake_machine/drugtrade/process()
	if(!anchored)
		return TRUE
	if(world.time > next_canister)
		next_canister = world.time + rand(2 MINUTES, 3 MINUTES)
#ifdef TESTSERVER
		next_canister = world.time + 5 SECONDS
#endif
		var/play_sound = FALSE
		for(var/D in GLOB.alldirs)
			var/budgie = 0
			var/turf/T = get_step(src, D)
			if(!T)
				continue
			var/obj/structure/fake_machine/drug_chute/E = locate() in T
			if(!E)
				continue
			accepted_items = list(/obj/item/reagent_containers/powder/spice, /obj/item/reagent_containers/powder/ozium, /obj/item/reagent_containers/powder/moondust, /obj/item/reagent_containers/powder/moondust_purest, /obj/item/reagent_containers/food/snacks/produce/swampweed_dried, /obj/item/reagent_containers/food/snacks/produce/dry_westleach)
			for(var/obj/I in T)
				if(I.anchored)
					continue
				if(!isturf(I.loc))
					continue
				if(!(I.type in accepted_items) || rmh_trade_has_city_cargo(I))
					continue
				var/prize = I.get_real_price() * 1 // 500% was a bit ridiculous, they've been rebalanced anyhow.
				if(prize >= 1)
					play_sound=TRUE
					budgie += prize
					I.visible_message("<span class='warning'>[I] is sucked into the tube!</span>")
					qdel(I)
			budgie = round(budgie)
			if(budgie > 0)
				play_sound=TRUE
				E.budget2change(budgie)
				budgie = 0
		if(play_sound)
			playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)


///PURITY 2.0///

#define UPGRADE_NOTAX		(1<<0)

GLOBAL_LIST_EMPTY(purity_vendors)

/obj/structure/fake_machine/drugmachine
	name = "PURITY"
	desc = "You want to destroy your life."
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = "goldvendor"
	density = TRUE
	blade_dulling = DULLING_BASH
	anchored = TRUE
	layer = BELOW_OBJ_LAYER
	lock = /datum/lock/key/purity
	var/budget = 0
	var/upgrade_flags
	var/purchase_in_progress = FALSE
	var/list/available_categories = list("Narcotics", "Instruments")

/obj/structure/fake_machine/drugmachine/Initialize()
	. = ..()
	GLOB.purity_vendors += src
	set_light(1, 1, 1, l_color =  "#8f06b5")

/obj/structure/fake_machine/drugmachine/atom_break(damage_flag)
	. = ..()
	refund_purity_budget(get_turf(src))
	SStgui.update_uis(src)
	set_light(0)

/obj/structure/fake_machine/drugmachine/atom_fix()
	. = ..()
	set_light(1, 1, 1, l_color =  "#8f06b5")
	SStgui.update_uis(src)

/obj/structure/fake_machine/drugmachine/Destroy()
	GLOB.purity_vendors -= src
	refund_purity_budget(get_turf(src))
	set_light(0)
	return ..()

/obj/structure/fake_machine/drugmachine/attackby(obj/item/I, mob/user, list/modifiers)
	. = ..()
	if(. || QDELETED(I) || !istype(I, /obj/item/coin) || istype(I, /obj/item/coin/inqcoin) || !can_use_purity(user))
		return
	var/money = I.get_real_price()
	if(!isnum(money) || money < 1)
		return
	budget += money
	qdel(I)
	to_chat(user, span_info("I put [money] amna in [src]."))
	playsound(src, 'sound/misc/machinevomit.ogg', 100, TRUE, -1)
	SStgui.update_uis(src)
	ui_interact(user)
	return TRUE

/obj/structure/fake_machine/drugmachine/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(locked())
		to_chat(user, span_warning("It's locked. Of course."))
		return
	if(!can_use_purity(user))
		return
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(src, 'sound/misc/beep.ogg', 100, FALSE, -1)
	ui_interact(user)

/obj/structure/fake_machine/drugmachine/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/fake_machine/drugmachine/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use_purity(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Purity", name, 760, 680)
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/structure/fake_machine/drugmachine/proc/can_use_purity(mob/user)
	return !QDELETED(src) && ishuman(user) && !QDELETED(user) && !locked() && !obj_broken && user.can_perform_action(src, NEED_DEXTERITY | FORBID_TELEKINESIS_REACH)

/obj/structure/fake_machine/drugmachine/proc/can_change_purity_tax(mob/living/carbon/human/user)
	if(!can_use_purity(user))
		return FALSE
	return user.job == "Apothecary" || istype(user.mind?.assigned_role, /datum/job/advclass/town_scholar/town_physician)

/obj/structure/fake_machine/drugmachine/proc/purity_packs()
	var/list/packs = list()
	for(var/pack_type in SSmerchant.supply_packs)
		var/datum/supply_pack/pack = SSmerchant.supply_packs[pack_type]
		// Contraband is part of PURITY's ordinary Narcotics assortment.
		if((pack.group in available_categories) && pack.unlocked && !pack.hidden && (!pack.special || pack.special_enabled) && length(pack.contains))
			packs += pack
	return packs

/obj/structure/fake_machine/drugmachine/proc/purity_quote(datum/supply_pack/pack)
	var/tax = round(SStreasury.tax_value * pack.cost)
	var/tax_exempt = !!(upgrade_flags & UPGRADE_NOTAX)
	return list("price" = pack.cost + (tax_exempt ? 0 : tax), "tax" = tax, "exempt" = tax_exempt, "revision" = "[pack.cost]:[tax]:[tax_exempt]")

/obj/structure/fake_machine/drugmachine/ui_data(mob/user)
	var/list/categories = list()
	var/list/rows = list()
	var/can_use = can_use_purity(user)
	var/can_read = can_use && user.can_read(src, TRUE)
	if(can_use)
		for(var/category in available_categories)
			categories += list(list("id" = category, "name" = can_read ? category : stars(category)))
		for(var/datum/supply_pack/pack as anything in sortList(purity_packs()))
			var/list/quote = purity_quote(pack)
			var/list/tooltips = can_read ? rmh_trade_pack_tooltips(pack.contains, include_quantity = FALSE) : null
			rows += list(list(
				"id" = "purity:[REF(pack)]",
				"category_id" = pack.group,
				"name" = can_read ? pack.name : stars(pack.name),
				"tooltip_items" = tooltips,
				"tooltip_random" = length(tooltips) > 1,
				"price" = quote["price"],
				"price_revision" = quote["revision"],
				"can_buy" = budget >= quote["price"],
			))
	return list(
		"budget" = budget,
		"can_read" = can_read,
		"can_use" = can_use,
		"can_change_tax" = can_change_purity_tax(user),
		"tax_exempt" = !!(upgrade_flags & UPGRADE_NOTAX),
		"categories" = categories,
		"rows" = rows,
	)

/obj/structure/fake_machine/drugmachine/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !can_use_purity(ui.user) || purchase_in_progress)
		return
	var/mob/living/carbon/human/user = ui.user
	switch(action)
		if("buy")
			for(var/datum/supply_pack/pack as anything in purity_packs())
				if(params["row_id"] == "purity:[REF(pack)]")
					return buy_purity_pack(pack, user, params["expected_price"], params["expected_revision"])
		if("refund")
			return refund_purity_budget(get_turf(user))
		if("secrets")
			if(!can_change_purity_tax(user))
				return FALSE
			upgrade_flags ^= UPGRADE_NOTAX
			playsound(src, 'sound/misc/beep.ogg', 100, FALSE, -1)
			return TRUE
	return FALSE

/obj/structure/fake_machine/drugmachine/proc/refund_purity_budget(turf/destination)
	if(!destination || budget < 1)
		return FALSE
	var/amount = budget
	budget = 0
	if(!rmh_trade_dispense_coins(amount, destination))
		budget += amount
		return FALSE
	return TRUE

/obj/structure/fake_machine/drugmachine/proc/buy_purity_pack(datum/supply_pack/pack, mob/living/carbon/human/user, expected_price, expected_revision)
	var/list/quote = purity_quote(pack)
	var/price = quote["price"]
	if(price < 1 || expected_price != price || expected_revision != quote["revision"] || budget < price)
		to_chat(user, span_warning("The offer has changed or there is not enough amna."))
		return TRUE
	var/turf/destination = get_turf(src)
	var/item_type = pick(pack.contains)
	if(!destination || destination.density || !ispath(item_type, /obj/item))
		return FALSE
	purchase_in_progress = TRUE
	budget -= price
	var/obj/effect/abstract/rmh_trade_staging/staging
	var/obj/item/item
	var/delivered = FALSE
	try
		staging = new(destination)
		if(!QDELETED(staging))
			item = new item_type(staging)
		var/list/current_quote = purity_quote(pack)
		if(!QDELETED(item) && item.loc == staging && can_use_purity(user) && get_turf(src) == destination && current_quote["revision"] == expected_revision)
			if(pack.admin_spawned)
				item.flags_1 |= ADMIN_SPAWNED_1
			delivered = rmh_trade_deliver_prepared(list(item), destination)
	catch(var/exception/error)
		stack_trace("PURITY delivery failed: [error]")
	if(!delivered)
		qdel(item)
	qdel(staging)
	if(!delivered)
		budget += price
		if(QDELETED(src) || obj_broken)
			refund_purity_budget(destination)
		purchase_in_progress = FALSE
		to_chat(user, span_warning("The delivery could not be completed."))
		return FALSE
	var/tax = quote["tax"]
	record_round_statistic(STATS_PURITY_VALUE_SPENT, price)
	if(quote["exempt"])
		record_round_statistic(STATS_TAXES_EVADED, tax)
	else
		SStreasury.give_money_treasury(tax, "PURITY import tax")
		record_featured_stat(FEATURED_STATS_TAX_PAYERS, user, tax)
		record_round_statistic(STATS_TAXES_COLLECTED, tax)
	if(can_use_purity(user) && !QDELETED(item) && item.loc == destination)
		user.put_in_hands(item)
	purchase_in_progress = FALSE
	return TRUE

#undef UPGRADE_NOTAX
