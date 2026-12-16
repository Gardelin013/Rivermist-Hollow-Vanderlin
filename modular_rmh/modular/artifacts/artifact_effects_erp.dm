/datum/erp_preference/boolean/allow_artifact_magic
	name = "Intimate Artifact Magic"
	description = "Allows the intimate artifact pool, including temporary changes to your appearance and effects shared with consenting players."
	default_value = FALSE
	category = "General"

/datum/erp_preference/boolean/allow_artifact_magic/set_value(datum/preferences/prefs, value)
	. = ..()
	artifact_notify_erp_change(prefs)

/datum/erp_preference/boolean/lust_magic_targetable/set_value(datum/preferences/prefs, value)
	. = ..()
	artifact_notify_erp_change(prefs)

/proc/artifact_notify_erp_change(datum/preferences/prefs)
	var/mob/living/body = prefs?.parent?.mob
	if(istype(body))
		SEND_SIGNAL(body, COMSIG_ARTIFACT_ERP_PREF_CHANGED)

/proc/artifact_erp_allowed(mob/living/user, mob/living/target)
	if(!ishuman(user) || !artifact_living_target(user) || !user.allows_player_erp_while_disconnected() || !user.has_erp_pref(/datum/erp_preference/boolean/allow_artifact_magic))
		return FALSE
	if(target == user)
		return TRUE
	return ishuman(target) && artifact_living_target(target) && target.allows_player_erp_while_disconnected() && target.has_erp_pref(/datum/erp_preference/boolean/allow_artifact_magic) && target.has_erp_pref(/datum/erp_preference/boolean/lust_magic_targetable)

/proc/artifact_arouse(mob/living/target, amount)
	if(!target.GetComponent(/datum/component/arousal))
		target.AddComponent(/datum/component/arousal)
	SEND_SIGNAL(target, COMSIG_SEX_ADJUST_AROUSAL, amount)

/datum/artifact_effect/erp
	pool_flag = ARTIFACT_POOL_ERP
	effect_color = "#CF87C4"
	events = ARTIFACT_TOUCH

/datum/artifact_effect/erp/can_trigger(event, mob/living/user, atom/target, value)
	if(!..())
		return FALSE
	return artifact_erp_allowed(user, target)

/datum/artifact_effect/erp/sensitivity
	numeric_fields = "arousal"
	abstract = FALSE
	name = "Тонкая чувствительность"
	summary = "Усиливает чувствительность"
	desc = "Мирное касание усиливает ощущения и вызывает лёгкую дрожь. Бонус удваивается, если хотя бы один участник без тяжёлой защиты торса."
	name_en = "Heightened Sensitivity"
	summary_en = "Heightens sensation"
	desc_en = "Peaceful touch heightens sensation and causes a slight tremor. The bonus doubles if either participant lacks heavy torso armor."

/datum/artifact_effect/erp/sensitivity/on_trigger(event, mob/living/carbon/human/user, mob/living/carbon/human/target)
	var/both_protected = artifact_has_heavy_torso_armor(user) && artifact_has_heavy_torso_armor(target)
	artifact_arouse(user, number("arousal") * (both_protected ? 1 : 2))
	user.set_jitter_if_lower(2 SECONDS)
	to_chat(user, span_notice(artifact_localize(user, "От касания по телу пробегает лёгкая дрожь.", "A slight tremor runs through you at the touch.")))
	note_activation_recipient(user)
	return TRUE

/proc/artifact_has_heavy_torso_armor(mob/living/user)
	for(var/obj/item/clothing/gear in user.get_equipped_items())
		if(gear.armor_class >= AC_HEAVY && (gear.body_parts_covered & CHEST) && (!gear.uses_integrity || gear.get_integrity() > 0))
			return TRUE
	return FALSE

/datum/artifact_effect/erp/touch_echo
	numeric_fields = "arousal delay"
	abstract = FALSE
	name = "Эхо касания"
	summary = "Повторяет ощущение прикосновения"
	desc = "Повторяет ощущение касания с задержкой, если оба персонажа остались рядом."
	name_en = "Echo of Touch"
	summary_en = "Repeats the sensation of touch"
	desc_en = "Repeats a sensation after a delay if both characters stay nearby."
	var/echo_timer

/datum/artifact_effect/erp/touch_echo/on_trigger(event, mob/living/user, mob/living/target)
	if(echo_timer)
		return FALSE
	var/amount = number("arousal")
	artifact_arouse(target, amount)
	echo_timer = addtimer(CALLBACK(src, PROC_REF(echo), WEAKREF(user), WEAKREF(target), amount), duration("delay"), TIMER_STOPPABLE)
	return TRUE

/datum/artifact_effect/erp/touch_echo/proc/echo(datum/weakref/user_ref, datum/weakref/target_ref, amount)
	echo_timer = null
	var/mob/living/user = user_ref.resolve()
	var/mob/living/target = target_ref.resolve()
	if(user && target && holder.wearer == user && user.Adjacent(target) && artifact_erp_allowed(user, target))
		artifact_arouse(target, amount)

/datum/artifact_effect/erp/touch_echo/on_unequip(mob/living/user, obj/item/source)
	deltimer(echo_timer)
	echo_timer = null
	return ..()

/datum/artifact_effect/erp/temperature
	numeric_fields = "temperature"
	abstract = FALSE
	name = "Контраст кожи"
	summary = "Меняет ощущение температуры"
	desc = "Касание чередует тепло и прохладу, успокаивает обоих участников и показывает им лёгкий пар или иней."
	name_en = "Skin Contrast"
	summary_en = "Alternates warmth and coolness"
	desc_en = "Touch alternates warmth and coolness, comforts both participants and shows them a faint wisp of steam or frost."
	var/warming = TRUE

/datum/artifact_effect/erp/temperature/on_trigger(event, mob/living/user, mob/living/target)
	var/change = warming ? number("temperature") : -number("temperature")
	user.adjust_bodytemperature(change, BODYTEMP_NORMAL - 5, BODYTEMP_NORMAL + 5)
	var/mood = warming ? /datum/stress_event/artifact_mood/warmth : /datum/stress_event/artifact_mood/coolness
	add_condition(user, "mood", 6 SECONDS, mood)
	add_condition(target, "mood", 6 SECONDS, mood)
	to_chat(user, span_notice(artifact_localize(user, warming ? "По коже проходит тепло." : "По коже проходит прохлада.", warming ? "A warm sensation passes over your skin." : "A cool sensation passes over your skin.")))
	to_chat(target, span_notice(artifact_localize(target, warming ? "Касаясь [user], вы ощущаете тепло." : "Касаясь [user], вы ощущаете прохладу.", warming ? "[user]'s skin feels briefly warm." : "[user]'s skin feels briefly cool.")))
	if(holder.settings["activation_style"])
		var/tint = warming ? "#F0C3A5" : "#9ED9FF"
		track_temporary_visual(holder.project_activation(user, user, ARTIFACT_ACT_MIST, publicly = FALSE, tint = tint))
		track_temporary_visual(holder.project_activation(user, target, ARTIFACT_ACT_MIST, publicly = FALSE, tint = tint))
	warming = !warming
	return TRUE

/datum/artifact_effect/erp/siphon
	numeric_fields = "stamina"
	abstract = FALSE
	name = "Обмен дыханием"
	summary = "Перераспределяет выносливость"
	desc = "При мирном касании передаёт часть выносливости от согласившейся цели носителю."
	name_en = "Shared Breath"
	summary_en = "Transfers stamina"
	desc_en = "Peaceful contact transfers some stamina from a consenting target to the wearer."

/datum/artifact_effect/erp/siphon/on_trigger(event, mob/living/user, mob/living/target)
	var/amount = min(number("stamina"), user.stamina, target.maximum_stamina - target.stamina)
	if(user == target || amount <= 0 || HAS_TRAIT(target, TRAIT_NOSTAMINA) || HAS_TRAIT(user, TRAIT_NOSTAMINA))
		return FALSE
	target.adjust_stamina(amount, internal_regen = FALSE, energy_loss_mult = 0)
	user.adjust_stamina(-amount, internal_regen = FALSE, energy_loss_mult = 0)
	return TRUE

/datum/artifact_effect/erp/scent
	numeric_fields = "radius arousal delay"
	abstract = FALSE
	name = "Феромонный шлейф"
	summary = "Оставляет ароматный след"
	desc = "При движении оставляет шлейф, который ощущают ближайшие согласившиеся персонажи."
	name_en = "Scent Trail"
	summary_en = "Leaves a brief scent"
	desc_en = "Movement leaves a trail only nearby consenting characters can sense."
	events = ARTIFACT_MOVE
	var/next_scent = 0

/datum/artifact_effect/erp/scent/on_trigger(event, mob/living/user)
	if(world.time < next_scent)
		return FALSE
	next_scent = world.time + duration("delay")
	. = FALSE
	for(var/mob/living/carbon/human/nearby in view(number("radius"), user))
		if(nearby != user && artifact_erp_allowed(user, nearby))
			artifact_arouse(nearby, number("arousal"))
			nearby.add_stress(/datum/stress_event/artifact_scent)
			. = TRUE

/datum/stress_event/artifact_scent
	stress_change = -1
	timer = 12 SECONDS

/datum/stress_event/artifact_scent/get_desc(mob/living/user)
	return artifact_localize(user, "Знакомый аромат помогает мне расслабиться.", "A familiar scent helps me relax.")

/datum/artifact_effect/erp/tether
	automatic_spell_visual = FALSE
	numeric_fields = "radius delay"
	abstract = FALSE
	name = "Нить привязанности"
	summary = "Связывает двух персонажей"
	desc = "Связывает двух согласившихся. Когда кто-то из них движется поблизости, оба чувствуют присутствие другого. Выбор себя разрывает связь."
	name_en = "Thread of Affection"
	summary_en = "Binds two consenting characters"
	desc_en = "The pair sense one another when either moves nearby. Target yourself to release the bond."
	events = ARTIFACT_USE | ARTIFACT_MOVE | ARTIFACT_TOUCH
	aimed = TRUE
	var/datum/weakref/partner_ref
	var/next_link_pulse = 0

/datum/artifact_effect/erp/tether/on_trigger(event, mob/living/user, mob/living/target)
	if(event == ARTIFACT_USE || event == ARTIFACT_TOUCH)
		if(user == target)
			if(!partner_ref)
				return FALSE
			unlink(user)
			to_chat(user, span_notice(artifact_localize(user, "Нить привязанности распускается.", "The bond unravels.")))
			return TRUE
		if(partner_ref?.resolve() != target)
			unlink(user)
			partner_ref = WEAKREF(target)
			RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_partner_moved))
			RegisterSignal(target, list(COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT), PROC_REF(on_partner_lost))
			RegisterSignal(target, COMSIG_ARTIFACT_ERP_PREF_CHANGED, PROC_REF(on_partner_preference))
			to_chat(user, span_notice(artifact_localize(user, "Нить тянется к [target].", "The bond reaches toward [target].")))
			to_chat(target, span_notice(artifact_localize(target, "Вы ощущаете лёгкий отклик от [user].", "You feel a faint resonance from [user].")))
			pulse(user)
			if(event == ARTIFACT_USE)
				play_spell_visual(type, user, target, partner = target)
			return TRUE
	return pulse(user)

/datum/artifact_effect/erp/tether/proc/pulse(mob/living/user)
	var/mob/living/partner = partner_ref?.resolve()
	if(!artifact_erp_allowed(user, partner) || !(partner in view(number("radius"), user)) || world.time < next_link_pulse)
		return FALSE
	next_link_pulse = world.time + duration("delay")
	add_link_stress(partner)
	add_link_stress(user)
	return TRUE

/datum/artifact_effect/erp/tether/proc/add_link_stress(mob/living/body)
	body.add_stress(/datum/stress_event/artifact_tether)
	var/datum/stress_event/artifact_tether/mood = body.has_stress_type(/datum/stress_event/artifact_tether)
	if(mood)
		mood.sources |= REF(src)

/datum/artifact_effect/erp/tether/proc/remove_link_stress(mob/living/body)
	var/datum/stress_event/artifact_tether/mood = body?.has_stress_type(/datum/stress_event/artifact_tether)
	if(mood)
		mood.sources -= REF(src)
		if(!length(mood.sources))
			body.remove_stress(/datum/stress_event/artifact_tether)

/datum/artifact_effect/erp/tether/proc/on_partner_moved(mob/living/partner, atom/old_location, direction, forced)
	SIGNAL_HANDLER
	if(!forced && isturf(partner.loc) && partner.loc != old_location)
		pulse(holder?.wearer)

/datum/artifact_effect/erp/tether/proc/on_partner_lost(mob/living/partner)
	SIGNAL_HANDLER
	unlink(holder?.wearer, partner)

/datum/artifact_effect/erp/tether/proc/on_partner_preference(mob/living/partner)
	SIGNAL_HANDLER
	if(!artifact_erp_allowed(holder?.wearer, partner))
		unlink(holder?.wearer, partner)

/datum/artifact_effect/erp/tether/proc/unlink(mob/living/user, mob/living/partner)
	if(!partner_ref)
		return
	partner = partner || partner_ref.resolve()
	partner_ref = null
	next_link_pulse = 0
	if(partner)
		UnregisterSignal(partner, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_ARTIFACT_ERP_PREF_CHANGED))
	remove_link_stress(partner)
	remove_link_stress(user)

/datum/artifact_effect/erp/tether/on_unequip(mob/living/user, obj/item/source)
	unlink(user)
	return ..()

/datum/stress_event/artifact_tether
	stress_change = -2
	timer = 8 SECONDS
	var/list/sources = list()

/datum/stress_event/artifact_tether/get_desc(mob/living/user)
	return artifact_localize(user, "Я чувствую присутствие того, с кем связан артефактом.", "I can feel the presence of the one I am bound to.")

/datum/artifact_effect/erp/gaze
	numeric_fields = "arousal"
	abstract = FALSE
	name = "Магнит взгляда"
	summary = "Направляет взгляд на говорящего"
	desc = "Шёпот согласившегося соседа притягивает взгляд носителя, ненадолго подсвечивает говорящего и слегка усиливает ощущения."
	name_en = "Drawn Gaze"
	summary_en = "Faces the speaker"
	desc_en = "A whisper from an opted-in neighbor draws the wearer's gaze, briefly outlines the speaker and heightens sensation."
	events = ARTIFACT_WHISPER

/datum/artifact_effect/erp/gaze/on_trigger(event, mob/living/user, mob/living/target)
	user.setDir(get_dir(user, target))
	if(user.client)
		var/datum/artifact_insight/outline = new(holder, user, target, effect_color, 0, private_indicator = TRUE, lifetime = 3 SECONDS)
		LAZYADD(holder.insights, outline)
		track_temporary_visual(outline)
	if(user.Adjacent(target))
		artifact_arouse(user, number("arousal"))
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/erp/submissive_whisper
	numeric_fields = "arousal"
	abstract = FALSE
	name = "Шёпот подчинения"
	summary = "Откликается на близкий шёпот"
	desc = "Услышанный шёпот рядом усиливает ощущения носителя и вполовину меньше влияет на говорящего. У обоих должно быть включено согласие на этот эффект."
	name_en = "Whisper of Yielding"
	summary_en = "Responds to a nearby whisper"
	desc_en = "An audible nearby whisper heightens the wearer's sensation and grants half as much to the speaker. Both must have opted in."
	effect_color = "#FF8FE0"
	events = ARTIFACT_WHISPER

/datum/artifact_effect/erp/submissive_whisper/can_trigger(event, mob/living/user, atom/target, value)
	return ishuman(user) && ishuman(target) && user != target && user.Adjacent(target) && ..()

/datum/artifact_effect/erp/submissive_whisper/on_trigger(event, mob/living/user, mob/living/target)
	var/amount = number("arousal")
	artifact_arouse(user, amount)
	artifact_arouse(target, round(amount * 0.5))
	if(!HAS_TRAIT(user, TRAIT_IMMOBILIZED))
		user.setDir(get_dir(user, target))
	user.emote(pick("blush", "sigh", "shiver"))
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/erp/lock
	numeric_fields = "delay"
	abstract = FALSE
	name = "Мягкий замок"
	summary = "Запирает застёжку"
	desc = "Другой согласившийся игрок может расстегнуть одежду или украшение правым кликом вне боя. Расстёгивание занимает время."
	name_en = "Soft Lock"
	summary_en = "Locks equipped clothing or jewelry"
	desc_en = "A consenting player can undo worn clothing or jewelry by right-clicking the wearer out of combat and waiting."
	events = ARTIFACT_WEAR
	allowed_categories = ARTIFACT_CAT_ARMOR | ARTIFACT_CAT_CLOTHING | ARTIFACT_CAT_JEWELRY
	var/locked = FALSE
	var/unfastening = FALSE
	var/fastening_revision = 0

/datum/artifact_effect/erp/lock/on_equip(mob/living/user, obj/item/source)
	if(holder.wear_slot == ITEM_SLOT_HANDS || !artifact_erp_allowed(user, user))
		return
	locked = TRUE
	RegisterSignal(source, COMSIG_ITEM_PRE_UNEQUIP, PROC_REF(block_removal))
	RegisterSignal(user, COMSIG_ATOM_ATTACK_HAND_SECONDARY, PROC_REF(on_help_secondary))
	to_chat(user, span_notice(artifact_localize(user, "Мягкий замок защёлкнулся. Согласившийся игрок может снять предмет мирным ПКМ.", "The soft lock clicks shut. A consenting player can remove it by right-clicking you out of combat.")))

/datum/artifact_effect/erp/lock/on_unequip(mob/living/user, obj/item/source)
	locked = FALSE
	unfastening = FALSE
	fastening_revision++
	UnregisterSignal(source, COMSIG_ITEM_PRE_UNEQUIP)
	UnregisterSignal(user, COMSIG_ATOM_ATTACK_HAND_SECONDARY)
	return ..()

/datum/artifact_effect/erp/lock/proc/block_removal(datum/source, force)
	SIGNAL_HANDLER
	if(locked && !force && artifact_erp_allowed(holder.wearer, holder.wearer))
		to_chat(holder.wearer, span_notice(artifact_localize(holder.wearer, "Другой согласившийся игрок может расстегнуть замок мирным ПКМ.", "Another consenting player can undo the clasp by right-clicking you out of combat.")))
		return COMPONENT_ITEM_BLOCK_UNEQUIP

/datum/artifact_effect/erp/lock/proc/on_help_secondary(mob/living/wearer, mob/living/helper)
	SIGNAL_HANDLER
	if(!locked || unfastening || !helper?.client || helper == wearer || helper.cmode || !wearer.Adjacent(helper))
		return NONE
	if(!artifact_erp_allowed(wearer, helper) || !artifact_erp_allowed(helper, wearer))
		return NONE
	unfastening = TRUE
	INVOKE_ASYNC(src, PROC_REF(unfasten), wearer, helper, fastening_revision)
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/artifact_effect/erp/lock/proc/unfasten(mob/living/wearer, mob/living/helper, revision)
	var/obj/item/item = holder?.parent
	if(!QDELETED(item) && do_after(helper, duration("delay"), wearer) && !QDELETED(item) && holder?.wearer == wearer && revision == fastening_revision && locked && !helper.cmode && wearer.Adjacent(helper) && artifact_erp_allowed(wearer, helper) && artifact_erp_allowed(helper, wearer))
		locked = FALSE
		if(!wearer.dropItemToGround(item, silent = FALSE))
			locked = TRUE
	if(revision == fastening_revision)
		unfastening = FALSE

/datum/artifact_effect/erp/whisper
	numeric_fields = "arousal"
	abstract = FALSE
	name = "Тихий пароль"
	summary = "Откликается на условное слово"
	desc = "Кодовая фраза в обычной речи или шёпоте согласившегося соседа даёт обоим небольшой отклик."
	name_en = "Quiet Password"
	summary_en = "Responds to a code phrase"
	desc_en = "A consenting neighbor's code phrase in speech or a whisper gives both a brief sensation."
	events = ARTIFACT_SPEECH

/datum/artifact_effect/erp/whisper/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/speech)
	var/spoken = speech?["text"]
	var/phrase = artifact_normalize_phrase(holder.settings["whisper_word"])
	if(user == target || !length(phrase) || !findtextEx(" [artifact_normalize_phrase(spoken)] ", " [phrase] "))
		return FALSE
	artifact_arouse(user, number("arousal"))
	artifact_arouse(target, number("arousal"))
	to_chat(user, span_notice(artifact_localize(user, "Артефакт откликается на кодовую фразу.", "The artifact responds to its code phrase.")))
	to_chat(target, span_notice(artifact_localize(target, "На вашу фразу приходит лёгкий отклик.", "A faint resonance answers your phrase.")))
	return TRUE

/proc/artifact_normalize_phrase(text)
	if(!istext(text))
		return ""
	var/static/regex/separators = regex(@{"(?:[\s,.!?;:'"()\[\]/-]|«|»|“|”|„|—|–|…)+"}, "g")
	return trim(separators.Replace(LOWER_TEXT(html_decode(text)), " "))

/datum/artifact_effect/erp/sensation_mirror
	numeric_fields = "percent"
	abstract = FALSE
	name = "Зеркало ощущений"
	summary = "Передаёт часть ощущений"
	desc = "При касании проводит к носителю небольшой отголосок ощущений цели."
	name_en = "Mirror of Sensation"
	summary_en = "Echoes an existing sensation"
	desc_en = "Peaceful contact echoes part of the target's arousal to the wearer."

/datum/artifact_effect/erp/sensation_mirror/on_trigger(event, mob/living/user, mob/living/target)
	var/list/data = list()
	SEND_SIGNAL(target, COMSIG_SEX_GET_AROUSAL, data)
	var/amount = data["arousal"] * percent()
	if(!amount)
		return FALSE
	artifact_arouse(user, amount)
	return TRUE

/datum/artifact_effect/erp/breath
	// Kept as a type path for existing saved designs.
	abstract = TRUE

/datum/artifact_effect/erp/voice_resonance
	numeric_fields = "arousal"
	abstract = FALSE
	name = "Тихий резонанс"
	summary = "Передаёт ощущение касания"
	desc = "Мирное касание усиливает ощущения обоих участников, выравнивает их стресс и даёт слышимый только им тихий звон."
	name_en = "Quiet Resonance"
	summary_en = "Echoes the sensation of contact"
	desc_en = "Peaceful touch heightens sensation for both participants, balances their stress and plays a quiet chime only they can hear."

/datum/artifact_effect/erp/voice_resonance/on_trigger(event, mob/living/carbon/human/user, mob/living/carbon/human/target)
	artifact_arouse(user, number("arousal"))
	artifact_arouse(target, number("arousal"))
	var/transfer = (user.get_stress_amount() - target.get_stress_amount()) / 2
	if(transfer)
		user.adjust_stress(-transfer)
		target.adjust_stress(transfer)
	user.playsound_local(user, 'sound/items/servant_bell.ogg', 15, FALSE)
	target.playsound_local(target, 'sound/items/servant_bell.ogg', 15, FALSE)
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/erp/telltale
	abstract = FALSE
	name = "Индикатор желаний"
	summary = "Меняет цвет по состоянию носителя"
	desc = "Пока предмет экипирован, показывает согласившемуся носителю личный контур, цвет которого зависит от его состояния."
	name_en = "Private Resonance"
	summary_en = "Shows a personal outline that changes color"
	desc_en = "While equipped, a private outline changes color with the consenting wearer's state."
	events = ARTIFACT_AROUSAL
	var/datum/artifact_insight/indicator

/datum/artifact_effect/erp/telltale/on_equip(mob/living/user, obj/item/source)
	if(artifact_erp_allowed(user, user))
		on_trigger(ARTIFACT_AROUSAL, user, user, source)

/datum/artifact_effect/erp/telltale/on_trigger(event, mob/living/user)
	if(!user.client)
		return FALSE
	var/list/data = list()
	SEND_SIGNAL(user, COMSIG_SEX_GET_AROUSAL, data)
	var/level = data["arousal"] || 0
	var/tint = level >= 60 ? "#EE6DA7" : level >= 25 ? "#CA79D8" : holder.mask_color
	if(QDELETED(indicator))
		indicator = new(holder, user, holder.parent, tint, 0, private_indicator = TRUE)
		LAZYADD(holder.insights, indicator)
	else
		indicator.glimpse.filters = filter(type = "outline", size = 1, color = "[tint]DE")
	return TRUE

/datum/artifact_effect/erp/telltale/on_unequip(mob/living/user, obj/item/source)
	QDEL_NULL(indicator)
	return ..()

/datum/artifact_effect/erp/clasp
	automatic_spell_visual = FALSE
	abstract = FALSE
	name = "Коварная застёжка"
	summary = "Расстёгивает верхнюю одежду"
	desc = "Расстёгивает один верхний слой на выбранном согласившемся персонаже рядом."
	name_en = "Tricky Clasp"
	summary_en = "Unfastens one outer layer"
	desc_en = "Unfastens one outer layer on an adjacent character who has opted in."
	events = ARTIFACT_USE
	aimed = TRUE

/datum/artifact_effect/erp/clasp/on_trigger(event, mob/living/user, mob/living/carbon/human/target, obj/item/source)
	if(!istype(target) || user.cmode || !user.Adjacent(target))
		return FALSE
	for(var/obj/item/layer in list(target.cloak, target.wear_armor, target.wear_shirt))
		if(layer != source && target.dropItemToGround(layer, silent = FALSE))
			play_spell_visual(type, user, layer, partner = target)
			return TRUE
	return FALSE

/datum/artifact_effect/erp/body
	events = ARTIFACT_WEAR
	allowed_categories = ARTIFACT_CAT_ARMOR | ARTIFACT_CAT_CLOTHING | ARTIFACT_CAT_JEWELRY | ARTIFACT_CAT_TOY | ARTIFACT_CAT_MUNDANE

/datum/artifact_effect/erp/body/on_equip(mob/living/user, obj/item/source)
	if(!holder.body_snapshot)
		holder.RegisterSignal(user, SIGNAL_REMOVETRAIT(TRAIT_ARTIFACT_MORPHED), TYPE_PROC_REF(/datum/component/artifact, on_morph_released), override = TRUE)
	holder.apply_body_effects(user)

/datum/artifact_effect/erp/body/breasts
	abstract = FALSE
	name = "Изменение груди"
	summary = "Меняет пропорции груди"
	desc = "Увеличивает размер груди до 8, с учётом выбранной прибавки и доступных спрайтов."
	name_en = "Change of Chest"
	summary_en = "Increases breast size while worn"
	desc_en = "Increases breast size up to 8 according to the chosen growth and the available sprites."

/datum/artifact_effect/erp/body/belly
	abstract = FALSE
	name = "Изменение живота"
	summary = "Меняет пропорции живота"
	desc = "Увеличивает размер живота до 4 с учётом выбранной прибавки."
	name_en = "Change of Belly"
	summary_en = "Increases belly size while worn"
	desc_en = "Increases belly size up to 4 according to the chosen growth."

/datum/artifact_effect/erp/body/butt
	abstract = FALSE
	name = "Изменение бёдер"
	summary = "Меняет пропорции ягодиц"
	desc = "Увеличивает размер ягодиц до 4 с учётом выбранной прибавки и доступных спрайтов."
	name_en = "Change of Hips"
	summary_en = "Increases butt size while worn"
	desc_en = "Increases butt size up to 4 according to the chosen growth and the available sprites."

/datum/artifact_effect/erp/body/tall
	abstract = FALSE
	name = "Высокий силуэт"
	summary = "Увеличивает силуэт"
	desc = "Увеличивает спрайт носителя до снятия предмета. Множитель роста настраивается от ×1,25 до ×2,5."
	name_en = "Tall Silhouette"
	summary_en = "Increases the wearer's height"
	desc_en = "Multiplies the wearer's sprite size by the chosen factor from ×1.25 to ×2.5 until the item is removed."

/datum/artifact_effect/erp/body/short
	numeric_fields = "percent"
	abstract = FALSE
	name = "Маленький силуэт"
	summary = "Уменьшает силуэт"
	desc = "Уменьшает спрайт носителя до снятия предмета."
	name_en = "Short Silhouette"
	summary_en = "Decreases the wearer's height"
	desc_en = "Decreases the wearer's sprite size until the item is removed."

/datum/artifact_effect/erp/body/heavy
	abstract = FALSE
	name = "Тяжёлая поступь"
	summary = "Увеличивает сопротивление толчкам"
	desc = "Заметно увеличивает сопротивление носителя толчкам и перетаскиванию."
	name_en = "Heavy Gait"
	summary_en = "Resists shoves and dragging"
	desc_en = "Increases resistance to shoves and dragging and gives the wearer heavier footsteps."

/datum/artifact_effect/erp/body/light
	abstract = FALSE
	name = "Невесомая поступь"
	summary = "Уменьшает сопротивление толчкам"
	desc = "Заметно уменьшает сопротивление носителя толчкам и перетаскиванию."
	name_en = "Light Gait"
	summary_en = "Makes the wearer easier to move"
	desc_en = "Reduces the wearer's resistance to shoves and dragging."

/datum/artifact_effect/erp_gender_morph
	parent_type = /datum/artifact_effect/erp/body
	abstract = FALSE
	name = "Зеркало плоти"
	summary = "Временно меняет пол и пропорции тела"
	desc = "Меняет пол носителя на противоположный и задаёт размеры груди, живота и ягодиц до снятия предмета."
	name_en = "Mirror of Flesh"
	summary_en = "Temporarily changes sex and body proportions"
	desc_en = "Swaps male and female body presentation and sets breast, belly and butt sizes until the item is removed."

/datum/component/artifact
	var/datum/artifact_body_snapshot/body_snapshot

/datum/component/artifact/proc/apply_body_effects(mob/living/carbon/human/user)
	if(!istype(user) || wearer != user || body_snapshot || HAS_TRAIT(user, TRAIT_ARTIFACT_MORPHED) || !artifact_erp_allowed(user, user))
		return
	// Garments change the wearer when worn. Handheld props can use the hand slot.
	if(wear_slot == ITEM_SLOT_HANDS)
		var/obj/item/item = parent
		if(artifact_item_category(item.type) & (ARTIFACT_CAT_ARMOR | ARTIFACT_CAT_CLOTHING | ARTIFACT_CAT_JEWELRY))
			return
	body_snapshot = new(user, effects, settings)

/datum/component/artifact/proc/on_morph_released(mob/living/source)
	SIGNAL_HANDLER
	if(!body_snapshot && wearer == source)
		addtimer(CALLBACK(src, PROC_REF(apply_body_effects), source), 0)

/datum/component/artifact/proc/on_erp_logout(mob/living/user)
	SIGNAL_HANDLER
	if(user.has_erp_pref(/datum/erp_preference/boolean/allow_player_erp_when_disconnected))
		return
	QDEL_NULL(body_snapshot)
	for(var/datum/artifact_effect/effect as anything in effects)
		if(effect.pool_flag == ARTIFACT_POOL_ERP)
			effect.on_unequip(user, parent)

/datum/component/artifact/proc/on_erp_preference_changed(mob/living/user)
	SIGNAL_HANDLER
	QDEL_NULL(body_snapshot)
	for(var/datum/artifact_effect/effect as anything in effects)
		if(effect.pool_flag != ARTIFACT_POOL_ERP)
			continue
		effect.on_unequip(user, parent)
		effect.on_equip(user, parent)

/datum/component/artifact/proc/erp_appraisal(mob/living/user)
	var/list/results = list()
	var/enabled = artifact_erp_allowed(user, user)
	var/foreign_allowed = enabled && user.has_erp_pref(/datum/erp_preference/boolean/lust_magic_targetable)
	results += artifact_localize(user, enabled ? "Ваше согласие на интимную магию артефактов включено." : "Ваше согласие на интимную магию артефактов выключено.", enabled ? "Your Intimate Artifact Magic preference is enabled." : "Your Intimate Artifact Magic preference is disabled.")
	results += artifact_localize(user, foreign_allowed ? "Вы допускаете эффекты от других. Для взаимодействия требуется согласие обоих." : "Вы закрыты для чужих эффектов. Для взаимодействия требуется согласие обоих.", foreign_allowed ? "You accept incoming effects. Shared effects require both players' opt-in." : "You are warded against incoming effects. Shared effects require both players' opt-in.")
	if(locate(/datum/artifact_effect/erp/whisper) in effects)
		var/phrase = html_encode(settings["whisper_word"])
		results += artifact_localize(user, "Кодовая фраза «[phrase]». Работает в обычной речи и шёпоте поблизости.", "Code phrase: “[phrase]”. It works in nearby speech and whispers.")
	var/mob/living/carbon/human/body = user
	if(!istype(body))
		return results
	var/fixed = (locate(/datum/artifact_effect/erp_gender_morph) in effects) && ((body.gender in list(MALE, FEMALE)) || body_snapshot?.gender_changed)
	var/growth = settings["growth"]
	if(fixed || (locate(/datum/artifact_effect/erp/body/breasts) in effects))
		var/size = organ_size_preview(body, ORGAN_SLOT_BREASTS, fixed ? settings["chest_size"] : null, growth, ARTIFACT_MAX_BREASTS_SIZE)
		results += artifact_localize(user, "Размер груди по organ_size: [size].", "Projected breast organ_size: [size].")
	if(fixed || (locate(/datum/artifact_effect/erp/body/belly) in effects))
		var/size = organ_size_preview(body, ORGAN_SLOT_BELLY, fixed ? settings["belly_size"] : null, growth, ARTIFACT_MAX_BELLY_SIZE)
		results += artifact_localize(user, "Размер живота по organ_size: [size].", "Projected belly organ_size: [size].")
	if(fixed || (locate(/datum/artifact_effect/erp/body/butt) in effects))
		var/size = organ_size_preview(body, ORGAN_SLOT_BUTT, fixed ? settings["butt_size"] : null, growth, ARTIFACT_MAX_BUTT_SIZE)
		results += artifact_localize(user, "Размер ягодиц по organ_size: [size].", "Projected butt organ_size: [size].")
	if(locate(/datum/artifact_effect/erp/body/tall) in effects)
		if(locate(/datum/artifact_effect/erp/body/short) in effects)
			results += artifact_localize(user, "Эффекты роста и уменьшения гасят друг друга.", "The growth and shrinking effects cancel each other.")
		else
			var/height = (body_snapshot && wearer == body) ? body_snapshot.scale : settings["height"]
			results += artifact_localize(user, "Масштаб роста носителя ×[height].", "Wearer height multiplier ×[height].")
	return results

/datum/component/artifact/proc/organ_size_preview(mob/living/carbon/human/body, slot, fixed_size, growth, maximum)
	var/list/organs = body.getorganslotlist(slot)
	var/list/sizes = list()
	for(var/obj/item/organ/genitals/organ in organs)
		if(body_snapshot && wearer == body)
			sizes += "[organ.organ_size]"
		else
			var/obj/item/organ/genitals/belly/belly = organ
			var/current_size = istype(belly) ? belly.resting_size : organ.organ_size
			sizes += "[artifact_projected_size(current_size, fixed_size, growth, artifact_organ_limit(organ, body, maximum))]"
	if(length(sizes))
		return jointext(sizes, ", ")
	return (body_snapshot && wearer == body) ? "0" : "[artifact_projected_size(0, fixed_size, growth, maximum)]"

/proc/artifact_projected_size(current_size, fixed_size, growth, maximum)
	return clamp(isnull(fixed_size) ? current_size + growth : fixed_size, 0, maximum)

/// Alternate accessories can have a smaller atlas than the default shape.
/proc/artifact_organ_limit(obj/item/organ/genitals/organ, mob/living/carbon/human/body, maximum)
	if(!ispath(organ.accessory_type, /datum/sprite_accessory/genitals))
		return maximum
	var/datum/sprite_accessory/genitals/accessory = SPRITE_ACCESSORY(organ.accessory_type)
	var/last_size = accessory?.get_max_size_state(organ, body)
	return (!isnull(last_size) && last_size >= 0) ? min(maximum, last_size) : maximum

/// Owns one transaction across all body properties so rollback order is deterministic.
/datum/artifact_body_snapshot
	var/datum/weakref/body_ref
	var/original_gender
	var/original_move_resist
	var/scale = 1
	var/weight_changed = FALSE
	var/gender_changed = FALSE
	var/list/original_sizes = list()
	var/list/temporary_organs = list()
	var/added_organ_size = 0
	var/step_volume
	var/next_heavy_step = 0

/datum/artifact_body_snapshot/New(mob/living/carbon/human/body, list/datum/artifact_effect/effects, list/settings)
	body_ref = WEAKREF(body)
	original_gender = body.gender
	original_move_resist = body.move_resist
	ADD_TRAIT(body, TRAIT_ARTIFACT_MORPHED, REF(src))
	var/list/types = list()
	for(var/datum/artifact_effect/effect as anything in effects)
		types += effect.type
	if((/datum/artifact_effect/erp_gender_morph in types) && (body.gender in list(MALE, FEMALE)))
		gender_changed = TRUE
		body.gender = body.gender == MALE ? FEMALE : MALE
	var/growth = settings["growth"]
	apply_organ(body, ORGAN_SLOT_BREASTS, /obj/item/organ/genitals/filling_organ/breasts, ARTIFACT_MAX_BREASTS_SIZE, gender_changed ? settings["chest_size"] : null, (/datum/artifact_effect/erp/body/breasts in types) ? growth : 0)
	apply_organ(body, ORGAN_SLOT_BELLY, /obj/item/organ/genitals/belly, ARTIFACT_MAX_BELLY_SIZE, gender_changed ? settings["belly_size"] : null, (/datum/artifact_effect/erp/body/belly in types) ? growth : 0)
	apply_organ(body, ORGAN_SLOT_BUTT, /obj/item/organ/genitals/butt, ARTIFACT_MAX_BUTT_SIZE, gender_changed ? settings["butt_size"] : null, (/datum/artifact_effect/erp/body/butt in types) ? growth : 0)
	if((/datum/artifact_effect/erp/body/tall in types) != (/datum/artifact_effect/erp/body/short in types))
		var/datum/artifact_effect/erp/body/short/shrink = locate() in effects
		scale = shrink ? 1 / (1 + shrink.percent()) : artifact_height(settings["height"])
		body.resize *= scale
		body.update_transform()
	if((/datum/artifact_effect/erp/body/heavy in types) != (/datum/artifact_effect/erp/body/light in types))
		weight_changed = TRUE
		body.move_resist = (/datum/artifact_effect/erp/body/heavy in types) ? MOVE_FORCE_EXTREMELY_STRONG : MOVE_FORCE_WEAK
	if(scale > 1 || body.move_resist > original_move_resist || added_organ_size >= 2)
		step_volume = 0.85
		RegisterSignal(body, COMSIG_MOB_PLAY_PREPARED_STEP, PROC_REF(play_heavy_step))
	body.regenerate_icons()

/datum/artifact_body_snapshot/proc/play_heavy_step(mob/living/source, list/sounds)
	SIGNAL_HANDLER
	if(world.time < next_heavy_step)
		return COMPONENT_HANDLED_FOOTSTEP
	var/list/sample = GLOB.heavyfootstep[sounds[FOOTSTEP_MOB_HEAVY]] || GLOB.heavyfootstep[FOOTSTEP_GENERIC_HEAVY]
	if(!length(sample))
		return NONE
	next_heavy_step = world.time + 0.55 SECONDS
	playsound(get_turf(source), pick(sample[1]), min(sample[2] * step_volume, 85), TRUE, sample[3] - 2, falloff_distance = 1)
	return COMPONENT_HANDLED_FOOTSTEP

/datum/artifact_body_snapshot/proc/apply_organ(mob/living/carbon/human/body, slot, organ_type, maximum, fixed_size, growth)
	if(isnull(fixed_size) && !growth)
		return
	var/list/organs = body.getorganslotlist(slot)
	if(!length(organs))
		var/size = artifact_projected_size(0, fixed_size, growth, maximum)
		if(!size)
			return
		var/obj/item/organ/genitals/temporary = new organ_type(null)
		if(slot == ORGAN_SLOT_BREASTS)
			temporary.accessory_type = /datum/sprite_accessory/genitals/breasts/pair
		else if(slot == ORGAN_SLOT_BUTT)
			temporary.accessory_type = /datum/sprite_accessory/genitals/butt/pair
		set_organ_size(temporary, size)
		temporary.Insert(body, special = TRUE, drop_if_replaced = FALSE)
		if(temporary.owner == body)
			// Insertion applies the character creation cap to a resting belly.
			set_organ_size(temporary, size)
			added_organ_size += size
			temporary_organs += WEAKREF(temporary)
			RegisterSignal(temporary, COMSIG_ORGAN_REMOVED, PROC_REF(on_temporary_organ_removed))
		else
			qdel(temporary)
		return
	for(var/obj/item/organ/genitals/organ in organs)
		var/obj/item/organ/genitals/belly/belly = organ
		var/resting_size = istype(belly) ? belly.resting_size : organ.organ_size
		var/use_default_butt_sprite = organ.accessory_type == /datum/sprite_accessory/genitals/butt
		original_sizes[WEAKREF(organ)] = list(organ.organ_size, resting_size, use_default_butt_sprite)
		if(use_default_butt_sprite)
			organ.accessory_type = /datum/sprite_accessory/genitals/butt/pair
		var/size = artifact_projected_size(resting_size, fixed_size, growth, artifact_organ_limit(organ, body, maximum))
		added_organ_size += max(0, size - resting_size)
		set_organ_size(organ, size)

/datum/artifact_body_snapshot/proc/set_organ_size(obj/item/organ/genitals/organ, size)
	organ.organ_size = size
	var/obj/item/organ/genitals/belly/belly = organ
	if(istype(belly))
		belly.resting_size = size

/datum/artifact_body_snapshot/proc/on_temporary_organ_removed(obj/item/organ/genitals/organ)
	SIGNAL_HANDLER
	temporary_organs -= WEAKREF(organ)
	QDEL_IN(organ, 0)

/datum/artifact_body_snapshot/Destroy()
	var/mob/living/carbon/human/body = body_ref?.resolve()
	for(var/datum/weakref/organ_ref as anything in original_sizes)
		var/obj/item/organ/genitals/organ = organ_ref.resolve()
		if(!organ)
			continue
		var/list/sizes = original_sizes[organ_ref]
		set_organ_size(organ, sizes[2])
		organ.organ_size = sizes[1]
		if(sizes[3] && organ.accessory_type == /datum/sprite_accessory/genitals/butt/pair)
			organ.accessory_type = /datum/sprite_accessory/genitals/butt
	for(var/datum/weakref/organ_ref as anything in temporary_organs)
		var/obj/item/organ/genitals/temporary = organ_ref.resolve()
		if(!temporary)
			continue
		UnregisterSignal(temporary, COMSIG_ORGAN_REMOVED)
		if(temporary.owner)
			temporary.Remove(temporary.owner, special = TRUE)
		qdel(temporary)
	if(body)
		UnregisterSignal(body, COMSIG_MOB_PLAY_PREPARED_STEP)
		if(gender_changed)
			body.gender = original_gender
		if(weight_changed)
			body.move_resist = original_move_resist
		if(scale != 1)
			body.resize /= scale
			body.update_transform()
		REMOVE_TRAIT(body, TRAIT_ARTIFACT_MORPHED, REF(src))
		body.regenerate_icons()
	body_ref = null
	original_sizes = null
	temporary_organs = null
	return ..()

/proc/artifact_arousal_level(mob/living/user)
	var/list/data = list()
	SEND_SIGNAL(user, COMSIG_SEX_GET_AROUSAL, data)
	return data["arousal"] || 0

/datum/stress_event/artifact_mood/warmth
	desc = "Касание оставило мягкое тепло."
	desc_en = "A touch left a gentle warmth."
	stress_change = -2

/datum/stress_event/artifact_mood/coolness
	desc = "Прохладное касание меня освежило."
	desc_en = "A cool touch refreshed me."
	stress_change = -2

/datum/artifact_effect/erp/empathic_link
	numeric_fields = "duration"
	abstract = FALSE
	name = "Эмпатическая связь"
	summary = "Связывает ощущения и выносливость"
	desc = "Временно связывает двух согласившихся. Партнёр ощущает половину прироста ощущений и трат выносливости другого."
	name_en = "Empathic Link"
	summary_en = "Links sensation and stamina"
	desc_en = "Temporarily binds two opted-in participants. Each feels half of the other's sensation gains and stamina expenditure."
	events = ARTIFACT_USE
	aimed = TRUE
	var/datum/weakref/wearer_ref
	var/datum/weakref/partner_ref
	var/link_timer
	var/list/last_sensation

/datum/artifact_effect/erp/empathic_link/on_trigger(event, mob/living/user, mob/living/target)
	if(target == user || !artifact_erp_allowed(target, user))
		return FALSE
	clear_link()
	wearer_ref = WEAKREF(user)
	partner_ref = WEAKREF(target)
	last_sensation = list()
	for(var/mob/living/participant in list(user, target))
		last_sensation[WEAKREF(participant)] = artifact_arousal_level(participant)
		RegisterSignal(participant, COMSIG_SEX_AROUSAL_CHANGED, PROC_REF(on_sensation))
		RegisterSignal(participant, COMSIG_LIVING_ADJUSTED, PROC_REF(on_stamina))
		RegisterSignal(participant, list(COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_ARTIFACT_ERP_PREF_CHANGED), PROC_REF(on_link_lost))
	link_timer = addtimer(CALLBACK(src, PROC_REF(clear_link)), duration(), TIMER_STOPPABLE)
	to_chat(user, span_notice(artifact_localize(user, "Вы чувствуете отклик эмпатической связи.", "You feel the empathic link resonate.")))
	to_chat(target, span_notice(artifact_localize(target, "Вы чувствуете отклик эмпатической связи.", "You feel the empathic link resonate.")))
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/erp/empathic_link/proc/clear_link()
	deltimer(link_timer)
	link_timer = null
	var/mob/living/user = wearer_ref?.resolve()
	var/mob/living/partner = partner_ref?.resolve()
	wearer_ref = null
	partner_ref = null
	last_sensation = null
	for(var/mob/living/participant in list(user, partner))
		UnregisterSignal(participant, list(COMSIG_SEX_AROUSAL_CHANGED, COMSIG_LIVING_ADJUSTED, COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_ARTIFACT_ERP_PREF_CHANGED))

/datum/artifact_effect/erp/empathic_link/proc/on_link_lost()
	SIGNAL_HANDLER
	clear_link()

/datum/artifact_effect/erp/empathic_link/proc/on_sensation(mob/living/source)
	SIGNAL_HANDLER
	var/datum/weakref/participant = WEAKREF(source)
	var/current = artifact_arousal_level(source)
	var/delta = current - last_sensation[participant]
	last_sensation[participant] = current
	if(delta > 0)
		share_change(source, delta, FALSE)

/datum/artifact_effect/erp/empathic_link/proc/on_stamina(mob/living/source, amount, resource_type, actual_delta)
	SIGNAL_HANDLER
	if(resource_type == STAMINA && actual_delta < 0)
		share_change(source, -actual_delta, TRUE)

/datum/artifact_effect/erp/empathic_link/proc/share_change(mob/living/source, amount, stamina_change)
	if(GLOB.artifact_sharing_sensation)
		return
	var/mob/living/user = wearer_ref?.resolve()
	var/mob/living/partner = partner_ref?.resolve()
	if(!artifact_erp_allowed(user, partner) || !artifact_erp_allowed(partner, user))
		clear_link()
		return
	var/mob/living/recipient = source == user ? partner : user
	GLOB.artifact_sharing_sensation = TRUE
	if(stamina_change)
		recipient.adjust_stamina(amount * 0.5, force_emote = FALSE, energy_loss_mult = 0)
	else
		artifact_arouse(recipient, amount * 0.5)
	GLOB.artifact_sharing_sensation = FALSE

/datum/artifact_effect/erp/empathic_link/on_unequip(mob/living/user, obj/item/source)
	clear_link()
	return ..()

/datum/artifact_effect/erp/empathic_link/Destroy()
	clear_link()
	return ..()

/datum/artifact_effect/erp/velvet_voice
	abstract = FALSE
	name = "Бархатный тембр"
	summary = "Смягчает голос до шёпота"
	desc = "При уровне ощущений выше 40 обычная местная речь носителя становится шёпотом."
	name_en = "Velvet Voice"
	summary_en = "Softens the voice to a whisper"
	desc_en = "Above 40 sensation, the wearer's ordinary local speech softens to a whisper."
	events = ARTIFACT_SPEECH

/datum/artifact_effect/erp/velvet_voice/on_equip(mob/living/user, obj/item/source)
	if(artifact_erp_allowed(user, user))
		RegisterSignal(user, COMSIG_MOB_LOCAL_SPEECH_MODE, PROC_REF(soften_voice))

/datum/artifact_effect/erp/velvet_voice/on_unequip(mob/living/user, obj/item/source)
	UnregisterSignal(user, COMSIG_MOB_LOCAL_SPEECH_MODE)
	return ..()

/datum/artifact_effect/erp/velvet_voice/proc/soften_voice(mob/living/user, list/modes)
	SIGNAL_HANDLER
	if(!modes[WHISPER_MODE] && artifact_erp_allowed(user, user) && artifact_arousal_level(user) > 40)
		modes[WHISPER_MODE] = MODE_WHISPER
		to_chat(user, span_notice(artifact_localize(user, "Ваш голос смягчается до тихого шёпота.", "Your voice softens to a quiet whisper.")))

/datum/artifact_effect/erp/follow_step
	abstract = FALSE
	name = "Танец марионетки"
	summary = "Связанный партнёр делает шаг следом"
	desc = "Согласившийся партнёр из активной Нити привязанности делает шаг следом, когда носитель отдаляется на две клетки."
	name_en = "Puppet Dance"
	summary_en = "A bonded partner takes a step after you"
	desc_en = "A consenting partner in an active Thread of Affection takes a step after the wearer when they move two tiles away."
	events = ARTIFACT_MOVE

/datum/artifact_effect/erp/follow_step/on_trigger(event, mob/living/user)
	if(GLOB.artifact_following)
		return FALSE
	for(var/obj/item/item in (user.held_items | user.get_equipped_items()))
		var/datum/component/artifact/artifact = item.GetComponent(/datum/component/artifact)
		if(artifact?.wearer != user)
			continue
		var/datum/artifact_effect/erp/tether/thread = locate() in artifact.effects
		var/mob/living/partner = thread?.partner_ref?.resolve()
		if(!artifact_erp_allowed(user, partner) || user.z != partner.z || get_dist(user, partner) != 2 || partner.stat != CONSCIOUS || partner.anchored || partner.buckled || HAS_TRAIT(partner, TRAIT_IMMOBILIZED) || !isturf(partner.loc))
			continue
		if(!artifact_shift_tile_clear(get_step_towards(partner, user), partner))
			continue
		GLOB.artifact_following = TRUE
		var/moved = step_towards(partner, user)
		GLOB.artifact_following = FALSE
		if(moved)
			note_activation_recipient(partner)
			return TRUE
	return FALSE

/datum/artifact_effect/erp/arousal_mark
	abstract = FALSE
	name = "Проявление метки"
	summary = "Проявляет светящуюся руну"
	desc = "При уровне ощущений от 50 на носителе проступает руна. Она исчезает при снижении уровня или снятии предмета."
	name_en = "Manifest Mark"
	summary_en = "Reveals a glowing rune"
	desc_en = "At 50 sensation or higher a rune appears on the wearer. It fades when sensation drops or the artifact is removed."
	events = ARTIFACT_AROUSAL
	var/datum/weakref/marked_ref

/datum/artifact_effect/erp/arousal_mark/on_equip(mob/living/user, obj/item/source)
	if(artifact_erp_allowed(user, user))
		on_trigger(ARTIFACT_AROUSAL, user, user, source, artifact_arousal_level(user))

/datum/artifact_effect/erp/arousal_mark/on_trigger(event, mob/living/user, atom/target, obj/item/source, level)
	if(level < 50)
		clear_mark()
		return FALSE
	if(!marked_ref)
		marked_ref = WEAKREF(user)
		RegisterSignal(user, COMSIG_ATOM_UPDATE_OVERLAYS, PROC_REF(add_mark))
		user.update_appearance(UPDATE_OVERLAYS)
	return TRUE

/datum/artifact_effect/erp/arousal_mark/proc/add_mark(mob/living/user, list/overlays)
	SIGNAL_HANDLER
	var/list/pattern = artifact_activation_pattern(ARTIFACT_ACT_SIGIL)
	overlays += artifact_visual_appearance(pattern[1], pattern[2], user, 135, "#CF87C4")

/datum/artifact_effect/erp/arousal_mark/proc/clear_mark()
	var/mob/living/user = marked_ref?.resolve()
	marked_ref = null
	if(user)
		UnregisterSignal(user, COMSIG_ATOM_UPDATE_OVERLAYS)
		user.update_appearance(UPDATE_OVERLAYS)

/datum/artifact_effect/erp/arousal_mark/on_unequip(mob/living/user, obj/item/source)
	clear_mark()
	return ..()

/datum/artifact_effect/erp/arousal_mark/Destroy()
	clear_mark()
	return ..()
