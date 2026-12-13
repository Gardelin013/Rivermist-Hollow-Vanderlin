// Succubus antagonist core

/datum/antagonist/succubus
	name = "Succubus"
	roundend_category = "Other Villains"
	antagpanel_category = "Villain"
	job_rank = ROLE_SUCCUBUS
	innate_traits = list(
		TRAIT_IDENTITY_SHIFTING,
		TRAIT_LUSTFUL_STAMINA
	)
	var/essence = 0
	var/essence_cap = SUCCUBUS_ESSENCE_CAP_BASE
	/// Partner ID from get_succubus_partner_id() -> climaxes harvested (novelty decay input)
	var/list/partner_harvests = list()
	/// Ckeys of distinct partners whose climax fed me; shown on the status tab and speeds the essence trickle
	var/list/partner_ckeys = list()
	/// Same-tick dedupe: the climax pipeline fires once per producing organ
	var/datum/mind/last_harvest_mind
	var/last_harvest_time = -1
	/// Partner ID -> fluid units absorbed (per-originator decay input)
	var/list/reagent_units_absorbed = list()
	/// Patron the body followed before Asmodeus claimed it, restored on removal
	var/previous_patron_type
	COOLDOWN_DECLARE(passive_essence_cooldown)

/datum/antagonist/succubus/greet()
	to_chat(owner.current, span_userdanger("I hunger, and this town is a banquet. I must feed on their lust — carefully, sweetly, unseen."))
	to_chat(owner.current, span_notice("My wardrobe of faces waits under RoleUnique: Weave Disguise wears a stored identity and the occupation it claims, Shed Disguise lets it fall away, Create Disguise shapes a new one, and Harem Whisper speaks to my thralls. Preferences → Demon Form Customization shapes my true flesh."))
	owner.announce_objectives()
	return ..()

/datum/antagonist/succubus/on_gain()
	initialize_demon_identity()
	forge_succubus_objectives()
	claim_succubus_patron()
	. = ..()
	grant_succubus_powers()

/datum/antagonist/succubus/on_removal()
	// Administrative removal cleans the Rift before reverting so the Open-state
	// tether cannot turn a cleanup path into a dramatic banishment.
	QDEL_NULL(active_disguise_editor)
	discard_active_rift()
	restore_starting_identity()
	remove_succubus_powers()
	restore_succubus_patron()
	return ..()

/datum/antagonist/succubus/apply_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/body = mob_override || owner?.current
	if(!istype(body))
		return
	body.add_faction(SUCCUBUS_FACTION_INFERNAL)
	add_verb(body, get_succubus_verbs())
	refresh_succubus_tier_effects(body)
	refresh_succubus_form_factions(body)

/datum/antagonist/succubus/remove_innate_effects(mob/living/mob_override)
	var/mob/living/body = mob_override || owner?.current
	if(istype(body))
		body.remove_faction(list(SUCCUBUS_FACTION_INFERNAL, SUCCUBUS_FACTION_TENTACLES))
		remove_verb(body, get_succubus_verbs())
		REMOVE_TRAITS_IN(body, SUCCUBUS_TIER_TRAIT)
		body.attributes?.remove_attribute_modifier(/datum/attribute_modifier/succubus_favor)
	return ..()

/datum/antagonist/succubus/proc/get_succubus_verbs()
	return list(
		/mob/living/carbon/human/proc/succubus_weave_disguise_verb,
		/mob/living/carbon/human/proc/succubus_shed_disguise_verb,
		/mob/living/carbon/human/proc/succubus_create_disguise_verb,
		/mob/living/carbon/human/proc/succubus_harem_whisper,
	)

/datum/antagonist/succubus/proc/claim_succubus_patron()
	var/mob/living/body = owner?.current
	if(!istype(body))
		return
	var/current_patron = istype(body.patron) ? body.patron.type : body.patron
	if(ispath(current_patron, /datum/patron/faerun/evil_gods/Asmodeus))
		return
	previous_patron_type = current_patron
	body.set_patron(/datum/patron/faerun/evil_gods/Asmodeus)

/datum/antagonist/succubus/proc/restore_succubus_patron()
	var/mob/living/body = owner?.current
	if(istype(body) && previous_patron_type)
		body.set_patron(previous_patron_type)
	previous_patron_type = null

/datum/attribute_modifier/succubus_favor
	variable = TRUE
	id = "succubus_favor"

/// Traits granted by favor tier. Infernal Sight and the presence powers are abilities, granted with the other tier abilities.
/datum/antagonist/succubus/proc/get_succubus_tier_traits(tier)
	. = list(TRAIT_POISON_RESILIENCE, TRAIT_DECEIVING_MEEKNESS, TRAIT_EMPATH)
	if(tier >= 2)
		. += list(TRAIT_COMBAT_AWARE, TRAIT_STEELHEARTED)
	if(tier >= 4)
		. += list(TRAIT_NOENERGY, TRAIT_SHOCKIMMUNE)

/// Reapplies tier traits and the tier stat and skill bonus; safe to call on every tier change.
/datum/antagonist/succubus/proc/refresh_succubus_tier_effects(mob/living/body)
	body = body || owner?.current
	if(!istype(body))
		return
	var/tier = get_succubus_contract_tier()
	REMOVE_TRAITS_IN(body, SUCCUBUS_TIER_TRAIT)
	for(var/trait in get_succubus_tier_traits(tier))
		ADD_TRAIT(body, trait, SUCCUBUS_TIER_TRAIT)
	var/stat_bonus = tier * SUCCUBUS_STAT_PER_TIER
	var/list/favor_bonus = list(
		STAT_SPEED = stat_bonus,
		STAT_PERCEPTION = stat_bonus,
		STAT_ENDURANCE = stat_bonus,
		STAT_INTELLIGENCE = stat_bonus,
	)
	// A zero bonus would turn an untrained skill into a trained one at zero, so only add real gains.
	var/skill_bonus = (tier - 1) * SUCCUBUS_SKILL_PER_TIER
	if(skill_bonus > 0)
		favor_bonus[/datum/attribute/skill/combat/unarmed] = skill_bonus
		favor_bonus[/datum/attribute/skill/combat/wrestling] = skill_bonus
	body.attributes?.add_or_update_variable_attribute_modifier(/datum/attribute_modifier/succubus_favor, TRUE, favor_bonus)

/// Novelty and partner counts follow the player, so a new character from the same player is not a fresh partner.
/proc/get_succubus_partner_id(datum/mind/partner_mind)
	if(!partner_mind)
		return null
	if(partner_mind.key)
		return ckey(partner_mind.key)
	return REF(partner_mind)

/// Trickles essence up to a low floor. The trickle never counts toward contract goals.
/datum/antagonist/succubus/on_life(mob/user)
	. = ..()
	if(!COOLDOWN_FINISHED(src, passive_essence_cooldown))
		return
	COOLDOWN_START(src, passive_essence_cooldown, SUCCUBUS_PASSIVE_ESSENCE_INTERVAL)
	var/mob/living/body = owner?.current
	if(!istype(body) || body.stat == DEAD)
		return
	var/trickle_limit = min(SUCCUBUS_PASSIVE_ESSENCE_FLOOR, essence_cap)
	if(essence >= trickle_limit)
		return
	var/partner_bonus = min(length(partner_ckeys), SUCCUBUS_PASSIVE_PARTNER_CAP) * SUCCUBUS_PASSIVE_PARTNER_BONUS
	essence = min(essence + round(SUCCUBUS_PASSIVE_ESSENCE_AMOUNT * (1 + partner_bonus), 0.1), trickle_limit)

/datum/antagonist/succubus/Destroy()
	QDEL_NULL(active_disguise_editor)
	discard_active_rift(refresh_objective = FALSE)
	for(var/datum/mind/imp_mind as anything in summoned_imp_minds)
		var/datum/antagonist/succubus_imp/imp_datum = imp_mind?.has_antag_datum(/datum/antagonist/succubus_imp)
		if(imp_datum?.mistress_mind == owner)
			imp_datum.mistress_mind = null
	summoned_imp_minds = null
	succubus_imp_offer_pending = FALSE
	QDEL_LIST(summoned_lusthounds)
	summoned_lusthounds = null
	QDEL_LIST(infernal_snares)
	infernal_snares = null
	QDEL_NULL(starting_form)
	QDEL_NULL(base_form)
	QDEL_LIST_ASSOC_VAL(stolen_forms)
	QDEL_LIST(created_forms)
	created_forms = null
	partner_harvests = null
	partner_ckeys = null
	last_harvest_mind = null
	reagent_units_absorbed = null
	// Team persists for roundend/thralls; just drop our reference
	harem = null
	return ..()

// grant_succubus_powers()/remove_succubus_powers() live in succubus_camouflage.dm

/datum/antagonist/succubus/proc/adjust_essence(amount)
	essence = clamp(essence + amount, 0, essence_cap)

/// COMSIG_MOB_GET_STATUS_TAB_ITEMS handler: essence readout in the Status tab
/datum/antagonist/succubus/proc/on_status_tab(datum/source, list/items)
	SIGNAL_HANDLER
	items += "Essence: [essence] / [essence_cap]"
	items += "Infernal Favor: Tier [get_succubus_contract_tier()]"
	items += "Partners: [length(partner_ckeys)]"
	items += "Marked prey: [get_marked_prey_text()]"

/// Called from the climax pipeline when someone climaxes with the succubus as partner.
/datum/antagonist/succubus/proc/harvest_from_climax(mob/living/carbon/human/partner, was_virgin_at_action_start = FALSE)
	if(!istype(partner) || !partner.mind || partner == owner?.current)
		return
	if(last_harvest_mind == partner.mind && last_harvest_time == world.time)
		return
	last_harvest_mind = partner.mind
	last_harvest_time = world.time
	var/mob/living/current_body = owner?.current
	if(is_succubus_consecrated(partner) || is_succubus_consecrated(current_body))
		if(current_body)
			to_chat(current_body, span_userdanger("The refuge's ward catches their release and burns it away before I can feed!"))
			revert_form(forced = TRUE)
		to_chat(partner, span_boldnotice("A clean warmth answers from the ward, leaving nothing hungry behind."))
		return
	var/partner_id = get_succubus_partner_id(partner.mind)
	var/harvest_count = partner_harvests[partner_id] || 0
	var/novelty = max(SUCCUBUS_NOVELTY_FLOOR, SUCCUBUS_NOVELTY_DECAY ** harvest_count)
	var/arousal_mult = 1
	var/partner_arousal = 0
	var/datum/component/arousal/arousal_comp = partner.GetComponent(/datum/component/arousal)
	if(arousal_comp)
		partner_arousal = arousal_comp.arousal
		arousal_mult += min(partner_arousal / SUCCUBUS_AROUSAL_BONUS_DIVISOR, SUCCUBUS_AROUSAL_BONUS_MAX)
	var/corruption_mult = get_corruption_multiplier(partner, was_virgin_at_action_start)
	var/gained = round(SUCCUBUS_ESSENCE_BASE_HARVEST * novelty * arousal_mult * corruption_mult)
	partner_harvests[partner_id] = harvest_count + 1
	adjust_essence(gained)
	partner.apply_succubus_harvest_depletion()
	if(owner?.current)
		to_chat(owner.current, span_love("Their release feeds me. (+[gained] essence, [essence]/[essence_cap])"))
	store_partner_form(partner)
	if(!partner.mind.key)
		return
	var/partner_ckey = ckey(partner.mind.key)
	partner_ckeys |= partner_ckey
	record_contract_progress(/datum/contract_goal/succubus/infernal_tithe, gained)
	if(current_contract)
		for(var/datum/contract_goal/succubus/varied_appetite/variety_goal in current_contract.goals)
			variety_goal.record_partner(partner_ckey)
	if(partner_arousal >= SUCCUBUS_CONTRACT_HIGH_AROUSAL)
		record_contract_progress(/datum/contract_goal/succubus/heightened_desire)
	if(!isnull(current_form_key))
		record_contract_progress(/datum/contract_goal/succubus/masked_feast)
	if(corruption_mult > 1)
		record_contract_progress(/datum/contract_goal/succubus/sacred_corruption)
	if(is_in_true_form())
		record_contract_progress(/datum/contract_goal/succubus/unmasked_hunger)

/// Trickle essence from absorbed cum/femcum; decay compounds per originator so
/// one donor can't be farmed as a bottomless keg.
/datum/antagonist/succubus/proc/harvest_from_reagent(datum/mind/donor, volume)
	if(volume <= 0)
		return
	var/decay = SUCCUBUS_NOVELTY_FLOOR // untraceable fluid is stale fluid
	var/donor_id = get_succubus_partner_id(donor)
	if(donor_id)
		var/absorbed = reagent_units_absorbed[donor_id] || 0
		decay = max(SUCCUBUS_NOVELTY_FLOOR, SUCCUBUS_REAGENT_DECAY ** (absorbed / SUCCUBUS_REAGENT_DECAY_UNIT))
		reagent_units_absorbed[donor_id] = absorbed + volume
	adjust_essence(round(SUCCUBUS_ESSENCE_PER_REAGENT_UNIT * volume * decay, 0.1))

/datum/antagonist/succubus/proc/get_corruption_multiplier(mob/living/carbon/human/partner, was_virgin_at_action_start = FALSE)
	var/corruption_multiplier = 1
	if(partner.IsWedded())
		corruption_multiplier = max(corruption_multiplier, SUCCUBUS_CORRUPTION_MARRIED)
	if(was_virgin_at_action_start)
		corruption_multiplier = max(corruption_multiplier, SUCCUBUS_CORRUPTION_VIRGIN)
	if(partner.mind?.assigned_role?.title in GLOB.succubus_clergy_roles)
		corruption_multiplier = max(corruption_multiplier, SUCCUBUS_CORRUPTION_CLERGY)
	return corruption_multiplier

GLOBAL_LIST_INIT(succubus_clergy_roles, list(
	"Chapel Acolyte",
	"Moon Priest",
	"Heart Priest",
	"Adventurer Cleric",
	"Adventurer Monk",
))
