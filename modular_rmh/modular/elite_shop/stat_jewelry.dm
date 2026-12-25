// Armory jewelry: rings give +1 and amulets +2 to one stat while worn. A ring and an amulet for the same stat add up.

/obj/item/clothing/ring/gold/elite_stat
	name = "gilded signet"
	desc = "An ornate treasury signet etched with focusing runes."
	icon_state = "ring_protection" // TODO(visual): replace with custom ring sprites
	sellprice = 100
	misc_flags = CRAFTING_TEST_EXCLUDE

/// Unlike other stat rings, a second ring of the same kind gives nothing.
/obj/item/clothing/ring/gold/elite_stat/apply_worn_bonus(mob/living/wearer, stack_rank)
	if(stack_rank > 1)
		remove_worn_bonus(wearer)
		return
	return ..()

/obj/item/clothing/ring/gold/elite_stat/strength
	name = "Ring of Vigor"
	desc = "A heavy gilded band inscribed with runes of might. Grants +1 Strength while worn."
	worn_stats = list(STAT_STRENGTH = 1)

/obj/item/clothing/ring/gold/elite_stat/speed
	name = "Ring of Swiftness"
	desc = "A sleek gilded band inscribed with runes of celerity. Grants +1 Speed while worn."
	worn_stats = list(STAT_SPEED = 1)

/obj/item/clothing/ring/gold/elite_stat/constitution
	name = "Ring of Vitality"
	desc = "A sturdy gilded band inscribed with runes of resilience. Grants +1 Constitution while worn."
	worn_stats = list(STAT_CONSTITUTION = 1)

/obj/item/clothing/ring/gold/elite_stat/endurance
	name = "Ring of Stamina"
	desc = "A reinforced gilded band inscribed with runes of persistence. Grants +1 Endurance while worn."
	worn_stats = list(STAT_ENDURANCE = 1)

/obj/item/clothing/ring/gold/elite_stat/perception
	name = "Ring of Clarity"
	desc = "A faceted gilded band inscribed with runes of sight. Grants +1 Perception while worn."
	worn_stats = list(STAT_PERCEPTION = 1)

/obj/item/clothing/ring/gold/elite_stat/intelligence
	name = "Ring of Acumen"
	desc = "An arcane gilded band inscribed with runes of thought. Grants +1 Intelligence while worn."
	worn_stats = list(STAT_INTELLIGENCE = 1)

/obj/item/clothing/ring/gold/elite_stat/charisma
	name = "Ring of Presence"
	desc = "A polished gilded band inscribed with runes of grace. Grants +1 Charisma while worn."
	worn_stats = list(STAT_CHARISMA = 1)

/obj/item/clothing/ring/gold/elite_stat/fortune
	name = "Ring of Fortune"
	desc = "A gleaming gilded band inscribed with runes of luck. Grants +1 Fortune while worn."
	worn_stats = list(STAT_FORTUNE = 1)

/obj/item/clothing/neck/elite_amulet
	name = "treasury amulet"
	desc = "A finely wrought pendant stamped with the town seal."
	icon = 'modular_rmh/modular/elite_shop/sprites/elite_amulets.dmi'
	mob_overlay_icon = 'modular_rmh/modular/elite_shop/sprites/elite_amulets_onmob.dmi'
	icon_state = "amulet_str"
	sellprice = 150
	misc_flags = CRAFTING_TEST_EXCLUDE
	var/boosted_stat = STAT_STRENGTH

/obj/item/clothing/neck/elite_amulet/equipped(mob/living/user, slot)
	. = ..()
	if(!isliving(user))
		return
	if(slot & ITEM_SLOT_NECK)
		user.set_stat_modifier("elite_amulet_[REF(src)]", boosted_stat, 2)
	else
		user.remove_stat_modifier("elite_amulet_[REF(src)]")

/obj/item/clothing/neck/elite_amulet/dropped(mob/living/user, silent)
	. = ..()
	if(isliving(user))
		user.remove_stat_modifier("elite_amulet_[REF(src)]")

/obj/item/clothing/neck/elite_amulet/strength
	name = "Amulet of Vigor"
	icon_state = "amulet_str"
	desc = "A heavy silver-and-gold pendant. Grants +2 Strength while worn."
	boosted_stat = STAT_STRENGTH

/obj/item/clothing/neck/elite_amulet/speed
	name = "Amulet of Swiftness"
	icon_state = "amulet_spd"
	desc = "A wind-etched pendant. Grants +2 Speed while worn."
	boosted_stat = STAT_SPEED

/obj/item/clothing/neck/elite_amulet/constitution
	name = "Amulet of Vitality"
	icon_state = "amulet_con"
	desc = "A bloodstone-set pendant. Grants +2 Constitution while worn."
	boosted_stat = STAT_CONSTITUTION

/obj/item/clothing/neck/elite_amulet/endurance
	name = "Amulet of Stamina"
	icon_state = "amulet_end"
	desc = "An iron-ringed pendant. Grants +2 Endurance while worn."
	boosted_stat = STAT_ENDURANCE

/obj/item/clothing/neck/elite_amulet/perception
	name = "Amulet of Clarity"
	icon_state = "amulet_per"
	desc = "A crystal-lensed pendant. Grants +2 Perception while worn."
	boosted_stat = STAT_PERCEPTION

/obj/item/clothing/neck/elite_amulet/intelligence
	name = "Amulet of Acumen"
	icon_state = "amulet_int"
	desc = "A rune-carved pendant. Grants +2 Intelligence while worn."
	boosted_stat = STAT_INTELLIGENCE

/obj/item/clothing/neck/elite_amulet/charisma
	name = "Amulet of Presence"
	icon_state = "amulet_cha"
	desc = "A gilt filigree pendant. Grants +2 Charisma while worn."
	boosted_stat = STAT_CHARISMA

/obj/item/clothing/neck/elite_amulet/fortune
	name = "Amulet of Fortune"
	icon_state = "amulet_lck"
	desc = "A four-leaf gilded pendant. Grants +2 Fortune while worn."
	boosted_stat = STAT_FORTUNE
