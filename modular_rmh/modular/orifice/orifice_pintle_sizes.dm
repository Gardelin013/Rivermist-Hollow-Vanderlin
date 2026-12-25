// Size effects adapted from Ratwood #2962 and #3285. Saved lengths stay in the normal range.
#define TRAIT_MASSIVE_PINTLE "massive_pintle"
#define MASSIVE_PINTLE_LARGE_BUILD_PAIN_MULT 2
#define MASSIVE_PINTLE_SMALL_BUILD_PAIN_MULT 3
// Ratwood uses a 560-unit pool. Scale both the drain and the constitution floor.
#define MASSIVE_PINTLE_BLOOD_SCALE (BLOOD_VOLUME_NORMAL / 560)
#define MASSIVE_PINTLE_BLOOD_DRAIN (2 * MASSIVE_PINTLE_BLOOD_SCALE)
#define MASSIVE_PINTLE_AROUSAL_THRESHOLD 20
#define TINY_PINTLE_PARTNER_PLEASURE 0.5
#define MASSIVE_PINTLE_ENTRY_FAIL_CHANCE 20

/proc/get_pintle_size_label(length_cm)
	if(length_cm < PENIS_TINY_BELOW_CM)
		return "TINY"
	if(length_cm >= PENIS_LENGTH_MASSIVE_MIN)
		return "Massive"
	return find_key_by_value(PENIS_SIZES_BY_NAME, get_penis_visual_size(length_cm))

/proc/get_tiny_pintle_effects_text()
	return "Costs [TINY_PINTLE_STAMINA_COST] stamina per active cycle. Your partner receives [TINY_PINTLE_PARTNER_PLEASURE * 100]% pleasure. Your own pleasure is unchanged."

/// Old saves with the fixed-length quirk have no length field.
/proc/normalize_massive_pintle_length(value)
	if(!isnum(value))
		return PENIS_LENGTH_MASSIVE_MIN
	return clamp(round(value, 1), PENIS_LENGTH_MASSIVE_MIN, PENIS_LENGTH_MASSIVE_MAX)

/datum/preferences/proc/get_massive_pintle_length()
	if(!has_selected_quirk(/datum/quirk/neutral/massive_pintle))
		return null
	return normalize_massive_pintle_length(get_quirk_extra_customization(/datum/quirk/neutral/massive_pintle, "length_cm"))

/obj/item/organ/genitals/penis
	/// Keep the original size with the organ so a transplant or quirk removal restores it.
	var/tmp/size_before_massive

/obj/item/organ/genitals/penis/proc/has_massive_pintle_quirk(mob/living/wearer = owner)
	return wearer && !is_false_organ() && HAS_TRAIT(wearer, TRAIT_MASSIVE_PINTLE)

/// Copy the underlying size into replacement organs. Insert reapplies the new owner's quirk.
/obj/item/organ/genitals/penis/proc/get_base_pintle_size()
	if(organ_size == MASSIVE_PENIS_SIZE && !isnull(size_before_massive))
		return size_before_massive
	return organ_size

/obj/item/organ/genitals/penis/proc/sync_massive_pintle_size(mob/living/wearer = owner)
	if(has_massive_pintle_quirk(wearer))
		if(organ_size < MASSIVE_PENIS_SIZE)
			size_before_massive = organ_size
			organ_size = MASSIVE_PENIS_SIZE
	else if(!isnull(size_before_massive))
		organ_size = get_base_pintle_size()
		size_before_massive = null

/obj/item/organ/genitals/penis/proc/is_tiny_pintle()
	return !is_false_organ() && get_length_cm() < PENIS_TINY_BELOW_CM

/obj/item/organ/genitals/penis/proc/is_massive_pintle()
	return has_massive_pintle_quirk() && get_length_cm() > 50

/obj/item/organ/genitals/penis/proc/is_pintle_aroused(current_arousal = null)
	if(erect_state == ERECT_STATE_HARD)
		return TRUE
	if(isnull(current_arousal))
		var/list/arousal_data = list()
		SEND_SIGNAL(owner, COMSIG_SEX_GET_AROUSAL, arousal_data)
		current_arousal = arousal_data["arousal"]
	return current_arousal > MASSIVE_PINTLE_AROUSAL_THRESHOLD

/obj/item/organ/genitals/penis/proc/update_massive_pintle_weight(current_arousal = null)
	if(!owner)
		return
	if(has_massive_pintle_quirk() && get_length_cm() >= PENIS_LENGTH_MASSIVE_MIN && is_pintle_aroused(current_arousal))
		if(!owner.has_status_effect(/datum/status_effect/massive_pintle_weight))
			owner.apply_status_effect(/datum/status_effect/massive_pintle_weight)
	else
		owner.remove_status_effect(/datum/status_effect/massive_pintle_weight)

/datum/status_effect/massive_pintle_weight
	id = "massive_pintle_weight"
	tick_interval = STATUS_EFFECT_NO_TICK
	effectedstats = list(STATKEY_SPD = -2)
	alert_type = /atom/movable/screen/alert/status_effect/massive_pintle_weight

/atom/movable/screen/alert/status_effect/massive_pintle_weight
	name = "Massive Pintle"
	desc = "Arousal makes it harder to move."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "virility"

/datum/mob_descriptor/penis/get_color_for_arousal(mob/living/described)
	var/obj/item/organ/genitals/penis/pintle = described.getorganslot(ORGAN_SLOT_PENIS)
	if(pintle?.is_massive_pintle())
		return "#d61a43"
	return ..()

/datum/quirk/neutral/massive_pintle
	name = "Massive Pintle"
	desc = "My pintle measures between 55 and 75 cm. Arousal drains my blood and reduces my Speed by 2. Entry has a 20% chance to fail. A successful entry stretches the opening immediately and causes intense pain without injury. With Large Build, I cause double pain and cannot fit a tiny or Small Build partner."
	point_value = 0
	random_exempt = TRUE
	traits_to_add = list(TRAIT_MASSIVE_PINTLE)
	extra_customization_fields = list(
		list(
			"key" = "length_cm",
			"label" = "Length (cm)",
			"type" = QUIRK_NUMBER,
			"min" = PENIS_LENGTH_MASSIVE_MIN,
			"max" = PENIS_LENGTH_MASSIVE_MAX,
			"default" = PENIS_LENGTH_MASSIVE_MIN,
		),
	)

/datum/quirk/neutral/massive_pintle/is_available(datum/preferences/prefs)
	return ..() && (!prefs || prefs.has_enabled_customizer_entry(/datum/customizer_entry/organ/genitals/penis))

/datum/quirk/neutral/massive_pintle/on_spawn()
	. = ..()
	update_organ_size()

/datum/quirk/neutral/massive_pintle/on_remove()
	. = ..()
	update_organ_size()

/datum/quirk/neutral/massive_pintle/proc/update_organ_size()
	if(QDELETED(owner) || !ishuman(owner))
		return
	var/mob/living/carbon/human/wearer = owner
	var/obj/item/organ/genitals/penis/pintle = get_real_organ(wearer, ORGAN_SLOT_PENIS)
	if(pintle)
		pintle.sync_massive_pintle_size()
		pintle.update_massive_pintle_weight()
		wearer.update_body_parts(TRUE)

/datum/quirk/neutral/massive_pintle/on_life(mob/living/user)
	if(user.stat == DEAD || HAS_TRAIT(user, TRAIT_HUSK) || HAS_TRAIT(user, TRAIT_BLOODLOSS_IMMUNE) || user.is_bloodless())
		return
	var/obj/item/organ/genitals/penis/pintle = get_real_organ(user, ORGAN_SLOT_PENIS)
	if(!pintle?.is_massive_pintle() || !pintle.is_pintle_aroused())
		return
	var/blood_floor = max(BLOOD_VOLUME_SURVIVE, (117 + 18 * user.get_stat_level(STATKEY_CON)) * MASSIVE_PINTLE_BLOOD_SCALE)
	if(user.blood_volume > blood_floor)
		user.adjust_bloodvolume(-min(MASSIVE_PINTLE_BLOOD_DRAIN, user.blood_volume - blood_floor))

/mob/living/proc/is_small_pintle_receiver()
	return HAS_TRAIT(src, TRAIT_TINY) || has_quirk(/datum/quirk/neutral/small_sized)

/// The caller already resolved the receiver of a real Massive Pintle.
/mob/living/proc/blocks_massive_pintle_from(mob/living/insertor)
	return insertor?.has_quirk(/datum/quirk/neutral/large_sized) && is_small_pintle_receiver()

/// Apply the build multiplier once, after the normal force and speed scaling.
/mob/living/proc/get_massive_pintle_pain(scaled_pain, datum/orifice/hole, mob/living/insertor)
	if(stat == DEAD)
		return 0
	var/intensity = clamp(scaled_pain, PAIN_HIGH_EFFECT, ORIFICE_PAIN_CAP)
	if(hole)
		intensity *= hole.get_strain_pain_multiplier()
	if(insertor?.has_quirk(/datum/quirk/neutral/large_sized))
		return is_small_pintle_receiver() ? 0 : intensity * MASSIVE_PINTLE_LARGE_BUILD_PAIN_MULT
	if(is_small_pintle_receiver())
		intensity *= MASSIVE_PINTLE_SMALL_BUILD_PAIN_MULT
	return intensity

/// A successful entry can be felt even if the action stops before its first cycle.
/datum/orifice/proc/stretch_for_massive_pintle(mob/living/receiver, mob/living/insertor)
	stretch_toward(get_combined_girth(), share = 1)
	// Let the existing status, sprite and recovery follow the new width immediately.
	if(!gaped && get_stretch_ratio() >= ORIFICE_GAPE_ONSET_RATIO)
		set_gaped(TRUE)
	var/datum/component/arousal/arousal = receiver.GetComponent(/datum/component/arousal)
	if(!arousal || receiver.stat == DEAD)
		return
	var/intensity = receiver.get_massive_pintle_pain(0, src, insertor)
	arousal.damage_from_pain(intensity)
	if(!receiver.has_quirk(/datum/quirk/neutral/large_sized))
		arousal.try_do_pain_effect(intensity, FALSE)

/datum/sex_action/proc/uses_tiny_pintle_of(mob/living/holder)
	if(!uses_penis_of(holder))
		return FALSE
	var/obj/item/organ/genitals/penis/pintle = holder.getorganslot(ORGAN_SLOT_PENIS)
	return pintle?.is_tiny_pintle()

/// Only the partner receives less pleasure, regardless of who started the action.
/datum/sex_action_effect_context/proc/apply_pintle_sizes()
	if(receiver == partner || !action.uses_tiny_pintle_of(partner))
		return
	if(arousal_amt > 0)
		arousal_amt *= TINY_PINTLE_PARTNER_PLEASURE
	if(orgasm_prog_amt > 0)
		orgasm_prog_amt *= TINY_PINTLE_PARTNER_PLEASURE

/datum/sex_action/proc/get_massive_pintle_receiver(mob/living/user = action_user, mob/living/target = action_target)
	if(!user || !target || user == target || (!is_orifice_penetration() && hole_id != BODY_ZONE_PRECISE_MOUTH))
		return null
	var/mob/living/insertor = get_inserted_penis_owner(user, target)
	var/obj/item/organ/genitals/penis/pintle = insertor?.getorganslot(ORGAN_SLOT_PENIS)
	if(!pintle?.is_massive_pintle())
		return null
	return insertor == user ? target : user

/// Roll once at the start, never in the repeated availability checks.
/datum/sex_action/proc/massive_pintle_entry_failed()
	var/mob/living/receiver = get_massive_pintle_receiver()
	if(!receiver)
		return FALSE
	var/mob/living/insertor = receiver == action_user ? action_target : action_user
	if(receiver.blocks_massive_pintle_from(insertor))
		to_chat(insertor, span_warning("It won't fit. My partner is too small."))
		to_chat(receiver, span_warning("It's too large to fit."))
		return TRUE
	var/datum/component/knotting/knot = insertor.GetComponent(/datum/component/knotting)
	if(knot?.knotted_recipient == receiver)
		return FALSE
	for(var/datum/sex_action/other as anything in scene.active_actions)
		if(other != src && other.hole_id == hole_id && other.get_inserted_penis_owner(other.action_user, other.action_target) == insertor && other.get_massive_pintle_receiver() == receiver)
			return FALSE
	if(!prob(MASSIVE_PINTLE_ENTRY_FAIL_CHANCE))
		return FALSE
	to_chat(insertor, span_warning("I can't fit. I'll have to try again."))
	if(!receiver.has_quirk(/datum/quirk/neutral/large_sized))
		to_chat(receiver, span_warning("It's too large to fit this time."))
	return TRUE

/// Called once per completed cycle, even when the action stimulates both participants.
/datum/sex_action/proc/on_massive_pintle_cycle()
	var/mob/living/receiver = get_massive_pintle_receiver()
	if(!receiver || receiver.has_quirk(/datum/quirk/neutral/large_sized))
		return
	var/high_force = force >= SEX_FORCE_HIGH
	if(prob(high_force ? 20 : 10))
		if(hole_id == BODY_ZONE_PRECISE_MOUTH)
			to_chat(receiver, span_warning(high_force ? "My jaw aches badly!" : "My jaw is starting to ache."))
		else
			to_chat(receiver, span_warning(high_force ? "The pressure is unbearable!" : "The pressure hurts."))

#undef TRAIT_MASSIVE_PINTLE
#undef MASSIVE_PINTLE_SMALL_BUILD_PAIN_MULT
#undef MASSIVE_PINTLE_LARGE_BUILD_PAIN_MULT
#undef MASSIVE_PINTLE_BLOOD_DRAIN
#undef MASSIVE_PINTLE_BLOOD_SCALE
#undef MASSIVE_PINTLE_AROUSAL_THRESHOLD
#undef TINY_PINTLE_PARTNER_PLEASURE
#undef MASSIVE_PINTLE_ENTRY_FAIL_CHANCE
