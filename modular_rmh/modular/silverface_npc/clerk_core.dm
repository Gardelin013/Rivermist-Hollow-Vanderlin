// ============================================================================
// SILVERFACE NPC MERCHANT CLERK
// Immortal Waterdeep Guild shopkeeper who tends the Silverface counter,
// sells public imports and local merchant warehouse stock, buys goods out of
// the shift earnings, can be sent to walk upstairs or sleep in the merchant
// quarters, and pays the Merchant after a heavy treasury tax.
// ============================================================================

#define SILVERFACE_DUTY_COUNTER "counter"
#define SILVERFACE_DUTY_RESTING "resting"
#define SILVERFACE_DUTY_SLEEPING "sleeping"
#define SILVERFACE_DUTY_RETURNING "returning"
#define SILVERFACE_DUTY_RECALLED "recalled"
#define SILVERFACE_DUTY_WAITING "waiting"
#define SILVERFACE_BELL_WAIT (15 MINUTES)
#define SILVERFACE_DUTY_FETCHING "fetching"

#define SILVERFACE_NPC_TREASURY_TAX_PCT 40
#define SILVERFACE_MARKUP_MIN 10
#define SILVERFACE_MARKUP_MAX 100
#define SILVERFACE_DEFAULT_MARKUP 50
#define SILVERFACE_MAX_SHIFT_EARNINGS 16000000
/// The same float a GOLDFACE starts with, so the clerk can buy goods before the first sale.
#define SILVERFACE_STARTING_EARNINGS 200
#define SILVERFACE_STEP_DELAY (0.35 SECONDS)
#define SILVERFACE_STORAGE_RADIUS 16
#define SILVERFACE_STROLL_RADIUS 8
#define SILVERFACE_MAX_PATH_FAILURES 3
#define SILVERFACE_PATH_TIMEOUT (10 SECONDS)
#define SILVERFACE_MAX_CART_LINES 15
#define SILVERFACE_MAX_CART_QTY 25
#define SILVERFACE_HAGGLE_DURATION (15 MINUTES)
#define SILVERFACE_HAGGLE_COOLDOWN (60 MINUTES)
#define SILVERFACE_MAX_SALES_LOG 15
#define SILVERFACE_SCHEDULE_ALWAYS "always"
#define SILVERFACE_SCHEDULE_DAY "day"

GLOBAL_LIST_EMPTY(silverface_merchants)

/datum/outfit/silverface_clerk
	name = "Waterdeep Guild Clerk"
	head = /obj/item/clothing/head/chaperon/colored/greyscale/silk/random
	neck = /obj/item/clothing/neck/mercator
	armor = /obj/item/clothing/shirt/robe/merchant
	shirt = /obj/item/clothing/shirt/tunic/noblecoat
	pants = /obj/item/clothing/pants/tights/colored/black
	shoes = /obj/item/clothing/shoes/nobleboot
	belt = /obj/item/storage/belt/leather/suspenders
	ring = /obj/item/clothing/ring/gold/guild_mercator

/mob/living/simple_animal/silverface_merchant
	parent_type = /mob/living/simple_animal/guild_npc
	name = "Guild Clerk"
	desc = "A guild-licensed shopkeeper employed by the Waterdeep Merchant's Guild. Stands behind the counter to serve citizens, and answers to the Waterdeep Guild Merchant."
	speed = 1
	portrait_asset = /datum/asset/simple/namespaced/clerk_portraits

	/// Shared trade warehouse network ID (matches GOLDFACE / SILVERFACE).
	var/trade_warehouse_id = "waterdeep_merchant_main"
	/// Current duty, including both stockroom trips.
	var/duty_state = SILVERFACE_DUTY_COUNTER
	/// Trading point / shop area this clerk is bound to.
	var/area/shop_area
	/// Auto-detected counter table inside the shop area.
	var/datum/weakref/counter_table_ref
	/// Assigned counter turf (behind the counter table) and facing direction.
	var/turf/counter_turf
	var/counter_dir = SOUTH
	/// Optional custom rest turf inside merchant quarters; falls back to nearby bed/area.
	var/turf/rest_turf
	/// Area where the clerk is allowed to wander and rest when off-duty.
	var/area/rest_area
	/// Current bed the clerk is heading to or sleeping in.
	var/datum/weakref/target_bed_ref
	/// A night shift change waits for the current trade to settle.
	var/sleep_after_trade = FALSE
	/// Temporary off-duty target. Automatic choices never overwrite the assigned quarters.
	var/turf/break_destination
	var/next_counter_scan = 0
	var/next_storage_scan = 0
	/// Connected rooms are shared by staff, actions and deadlines belong to one clerk.
	var/datum/silverface_layout/shop_layout
	var/datum/weakref/work_target
	var/work_action
	var/work_until = 0
	var/next_work_time = 0
	/// The bell starts this deadline only after the clerk reaches the post.
	var/await_orders_until = 0
	/// During a walk, pause and look around occasionally, without a second timer.
	var/next_glance_time = 0
	/// Linger on one floor for a few stops before visiting the other.
	var/stops_before_stairs = 0
	/// Cooldown for ambient overhead lines and movement pauses.
	var/next_ambient_time = 0
	var/next_wander_time = 0
	var/next_counter_stroll_time = 0
	/// Private copy of the route and a single outstanding step timer.
	var/list/turf/current_path = list()
	var/turf/path_target_turf
	var/path_min_dist = 0
	var/path_busy = FALSE
	/// Route building and step timers can both outlive a change of duty.
	var/path_generation = 0
	var/path_index = 1
	var/path_failures = 0
	var/path_retry_at = 0
	var/path_progress_deadline = 0
	var/turf/blocked_step
	var/move_step_timer
	/// Short-lived fallback while the initial floor plan is being prepared.
	var/list/datum/weakref/cached_shop_storages = list()
	/// Active cart order currently being fetched from stockroom cabinets/crates.
	var/list/active_order = null
	/// Outstanding trade legs must expire even when distant mobs stop receiving Life.
	var/trip_deadline_timer
	var/datum/clerk_personality/personality
	/// Active buyback order currently being stowed into storage before paying the seller.
	var/list/active_buyback = null
	/// Purchases left on the counter, as weakref(item) -> weakref(buyer). Nobody else may sell them to the clerk.
	var/list/goods_awaiting = list()
	/// True while a purchase batch is being staged/delivered.
	var/sale_in_progress = FALSE

	/// Configurable service markup (%) added on top of raw import pack cost (default 50%).
	var/markup_pct = SILVERFACE_DEFAULT_MARKUP
	/// Heavy treasury tax (%) deducted when the Merchant collects the clerk's shift earnings.
	var/shift_treasury_tax_pct = SILVERFACE_NPC_TREASURY_TAX_PCT
	/// Whether public faction imports are currently offered by this clerk.
	var/sell_imports = TRUE
	/// Full list of public Silverface supply categories available to toggle.
	var/list/all_public_cats = list(
		"Storage",
		"Drinks",
		"Food",
		"Jewelry",
		"Instruments",
		"Luxury",
		"Intimate Toys",
		"Bondage Gear",
		"Livestock",
		"Seeds",
		"Tools",
		"Medicine",
		"Misc",
	)
	/// Active subset of public categories enabled by the player Merchant.
	var/list/enabled_cats = list()

	/// Physical coins currently handed to the clerk, isolated per customer by REF(user).
	var/list/customer_cash = list()
	/// Last dialogue reaction per user: REF(user) -> list("event" = ..., "index" = ..., "custom_en" = ..., "custom_ru" = ...).
	var/list/customer_reaction = list()
	/// Per-customer temporary haggle price modifier: REF(user) -> list("mod_pct" = -20..+25, "expires" = time, "cooldown" = time).
	var/list/customer_haggle = list()
	/// Per-customer temporary charm bonus from gifted items: REF(user) -> list("bonus" = int, "expires" = time, "item_name" = text).
	var/list/customer_gift_bonus = list()
	/// Preferred opening TGUI tab per user (set by radial menu choice: "counter" or "manage").
	var/list/customer_open_tab = list()
	/// Clerk's innate bargaining charisma rolled on spawn (10-14) for opposed charisma checks.
	var/clerk_charisma = 12
	/// Cached radial menu icons matching faction traders.
	var/static/list/radial_icons_cache = list()

	/// Accumulated earnings made by the clerk during the shift (awaiting payout to Merchant). Also pays for bought goods.
	var/shift_earnings = SILVERFACE_STARTING_EARNINGS
	/// Lifetime shift metrics for business discussion.
	var/sales_count = 0
	var/total_gross_sales = 0
	var/total_paid_to_merchant = 0
	var/total_tax_to_treasury = 0
	/// Recent shift sales ring-buffer (last SILVERFACE_MAX_SALES_LOG entries) for management UI.
	var/list/sales_log = list()
	/// Automatic shift schedule: "always" (24/7) or "day" (sleeps at night, opens at dawn).
	var/schedule_mode = SILVERFACE_SCHEDULE_ALWAYS
	/// TRUE while visually carrying a fetched order parcel back to the counter table.
	var/carrying_parcel = FALSE
	/// Created once per outfit, aligned to the same hand offsets as a player.
	var/list/parcel_overlays

/mob/living/simple_animal/silverface_merchant/Initialize(mapload)
	. = ..()
	GLOB.silverface_merchants += src
	enabled_cats = all_public_cats.Copy()
	counter_turf = get_turf(src)
	counter_dir = dir
	next_counter_stroll_time = world.time + 10 SECONDS
	shop_area = get_area(counter_turf)
	rest_area = shop_area
	if(!personality_type)
		personality_type = pick(subtypesof(/datum/clerk_personality))
	personality = new personality_type()
	clerk_charisma = rand(personality.clerk_charisma_min, personality.clerk_charisma_max)
	assume_persona()

	if(!length(radial_icons_cache))
		radial_icons_cache = list(
			"trade" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_buy"),
			"sell" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_sell"),
			"haggle" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_talk"),
			"manage" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_storage"),
			"charm" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_talk"),
			"hard_bargain" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_buying"),
			"apologize" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_yes"),
		)

	next_work_time = world.time + rand(10 SECONDS, 18 SECONDS)
	// Delay table detection slightly on mapload so map tables have finished initializing.
	if(mapload)
		addtimer(CALLBACK(src, PROC_REF(auto_detect_counter_post), TRUE), 1 SECONDS)
	else
		auto_detect_counter_post(TRUE)
	// Build the shared floor plan before the first customer asks for upstairs stock.
	addtimer(CALLBACK(src, PROC_REF(get_shop_layout)), 2 SECONDS)
	RegisterSignal(src, COMSIG_ATOM_CLICKEDON, PROC_REF(on_counter_click))
	RegisterSignal(SSdcs, COMSIG_GLOB_TIME_OF_DAY_CHANGED, PROC_REF(on_time_of_day_changed))
	get_merchant_warehouse()

/mob/living/simple_animal/silverface_merchant/Destroy()
	GLOB.silverface_merchants -= src
	UnregisterSignal(src, COMSIG_ATOM_CLICKEDON)
	UnregisterSignal(SSdcs, COMSIG_GLOB_TIME_OF_DAY_CHANGED)
	stop_pathing()
	set_carrying_parcel(FALSE)
	cancel_active_order(silent = TRUE)
	cancel_active_buyback(silent = TRUE)
	unbuckle_from_bed()
	return_all_customer_cash()
	QDEL_NULL(personality)
	customer_reaction.Cut()
	customer_haggle.Cut()
	customer_gift_bonus.Cut()
	customer_open_tab.Cut()
	sales_log.Cut()
	release_shop_layout()
	cached_shop_storages.Cut()
	return ..()

/// Only the graphics are worn. No physical container or stock is spawned.
/mob/living/simple_animal/silverface_merchant/proc/prepare_parcel_overlays(list/hand_offset)
	var/mutable_appearance/front = mutable_appearance(silverface_crate_inhand(FALSE), layer = -HANDS_LAYER)
	var/mutable_appearance/back = mutable_appearance(silverface_crate_inhand(TRUE), layer = -HANDS_BEHIND_LAYER)
	if(hand_offset)
		front.pixel_x = hand_offset[1]
		front.pixel_y = hand_offset[2]
		back.pixel_x = front.pixel_x
		back.pixel_y = front.pixel_y
	parcel_overlays = list(back, front)

/mob/living/simple_animal/silverface_merchant/proc/set_carrying_parcel(carrying)
	carrying = !!carrying
	if(carrying_parcel == carrying)
		return
	carrying_parcel = carrying
	if(!parcel_overlays)
		prepare_parcel_overlays()
	if(carrying_parcel)
		add_overlay(parcel_overlays)
	else
		cut_overlay(parcel_overlays)

/// Records a completed sale in the bounded shift sales log (newest first).
/mob/living/simple_animal/silverface_merchant/proc/record_shift_sale(buyer_name, item_name, price)
	if(!length(item_name))
		return
	var/entry_time = "[round(world.time / (1 MINUTES))]m"
	var/list/entry = list(
		"buyer" = buyer_name || "Citizen",
		"item" = item_name,
		"price" = price,
		"time" = entry_time,
	)
	sales_log.Insert(1, list(entry))
	if(length(sales_log) > SILVERFACE_MAX_SALES_LOG)
		sales_log.Cut(SILVERFACE_MAX_SALES_LOG + 1)

/mob/living/simple_animal/silverface_merchant/get_persona()
	return personality

/// Some species hold things lower. Carry the parcel at the same height.
/mob/living/simple_animal/silverface_merchant/on_appearance_built(mob/living/carbon/human/dummy/dummy)
	var/list/hand_offset = dummy.get_offset_features()?[OFFSET_HANDS]
	if(!hand_offset && istype(dummy.dna.species, /datum/species/kobold))
		hand_offset = dummy.dna.species.offset_features_f[OFFSET_HANDS]
	prepare_parcel_overlays(hand_offset)
	if(carrying_parcel)
		add_overlay(parcel_overlays)

// ----------------------------------------------------------------------------
// PROPRIETOR & LANGUAGE HELPERS
// ----------------------------------------------------------------------------
/// TRUE for the Merchant, who owns the earnings and the stock. The same rule as the GOLDFACE.
/mob/living/simple_animal/silverface_merchant/proc/is_proprietor(mob/user)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/merchant = user
	return is_merchant_job(merchant.mind?.assigned_role) || merchant.job == "Merchant"

/// Town officials may give shift orders, but have no say over the Merchant's money and stock.
/mob/living/simple_animal/silverface_merchant/proc/can_direct(mob/user)
	if(is_proprietor(user))
		return TRUE
	var/datum/job/role = ishuman(user) ? user.mind?.assigned_role : null
	return is_banker_job(role) || is_lord_job(role) || is_burgmeister_job(role) || istype(role, /datum/job/councilor) || istype(role, /datum/job/advclass/councilor)

/// A dossier grants no authority to manage a shop or summon its staff.
/mob/living/simple_animal/silverface_merchant/proc/can_view_dossier(mob/user)
	return can_direct(user) || istype(user?.mind?.assigned_role, /datum/job/advclass/servant/maid)

/mob/living/simple_animal/silverface_merchant/proc/get_merchant_warehouse()
	return rmh_trade_warehouse(trade_warehouse_id, "merchant", src)

/// The clerk's own line for an event, or one all clerks share.
/mob/living/simple_animal/silverface_merchant/proc/get_dialogue_line(event_key, index = 1, lang = "en")
	. = personality.get_line(event_key, index, lang)
	if(.)
		return
	var/list/shared = strings("guild_npcs/clerk.json", "lines")
	var/list/entry = shared[event_key] || shared["greeting"]
	if(lang == "ru" && gender == FEMALE && entry["ru_female"])
		lang = "ru_female"
	return guild_pick_line(entry, index, lang)

/// Says one of the first few lines for an event aloud.
/mob/living/simple_animal/silverface_merchant/proc/say_line(event_key, choices = 3)
	if(event_key == "ambient_rest" || event_key == "ambient_counter")
		idle_voice()
	var/index = rand(1, choices)
	show_overhead_line(get_dialogue_line(event_key, index, "en"), get_dialogue_line(event_key, index, "ru"))

/mob/living/simple_animal/silverface_merchant/proc/set_reaction(mob/user, event_key, speak_in_world = FALSE, custom_en = null, custom_ru = null)
	if(event_key == "no_cash" || event_key == "outlaw" || event_key == "haggle_refused")
		play_voice(personality.refusal_voice)
	var/list/entry = personality.lines[event_key] || strings("guild_npcs/clerk.json", "lines")[event_key]
	var/idx = rand(1, max(1, length(entry?["en"])))
	if(user)
		customer_reaction[REF(user)] = list(
			"event" = event_key,
			"index" = idx,
			"custom_en" = custom_en,
			"custom_ru" = custom_ru,
		)
	if(speak_in_world)
		var/line_en = custom_en || get_dialogue_line(event_key, idx, "en")
		var/line_ru = custom_ru || get_dialogue_line(event_key, idx, "ru")
		show_overhead_line(line_en, line_ru)

/mob/living/simple_animal/silverface_merchant/proc/get_user_reaction_line(mob/user, lang = "en")
	var/list/rec = user ? customer_reaction[REF(user)] : null
	if(islist(rec))
		if(lang == "ru" && rec["custom_ru"])
			return rec["custom_ru"]
		if(rec["custom_en"])
			return rec["custom_en"]
		return get_dialogue_line(rec["event"], rec["index"], lang)
	var/default_event = (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : ((duty_state == SILVERFACE_DUTY_RESTING) ? "off_duty" : "greeting")
	return get_dialogue_line(default_event, 1, lang)

// ----------------------------------------------------------------------------
// PER-CUSTOMER CASH ISOLATION
// ----------------------------------------------------------------------------
/// No client-supplied amount or item reference. Take one stack, active hand first.
/mob/living/simple_animal/silverface_merchant/proc/deposit_held_coins(mob/living/carbon/human/customer)
	if(!istype(customer) || duty_state != SILVERFACE_DUTY_COUNTER || trade_in_progress())
		return FALSE
	if(!isturf(customer.loc) || customer.z != z || get_dist(src, customer) > 2 || !(src in dview(2, customer.loc)))
		set_reaction(customer, "greeting", custom_en = "Step up to the counter to hand me your coins.", custom_ru = "Подойдите к прилавку, чтобы передать монеты.")
		return FALSE
	for(var/obj/item/coin/stack in customer.get_active_held_items())
		if(!istype(stack, /obj/item/coin/inqcoin) && !QDELETED(stack))
			return accept_coin_item(customer, stack, from_menu = TRUE)
	set_reaction(customer, "greeting", custom_en = "Hold the coins in either hand first.", custom_ru = "Сначала возьмите монеты в любую руку.")
	return FALSE

/mob/living/simple_animal/silverface_merchant/proc/accept_coin_item(mob/living/carbon/human/customer, obj/item/coin/coin, from_menu = FALSE)
	if(!istype(customer) || !istype(coin) || QDELETED(coin) || istype(coin, /obj/item/coin/inqcoin))
		return FALSE
	if(IS_DEAD_OR_INCAP(customer) || customer.z != z || get_dist(src, customer) > 2 || coin.loc != customer || !customer.is_holding(coin) || HAS_TRAIT(coin, TRAIT_NODROP))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(duty_state != SILVERFACE_DUTY_COUNTER)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return TRUE
	if(trade_in_progress() || !attend_counter(customer))
		return TRUE
	var/money = coin.get_real_price()
	var/available = get_customer_cash(customer)
	if(!rmh_city_integer(money, 1, SHORT_REAL_LIMIT - available))
		return FALSE
	set_customer_cash(customer, available + money)
	qdel(coin)
	play_voice(personality.coin_voice)
	set_reaction(customer, "coin_given", speak_in_world = FALSE)
	to_chat(customer, span_info("I hand [money] amna to [src]. Cash on counter: [get_customer_cash(customer)] amna."))
	// A menu deposit refreshes the caller's existing UI in ui_act.
	if(!from_menu)
		ui_interact(customer)
	return TRUE

/// A gift is used up. Ask first, because a customer may click with goods they came to sell.
/mob/living/simple_animal/silverface_merchant/proc/offer_gift(mob/living/carbon/human/customer, obj/item/gift)
	if(duty_state == SILVERFACE_DUTY_COUNTER && personality.is_loved_gift(gift))
		var/ru = get_preferred_ui_language(customer) == "ru"
		var/give = ru ? "Подарить" : "Give"
		var/question = ru ? "Подарить [name]: [gift.name]? Вернуть подарок нельзя. Чтобы продать вещь, положите её на прилавок и выберите «Выкуп»." : "Give [gift.name] to [name]? A gift cannot be taken back. To sell it, lay it on the counter and choose Sell."
		if(tgui_alert(customer, question, name, list(give, ru ? "Оставить себе" : "Keep it"), 30 SECONDS) != give)
			return FALSE
	return accept_gift_item(customer, gift)

/mob/living/simple_animal/silverface_merchant/proc/accept_gift_item(mob/living/carbon/human/customer, obj/item/gift)
	if(!istype(customer) || !isitem(gift) || QDELETED(gift) || istype(gift, /obj/item/coin))
		return FALSE
	if(IS_DEAD_OR_INCAP(customer) || z != customer.z || get_dist(src, customer) > 2 || !customer.is_holding(gift))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(duty_state != SILVERFACE_DUTY_COUNTER)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return TRUE
	if(!personality.is_loved_gift(gift))
		set_reaction(customer, "gift_ignored", speak_in_world = TRUE)
		return FALSE
	if(gift.item_flags & (ABSTRACT | DROPDEL) || HAS_TRAIT(gift, TRAIT_NODROP) || gift.GetComponent(/datum/component/quest_object))
		return FALSE
	if(!customer.temporarilyRemoveItemFromInventory(gift, force = FALSE))
		return FALSE
	var/g_name = gift.name
	var/bonus = personality.gift_bonus
	customer_gift_bonus[REF(customer)] = list(
		"bonus" = bonus,
		"expires" = world.time + SILVERFACE_HAGGLE_DURATION,
		"item_name" = g_name,
	)
	qdel(gift)
	play_voice(personality.approval_voice)
	set_reaction(customer, "gift_loved", speak_in_world = TRUE)
	var/lang = get_preferred_ui_language(customer)
	to_chat(customer, span_notice((lang == "ru") ? "[name] принимает [g_name]. Шанс лести повышен (+[bonus] на 15 мин)." : "[name] accepts the [g_name]. Charm bonus active (+[bonus] for 15 min)."))
	SStgui.update_uis(src)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/on_counter_click(atom/source, mob/user, list/modifiers)
	SIGNAL_HANDLER
	if(!ishuman(user))
		return NONE
	var/mob/living/carbon/human/customer = user
	if(customer.cmode || customer.stat)
		return NONE
	var/distance = get_dist(src, customer)
	if(distance > 2 || z != customer.z)
		return NONE

	var/obj/item/held = customer.get_active_held_item()
	if(istype(held, /obj/item/coin) && !istype(held, /obj/item/coin/inqcoin))
		INVOKE_ASYNC(src, PROC_REF(accept_coin_item), customer, held)
		return COMSIG_MOB_CANCEL_CLICKON
	if(distance != 2)
		return NONE
	if(isitem(held) && !istype(held, /obj/item/coin/inqcoin))
		INVOKE_ASYNC(src, PROC_REF(offer_gift), customer, held)
		return COMSIG_MOB_CANCEL_CLICKON
	if(!held)
		INVOKE_ASYNC(src, PROC_REF(open_radial_menu), customer)
		return COMSIG_MOB_CANCEL_CLICKON
	return NONE

/mob/living/simple_animal/silverface_merchant/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/coin) && !istype(tool, /obj/item/coin/inqcoin))
		if(ishuman(user) && accept_coin_item(user, tool))
			return ITEM_INTERACT_SUCCESS
	else if(ishuman(user) && isitem(tool) && !user.cmode && personality.is_loved_gift(tool))
		INVOKE_ASYNC(src, PROC_REF(offer_gift), user, tool)
		return ITEM_INTERACT_SUCCESS
	return ..()

/mob/living/simple_animal/silverface_merchant/attack_hand(mob/living/carbon/human/M)
	if(!ishuman(M))
		return ..()
	if(M.cmode || M.used_intent?.type == INTENT_HARM)
		set_reaction(M, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(M.used_intent?.type == INTENT_GRAB)
		to_chat(M, span_warning("[src] neatly steps out of reach."))
		return TRUE
	INVOKE_ASYNC(src, PROC_REF(open_radial_menu), M)
	return TRUE
