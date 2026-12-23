/// Steward Import entry (automatically appears in MASTER OF NERVES -> Import).
/// Spawns a sealed restock crate in the town warehouse when purchased by the Steward.
/datum/stock/import/elite_armory_restock
	name = "Treasury Armory Restock Crate"
	desc = "A heavy sealed crate that replenishes the starting stock of all standard Treasury Armory wares. Does not replenish custom items."
	item_type = /obj/structure/closet/crate/chest/steward/elite_restock
	export_price = ELITE_SHOP_RESTOCK_PRICE
	importexport_amt = 1

/// Heavy sealed crate delivered via Steward Import.
/// Trigger lives on the crate itself (Moved): within 2 tiles of a Guild Banker NPC or the
/// Treasury Armory Depot it unloads by itself, but only once the missing wares are worth its price.
/// Dragging it onto either of them always unloads it.
/obj/structure/closet/crate/chest/steward/elite_restock
	name = "treasury armory restock crate"
	desc = "A heavy iron-banded crate sealed with the town's treasury wax. Drag it onto the Guild Banker or the Treasury Armory Depot to replenish all standard Armory wares. When the shelves are nearly bare, bringing it close is enough. Custom stock is unaffected."
	sellprice = 0

/obj/structure/closet/crate/chest/steward/elite_restock/Initialize(mapload)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(try_auto_deliver)), 1 SECONDS)

/obj/structure/closet/crate/chest/steward/elite_restock/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	// Ignore initial placement from nullspace (e.g. deliver_city_special_order) so synchronous
	// self-deletion cannot trigger a false failed-delivery refund; the Initialize timer handles
	// post-delivery proximity checks safely after delivery is confirmed.
	if(!isnull(old_loc))
		try_auto_deliver()

/obj/structure/closet/crate/chest/steward/elite_restock/proc/try_auto_deliver()
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	if(QDELETED(src) || !isturf(loc) || catalog.get_missing_value() < ELITE_SHOP_RESTOCK_PRICE)
		return FALSE
	var/mob/living/simple_animal/town_banker/banker = locate() in range(2, src)
	var/obj/structure/fake_machine/elite_vault_depot/depot = locate() in range(2, src)
	var/datum/elite_shop_counter/counter = banker?.counter || depot?.counter
	return counter?.unload_crate(src, pulledby)

/obj/structure/closet/crate/chest/steward/elite_restock/open(mob/living/user, force = FALSE)
	if(user)
		to_chat(user, span_warning("[src] is hermetically sealed. Drag it onto the Guild Banker or the Treasury Armory Depot to unload its stock."))
	return FALSE

/// Dedicated Treasury Vault machine representing the physical stock of the Elite Shop.
/// Shares live stock with the Town Banker NPC and accepts imported restock crates.
/obj/structure/fake_machine/elite_vault_depot
	name = "TREASURY ARMORY DEPOT"
	desc = "An armored treasury stock vault linked to the Guild Banker. Load imported Treasury Armory Restock Crates here to replenish standard wares, or insert coins to purchase directly."
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = "stockpile_vendor"
	density = TRUE
	anchored = TRUE
	max_integrity = 0
	blade_dulling = DULLING_BASH
	obj_flags = CAN_BE_HIT | USES_TGUI
	SET_BASE_PIXEL(0, 32)
	var/datum/elite_shop_counter/depot/counter

/obj/structure/fake_machine/elite_vault_depot/Initialize()
	. = ..()
	counter = new(src)
	set_light(1, 1, 1, l_color = "#f1c40f")
	get_elite_shop_catalog()

/obj/structure/fake_machine/elite_vault_depot/Destroy()
	QDEL_NULL(counter)
	return ..()

/datum/elite_shop_counter/depot
	into_hands = TRUE
	restock_line = "draws in the restock crate and seals shut!"
	restock_sound = 'sound/misc/disposalflush.ogg'

/datum/elite_shop_counter/depot/react(event, mob/customer, item_name, cost)
	switch(event)
		if("withdrawn")
			to_chat(customer, span_notice("Withdrew [item_name] from Custom Armory stock."))
		if("outlaw")
			owner.say("OUTLAW DETECTED! REFUSING SERVICE!")
		if("insufficient_cash")
			owner.say("Insert more amna coins to purchase this item.")
		if("out_of_stock")
			owner.say("Out of stock! Load a Treasury Armory Restock Crate to replenish.")

/obj/structure/fake_machine/elite_vault_depot/examine(mob/user)
	. = ..()
	. += span_info("Drag a <b>Treasury Armory Restock Crate</b> onto [src], or pull one adjacent and <b>Alt-Click</b> [src] to replenish all standard stock (custom offers are not replenished).")
	var/my_cash = counter.get_cash(user)
	if(my_cash > 0)
		. += span_notice("My coins loaded: [my_cash] amna.")
	if(counter.restocks_loaded)
		. += span_notice("Restock shipments unloaded here: [counter.restocks_loaded].")

/obj/structure/fake_machine/elite_vault_depot/attackby(obj/item/I, mob/user, list/modifiers)
	if(!istype(I, /obj/item/coin) || istype(I, /obj/item/coin/inqcoin) || !ishuman(user))
		return ..()
	if(user.real_name in GLOB.outlawed_players)
		counter.react("outlaw", user)
		return TRUE
	// Do not take the coins if the customer cannot open a window to spend or recover them.
	if(!user.is_holding(I) || !ui_interact(user) || QDELETED(src) || QDELETED(user))
		return TRUE
	if(ui_status(user, GLOB.physical_state) == UI_INTERACTIVE && !(user.real_name in GLOB.outlawed_players) && counter.credit_coin(user, I))
		SStgui.update_uis(src)
	return TRUE

/obj/structure/fake_machine/elite_vault_depot/attack_hand(mob/living/user)
	. = ..()
	if(. || !ishuman(user))
		return
	if(user.real_name in GLOB.outlawed_players)
		counter.react("outlaw", user)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(src, 'sound/misc/keyboard_enter.ogg', 100, FALSE, -1)
	ui_interact(user)

/obj/structure/fake_machine/elite_vault_depot/MouseDrop_T(atom/movable/O, mob/user)
	if(istype(O, /obj/structure/closet/crate/chest/steward/elite_restock))
		if(!ishuman(user) || !Adjacent(user) || !Adjacent(O))
			return FALSE
		counter.unload_crate(O, user)
		return TRUE
	return ..()

/obj/structure/fake_machine/elite_vault_depot/AltClick(mob/user)
	. = ..()
	if(!ishuman(user) || !Adjacent(user))
		return
	var/obj/structure/closet/crate/chest/steward/elite_restock/crate = locate() in range(1, src)
	if(!crate)
		to_chat(user, span_warning("There is no Treasury Armory Restock Crate adjacent to [src]."))
		return
	counter.unload_crate(crate, user)

/obj/structure/fake_machine/elite_vault_depot/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/fake_machine/elite_vault_depot/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "EliteShop", get_preferred_ui_language(user) == "ru" ? "Сокровищница казны" : "TREASURY ARMORY DEPOT", 860, 680)
		return ui.open()
	return TRUE

/obj/structure/fake_machine/elite_vault_depot/ui_close(mob/user)
	. = ..()
	if(ishuman(user))
		counter?.refund(user)

/obj/structure/fake_machine/elite_vault_depot/ui_static_data(mob/user)
	return elite_shop_build_static_data()

/obj/structure/fake_machine/elite_vault_depot/ui_data(mob/user)
	var/list/data = elite_shop_build_ui_data(user, counter.get_cash(user))
	data["lang"] = get_preferred_ui_language(user)
	return data

/obj/structure/fake_machine/elite_vault_depot/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/human/buyer = ui.user
	if(buyer != usr || !istype(buyer) || !buyer.can_perform_action(src, NEED_DEXTERITY|FORBID_TELEKINESIS_REACH))
		return FALSE
	if(action != "return_cash" && (buyer.real_name in GLOB.outlawed_players))
		return FALSE
	return counter.act(action, params, buyer)

#undef ELITE_SHOP_RESTOCK_PRICE
