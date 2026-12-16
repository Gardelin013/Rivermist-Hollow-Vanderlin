GLOBAL_DATUM_INIT(artifact_job_listener, /datum/artifact_job_listener, new)

/datum/job
	var/appraise_flags = NONE

/datum/job/guild_master_wizard
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/guild_wizard_apprentice
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/guild_wizard
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/guild_wizard
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar_apprentice/librarian
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar/archivist
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar/explorer
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar/artificer
	appraise_flags = APPRAISE_INVENTOR

/datum/job/advclass/town_scholar_apprentice/artificer
	appraise_flags = APPRAISE_INVENTOR

/datum/job/lord
	appraise_flags = APPRAISE_NOBLE

/datum/job/burgmeister
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/burgmeister
	appraise_flags = APPRAISE_NOBLE

/datum/job/councilor
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/councilor
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/servant/concubine
	appraise_flags = APPRAISE_NOBLE

/datum/job/waterdeep_merchant
	appraise_flags = APPRAISE_NOBLE

/datum/job/waterdeep_guild_assistant
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/waterdeep_guild_assistant
	appraise_flags = APPRAISE_NOBLE

/datum/artifact_job_listener/New()
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_JOB_AFTER_SPAWN, PROC_REF(on_job_spawn))

/datum/artifact_job_listener/proc/on_job_spawn(datum/source, datum/job/job, mob/living/carbon/human/spawned, client/player_client)
	SIGNAL_HANDLER
	if(!istype(spawned) || !job)
		return

	var/flags = job.appraise_flags
	if(!flags && job.title == "Consort")
		flags = APPRAISE_NOBLE
	var/spell_path
	switch(flags)
		if(APPRAISE_ACADEMIC)
			spell_path = /datum/action/cooldown/spell/undirected/artifact_appraise
		if(APPRAISE_INVENTOR)
			spell_path = /datum/action/cooldown/spell/undirected/artifact_appraise/inventor
		if(APPRAISE_NOBLE)
			spell_path = /datum/action/cooldown/spell/undirected/artifact_appraise/noble
	// A later job assignment must not revoke a spell taught through Give Spell.
	var/already_known = FALSE
	for(var/datum/action/cooldown/spell/undirected/artifact_appraise/known in spawned.actions)
		if(known.type == spell_path)
			already_known = TRUE
		else if(known.from_job)
			qdel(known)
	if(spell_path && !already_known)
		var/datum/action/cooldown/spell/undirected/artifact_appraise/assessment = new spell_path(spawned)
		assessment.from_job = TRUE
		assessment.Grant(spawned)

/datum/action/cooldown/spell/undirected/artifact_appraise
	name = "Изучить артефакт"
	desc = "Appraise Artifact — study the properties and distortions of the item in your active hand for 12 seconds."
	button_icon = 'modular_rmh/modular/artifacts/artifact_actions.dmi'
	button_icon_state = "artifact_study"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_PHASED | AB_CHECK_HANDS_BLOCKED
	show_to_observers = FALSE
	spell_type = NONE
	associated_skill = /datum/attribute/skill/misc/reading
	has_visual_effects = FALSE
	sound = null
	charge_required = FALSE
	cast_range = 0
	cooldown_time = 60 SECONDS
	shared_cooldown = "artifact_appraise"
	var/appraise_flags = APPRAISE_ACADEMIC
	var/from_job = FALSE
	var/name_en = "Appraise Artifact"
	var/desc_ru = "Изучить свойства и искажения предмета в активной руке за 12 секунд."

/datum/action/cooldown/spell/undirected/artifact_appraise/inventor
	name = "Изучить артефакт — ядро"
	desc = "Appraise Artifact — study the core and extraction risk of the item in your active hand for 12 seconds."
	button_icon_state = "artifact_core"
	appraise_flags = APPRAISE_INVENTOR
	name_en = "Appraise Artifact — Core"
	desc_ru = "Изучить ядро предмета в активной руке и оценить риск извлечения за 12 секунд."

/datum/action/cooldown/spell/undirected/artifact_appraise/noble
	name = "Изучить артефакт — ценность"
	desc = "Appraise Artifact — estimate the rarity and value of the item in your active hand in 12 seconds."
	button_icon_state = "artifact_value"
	appraise_flags = APPRAISE_NOBLE
	name_en = "Appraise Artifact — Value"
	desc_ru = "Оценить редкость и стоимость предмета в активной руке за 12 секунд."

/datum/action/cooldown/spell/undirected/artifact_appraise/Grant(mob/grant_to)
	if(grant_to)
		localize_button(grant_to)
	return ..()

/datum/action/cooldown/spell/undirected/artifact_appraise/proc/localize_button(mob/user)
	name = artifact_localize(user, initial(name), name_en)
	desc = artifact_localize(user, desc_ru, initial(desc))

/proc/refresh_artifact_action_language(mob/user)
	for(var/datum/action/action as anything in user?.actions)
		if(istype(action, /datum/action/cooldown/spell/undirected/artifact_appraise))
			var/datum/action/cooldown/spell/undirected/artifact_appraise/assessment = action
			assessment.localize_button(user)
		else if(istype(action, /datum/action/cooldown/artifact_activate))
			var/datum/action/cooldown/artifact_activate/activation = action
			activation.localize_button(user)
		else
			continue
		action.build_all_button_icons(force = TRUE)

/datum/action/cooldown/spell/undirected/artifact_appraise/before_cast(atom/cast_on)
	if(!isliving(owner) || !IsAvailable())
		return SPELL_CANCEL_CAST
	var/mob/living/user = owner
	var/obj/item/item = user.get_active_held_item()
	if(!item)
		to_chat(user, span_warning(artifact_localize(user, "Возьмите предмет в активную руку.", "Hold the item in your active hand.")))
		return SPELL_CANCEL_CAST
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	// Normal charge time scales with stats and ignores hand changes. Study requires the same item for 12s.
	if(!do_after(user, 12 SECONDS, target = item, timed_action_flags = IGNORE_SLOWDOWNS, display_over_user = TRUE))
		return . | SPELL_CANCEL_CAST
	if(QDELETED(src) || QDELETED(item) || owner != user || !IsAvailable() || user.get_active_held_item() != item)
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/undirected/artifact_appraise/cast(atom/cast_on)
	var/mob/living/user = owner
	var/obj/item/item = user.get_active_held_item()
	. = ..()
	if(QDELETED(item) || user != owner || user.get_active_held_item() != item)
		return
	var/datum/component/artifact/artifact = item.GetComponent(/datum/component/artifact)
	if(!artifact)
		to_chat(user, span_notice(artifact_localize(user, "В [item] не чувствуется артефактного резонанса.", "You sense no artifact resonance in [item].")))
		return
	artifact.identify(user)
	var/report = artifact.appraisal(appraise_flags, user)
	to_chat(user, report)
	var/obj/item/paper/sheet = user.get_inactive_held_item()
	if(istype(sheet) && sheet.writable && (!sheet.info || !length(trim(sheet.info))))
		INVOKE_ASYNC(src, PROC_REF(write_appraisal_certificate), user, item, sheet, report)

/datum/action/cooldown/spell/undirected/artifact_appraise/proc/write_appraisal_certificate(mob/living/user, obj/item/item, obj/item/paper/sheet, report)
	var/yes_option = artifact_localize(user, "Да", "Yes")
	var/no_option = artifact_localize(user, "Нет", "No")
	var/choice = tgui_alert(user, artifact_localize(user, "Записать отчёт оценки на пергамент?", "Record the appraisal report onto the parchment?"), artifact_localize(user, "Запись оценки", "Record Appraisal"), list(yes_option, no_option))
	if(choice != yes_option)
		return
	if(QDELETED(user) || QDELETED(sheet) || QDELETED(item) || !user.is_holding(sheet) || !sheet.writable || (sheet.info && length(trim(sheet.info))))
		return
	artifact_record_appraisal(sheet, user, item, report)
	to_chat(user, span_notice(artifact_localize(user, "Вы записываете отчёт оценки на [sheet].", "You record the appraisal report onto [sheet].")))

/// Spells write on an offered sheet. A successful scroll reading supplies its own sheet.
/proc/artifact_record_appraisal(obj/item/paper/sheet, mob/living/user, obj/item/item, report)
	var/header = artifact_localize(user, "<b>Свиток оценки</b><br>Оценщик: [html_encode(user.name)]<br><br>", "<b>Appraisal Certificate</b><br>Appraiser: [html_encode(user.name)]<br><br>")
	sheet.info = "[header][report]"
	sheet.writable = FALSE
	sheet.updateinfolinks()
	sheet.update_appearance(UPDATE_ICON_STATE)
	sheet.name = artifact_localize(user, "Оценка: [item.name]", "Appraisal: [item.name]")

/datum/component/artifact/proc/identify(mob/living/user)
	remember_spell_reader(user)
	if(identified)
		return
	identified = TRUE
	// Identification reveals the action globally. Personal attunement continues while worn.
	if(activation)
		activation.localize_button(user)
		activation.reveal_buttons()
	apply_item_visual_mask(mask_color)

/datum/artifact_effect/proc/display_name(mob/reader)
	var/tint = istype(src, /datum/artifact_debuff) ? "#F3A29A" : effect_color
	return "<b><font color='[tint]'>[html_encode(localized_name(reader))]</font></b>"

/datum/artifact_resonance/proc/heading(mob/reader)
	return "<b><font color='[color]'>[html_encode(title(reader))]</font></b>"

/// One private receipt per awakening. Only successful public effects participate.
/datum/component/artifact/proc/awakening_report(mob/living/user, list/fired, datum/artifact_resonance/pair)
	if(!length(fired))
		return null
	var/list/lines = list()
	if(identified && pair)
		lines += "[pair.heading(user)] — [html_encode(pair.line(user, settings))]"
	var/list/short_names = list()
	for(var/datum/artifact_effect/effect as anything in effects)
		if(effect.pool_flag == ARTIFACT_POOL_ERP || !(effect.type in fired))
			continue
		var/capacity = effect.number("charges")
		if(!identified)
			if(capacity)
				short_names += "[effect.charges]/[capacity]"
			continue
		var/label = effect.display_name(user)
		if(capacity)
			label += " ([effect.charges]/[capacity])"
		var/detail = awakening_details?[effect.type]
		if(detail)
			lines += "[label] — [detail]"
		else
			short_names += label
	if(length(short_names))
		var/summary = jointext(short_names, " · ")
		if(!identified)
			return span_notice(artifact_localize(user, "Осталось зарядов — [summary].", "Charges remaining — [summary]."))
		lines += summary
	return length(lines) ? span_notice(jointext(lines, "<br>")) : null

/datum/component/artifact/proc/appraisal(flags, mob/living/user)
	var/obj/item/item = parent
	var/list/report = list(span_notice("<b>[html_encode(item.name)]</b>"))
	if(event_mask & ARTIFACT_USE)
		report += span_notice(artifact_localize(user, "Доступно пробуждение. Используйте кнопку «Пробудить» среди действий предмета.", "Awakening unlocked. Use the Awaken button in your item actions."))
	if(flags & APPRAISE_ACADEMIC)
		var/list/paths = list()
		for(var/datum/artifact_effect/entry as anything in effects)
			paths += entry.type
		var/datum/artifact_resonance/pair = artifact_matching_resonance(paths, settings["resonance"])
		if(pair)
			var/datum/artifact_effect/left = pair.first
			var/datum/artifact_effect/right = pair.second
			var/first_name = html_encode(artifact_localize(user, initial(left.name), initial(left.name_en) || initial(left.name)))
			var/second_name = html_encode(artifact_localize(user, initial(right.name), initial(right.name_en) || initial(right.name)))
			report += "[pair.heading(user)] · [artifact_localize(user, "при совместном пробуждении", "when both awaken")] «[first_name]» + «[second_name]»"
		var/reading = user ? artifact_skill_tier(user, /datum/attribute/skill/misc/reading) : ARTIFACT_RARITY_LEGENDARY
		var/math = user ? artifact_skill_tier(user, /datum/attribute/skill/labor/mathematics) : ARTIFACT_RARITY_LEGENDARY
		var/mastery = max(reading, math)
		var/depth = (rarity <= ARTIFACT_RARITY_UNCOMMON || mastery >= rarity - 1) ? 3 : (mastery >= rarity - 3 ? 2 : 1)
		for(var/datum/artifact_effect/effect as anything in effects)
			report += "[effect.display_name(user)] · [artifact_event_description(effect.events, user)]"
			if(depth == 1)
				report += effect.localized_summary(user)
			else
				report += effect.localized_description(user)
				if(length(effect.numbers))
					report += effect.appraised_numbers(user)
				if(istype(effect, /datum/artifact_effect/story) && length(settings["story_text"]))
					report += artifact_localize(user, "Запись «[html_encode(settings["story_text"])]».", "Inscription: “[html_encode(settings["story_text"])]”.")
		if(depth >= 2 && (pool_flags & ARTIFACT_POOL_ERP))
			report += erp_appraisal(user)
		if(depth >= 2 && (event_mask & ARTIFACT_USE))
			report += artifact_localize(user, "Базовая перезарядка пробуждения — [activation_seconds] с. На неё влияют сродство и перегрузка носителя.", "Base awakening cooldown is [activation_seconds]s. The wearer's attunement and overload modify it.")
		if(depth == 1)
			report += span_warning(artifact_localize(user, "Навыка Чтения или Математики недостаточно, чтобы определить точные числа и побочные искажения.", "Your Reading or Mathematics skill is insufficient to determine exact numbers and distortions."))
		else if(depth == 2)
			if(length(debuffs))
				report += span_warning(artifact_localize(user, "В структуре ощущаются скрытые побочные искажения, но для их изучения нужен более высокий навык Чтения или Математики.", "Hidden distortions can be felt in the structure, but higher Reading or Mathematics skill is needed to study them."))
			else
				report += artifact_localize(user, "Побочных искажений нет.", "There are no distortions.")
		else if(length(debuffs))
			report += span_warning("<b>[artifact_localize(user, "Побочные искажения", "Distortions")]</b>")
			for(var/datum/artifact_debuff/debuff as anything in debuffs)
				report += "[debuff.display_name(user)] · [artifact_event_description(debuff.events, user)]. [debuff.localized_description(user)]"
				if(length(debuff.numbers))
					report += debuff.appraised_numbers(user)
		else
			report += artifact_localize(user, "Побочных искажений нет.", "There are no distortions.")
	if(flags & APPRAISE_INVENTOR)
		var/core = html_encode(artifact_core_label(user, core_type))
		var/success = 100 - extraction_risk(user)
		report += artifact_localize(user, "Ядро: [core]. Стабильность: [core_stability]%. Выхлоп: [exhaust_level]%.", "Core: [core]. Stability: [core_stability]%. Exhaust: [exhaust_level]%.")
		report += artifact_localize(user, "Шанс сохранить ядро при навыках оценщика — [success]%.", "Core survival chance with the appraiser's skills is [success]%.")
		for(var/datum/artifact_effect/effect as anything in effects)
			report += "• [span_notice(effect.localized_summary(user))]."
	if(flags & APPRAISE_NOBLE)
		report += artifact_localize(user, "Редкость: [rarity] из [ARTIFACT_RARITY_LEGENDARY]. Оценка: [estimated_value] монет.", "Rarity: [rarity] of [ARTIFACT_RARITY_LEGENDARY]. Estimated value: [estimated_value] coins.")
		for(var/datum/artifact_effect/effect as anything in effects)
			report += "• [effect.display_name(user)] · [effect.localized_summary(user)]."
	if(length(settings["crafted_by"]))
		report += artifact_localize(user, "Клеймо мастера: [html_encode(settings["crafted_by"])].", "Maker's mark: [html_encode(settings["crafted_by"])].")
	if(user)
		report += skill_observations(user, include_maker = FALSE, include_effects = FALSE)
	return jointext(report, "<br>")

/datum/artifact_effect/proc/appraised_numbers(mob/living/user)
	var/list/catalog = artifact_parameter_catalog()
	var/list/values = list()
	for(var/field in numbers)
		var/list/definition = catalog[field]
		var/amount = field == "charges" ? "[charges]/[numbers[field]]" : "[numbers[field]]"
		values += "[artifact_localize(user, definition[2], definition[1])] [amount]"
	return jointext(values, " · ")

/datum/component/artifact/proc/skill_observations(mob/living/user, extended = TRUE, include_maker = TRUE, include_effects = TRUE)
	var/list/observations = list()
	var/reading = artifact_skill_tier(user, /datum/attribute/skill/misc/reading)
	var/mathematics = artifact_skill_tier(user, /datum/attribute/skill/labor/mathematics)
	var/exhaust_bonus = exhaust_level >= 55 ? 1 : 0
	if(reading + exhaust_bonus >= 2)
		observations += artifact_localize(user, "Чтение: в узоре различимы руны артефакта.", "Reading: you recognize artifact runes in the pattern.")
		if(extended && include_effects && reading >= 4)
			var/datum/artifact_effect/primary = effects[1]
			if(primary.pool_flag != ARTIFACT_POOL_ERP)
				observations += artifact_localize(user, "Первая руна пробуждается [artifact_event_description(primary.events, user)].", "The first rune wakes [artifact_event_description(primary.events, user)].")
	if(mathematics + exhaust_bonus >= 3)
		var/phase = rarity > 3 ? artifact_localize(user, "многослойный", "multilayered") : artifact_localize(user, "простой", "simple")
		observations += artifact_localize(user, "Математика: резонанс [phase].", "Mathematics: the resonance is [phase].")
		if(extended && mathematics >= 4)
			var/ceiling = artifact_roll_ceiling(rarity)
			observations += artifact_localize(user, "Математика даёт потолок естественного броска [ceiling].", "Mathematics indicates a natural roll ceiling of [ceiling].")
	if(extended)
		if(include_maker && length(settings["crafted_by"]))
			observations += artifact_localize(user, "Клеймо мастера: [html_encode(settings["crafted_by"])].", "Maker's mark: [html_encode(settings["crafted_by"])].")
		if(!include_effects)
			return observations
		var/list/discovered = get_discovered_effects(user)
		if(length(discovered))
			var/list/known_lines = list()
			for(var/datum/artifact_effect/effect as anything in effects)
				if(effect.type in discovered)
					known_lines += "• [effect.display_name(user)] · [effect.localized_summary(user)]."
			if(length(known_lines))
				observations += span_notice("<b>[artifact_localize(user, "Опыт владения", "Wielder's Experience")]</b>")
				observations += known_lines
		if(artifact_insight_skill(user) >= 4)
			var/has_academic = FALSE
			for(var/datum/action/cooldown/spell/undirected/artifact_appraise/assessment in user.actions)
				if(assessment.appraise_flags & APPRAISE_ACADEMIC)
					has_academic = TRUE
					break
			if(!has_academic)
				var/list/insight_lines = list()
				for(var/datum/artifact_effect/effect as anything in effects)
					if(effect.pool_flag == ARTIFACT_POOL_ERP)
						continue
					insight_lines += "• [effect.display_name(user)] · [artifact_event_description(effect.events, user)]"
				if(length(insight_lines))
					observations += span_notice("<b>[artifact_localize(user, "Глубокий анализ", "Deep Analysis")]</b>")
					observations += insight_lines
				if(length(debuffs))
					observations += span_warning(artifact_localize(user, "В структуре ощущаются побочные искажения.", "Side distortions can be felt in the structure."))
	return observations

/datum/component/artifact/proc/on_artifact_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(isliving(user))
		examine_list += skill_observations(user, extended = FALSE)
		show_skill_insight(user)

/datum/component/artifact/proc/on_artifact_examine_more(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(isliving(user))
		examine_list += skill_observations(user)
		if(artifact_insight_skill(user) >= 3)
			remember_spell_reader(user)
		show_skill_insight(user)

/datum/component/artifact/proc/show_skill_insight(mob/living/user)
	var/obj/item/item = parent
	if(!user.client || QDELETED(item) || !isturf(item.loc) || item.invisibility > user.see_invisible || get_dist(user, item) > ARTIFACT_USE_RANGE)
		return
	var/skill = artifact_insight_skill(user) + (exhaust_level >= 55 ? 1 : 0)
	if(skill < 3)
		return
	for(var/datum/artifact_insight/previous as anything in insights)
		if(previous.viewer == user && !previous.intimate)
			qdel(previous)
			break
	var/datum/artifact_insight/glimpse = new(src, user, item, mask_color, skill)
	LAZYADD(insights, glimpse)

/proc/artifact_insight_skill(mob/living/user)
	return min(artifact_skill_tier(user, /datum/attribute/skill/misc/reading), artifact_skill_tier(user, /datum/attribute/skill/labor/mathematics))

/datum/component/artifact/proc/clear_insights()
	var/list/old_insights = insights
	insights = null
	QDEL_LIST(old_insights)

/// A short-lived overlay sent to one client. It never becomes part of the item's appearance.
/datum/artifact_insight
	var/datum/component/artifact/artifact
	var/mob/living/viewer
	var/client/viewing_client
	var/image/glimpse
	var/expiry
	var/intimate

/datum/artifact_insight/New(datum/component/artifact/source, mob/living/reader, atom/item, tint, skill, private_indicator = FALSE, lifetime)
	artifact = source
	viewer = reader
	viewing_client = reader.client
	intimate = private_indicator
	glimpse = isliving(item) ? image(item.appearance, item, layer = FLOAT_LAYER) : image(item.icon, item, item.icon_state, FLOAT_LAYER, item.dir)
	glimpse.filters = filter(type = "outline", size = skill >= 4 ? 2 : 1, color = "[tint]DE")
	glimpse.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	viewing_client.images += glimpse
	RegisterSignal(reader, list(COMSIG_MOB_LOGOUT, COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(viewer_lost))
	if(!intimate || lifetime)
		expiry = addtimer(CALLBACK(src, PROC_REF(expire)), lifetime || ((skill >= 4 ? 14 : 9) SECONDS), TIMER_STOPPABLE)

/datum/artifact_insight/proc/viewer_lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/artifact_insight/proc/expire()
	expiry = null
	qdel(src)

/datum/artifact_insight/Destroy()
	deltimer(expiry)
	if(viewer)
		UnregisterSignal(viewer, list(COMSIG_MOB_LOGOUT, COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH))
	viewing_client?.images.Remove(glimpse)
	if(artifact)
		LAZYREMOVE(artifact.insights, src)
	artifact = null
	viewer = null
	viewing_client = null
	glimpse = null
	return ..()

/proc/artifact_can_inscribe_scroll(mob/living/user)
	if(!isliving(user))
		return FALSE
	for(var/datum/action/cooldown/spell/undirected/artifact_appraise/assessment in user.actions)
		if(assessment.appraise_flags & APPRAISE_ACADEMIC)
			return TRUE
	return artifact_insight_skill(user) >= 3

/// One-use scroll that identifies an artifact without academic training.
/obj/item/artifact_identify_scroll
	name = "scroll of artifact appraisal"
	desc = "Gives a noble’s appraisal of an artifact, listing its rarity, estimated value and a brief account of its properties."
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "scrollpurple"
	w_class = WEIGHT_CLASS_TINY
	dropshrink = 0.6
	sellprice = 25
	drop_sound = 'sound/foley/dropsound/paper_drop.ogg'
	var/appraise_flags = APPRAISE_NOBLE
	var/inscribed_by
	var/in_use = FALSE

/obj/item/artifact_identify_scroll/master
	name = "master scroll of artifact appraisal"
	desc = "Gives the same report as the Appraise Artifact spell. Reading or Mathematics determines how much detail you can discern."
	icon_state = "scrollyellow"
	sellprice = 50
	appraise_flags = APPRAISE_ACADEMIC

/obj/item/artifact_identify_scroll/get_examine_name(mob/user, use_article = TRUE)
	. = ..()
	if(name == initial(name))
		return artifact_localize(user, appraise_flags == APPRAISE_ACADEMIC ? "<b>мастерский свиток опознания артефактов</b>" : "<b>свиток опознания артефактов</b>", .)

/obj/item/artifact_identify_scroll/get_examine_desc(mob/user)
	var/description = appraise_flags == APPRAISE_ACADEMIC ? "Даёт тот же отчёт, что и заклинание «Изучить артефакт». Подробность зависит от Чтения или Математики." : "Даёт дворянскую оценку артефакта с указанием редкости, примерной цены и кратким описанием свойств."
	. = artifact_localize(user, description, ..())
	. += artifact_localize(user, " Вне боя нажмите свитком ЛКМ по предмету или активируйте свиток в руке, держа предмет в другой. Через 20 секунд на месте свитка появится письменный отчёт. Если предмет обычный, свиток сохранится.", " Outside combat, left-click an item with the scroll or use it in hand with the item in your other hand. After 20 seconds, the scroll becomes a written report. Ordinary items leave the scroll intact.")

/obj/item/artifact_identify_scroll/examine(mob/user)
	. = ..()
	if(length(inscribed_by))
		. += span_notice(artifact_localize(user, "Начертан: [html_encode(inscribed_by)].", "Inscribed by: [html_encode(inscribed_by)]."))

/obj/item/artifact_identify_scroll/attack_self(mob/user)
	if(!isliving(user))
		return ..()
	var/mob/living/reader = user
	if(reader.cmode)
		return ..()
	var/obj/item/other = reader.get_inactive_held_item()
	if(!other)
		to_chat(reader, span_warning(artifact_localize(reader, "Возьмите артефакт во вторую руку или примените свиток ЛКМ по предмету.", "Hold the artifact in your other hand or use the scroll directly on an item.")))
		return
	try_identify(reader, other)

/obj/item/artifact_identify_scroll/interact_with_atom(atom/target, mob/living/user, list/modifiers)
	if(user.cmode || !isitem(target) || target == src)
		return ..()
	try_identify(user, target)
	return ITEM_INTERACT_SUCCESS

/obj/item/artifact_identify_scroll/proc/can_identify_target(mob/living/user, obj/item/target_item)
	if(QDELETED(src) || QDELETED(user) || QDELETED(target_item) || target_item == src)
		return FALSE
	if(user.stat != CONSCIOUS || user.cmode || HAS_TRAIT(user, TRAIT_HANDS_BLOCKED) || !user.is_holding(src))
		return FALSE
	return user.is_holding(target_item) || (isturf(target_item.loc) && user.Adjacent(target_item))

/obj/item/artifact_identify_scroll/proc/try_identify(mob/living/user, obj/item/target_item)
	if(in_use || !can_identify_target(user, target_item))
		return
	// Do not reveal resonance through the start message or the progress bar.
	in_use = TRUE
	to_chat(user, span_notice(artifact_localize(user, "Вы разворачиваете свиток и начинаете сверять руны с предметом. Изучение займёт 20 секунд.", "You unroll the scroll and compare its runes with the item. The reading takes 20 seconds.")))
	var/completed = do_after(user, 20 SECONDS, target = target_item, timed_action_flags = IGNORE_SLOWDOWNS, display_over_user = TRUE)
	if(QDELETED(src))
		return
	in_use = FALSE
	if(!completed || !can_identify_target(user, target_item))
		return
	var/datum/component/artifact/artifact = target_item.GetComponent(/datum/component/artifact)
	if(!artifact)
		to_chat(user, span_notice(artifact_localize(user, "В [target_item] не чувствуется артефактного резонанса. Свиток остался цел.", "You sense no artifact resonance in [target_item]. The scroll remains intact.")))
		return

	// A second reader may need a different assessment, even after identification.
	artifact.identify(user)
	var/report = artifact.appraisal(appraise_flags, user)
	var/obj/item/paper/sheet = new(get_turf(user))
	artifact_record_appraisal(sheet, user, target_item, report)
	to_chat(user, report)
	playsound(user, 'sound/items/gem.ogg', 30, TRUE, -3)
	if(!user.visible_message_suppression_count)
		for(var/mob/witness in viewers(DEFAULT_MESSAGE_RANGE, user))
			if(witness == user || !witness.client || witness.see_invisible < user.invisibility)
				continue
			witness.show_message(span_notice(artifact_localize(witness, "[user] разворачивает свиток. Руны вспыхивают и складываются в строчки текста.", "[user] unfurls a scroll. The runes flare and settle into lines of writing.")), MSG_VISUAL)
	qdel(src)
	if(user.put_in_hands(sheet))
		to_chat(user, span_notice(artifact_localize(user, "На месте рун проступает письменный отчёт.", "A written appraisal appears in place of the runes.")))
	else
		to_chat(user, span_notice(artifact_localize(user, "Лист с отчётом падает к вашим ногам.", "The written appraisal falls at your feet.")))
