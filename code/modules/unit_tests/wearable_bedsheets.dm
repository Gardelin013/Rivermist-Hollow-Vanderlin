/// The belt renderer supplies get_worn_cut(), unlike the shirt renderer used by a royal gown.
/datum/unit_test/wearable_bedsheets/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	body.set_species(/datum/species/kobold)
	body.gender = FEMALE
	body.give_genitals()
	var/obj/item/organ/genitals/filling_organ/breasts/breasts = body.getorganslot(ORGAN_SLOT_BREASTS)
	TEST_ASSERT_NOTNULL(breasts, "The test wearer needs breasts")
	breasts.accessory_type = /datum/sprite_accessory/genitals/breasts/pair
	var/datum/component/breast_animation/animation = body.LoadComponent(/datum/component/breast_animation)
	for(var/sheet_type in list(/obj/item/bedsheet/cloth, /obj/item/bedsheet/pelt, /obj/item/bedsheet/wool, /obj/item/bedsheet/double_pelt, /obj/item/bedsheet/fabric, /obj/item/bedsheet/fabric_double))
		var/obj/item/bedsheet/sheet = allocate(sheet_type)
		breasts.organ_size = BREAST_SIZE_NORMAL
		body.equip_to_slot_or_del(sheet, ITEM_SLOT_BELT)
		TEST_ASSERT_EQUAL(body.belt, sheet, "[sheet_type] should fit the belt slot")
		var/mutable_appearance/worn = sheet.build_worn_icon(body.age, BELT_LAYER, coom = body.get_worn_cut(), customi = body.get_clothing_custom_tag())
		TEST_ASSERT_EQUAL(worn.icon_state, "[sheet.icon_state]_f_[BREAST_SIZE_NORMAL]_dwarf", "[sheet_type] should use the sized belt sprite")
		breasts.organ_size = TOTAL_BREASTS_SIZE
		animation.refresh()
		TEST_ASSERT(animation.visual && (animation.visual.vis_flags & VIS_HIDE), "[sheet_type] should cover the animated body")
		var/atom/movable/breast_visual/front = LAZYACCESS(animation.garment_visuals, "belt")
		TEST_ASSERT_NOTNULL(front, "[sheet_type] needs its own front layer")
		TEST_ASSERT_EQUAL(front.icon_state, "[sheet.icon_state]_f_[TOTAL_BREASTS_SIZE]_dwarf_front", "[sheet_type] should follow a size change")
		body.dropItemToGround(sheet)
		animation.refresh()
		TEST_ASSERT_NULL(LAZYACCESS(animation.garment_visuals, "belt"), "[sheet_type] left its front behind")
