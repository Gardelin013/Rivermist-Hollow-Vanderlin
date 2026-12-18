/datum/intent/use/furniture/unanchor
	name = "move"
	desc = "Loosen the fasteners on furniture or an idle workstation. Switch to an empty hand and use GRAB to drag it."
	icon_state = "inmove"

/datum/intent/use/furniture/anchor
	name = "attach"
	desc = "Secure loose furniture or a workstation in place."
	icon_state = "inattach"

/obj/item/weapon/hammer/Initialize(mapload)
	. = ..()
	// Resolve the selected intent before a table accepts the hammer or an anvil starts smithing.
	RegisterSignal(src, COMSIG_ITEM_INTERACTING_WITH_ATOM, PROC_REF(use_furniture_intent))

/obj/item/proc/use_furniture_intent(obj/item/source, mob/living/user, atom/target, list/modifiers)
	SIGNAL_HANDLER
	if(!istype(user.used_intent, /datum/intent/use/furniture))
		return NONE
	var/obj/furniture = target
	if(istype(furniture, /obj/structure/material_bin))
		var/obj/structure/material_bin/hopper = furniture
		furniture = hopper.parent
	else if(istype(furniture, /obj/structure/piston_head))
		var/obj/structure/piston_head/head = furniture
		furniture = head.parent_piston
	if(!istype(furniture) || !isturf(furniture.loc))
		return ITEM_INTERACT_BLOCKING
	var/using_wrench = istype(src, /obj/item/contraption/linker)
	if(using_wrench ? !furniture.has_engineering_fasteners() : !furniture.has_furniture_fasteners())
		if(!using_wrench && furniture.has_engineering_fasteners())
			to_chat(user, span_warning("I need an engineering wrench for [target]."))
			return ITEM_INTERACT_BLOCKING
		to_chat(user, span_warning("I can't adjust any fasteners on [target]."))
		return ITEM_INTERACT_BLOCKING
	return furniture.set_furniture_anchor(user, istype(user.used_intent, /datum/intent/use/furniture/anchor))

/// Only freestanding furniture has accessible fasteners. Tables also include
/// pieces of mapped counters, altars, tree stumps and other fixed scenery.
/obj/proc/has_furniture_fasteners()
	if(resistance_flags & INDESTRUCTIBLE)
		return FALSE
	// Fueled lights inherit NODECONSTRUCT_1, including craftable workstations.
	var/static/list/heated_stations = typecacheof(list(
		/obj/machinery/light/fueled/smelter,
		/obj/machinery/light/fueled/oven,
		/obj/machinery/light/fueled/hearth,
		/obj/machinery/light/fueled/cauldron,
		/obj/machinery/light/fueled/firebowl/standing,
	))
	if(type == /obj/machinery/light/fueled/forge || is_type_in_typecache(src, heated_stations))
		return TRUE
	if(flags_1 & NODECONSTRUCT_1)
		return FALSE
	if(istype(src, /obj/structure/rack))
		return density // Wall shelves are non-dense and offset onto the wall.
	if(istype(src, /obj/structure/mannequin))
		var/obj/structure/mannequin/stand = src
		return !stand.unchangeable
	if(istype(src, /obj/structure/closet/crate/crafted_closet/magic) || istype(src, /obj/structure/fermentation_keg/distiller))
		return FALSE
	if(type in list(/obj/structure/table, /obj/structure/table/wood, /obj/structure/table/wood/fine, /obj/structure/bed, /obj/structure/chair))
		return TRUE
	var/static/list/freestanding = typecacheof(list(
		/obj/structure/chair/wood,
		/obj/structure/chair/stool,
		/obj/structure/chair/bench,
		/obj/structure/chair/sofa,
		/obj/structure/chair/pew,
		/obj/structure/bookcase,
		/obj/structure/closet/crate/chest,
		/obj/structure/closet/crate/crafted_closet,
		/obj/structure/closet/crate/coffin,
		/obj/structure/easel,
		/obj/structure/composter,
		/obj/structure/apiary,
		/obj/structure/fermentation_keg,
		/obj/structure/dryclothes,
		/obj/structure/chem_separator,
		/obj/structure/table/optable,
		/obj/structure/table/stone_small,
		/obj/structure/table/wood/crafted,
		/obj/structure/table/wood/plain,
		/obj/structure/table/wood/plain_alt,
		/obj/structure/table/wood/reinforced,
		/obj/structure/table/wood/reinforced_alt,
		/obj/structure/table/wood/reinforced_alter,
		/obj/structure/table/wood/nice,
		/obj/structure/table/wood/fancy,
		/obj/structure/table/wood/smooth,
		/obj/structure/bed/inn,
		/obj/structure/bed/wool,
		/obj/structure/bed/hay,
		/obj/structure/bed/mediocre,
		/obj/structure/bed/bear,
		/obj/structure/bed/shit,
		/obj/machinery/anvil,
		/obj/machinery/artificer_table,
		/obj/machinery/loom,
		/obj/machinery/tanningrack,
		/obj/structure/grindwheel,
		/obj/structure/dye_bin,
	))
	return is_type_in_typecache(src, freestanding)

/obj/get_mechanics_examine(mob/user)
	. = ..()
	var/tool = fastener_tool_name()
	if(tool)
		. += "Use [tool] with [anchored ? "MOVE to loosen the fasteners" : "ATTACH to secure it here"]. Drag it with GRAB and an empty hand."

/obj/proc/fastener_tool_name()
	if(has_engineering_fasteners())
		return has_furniture_fasteners() ? "a smithing hammer or an engineering wrench" : "an engineering wrench"
	if(has_furniture_fasteners())
		return "a smithing hammer"

/obj/item/weapon/hammer/get_mechanics_examine(mob/user)
	. = ..()
	. += "Use MOVE on freestanding furniture or an idle workstation, then GRAB it with an empty hand. Use ATTACH to secure it again."

/obj/proc/set_furniture_anchor(mob/living/user, secure)
	if(anchored == secure)
		to_chat(user, span_warning("[src] is already [anchored ? "secured" : "loose"]."))
		return ITEM_INTERACT_BLOCKING
	if(!can_adjust_fasteners(user))
		return ITEM_INTERACT_BLOCKING
	var/reason = furniture_move_blocker()
	if(!reason && secure)
		reason = furniture_placement_blocker()
	if(reason)
		to_chat(user, span_warning(reason))
		return ITEM_INTERACT_BLOCKING

	if(!secure)
		set_anchored(FALSE)
		AddComponent(/datum/component/loose_furniture)
		to_chat(user, span_notice("I loosen the fasteners on [src]. I can drag it with GRAB now."))
	else
		pulledby?.stop_pulling()
		set_anchored(TRUE)
		to_chat(user, span_notice("I secure [src] in place."))
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(src, istype(user.get_active_held_item(), /obj/item/contraption/linker) ? 'sound/misc/ratchet.ogg' : 'sound/foley/woodclimb.ogg', 75, TRUE)
	if(isstructure(src))
		var/obj/structure/fixture = src
		fixture.on_fasteners_changed(secure)
	return ITEM_INTERACT_SUCCESS

/obj/proc/can_adjust_fasteners(mob/living/user)
	return TRUE

/obj/proc/furniture_placement_blocker()
	return null

/// Check again on GRAB and movement. Someone can occupy a bed after it was loosened.
/obj/proc/furniture_move_blocker()
	if(length(buckled_mobs))
		return "Someone is using [src]."

/obj/structure/furniture_move_blocker()
	if(hiddenguy)
		return "Someone is hiding [hide_preposition] [src]!"
	return ..()

/obj/machinery/anvil/furniture_move_blocker()
	if(hingot || smithing)
		return "I need to clear the anvil first."
	return ..()

/obj/machinery/artificer_table/furniture_move_blocker()
	if(material)
		return "I need to clear the workbench first."
	return ..()

/obj/structure/closet/furniture_move_blocker()
	if(opened)
		return "I need to close [src] first."
	if(secure || locked() || welded || wall_mounted)
		return "I can't adjust the fasteners on [src]."
	if(locate(/mob/living) in src)
		return "Someone is inside [src]."
	return ..()

/obj/structure/chem_separator/furniture_move_blocker()
	if(burning || boiling)
		return "I need to stop the distillation first."
	return ..()

/obj/machinery/light/fueled/furniture_move_blocker()
	if(on)
		return "I need to extinguish [src] first."
	return ..()

/obj/machinery/light/fueled/smelter/furniture_move_blocker()
	if(actively_smelting)
		return "I need to finish smelting first."
	return ..()

/obj/machinery/light/fueled/cauldron/furniture_move_blocker()
	if(brewing)
		return "I need to finish brewing first."
	return ..()

/// Tucked sheets sit on the bed's turf, unlike loose items which stay behind.
/obj/structure/bed/Moved(atom/old_loc, direction, forced)
	. = ..()
	if(!isturf(old_loc) || !isturf(loc))
		return
	if(sheet_tucked)
		for(var/obj/item/bedsheet/sheet in old_loc)
			if(sheet.bed_tucked)
				sheet.forceMove(loc)
				return
		sheet_tucked = FALSE
	sheet_on = !!(locate(/obj/item/bedsheet) in loc)

/// Native pulling, collision and movement costs still apply. Only keep these
/// extra checks and the drag penalty for as long as the furniture is loose.
/datum/component/loose_furniture
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/old_slowdown
	var/old_direction_flag

/datum/component/loose_furniture/Initialize()
	if(!isobj(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/loose_furniture/RegisterWithParent()
	var/obj/furniture = parent
	old_slowdown = furniture.drag_slowdown
	old_direction_flag = furniture.atom_flags & NO_DIR_CHANGE_ON_MOVE
	furniture.drag_slowdown = 5
	furniture.atom_flags |= NO_DIR_CHANGE_ON_MOVE
	RegisterSignal(parent, COMSIG_MOVABLE_SET_ANCHORED, PROC_REF(on_anchored))
	RegisterSignal(parent, COMSIG_ATOM_CAN_BE_PULLED, PROC_REF(on_grab))
	RegisterSignal(parent, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(on_pre_move))
	RegisterSignal(parent, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))

/datum/component/loose_furniture/UnregisterFromParent()
	var/obj/furniture = parent
	furniture.drag_slowdown = old_slowdown
	if(!old_direction_flag)
		furniture.atom_flags &= ~NO_DIR_CHANGE_ON_MOVE
	UnregisterSignal(parent, list(COMSIG_MOVABLE_SET_ANCHORED, COMSIG_ATOM_CAN_BE_PULLED, COMSIG_MOVABLE_PRE_MOVE, COMSIG_PARENT_EXAMINE))

/datum/component/loose_furniture/proc/on_anchored(obj/source, anchored)
	SIGNAL_HANDLER
	if(anchored)
		source.pulledby?.stop_pulling()
		qdel(src)

/datum/component/loose_furniture/proc/on_grab(obj/source, mob/user)
	SIGNAL_HANDLER
	if(!source.can_adjust_fasteners(user))
		return COMSIG_ATOM_CANT_PULL
	var/reason = source.furniture_move_blocker()
	if(reason)
		to_chat(user, span_warning(reason))
		return COMSIG_ATOM_CANT_PULL

/datum/component/loose_furniture/proc/on_pre_move(obj/source, atom/destination)
	SIGNAL_HANDLER
	if(source.furniture_move_blocker())
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/component/loose_furniture/proc/on_examine(obj/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	examine_list += span_notice("It is loose. Use GRAB to drag it or ATTACH with [source.fastener_tool_name()] to secure it.")
