/// Carryable version of the small wooden crate already used on the Rivermist map.
/obj/item/storage/delivery_crate
	name = "delivery crate"
	desc = "A heavy wooden crate for hauling goods. It takes both hands to carry."
	icon = 'modular_rmh/icons/obj/structures/yashiki.dmi'
	icon_state = "yashik"
	inhand_x_dimension = 32
	inhand_y_dimension = 32
	item_weight = 6 KILOGRAMS
	w_class = WEIGHT_CLASS_HUGE
	grid_width = 160
	grid_height = 128
	slot_flags = NONE
	throw_range = 1
	resistance_flags = FLAMMABLE
	component_type = /datum/component/storage/concrete/grid/delivery_crate

/obj/item/storage/delivery_crate/apply_components()
	AddComponent(/datum/component/two_handed, require_twohands = TRUE)
	RegisterSignal(src, COMSIG_ITEM_INHAND_APPEARANCES, PROC_REF(center_grip))

/// A direct drop into the inactive slot must use that hand as the primary grip.
/// The two-handed component reserves the opposite slot during the parent call.
/obj/item/storage/delivery_crate/equipped(mob/user, slot, initial = FALSE)
	if((slot & ITEM_SLOT_HANDS) && user.get_inactive_held_item() == src && !user.get_active_held_item())
		user.swap_hand()
	return ..()

/// Some species position each paw separately. Keep the midpoint for either grip.
/obj/item/storage/delivery_crate/proc/center_grip(obj/item/source, mutable_appearance/front, mutable_appearance/back)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/carrier = loc
	if(!istype(carrier) || !carrier.dna?.species?.held_item_dir_offsets)
		return
	var/datum/species/species = carrier.dna.species
	var/list/main = species.get_held_item_offset(carrier, carrier.get_held_index_of_item(src))
	var/list/other = species.get_held_item_offset(carrier, carrier.get_inactive_hand_index())
	if(!main || !other)
		return
	for(var/mutable_appearance/part as anything in list(front, back))
		if(part)
			part.pixel_x += round((main[1] + other[1]) / 2) - main[1]
			part.pixel_y += round((main[2] + other[2]) / 2) - main[2]

/obj/item/storage/delivery_crate/generateonmob(tag, prop, behind, mirrored)
	if(tag == "gen" || tag == "wielded")
		return silverface_crate_inhand(behind)
	return ..()

/// One centered pose for both hands and the clerks. Only the north view goes
/// behind the body. Keep the original crate pixels and shift forward in profile.
/proc/silverface_crate_inhand(behind)
	var/static/list/poses = list(null, null)
	var/index = behind ? 2 : 1
	if(poses[index])
		return poses[index]
	var/icon/pose = icon('icons/roguetown/helpers/inhand.dmi', "blank")
	var/icon/crate = icon(/obj/item/storage/delivery_crate::icon, /obj/item/storage/delivery_crate::icon_state)
	crate.Shift(NORTH, 6)
	for(var/direction in GLOB.cardinals)
		if((direction == NORTH) != behind)
			continue
		var/icon/frame = icon(crate)
		if(direction == EAST || direction == WEST)
			frame.Shift(direction, 8)
		pose.Insert(frame, dir = direction)
	poses[index] = pose
	return pose

/datum/component/storage/concrete/grid/delivery_crate
	screen_max_rows = 6
	screen_max_columns = 8
	max_w_class = WEIGHT_CLASS_BULKY
	max_items = 48
	not_while_equipped = TRUE

/datum/repeatable_crafting_recipe/crafting/delivery_crate
	name = "delivery crate"
	requirements = list(
		/obj/item/natural/wood/plank = 4,
		/obj/item/rope = 1,
	)
	starting_atom = /obj/item/rope
	attacked_atom = /obj/item/natural/wood/plank
	output = /obj/item/storage/delivery_crate
	craft_time = 5 SECONDS
	craftdiff = 1
