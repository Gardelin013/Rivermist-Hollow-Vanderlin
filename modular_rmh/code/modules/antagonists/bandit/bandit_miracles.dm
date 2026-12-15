#define MASK_AMNNITE_MIN_PURSE 10
#define MASK_AMNNITE_MAX_INVEST 100
#define MASK_TRANSACT_MIN_VALUE 10
#define MASK_BARTER_CUT 0.6
#define MASK_BARTER_HAGGLE_TIME (5 SECONDS)
#define MASK_EQUALIZE_DURATION (3 MINUTES)
#define MASK_EXCHANGE_PRICE 50
#define MASK_EXCHANGE_PROMPT_TIME (15 SECONDS)
#define MASK_EXCHANGE_HAGGLE_TIME (5 SECONDS)
#define MASK_CHURN_MIN_PURSE 10
#define MASK_CHURN_AMNS_PER_BURN 4
#define MASK_CHURN_MIN_BURN 10
#define MASK_CHURN_MAX_BURN 50
#define MASK_CHURN_SPARED_HEALTH 10
#define MASK_RAZE_RANGE 3
#define MASK_RAZE_BURN 25
#define MASK_MASQUERADE_RANGE 5
#define MASK_MASQUERADE_DURATION (1 MINUTES)
#define MASK_MASQUERADE_ALIAS "Masked Bandit"
#define MASK_MASQUERADE_HOOD_COLOR "#3b3129"
#define MASK_GOLD_COLOR "#e8c15a"
#define TRAIT_MASK_MASQUERADE "mask_masquerade"

/proc/mask_target_is_player(mob/living/target)
	return !!(target?.ckey || target?.mind?.key)

/datum/action/cooldown/spell/mask
	name = "Mask Miracle"
	desc = "A shadowed favour of Mask, god of thieves and lies."
	button_icon = 'modular_rmh/icons/mob/actions/maskmiracles.dmi'
	spell_type = SPELL_MANA
	associated_skill = /datum/attribute/skill/magic/holy
	antimagic_flags = MAGIC_RESISTANCE|MAGIC_RESISTANCE_HOLY
	charge_required = FALSE
	click_to_activate = TRUE
	self_cast_possible = FALSE
	invocation = "Mask, hear my price!"
	invocation_type = INVOCATION_SHOUT
	var/invocation_ru = "Маск, услышь мою цену!"

/datum/action/cooldown/spell/mask/invocation(mob/living/invoker)
	invocation = (get_preferred_ui_language(invoker) == "ru" && invocation_ru) ? invocation_ru : initial(invocation)
	. = ..()

/datum/action/cooldown/spell/mask/proc/countered(mob/living/victim)
	if(!victim.can_block_magic(antimagic_flags))
		return FALSE
	to_chat(owner, span_warning("Mask's trick finds no purchase on [victim]."))
	return TRUE

/datum/action/cooldown/spell/mask/proc/refuse_soulless(mob/living/target)
	if(mask_target_is_player(target))
		return FALSE
	to_chat(owner, span_warning("Mask does not deal with soulless things."))
	return TRUE

/datum/action/cooldown/spell/mask/proc/glint(atom/where)
	var/obj/effect/temp_visual/sparkle/glint = new(get_turf(where))
	glint.color = MASK_GOLD_COLOR

/datum/action/cooldown/spell/mask/proc/collect_coins(atom/movable/holder, list/found)
	for(var/atom/movable/content as anything in holder.contents)
		if(istype(content, /obj/item/coin))
			found += content
		if(length(content.contents))
			collect_coins(content, found)

/datum/action/cooldown/spell/mask/proc/spend_coins(obj/item/coin/coin, count)
	if(coin.quantity <= count)
		qdel(coin)
		return
	coin.set_quantity(coin.quantity - count)

/datum/action/cooldown/spell/mask/proc/pay_amns(mob/living/payer, price)
	if(price <= 0)
		return TRUE
	if(get_mammons_in_atom(payer) < price)
		return FALSE
	var/list/coins = list()
	collect_coins(payer, coins)
	sortTim(coins, GLOBAL_PROC_REF(cmp_coin_value_desc))
	var/remaining = price
	for(var/obj/item/coin/coin as anything in coins)
		if(coin.sellprice <= 0)
			continue
		var/taken = min(coin.quantity, floor(remaining / coin.sellprice))
		if(taken <= 0)
			continue
		spend_coins(coin, taken)
		remaining -= taken * coin.sellprice
		if(remaining <= 0)
			return TRUE
	for(var/i in length(coins) to 1 step -1)
		var/obj/item/coin/coin = coins[i]
		if(QDELETED(coin) || coin.quantity < 1 || coin.sellprice < remaining)
			continue
		var/atom/purse = coin.loc
		var/change = coin.sellprice - remaining
		spend_coins(coin, 1)
		add_mammons_to_atom(purse, change)
		return TRUE
	return FALSE

/datum/action/cooldown/spell/mask/amnnite
	name = "Amnnite"
	desc = "Hurl up to 100 amns at an adjacent foe. Mask keeps the coins, and the blow lands as hard as the price you paid."
	button_icon_state = "amnnite"
	sound = 'sound/foley/coins1.ogg'
	invocation = "Gold strikes true! Mask, take thy share!"
	invocation_ru = "Золото бьёт без промаха! Маск, забери свою долю!"
	cast_range = 1
	cooldown_time = 25 SECONDS
	spell_cost = 10

/datum/action/cooldown/spell/mask/amnnite/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isliving(cast_on) && cast_on != owner

/datum/action/cooldown/spell/mask/amnnite/before_cast(mob/living/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	if(cast_on.stat == DEAD)
		to_chat(owner, span_warning("The dead pay no debts."))
		return . | SPELL_CANCEL_CAST
	if(refuse_soulless(cast_on))
		return . | SPELL_CANCEL_CAST
	if(get_mammons_in_atom(owner) < MASK_AMNNITE_MIN_PURSE)
		to_chat(owner, span_warning("My purse is too light to buy a blow."))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/mask/amnnite/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || countered(cast_on))
		return
	var/invested = min(get_mammons_in_atom(caster), MASK_AMNNITE_MAX_INVEST)
	if(!pay_amns(caster, invested))
		to_chat(caster, span_warning("My coins slip through my fingers."))
		return
	cast_on.adjustBruteLoss(round(invested / 2))
	glint(cast_on)
	playsound(cast_on, 'sound/foley/coins1.ogg', 60, TRUE)
	caster.visible_message(span_danger("[caster] hurls a fistful of glinting amns at [cast_on], and the coins strike like a mace before vanishing!"), span_notice("Mask takes [invested] amns as the price of the blow."))

/datum/action/cooldown/spell/mask/transact
	name = "Gilded Bargain"
	desc = "Sell the item in your hand to Mask for an adjacent ally's wounds. The item crumbles into gilded ash, and half its worth closes their cuts."
	button_icon_state = "transact"
	sound = 'sound/misc/coindispense.ogg'
	invocation = "Value burns into mending! Mask, I accept this exchange!"
	invocation_ru = "Ценность сгорает в исцеление! Маск, я принимаю сделку!"
	cast_range = 1
	cooldown_time = 45 SECONDS
	spell_cost = 15

/datum/action/cooldown/spell/mask/transact/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isliving(cast_on)

/datum/action/cooldown/spell/mask/transact/before_cast(mob/living/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	if(cast_on.stat == DEAD)
		to_chat(owner, span_warning("Mask sells no healing to the dead."))
		return . | SPELL_CANCEL_CAST
	if(refuse_soulless(cast_on))
		return . | SPELL_CANCEL_CAST
	if(!get_payment())
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/mask/transact/proc/get_payment()
	var/obj/item/held = owner.get_active_held_item()
	if(!held)
		to_chat(owner, span_info("I need something of value in my hand to make a transaction."))
		return null
	if(held.get_real_price() < MASK_TRANSACT_MIN_VALUE)
		to_chat(owner, span_info("[held] is not worth Mask's time."))
		return null
	if(length(held.contents))
		to_chat(owner, span_warning("I should empty [held] first."))
		return null
	return held

/datum/action/cooldown/spell/mask/transact/cast(mob/living/cast_on)
	. = ..()
	var/obj/item/held = get_payment()
	if(!held)
		return
	var/value = held.get_real_price()
	glint(cast_on)
	owner.visible_message(span_notice("[held] crumbles into gilded ash in [owner]'s hand, and [cast_on]'s wounds close as if the debt were paid."), span_notice("Mask accepts [held] and pays for [cast_on]'s wounds."))
	qdel(held)
	cast_on.adjustBruteLoss(-round(value / 2))

/datum/action/cooldown/spell/mask/barter
	name = "Barter"
	desc = "Stand still and haggle with the shadows over an adjacent item for five seconds. Mask keeps a cut and pays the rest in amns. Mask does not haggle in battle."
	button_icon_state = "barter"
	invocation = "Mask, take this offering and name its worth!"
	invocation_ru = "Маск, прими дар и назови его цену!"
	cast_range = 1
	cooldown_time = 15 SECONDS
	spell_cost = 10

/datum/action/cooldown/spell/mask/barter/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isitem(cast_on)

/datum/action/cooldown/spell/mask/barter/before_cast(obj/item/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return . | SPELL_CANCEL_CAST
	if(caster.cmode)
		to_chat(caster, span_warning("Mask does not haggle in the heat of battle."))
		return . | SPELL_CANCEL_CAST
	if(!can_sell(caster, cast_on))
		return . | SPELL_CANCEL_CAST
	caster.visible_message(span_notice("[caster] sets [cast_on] before [caster.p_their()] own shadow and begins to haggle in whispers..."), span_notice("I begin to haggle with Mask over [cast_on]. I must stand still and keep my hands quiet."))
	if(!do_after(caster, MASK_BARTER_HAGGLE_TIME, cast_on, extra_checks = CALLBACK(src, PROC_REF(still_haggling), caster, caster.health)))
		to_chat(caster, span_warning("The deal falls through."))
		return . | SPELL_CANCEL_CAST
	if(!can_sell(caster, cast_on))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/mask/barter/proc/still_haggling(mob/living/carbon/human/caster, start_health)
	if(QDELETED(caster) || caster.cmode || caster.health < start_health)
		return FALSE
	return can_cast_spell(feedback = FALSE)

/datum/action/cooldown/spell/mask/barter/proc/can_sell(mob/living/carbon/human/caster, obj/item/offering)
	if(QDELETED(offering) || get_dist(caster, offering) > cast_range)
		return FALSE
	if(offering.loc != caster && !isturf(offering.loc))
		to_chat(caster, span_warning("[offering] is not mine to sell. Not yet."))
		return FALSE
	if(istype(offering, /obj/item/key) || (offering.resistance_flags & INDESTRUCTIBLE))
		to_chat(caster, span_warning("Mask will not fence [offering]. Some things are worth more stolen than sold."))
		return FALSE
	if(length(offering.contents))
		to_chat(caster, span_warning("I should empty [offering] first."))
		return FALSE
	if(barter_payout(offering) < 1)
		to_chat(caster, span_warning("Mask has no use for this worthless thing."))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/mask/barter/proc/barter_payout(obj/item/offering)
	return round(offering.get_real_price() * MASK_BARTER_CUT)

/datum/action/cooldown/spell/mask/barter/cast(obj/item/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || QDELETED(cast_on))
		return
	var/payout = barter_payout(cast_on)
	new /obj/effect/temp_visual/small_smoke/halfsecond(get_turf(cast_on))
	caster.visible_message(span_notice("[cast_on] sinks into [caster]'s shadow, and coins clink in [caster.p_their()] purse."), span_notice("Mask takes [cast_on] and names its worth: [payout] amns."))
	playsound(caster, 'sound/misc/coindispense.ogg', 50, TRUE)
	qdel(cast_on)
	add_mammons_to_atom(caster, payout)

/datum/action/cooldown/spell/mask/equalize
	name = "Thief's Scales"
	desc = "Weigh yourself against an adjacent foe. In every stat where they exceed you, you rise to their level and they lose half the difference, rounded up, for three minutes."
	button_icon_state = "equalize"
	sound = 'sound/magic/soulsteal.ogg'
	invocation = "What you have more of, Mask weighs out to me! Now we are even!"
	invocation_ru = "Чего у тебя больше, Маск отвесит мне! Теперь мы квиты!"
	cast_range = 1
	cooldown_time = 6 MINUTES
	spell_cost = 40

/datum/action/cooldown/spell/mask/equalize/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isliving(cast_on) && cast_on != owner

/datum/action/cooldown/spell/mask/equalize/before_cast(mob/living/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	if(cast_on.stat == DEAD)
		to_chat(owner, span_warning("The dead have nothing left to weigh."))
		return . | SPELL_CANCEL_CAST
	if(refuse_soulless(cast_on))
		return . | SPELL_CANCEL_CAST
	if(!length(stat_gaps(owner, cast_on)))
		to_chat(owner, span_warning("[cast_on] is no richer than me in anything. Mask sees no profit here."))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/mask/equalize/proc/stat_gaps(mob/living/caster, mob/living/rival)
	var/static/list/weighed_stats = list(
		STAT_STRENGTH,
		STAT_PERCEPTION,
		STAT_ENDURANCE,
		STAT_CONSTITUTION,
		STAT_INTELLIGENCE,
		STAT_SPEED,
		STAT_FORTUNE,
	)
	var/list/gaps = list()
	for(var/stat in weighed_stats)
		var/gap = nulltozero(GET_MOB_ATTRIBUTE_VALUE(rival, stat)) - nulltozero(GET_MOB_ATTRIBUTE_VALUE(caster, stat))
		if(gap > 0)
			gaps[stat] = gap
	return gaps

/datum/action/cooldown/spell/mask/equalize/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || countered(cast_on))
		return
	var/list/gaps = stat_gaps(caster, cast_on)
	if(!length(gaps))
		return
	var/list/lost = list()
	var/list/stat_names = list()
	for(var/stat in gaps)
		lost[stat] = -CEILING(gaps[stat] / 2, 1)
		var/datum/attribute/attribute = GET_ATTRIBUTE_DATUM(stat)
		stat_names += attribute?.name
	caster.apply_status_effect(/datum/status_effect/buff/mask_equalized, null, gaps)
	cast_on.apply_status_effect(/datum/status_effect/debuff/mask_equalized, null, lost)
	glint(caster)
	glint(cast_on)
	caster.visible_message(span_warning("[caster] presses a coin to [cast_on]'s brow and names a price. Something passes between them."), span_notice("Mask tips the scales: I take [english_list(stat_names)] from [cast_on]."))
	to_chat(cast_on, span_userdanger("Something of mine is weighed... and taken."))

/datum/status_effect/buff/mask_equalized
	id = "mask_equalized_buff"
	alert_type = /atom/movable/screen/alert/status_effect/buff/mask_equalized
	duration = MASK_EQUALIZE_DURATION

/datum/status_effect/buff/mask_equalized/on_creation(mob/living/new_owner, duration_override, list/stat_changes)
	effectedstats = stat_changes ? stat_changes.Copy() : list()
	return ..()

/datum/status_effect/debuff/mask_equalized
	id = "mask_equalized_debuff"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/mask_equalized
	duration = MASK_EQUALIZE_DURATION

/datum/status_effect/debuff/mask_equalized/on_creation(mob/living/new_owner, duration_override, list/stat_changes)
	effectedstats = stat_changes ? stat_changes.Copy() : list()
	return ..()

/atom/movable/screen/alert/status_effect/buff/mask_equalized
	name = "Equalized"
	desc = "I carry what was theirs. Mask tipped the scales my way."

/atom/movable/screen/alert/status_effect/debuff/mask_equalized
	name = "Weighed"
	desc = "A thief weighed me against themselves, and Mask took the difference."

/datum/action/cooldown/spell/mask/anastasis
	name = "Rekindled Exchange"
	desc = "Stand over a dead soul for five seconds and pay 50 amns to buy it back from the dark. The body must be whole, the soul must agree, and it returns weak and gasping."
	button_icon_state = "revival"
	invocation = "Mask, buy this soul back from the dark!"
	invocation_ru = "Маск, выкупи эту душу из тьмы!"
	cast_range = 1
	cooldown_time = 2 MINUTES
	spell_cost = 60

/datum/action/cooldown/spell/mask/anastasis/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return ishuman(cast_on)

/datum/action/cooldown/spell/mask/anastasis/before_cast(mob/living/carbon/human/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	if(!can_buy_back(cast_on))
		return . | SPELL_CANCEL_CAST
	var/mob/soul = cast_on.client ? cast_on : cast_on.get_ghost(TRUE, TRUE)
	if(soul)
		to_chat(owner, span_notice("I name a price for [cast_on]'s soul and wait for an answer..."))
		if(tgui_alert(soul, "Mask offers to buy your soul back for [MASK_EXCHANGE_PRICE] amns. Return?", "Rekindled Exchange", list("Return", "Stay dead"), timeout = MASK_EXCHANGE_PROMPT_TIME) != "Return")
			if(!QDELETED(owner))
				to_chat(owner, span_warning("The soul refuses the deal."))
			return . | SPELL_CANCEL_CAST
		if(QDELETED(src) || QDELETED(owner) || get_dist(owner, cast_on) > cast_range || !can_buy_back(cast_on))
			return . | SPELL_CANCEL_CAST
	owner.visible_message(span_notice("[owner] kneels over [cast_on] and begins to haggle with the dark in a hushed voice..."), span_notice("I begin to haggle with the dark for [cast_on]'s soul. I must not move."))
	if(!do_after(owner, MASK_EXCHANGE_HAGGLE_TIME, cast_on))
		to_chat(owner, span_warning("The dark turns away from the bargain."))
		return . | SPELL_CANCEL_CAST
	if(QDELETED(src) || QDELETED(owner) || !can_cast_spell(feedback = TRUE) || get_dist(owner, cast_on) > cast_range || !can_buy_back(cast_on))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/mask/anastasis/proc/can_buy_back(mob/living/carbon/human/cast_on)
	if(QDELETED(cast_on))
		return FALSE
	if(cast_on.stat != DEAD)
		to_chat(owner, span_warning("Mask does not trade for the living."))
		return FALSE
	if(refuse_soulless(cast_on))
		return FALSE
	if(cast_on.mob_biotypes & MOB_UNDEAD)
		to_chat(owner, span_warning("This one already owes a darker creditor."))
		return FALSE
	if(cast_on.get_lux_status() != LUX_HAS_LUX)
		to_chat(owner, span_warning("There is no lux left in this body for Mask to buy."))
		return FALSE
	if(HAS_TRAIT(cast_on, TRAIT_NECRA_CURSE))
		to_chat(owner, span_warning("Jergal holds this one too tightly to sell."))
		return FALSE
	for(var/obj/item/bodypart/bodypart as anything in cast_on.bodyparts)
		if(bodypart.skeletonized || HAS_TRAIT(bodypart, TRAIT_ROTTEN))
			to_chat(owner, span_warning("Mask does not buy back rotten goods."))
			return FALSE
	if(!cast_on.can_be_revived())
		to_chat(owner, span_warning("This body is too broken to hold a soul, whatever the price."))
		return FALSE
	if(get_mammons_in_atom(owner) < MASK_EXCHANGE_PRICE)
		to_chat(owner, span_warning("I lack the [MASK_EXCHANGE_PRICE] amns this exchange costs."))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/mask/anastasis/cast(mob/living/carbon/human/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || QDELETED(cast_on))
		return
	if(!pay_amns(caster, MASK_EXCHANGE_PRICE))
		to_chat(caster, span_warning("My purse comes up short at the last moment."))
		return
	if(!cast_on.revive())
		add_mammons_to_atom(caster, MASK_EXCHANGE_PRICE)
		to_chat(caster, span_warning("The dark keeps [cast_on]. Mask returns my coin."))
		return
	if(cast_on.health > HALFWAYCRITDEATH)
		cast_on.adjustOxyLoss(cast_on.health - HALFWAYCRITDEATH)
	ADJUSTBRAINLOSS(cast_on, -100)
	cast_on.reagents.add_reagent(/datum/reagent/medicine/atropine, 20)
	cast_on.grab_ghost(force = TRUE, grab_spirit = TRUE)
	cast_on.adjust_bloodvolume(BLOOD_VOLUME_OKAY, BLOOD_VOLUME_OKAY)
	cast_on.apply_status_effect(/datum/status_effect/debuff/revive)
	cast_on.remove_client_colour(/datum/client_colour/monochrome/death)
	cast_on.emote("breathgasp")
	glint(cast_on)
	playsound(cast_on, 'sound/misc/coindispense.ogg', 60, TRUE)
	caster.visible_message(span_notice("[caster] lays [MASK_EXCHANGE_PRICE] amns on [cast_on]'s chest. The coins blacken and vanish, and [cast_on] draws a ragged breath."), span_notice("Mask accepts [MASK_EXCHANGE_PRICE] amns and sells [cast_on] back to the living."))

/datum/action/cooldown/spell/mask/churn
	name = "Burning Greed"
	desc = "Set the coins of a human within three tiles burning with their own greed. The more amns they carry, the worse it burns, but greed wounds and never kills."
	button_icon_state = "churnwealthy"
	sound = 'sound/magic/churn.ogg'
	invocation = "Your purse burns with your greed! Mask collects!"
	invocation_ru = "Твой кошель горит твоей алчностью! Маск взыскивает!"
	cast_range = 3
	cooldown_time = 10 MINUTES
	spell_cost = 60

/datum/action/cooldown/spell/mask/churn/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return ishuman(cast_on) && cast_on != owner

/datum/action/cooldown/spell/mask/churn/before_cast(mob/living/carbon/human/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	if(cast_on.stat == DEAD)
		to_chat(owner, span_warning("The dead have no greed left to burn."))
		return . | SPELL_CANCEL_CAST
	if(refuse_soulless(cast_on))
		return . | SPELL_CANCEL_CAST
	if(get_mammons_in_atom(cast_on) < MASK_CHURN_MIN_PURSE)
		to_chat(owner, span_info("[cast_on] carries no wealth to hold against [cast_on.p_them()]."))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/mask/churn/cast(mob/living/carbon/human/cast_on)
	. = ..()
	if(countered(cast_on))
		return
	var/burn = clamp(round(get_mammons_in_atom(cast_on) / MASK_CHURN_AMNS_PER_BURN), MASK_CHURN_MIN_BURN, MASK_CHURN_MAX_BURN)
	burn = min(burn, cast_on.health - HEALTH_THRESHOLD_CRIT - MASK_CHURN_SPARED_HEALTH)
	glint(cast_on)
	if(burn <= 0)
		cast_on.visible_message(span_warning("[cast_on]'s coins glow hot, then dim. Mask leaves the broken alone."), span_warning("My purse glows hot against me, then cools. Mask has taken enough from me today."))
		return
	cast_on.adjustFireLoss(burn)
	cast_on.visible_message(span_danger("[cast_on]'s coins flare white-hot, searing [cast_on.p_them()] with the weight of [cast_on.p_their()] greed!"), span_userdanger("My purse turns to burning coals! Every coin I hoarded scalds me!"))

/datum/action/cooldown/spell/mask/raze
	name = "Raze"
	desc = "Exhale a cone of stolen fire in the direction you face, scorching everyone within three tiles in front of you. Fellow bandits are spared."
	button_icon_state = "breath"
	sound = 'sound/magic/fireball.ogg'
	invocation = "Stolen fire, burn them all! Mask, let it rise!"
	invocation_ru = "Краденый огонь, сожги их всех! Маск, пусть он вырвется!"
	click_to_activate = FALSE
	cooldown_time = 2 MINUTES
	spell_cost = 30

/datum/action/cooldown/spell/mask/raze/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return
	caster.visible_message(span_danger("[caster] sharply exhales, breathing out a cone of stolen fire!"))
	for(var/mob/living/victim in oview(MASK_RAZE_RANGE, caster))
		if(victim.stat == DEAD || !in_cone(caster, victim) || !mask_target_is_player(victim))
			continue
		if(victim.mind?.has_antag_datum(/datum/antagonist/bandit))
			continue
		new /obj/effect/temp_visual/fire(get_turf(victim))
		if(countered(victim))
			continue
		victim.adjustFireLoss(MASK_RAZE_BURN)
		to_chat(victim, span_userdanger("I am scorched by stolen fire!"))

/datum/action/cooldown/spell/mask/raze/proc/in_cone(mob/living/caster, atom/victim)
	var/dx = victim.x - caster.x
	var/dy = victim.y - caster.y
	var/forward
	var/side
	switch(caster.dir)
		if(NORTH)
			forward = dy
			side = dx
		if(SOUTH)
			forward = -dy
			side = dx
		if(EAST)
			forward = dx
			side = dy
		if(WEST)
			forward = -dx
			side = dy
		else
			return FALSE
	return forward > 0 && abs(side) <= forward

/datum/action/cooldown/spell/mask/masquerade
	name = "Masquerade"
	desc = "Everyone you can reach within five tiles wears a bandit's hood and mask, and Mask shuffles the deck: they all trade places. For a minute their names and voices are a bandit's, and no one can change face or shape."
	button_icon_state = "spell1"
	sound = 'sound/magic/swap.ogg'
	invocation = "Every face a mask, every place a lie! Mask, shuffle the deck!"
	invocation_ru = "Каждое лицо — маска, каждое место — ложь! Маск, тасуй колоду!"
	click_to_activate = FALSE
	cooldown_time = 5 MINUTES
	spell_cost = 50

/datum/action/cooldown/spell/mask/masquerade/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return
	caster.visible_message(span_warning("[caster] flicks a gilded coin into the air. When it lands, every face around wears the same bandit's mask, and no one stands where they stood."))
	var/turf/center = get_turf(caster)
	var/list/masked = list()
	for(var/mob/living/carbon/human/guest in view(MASK_MASQUERADE_RANGE, caster))
		if(guest.stat == DEAD || !isturf(guest.loc) || !mask_target_is_player(guest))
			continue
		if(guest != caster && !within_reach(center, guest.loc))
			continue
		if(countered(guest))
			continue
		if(guest.apply_status_effect(/datum/status_effect/mask_masquerade))
			masked += guest
	shuffle_places(masked)

/datum/action/cooldown/spell/mask/masquerade/proc/within_reach(turf/origin, turf/destination)
	for(var/turf/step as anything in get_line(origin, destination))
		if(step == origin || step == destination)
			continue
		if(step.is_blocked_turf(exclude_mobs = TRUE))
			return FALSE
	return TRUE

/datum/action/cooldown/spell/mask/masquerade/proc/shuffle_places(list/masked)
	var/list/movers = list()
	for(var/mob/living/carbon/human/guest as anything in masked)
		if(!guest.buckled && isturf(guest.loc))
			movers += guest
	if(length(movers) < 2)
		return
	shuffle_inplace(movers)
	var/list/spots = list()
	for(var/mob/living/carbon/human/guest as anything in movers)
		spots += guest.loc
	for(var/i in 1 to length(movers))
		var/mob/living/carbon/human/guest = movers[i]
		var/turf/spot = spots[(i % length(movers)) + 1]
		new /obj/effect/temp_visual/small_smoke/halfsecond(guest.loc)
		do_teleport(guest, spot, no_effects = TRUE, channel = TELEPORT_CHANNEL_MAGIC)
		new /obj/effect/temp_visual/small_smoke/halfsecond(spot)

/datum/status_effect/mask_masquerade
	id = "mask_masquerade"
	duration = MASK_MASQUERADE_DURATION
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = /atom/movable/screen/alert/status_effect/buff/mask_masquerade
	var/applied = FALSE
	var/list/disguise_overlays

/datum/status_effect/mask_masquerade/on_apply()
	. = ..()
	if(!. || !ishuman(owner) || HAS_TRAIT(owner, TRAIT_ANTIMAGIC))
		return FALSE
	var/mob/living/carbon/human/masked = owner
	ADD_TRAIT(masked, TRAIT_MASK_MASQUERADE, id)
	disguise_overlays = build_disguise(masked)
	masked.add_overlay(disguise_overlays)
	masked.name = masked.get_visible_name()
	RegisterSignal(masked, COMSIG_MOB_BEFORE_SPELL_CAST, PROC_REF(forbid_change))
	RegisterSignal(masked, SIGNAL_ADDTRAIT(TRAIT_ANTIMAGIC), PROC_REF(break_disguise))
	applied = TRUE
	to_chat(masked, span_notice("A bandit's hood and mask settle over me. For now I am no one, and Mask will let me be no one else."))
	return TRUE

/datum/status_effect/mask_masquerade/on_remove()
	. = ..()
	UnregisterSignal(owner, list(COMSIG_MOB_BEFORE_SPELL_CAST, SIGNAL_ADDTRAIT(TRAIT_ANTIMAGIC)))
	if(!applied)
		return
	var/mob/living/carbon/human/masked = owner
	REMOVE_TRAIT(masked, TRAIT_MASK_MASQUERADE, id)
	masked.cut_overlay(disguise_overlays)
	disguise_overlays = null
	masked.name = masked.get_visible_name()
	to_chat(masked, span_notice("The bandit's mask dissolves into shadow. My face and my voice are my own again."))

/datum/status_effect/mask_masquerade/proc/break_disguise(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	source.visible_message(span_warning("A bandit's mask cracks like cheap gilt and falls away!"))
	qdel(src)

/datum/status_effect/mask_masquerade/proc/build_disguise(mob/living/carbon/human/masked)
	. = list()
	if(!masked.get_bodypart(BODY_ZONE_HEAD))
		return
	var/list/offsets = masked.get_offset_features()
	var/obj/item/bodypart/taur/taur_part = masked.get_bodypart(BODY_ZONE_TAUR)
	var/taur_offset = taur_part?.body_offset_y
	var/obj/item/clothing/head/roguehood/hood = new
	var/mutable_appearance/hood_overlay = hood.build_worn_icon(age = masked.age, default_layer = HEAD_LAYER, default_icon_file = 'icons/roguetown/clothing/onmob/head.dmi')
	qdel(hood)
	if(hood_overlay)
		hood_overlay.color = MASK_MASQUERADE_HOOD_COLOR
		. += place_disguise(hood_overlay, HEAD_LAYER, LAZYACCESS(offsets, OFFSET_HEAD), taur_offset)
	var/obj/item/clothing/face/facemask/steel/mask = new
	var/mutable_appearance/mask_overlay = mask.build_worn_icon(default_layer = MASK_LAYER, default_icon_file = 'icons/roguetown/clothing/onmob/masks.dmi')
	qdel(mask)
	if(mask_overlay)
		. += place_disguise(mask_overlay, MASK_LAYER, LAZYACCESS(offsets, OFFSET_FACEMASK), taur_offset)

/datum/status_effect/mask_masquerade/proc/place_disguise(mutable_appearance/disguise, slot_layer, list/offset, taur_offset)
	disguise.layer = -(slot_layer - 0.5)
	if(offset)
		disguise.pixel_x += offset[1]
		disguise.pixel_y += offset[2]
	if(taur_offset)
		disguise.pixel_y += taur_offset
	return disguise

/datum/status_effect/mask_masquerade/proc/forbid_change(mob/living/source, datum/action/cooldown/spell/spell, atom/cast_on)
	SIGNAL_HANDLER
	var/static/list/changing_spells = typecacheof(list(
		/datum/action/cooldown/spell/mimicry,
		/datum/action/cooldown/spell/undirected/ooze_reshape,
		/datum/action/cooldown/spell/undirected/shapeshift,
		/datum/action/cooldown/spell/undirected/werewolf_form,
	))
	if(!is_type_in_typecache(spell, changing_spells))
		return NONE
	to_chat(source, span_warning("Mask's masquerade holds my face and shape. I cannot change them now."))
	return SPELL_CANCEL_CAST

/atom/movable/screen/alert/status_effect/buff/mask_masquerade
	name = "Masquerade"
	desc = "A bandit's hood and mask hide my face and voice. Mask will not let me change either until the masquerade ends."

/mob/living/carbon/human/get_visible_name(if_none = "Unknown", list/html_tags)
	if(HAS_TRAIT(src, TRAIT_MASK_MASQUERADE))
		return MASK_MASQUERADE_ALIAS
	return ..()

/mob/living/carbon/human/get_face_name(if_no_face = "Unknown", list/html_tags, include_honoraries = TRUE)
	if(HAS_TRAIT(src, TRAIT_MASK_MASQUERADE))
		return if_no_face
	return ..()

/mob/living/carbon/human/GetVoice()
	if(HAS_TRAIT(src, TRAIT_MASK_MASQUERADE))
		return MASK_MASQUERADE_ALIAS
	return ..()

/mob/living/carbon/human/get_alt_name()
	if(HAS_TRAIT(src, TRAIT_MASK_MASQUERADE))
		return null
	return ..()

/datum/action/cooldown/spell/mending
	name = "Mending"
	desc = "Concentrate for four seconds to mend an item in reach or the armor worn by a living target. The repair scales with your Intelligence."
	button_icon_state = "mending"
	var/invocation_ru
	invocation = "Reficio!"
	invocation_ru = "Почини!"
	invocation_type = INVOCATION_SHOUT
	spell_type = SPELL_STAMINA
	spell_cost = 10
	cast_range = 1
	cooldown_time = 20 SECONDS
	charge_required = FALSE
	click_to_activate = TRUE
	self_cast_possible = TRUE

/datum/action/cooldown/spell/mending/invocation(mob/living/invoker)
	invocation = (get_preferred_ui_language(invoker) == "ru" && invocation_ru) ? invocation_ru : initial(invocation)
	. = ..()

/datum/action/cooldown/spell/mending/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isitem(cast_on) || isliving(cast_on)

/datum/action/cooldown/spell/mending/proc/mendable(obj/item/item)
	return item.anvilrepair || item.sewrepair

/datum/action/cooldown/spell/mending/proc/needs_mending(obj/item/item)
	return item.uses_integrity && item.get_integrity() < item.max_integrity

/datum/action/cooldown/spell/mending/proc/mend_targets(atom/cast_on)
	var/list/targets = list()
	if(isitem(cast_on))
		var/obj/item/item = cast_on
		if(mendable(item) && needs_mending(item))
			targets += item
		return targets
	var/mob/living/wearer = cast_on
	for(var/obj/item/worn as anything in wearer.get_equipped_items())
		if(mendable(worn) && needs_mending(worn))
			targets += worn
	return targets

/datum/action/cooldown/spell/mending/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	if(isliving(cast_on) && !mask_target_is_player(cast_on))
		to_chat(owner, span_warning("I can only mend what a living soul wears."))
		return . | SPELL_CANCEL_CAST
	if(!length(mend_targets(cast_on)))
		if(!isitem(cast_on))
			to_chat(owner, span_info("[cast_on] wears nothing that magic can mend."))
		else if(mendable(cast_on))
			to_chat(owner, span_info("[cast_on] appears to be in perfect condition."))
		else
			to_chat(owner, span_warning("Not even magic can mend this item!"))
		return . | SPELL_CANCEL_CAST
	owner.visible_message(span_notice("[owner] begins to concentrate on [cast_on]..."), span_notice("I begin to concentrate on [cast_on]..."))
	if(!do_after(owner, 4 SECONDS, cast_on))
		to_chat(owner, span_warning("My concentration breaks!"))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/mending/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return
	var/bonus = clamp(nulltozero(GET_MOB_ATTRIBUTE_VALUE(caster, STAT_INTELLIGENCE)) * 0.01, 0.01, 0.9)
	for(var/obj/item/item as anything in mend_targets(cast_on))
		item.repair_damage(item.max_integrity * (0.2 + bonus))
	caster.visible_message(span_info("[cast_on] glows in a faint mending light."))
	playsound(cast_on, 'sound/magic/mending.ogg', 35, TRUE, -2)

/obj/item/book/mask_litany
	name = "litany of miracles"
	desc = "A litany of the Mask's miracles. Read it to learn what each miracle does."
	icon_state = "basic_book_1"
	unique = TRUE
	override_find_book = TRUE

/obj/item/book/mask_litany/read(mob/user)
	if(!open)
		to_chat(user, span_info("Open me first."))
		return FALSE
	if(!user.client || !user.hud_used)
		return
	if(!user.hud_used.reads)
		return
	if(!user.can_read(src))
		user.adjust_experience(/datum/attribute/skill/misc/reading, 4, FALSE)
		return
	if(!in_range(user, src) && !isobserver(user))
		return span_warning("You're too far away to read it.")
	var/language = get_preferred_ui_language(user)
	send_miracle_icons(user)
	user << browse("<!DOCTYPE html><html lang='[language]'><meta charset='UTF-8'><head><style type='text/css'>[litany_style()]</style></head><body>[litany_body(language)]</body></html>", "window=reading;size=1000x700;can_close=1;can_minimize=1;can_maximize=1;can_resize=1;titlebar=1")
	onclose(user, "reading", src)
	SEND_SIGNAL(user, COMSIG_BOOK_READ)

/obj/item/book/mask_litany/proc/send_miracle_icons(mob/user)
	var/list/sprites = list(
		"mask_amnnite.png" = /datum/action/cooldown/spell/mask/amnnite,
		"mask_transact.png" = /datum/action/cooldown/spell/mask/transact,
		"mask_barter.png" = /datum/action/cooldown/spell/mask/barter,
		"mask_equalize.png" = /datum/action/cooldown/spell/mask/equalize,
		"mask_anastasis.png" = /datum/action/cooldown/spell/mask/anastasis,
		"mask_churn.png" = /datum/action/cooldown/spell/mask/churn,
		"mask_raze.png" = /datum/action/cooldown/spell/mask/raze,
		"mask_masquerade.png" = /datum/action/cooldown/spell/mask/masquerade,
		"mask_mending.png" = /datum/action/cooldown/spell/mending,
	)
	for(var/sprite_name in sprites)
		var/datum/action/cooldown/spell/spell_type = sprites[sprite_name]
		user << browse_rsc(icon(initial(spell_type.button_icon), initial(spell_type.button_icon_state)), sprite_name)

/obj/item/book/mask_litany/proc/litany_style()
	return file2text('modular_rmh/html/mask_litany.css')

/obj/item/book/mask_litany/proc/litany_body(language)
	if(language == "ru")
		return {"<article class='mask-book'>
<header class='mask-chapter-header'>
<span class='mask-sigil'>❖ Повелитель Теней ❖</span>
<h1 class='mask-chapter-title'>Литания о чудесах</h1>
<p class='mask-subtitle'>Слова, которые Маск слышит из тени</p>
</header>
<section class='mask-prose'>
<p><span class='mask-dropcap'>Ч</span>удо не просит молитвы, только крика и готовности платить. Ниже девять чудес: удар, сделка или ложь. Маск торгует лишь с теми, у кого есть душа, а бездушные твари ему неинтересны. Любая антимагия отводит его трюки. Читай внимательно, прежде чем кричать.</p>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_amnnite.png'>Амнните</h2>
<p>Швырни в соседнего врага до 100 амнов. Монеты заберёт Маск, а удар ляжет с силой уплаченной цены.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_transact.png'>Позолоченная сделка</h2>
<p>Продай Маску предмет из руки за раны соседнего союзника. Вещь рассыпается золотым пеплом, а половина её цены затягивает раны.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_barter.png'>Бартер</h2>
<p>Пять секунд стой неподвижно и торгуйся с тенями за соседний предмет. Маск забирает свою долю и платит остальное амнами. В бою Маск не торгуется: боевой режим, рана, шаг или поворот срывают сделку. Ключи и неразрушимые реликвии он не скупает.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_equalize.png'>Воровские весы</h2>
<p>Взвесь себя против соседнего врага. В каждой характеристике, где он сильнее, ты поднимаешься до его уровня, а он теряет половину разницы с округлением вверх, на три минуты. Если он ни в чём тебя не превосходит, Маск не станет торговать.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_anastasis.png'>Возожжённый обмен</h2>
<p>Пять секунд не двигайся над мёртвым и заплати 50 амнов, чтобы выкупить его душу из тьмы. Тело должно быть целым и не гнить, а душа — согласиться. Она вернётся слабой и задыхающейся. Если тьма откажет, Маск вернёт монеты.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_churn.png'>Жгучая алчность</h2>
<p>Подожги монеты человека в трёх клетках его же алчностью. Чем больше амнов при нём, тем сильнее ожог, но алчность ранит и никогда не убивает.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_raze.png'>Испепеление</h2>
<p>Выдохни конус краденого огня в направлении взгляда. Все в трёх клетках впереди получают ожоги, кроме своих бандитов.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_masquerade.png'>Маскарад</h2>
<p>Каждый, до кого ты дотянешься в пяти клетках, надевает капюшон и маску бандита, а Маск тасует колоду: все меняются местами. Минуту их имя и голос — бандитские, и никто не может сменить облик.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_mending.png'>Починка</h2>
<p>Сосредоточься четыре секунды, чтобы починить предмет рядом или броню на живой цели. Сила починки растёт с интеллектом.</p>
</section>
</section>
<blockquote class='mask-quote'>
«Золото бьёт без промаха и никогда не спрашивает, чей был карман.»
<cite>— Изречение Ночного Хода</cite>
</blockquote>
<details class='mask-secret'>
<summary>Скрытая приписка на полях (нажмите, чтобы открыть)</summary>
<p>Кто дочитал до этой строки, тот знает: Маск не дарит даром. Амны возвращаются в карман тогда, когда их уже не ждёшь.</p>
</details>
<footer class='mask-footer'>
<span class='mask-footer-left'>Догмат Тени</span>
<div class='mask-clear'></div>
</footer>
<a href='byond://?src=[REF(src)];close=1' class='mask-close'>Закрыть</a>
</article>"}
	return {"<article class='mask-book'>
<header class='mask-chapter-header'>
<span class='mask-sigil'>❖ Lord of Shadows ❖</span>
<h1 class='mask-chapter-title'>Litany of Miracles</h1>
<p class='mask-subtitle'>Words the Mask hears from the shadows</p>
</header>
<section class='mask-prose'>
<p><span class='mask-dropcap'>S</span>hadows ask no prayer, only a shout and a willingness to pay. Below are nine miracles: a strike, a deal or a lie. Mask deals only with those who have a soul; soulless beasts are beneath his notice. Any antimagic turns his tricks aside. Read carefully before you shout.</p>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_amnnite.png'>Amnnite</h2>
<p>Hurl up to 100 amns at an adjacent foe. Mask keeps the coins, and the blow lands as hard as the price you paid.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_transact.png'>Gilded Bargain</h2>
<p>Sell the item in your hand to Mask for an adjacent ally's wounds. The item crumbles into gilded ash, and half its worth closes their cuts.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_barter.png'>Barter</h2>
<p>Stand still and haggle with the shadows over an adjacent item for five seconds. Mask keeps a cut and pays the rest in amns. Mask does not haggle in battle: combat mode, a wound, a step or a turn breaks the deal. He will not fence keys or indestructible relics.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_equalize.png'>Thief's Scales</h2>
<p>Weigh yourself against an adjacent foe. In every stat where they exceed you, you rise to their level and they lose half the difference, rounded up, for three minutes. If they exceed you in nothing, Mask will not deal.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_anastasis.png'>Rekindled Exchange</h2>
<p>Stand over the dead for five seconds and pay 50 amns to buy their soul back from the dark. The body must be whole and unrotten, and the soul must agree. It returns weak and gasping. If the dark refuses, Mask returns your coin.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_churn.png'>Burning Greed</h2>
<p>Set the coins of a human within three tiles burning with their own greed. The more amns they carry, the worse it burns, but greed wounds and never kills.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_raze.png'>Raze</h2>
<p>Exhale a cone of stolen fire in the direction you face, scorching everyone within three tiles in front of you. Fellow bandits are spared.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_masquerade.png'>Masquerade</h2>
<p>Everyone you can reach within five tiles wears a bandit's hood and mask, and Mask shuffles the deck: they all trade places. For a minute their names and voices are a bandit's, and no one can change face or shape.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_mending.png'>Mending</h2>
<p>Concentrate for four seconds to mend an item in reach or the armor worn by a living target. The repair scales with your Intelligence.</p>
</section>
</section>
<blockquote class='mask-quote'>
«Gold strikes true, and never asks whose pocket it came from.»
<cite>— Saying of the Night Walk</cite>
</blockquote>
<details class='mask-secret'>
<summary>Hidden note in the margin (click to open)</summary>
<p>Whoever reads this far knows: the Mask gives nothing for free. Amns return to your pocket when you no longer expect them.</p>
</details>
<footer class='mask-footer'>
<span class='mask-footer-left'>Dogma of Shadows</span>
<div class='mask-clear'></div>
</footer>
<a href='byond://?src=[REF(src)];close=1' class='mask-close'>Close</a>
</article>"}

#undef MASK_AMNNITE_MIN_PURSE
#undef MASK_AMNNITE_MAX_INVEST
#undef MASK_TRANSACT_MIN_VALUE
#undef MASK_BARTER_CUT
#undef MASK_BARTER_HAGGLE_TIME
#undef MASK_EQUALIZE_DURATION
#undef MASK_EXCHANGE_PRICE
#undef MASK_EXCHANGE_PROMPT_TIME
#undef MASK_EXCHANGE_HAGGLE_TIME
#undef MASK_CHURN_MIN_PURSE
#undef MASK_CHURN_AMNS_PER_BURN
#undef MASK_CHURN_MIN_BURN
#undef MASK_CHURN_MAX_BURN
#undef MASK_CHURN_SPARED_HEALTH
#undef MASK_RAZE_RANGE
#undef MASK_RAZE_BURN
#undef MASK_MASQUERADE_RANGE
#undef MASK_MASQUERADE_DURATION
#undef MASK_MASQUERADE_ALIAS
#undef MASK_MASQUERADE_HOOD_COLOR
#undef MASK_GOLD_COLOR
#undef TRAIT_MASK_MASQUERADE
