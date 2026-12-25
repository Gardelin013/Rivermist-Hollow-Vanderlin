// Taur fittings use the original equipment slots for protection. These are visual layers only.
/obj/item/clothing
	var/taur_garment_draped = FALSE
	var/can_drape_on_taur = FALSE
	var/taur_cloak_position = 0

/obj/item/clothing/shirt/dress
	can_drape_on_taur = TRUE

/obj/item/clothing/pants/skirt
	can_drape_on_taur = TRUE

/obj/item/clothing/armor/gambeson/heavy/dress
	can_drape_on_taur = TRUE

/obj/item/clothing/armor/gambeson/heavy/winterdress
	can_drape_on_taur = TRUE

/obj/item/clothing/proc/adjust_taur_fit(mob/living/carbon/human/user)
	// Leave sleeve and hem targets to the normal tear and roll actions.
	if(!istype(user) || user.zone_selected != BODY_ZONE_CHEST || user.cmode || user.incapacitated() || loc != user)
		return FALSE
	var/obj/item/bodypart/taur/body = user.get_taur_tail()
	if(!body)
		return FALSE
	if(src == user.cloak && istype(src, /obj/item/clothing/cloak))
		taur_cloak_position = (taur_cloak_position + 1) % 3
		switch(taur_cloak_position)
			if(0)
				to_chat(user, span_notice("I settle [src] back on my shoulders."))
			if(1)
				to_chat(user, span_notice("I tuck [src] under my armor."))
			if(2)
				to_chat(user, span_notice("I drape [src] over my lower body."))
		user.update_inv_cloak()
		return TRUE
	if(!body.can_drape_garments || !can_drape_on_taur || !(src in list(user.wear_shirt, user.wear_armor, user.wear_pants)))
		return FALSE
	taur_garment_draped = !taur_garment_draped
	if(src == user.wear_armor)
		user.update_inv_armor()
	else if(src == user.wear_shirt)
		user.update_inv_shirt()
	else
		user.update_inv_pants()
	to_chat(user, span_notice("I [taur_garment_draped ? "let down" : "gather up"] the hem of [src]."))
	return TRUE

/obj/item/bodypart/taur/proc/garment_mask(obj/item/clothing/garment)
	if(can_drape_garments && garment?.taur_garment_draped)
		return null
	return clip_mask

/obj/item/bodypart/taur/proc/clothing_layers(obj/item/clothing/garment, mutable_appearance/humanoid, worn_layer)
	var/list/layers = list(humanoid)
	if(!garment.taur_garment_draped)
		mask_human_layers(layers)
	if(worn_layer == PANTS_LAYER)
		return layers
	var/mutable_appearance/barding = get_barding_overlay(garment, worn_layer)
	if(!barding)
		return layers
	layers += barding
	if(garment.armor_class == AC_HEAVY && has_barding_tassets)
		for(var/index in 1 to 2)
			var/state = get_tasset_state(index)
			if(!icon_exists(taur_clothing_icon, state))
				continue
			var/mutable_appearance/tasset = mutable_appearance(taur_clothing_icon, state, -worn_layer)
			tasset.pixel_x = offset_x
			tasset.color = index == 1 ? (tasset1_color || garment.color) : (tasset2_color || garment.get_detail_color())
			layers += tasset
	return layers

/obj/item/bodypart/taur/proc/mask_human_layers(list/appearances, parent_x = 0, parent_y = 0)
	return

// Bound both the number of source resources and the variants kept per resource.
#define HORSE_CLOTHING_SOURCES 64
#define HORSE_CLOTHING_VARIANTS 16

/// Cache only the masked pixels. Tint, placement, and child appearances belong to the wearer.
/obj/item/bodypart/taur/equine/proc/masked_clothing_icon(source_icon, state, clothing_x, clothing_y)
	var/static/list/sources = list()
	var/list/variants = sources[source_icon]
	if(!variants)
		variants = list()
		sources[source_icon] = variants
		if(length(sources) > HORSE_CLOTHING_SOURCES)
			sources.Cut(1, 2)

	// Source and state determine the canvas size. Include all silhouette and crop inputs.
	var/key = json_encode(list(state, clothing_x, clothing_y, "[icon]", taur_icon_state, taur_markings_state, taur_tertiary_state, offset_x))
	var/icon/result = variants[key]
	if(result)
		return result
	result = icon(source_icon, state)
	result.AddAlphaMask(get_north_clothing_mask(result.Width(), result.Height(), clothing_x, clothing_y))
	variants[key] = result
	if(length(variants) > HORSE_CLOTHING_VARIANTS)
		variants.Cut(1, 2)
	return result

#undef HORSE_CLOTHING_SOURCES
#undef HORSE_CLOTHING_VARIANTS

/// Clone appearances before replacing their icons so the input can be shared.
/obj/item/bodypart/taur/equine/mask_human_layers(list/appearances, parent_x = 0, parent_y = 0)
	for(var/index in 1 to length(appearances))
		var/mutable_appearance/original = appearances[index]
		var/mutable_appearance/appearance = new(original)
		// new() resets the plane, which would draw black emissive blockers over the clothes.
		appearance.plane = original.plane
		var/clothing_x = parent_x + appearance.pixel_x
		var/clothing_y = parent_y + appearance.pixel_y
		var/source_icon = appearance.icon
		var/state = appearance.icon_state
		// A missing state can make icon() copy the entire sheet. Only look up
		// static files so generated clothing and blood icons never enter the global state cache.
		if(isfile(source_icon) && length("[source_icon]") && !icon_exists(source_icon, state))
			state = ""
			if(!icon_exists(source_icon, state))
				source_icon = null
		if(source_icon)
			appearance.icon = masked_clothing_icon(source_icon, state, clothing_x, clothing_y)
			appearance.icon_state = ""
		if(length(appearance.overlays))
			var/list/details = appearance.overlays.Copy()
			mask_human_layers(details, clothing_x, clothing_y)
			appearance.overlays = details
		if(length(appearance.underlays))
			var/list/background_details = appearance.underlays.Copy()
			mask_human_layers(background_details, clothing_x, clothing_y)
			appearance.underlays = background_details
		appearances[index] = appearance

/obj/item/bodypart/taur/equine/proc/get_north_clothing_mask(width, height, clothing_x, clothing_y)
	var/static/list/clothing_masks = list()
	var/key = "[icon]-[taur_icon_state]-[taur_markings_state]-[taur_tertiary_state]-[offset_x]-[width]-[height]-[clothing_x]-[clothing_y]"
	if(!clothing_masks[key])
		var/icon/mask = icon(icon, taur_icon_state)
		for(var/state in list(taur_markings_state, taur_tertiary_state))
			if(state)
				mask.Blend(icon(icon, state), ICON_OVERLAY)
		// Translate the wide body into the clothing canvas, including species offsets.
		mask.Crop(1 + clothing_x - offset_x, 1 + clothing_y, width + clothing_x - offset_x, height + clothing_y)
		mask.MapColors(0,0,0,0, 0,0,0,0, 0,0,0,0, -1,-1,-1,0, 1,1,1,1)
		mask.Opaque(COLOR_WHITE)
		mask.BecomeAlphaMask()
		var/icon/unchanged = icon(mask, "", NORTH)
		unchanged.Opaque(COLOR_WHITE)
		for(var/direction in list(SOUTH, EAST, WEST))
			mask.Insert(unchanged, "", direction)
		clothing_masks[key] = mask
		if(length(clothing_masks) > 64)
			clothing_masks.Cut(1, 2)
	return clothing_masks[key]

/obj/item/bodypart/taur/proc/get_barding_state(obj/item/clothing/clothing)
	if(!taur_clothing_category || !clothing)
		return null
	if(taur_clothing_category in list("s", "h"))
		if(istype(clothing, /obj/item/clothing/cloak/psydontabard))
			return "psydon"
		if(istype(clothing, /obj/item/clothing/cloak/templar/astratan))
			return "astrata"
	if(istype(clothing, /obj/item/clothing/cloak/stabard))
		return "caparison"
	if(istype(clothing, /obj/item/clothing/cloak))
		return (taur_clothing_category in list("s", "h")) ? "caparison" : "caparison-tabard"
	switch(clothing.armor_class)
		if(AC_LIGHT)
			if(istype(clothing, /obj/item/clothing/armor/chainmail))
				return "chainmail"
			if((taur_clothing_category in list("s", "h")) && istype(clothing, /obj/item/clothing/armor/gambeson))
				return "padded"
			return "leather"
		if(AC_MEDIUM)
			return "chainmail"
		if(AC_HEAVY)
			return "plate"
	return null

/obj/item/bodypart/taur/proc/get_barding_overlay(obj/item/clothing/clothing, worn_layer)
	if(istype(clothing, /obj/item/clothing/cloak/taur_mantle))
		var/obj/item/clothing/cloak/taur_mantle/mantle = clothing
		return drape_overlay(worn_layer, mantle.color || mantle.get_detail_color(), mantle.detail_tag ? CLOTHING_GOLD_METALLIC : null)
	var/taur_state = get_barding_state(clothing)
	if(!taur_state || !icon_exists(taur_clothing_icon, "[taur_state]_[taur_clothing_category]"))
		return null
	var/mutable_appearance/barding = mutable_appearance(taur_clothing_icon, "[taur_state]_[taur_clothing_category]", -worn_layer)
	barding.pixel_x = offset_x
	if(clothing.color && (taur_state == "padded" || istype(clothing, /obj/item/clothing/cloak)))
		barding.color = clothing.color
	if((taur_clothing_category in list("s", "h")) && taur_state == "caparison")
		var/mutable_appearance/detail = mutable_appearance(taur_clothing_icon, "caparison-tabard_[taur_clothing_category]")
		detail.appearance_flags = RESET_COLOR
		detail.color = clothing.get_detail_color()
		barding.overlays += detail
	return barding

/// Keep the dedicated designs where available. Fit the other Saiga palettes to the donor's cuts.
/obj/item/bodypart/taur/proc/get_applied_caparison_overlay(obj/item/caparison/cloth = applied_caparison)
	if(!cloth)
		return null
	var/worn_layer = SHIRT_LAYER + 0.1
	var/pattern
	var/fabric = cloth.color
	var/trim
	switch(cloth.caparison_state)
		if("psy_caparison")
			pattern = "psydon"
			fabric = "#48443B"
			trim = "#67645C"
		if("astra_caparison")
			pattern = "astrata"
			fabric = "#C1C4C4"
			trim = CLOTHING_GOLD_METALLIC
		if("eora_caparison")
			fabric = "#A37498"
			trim = "#E1C562"
		if("azure_caparison")
			fabric = "#007FE4"
			trim = COLOR_WHITE
		if("heartfelt_caparison")
			fabric = "#48443B"
			trim = COLOR_WHITE
		else
			if(taur_clothing_category in list("s", "h"))
				trim = cloth.get_detail_color() || COLOR_WHITE
	if(pattern && taur_clothing_category && icon_exists(taur_clothing_icon, "[pattern]_[taur_clothing_category]"))
		var/mutable_appearance/design = mutable_appearance(taur_clothing_icon, "[pattern]_[taur_clothing_category]", -worn_layer)
		design.pixel_x = offset_x
		design.color = cloth.color
		return design
	return drape_overlay(worn_layer, fabric, trim)

/// The legacy deer sheet calls its second detail plate-tasset_d.
/obj/item/bodypart/taur/proc/get_tasset_state(index)
	if(taur_clothing_category == "d" && index == 2)
		return "plate-tasset_d"
	return "plate-tasset[index]_[taur_clothing_category]"

/// Forms without matching barding use the shared saddle aligned to their rider in all four views.
/obj/item/bodypart/taur/proc/adapt_saddle()
	var/static/list/saddles = list()
	if(saddles[type])
		return saddles[type]
	var/icon/saddle = icon('modular_rmh/icons/mob/taur/taur_clothing.dmi', "saddle_m")
	var/list/positions = seat_offsets()
	for(var/direction in GLOB.cardinals)
		var/list/coords = positions["[direction]"]
		var/icon/panel = icon(saddle, "", direction)
		// The original medium saddle fits a seat 9 pixels back and 6 pixels high (8 south).
		var/dx = coords[1] + (direction == EAST ? 9 : (direction == WEST ? -9 : 0))
		var/dy = coords[2] - body_offset_y - (direction == SOUTH ? 8 : 6)
		if(dx)
			panel.Shift(dx > 0 ? EAST : WEST, abs(dx))
		if(dy)
			panel.Shift(dy > 0 ? NORTH : SOUTH, abs(dy))
		saddle.Insert(panel, "", direction)
	saddles[type] = saddle
	return saddle

/obj/item/bodypart/taur/proc/back_fittings(mob/living/carbon/human/wearer)
	var/list/fittings = list()
	if(applied_caparison)
		var/mutable_appearance/cloth = get_applied_caparison_overlay()
		if(cloth)
			fittings += cloth
	if(fitted_saddle || istype(wearer.backr, /obj/item/natural/saddle) || istype(wearer.backl, /obj/item/natural/saddle))
		var/state = "saddle_[taur_clothing_category]"
		var/mutable_appearance/seat
		// The shared medium saddle must follow each body's seat, including the larger wolf and feline.
		if(taur_clothing_category && taur_clothing_category != "m" && icon_exists(taur_clothing_icon, state))
			seat = mutable_appearance(taur_clothing_icon, state, -(HAIR_LAYER + 0.1))
		else
			seat = mutable_appearance(adapt_saddle(), "", -(HAIR_LAYER + 0.1))
		seat.pixel_x = offset_x
		seat.pixel_y = body_offset_y
		fittings += seat
	if(taur_clothing_category && (istype(wearer.backr, /obj/item/storage) || istype(wearer.backl, /obj/item/storage)))
		var/mutable_appearance/bags = mutable_appearance(taur_clothing_icon, "saddlebag_[taur_clothing_category]", -BACK_LAYER)
		bags.pixel_x = offset_x
		fittings += bags
	return fittings

/obj/item/bodypart/taur/proc/fit_gear(obj/item/gear, mob/living/user)
	var/mob/living/carbon/human/wearer = owner
	if(!istype(wearer) || !user.Adjacent(wearer) || !user.is_holding(gear) || wearer.upper_rider())
		return FALSE
	var/is_saddle = istype(gear, /obj/item/natural/saddle)
	if(is_saddle ? fitted_saddle : (applied_caparison || !istype(gear, /obj/item/caparison)))
		to_chat(user, span_warning("I cannot fit [gear] here."))
		return FALSE
	user.visible_message(span_notice("[user] begins fitting [gear] on [wearer]."))
	if(!do_after(user, is_saddle ? 4 SECONDS : 5 SECONDS, wearer))
		return FALSE
	if(QDELETED(src) || QDELETED(gear) || owner != wearer || !user.Adjacent(wearer) || !user.is_holding(gear) || wearer.upper_rider())
		return FALSE
	if((is_saddle ? fitted_saddle : applied_caparison) || !user.transferItemToLoc(gear, wearer))
		return FALSE
	if(is_saddle)
		fitted_saddle = gear
	else
		applied_caparison = gear
	RegisterSignals(gear, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING), PROC_REF(on_gear_removed))
	wearer.update_inv_back()
	playsound(wearer, 'sound/foley/saddlemount.ogg', 70, TRUE)
	return TRUE

/obj/item/bodypart/taur/proc/on_gear_removed(obj/item/gear)
	SIGNAL_HANDLER
	UnregisterSignal(gear, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING))
	if(gear == fitted_saddle)
		fitted_saddle = null
	if(gear == applied_caparison)
		applied_caparison = null
	if(ishuman(owner) && !QDELETED(owner))
		owner.update_inv_back()

/obj/item/bodypart/taur/proc/release_taur_gear(mob/living/carbon/wearer)
	// A special limb replacement bypasses ordinary shoe removal.
	if(ishuman(wearer) && !QDELETED(wearer))
		var/mob/living/carbon/human/human = wearer
		if(istype(human.shoes, /obj/item/clothing/shoes/horseshoes))
			human.dropItemToGround(human.shoes, force = TRUE)
		if(istype(human.cloak, /obj/item/clothing/cloak/taur_mantle))
			human.dropItemToGround(human.cloak, force = TRUE)
	for(var/obj/item/gear in list(applied_caparison, fitted_saddle))
		if(gear.loc == wearer)
			gear.forceMove(get_turf(wearer))

/obj/item/bodypart/taur/Destroy()
	if(owner)
		release_taur_gear(owner)
	return ..()

/mob/living/carbon/human/proc/try_remove_taur_gear(mob/living/user)
	var/obj/item/bodypart/taur/body = get_taur_tail()
	var/obj/item/gear = body?.applied_caparison || body?.fitted_saddle
	if(!gear || !user.Adjacent(src) || user.incapacitated() || upper_rider())
		return FALSE
	user.visible_message(span_notice("[user] begins removing [gear] from [src]."))
	if(do_after(user, 3 SECONDS, src) && !QDELETED(body) && body.owner == src && !upper_rider() && gear?.loc == src && (gear == body.fitted_saddle || gear == body.applied_caparison))
		gear.forceMove(get_turf(src))
		playsound(src, 'sound/foley/saddledismount.ogg', 70, TRUE)
	return TRUE
