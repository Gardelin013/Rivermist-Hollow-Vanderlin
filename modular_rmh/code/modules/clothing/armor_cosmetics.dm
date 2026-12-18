// Keep the cosmetic grid separate from ordinary pockets and their click handlers.
/obj/item/clothing
	var/datum/component/storage/concrete/grid/armor_cosmetics/cosmetic_storage

/obj/item/clothing/proc/get_cosmetic_pieces()
	return cosmetic_storage?.item_to_grid_coordinates

/// Include protective masks, helmets and padded clothing without a torso armor class.
/obj/item/clothing/proc/is_cosmetic_armor()
	return armor_class != ARMOR_CLASS_NONE || get_armor_rating(STAB) > 0 || get_armor_rating(BLUNT) > 0 || get_armor_rating(SLASH) > 0 || get_armor_rating(PIERCE) > 0

/obj/item/clothing/proc/can_manage_armor_cosmetics(mob/user)
	return (loc == user || isturf(loc)) && user.can_perform_action(src, NEED_DEXTERITY | FORBID_TELEKINESIS_REACH)

/obj/item/clothing/proc/get_cosmetic_storage()
	if(!cosmetic_slots())
		return
	if(!cosmetic_storage)
		var/obj/effect/abstract/armor_cosmetics/holder = new(src)
		cosmetic_storage = holder.AddComponent(/datum/component/storage/concrete/grid/armor_cosmetics)
	return cosmetic_storage

/mob/living/carbon/human/ShiftRightClickOn(atom/clicked_atom, list/modifiers)
	var/obj/item/clothing/host = clicked_atom
	if(!istype(host) || !host.cosmetic_slots() || !host.can_manage_armor_cosmetics(src))
		return ..()
	var/datum/component/storage/storage = host.get_cosmetic_storage()
	if(active_storage == storage)
		storage.close(src)
	else
		storage.open_storage(src)
	return TRUE

/// Return FALSE only when the wearer chose the native mask or hood adjustment.
/obj/item/clothing/proc/toggle_armor_cosmetic(mob/user, alternate_action)
	if(!can_manage_armor_cosmetics(user))
		return TRUE
	var/list/options = list()
	for(var/obj/item/clothing/piece as anything in get_cosmetic_pieces())
		options["[length(options) + 1]. [piece.name] ([piece.cosmetic_hidden ? "Hidden" : "Shown"])"] = piece
	if(alternate_action)
		options += alternate_action
	var/choice = tgui_input_list(user, "Choose a layer to show or hide.", "Decorations", options)
	if(!choice || QDELETED(src) || QDELETED(user) || !can_manage_armor_cosmetics(user))
		return TRUE
	if(choice == alternate_action)
		return loc != user
	var/obj/item/clothing/selected = options[choice]
	if(!QDELETED(selected) && (selected in get_cosmetic_pieces()))
		selected.cosmetic_hidden = !selected.cosmetic_hidden
		refresh_cosmetic_wearer()
	return TRUE

/obj/item/clothing/proc/add_cosmetic_sleeves(mob/living/carbon/human/wearer, list/sleeves, armsindex)
	if(!cosmetic_storage || !armsindex)
		return
	for(var/obj/item/clothing/piece as anything in get_cosmetic_pieces())
		if(!piece.cosmetic_hidden && piece.sleeved && !piece.ignore_sleeves_code)
			sleeves += wearer.get_sleeves_layer(piece, armsindex, ARMORSLEEVE_LAYER)

/obj/effect/abstract/armor_cosmetics
	name = "decorations"

/obj/effect/abstract/armor_cosmetics/Initialize(mapload)
	. = ..()
	RegisterSignal(loc, COMSIG_MOVABLE_MOVED, PROC_REF(close_grid))

/obj/effect/abstract/armor_cosmetics/proc/close_grid()
	SIGNAL_HANDLER
	var/obj/item/clothing/host = loc
	host.cosmetic_storage?.close_all()

/// Keep the piece in its original location until the action has succeeded.
/obj/effect/abstract/armor_cosmetics/proc/can_adjust(mob/living/user, obj/item/clothing/piece, attaching)
	var/obj/item/clothing/host = loc
	if(QDELETED(src) || QDELETED(host) || QDELETED(piece) || QDELETED(user) || !host.can_manage_armor_cosmetics(user))
		return FALSE
	if(attaching)
		return piece.loc == user && user.is_holding(piece)
	return piece.loc == src && !user.get_active_held_item()

/obj/effect/abstract/armor_cosmetics/proc/adjust_armor(mob/living/user, obj/item/clothing/piece, attaching)
	if(!istype(user) || user.doing() || !can_adjust(user, piece, attaching))
		return FALSE
	to_chat(user, span_notice(attaching ? "I start fastening [piece] to [loc]." : "I start unfastening [piece] from [loc]."))
	if(!do_after(user, 6 SECONDS, loc, IGNORE_SLOWDOWNS, extra_checks = CALLBACK(src, PROC_REF(can_adjust), user, piece, attaching), display_over_user = TRUE))
		return FALSE
	return can_adjust(user, piece, attaching)

// Storage signals are asynchronous. Wait before the ordinary pickup sends its take signal.
/obj/item/clothing/attempt_pickup(mob/living/user)
	var/obj/effect/abstract/armor_cosmetics/holder = loc
	if(istype(holder) && is_cosmetic_armor() && !holder.adjust_armor(user, src, FALSE))
		return TRUE
	return ..()

/obj/item/clothing/attack_paw(mob/user)
	if(istype(loc, /obj/effect/abstract/armor_cosmetics))
		return attempt_pickup(user)
	return ..()

/datum/component/storage/concrete/grid/armor_cosmetics
	screen_max_rows = 4
	screen_max_columns = 4
	max_items = 16
	max_w_class = WEIGHT_CLASS_GIGANTIC
	silent = TRUE
	rustle_sound = null
	attack_hand_interact = FALSE
	insert_in_combat_mode = TRUE

// The grid and pockets are peers. The invisible holder isn't another nested bag.
/datum/component/storage/concrete/grid/armor_cosmetics/enclosing_location(atom/physical_location)
	return physical_location?.loc?.loc

/datum/component/storage/concrete/grid/armor_cosmetics/can_be_inserted(obj/item/storing, stop_messages, mob/user, worn_check = FALSE, list/modifiers, storage_click = FALSE)
	var/atom/holder = real_location()
	var/obj/item/clothing/host = holder.loc
	if(!istype(host) || !isclothing(storing) || (user && !host.can_manage_armor_cosmetics(user)))
		return FALSE
	if(!host.can_layer_cosmetic(storing, stop_messages ? null : user))
		return FALSE
	return ..()

// Quick equip sends a signal and immediately tries the next bag if it gets no reply.
// Claim the action before waiting, so the armor stays in hand until fastening ends.
/datum/component/storage/concrete/grid/armor_cosmetics/signal_insertion_attempt(datum/source, obj/item/storing, mob/user, silent = FALSE, force = FALSE, worn_check = FALSE, list/modifiers)
	var/obj/item/clothing/piece = storing
	if(!istype(piece) || !piece.is_cosmetic_armor())
		return ..()
	if(!isliving(user) || user.doing() || !user.is_holding(piece) || !can_be_inserted(piece, silent, user, worn_check, modifiers))
		return FALSE
	INVOKE_ASYNC(src, PROC_REF(handle_item_insertion), piece, silent, user, null, modifiers)
	return TRUE

/datum/component/storage/concrete/grid/armor_cosmetics/handle_item_insertion(obj/item/storing, prevent_warning = FALSE, mob/user, datum/component/storage/remote, list/modifiers, storage_click = FALSE)
	if(!can_be_inserted(storing, prevent_warning, user, FALSE, modifiers, storage_click))
		return FALSE
	var/obj/item/clothing/piece = storing
	if(piece.is_cosmetic_armor())
		var/obj/effect/abstract/armor_cosmetics/holder = parent
		if(!holder.adjust_armor(user, piece, TRUE))
			return FALSE
		// Grid coordinates and the piece's contents can change while fastening.
		if(!can_be_inserted(piece, prevent_warning, user, FALSE, modifiers, storage_click))
			return FALSE
	. = ..()
	if(.)
		// Empty armor pockets cannot be used as a second bag inside the cosmetic grid.
		SEND_SIGNAL(piece, COMSIG_TRY_STORAGE_SET_LOCKSTATE, TRUE)

/datum/component/storage/concrete/grid/armor_cosmetics/_remove_and_refresh(datum/source, atom/movable/thing)
	. = ..()
	var/obj/item/clothing/piece = thing
	if(!istype(piece))
		return
	piece.cosmetic_hidden = FALSE
	SEND_SIGNAL(piece, COMSIG_TRY_STORAGE_SET_LOCKSTATE, FALSE)
	// Forced moves and deletion skip remove_from_storage().
	if(grid_remove_item(piece))
		piece.item_flags &= ~IN_STORAGE
		update_icon()

/datum/component/storage/concrete/grid/armor_cosmetics/update_icon()
	. = ..()
	var/atom/holder = real_location()
	var/obj/item/clothing/host = holder.loc
	if(!QDELETED(host) && ishuman(host.loc))
		var/mob/living/carbon/human/wearer = host.loc
		if(wearer.head == host || wearer.wear_mask == host || wearer.wear_armor == host)
			host.refresh_cosmetic_wearer()
		wearer.update_carry_weight()
