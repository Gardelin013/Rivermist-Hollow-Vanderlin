// ============================================================================
// ELITE SHOP: SINGLE-USE ENCHANTMENT SCROLLS (500 - 1500 amna)
// ============================================================================

/obj/item/elite_enchant_scroll
	name = "scroll of enchantment"
	desc = "A gilded arcane scroll humming with bound power. Click an item with it (or activate it while holding the target item in your other hand) to imbue it permanently."
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "scrollpurple"
	w_class = WEIGHT_CLASS_TINY
	dropshrink = 0.6
	drop_sound = 'sound/foley/dropsound/paper_drop.ogg'
	sellprice = 200
	/// The /datum/enchantment subtype applied by this scroll.
	var/enchantment_type
	/// Required target item type (e.g. /obj/item/weapon, /obj/item/clothing/armor, or /obj/item).
	var/target_type = /obj/item
	/// Human-readable hint for examine & failure messages.
	var/target_hint = "an item"
	/// Glow outline color for the scroll sprite.
	var/glow_color = "#9b59b6"

/obj/item/elite_enchant_scroll/Initialize(mapload)
	. = ..()
	if(glow_color)
		add_filter("enchant_scroll_glow", 2, list("type" = "outline", "color" = glow_color, "alpha" = 160, "size" = 1))

/obj/item/elite_enchant_scroll/examine(mob/user)
	. = ..()
	. += span_notice("Outside combat, left-click [target_hint] with this scroll, or activate it in hand while holding [target_hint] in your other hand. The scroll is consumed on use.")

/obj/item/elite_enchant_scroll/attack_self(mob/user)
	if(!isliving(user))
		return ..()
	var/mob/living/caster = user
	if(caster.cmode)
		return ..()
	var/obj/item/other = caster.get_inactive_held_item()
	if(!other)
		to_chat(caster, span_warning("Hold [target_hint] in your other hand, or left-click [target_hint] directly with [src]."))
		return TRUE
	try_enchant_target(other, caster)
	return TRUE

/obj/item/elite_enchant_scroll/interact_with_atom(atom/target, mob/living/user, list/modifiers)
	if(user.cmode || !isitem(target) || target == src)
		return ..()
	try_enchant_target(target, user)
	return ITEM_INTERACT_SUCCESS

/obj/item/elite_enchant_scroll/proc/try_enchant_target(obj/item/target, mob/living/user)
	if(QDELETED(src) || QDELETED(target) || QDELETED(user))
		return FALSE
	if(!enchantment_type)
		to_chat(user, span_warning("The runes on [src] are blank."))
		return FALSE
	if(istype(target, /obj/item/elite_enchant_scroll))
		to_chat(user, span_warning("You cannot enchant another enchantment scroll."))
		return FALSE
	if(target_type && !istype(target, target_type))
		to_chat(user, span_warning("[src] can only be inscribed upon [target_hint]."))
		return FALSE
	if(target.has_enchantment(enchantment_type))
		to_chat(user, span_warning("[target] already bears this enchantment."))
		return FALSE
	if(!SSenchantment.can_enchant(target, enchantment_type))
		to_chat(user, span_warning("[target] rejects the enchantment."))
		return FALSE

	if(!target.enchant(enchantment_type))
		to_chat(user, span_warning("The enchantment fails to take hold on [target]."))
		return FALSE

	playsound(get_turf(target), 'sound/magic/invoke_general.ogg', 80, TRUE)
	user.visible_message(
		span_notice("[user] presses [src] against [target]; the scroll flares with arcane light and turns to ash!"),
		span_notice("You bind the runes of [src] into [target]. The scroll crumbles to ash."),
	)
	qdel(src)
	return TRUE


// --- Utility / General Scrolls (500 - 800 amna) ---
/obj/item/elite_enchant_scroll/silver
	name = "Scroll of Nightlurkers Bane"
	desc = "A silver-inked arcane scroll that imbues a weapon with bane against vampires and werewolves."
	icon_state = "scrollyellow"
	glow_color = "#dcdcdc"
	enchantment_type = /datum/enchantment/silver
	target_type = /obj/item/weapon
	target_hint = "a weapon"
	sellprice = 200

/obj/item/elite_enchant_scroll/dimensional_shrink
	name = "Scroll of Dimensional Shrink"
	desc = "A violet-inked arcane scroll that allows an item to shrink when stowed inside closed containers."
	icon_state = "scrollpurple"
	glow_color = "#a569bd"
	enchantment_type = /datum/enchantment/dimensional_shrink
	target_type = /obj/item
	target_hint = "an item"
	sellprice = 250

// --- Armor Scrolls (800 - 1100 amna) ---
/obj/item/elite_enchant_scroll/frostveil
	name = "Scroll of Frostveil"
	desc = "A frost-rimmed arcane scroll that chills attackers who strike the enchanted armor."
	icon_state = "scrollpurple"
	glow_color = "#5dade2"
	enchantment_type = /datum/enchantment/frostveil
	target_type = /obj/item/clothing/armor
	target_hint = "a piece of armor"
	sellprice = 320

/obj/item/elite_enchant_scroll/phoenix_guard
	name = "Scroll of Phoenix Guard"
	desc = "An ember-etched arcane scroll that ignites attackers who strike the enchanted armor."
	icon_state = "scrollred"
	glow_color = "#e67e22"
	enchantment_type = /datum/enchantment/phoenix_guard
	target_type = /obj/item/clothing/armor
	target_hint = "a piece of armor"
	sellprice = 400

// --- Arcane / Mana Scrolls (900 - 1100 amna) ---
/obj/item/elite_enchant_scroll/mana_capacity
	name = "Scroll of Mana Capacity"
	desc = "An azure arcane scroll that expands the wearer's maximum mana reserve while the enchanted item is equipped."
	icon_state = "scrollpurple"
	glow_color = "#3498db"
	enchantment_type = /datum/enchantment/mana_capacity
	target_type = /obj/item/clothing
	target_hint = "a wearable garment or piece of jewelry"
	sellprice = 360

/obj/item/elite_enchant_scroll/mana_regeneration
	name = "Scroll of Mana Regeneration"
	desc = "A shimmering cyan arcane scroll that steadily restores the bearer's mana."
	icon_state = "scrollpurple"
	glow_color = "#48c9b0"
	enchantment_type = /datum/enchantment/mana_regeneration
	target_type = /obj/item/clothing
	target_hint = "a wearable garment or piece of jewelry"
	sellprice = 400

// --- High-Tier Weapon Scrolls (1000 - 1500 amna) ---
/obj/item/elite_enchant_scroll/frostbite
	name = "Scroll of Frostbite"
	desc = "A glacial arcane scroll that coats a weapon in biting frost on hit."
	icon_state = "scrollpurple"
	glow_color = "#85c1e9"
	enchantment_type = /datum/enchantment/on_hit/frostbite
	target_type = /obj/item/weapon
	target_hint = "a weapon"
	sellprice = 400

/obj/item/elite_enchant_scroll/lightning
	name = "Scroll of Lightning"
	desc = "A crackling storm-scroll that unleashes arcs of lightning from a weapon on hit."
	icon_state = "scrollyellow"
	glow_color = "#f4d03f"
	enchantment_type = /datum/enchantment/on_hit/lightning
	target_type = /obj/item/weapon
	target_hint = "a weapon"
	sellprice = 480

/obj/item/elite_enchant_scroll/vampiric
	name = "Scroll of Vampiric Drain"
	desc = "A crimson-sealed arcane scroll that imbues a weapon with life-draining strikes."
	icon_state = "scrolldarkred"
	glow_color = "#c0392b"
	enchantment_type = /datum/enchantment/on_hit/vampiric
	target_type = /obj/item/weapon
	target_hint = "a weapon"
	sellprice = 600
