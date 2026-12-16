// Artifact-scale versions of common fantasy spells.

/datum/artifact_effect/arcane
	events = ARTIFACT_USE
	pool_flag = ARTIFACT_POOL_COMBAT

/datum/artifact_effect/arcane/missile
	numeric_fields = "bolts damage"
	abstract = FALSE
	name = "Мистический снаряд"
	summary = "Поражает выбранную цель силовым залпом"
	desc = "Выпускает залп по видимой цели с убывающим уроном снарядов. До модификаторов суммарный урон попаданий ограничен 220% базового."
	name_en = "Magic Missile"
	summary_en = "Hits the chosen target with a volley of force"
	desc_en = "Fires a volley of weakening darts at a visible target. The combined damage of landed darts is capped at 220% of base damage before modifiers."
	effect_color = "#83BDFA"
	mask_hint = ARTIFACT_MASK_GLOW
	activation_hint = ARTIFACT_ACT_MISSILE
	aimed = TRUE
	automatic_spell_visual = FALSE

/datum/artifact_effect/arcane/missile/on_trigger(event, mob/living/user, mob/living/target)
	if(!arcane_target(user, target))
		return FALSE
	var/darts = number("bolts")
	var/base_damage = number("damage")
	var/max_total = base_damage * 2.2
	var/dealt_total = 0
	var/landed = FALSE
	var/fired_darts = 0
	for(var/index in 1 to darts)
		if(!artifact_living_target(target) || dealt_total >= max_total)
			break
		var/step_damage = max(1, round(base_damage * (1 - (index - 1) * 0.2), 0.1))
		step_damage = min(step_damage, max_total - dealt_total)
		fired_darts++
		if(artifact_deal_damage(target, step_damage, count_guard = TRUE))
			dealt_total += step_damage
			landed = TRUE
	if(landed)
		note_activation_recipient(target)
		play_spell_visual(type, user, target, count = fired_darts)
	return landed

/datum/artifact_effect/arcane/shield
	numeric_fields = "duration guard"
	abstract = FALSE
	name = "Магический щит"
	summary = "Поглощает урон, пока заряжен барьер"
	desc = "Дымчатый барьер поглощает урон. На половине запаса дуги расходятся. При истощении щит лопается, по истечении времени плавно оседает."
	name_en = "Arcane Shield"
	summary_en = "Absorbs damage while its barrier lasts"
	desc_en = "A misty barrier absorbs damage. Its arcs split at half capacity. It shatters when depleted and settles like mist when it expires."
	effect_color = "#96D9EA"
	pool_flag = ARTIFACT_POOL_UTILITY
	mask_hint = ARTIFACT_MASK_OBJECT_AURA
	activation_hint = ARTIFACT_ACT_SHIELD
	automatic_spell_visual = FALSE
	spell_visual_condition = "arcane_ward"

/datum/artifact_effect/arcane/shield/on_trigger(event, mob/living/user)
	if(!add_condition(user, "arcane_ward", duration(), number("guard")))
		return FALSE
	notify_wearer(user,
		artifact_localize(user, "до [number("guard")] урона на [number("duration")] с.", "absorbs up to [number("guard")] damage for [number("duration")]s."),
		artifact_localize(user, "Воздух вокруг вас уплотняется.", "The air around you thickens."),
	)
	return TRUE

/datum/artifact_effect/arcane/burning_hands
	numeric_fields = "radius damage stacks"
	abstract = FALSE
	name = "Огненные руки"
	summary = "Обжигает и поджигает существ перед носителем"
	desc = "Выпускает конус пламени по направлению взгляда. Ближайшие цели получают ожоги и могут загореться."
	name_en = "Burning Hands"
	summary_en = "Burns creatures in front of the wearer"
	desc_en = "Sends a cone of flame in the direction you face. Nearby creatures burn and can catch fire."
	effect_color = "#F38149"
	mask_hint = ARTIFACT_MASK_EMBER
	activation_hint = ARTIFACT_ACT_FLASH
	automatic_spell_visual = FALSE

/datum/artifact_effect/arcane/burning_hands/on_trigger(event, mob/living/user)
	var/radius = number("radius")
	var/list/forward = list(user.dir, turn(user.dir, 45), turn(user.dir, -45))
	var/list/visible = view(radius, user)
	var/list/impacts = list()
	var/affected = 0
	var/ignited = 0
	for(var/mob/living/victim in visible)
		if(!(get_dir(user, victim) in forward) || !arcane_target(user, victim))
			continue
		var/turf/impact = get_turf(victim)
		var/did_damage = artifact_deal_damage(victim, number("damage"), BURN, count_guard = TRUE)
		var/fire_changed = FALSE
		if(artifact_living_target(victim))
			var/old_stacks = victim.fire_stacks
			victim.adjust_fire_stacks(number("stacks"))
			fire_changed = victim.fire_stacks > old_stacks
			if(victim.IgniteMob())
				fire_changed = TRUE
				ignited++
		if(did_damage || fire_changed)
			affected++
			note_activation_recipient(victim)
			if(impact)
				impacts |= impact
			if(!QDELETED(victim))
				impacts |= victim
	if(!affected)
		if(!holder?.identified)
			return fail_activation(artifact_localize(user, "Попробуйте повернуться к цели.", "Try facing your target."))
		return fail_activation(artifact_localize(user, "Пламя никого не задело. Дальность — [radius] кл.", "The flames hit no one. Range — [radius] tiles."))
	notify_wearer(user,
		artifact_localize(user, "задето целей — [affected], загорелось — [ignited].", "[affected] affected, [ignited] newly ignited."),
		artifact_localize(user, "Жар прокатывается перед вами.", "Heat rolls out in front of you."),
	)
	// Keep all impacts, including off-axis hits. Sample only three rays of the same visible area.
	if(holder?.settings?["spell_visibility"] != ARTIFACT_SPELL_ALWAYS_HIDDEN)
		for(var/direction in forward)
			var/turf/tile = get_turf(user)
			for(var/step_index in 1 to radius)
				tile = get_step(tile, direction)
				if(!tile || tile.density)
					break
				if(tile in visible)
					impacts |= tile
		render_spell_visual(artifact_spell_visual_profile(type), user, user, recipients = impacts)
	return TRUE

/datum/artifact_effect/arcane/misty_step
	numeric_fields = "distance"
	abstract = FALSE
	name = "Туманный шаг"
	summary = "Переносит владельца вперёд в дымке"
	desc = "Перемещает вас на несколько свободных клеток по направлению взгляда. Преграды и закрытые для перемещения места останавливают шаг."
	name_en = "Misty Step"
	summary_en = "Blinks the wearer forward in mist"
	desc_en = "Moves you several clear tiles in the direction you face. Obstacles and restricted areas stop the step."
	effect_color = "#BACAD9"
	pool_flag = ARTIFACT_POOL_UTILITY
	mask_hint = ARTIFACT_MASK_DISTORT
	activation_hint = ARTIFACT_ACT_MIST

/datum/artifact_effect/arcane/misty_step/on_trigger(event, mob/living/user)
	if(!artifact_shift_eligible(user))
		return FALSE
	var/turf/origin = get_turf(user)
	var/distance = number("distance")
	var/turf/destination = artifact_shift_destination(user, user.dir, distance, view(distance, user))
	if(!destination || !artifact_execute_shift(user, destination))
		return FALSE
	if(!user.invisibility && user.alpha >= 200)
		note_activation_recipient(origin)
	return TRUE

/datum/artifact_effect/arcane/hex
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Сглаз"
	summary = "Усиливает ваши удары по проклятой цели"
	desc = "Накладывает проклятие на выбранную цель: ваши удары наносят ей повышенный урон и дополнительно вытягивают выносливость. Порчу можно снять очищением."
	name_en = "Hex"
	summary_en = "Amplifies your strikes against the hexed target"
	desc_en = "Curses the chosen target so your hits deal increased damage and drain a little stamina. Cleansing dispels the curse."
	effect_color = "#B387DA"
	pool_flag = ARTIFACT_POOL_CHAOS
	mask_hint = ARTIFACT_MASK_RUNE
	activation_hint = ARTIFACT_ACT_HEX
	aimed = TRUE

/datum/artifact_effect/arcane/hex/on_trigger(event, mob/living/user, mob/living/target)
	if(!arcane_target(user, target))
		return FALSE
	return add_condition(target, "hex", duration(), percent())

/datum/artifact_effect/arcane/bless
	numeric_fields = "radius duration percent"
	abstract = FALSE
	name = "Благословение"
	summary = "Усиливает удары носителя и ближайших союзников"
	desc = "Временно увеличивает физический урон от ударов носителя и ближайших союзников."
	name_en = "Bless"
	summary_en = "Strengthens the wearer's and nearby allies' strikes"
	desc_en = "Temporarily increases the wearer's and nearby allies' physical strike damage."
	effect_color = "#EDD393"
	pool_flag = ARTIFACT_POOL_UTILITY
	mask_hint = ARTIFACT_MASK_GLOW
	activation_hint = ARTIFACT_ACT_BLESS

/datum/artifact_effect/arcane/bless/on_trigger(event, mob/living/user)
	var/radius = number("radius")
	for(var/mob/living/ally in view(radius, user))
		if(ally == user || user.ai_targeting_ally_check(ally, ignore_neutral = TRUE))
			add_condition(ally, "guidance", duration(), percent())
	return TRUE

/datum/artifact_effect/arcane/counterspell
	numeric_fields = "duration"
	abstract = FALSE
	name = "Антимагический импульс"
	summary = "Срывает наведение заклинания или заглушает артефакт"
	desc = "Срывает наведение магии у выбранного существа и ненадолго блокирует его следующее заклинание. По предмету импульс подавляет артефактные свойства."
	name_en = "Counterspell Pulse"
	summary_en = "Interrupts spell targeting or suppresses an artifact"
	desc_en = "Disrupts spell targeting and briefly blocks the target's next spell. When aimed at an item, suppresses its artifact properties."
	effect_color = "#8EE2CC"
	pool_flag = ARTIFACT_POOL_CHAOS
	mask_hint = ARTIFACT_MASK_DISTORT
	activation_hint = ARTIFACT_ACT_COUNTER
	aimed = TRUE

/datum/artifact_effect/arcane/counterspell/on_trigger(event, mob/living/user, atom/target)
	if(isitem(target))
		var/datum/component/artifact/other = target.GetComponent(/datum/component/artifact)
		if(QDELETED(other) || other == holder)
			return FALSE
		return other.suppress_for(duration())
	if(!arcane_target(user, target))
		return FALSE
	var/mob/living/victim = target
	var/datum/action/cooldown/spell/aiming = victim.click_intercept
	if(istype(aiming))
		aiming.unset_click_ability(victim, refund_cooldown = TRUE)
	return add_condition(victim, "counterspell", duration(), 1)

/datum/artifact_effect/arcane/proc/arcane_target(mob/living/user, atom/target)
	return target != user && artifact_living_target(target) && !HAS_TRAIT(target, TRAIT_ANTIMAGIC)

/datum/artifact_condition/proc/on_spell_start(mob/living/target, datum/action/action)
	SIGNAL_HANDLER
	if(!istype(action, /datum/action/cooldown/spell))
		return NONE
	to_chat(target, span_warning(artifact_localize(target, "Антимагический импульс срывает ваше заклинание.", "The antimagic pulse interrupts your spell.")))
	qdel(src)
	return COMPONENT_BLOCK_ABILITY_START

/datum/artifact_effect/arcane/compelled_duel
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Маяк дуэли"
	summary = "Ослабляет удары цели по другим"
	desc = "Помеченный противник наносит меньше урона всем, кроме носителя артефакта. Дальность применения четыре клетки."
	name_en = "Compelled Duel"
	summary_en = "Weakens attacks against others"
	desc_en = "Marks an opponent within four tiles. Their damage against anyone but the artifact's wearer is reduced."
	aimed = TRUE
	effect_color = "#DCB77B"
	activation_hint = ARTIFACT_ACT_SIGIL

/datum/artifact_effect/arcane/compelled_duel/on_trigger(event, mob/living/user, mob/living/target)
	if(!arcane_target(user, target))
		return FALSE
	return add_condition(target, "duel", duration(), percent())

/datum/artifact_effect/arcane/mana_siphon
	numeric_fields = "mana damage"
	abstract = FALSE
	name = "Сифон эфира"
	summary = "Вытягивает ману у цели при попадании"
	desc = "При попадании отнимает ману у цели и восполняет запас носителя. Избыток рассеивается. Если у носителя нет запаса маны, эфир обжигает цель."
	name_en = "Aether Siphon"
	summary_en = "Drains mana from the target on hit"
	desc_en = "On hit, drains the target's mana and refills the wearer's pool. Excess mana dissipates. If the wearer has no mana pool, the aether burns the target."
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	events = ARTIFACT_HIT
	effect_color = "#7CC9E8"
	mask_hint = ARTIFACT_MASK_GLOW

/datum/artifact_effect/arcane/mana_siphon/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || HAS_TRAIT(target, TRAIT_ANTIMAGIC) || !target.mana_pool || target.mana_pool.amount <= 0)
		return FALSE
	var/drained = min(number("mana"), target.mana_pool.amount)
	if(drained <= 0)
		return FALSE
	target.mana_pool.adjust_mana(-drained)
	if(user.mana_pool)
		user.mana_pool.adjust_mana(drained)
	else
		artifact_deal_damage(target, min(drained, number("damage")), BURN)
	note_activation_recipient(target)
	return TRUE
