/obj/structure/fake_machine/steward
	trade_warehouse_id = "waterdeep_banker_main"

/obj/structure/fake_machine/steward/proc/can_use_steward_trade(mob/user)
	return !QDELETED(src) && !obj_broken && isliving(user) && !QDELETED(user) && !locked() && user.can_perform_action(src, NEED_DEXTERITY | FORBID_TELEKINESIS_REACH)

/obj/structure/fake_machine/steward/proc/can_manage_banker_warehouse(mob/user)
	return can_use_steward_trade(user) && istype(user.mind?.assigned_role, /datum/job/waterdeep_banker)

/obj/structure/fake_machine/steward/proc/open_banker_warehouse(mob/user)
	if(!can_use_steward_trade(user))
		return
	var/datum/tgui/ui = SStgui.try_update_ui(user, src)
	if(!ui)
		ui = new(user, src, "TradeWarehouse", "Master of Nerves")
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/structure/fake_machine/steward/ui_interact(mob/user, datum/tgui/ui)
	// Ordinary interaction reaches this without a handle before opening the legacy menu.
	if(!ui || !can_use_steward_trade(user))
		return FALSE
	SStgui.try_update_ui(user, src, ui)

/// Catalogue tooltips never change in a round, so they go out once and not with every update.
/obj/structure/fake_machine/steward/ui_static_data(mob/user)
	var/list/data = list()
	if(SStreasury.city_virtual_enabled && can_manage_city_trade(user) && user.can_read(src, TRUE))
		data["tooltips"] = SStreasury.city_trade_tooltips(include_imports = TRUE)
	return data

/obj/structure/fake_machine/steward/ui_data(mob/user)
	var/list/data = get_city_trade_ui_data(user)
	if(can_manage_banker_warehouse(user))
		var/datum/rmh_trade_warehouse/warehouse = rmh_trade_warehouse(trade_warehouse_id, "banker", src)
		data["warehouse"] = warehouse ? warehouse.owner_data(data["can_read"]) : list("connected" = FALSE, "categories" = list(), "unlisted" = list(), "listings" = list())
	return data

/obj/structure/fake_machine/steward/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	var/mob/user = ui?.user
	if(. || !can_use_steward_trade(user))
		return
	var/city_result = handle_city_trade_action(action, params, user)
	if(!isnull(city_result))
		return city_result
	if(!can_manage_banker_warehouse(user))
		return
	var/datum/rmh_trade_warehouse/warehouse = rmh_trade_warehouse(trade_warehouse_id, "banker", src)
	return warehouse?.owner_action(action, params, user)
