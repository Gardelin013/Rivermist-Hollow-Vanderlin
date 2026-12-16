#define ARTIFACT_INLAY_ICON 'modular_rmh/modular/artifacts/artifact_inlays.dmi'
#define ARTIFACT_AWAKENING_ICON 'modular_rmh/modular/artifacts/artifact_awakenings.dmi'
#define ARTIFACT_RESONANCE_ICON 'modular_rmh/modular/artifacts/artifact_resonance.dmi'
#define ARTIFACT_SEQUENCE_ICON 'modular_rmh/modular/artifacts/artifact_sequences.dmi'

/proc/artifact_normalize_mask(raw)
	var/mode = artifact_number(raw, ARTIFACT_MASK_NONE, ARTIFACT_MASK_NONE, ARTIFACT_MASK_MAX)
	if(mode in list(ARTIFACT_MASK_OLD_BEAT, ARTIFACT_MASK_OLD_SEAL, ARTIFACT_MASK_OLD_PRISM))
		return ARTIFACT_MASK_NONE
	return mode

/proc/artifact_normalize_activation(raw)
	var/mode = artifact_number(raw, ARTIFACT_ACT_AUTO, ARTIFACT_ACT_NONE, ARTIFACT_ACT_MAX)
	return mode == ARTIFACT_ACT_OLD_FIRE ? ARTIFACT_ACT_NONE : mode

/proc/artifact_resolve_mask(mode, pool, hint)
	if(mode != ARTIFACT_MASK_AUTO)
		return mode
	if(hint)
		return hint
	switch(pool)
		if(ARTIFACT_POOL_COMBAT)
			return ARTIFACT_MASK_GLOW
		if(ARTIFACT_POOL_CHAOS)
			return ARTIFACT_MASK_DISTORT
		if(ARTIFACT_POOL_ERP)
			return ARTIFACT_MASK_RUNE
	return ARTIFACT_MASK_OBJECT_AURA

/proc/artifact_resolve_activation(mode, pool, hint)
	if(mode == ARTIFACT_ACT_RANDOM)
		// Both spark styles are reserved for explicit selection.
		var/static/list/random_styles
		if(!random_styles)
			random_styles = list()
			for(var/style in ARTIFACT_ACT_FLASH to ARTIFACT_ACT_MAX)
				if(style != ARTIFACT_ACT_SPARKS && style != ARTIFACT_ACT_LEGACY_SPARKS && artifact_activation_pattern(style))
					random_styles += style
		return pick(random_styles)
	if(mode != ARTIFACT_ACT_AUTO)
		return mode
	if(hint)
		return hint
	switch(pool)
		if(ARTIFACT_POOL_COMBAT)
			return ARTIFACT_ACT_MISSILE
		if(ARTIFACT_POOL_CHAOS)
			return ARTIFACT_ACT_ECLIPSE
		if(ARTIFACT_POOL_ERP)
			return ARTIFACT_ACT_SIGIL
	return ARTIFACT_ACT_BLESS

/// Icon, state, duration in deciseconds, representative frame for the constructor.
/proc/artifact_activation_pattern(mode)
	var/static/list/patterns = list(
		"[ARTIFACT_ACT_FLASH]" = list(ARTIFACT_VFX_ICON, "activation_flash", 7, 4),
		"[ARTIFACT_ACT_RING]" = list(ARTIFACT_VFX_ICON, "activation_ring", 7, 4),
		"[ARTIFACT_ACT_SIGIL]" = list(ARTIFACT_VFX_ICON, "activation_sigil", 7, 3),
		"[ARTIFACT_ACT_ECLIPSE]" = list(ARTIFACT_VFX_ICON, "activation_eclipse", 7, 4),
		"[ARTIFACT_ACT_IVY]" = list(ARTIFACT_VFX_ICON, "activation_ivy", 7, 4),
		"[ARTIFACT_ACT_SPARKS]" = list(ARTIFACT_VFX_ICON, "activation_sparks", 7, 2),
		"[ARTIFACT_ACT_MISSILE]" = list('icons/obj/projectiles.dmi', "magicmd", 5, 1),
		"[ARTIFACT_ACT_SHIELD]" = list(ARTIFACT_VFX_ICON, "activation_shield_gas", 5, 4),
		"[ARTIFACT_ACT_MIST]" = list('icons/effects/96x96.dmi', "void_blink_in", 7, 3),
		"[ARTIFACT_ACT_HEX]" = list('icons/effects/spell_cast.dmi', "rune", 16, 3),
		"[ARTIFACT_ACT_BLESS]" = list('icons/effects/effects.dmi', "blessed", 12, 1),
		"[ARTIFACT_ACT_COUNTER]" = list('icons/effects/effects.dmi', "emppulse", 8, 5),
		"[ARTIFACT_ACT_LEGACY_SPARKS]" = list('icons/effects/effects.dmi', "shieldsparkles", 6, 3),
		"[ARTIFACT_ACT_MOTH]" = list(ARTIFACT_AWAKENING_ICON, "moth", 12, 6),
		"[ARTIFACT_ACT_KOI]" = list(ARTIFACT_AWAKENING_ICON, "koi", 12, 6),
		"[ARTIFACT_ACT_GLASS]" = list(ARTIFACT_AWAKENING_ICON, "glass", 12, 6),
		"[ARTIFACT_ACT_ROSE]" = list(ARTIFACT_AWAKENING_ICON, "rose", 12, 6),
		"[ARTIFACT_ACT_RAVEN]" = list(ARTIFACT_AWAKENING_ICON, "raven", 12, 6),
		"[ARTIFACT_ACT_GEODE]" = list(ARTIFACT_AWAKENING_ICON, "geode", 12, 6),
		"[ARTIFACT_ACT_CROWN]" = list(ARTIFACT_AWAKENING_ICON, "crown", 12, 6),
		"[ARTIFACT_ACT_LOTUS]" = list(ARTIFACT_AWAKENING_ICON, "lotus", 12, 6),
	)
	return patterns["[mode]"]

/proc/artifact_visual_intensity(revealed)
	return revealed ? 218 : 48

/// Center the glyph in one map cell even on a large item or an enlarged wearer.
/proc/artifact_visual_appearance(icon_file, state, atom/anchor, opacity, tint, layer = FLOAT_LAYER)
	var/list/sprite = get_icon_dimensions(icon_file)
	var/width = sprite["width"]
	var/height = sprite["height"]
	var/mutable_appearance/appearance = mutable_appearance(icon_file, state, layer = layer, alpha = opacity, color = tint, appearance_flags = RESET_TRANSFORM)
	if(isitem(anchor) && anchor.icon)
		var/list/offsets = anchor.get_oversized_icon_offsets()
		appearance.pixel_x = offsets["x"]
		appearance.pixel_y = offsets["y"]
	appearance.pixel_x -= (width - world.icon_size) * 0.5
	appearance.pixel_y -= (height - world.icon_size) * 0.5
	var/fit = min(1, world.icon_size / max(width, height))
	if(fit < 1)
		var/matrix/scaled = matrix()
		scaled.Scale(fit, fit)
		appearance.transform = scaled
	return appearance

/// The lookup is shared by school hints, presets, the in-hand filter and the constructor.
/proc/artifact_inlay_state(mode)
	if(mode < ARTIFACT_MASK_GILDED || mode > ARTIFACT_MASK_MAX)
		return null
	var/static/list/states = list(
		"gilded", "fern", "tides", "scale", "sky", "comb", "vine", "watch", "agate", "petal", "silk", "mosaic",
	)
	return states[mode - ARTIFACT_MASK_GILDED + 1]

/proc/artifact_roll_mask()
	var/static/list/styles
	if(!styles)
		styles = list()
		for(var/mode in ARTIFACT_MASK_DIRTY to ARTIFACT_MASK_MAX)
			if(mode != ARTIFACT_MASK_SPARKS && mode != ARTIFACT_MASK_AUTO && artifact_normalize_mask(mode))
				styles += mode
	return pick(styles)

/// Sample filters on the same core. The static outlines and ripple approximate client filters.
/// The preview action still applies the actual filter to the selected item.
/proc/artifact_mask_thumbnail(mode)
	var/state = artifact_inlay_state(mode)
	if(state)
		return icon(ARTIFACT_INLAY_ICON, state, SOUTH, 1)
	var/obj/item/artifact_core/core = /obj/item/artifact_core
	var/list/mask = artifact_mask_filter(mode, "#8DDEFF", TRUE, initial(core.icon))
	if(!mask)
		return
	if(mask["type"] == "layer")
		return icon(mask["icon"], frame = 1)

	var/icon/sample = icon(initial(core.icon), initial(core.icon_state), SOUTH, 1)
	sample.Crop(6, 6, 27, 27)
	sample.Scale(32, 32)
	switch(mask["type"])
		if("color")
			sample.SetIntensity(mask["color"][1])
		if("wave")
			var/icon/wave = icon(ARTIFACT_VFX_ICON, "blank")
			for(var/y = 1, y <= 32, y += 4)
				var/icon/band = icon(sample)
				band.Crop(1, y, 32, y + 3)
				wave.Blend(band, ICON_OVERLAY, y % 8 == 1 ? 3 : -1, y)
			return wave
		if("outline", "drop_shadow")
			var/icon/edge = icon(sample)
			edge.Blend("#FFFFFF", ICON_ADD)
			edge.Blend(mask["color"], ICON_MULTIPLY)
			var/radius = max(1, round(mask["size"]))
			for(var/dir in GLOB.alldirs)
				var/icon/offset = icon(edge)
				offset.Shift(dir, radius)
				sample.Blend(offset, ICON_UNDERLAY, 1, 1 + mask["y"])
	return sample

/// Build once for ui_static_data. Automatic, random and disabled modes have UI symbols.
/proc/artifact_finish_previews()
	var/static/list/tiles
	if(!tiles)
		var/list/masks = list()
		var/list/animations = list()
		for(var/mode in ARTIFACT_MASK_DIRTY to ARTIFACT_MASK_MAX)
			if(mode == ARTIFACT_MASK_AUTO || !artifact_normalize_mask(mode))
				continue
			masks["[mode]"] = icon2base64(artifact_mask_thumbnail(mode))
		for(var/style in ARTIFACT_ACT_FLASH to ARTIFACT_ACT_MAX)
			var/list/pattern = artifact_activation_pattern(style)
			if(!pattern)
				continue
			var/icon/frame = icon(pattern[1], pattern[2], SOUTH, pattern[4])
			if(frame.Width() != 32 || frame.Height() != 32)
				frame.Scale(32, 32)
			animations["[style]"] = icon2base64(frame)
		tiles = list("masks" = masks, "animations" = animations, "paletteStart" = ARTIFACT_MASK_GILDED)
	return tiles

/// Use the sprite's own alpha as the stencil. The filter never draws onto the wearer or the floor.
/proc/artifact_inset_mask(state, target_icon, tint, animated = FALSE)
	if(!target_icon)
		return
	var/static/list/textures = list()
	var/list/dimensions = get_icon_dimensions(target_icon)
	var/width = dimensions["width"]
	var/height = dimensions["height"]
	var/key = "[animated]:[state]:[width]x[height]"
	var/texture = textures[key]
	if(!texture)
		var/icon/tile = animated ? icon(ARTIFACT_INLAY_ICON, state, SOUTH) : icon(ARTIFACT_VFX_ICON, state, frame = 1)
		if(tile.Width() != width || tile.Height() != height)
			tile.Scale(width, height)
		texture = fcopy_rsc(tile)
		textures[key] = texture
	return layering_filter(icon = texture, color = tint, blend_mode = BLEND_INSET_OVERLAY)

/proc/artifact_mask_filter(mode, tint, revealed, target_icon, custom_tint)
	var/state = artifact_inlay_state(mode)
	if(state)
		if(!revealed)
			return null
		// Preserve the artist's palette until the constructor explicitly overrides it.
		var/ink = custom_tint || "#FFFFFF"
		return artifact_inset_mask(state, target_icon, "[ink]D8", TRUE)
	switch(mode)
		if(ARTIFACT_MASK_DIRTY)
			var/shade = revealed ? 0.53 : 0.88
			return color_matrix_filter(list(shade, 0, 0, 0, 0, shade, 0, 0, 0, 0, shade, 0, 0, 0, 0, 1, 0, 0, 0, 0))
		if(ARTIFACT_MASK_BRIGHT)
			var/gain = revealed ? 1.65 : 1.12
			return color_matrix_filter(list(gain, 0, 0, 0, 0, gain, 0, 0, 0, 0, gain, 0, 0, 0, 0, 1, 0, 0, 0, 0))
		if(ARTIFACT_MASK_GLOW)
			return outline_filter(1, "[tint][revealed ? "76" : "14"]")
		if(ARTIFACT_MASK_LEGACY_PULSE)
			return outline_filter(1, "[tint][revealed ? "C6" : "20"]")
		if(ARTIFACT_MASK_DISTORT)
			return wave_filter(0.5, 0.5, revealed ? 0.78 : 0.14, 0)
		if(ARTIFACT_MASK_OBJECT_AURA)
			return drop_shadow_filter(0, 0, 2, 1, "[tint][revealed ? "8A" : "16"]")
		if(ARTIFACT_MASK_EMBER)
			return drop_shadow_filter(0, 1, 0.6, 0.4, revealed ? "#F88339C8" : "#C239343A")
		if(ARTIFACT_MASK_RUNE)
			return artifact_inset_mask("mask_glagolitic", target_icon, "[tint][revealed ? "F2" : "39"]")
		if(ARTIFACT_MASK_SPARKS)
			return artifact_inset_mask("mask_item_sparks", target_icon, "[tint][revealed ? "F2" : "33"]")

/proc/artifact_animate_mask(visual_filter, mode, tint, revealed)
	switch(mode)
		if(ARTIFACT_MASK_DISTORT)
			animate(visual_filter, offset = 1, time = 2.5 SECONDS, loop = -1)
		if(ARTIFACT_MASK_LEGACY_PULSE)
			animate(visual_filter, color = "[tint][revealed ? "32" : "06"]", time = 1.2 SECONDS, loop = -1, easing = SINE_EASING)
			animate(color = "[tint][revealed ? "C6" : "20"]", time = 1.2 SECONDS, easing = SINE_EASING)
		if(ARTIFACT_MASK_EMBER)
			animate(visual_filter, y = 1.5, color = revealed ? "#F05026AD" : "#A2293028", time = 3, loop = -1)
			animate(y = 1, color = revealed ? "#F88339C8" : "#C239343A", time = 3)
		if(ARTIFACT_MASK_SPARKS)
			animate(visual_filter, color = "[tint][revealed ? "45" : "0B"]", time = 3, loop = -1)
			animate(color = "[tint][revealed ? "F2" : "33"]", time = 2)

/datum/component/artifact/proc/apply_item_visual_mask(tint)
	var/obj/item/item = parent
	if(QDELETED(item))
		return
	var/datum/artifact_effect/primary = effects[1]
	resolved_mask = artifact_resolve_mask(visual_mask, primary.pool_flag, primary.mask_hint)
	item.remove_filter("artifact_mask")
	var/list/filter_data = artifact_mask_filter(resolved_mask, tint, identified, item.icon, color_override)
	if(filter_data)
		item.add_filter("artifact_mask", 2, filter_data)
		artifact_animate_mask(item.get_filter("artifact_mask"), resolved_mask, tint, identified)
	update_held_ember()
	if(wear_slot == ITEM_SLOT_HANDS)
		wearer?.update_inv_hands()
	wearer?.update_appearance(UPDATE_OVERLAYS)

/datum/component/artifact/proc/clear_item_visual_mask()
	var/obj/item/item = parent
	if(!QDELETED(item))
		item.remove_filter("artifact_mask")

/datum/component/artifact/proc/update_held_ember()
	if(wearer && resolved_mask == ARTIFACT_MASK_EMBER && wear_slot == ITEM_SLOT_HANDS)
		wearer.add_filter("artifact_ember_[REF(src)]", 2, outline_filter(1, identified ? "#CC29277A" : "#B529302F"))

/datum/component/artifact/proc/on_inhand_appearances(obj/item/item, mutable_appearance/front, mutable_appearance/back)
	SIGNAL_HANDLER
	if(!resolved_mask || resolved_mask == ARTIFACT_MASK_EMBER)
		return
	for(var/mutable_appearance/held as anything in list(front, back))
		if(!held)
			continue
		var/list/mask = artifact_mask_filter(resolved_mask, mask_color, identified, held.icon, color_override)
		if(mask)
			held.filters += filter(arglist(mask))

/datum/component/artifact/proc/show_activation_visual(mob/living/user, visible_to_others, datum/artifact_effect/fired)
	var/datum/artifact_effect/theme = fired || effects[1]
	// Automatic accents must not duplicate a spell on its anchor or reveal a hidden cast.
	if(spell_anchors && !spell_visual_is_public(FALSE))
		return
	var/style = artifact_resolve_activation(settings["activation_style"], theme.pool_flag, theme.activation_hint)
	if(!(user in spell_anchors))
		project_activation(user, user, style, visible_to_others)
	for(var/atom/recipient as anything in activation_recipients)
		if(recipient != user && !(recipient in spell_anchors))
			project_activation(recipient, user, style)
	for(var/atom/recipient as anything in private_activation_recipients)
		if(recipient != user && !(recipient in activation_recipients) && !(recipient in spell_anchors))
			project_activation(recipient, user, style, publicly = FALSE)

/datum/component/artifact/proc/project_activation(atom/anchor, mob/living/caster, style, publicly = TRUE, tint)
	var/list/pattern = artifact_activation_pattern(style)
	if(!pattern || QDELETED(anchor) || settings["spell_visibility"] == ARTIFACT_SPELL_ALWAYS_HIDDEN)
		return
	var/exposed = publicly && spell_visual_is_public(FALSE)
	var/list/readers = list()
	if(!publicly)
		if(caster.client)
			readers += caster.client
	else if(!exposed)
		for(var/mob/living/reader in viewers(ARTIFACT_USE_RANGE, anchor))
			if(reader.see_invisible >= anchor.invisibility && can_see_spell_visual(reader, FALSE))
				readers += reader.client
	if(!exposed && !length(readers))
		return
	var/datum/artifact_visual_pulse/pulse = new(anchor, pattern[3], src)
	if(exposed)
		pulse.show_public(pattern[1], pattern[2], artifact_visual_intensity(TRUE))
	if(length(readers))
		var/image/bright = pulse.make_image(pattern[1], pattern[2], artifact_visual_intensity(publicly || identified || artifact_insight_skill(caster) >= 3), tint)
		pulse.show_private(bright, readers)
	return pulse

/datum/component/artifact/proc/clear_visual_pulses()
	var/list/old_pulses = visual_pulses
	visual_pulses = null
	QDEL_LIST(old_pulses)

/// Owns one timed visual and the clients viewing its private appearance.
/datum/artifact_visual_pulse
	var/datum/weakref/anchor_ref
	var/datum/weakref/artifact_ref
	var/datum/weakref/public_visual_ref
	var/image/private_visual
	var/list/readers
	var/expiry
	var/datum/weakref/preview_item_ref

/datum/artifact_visual_pulse/New(atom/new_anchor, duration, datum/component/artifact/source, obj/item/previewed, use_world_time = FALSE)
	anchor_ref = WEAKREF(new_anchor)
	if(source)
		artifact_ref = WEAKREF(source)
		LAZYADD(source.visual_pulses, src)
	RegisterSignal(new_anchor, COMSIG_PARENT_QDELETING, PROC_REF(anchor_lost))
	if(previewed)
		preview_item_ref = WEAKREF(previewed)
		RegisterSignal(previewed, COMSIG_MOVABLE_MOVED, PROC_REF(anchor_lost))
		if(previewed != new_anchor)
			RegisterSignal(previewed, COMSIG_PARENT_QDELETING, PROC_REF(anchor_lost))
	var/timer_flags = TIMER_STOPPABLE | (use_world_time ? 0 : TIMER_CLIENT_TIME)
	expiry = addtimer(CALLBACK(src, PROC_REF(expire)), duration, timer_flags)

/datum/artifact_visual_pulse/proc/show_public(icon_file, state, opacity)
	var/atom/anchor = anchor_ref.resolve()
	var/atom/movable/flick_visual/public_visual = mount_public(artifact_visual_appearance(icon_file, state, anchor, opacity, null, ABOVE_ALL_MOB_LAYER))
	if(public_visual)
		flick(state, public_visual)

/datum/artifact_visual_pulse/proc/mount_public(mutable_appearance/display)
	var/atom/anchor = anchor_ref.resolve()
	if(!anchor)
		return null
	var/atom/movable/flick_visual/public_visual = new(isturf(anchor) ? anchor : null)
	public_visual_ref = WEAKREF(public_visual)
	public_visual.appearance = display
	public_visual.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	if(ismovable(anchor))
		var/atom/movable/holder = anchor
		holder.vis_contents += public_visual
		public_visual.vis_flags = VIS_INHERIT_ID | VIS_INHERIT_PLANE
	return public_visual

/datum/artifact_visual_pulse/proc/make_image(icon_file, state, opacity, tint)
	var/atom/anchor = anchor_ref.resolve()
	var/image/glyph = image(loc = anchor)
	glyph.appearance = artifact_visual_appearance(icon_file, state, anchor, opacity, tint, ABOVE_ALL_MOB_LAYER)
	return glyph

/datum/artifact_visual_pulse/proc/show_private(image/glyph, list/client/viewing)
	private_visual = glyph
	readers = list()
	for(var/client/reader as anything in viewing)
		var/mob/observer = reader.mob
		var/datum/weakref/observer_ref = WEAKREF(observer)
		if(!observer_ref || readers[observer_ref])
			continue
		readers[observer_ref] = WEAKREF(reader)
		RegisterSignal(observer, COMSIG_MOB_LOGOUT, PROC_REF(reader_lost))
		if(observer_ref != anchor_ref)
			RegisterSignal(observer, COMSIG_PARENT_QDELETING, PROC_REF(reader_lost))
		reader.images += private_visual

/datum/artifact_visual_pulse/proc/reader_lost(mob/observer)
	SIGNAL_HANDLER
	var/datum/weakref/observer_ref = observer.weak_reference
	var/datum/weakref/reader_ref = readers?[observer_ref]
	if(!reader_ref)
		return
	var/client/reader = reader_ref.resolve()
	reader?.images.Remove(private_visual)
	readers -= observer_ref
	UnregisterSignal(observer, COMSIG_MOB_LOGOUT)
	if(observer_ref != anchor_ref)
		UnregisterSignal(observer, COMSIG_PARENT_QDELETING)
	if(!length(readers) && !public_visual_ref?.resolve())
		qdel(src)

/datum/artifact_visual_pulse/proc/anchor_lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/artifact_visual_pulse/proc/expire()
	expiry = null
	qdel(src)

/datum/artifact_visual_pulse/Destroy()
	deltimer(expiry)
	var/atom/anchor = anchor_ref?.resolve()
	var/obj/item/preview_item = preview_item_ref?.resolve()
	if(anchor)
		UnregisterSignal(anchor, COMSIG_PARENT_QDELETING)
	if(preview_item)
		UnregisterSignal(preview_item, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING))
	var/atom/movable/flick_visual/public_visual = public_visual_ref?.resolve()
	if(public_visual)
		var/atom/movable/holder = anchor
		if(istype(holder))
			holder.vis_contents -= public_visual
		qdel(public_visual)
	if(private_visual)
		for(var/datum/weakref/observer_ref as anything in readers)
			var/datum/weakref/reader_ref = readers[observer_ref]
			var/mob/observer = observer_ref.resolve()
			var/client/reader = reader_ref.resolve()
			if(observer)
				UnregisterSignal(observer, list(COMSIG_MOB_LOGOUT, COMSIG_PARENT_QDELETING))
			reader?.images.Remove(private_visual)
	var/datum/component/artifact/artifact = artifact_ref?.resolve()
	if(artifact)
		LAZYREMOVE(artifact.visual_pulses, src)
	anchor_ref = null
	preview_item_ref = null
	public_visual_ref = null
	private_visual = null
	readers = null
	artifact_ref = null
	return ..()

/// Shared sprite and animation parameters for a spell or one of its secondary glyphs.
/datum/artifact_spell_profile
	var/shape
	var/icon_file
	var/icon_state
	var/tint
	/// Base lifetime in deciseconds.
	var/lifetime
	var/owner_only

/datum/artifact_spell_profile/New(shape, icon_file, icon_state, tint, lifetime, owner_only = FALSE)
	src.shape = shape
	src.icon_file = icon_file
	src.icon_state = icon_state
	src.tint = tint
	src.lifetime = lifetime
	src.owner_only = owner_only

/proc/artifact_spell_visual_profile(visual_type)
	RETURN_TYPE(/datum/artifact_spell_profile)
	var/static/list/profiles = list(
		/datum/artifact_effect/arcane/missile = new /datum/artifact_spell_profile("darts", 'icons/obj/projectiles.dmi', "magicmd", "#A197FF", 5),
		/datum/artifact_effect/arcane/shield = new /datum/artifact_spell_profile("ward", ARTIFACT_SEQUENCE_ICON, "ward_flow", null, 6),
		/datum/artifact_effect/arcane/burning_hands = new /datum/artifact_spell_profile("cone", ARTIFACT_SEQUENCE_ICON, "cone_front", null, 6),
		/datum/artifact_effect/arcane/misty_step = new /datum/artifact_spell_profile("shift", 'icons/effects/96x96.dmi', "smoke2", "#C5DCFF", 9),
		/datum/artifact_effect/arcane/hex = new /datum/artifact_spell_profile("sigil", 'icons/effects/effects.dmi', "curse", "#B67BEF", 10),
		/datum/artifact_effect/arcane/bless = new /datum/artifact_spell_profile("blessing", ARTIFACT_VFX_ICON, "activation_ring", "#FFF1A2", 10),
		/datum/artifact_effect/arcane/counterspell = new /datum/artifact_spell_profile("suppression", 'icons/effects/effects.dmi', "emppulse", "#B1E9FF", 8),
		/datum/artifact_effect/arcane/compelled_duel = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "light_beam", "#F8CF65", 9),
		/datum/artifact_effect/ice/armor = new /datum/artifact_spell_profile("ward", 'icons/effects/effects.dmi', "shield1", "#A6F8FF", 8),
		/datum/artifact_effect/soft/cushion = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "shield-flash", "#FFE3BE", 7),
		/datum/artifact_effect/sound/rally = new /datum/artifact_spell_profile("blessing", 'icons/effects/effects.dmi', "wave1", "#8CDDFF", 10),
		/datum/artifact_effect/light/diagnose = new /datum/artifact_spell_profile("rise", 'icons/effects/effects.dmi', "scanline", "#BFFFE3", 9),
		/datum/artifact_effect/light/flash = new /datum/artifact_spell_profile("ring", 'icons/effects/particles/special_particles.dmi', "32x32circle", "#FFF7D2", 7),
		/datum/artifact_effect/dark/veil = new /datum/artifact_spell_profile("point", ARTIFACT_VFX_ICON, "activation_eclipse", "#896DBB", 8),
		/datum/artifact_effect/dark/lose_target = new /datum/artifact_spell_profile("burst", 'icons/effects/effects.dmi', "ion_fade", "#B0A9C8", 9),
		/datum/artifact_effect/dark/dim = new /datum/artifact_spell_profile("zone", 'icons/effects/effects.dmi', "smoke", "#514474", 10),
		/datum/artifact_effect/poison/cloud = new /datum/artifact_spell_profile("zone", 'icons/effects/effects.dmi', "smoke", "#A9EF71", 10),
		/datum/artifact_effect/plant/grove = new /datum/artifact_spell_profile("zone", 'icons/roguetown/misc/magick.dmi', "dendor_grow", "#A7FF91", 12),
		/datum/artifact_effect/water/wash = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "extinguish", "#A8F5FF", 9),
		/datum/artifact_effect/water/quench = new /datum/artifact_spell_profile("point", 'icons/effects/splash.dmi', "splash", "#92EBFF", 9),
		/datum/artifact_effect/water/slip = new /datum/artifact_spell_profile("point", 'icons/effects/water.dmi', "wet_floor", "#8BD7FF", 8),
		/datum/artifact_effect/wind/dash = new /datum/artifact_spell_profile("shift", 'icons/effects/particles/special_particles.dmi', "swoosh", "#C7EEFF", 7),
		/datum/artifact_effect/wind/gust = new /datum/artifact_spell_profile("projectile", 'icons/obj/projectiles.dmi', "blastwave", "#9DEFFF", 8),
		/datum/artifact_effect/wind/tailwind = new /datum/artifact_spell_profile("rise", 'icons/effects/particles/particle.dmi', "curl", "#D8FFEB", 9),
		/datum/artifact_effect/mechanism/bolt = new /datum/artifact_spell_profile("projectile", 'icons/obj/projectiles.dmi', "cbbolt", "#FFD588", 6),
		/datum/artifact_effect/mechanism/overclock = new /datum/artifact_spell_profile("burst", 'icons/effects/effects.dmi', "electricity2", "#F7AD60", 8),
		/datum/artifact_effect/mechanism/jam = new /datum/artifact_spell_profile("sigil", 'icons/effects/particles/special_particles.dmi', "8x8grid", "#D8755F", 10),
		/datum/artifact_effect/magnet/draw = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "purple_lightning", "#C79EFF", 8),
		/datum/artifact_effect/magnet/disarm = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "lightning3", "#FFE49A", 7),
		/datum/artifact_effect/magnet/fetch = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "chain", "#9FF6DF", 8),
		/datum/artifact_effect/sweet/comfort = new /datum/artifact_spell_profile("rise", 'icons/effects/particles/particle.dmi', "petals1", "#FFD18E", 10),
		/datum/artifact_effect/fire/hearth_keeper = new /datum/artifact_spell_profile("hearth", 'icons/effects/particles/special_particles.dmi', "32x32circle", "#FFAD65", 9),
		/datum/artifact_effect/sweet/tipsy_flask = new /datum/artifact_spell_profile("bubbles", 'icons/effects/particles/special_particles.dmi', "bubble", "#FFC15E", 8),
		/datum/artifact_effect/sound/hush_bell = new /datum/artifact_spell_profile("hush", 'icons/effects/particles/special_particles.dmi', "32x32ring", "#C9CBFF", 6),
		/datum/artifact_effect/sweet/rush = new /datum/artifact_spell_profile("burst", 'icons/effects/particles/special_particles.dmi', "starlarge", "#FF986D", 7),
		/datum/artifact_effect/sweet/distract = new /datum/artifact_spell_profile("sigil", 'icons/effects/particles/particle.dmi', "spiral", "#F2B1FF", 10),
		/datum/artifact_effect/code/echo_anchor = new /datum/artifact_spell_profile("echo", ARTIFACT_SEQUENCE_ICON, "anchor_return", null, 6),
		/datum/artifact_effect/code/suppress = new /datum/artifact_spell_profile("suppression", 'icons/effects/effects.dmi', "purplecrack", "#E0DCFF", 8),
		/datum/artifact_effect/code/relocate = new /datum/artifact_spell_profile("shift", 'icons/effects/96x96.dmi', "void_blink_in", "#B2BEF8", 9),
		/datum/artifact_effect/code/replay = new /datum/artifact_spell_profile("rise", 'icons/effects/effects.dmi', "ion_trails", "#D3B4FF", 8),
		/datum/artifact_effect/mirror/copy = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "medbeam", "#E7F3FF", 8),
		/datum/artifact_effect/mirror/crack = new /datum/artifact_spell_profile("sigil", 'icons/effects/effects.dmi', "blueshatter", "#B2CAFF", 9),
		/datum/artifact_effect/blast/micro = new /datum/artifact_spell_profile("burst", 'icons/effects/96x96.dmi', "explosionfast", "#FFD39F", 8),
		/datum/artifact_effect/blast/shards = new /datum/artifact_spell_profile("burst", 'icons/effects/effects.dmi', "greenshatter2", "#C7ECFF", 8),
		/datum/artifact_effect/blast/wave = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "wave4", "#B2DEFF", 8),
		/datum/artifact_effect/music/chorus = new /datum/artifact_spell_profile("blessing", 'icons/effects/effects.dmi', "barriershimmer", "#87C4FF", 10),
		/datum/artifact_effect/music/lullaby = new /datum/artifact_spell_profile("rise", 'icons/effects/music-note.dmi', "music_note", "#A8C8FF", 12),
		/datum/artifact_effect/bone/servant = new /datum/artifact_spell_profile("summon", 'icons/obj/rune.dmi', "summon", "#D4C0AA", 12),
		/datum/artifact_effect/absurd/echo = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "wave2", "#FFCDF4", 8),
		/datum/artifact_effect/absurd/duck = new /datum/artifact_spell_profile("feathers", 'icons/roguetown/items/natural.dmi', "feather", "#FFF6D8", 10),
		/datum/artifact_effect/absurd/chaos = new /datum/artifact_spell_profile("confetti", 'icons/effects/particles/generic_particles.dmi', "square", "#FFD26B", 10),
		/datum/artifact_effect/absurd/court = new /datum/artifact_spell_profile("rise", 'icons/obj/items_and_weapons.dmi', "toyhammer", "#FFC78C", 10),
		/datum/artifact_effect/water/mend = new /datum/artifact_spell_profile("rise", 'icons/effects/miracle-healing.dmi', "heal_pantheon", "#A4F7EC", 9),
		/datum/artifact_effect/light/lantern = new /datum/artifact_spell_profile("ward", ARTIFACT_VFX_ICON, "lantern", "#FFD49B", 9),
		/datum/artifact_effect/charge/heal = new /datum/artifact_spell_profile("point", 'icons/effects/miracle-healing.dmi', "heal_psycross", "#9FFFAB", 8),
		/datum/artifact_effect/charge/cleanse = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "purplesparkles", "#E7E2FF", 9),
		/datum/artifact_effect/charge/shield = new /datum/artifact_spell_profile("ward", 'icons/effects/effects.dmi', "m_shield", "#FFE497", 8),
		/datum/artifact_effect/charge/stamina = new /datum/artifact_spell_profile("rise", 'icons/effects/particles/generic_particles.dmi', "up_arrow", "#F8CB63", 8),
		/datum/artifact_effect/charge/mana = new /datum/artifact_spell_profile("rise", 'icons/effects/spell_cast.dmi', "particle_up", "#9FAEFF", 8),
		/datum/artifact_effect/charge/evade = new /datum/artifact_spell_profile("shift", 'icons/effects/effects.dmi', "phaseout", "#C3E4FF", 7),
		/datum/artifact_effect/story = new /datum/artifact_spell_profile("rise", 'icons/effects/effects.dmi', "paper_scatter", "#FFE7A9", 10),
		/datum/artifact_effect/code/swap_position = new /datum/artifact_spell_profile("swap", 'icons/effects/effects.dmi', "phasein", "#BB90FF", 9),
		/datum/artifact_effect/code/pocket_stash = new /datum/artifact_spell_profile("pull", 'icons/effects/particles/special_particles.dmi', "tpbeam", "#96F6DB", 9),
		/datum/artifact_effect/erp/tether = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "n_beam", "#F7AAE9", 8),
		/datum/artifact_effect/erp/clasp = new /datum/artifact_spell_profile("point", ARTIFACT_VFX_ICON, "activation_sparks", "#FFAADD", 7),
		/datum/artifact_effect/erp/empathic_link = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "sendbeam", "#DBADFF", 9),
		"ward_low" = new /datum/artifact_spell_profile("ward", ARTIFACT_SEQUENCE_ICON, "ward_low", null, 6),
		"ward_expire" = new /datum/artifact_spell_profile("point", ARTIFACT_SEQUENCE_ICON, "ward_expire", null, 6),
		"ward_hit" = new /datum/artifact_spell_profile("point", ARTIFACT_SEQUENCE_ICON, "ward_absorb", null, 4),
		"ward_break" = new /datum/artifact_spell_profile("point", ARTIFACT_SEQUENCE_ICON, "ward_break", null, 6),
		"cone_hit" = new /datum/artifact_spell_profile("point", ARTIFACT_SEQUENCE_ICON, "cone_hit", null, 5),
		"echo_marker" = new /datum/artifact_spell_profile("ward", ARTIFACT_SEQUENCE_ICON, "anchor_open", null, 12, TRUE),
		"echo_fade" = new /datum/artifact_spell_profile("point", ARTIFACT_SEQUENCE_ICON, "anchor_fade", null, 6, TRUE),
		"echo_depart" = new /datum/artifact_spell_profile("point", ARTIFACT_SEQUENCE_ICON, "anchor_depart", null, 5),
	)
	return profiles[visual_type]

/datum/component/artifact/proc/remember_spell_reader(mob/observer)
	var/datum/identity = observer.mind || observer
	if(QDELETED(identity))
		return
	for(var/datum/weakref/reader_ref as anything in recognized_readers)
		if(!reader_ref.resolve())
			LAZYREMOVE(recognized_readers, reader_ref)
	LAZYOR(recognized_readers, WEAKREF(identity))

/datum/component/artifact/proc/spell_visual_is_public(owner_only)
	var/mode = settings["spell_visibility"]
	return !owner_only && (mode == ARTIFACT_SPELL_ALWAYS_VISIBLE || (mode != ARTIFACT_SPELL_ALWAYS_HIDDEN && identified))

/datum/component/artifact/proc/can_see_spell_visual(mob/observer, owner_only)
	if(!observer?.client || settings["spell_visibility"] == ARTIFACT_SPELL_ALWAYS_HIDDEN)
		return FALSE
	if(owner_only)
		return observer == wearer
	if(spell_visual_is_public(owner_only))
		return TRUE
	var/datum/identity = observer.mind || observer
	if(identity.weak_reference && (identity.weak_reference in recognized_readers))
		return TRUE
	if(!isliving(observer))
		return FALSE
	var/datum/action/cooldown/spell/undirected/artifact_appraise/assessment = locate() in observer.actions
	return (assessment?.owner == observer && assessment.appraise_flags) || artifact_insight_skill(observer) >= 3

/// Each pulse owns its timer and audience. Hidden casts never mount a public appearance.
/datum/artifact_effect/proc/spawn_spell_fx(list/rendered, datum/artifact_spell_profile/profile, atom/anchor, mob/living/partner, color_override, lifetime, turf/travel_from, delay = 0, rise = 0, expansion = 0, pixel_x_offset = 0, pixel_y_offset = 0, matrix/geometry, opacity = 205)
	if(QDELETED(anchor) || !get_turf(anchor) || QDELETED(holder) || !holder.wearer || holder.settings["spell_visibility"] == ARTIFACT_SPELL_ALWAYS_HIDDEN)
		return
	var/private_cast = pool_flag == ARTIFACT_POOL_ERP
	var/mob/living/caster = holder.wearer
	if(private_cast && !artifact_erp_allowed(caster, partner || caster))
		return
	var/publicly = !private_cast && holder.spell_visual_is_public(profile.owner_only)
	var/list/audience
	if(!publicly)
		for(var/mob/observer in viewers(7, anchor))
			if(observer.see_invisible < anchor.invisibility || (private_cast && observer != caster && observer != partner))
				continue
			if(holder.can_see_spell_visual(observer, profile.owner_only))
				LAZYADD(audience, observer.client)
		if(!length(audience))
			return

	var/duration = lifetime || profile.lifetime
	var/tint = color_override || profile.tint
	var/mutable_appearance/display = artifact_visual_appearance(profile.icon_file, profile.icon_state, anchor, opacity, tint, ABOVE_ALL_MOB_LAYER)
	if(geometry)
		display.transform = geometry
	var/end_x = display.pixel_x + pixel_x_offset
	var/end_y = display.pixel_y + pixel_y_offset
	display.pixel_x = end_x
	display.pixel_y = end_y
	if(travel_from)
		display.dir = get_dir(travel_from, anchor) || display.dir
		display.pixel_x += (travel_from.x - anchor.x) * world.icon_size
		display.pixel_y += (travel_from.y - anchor.y) * world.icon_size
	// Start finite DMI states on reveal so distant tiles don't skip their first frames.
	var/sequence = profile.icon_file == ARTIFACT_SEQUENCE_ICON || profile.icon_file == ARTIFACT_RESONANCE_ICON
	if(delay)
		display.alpha = 0
		if(sequence)
			display.icon_state = ""
	// A negative expansion starts at full size and contracts into the anchor.
	var/matrix/end_transform
	if(expansion)
		end_transform = matrix(display.transform).Scale(expansion > 0 ? expansion : 0.25)
		display.transform = matrix(display.transform).Scale(expansion > 0 ? 0.25 : -expansion)

	var/datum/artifact_visual_pulse/pulse = new(anchor, delay + duration, holder, use_world_time = !!lifetime)
	// Consent changes may unequip an effect while its artifact stays equipped.
	if(private_cast)
		track_temporary_visual(pulse)
	rendered += WEAKREF(pulse)
	var/datum/glyph
	if(publicly)
		glyph = pulse.mount_public(display)
	else
		var/image/private_glyph = image(loc = anchor)
		private_glyph.appearance = display
		pulse.show_private(private_glyph, audience)
		glyph = private_glyph
	if(!glyph)
		qdel(pulse)
		return
	if(holder.spell_anchors && !private_cast && !profile.owner_only)
		holder.spell_anchors |= anchor
	if(sequence)
		if(delay)
			animate(glyph, alpha = 0, time = delay)
			animate(icon_state = profile.icon_state, alpha = opacity, time = 0)
		return
	if(lifetime && !delay && !expansion && !travel_from && !rise)
		return
	animate(glyph, alpha = display.alpha, time = delay)
	if(delay)
		animate(alpha = opacity, time = 0)
	if(expansion)
		animate(transform = end_transform, pixel_x = end_x, pixel_y = end_y, alpha = 0, time = duration)
	else if(travel_from || rise)
		animate(pixel_x = end_x, pixel_y = end_y + rise, time = max(1, duration - 2))
		animate(alpha = 0, time = 2)
	else if(!lifetime)
		animate(alpha = 0, time = duration)

/// Returns weak handles so sustained conditions may remove their glyphs early.
/datum/artifact_effect/proc/play_spell_visual(visual_type, atom/origin, atom/target, color_override = null, radius = 1, lifetime, mob/living/partner, count = 1)
	var/datum/artifact_spell_profile/profile = artifact_spell_visual_profile(visual_type)
	return render_spell_visual(profile, origin, target, color_override, radius, lifetime, partner, count)

/datum/artifact_effect/proc/render_spell_visual(datum/artifact_spell_profile/profile, atom/origin, atom/target, color_override, radius = 1, lifetime, mob/living/partner, count = 1, list/recipients)
	if(!profile || QDELETED(holder) || !holder.wearer || holder.settings["spell_visibility"] == ARTIFACT_SPELL_ALWAYS_HIDDEN)
		return null
	var/turf/from = get_turf(origin)
	var/turf/center = get_turf(target) || from
	if(!center)
		return null
	var/atom/anchor = QDELETED(target) ? center : target
	if(from?.z != center.z)
		from = center
	var/list/rendered = list()
	var/tint = color_override || profile.tint
	var/extent = clamp(radius || 1, 1, 5)
	// These casts already represent the caster on the ground. Manual accents remain opt-in.
	if(holder.spell_anchors && (profile.shape == "cone" || profile.shape == "echo" || profile.owner_only))
		holder.spell_anchors |= holder.wearer
	switch(profile.shape)
		if("darts")
			var/static/datum/artifact_spell_profile/impact = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "impact_laser_purple", "#D3B8FF", 4)
			for(var/index in 1 to clamp(count, 1, 8))
				var/delay = (index - 1) * 2
				spawn_spell_fx(rendered, profile, center, partner, tint, travel_from = from, delay = delay, pixel_y_offset = (index % 3 - 1) * 3)
				spawn_spell_fx(rendered, impact, center, partner, tint, delay = delay + profile.lifetime - 2)
		if("cone")
			var/datum/artifact_spell_profile/scorch = artifact_spell_visual_profile("cone_hit")
			for(var/atom/impact as anything in recipients)
				var/delay = max(0, get_dist(from, impact) - 1)
				if(isturf(impact))
					spawn_spell_fx(rendered, profile, impact, partner, tint, delay = delay, opacity = 195)
				else
					spawn_spell_fx(rendered, scorch, impact, partner, null, delay = delay + 1)
		if("echo")
			if(from != center)
				spawn_spell_fx(rendered, artifact_spell_visual_profile("echo_depart"), from, partner, tint)
			spawn_spell_fx(rendered, profile, center, partner, tint, delay = 1)
		if("hearth")
			var/static/datum/artifact_spell_profile/warmth = new /datum/artifact_spell_profile("rise", 'icons/effects/particles/particle.dmi', "curl", "#FFDB8B", 9)
			spawn_spell_fx(rendered, warmth, from, partner, null, rise = 15)
			spawn_spell_fx(rendered, profile, center, partner, tint, travel_from = from, expansion = 2 * extent + 1, opacity = 92)
		if("bubbles")
			var/sobering = anchor == holder.wearer
			for(var/index in 1 to 3)
				spawn_spell_fx(rendered, profile, anchor, partner, sobering ? "#9DE5FF" : tint, delay = index - 1, rise = sobering ? -16 : 16, pixel_x_offset = (index - 2) * 6, pixel_y_offset = sobering ? 10 : -6)
		if("hush")
			spawn_spell_fx(rendered, profile, anchor, partner, tint, expansion = -1.6, pixel_y_offset = 5)
			spawn_spell_fx(rendered, profile, anchor, partner, tint, expansion = -1.2, pixel_y_offset = 5, delay = 2)
		if("shift", "swap")
			spawn_spell_fx(rendered, profile, from, partner, tint)
			if(center != from)
				spawn_spell_fx(rendered, profile, center, partner, tint, delay = 2)
			if(profile.shape == "swap" && center != from)
				var/static/datum/artifact_spell_profile/trace = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "purple_lightning", "#BB90FF", 7)
				draw_spell_beam(rendered, trace, from, center, partner, tint)
		if("beam")
			draw_spell_beam(rendered, profile, from, center, partner, tint)
		if("projectile")
			spawn_spell_fx(rendered, profile, center, partner, tint, travel_from = from)
		if("pull")
			var/static/datum/artifact_spell_profile/portal = new /datum/artifact_spell_profile("point", ARTIFACT_VFX_ICON, "activation_eclipse", "#A3FFDE", 9)
			spawn_spell_fx(rendered, portal, from, partner, tint)
			if(center != from)
				spawn_spell_fx(rendered, profile, from, partner, tint, travel_from = center)
		if("ring", "blessing", "suppression")
			var/ring_extent = profile.shape == "suppression" ? 2 : 2 * extent + 1
			spawn_spell_fx(rendered, profile, center, partner, tint, expansion = ring_extent)
			if(profile.shape == "blessing")
				var/static/datum/artifact_spell_profile/column = new /datum/artifact_spell_profile("rise", 'icons/effects/spell_cast.dmi', "particle_up", "#EDDC83", 8)
				for(var/atom/recipient as anything in recipients)
					spawn_spell_fx(rendered, column, recipient, partner, tint, rise = 12)
			else if(profile.shape == "suppression")
				var/static/datum/artifact_spell_profile/fracture = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "purplecrack", "#CFEEFF", 8)
				spawn_spell_fx(rendered, fracture, anchor, partner, tint, delay = 2)
		if("zone")
			draw_spell_zone(rendered, profile, center, partner, tint, extent, lifetime)
		if("burst", "confetti", "feathers")
			draw_spell_burst(rendered, profile, center, partner, tint, profile.shape)
		if("summon")
			var/static/datum/artifact_spell_profile/dust = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "paperwiz_poof", "#D8CAAF", 8)
			spawn_spell_fx(rendered, profile, center, partner, tint)
			spawn_spell_fx(rendered, dust, center, partner, null, delay = 2, rise = 8)
		if("rise")
			spawn_spell_fx(rendered, profile, anchor, partner, tint, rise = 16)
		if("sigil")
			spawn_spell_fx(rendered, profile, anchor, partner, tint, pixel_y_offset = 9)
		if("ward")
			spawn_spell_fx(rendered, profile, anchor, partner, tint, lifetime, opacity = profile.owner_only ? 170 : 142)
		else
			spawn_spell_fx(rendered, profile, anchor, partner, tint, lifetime)
	return rendered

/datum/artifact_effect/proc/draw_spell_beam(list/rendered, datum/artifact_spell_profile/profile, turf/from, turf/destination, mob/living/partner, tint)
	if(!from || from == destination)
		spawn_spell_fx(rendered, profile, destination, partner, tint)
		return
	var/dx = destination.x - from.x
	var/dy = destination.y - from.y
	var/matrix/geometry = matrix()
	// Beam sprites run north to south. Rotate the stretched segment towards the target.
	geometry.Scale(0.7, sqrt(dx ** 2 + dy ** 2) / 2)
	geometry.Turn(delta_to_angle(dx, dy))
	var/pixel_x_offset = dx * world.icon_size / 4
	var/pixel_y_offset = dy * world.icon_size / 4
	spawn_spell_fx(rendered, profile, from, partner, tint, pixel_x_offset = pixel_x_offset, pixel_y_offset = pixel_y_offset, geometry = geometry)
	spawn_spell_fx(rendered, profile, destination, partner, tint, pixel_x_offset = -pixel_x_offset, pixel_y_offset = -pixel_y_offset, geometry = geometry)

/datum/artifact_effect/proc/draw_spell_zone(list/rendered, datum/artifact_spell_profile/profile, turf/center, mob/living/partner, tint, radius, lifetime)
	var/list/clear_tiles = view(radius, center)
	var/list/covered_tiles = list(center)
	for(var/direction in GLOB.alldirs)
		for(var/distance in list(ceil(radius / 2), radius))
			var/turf/tile = get_ranged_target_turf(center, direction, distance)
			if(tile && !tile.density && (tile in clear_tiles))
				covered_tiles |= tile
	for(var/turf/tile as anything in covered_tiles)
		spawn_spell_fx(rendered, profile, tile, partner, tint, lifetime, delay = lifetime ? 0 : get_dist(tile, center), opacity = 138)

/datum/artifact_effect/proc/draw_spell_burst(list/rendered, datum/artifact_spell_profile/profile, turf/center, mob/living/partner, tint, shape)
	var/static/datum/artifact_spell_profile/fragments = new /datum/artifact_spell_profile("point", 'icons/effects/particles/generic_particles.dmi', "glass", "#FFFFFF", 6)
	spawn_spell_fx(rendered, profile, center, partner, tint)
	var/part_index = 0
	var/static/list/confetti_colors = list("#F278BD", "#7DEBF4", "#FFD977", "#BCAAFF")
	for(var/direction in GLOB.alldirs)
		var/turf/edge = get_step(center, direction)
		if(edge && !edge.density)
			part_index++
			var/particle_tint = shape == "confetti" ? confetti_colors[(part_index - 1) % length(confetti_colors) + 1] : tint
			spawn_spell_fx(rendered, shape == "burst" ? fragments : profile, edge, partner, particle_tint, travel_from = center, delay = 1, rise = 4)

/proc/clear_artifact_spell_visuals(list/datum/weakref/pulse_refs)
	for(var/datum/weakref/pulse_ref as anything in pulse_refs)
		var/datum/artifact_visual_pulse/pulse = pulse_ref.resolve()
		if(pulse)
			qdel(pulse)

#undef ARTIFACT_INLAY_ICON
#undef ARTIFACT_AWAKENING_ICON
#undef ARTIFACT_SEQUENCE_ICON

/// Immutable presentation data. Pairs never grant effects or change their order.
/datum/artifact_resonance
	var/datum/artifact_effect/first
	var/datum/artifact_effect/second
	var/datum/artifact_spell_profile/profile
	var/color
	var/title_ru
	var/title_en
	var/line_ru
	var/line_en

/datum/artifact_resonance/New(left, right, icon_state, accent, russian_title, english_title, russian_line, english_line)
	first = left
	second = right
	color = accent
	title_ru = russian_title
	title_en = english_title
	line_ru = russian_line
	line_en = english_line
	profile = new("point", ARTIFACT_RESONANCE_ICON, icon_state, null, 8)

/datum/artifact_resonance/proc/title(mob/reader)
	return artifact_localize(reader, title_ru, title_en)

/datum/artifact_resonance/proc/line(mob/reader, list/options)
	var/custom = options && options["resonance"] != "auto"
	var/ru = custom ? options["resonance_ru"] : null
	var/en = custom ? options["resonance_en"] : null
	return artifact_localize(reader, ru || line_ru, en || line_en)

/datum/artifact_resonance/proc/matches(list/paths)
	return (first in paths) && (second in paths)

/// Stable ids are saved in JSON. Declaration order breaks ties in automatic mode.
/proc/artifact_resonances()
	var/static/list/pairs = list(
		"rime" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/shield, /datum/artifact_effect/ice/armor, "frost", "#9DE7FA",
			"Иней на стекле", "Frostglass",
			"По краю щита распускаются ледяные листья.", "Frost unfurls like leaves along the rim of your shield."),
		"sunvault" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/shield, /datum/artifact_effect/arcane/bless, "dawn", "#FFDB83",
			"Солнечный свод", "Sunvault",
			"Свет проходит сквозь щит и ложится золотом на ладони.", "Light spills through your shield, gilding your palms."),
		"deep_sky" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/shield, /datum/artifact_effect/charge/mana, "stars", "#B1BBFF",
			"Звёздный свод", "A Sky of Stars",
			"В дымке щита одна за другой загораются звёзды.", "One by one, stars kindle in the mist of your shield."),
		"twins" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/shield, /datum/artifact_effect/charge/shield, "wave", "#79E2EB",
			"Двойная волна", "Twin Tides",
			"Вторая волна догоняет первую и смыкается над ней.", "A second wave catches the first and folds over it."),
		"amber" = new /datum/artifact_resonance(/datum/artifact_effect/charge/heal, /datum/artifact_effect/charge/shield, "amber", "#FFDB83",
			"Янтарный оберег", "Amber Ward",
			"На месте затянувшихся ран проступает янтарная вязь.", "Amber tracery forms over your closing wounds."),
		"first_rain" = new /datum/artifact_resonance(/datum/artifact_effect/charge/heal, /datum/artifact_effect/charge/cleanse, "spring", "#ADDF84",
			"Первый дождь", "First Rain",
			"С последней каплей уходит тяжесть в теле.", "The last drop takes the heaviness with it."),
		"second_wind" = new /datum/artifact_resonance(/datum/artifact_effect/charge/mana, /datum/artifact_effect/charge/stamina, "wind", "#9CE2CC",
			"Второе дыхание", "Second Wind",
			"На вдохе возвращается сила, на выдохе дрожит эфир.", "Strength returns as you breathe in. On the exhale, the air hums with magic."),
		"well" = new /datum/artifact_resonance(/datum/artifact_effect/water/mend, /datum/artifact_effect/water/wash, "well", "#79E2EB",
			"Чистый ключ", "Wellspring",
			"Вода смывает следы порчи и стягивает края ран.", "Clear water washes away the affliction and knits the wounds shut."),
		"brook" = new /datum/artifact_resonance(/datum/artifact_effect/water/mend, /datum/artifact_effect/plant/grove, "brook", "#ADDF84",
			"Цветущий ручей", "Brook in Bloom",
			"Там, куда падают капли, пробиваются первые побеги.", "The first shoots emerge wherever the droplets fall."),
		"dew" = new /datum/artifact_resonance(/datum/artifact_effect/light/diagnose, /datum/artifact_effect/water/mend, "dew", "#FFDB83",
			"Утренняя роса", "Morning Dew",
			"Свет находит раны, и по ним стекают капли росы.", "Light finds the wounds and dew beads along their edges."),
		"omen" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/missile, /datum/artifact_effect/arcane/hex, "rift", "#DAABFF",
			"Дурная звезда", "Ill Star",
			"За последним снарядом тянется тёмная нить сглаза.", "A dark thread of ill fortune trails the last dart."),
		"crystal" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/missile, /datum/artifact_effect/mirror/crack, "crystal", "#B1BBFF",
			"Осколки неба", "Shattered Sky",
			"На миг каждый осколок отражает целое созвездие.", "For an instant, each shard mirrors an entire constellation."),
		"eclipse" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/hex, /datum/artifact_effect/dark/dim, "eclipse", "#DAABFF",
			"Затмение", "Eclipse",
			"Тень смыкается вокруг метки сглаза.", "Shadows close around the mark of the hex."),
		"last_note" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/counterspell, /datum/artifact_effect/sound/hush_bell, "music", "#FFC5E5",
			"Последняя нота", "Last Note",
			"Звон обрывается на полутоне, и следом стихает магия.", "The bell cuts off mid-note. The magic falls silent with it."),
		"march" = new /datum/artifact_resonance(/datum/artifact_effect/music/chorus, /datum/artifact_effect/sound/rally, "march", "#FFC5E5",
			"Походная песня", "Marching Song",
			"Хор подхватывает звон, и шаги сливаются в один ритм.", "The chorus takes up the chime and every step falls into time."),
		"canticle" = new /datum/artifact_resonance(/datum/artifact_effect/music/chorus, /datum/artifact_effect/arcane/bless, "canticle", "#FFC5E5",
			"Песнь рассвета", "Dawn Canticle",
			"В голосах хора звенит первый луч рассвета.", "The first light of dawn rings in the voices of the choir."),
		"feather" = new /datum/artifact_resonance(/datum/artifact_effect/wind/dash, /datum/artifact_effect/charge/evade, "feather", "#9CE2CC",
			"Перо на ветру", "Feather on the Wind",
			"Ветер уносит последний след вашего шага.", "The wind sweeps away the last trace of your step."),
		"mist" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/misty_step, /datum/artifact_effect/ice/armor, "mist", "#9DE7FA",
			"Серебряный след", "Silver Trail",
			"На краях доспеха туман застывает серебряным инеем.", "Mist freezes to silver frost along the edges of your armor."),
		"forge" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/burning_hands, /datum/artifact_effect/blast/wave, "embers", "#FFB174",
			"Горн бури", "Stormforge",
			"Вслед за жаром по земле прокатывается гул.", "A low rumble rolls across the ground in the wake of the heat."),
		"solstice" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/burning_hands, /datum/artifact_effect/ice/armor, "solstice", "#FFB174",
			"Солнцеворот", "Solstice",
			"По льду пробегает отблеск пламени.", "Firelight races across the ice."),
		"hearth" = new /datum/artifact_resonance(/datum/artifact_effect/fire/hearth_keeper, /datum/artifact_effect/sweet/comfort, "hearth", "#FFB174",
			"Домашний очаг", "Hearth and Home",
			"От очага тянет тёплым хлебом и мёдом.", "The hearth carries the scent of warm bread and honey."),
		"current" = new /datum/artifact_resonance(/datum/artifact_effect/wind/tailwind, /datum/artifact_effect/water/mend, "current", "#79E2EB",
			"Попутное течение", "Following Tide",
			"Ветер подхватывает целительные капли.", "A breeze catches the healing droplets."),
		"leaves" = new /datum/artifact_resonance(/datum/artifact_effect/plant/grove, /datum/artifact_effect/light/lantern, "leaves", "#ADDF84",
			"Лесной фонарь", "Woodland Lantern",
			"Над молодой листвой загорается тихий свет.", "A soft light kindles above the new leaves."),
		"comet" = new /datum/artifact_resonance(/datum/artifact_effect/arcane/misty_step, /datum/artifact_effect/charge/mana, "comet", "#B1BBFF",
			"След кометы", "Comet Trail",
			"За вами в тумане меркнет звёздная дорожка.", "A trail of starlight fades in the mist behind you."),
	)
	return pairs

/proc/artifact_resonance_id(list/paths, mode)
	if(length(paths) < 2 || mode == "none")
		return null
	var/list/pairs = artifact_resonances()
	if(mode && mode != "auto")
		var/datum/artifact_resonance/chosen = pairs[mode]
		return chosen?.matches(paths) ? mode : null
	for(var/id in pairs)
		var/datum/artifact_resonance/candidate = pairs[id]
		if(candidate.matches(paths))
			return id
	return null

/proc/artifact_matching_resonance(list/paths, mode)
	var/id = artifact_resonance_id(paths, mode)
	if(id)
		var/list/pairs = artifact_resonances()
		return pairs[id]

#undef ARTIFACT_RESONANCE_ICON
