// TAURS
/obj/item/bodypart/taur
	name = "taur"
	desc = ""
	icon = 'modular_rmh/icons/mob/taur/taurs.dmi'
	icon_state = ""
	attack_verb = list("hit")
	max_damage = 200
	body_zone = BODY_ZONE_TAUR
	body_part = LEGS
	body_damage_coeff = 1
	px_x = -16
	px_y = 12
	//max_stamina_damage = 50
	subtargets = list(BODY_ZONE_L_LEG, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_R_FOOT)
	grabtargets = list(BODY_ZONE_L_LEG, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_R_FOOT)
	dismember_wound = /datum/wound/dismemberment/taur
	//unlimited_bleeding = TRUE

	// Taur stuff!
	// offset_x forces the limb_icon to be shifted on x relative to the human (since these are >32x32)
	var/offset_x = -16
	// offset_y forces the limb_icon to be shifted on y relative to the human
	var/offset_y = 0
	// body_offset_y shifts the main body parts up/down when this taur is equipped
	var/body_offset_y = 0
	/// Lift for passengers carried against the torso. Riding seats have their own offsets.
	var/carry_lift = 0
	// Hoof/paw-style taur bodies use a lower-body bellyriding mount instead of the biped harness position.
	var/bellyride_quadruped = FALSE
	// taur_icon_state sets which icon to use from icons/mob/taurs.dmi to render
	// (we don't use icon_state to avoid duplicate rendering on dropped organs)
	var/taur_icon_state = "naga_s"
	var/taur_markings_state = null
	var/taur_tertiary_state = null

	// We can Blend() a color with the base greyscale color, only some tails support this
	var/has_taur_color = FALSE
	var/color_blend_mode = BLEND_ADD
	var/taur_color = null
	var/taur_markings = null
	var/taur_tertiary = null

	// Clip Masks allow you to apply a clipping filter to some other parts of human rendering to avoid anything overlapping the tail.
	// Specifically: update_inv_cloak, update_inv_shirt, update_inv_armor, and update_inv_pants.
	var/icon/clip_mask_icon = 'modular_rmh/icons/mob/taur/taurs.dmi'
	var/clip_mask_state = "taur_clip_mask_def"
	// Instantiated at runtime for speed
	var/tmp/icon/clip_mask
	/// Some digitigrade forms clip just legwear, leaving the torso intact.
	var/clip_mask_legs_state
	var/tmp/icon/clip_mask_legs

/obj/item/bodypart/taur/New()
	. = ..()

	if(clip_mask_state)
		clip_mask = icon(icon = (clip_mask_icon || icon), icon_state = clip_mask_state)
	if(clip_mask_legs_state)
		clip_mask_legs = icon(icon = (clip_mask_icon || icon), icon_state = clip_mask_legs_state)

/obj/item/bodypart/taur/get_limb_icon(dropped, hideaux = FALSE)
	var/image_dir = dropped ? SOUTH : 0
	. = list(make_taur_limb_layer(taur_icon_state, taur_color, -BODYPARTS_LAYER, image_dir))
	if(taur_markings_state)
		. += make_taur_limb_layer(taur_markings_state, taur_markings, -BODY_ADJ_LAYER, image_dir)
	if(taur_tertiary_state)
		. += make_taur_limb_layer(taur_tertiary_state, taur_tertiary, -BODY_ADJ_LAYER, image_dir)

/obj/item/bodypart/taur/proc/make_taur_limb_layer(state, tint, layer, direction)
	var/icon/layer_icon = new/icon("icon" = icon, "icon_state" = state, "dir" = direction)
	if(has_taur_color)
		layer_icon.Blend(tint, color_blend_mode)
	var/image/layer_appearance = image(layer_icon)
	layer_appearance.layer = layer
	layer_appearance.pixel_x = offset_x
	layer_appearance.pixel_y = offset_y
	return layer_appearance

/*********************************/
/* TAUR TYPES                    */
/*********************************/
GLOBAL_LIST_INIT(taur_types, subtypesof(/obj/item/bodypart/taur))

/obj/item/bodypart/taur/lamia
	name = "Lamia Tail"

	offset_x = -16
	taur_icon_state = "altnaga_s"
	taur_markings_state = "naga_tail_markings_lamian_tail" // who tf named these???

	has_taur_color = TRUE

/obj/item/bodypart/taur/lamiastriped
	name = "Striped Lamia Tail"

	offset_x = -16
	taur_icon_state = "altnaga_s"
	taur_markings_state = "naga_tail_markings_lamian_tail"
	taur_tertiary_state = "nagastriped_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/fatlamia
	name = "Fat Lamia Tail"

	offset_x = -16
	taur_icon_state = "nagafat_s"
	taur_markings_state = "nagafat_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/mermaid
	name = "Mermaid Tail"

	offset_x = -16
	taur_icon_state = "altmermaid_s"
	taur_markings_state = "altmermaid_markings"
	taur_tertiary_state = "altmermaid_markings2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/orca
	name = "Orca Tail"

	offset_x = -16
	taur_icon_state = "orcamermaid_s"

	has_taur_color = TRUE

/obj/item/bodypart/taur/tentacle
	name = "Tentacles"

	offset_x = -16
	taur_icon_state = "tentacle_s"
	taur_markings_state = "tentacle_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/otie
	name = "Otie Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "otie_s"
	taur_markings_state = "otie_markings"
	taur_tertiary_state = "otie_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/canine
	name = "Canine Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "canine_s"
	taur_markings_state = "canine_markings"
	taur_tertiary_state = "canine_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/venard
	name = "Venard Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "venard_s"
	taur_markings_state = "venard_markings"
	taur_tertiary_state = "venard_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/drake
	name = "Drake Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "drake_s"
	taur_markings_state = "drake_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/dragon
	name = "Dragon Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "drake2_s"
	taur_markings_state = "drake2_markings"
	taur_tertiary_state = "drake2_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/noodle
	name = "Noodle Dragon Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "noodle_s"
	taur_markings_state = "noodle_markings"
	taur_tertiary_state = "noodle_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/horse
	name = "Saiga Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "saiga_s"
	clip_mask_state = "clip_mask_saiga"

	has_taur_color = TRUE

/obj/item/bodypart/taur/deer
	name = "Deer Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "deer_s"
	taur_markings_state = "deer_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/redpanda
	name = "Red Panda Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "redpanda_s"
	taur_markings_state = "redpanda_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/rat
	name = "Rat Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "rat_s"
	taur_markings_state = "rat_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/skunk
	name = "Skunk Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "skunk_s"
	taur_markings_state = "skunk_markings"
	taur_tertiary_state = "skunk_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/kitsune
	name = "Kitsune Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "kitsune_s"
	taur_markings_state = "kitsune_markings"
	taur_tertiary_state = "kitsune_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/feline
	name = "Feline Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "feline_s"
	taur_markings_state = "feline_markings"
	taur_tertiary_state = "feline_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/snep
	name = "Tempest Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "tempest_s"
	taur_markings_state = "feline_markings"
	taur_tertiary_state = "feline_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/tiger
	name = "Tiger Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "feline_s"
	taur_markings_state = "tiger_markings"
	taur_tertiary_state = "tiger_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/spider
	name = "Spider Body"

	offset_x = -16
	taur_icon_state = "spider_s"
	taur_markings_state = "spider_markings"
	taur_tertiary_state = "spider_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/arachne
	icon = 'modular_rmh/icons/mob/taurs.dmi'
	clip_mask_icon = 'modular_rmh/icons/mob/taurs.dmi'
	name = "Arachne Body"

	offset_x = -16
	px_y = 10
	taur_icon_state = "arachne_s"
	taur_markings_state = "arachne_markings"
	taur_tertiary_state = "arachne_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/centipede
	name = "Centipede Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	taur_icon_state = "centipede_s"
	taur_markings_state = "centipede_markings"
	taur_tertiary_state = "centipede_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/sloog
	name = "Sloog Body"

	offset_x = -16
	taur_icon_state = "sloog_s"
	taur_markings_state = "sloog_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/ant
	name = "Ant Body"

	offset_x = -16
	taur_icon_state = "ant_s"
	taur_markings_state = "ant_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/wasp
	name = "Wasp Body"

	offset_x = -16
	taur_icon_state = "wasp_s"
	taur_markings_state = "wasp_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/insect
	name = "Insect Body"

	offset_x = -16
	taur_icon_state = "insect_s"
	taur_markings_state = "insect_markings"
	taur_tertiary_state = "insect_markings_2"

	has_taur_color = TRUE

/obj/item/bodypart/taur/jdeer
	clip_mask_icon = 'modular_rmh/icons/mob/taurs.dmi'
	icon = 'modular_rmh/icons/mob/taur2.dmi'
	name = "Large Deer Body"
	bellyride_quadruped = TRUE

	offset_x = -16
	offset_y = 0
	// Special offset for jdeer taur to render the body and all equipment 16 pixels higher on Y-axis, without affecting other taur types.
	body_offset_y = 17
	carry_lift = 16
	taur_icon_state = "jdeer_s"
	taur_markings_state = "jdeer_markings"

	has_taur_color = TRUE

/obj/item/bodypart/taur/goat
	name = "Goat Legs"

	offset_x = -16
	taur_icon_state = "goat_s"
	taur_markings_state = "goat_markings"
	clip_mask_state = null
	clip_mask_legs_state = "clip_mask_goat"

	has_taur_color = TRUE
