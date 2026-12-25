// Bad-Drakian-RW 2cee366f and Ochre Valley. See icons/mob/taur/README.md for artwork credits.
/obj/item/bodypart/taur
	var/taur_clothing_category
	var/taur_clothing_icon = 'modular_rmh/icons/mob/taur/taur_clothing.dmi'
	var/has_barding_tassets = TRUE
	var/can_drape_garments = TRUE
	var/obj/item/natural/saddle/fitted_saddle
	var/obj/item/caparison/applied_caparison
	/// Optional anatomical layers use the matching silhouette only on compatible bodies.
	var/uses_taur_genital_sprites = TRUE
	var/ovipositor_sprite
	var/tasset1_color
	var/tasset2_color

/obj/item/bodypart/taur/biglegs
	uses_taur_genital_sprites = FALSE
	can_drape_garments = FALSE
	name = "Digitigrade Big Legs"
	icon = 'modular_rmh/icons/mob/taur/big_legs.dmi'
	taur_icon_state = "biglegs_s"
	taur_markings_state = "biglegs_norm"
	has_taur_color = TRUE

/obj/item/bodypart/taur/biglegsstanced
	uses_taur_genital_sprites = FALSE
	can_drape_garments = FALSE
	name = "Digitigrade Big Legs, Stanced"
	icon = 'modular_rmh/icons/mob/taur/big_legs.dmi'
	taur_icon_state = "biglegsstanced_s"
	taur_markings_state = "biglegs_stanced"
	has_taur_color = TRUE

/obj/item/bodypart/taur/canine
	taur_clothing_category = "m"

/obj/item/bodypart/taur/venard
	taur_clothing_category = "m"

/obj/item/bodypart/taur/drake
	taur_clothing_category = "r"

/obj/item/bodypart/taur/noodle
	taur_clothing_category = "r"

/obj/item/bodypart/taur/horse
	taur_clothing_category = "s"
	has_barding_tassets = FALSE

/obj/item/bodypart/taur/deer
	taur_clothing_category = "d"

/obj/item/bodypart/taur/goat
	can_drape_garments = FALSE

/obj/item/bodypart/taur/bunny
	name = "Bunny Taur Body"
	taur_icon_state = "bunny_s"
	taur_markings_state = "bunny_markings"
	taur_clothing_category = "bigbunny"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/bunny_taur_clothing.dmi'
	has_taur_color = TRUE
	bellyride_quadruped = TRUE
	icon = 'modular_rmh/icons/mob/taur/taurs.dmi'

/obj/item/bodypart/taur/kitsune
	taur_clothing_category = "m"

/obj/item/bodypart/taur/feline
	taur_clothing_category = "m"

/obj/item/bodypart/taur/snep
	taur_clothing_category = "m"

/obj/item/bodypart/taur/spider/weaver
	name = "Weaver Spider Body"
	icon = 'modular_rmh/icons/mob/taur/weaver_spider.dmi'
	taur_icon_state = "weaver_s"
	taur_markings_state = "weaver_markings"
	taur_tertiary_state = "weaver_bands"
	clip_mask_icon = 'modular_rmh/icons/mob/taur/weaver_spider.dmi'
	clip_mask_state = "weaver_clip_mask"
	color_blend_mode = ICON_MULTIPLY
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/sloog
	taur_clothing_category = "r"

/obj/item/bodypart/taur/equine
	name = "Horse Body"
	icon = 'modular_rmh/icons/mob/taur/horse_taur.dmi'
	taur_icon_state = "Horse_S"
	taur_markings_state = "Horse_Markings_2nd"
	taur_tertiary_state = "Markings_3rd"
	has_taur_color = TRUE
	color_blend_mode = ICON_MULTIPLY
	taur_clothing_category = "h"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/horse_clothing.dmi'
	clip_mask_icon = 'modular_rmh/icons/mob/taur/taurs.dmi'
	clip_mask_state = "clip_mask_saiga"
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/cow
	name = "Cow Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "cow_s"
	has_taur_color = TRUE
	taur_clothing_category = "cow"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/lizard
	name = "Lizard Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "lizard_s"
	has_taur_color = TRUE
	taur_markings_state = "lizard_markings"
	taur_clothing_category = "lizard"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/tent
	uses_taur_genital_sprites = FALSE
	name = "Tentacle Body Alt"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "tent_s"
	has_taur_color = TRUE

/obj/item/bodypart/taur/slug
	uses_taur_genital_sprites = FALSE
	name = "Slug Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "slug_s"
	has_taur_color = TRUE
	taur_clothing_category = "slug"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'

/obj/item/bodypart/taur/wolf
	name = "Wolf Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "wolf_s"
	has_taur_color = TRUE
	taur_markings_state = "wolf_markings"
	taur_tertiary_state = "wolf_markings_2"
	taur_clothing_category = "m"
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/alraune
	uses_taur_genital_sprites = FALSE
	name = "Alraune Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "alraune_s"
	has_taur_color = TRUE
	taur_markings_state = "alraune_markings"

/obj/item/bodypart/taur/frog
	name = "Frog Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "frog_s"
	has_taur_color = TRUE
	taur_clothing_category = "frog"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/fatwolf
	name = "Fat wolf Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "fatwolf_s"
	has_taur_color = TRUE
	taur_markings_state = "fatwolf_markings"
	taur_clothing_category = "m"
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/fatfeline
	name = "Fat feline Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "fatfeline_s"
	has_taur_color = TRUE
	taur_markings_state = "fatfeline_markings"
	taur_tertiary_state = "fatfeline_markings_2"
	taur_clothing_category = "m"
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/altnagatailmaw
	uses_taur_genital_sprites = FALSE
	name = "Alt Naga Tailmaw Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "altnagatailmaw_s"
	has_taur_color = TRUE
	taur_markings_state = "altnagatailmaw_markings"
	taur_tertiary_state = "altnagatailmaw_eyes"
	taur_clothing_category = "altnaga"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'

/obj/item/bodypart/taur/fatnaga
	uses_taur_genital_sprites = FALSE
	name = "Fat Naga Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "fatnaga_s"
	has_taur_color = TRUE
	taur_markings_state = "fatnaga_markings"
	taur_clothing_category = "fatnaga"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'

/obj/item/bodypart/taur/mammoth
	name = "Mammoth Body"
	icon = 'modular_rmh/icons/mob/taur/ochre_taurs.dmi'
	taur_icon_state = "mammoth_s"
	has_taur_color = TRUE
	taur_clothing_category = "mammoth"
	taur_clothing_icon = 'modular_rmh/icons/mob/taur/ochre_taur_clothing.dmi'
	bellyride_quadruped = TRUE

/obj/item/bodypart/taur/satyr
	uses_taur_genital_sprites = FALSE
	name = "Satyr Legs"
	icon = 'modular_rmh/icons/mob/taur/ochre_satyr.dmi'
	taur_icon_state = "satyr_s"
	has_taur_color = TRUE
	can_drape_garments = FALSE

/obj/item/bodypart/taur/spider/weaver/get_limb_icon(dropped, hideaux = FALSE)
	. = ..()
	if(dropped)
		return

	// Only the north-facing central shell is in these states. Draw it over
	// clothing, sleeves, and long hair; keep hands and held items visible.
	var/list/shell_states = list("weaver_front_s", "weaver_front_markings", "weaver_front_bands")
	var/list/shell_colors = list(taur_color, taur_markings, taur_tertiary)
	for(var/i in 1 to length(shell_states))
		var/icon/shell_icon = icon(icon, shell_states[i])
		shell_icon.Blend(shell_colors[i], color_blend_mode)
		var/image/shell = image(shell_icon)
		shell.layer = -HAIREXTRA_LAYER + 0.1
		shell.pixel_x = offset_x
		. += shell

/obj/item/bodypart/taur/equine/get_limb_icon(dropped, hideaux = FALSE)
	. = ..()
	// Only the authored South strip sits behind the normal genital layer.
	// All other directions in this state are transparent.
	var/icon/front_below_icon = icon(icon, "Horse_front_bellow", dropped ? SOUTH : 0)
	front_below_icon.Blend(taur_color, color_blend_mode)
	var/image/front_below = image(front_below_icon)
	front_below.pixel_x = offset_x
	front_below.layer = -(BODY_BEHIND_LAYER + 0.1)
	. += front_below
	for(var/marking_name in markings)
		var/datum/body_marking/horse/mark = GLOB.body_markings[marking_name]
		if(!istype(mark))
			continue
		var/icon/pattern = icon(mark.icon, mark.icon_state, dropped ? SOUTH : 0)
		pattern.Blend("#[markings[marking_name]]", ICON_MULTIPLY)
		var/image/overlay = image(pattern)
		overlay.pixel_x = offset_x
		overlay.layer = -BODY_ADJ_LAYER + (mark.icon_state == "Hooves_markings" ? 0.2 : 0.1)
		. += overlay

/// The existing marking editor persists these on the left leg, as in Bad-Drakian.
/datum/body_marking/horse
	icon = 'modular_rmh/icons/mob/taur/horse_taur.dmi'
	affected_bodyparts = LEG_LEFT
	gendered = FALSE

/datum/body_marking/horse/socks
	name = "Horse Socks (HorseTaur)"
	icon_state = "Horse_Socks"
	default_color = "FFF0D4"

/datum/body_marking/horse/hooves
	name = "Horse Hooves (HorseTaur)"
	icon_state = "Hooves_markings"
	default_color = "282630"
	// These optional leg markings use their own wide sprites and color controls.

/datum/sprite_accessory/ears/horse
	name = "Horse"
	icon = 'modular_rmh/icons/mob/taur/horse_ears.dmi'
	icon_state = "horse"
	color_keys = 2
	color_key_names = list("Ears", "Inner")

/obj/item/bodypart/taur
	can_be_disabled = TRUE

/mob/living/proc/has_taur_limp()
	return usable_legs == 1 && get_taur_tail()?.bodypart_disabled == BODYPART_LIMPING

/// A taur body takes the place of both leg slots, including when attached already injured.
/obj/item/bodypart/taur/proc/usable_leg_count(disability = bodypart_disabled)
	if(disability == BODYPART_LIMPING)
		return 1
	return disability ? 0 : 2

/obj/item/bodypart/taur/set_disabled(new_disabled)
	. = ..()
	if(isnull(.) || !owner || !(src in owner.bodyparts))
		return
	var/remaining = usable_leg_count()
	owner.set_usable_legs(owner.usable_legs + remaining - usable_leg_count(.))
	if(!remaining && owner.has_buckled_mobs())
		owner.unbuckle_all_mobs(force = TRUE)

/obj/item/bodypart/taur/lamia
	uses_taur_genital_sprites = FALSE

/obj/item/bodypart/taur/lamiastriped
	uses_taur_genital_sprites = FALSE

/obj/item/bodypart/taur/fatlamia
	uses_taur_genital_sprites = FALSE

/obj/item/bodypart/taur/mermaid
	uses_taur_genital_sprites = FALSE

/obj/item/bodypart/taur/orca
	uses_taur_genital_sprites = FALSE

/obj/item/bodypart/taur/tentacle
	uses_taur_genital_sprites = FALSE

/obj/item/bodypart/taur/spider
	ovipositor_sprite = "spider"

/obj/item/bodypart/taur/centipede
	ovipositor_sprite = "ant"

/obj/item/bodypart/taur/ant
	ovipositor_sprite = "ant"

/obj/item/bodypart/taur/wasp
	ovipositor_sprite = "wasp"

/obj/item/bodypart/taur/insect
	ovipositor_sprite = "ant"

/// Draw both halves around the insect body. Other body types keep the existing RMH accessory.
/datum/sprite_accessory/genitals/penis/ovipositor/get_appearance(obj/item/organ/organ, obj/item/bodypart/bodypart, color_string)
	var/obj/item/organ/genitals/penis/part = organ
	var/mob/living/carbon/owner = part?.owner
	var/obj/item/bodypart/taur/body = owner?.get_taur_tail()
	if(!body?.ovipositor_sprite)
		return ..()
	if(part.erect_state == ERECT_STATE_NONE || !is_visible(organ, bodypart, owner))
		return null
	var/size = part.get_shown_organ_size()
	var/size_name = size <= MIN_PENIS_SIZE ? "small" : (size >= MAX_PENIS_SIZE ? "large" : "average")
	var/prefix = "taur_ovipositor_[body.ovipositor_sprite]_[size_name]"
	var/list/colors = color_string_to_list(sanitize_color_string(color_string))
	var/list/layers = list()
	for(var/suffix in list("base", "up"))
		var/mutable_appearance/part_layer = mutable_appearance('modular_rmh/icons/mob/taur/taur_ovipositors.dmi', "[prefix]_[suffix]", suffix == "up" ? -BODY_ADJ_LAYER + 0.1 : -BODY_BEHIND_LAYER)
		part_layer.pixel_x = body.offset_x
		part_layer.color = colors[1]
		layers += part_layer
	adjust_appearance_list(layers, organ, bodypart, owner)
	return layers
