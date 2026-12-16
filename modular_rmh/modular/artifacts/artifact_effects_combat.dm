// Damage, support and utility properties use the same event contract.

/datum/artifact_effect/fire
	pool_flag = ARTIFACT_POOL_COMBAT
	effect_color = "#E67040"
	events = ARTIFACT_HIT
	allowed_categories = ARTIFACT_CAT_WEAPON

/datum/artifact_effect/fire/brand
	numeric_fields = "stacks"
	abstract = FALSE
	name = "Тлеющее клеймо"
	summary = "Поджигает противника"
	desc = "Поджигает цель, оставляя её гореть после удара."
	name_en = "Ember Brand"
	summary_en = "Ignites on hit"
	desc_en = "Ignites the target and adds a small burn."

/datum/artifact_effect/fire/brand/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	target.adjust_fire_stacks(number("stacks"))
	target.IgniteMob()
	return TRUE

/datum/artifact_effect/fire/cinder
	numeric_fields = "damage"
	abstract = FALSE
	name = "Раскалённая кромка"
	summary = "Наносит ожог"
	desc = "Оставляет дымку жара на четыре секунды. Горящая цель получает на 35% больше дополнительного урона."
	name_en = "Scarlet Cinder"
	summary_en = "Adds burn damage on hit"
	desc_en = "Leaves heat haze for four seconds. Burning targets take 35% more bonus damage."

/datum/artifact_effect/fire/cinder/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	var/turf/tile = get_turf(target)
	if(!artifact_deal_damage(target, number("damage") * (target.on_fire ? 1.35 : 1), BURN))
		return FALSE
	show_haze(tile, 4 SECONDS, effect_color)
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/fire/wave
	numeric_fields = "radius damage"
	abstract = FALSE
	name = "Волна углей"
	summary = "Обжигает существ рядом с целью"
	desc = "Обжигает существ в радиусе попадания."
	name_en = "Circle of Heat"
	summary_en = "Burns creatures near the target"
	desc_en = "Scorches creatures around the point of impact."

/datum/artifact_effect/fire/wave/on_trigger(event, mob/living/user, mob/living/target)
	return burst(user, target, number("radius"), number("damage"), BURN)

/datum/artifact_effect/fire/ward
	numeric_fields = "guard"
	abstract = FALSE
	name = "Жаростойкость"
	summary = "Снижает урон от огня"
	desc = "Поглощает часть входящего ожогового урона."
	name_en = "Heat Ward"
	summary_en = "Absorbs incoming burns"
	desc_en = "Absorbs part of incoming burn damage."
	events = ARTIFACT_HURT
	reacts_to_environment = TRUE
	allowed_categories = ARTIFACT_CAT_ALL

/datum/artifact_effect/fire/ward/on_trigger(event, mob/living/user, atom/target, obj/item/source, list/hit)
	if(hit["type"] != BURN)
		return FALSE
	hit["damage"] = max(0, hit["damage"] - number("guard"))
	return TRUE

/datum/artifact_effect/ice
	mask_hint = ARTIFACT_MASK_FERN
	pool_flag = ARTIFACT_POOL_COMBAT
	effect_color = "#82D6F4"
	events = ARTIFACT_HIT
	allowed_categories = ARTIFACT_CAT_WEAPON

/datum/artifact_effect/ice/root
	numeric_fields = "control_seconds percent"
	abstract = FALSE
	name = "Мёрзлая хватка"
	summary = "Задерживает противника на месте"
	desc = "Попадание обездвиживает цель и усиливает получаемый ею физический урон на время заморозки."
	name_en = "Frozen Shackles"
	summary_en = "Pins the target in place"
	desc_en = "A hit immobilizes the target and increases physical damage taken while frozen."

/datum/artifact_effect/ice/root/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	if(!artifact_apply_control(target, ARTIFACT_CONTROL_ROOT, duration("control_seconds")))
		return FALSE
	return add_condition(target, "vulnerability", duration("control_seconds"), 1 + percent())

/datum/artifact_effect/ice/chill
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Изморозь"
	summary = "Замедляет противника"
	desc = "Попадание временно замедляет цель."
	name_en = "Frostbite"
	summary_en = "Slows the target"
	desc_en = "Temporarily slows the target on hit."

/datum/artifact_effect/ice/chill/on_trigger(event, mob/living/user, mob/living/target)
	return add_condition(target, "speed", duration(), percent())

/datum/artifact_effect/ice/armor
	automatic_spell_visual = FALSE
	spell_visual_condition = "armor"
	numeric_fields = "duration guard"
	abstract = FALSE
	name = "Ледяной панцирь"
	summary = "Создаёт защитный ледяной панцирь"
	desc = "Покрывает носителя ледяной бронёй, которая временно смягчает каждый удар."
	name_en = "Ice Shell"
	summary_en = "Grants brief armor"
	desc_en = "Encases the wearer in ice armor that temporarily cushions each hit."
	events = ARTIFACT_USE
	allowed_categories = ARTIFACT_CAT_ALL

/datum/artifact_effect/ice/armor/on_trigger(event, mob/living/user)
	return add_condition(user, "armor", duration(), number("guard"))

/datum/artifact_effect/lightning
	pool_flag = ARTIFACT_POOL_COMBAT
	effect_color = "#E5D668"
	events = ARTIFACT_HIT
	allowed_categories = ARTIFACT_CAT_WEAPON

/datum/artifact_effect/lightning/chain
	numeric_fields = "damage radius"
	abstract = FALSE
	name = "Ветвистая молния"
	summary = "Бьёт молнией по двум целям"
	desc = "Обжигает основную цель и может задеть ещё одно существо рядом."
	name_en = "Chain Lightning"
	summary_en = "Hits the target and one nearby creature"
	desc_en = "Burns the target and can arc to one nearby creature."

/datum/artifact_effect/lightning/chain/on_trigger(event, mob/living/user, mob/living/target)
	. = artifact_deal_damage(target, number("damage"), BURN)
	if(!get_turf(target))
		return
	for(var/mob/living/nearby in view(number("radius"), target))
		if(nearby != target && nearby != user && artifact_deal_damage(nearby, number("damage"), BURN))
			return TRUE

/datum/artifact_effect/lightning/shock
	numeric_fields = "control_seconds stamina"
	abstract = FALSE
	name = "Сбивающий разряд"
	summary = "Валит с ног и утомляет"
	desc = "Короткий разряд сбивает цель с ног и утомляет её."
	name_en = "Staggering Spark"
	summary_en = "Knocks the target down and tires them"
	desc_en = "A short discharge knocks the target down and drains stamina."

/datum/artifact_effect/lightning/shock/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	artifact_apply_control(target, ARTIFACT_CONTROL_KNOCKDOWN, duration("control_seconds"))
	target.adjust_stamina(number("stamina"))
	return TRUE

/datum/artifact_effect/lightning/pierce
	numeric_fields = "damage stamina control_seconds"
	abstract = FALSE
	name = "Дуговой прожиг"
	summary = "Прожигает броню"
	desc = "Добавляет ожог. Металлическая экипировка проводит разряд, который отнимает выносливость и задерживает следующее действие."
	name_en = "Sharp Flash"
	summary_en = "Adds electric burn damage"
	desc_en = "Adds burn damage. Worn metal conducts the shock, draining stamina and delaying the next action."

/datum/artifact_effect/lightning/pierce/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_deal_damage(target, number("damage"), BURN))
		return FALSE
	if(artifact_living_target(target))
		for(var/obj/item/gear as anything in target.get_equipped_items())
			if(!artifact_is_metal(gear))
				continue
			target.adjust_stamina(number("stamina"))
			artifact_apply_control(target, ARTIFACT_CONTROL_DELAY, duration("control_seconds"))
			break
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/gravity
	mask_hint = ARTIFACT_MASK_SKY
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	effect_color = "#B4A1B3"
	events = ARTIFACT_HIT

/datum/artifact_effect/gravity/repel
	numeric_fields = "distance control_seconds"
	abstract = FALSE
	name = "Гравитационный толчок"
	summary = "Отталкивает противника"
	desc = "Удар отбрасывает цель. Столкновение с преградой до конца броска сбивает с ног."
	name_en = "Repelling Blow"
	summary_en = "Pushes the target away"
	desc_en = "A hit pushes the target back. An obstacle that ends the throw early knocks the target down."

/datum/artifact_effect/gravity/repel/on_trigger(event, mob/living/user, mob/living/target)
	return artifact_push(user, target, number("distance"), impact_effect = src, knockdown_time = duration("control_seconds"))

/datum/artifact_effect/gravity/crush
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Трещина в броне"
	summary = "Ослабляет физическую защиту"
	desc = "Временно увеличивает физический урон по цели."
	name_en = "Weight on the Shoulders"
	summary_en = "Weakens the target's physical defenses"
	desc_en = "Temporarily increases physical damage taken by the target."

/datum/artifact_effect/gravity/crush/on_trigger(event, mob/living/user, mob/living/target)
	return add_condition(target, "vulnerability", duration(), 1 + percent())

/datum/artifact_effect/gravity/heavy_hit
	numeric_fields = "damage control_seconds"
	abstract = FALSE
	name = "Свинцовый замах"
	summary = "Усиливает тяжёлый удар"
	desc = "Наносит дополнительный физический урон и задерживает следующее действие цели. Уже замедленную цель отбрасывает на клетку."
	name_en = "Leaden Swing"
	summary_en = "Adds force to a heavy blow"
	desc_en = "Adds physical damage and delays the target's next action. An already slowed target is pushed back one tile."

/datum/artifact_effect/gravity/heavy_hit/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	var/already_slowed = FALSE
	for(var/id in target.movespeed_modification)
		var/list/modifier = target.movespeed_modification[id]
		if(id != MOVESPEED_ID_CONFIG_SPEEDMOD && modifier[MOVESPEED_DATA_INDEX_MULTIPLICATIVE_SLOWDOWN] > 0 && (modifier[MOVESPEED_DATA_INDEX_MOVETYPE] & target.movement_type) && !(modifier[MOVESPEED_DATA_INDEX_BL_MOVETYPE] & target.movement_type))
			already_slowed = TRUE
			break
	if(!artifact_deal_damage(target, number("damage")))
		return FALSE
	if(artifact_living_target(target))
		artifact_apply_control(target, ARTIFACT_CONTROL_DELAY, duration("control_seconds"))
		if(already_slowed)
			artifact_push(user, target, 1)
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/edge
	mask_hint = ARTIFACT_MASK_GILDED
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	effect_color = "#DBE5EC"
	events = ARTIFACT_HIT

/datum/artifact_effect/edge/keen
	numeric_fields = "damage percent chance"
	abstract = FALSE
	name = "Острый отблеск"
	summary = "Усиливает раны противника"
	desc = "Усиливает удар по незащищённой части тела. Та же открытая зона может получить кровоточащий порез."
	name_en = "Keen Gleam"
	summary_en = "Deepens wounds on hit"
	desc_en = "Increases damage to an unarmored body part, with a chance to leave a bleeding cut in that zone."

/datum/artifact_effect/edge/keen/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/hit)
	if(!artifact_living_target(target))
		return FALSE
	var/hit_zone = hit?["zone"] || BODY_ZONE_CHEST
	var/unarmored = target.getarmor(hit_zone, BCLASS_CUT, damage = 0, armor_penetration = PEN_NONE) <= 0
	var/damage = number("damage") * (unarmored ? 1 + percent() : 1)
	if(!artifact_deal_damage(target, damage, def_zone = hit_zone, cutting = unarmored && prob(number("chance"))))
		return FALSE
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/edge/reckless_lunge
	numeric_fields = "damage stamina"
	abstract = FALSE
	name = "Рваная рана при замахе"
	summary = "Усиливает попадание и утомляет за промах"
	desc = "Замах готовит усиленный удар. Попадание добавляет физический урон, а промах отнимает выносливость у носителя."
	name_en = "Reckless Lunge"
	summary_en = "Adds damage on a hit and costs stamina on a miss"
	desc_en = "A swing primes the attack. A hit adds physical damage, while a miss costs the wearer stamina."
	pool_flag = ARTIFACT_POOL_COMBAT
	effect_color = "#FFFFFF"
	events = ARTIFACT_ATTACK | ARTIFACT_HIT | ARTIFACT_MISS
	var/primed_sequence

/datum/artifact_effect/edge/reckless_lunge/on_unequip(mob/living/user, obj/item/source)
	primed_sequence = null
	return ..()

/datum/artifact_effect/edge/reckless_lunge/can_trigger(event, mob/living/user, atom/target, value)
	if(!..())
		return FALSE
	switch(event)
		if(ARTIFACT_ATTACK)
			return !!value
		if(ARTIFACT_HIT)
			return primed_sequence && value?["melee_sequence"] == primed_sequence
		if(ARTIFACT_MISS)
			return primed_sequence && value == primed_sequence
	return FALSE

/datum/artifact_effect/edge/reckless_lunge/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, value)
	if(event == ARTIFACT_ATTACK)
		primed_sequence = value
		// A successful ATTACK handler cancels the native swing.
		return FALSE
	primed_sequence = null
	if(event == ARTIFACT_HIT)
		if(!artifact_deal_damage(target, number("damage")))
			return FALSE
		note_activation_recipient(target)
		return TRUE
	user.adjust_stamina(number("stamina"))
	to_chat(user, span_warning(artifact_localize(user, "Замах уходит в пустоту, выбивая вас из равновесия!", "Your overcommitted swing throws you off balance!")))
	return TRUE

/datum/artifact_effect/edge/bleed
	numeric_fields = "damage"
	abstract = FALSE
	name = "Зубчатый след"
	summary = "Вызывает кровотечение"
	desc = "Вскрывает неглубокую кровоточащую рану."
	name_en = "Serrated Edge"
	summary_en = "Opens a bleeding wound"
	desc_en = "Leaves a shallow bleeding wound on the target."

/datum/artifact_effect/edge/bleed/on_trigger(event, mob/living/user, mob/living/target)
	if(!iscarbon(target) || !artifact_deal_damage(target, number("damage"), BRUTE, BODY_ZONE_CHEST, cutting = TRUE))
		return FALSE
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/edge/ethereal
	numeric_fields = "damage percent"
	abstract = FALSE
	name = "Бритва сквозь сталь"
	summary = "Усиливает удар по бронированной зоне"
	desc = "Наносит дополнительный урон при попадании. По защищённой бронёй части тела удар усиливается и обходит временную артефактную защиту."
	name_en = "Edge Through Armor"
	summary_en = "Deals bonus damage against armored zones"
	desc_en = "Adds damage on hit. Against an armored body part, the bonus damage is increased and bypasses temporary artifact guards."

/datum/artifact_effect/edge/ethereal/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/hit)
	if(!artifact_living_target(target))
		return FALSE
	var/hit_zone = hit?["zone"] || BODY_ZONE_CHEST
	var/armored = target.getarmor(hit_zone, BCLASS_CUT, damage = 0, armor_penetration = PEN_NONE) > 0
	var/damage = number("damage") * (armored ? 1 + percent() : 1)
	if(!artifact_deal_damage(target, damage, def_zone = hit_zone, bypass_temporary_guard = armored))
		return FALSE
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/soft
	mask_hint = ARTIFACT_MASK_PETAL
	pool_flag = ARTIFACT_POOL_COMBAT
	effect_color = "#C8AFD4"
	events = ARTIFACT_HURT

/datum/artifact_effect/soft/padding
	numeric_fields = "guard"
	abstract = FALSE
	name = "Мягкая подкладка"
	summary = "Смягчает удары"
	desc = "Смягчает физический урон при срабатывании."
	name_en = "Soft Lining"
	summary_en = "Cushions blows"
	desc_en = "Absorbs some physical damage when it triggers."
	reacts_to_environment = TRUE

/datum/artifact_effect/soft/padding/on_trigger(event, mob/living/user, atom/target, obj/item/source, list/hit)
	if(hit["type"] != BRUTE)
		return FALSE
	hit["damage"] = max(0, hit["damage"] - number("guard"))
	return TRUE

/datum/artifact_effect/soft/tar
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Вязкий отклик"
	summary = "Замедляет нападающего"
	desc = "Полученный удар временно замедляет нападающего."
	name_en = "Tacky Reprisal"
	summary_en = "Slows the attacker"
	desc_en = "Temporarily slows the attacker when you take a hit."

/datum/artifact_effect/soft/tar/on_trigger(event, mob/living/user, mob/living/target)
	return add_condition(target, "speed", duration(), percent())

/datum/artifact_effect/soft/cushion
	numeric_fields = "stamina duration guard"
	abstract = FALSE
	name = "Амортизатор"
	summary = "Возвращает силы и смягчает следующий удар"
	desc = "Командой восстанавливает выносливость и защищает от следующего удара."
	name_en = "Shock Absorber"
	summary_en = "Restores stamina and cushions the next blow"
	desc_en = "Activating it restores stamina and protects against the next hit."
	events = ARTIFACT_USE

/datum/artifact_effect/soft/cushion/on_trigger(event, mob/living/user)
	user.adjust_stamina(-number("stamina"))
	return add_condition(user, "shield", duration(), number("guard"))

/datum/artifact_effect/sound
	mask_hint = ARTIFACT_MASK_SILK
	pool_flag = ARTIFACT_POOL_COMBAT
	effect_color = "#D0A279"
	events = ARTIFACT_HURT

/datum/artifact_effect/sound/ring
	numeric_fields = "duration"
	abstract = FALSE
	name = "Оглушительный звон"
	summary = "Глушит слух"
	desc = "При попадании временно оглушает цель."
	name_en = "Deafening Ring"
	summary_en = "Deafens the target"
	desc_en = "Temporarily deafens the target on hit."
	events = ARTIFACT_HIT
	allowed_categories = ARTIFACT_CAT_WEAPON

/datum/artifact_effect/sound/ring/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	target.sound_damage(0, duration())
	to_chat(target, span_warning(artifact_localize(target, "В ушах звенит.", "Your ears are ringing.")))
	return TRUE

/datum/artifact_effect/sound/shockwave
	numeric_fields = "radius distance"
	abstract = FALSE
	name = "Гулкая волна"
	summary = "Отталкивает ближайших существ"
	desc = "Ответ на удар отталкивает ближайших существ от носителя."
	name_en = "Sound Wave"
	summary_en = "Repels nearby creatures"
	desc_en = "Pushes nearby creatures away when you take a hit."

/datum/artifact_effect/sound/shockwave/on_trigger(event, mob/living/user)
	. = FALSE
	for(var/mob/living/nearby in view(number("radius"), user))
		if(nearby != user && artifact_push(user, nearby, number("distance")))
			. = TRUE

/datum/artifact_effect/sound/rally
	numeric_fields = "radius duration percent"
	abstract = FALSE
	name = "Сборный звон"
	summary = "Поднимает темп владельцу и союзникам"
	desc = "Временно ускоряет носителя и ближайших союзников."
	name_en = "Marching Rhythm"
	summary_en = "Speeds up nearby allies"
	desc_en = "Temporarily speeds up the wearer and nearby allies."
	pool_flag = ARTIFACT_POOL_UTILITY
	events = ARTIFACT_USE

/datum/artifact_effect/sound/rally/on_trigger(event, mob/living/user)
	for(var/mob/living/nearby in view(number("radius"), user))
		if(nearby == user || user.ai_targeting_ally_check(nearby, ignore_neutral = TRUE))
			add_condition(nearby, "speed", duration(), -percent())
	return TRUE

/datum/artifact_effect/light
	mask_hint = ARTIFACT_MASK_MOSAIC
	pool_flag = ARTIFACT_POOL_UTILITY
	effect_color = "#F7EAB6"
	events = ARTIFACT_USE
	aimed = TRUE

/datum/artifact_effect/light/dazzle
	numeric_fields = "duration"
	abstract = FALSE
	name = "Ослепительный блик"
	summary = "Ослепляет противника"
	desc = "Попадание ненадолго ослепляет цель."
	name_en = "Dazzling Glint"
	summary_en = "Blinds on hit"
	desc_en = "Temporarily blinds the target on hit."
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	events = ARTIFACT_HIT
	aimed = FALSE

/datum/artifact_effect/light/dazzle/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	target.apply_status_effect(/datum/status_effect/temporary_blindness, duration())
	return TRUE

/datum/artifact_effect/light/diagnose
	abstract = FALSE
	name = "Свет под кожей"
	summary = "Выявляет состояние цели"
	desc = "Показывает здоровье и основные состояния указанного существа."
	name_en = "Light Beneath the Skin"
	summary_en = "Reveals health and ailments"
	desc_en = "Shows the chosen creature's health and its most apparent conditions."

/datum/artifact_effect/light/diagnose/on_trigger(event, mob/living/user, mob/living/target)
	if(!isliving(target) || QDELETED(target))
		return FALSE
	var/list/states = list()
	if(target.on_fire)
		states += artifact_localize(user, "горит", "on fire")
	if(target.stat == DEAD)
		states += artifact_localize(user, "мёртв", "dead")
	else if(target.stat != CONSCIOUS)
		states += artifact_localize(user, "без сознания", "unconscious")
	if(HAS_TRAIT(target, TRAIT_IMMOBILIZED))
		states += artifact_localize(user, "обездвижен", "immobilized")
	if(target.getToxLoss() > 0)
		states += artifact_localize(user, "отравлен", "poisoned")
	var/conditions = length(states) ? jointext(states, ", ") : artifact_localize(user, "без явных нарушений", "no visible impairment")
	to_chat(user, span_notice(artifact_localize(user, "[html_encode(target.name)]: [round(target.health)] из [round(target.maxHealth)] здоровья, [conditions].", "[html_encode(target.name)]: [round(target.health)] of [round(target.maxHealth)] health, [conditions].")))
	return TRUE

/datum/artifact_effect/light/flash
	numeric_fields = "radius"
	abstract = FALSE
	name = "Белый круг"
	summary = "На короткое время закрывает обзор вспышкой"
	desc = "Вспышка на короткое время закрывает обзор ближайшим существам, которые смотрят на носителя и не защищены от вспышки."
	name_en = "White Circle"
	summary_en = "Flashes at creatures looking your way"
	desc_en = "Briefly obscures the vision of nearby creatures looking toward the wearer unless they are protected from flashes."
	pool_flag = ARTIFACT_POOL_COMBAT
	aimed = FALSE

/datum/artifact_effect/light/flash/on_trigger(event, mob/living/user)
	. = FALSE
	for(var/mob/living/nearby in view(number("radius"), user))
		if(nearby != user && nearby.can_see_cone(user) && nearby.flash_act(1, FALSE, FALSE, TRUE))
			note_activation_recipient(nearby)
			. = TRUE

/datum/artifact_effect/dark
	mask_hint = ARTIFACT_MASK_WATCH
	pool_flag = ARTIFACT_POOL_CHAOS
	effect_color = "#8166AB"
	events = ARTIFACT_USE

/datum/artifact_effect/dark/veil
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Теневой плащ"
	summary = "Скрывает силуэт владельца"
	desc = "Временно делает носителя полупрозрачным."
	name_en = "Shadow Veil"
	summary_en = "Conceals the wearer"
	desc_en = "Makes the wearer temporarily translucent."

/datum/artifact_effect/dark/veil/on_trigger(event, mob/living/user)
	return add_condition(user, "stealth", duration(), 1 - percent())

/datum/artifact_effect/dark/lose_target
	numeric_fields = "radius duration percent"
	abstract = FALSE
	name = "Потерянный след"
	summary = "Сбивает преследование вокруг"
	desc = "Сбивает преследование существ с ИИ и отворачивает ближайших игроков. Носитель получает половину указанного бонуса к прозрачности."
	name_en = "Lost Trail"
	summary_en = "Breaks pursuit around the wearer"
	desc_en = "Breaks pursuit by nearby AI creatures and turns conscious players away. Grants half the listed transparency bonus."

/datum/artifact_effect/dark/lose_target/on_trigger(event, mob/living/user)
	for(var/mob/living/nearby in view(number("radius"), user))
		if(nearby == user || !artifact_living_target(nearby))
			continue
		if(nearby.ai_controller)
			nearby.ai_controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
			nearby.ai_controller.CancelActions()
			nearby.stop_attack(FALSE)
			note_activation_recipient(nearby)
		else if(nearby.client && nearby.stat == CONSCIOUS && !HAS_TRAIT(nearby, TRAIT_IMMOBILIZED))
			nearby.setDir(turn(get_dir(nearby, user), 180))
			note_activation_recipient(nearby)
	return add_condition(user, "stealth", duration(), 1 - percent() * 0.5)

/datum/artifact_effect/dark/dim
	numeric_fields = "duration"
	abstract = FALSE
	name = "Гаснущий мир"
	summary = "Затемняет зрение цели"
	desc = "Временно ослепляет выбранную цель, гасит источники света в её руках и оставляет теневую дымку."
	name_en = "Darkened World"
	summary_en = "Blinds the chosen target"
	desc_en = "Temporarily blinds the target, puts out lights in its hands and leaves a shadowy haze."
	aimed = TRUE

/datum/artifact_effect/dark/dim/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || target == user)
		return FALSE
	target.apply_status_effect(/datum/status_effect/temporary_blindness, duration())
	for(var/obj/item/item as anything in target.held_items)
		if(!item?.light_on || !item.light_outer_range || !item.light_power)
			continue
		if(istype(item, /obj/item/flashlight/flare))
			var/obj/item/flashlight/flare/flame = item
			flame.turn_off()
		else if(istype(item, /obj/item/flashlight))
			var/obj/item/flashlight/lamp = item
			lamp.on = FALSE
			lamp.update_brightness(target)
			lamp.update_item_action_buttons()
		else
			item.extinguish()
			if(!QDELETED(item))
				item.set_light(l_on = FALSE)
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/poison
	mask_hint = ARTIFACT_MASK_SCALE
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	events = ARTIFACT_HIT
	effect_color = "#8BC46D"

/datum/artifact_effect/poison/dose
	numeric_fields = "poison_seconds tick_damage poison_stacks"
	abstract = FALSE
	name = "Накопление яда"
	summary = "Отравляет несколькими дозами"
	desc = "Попадание отравляет цель. Повторные дозы усиливают периодический урон до предела стаков."
	name_en = "Gathering Venom"
	summary_en = "Poisons on hit"
	desc_en = "Poisons the target on hit. Repeated doses stack their periodic damage up to the artifact's limit."

/datum/artifact_effect/poison/dose/on_trigger(event, mob/living/user, mob/living/target)
	return add_condition(target, "poison", duration("poison_seconds"), number("tick_damage"), number("poison_stacks"), 1 SECONDS)

/datum/artifact_effect/poison/weakness
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Горькая слабость"
	summary = "Ослабляет удары противника"
	desc = "Временно уменьшает урон от атак цели."
	name_en = "Bitter Weakness"
	summary_en = "Weakens the target's attacks"
	desc_en = "Temporarily reduces the target's outgoing attack damage."

/datum/artifact_effect/poison/weakness/on_trigger(event, mob/living/user, mob/living/target)
	return add_condition(target, "weaken", duration(), percent())

/datum/artifact_effect/poison/cloud
	automatic_spell_visual = FALSE
	numeric_fields = "radius poison_seconds tick_damage"
	abstract = FALSE
	name = "Ядовитое облако"
	summary = "Создаёт отравляющее облако"
	desc = "Отравляет существ вокруг выбранной точки."
	name_en = "Poison Pollen"
	summary_en = "Creates a short-lived poison cloud"
	desc_en = "Poisons creatures within range of the chosen point."
	allowed_categories = ARTIFACT_CAT_ALL
	events = ARTIFACT_USE
	aimed = TRUE
	var/list/datum/weakref/cloud_visuals

/datum/artifact_effect/poison/cloud/on_trigger(event, mob/living/user, atom/target)
	var/turf/center = get_turf(target)
	if(!center)
		return FALSE
	clear_artifact_spell_visuals(cloud_visuals)
	cloud_visuals = play_spell_visual(type, user, center, radius = number("radius"), lifetime = duration("poison_seconds"))
	for(var/mob/living/nearby in dview(number("radius"), center))
		if(nearby != user)
			add_condition(nearby, "poison", duration("poison_seconds"), number("tick_damage"), 1, 1 SECONDS)
	return TRUE

/datum/artifact_effect/poison/cloud/on_unequip(mob/living/user, obj/item/source)
	clear_artifact_spell_visuals(cloud_visuals)
	cloud_visuals = null
	return ..()

/obj/effect/temp_visual/artifact_haze
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	color = "#79A660"
	alpha = 160

/obj/effect/temp_visual/artifact_haze/Initialize(mapload, lifetime, tint)
	duration = lifetime
	if(tint)
		color = tint
	return ..()

/datum/artifact_effect/blood
	mask_hint = ARTIFACT_MASK_PETAL
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	effect_color = "#BE4B69"
	events = ARTIFACT_HIT

/datum/artifact_effect/blood/leech
	numeric_fields = "healing percent"
	abstract = FALSE
	name = "Кровавый возврат"
	summary = "Заживляет раны владельца"
	desc = "Превращает долю нанесённого урона в лечение носителя до указанного предела."
	name_en = "Crimson Renewal"
	summary_en = "Heals the wearer on hit"
	desc_en = "Converts a portion of damage dealt into healing, up to the artifact's limit."

/datum/artifact_effect/blood/leech/on_trigger(event, mob/living/user, atom/target, obj/item/source, list/hit)
	user.heal_overall_damage(min(hit["damage"] * percent(), number("healing")), 0)
	return TRUE

/datum/artifact_effect/blood/mark
	numeric_fields = "damage duration"
	abstract = FALSE
	name = "Кровавая отметина"
	summary = "Помечает цель для усиленного удара"
	desc = "Первое попадание временно метит цель. Следующий удар по той же цели наносит добавочный урон."
	name_en = "Scarlet Mark"
	summary_en = "Marks a target for a follow-up hit"
	desc_en = "Marks the target on hit. The next hit on the same target deals extra damage."

/datum/artifact_effect/blood/mark/on_trigger(event, mob/living/user, mob/living/target)
	var/datum/artifact_condition/mark = LAZYACCESS(conditions, 1)
	if(mark)
		var/same_target = mark.target_ref.resolve() == target
		qdel(mark)
		if(same_target)
			return artifact_deal_damage(target, number("damage"))
	return add_condition(target, "blood_mark", duration(), 1)

/datum/artifact_effect/blood/sacrifice
	numeric_fields = "damage stamina"
	abstract = FALSE
	name = "Багряный надрез"
	summary = "Усиливает удачный удар"
	desc = "Добавляет физический урон. Ниже 35% здоровья цели бонус увеличен наполовину и возвращает носителю выносливость."
	name_en = "Crimson Cut"
	summary_en = "Adds damage on hit"
	desc_en = "Adds physical damage. Below 35% of the target's health the bonus is 50% higher and restores the wearer's stamina."

/datum/artifact_effect/blood/sacrifice/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	var/executing = target.health < target.maxHealth * 0.35
	if(!artifact_deal_damage(target, number("damage") * (executing ? 1.5 : 1)))
		return FALSE
	if(executing)
		user.adjust_stamina(-number("stamina"))
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/plant
	mask_hint = ARTIFACT_MASK_VINE
	pool_flag = ARTIFACT_POOL_UTILITY
	effect_color = "#78B986"
	events = ARTIFACT_USE

/datum/artifact_effect/plant/bind
	numeric_fields = "control_seconds stamina"
	abstract = FALSE
	name = "Цепкая лоза"
	summary = "Опутывает противника лозой"
	desc = "Подтягивает цель на клетку, обездвиживает её и передаёт часть её выносливости носителю."
	name_en = "Clinging Vine"
	summary_en = "Roots the target"
	desc_en = "Pulls the target one tile, holds it in place and transfers some of its stamina to the wearer."
	pool_flag = ARTIFACT_POOL_COMBAT
	events = ARTIFACT_HIT
	allowed_categories = ARTIFACT_CAT_WEAPON

/datum/artifact_effect/plant/bind/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	if(user.z == target.z && get_dist(user, target) > 1)
		artifact_push(user, target, 1, direction = get_dir(target, user), gentle = TRUE)
	artifact_apply_control(target, ARTIFACT_CONTROL_ROOT, duration("control_seconds"))
	if(!HAS_TRAIT(user, TRAIT_NOSTAMINA) && !HAS_TRAIT(target, TRAIT_NOSTAMINA))
		var/drain = min(number("stamina"), user.stamina, target.maximum_stamina - target.stamina)
		if(drain > 0)
			target.adjust_stamina(drain, energy_loss_mult = 0)
			user.adjust_stamina(-drain)
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/plant/thorn
	numeric_fields = "damage"
	abstract = FALSE
	name = "Шипы терновника"
	summary = "Ранит нападающего шипами"
	desc = "Царапает нападающего, если он рядом с носителем."
	name_en = "Thorn's Reprisal"
	summary_en = "Wounds a nearby attacker"
	desc_en = "Damages an attacker standing next to the wearer."
	pool_flag = ARTIFACT_POOL_COMBAT
	events = ARTIFACT_HURT

/datum/artifact_effect/plant/thorn/on_trigger(event, mob/living/user, mob/living/target)
	return user.Adjacent(target) && artifact_deal_damage(target, number("damage"))

/datum/artifact_effect/plant/grove
	automatic_spell_visual = FALSE
	numeric_fields = "duration radius healing"
	abstract = FALSE
	name = "Роща восстановления"
	summary = "Создаёт область лечения"
	desc = "На выбранной клетке вырастает временная зона, которая постепенно лечит раны и ожоги."
	name_en = "Restorative Grove"
	summary_en = "Creates a healing grove"
	desc_en = "Grows a temporary patch that gradually heals wounds and burns near the selected tile."
	aimed = TRUE
	var/datum/weakref/grove_ref

/datum/artifact_effect/plant/grove/on_trigger(event, mob/living/user, atom/target)
	var/turf/center = get_turf(target)
	if(!center || grove_ref?.resolve())
		return FALSE
	var/obj/effect/temp_visual/artifact_grove/grove = new(center, number("radius"), number("healing"), duration())
	grove_ref = WEAKREF(grove)
	play_spell_visual(type, user, center, radius = number("radius"), lifetime = duration())
	return TRUE

/datum/artifact_effect/plant/grove/on_unequip(mob/living/user, obj/item/source)
	qdel(grove_ref?.resolve())
	grove_ref = null
	return ..()

/obj/effect/temp_visual/artifact_grove
	icon = null
	duration = 6 SECONDS
	var/healing_radius
	var/healing_amount
	var/restore_timer

/obj/effect/temp_visual/artifact_grove/Initialize(mapload, radius, healing, lifetime)
	healing_radius = radius || 1
	healing_amount = healing || 2
	duration = lifetime || duration
	. = ..()
	restore_timer = addtimer(CALLBACK(src, PROC_REF(restore)), 1 SECONDS, TIMER_STOPPABLE)

/obj/effect/temp_visual/artifact_grove/proc/restore()
	restore_timer = null
	for(var/mob/living/nearby in view(healing_radius, src))
		if(nearby.stat != DEAD)
			nearby.heal_overall_damage(healing_amount, healing_amount)
	restore_timer = addtimer(CALLBACK(src, PROC_REF(restore)), 1 SECONDS, TIMER_STOPPABLE)

/obj/effect/temp_visual/artifact_grove/Destroy()
	deltimer(restore_timer)
	return ..()

/datum/artifact_effect/plant/rooted
	numeric_fields = "duration healing"
	abstract = FALSE
	name = "Живучий корень"
	summary = "Помогает заживлять раны"
	desc = "В ответ на полученный удар носитель временно начинает восстанавливать здоровье."
	name_en = "Hardy Root"
	summary_en = "Starts healing when hit"
	desc_en = "Taking a hit starts a temporary healing effect on the wearer."
	events = ARTIFACT_HURT

/datum/artifact_effect/plant/rooted/on_trigger(event, mob/living/user)
	return add_condition(user, "regeneration", duration(), number("healing"), 1, 1 SECONDS)

/datum/artifact_effect/water
	mask_hint = ARTIFACT_MASK_TIDES
	pool_flag = ARTIFACT_POOL_UTILITY
	effect_color = "#5CBDE0"
	events = ARTIFACT_USE
	aimed = TRUE

/datum/artifact_effect/water/wash
	abstract = FALSE
	name = "Смыв"
	summary = "Смывает ослабление"
	desc = "Снимает с выбранной цели один временный эффект яда, замедления или ослабления."
	name_en = "Ablution"
	summary_en = "Removes a temporary affliction"
	desc_en = "Removes one temporary poison, slow or weakness from the selected target."

/datum/artifact_effect/water/wash/on_trigger(event, mob/living/user, mob/living/target)
	return artifact_clear_impairments(target, FALSE)

/datum/artifact_effect/water/quench
	numeric_fields = "damage"
	abstract = FALSE
	name = "Гасящая струя"
	summary = "Тушит огонь"
	desc = "Тушит горящего носителя. Если выбрано другое горящее существо, струя тушит его и наносит паровой ожог."
	name_en = "Cold Foam"
	summary_en = "Extinguishes fires"
	desc_en = "Extinguishes the burning wearer. When aimed at another burning creature, it puts out the fire and scalds the target."

/datum/artifact_effect/water/quench/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || !target.on_fire)
		return FALSE
	target.ExtinguishMob()
	if(target != user)
		artifact_deal_damage(target, number("damage"), BURN)
	return TRUE

/datum/artifact_effect/water/slip
	numeric_fields = "duration"
	abstract = FALSE
	name = "Скользкий след"
	summary = "Делает поверхность скользкой"
	desc = "Временно смачивает выбранную открытую клетку."
	name_en = "Slippery Trail"
	summary_en = "Leaves a slippery puddle"
	desc_en = "Temporarily makes the chosen open tile slippery."

/datum/artifact_effect/water/slip/on_trigger(event, mob/living/user, atom/target)
	var/turf/open/tile = get_turf(target)
	if(!istype(tile))
		return FALSE
	var/lifetime = duration()
	tile.MakeSlippery(TURF_WET_WATER, lifetime, 0, lifetime)
	note_activation_recipient(tile)
	return TRUE

/datum/artifact_effect/wind
	mask_hint = ARTIFACT_MASK_TIDES
	pool_flag = ARTIFACT_POOL_UTILITY
	effect_color = "#B8DED2"
	events = ARTIFACT_USE

/datum/artifact_effect/wind/dash
	numeric_fields = "distance"
	abstract = FALSE
	name = "Рывок ветра"
	summary = "Рывок вперёд с порывом ветра"
	desc = "Рывок по свободным клеткам в направлении взгляда. По пути сбивает пламя с носителя, а в конце рывка отталкивает соседних существ на клетку."
	name_en = "Wind Dash"
	summary_en = "Dashes forward with a gust"
	desc_en = "Dashes forward across clear tiles in the direction you face, extinguishing flames on the wearer and pushing adjacent creatures back one tile at the end."

/datum/artifact_effect/wind/dash/on_trigger(event, mob/living/user)
	if(HAS_TRAIT(user, TRAIT_IMMOBILIZED))
		return FALSE
	var/moved = FALSE
	for(var/step_index in 1 to number("distance"))
		if(!step(user, user.dir))
			break
		moved = TRUE
		if(user.on_fire)
			user.ExtinguishMob()
	if(!moved)
		return FALSE
	for(var/mob/living/nearby in orange(1, user))
		if(artifact_push(user, nearby, 1))
			note_activation_recipient(nearby)
	return TRUE

/datum/artifact_effect/wind/gust
	automatic_spell_visual = FALSE
	numeric_fields = "distance control_seconds"
	abstract = FALSE
	name = "Ураганный взмах"
	summary = "Отбрасывает противника"
	desc = "Отбрасывает выбранную цель. Столкновение с преградой до конца броска сбивает с ног."
	name_en = "Gale Sweep"
	summary_en = "Pushes the chosen target away"
	desc_en = "Pushes the chosen target. An obstacle that ends the throw early knocks the target down."
	pool_flag = ARTIFACT_POOL_COMBAT
	aimed = TRUE

/datum/artifact_effect/wind/gust/on_trigger(event, mob/living/user, mob/living/target)
	var/turf/impact = get_turf(target)
	var/direction = get_dir(user, target)
	if(!artifact_push(user, target, number("distance"), impact_effect = src, knockdown_time = duration("control_seconds")))
		return FALSE
	var/turf/end = impact
	for(var/index in 1 to number("distance"))
		var/turf/next = get_step(end, direction)
		if(!next || next.is_blocked_turf(exclude_mobs = TRUE))
			break
		end = next
	play_spell_visual(type, impact == end ? user : impact, end)
	return TRUE

/datum/artifact_effect/wind/tailwind
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Попутный ветер"
	summary = "Снимает помеху и ускоряет"
	desc = "Снимает одну временную помеху и временно ускоряет носителя или выбранного союзника. Если помеха снята, ускорение длится в полтора раза дольше."
	name_en = "Tailwind"
	summary_en = "Clears an impairment and hastens"
	desc_en = "Removes one temporary impairment and temporarily speeds up the wearer or a chosen ally. Clearing an impairment extends the haste duration by half."
	aimed = TRUE

/datum/artifact_effect/wind/tailwind/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || (target != user && !user.ai_targeting_ally_check(target, ignore_neutral = TRUE)))
		return FALSE
	var/cleared = artifact_clear_impairments(target, FALSE)
	var/boost_time = cleared ? round(duration() * 1.5) : duration()
	return add_condition(target, "speed", boost_time, -percent())

/datum/artifact_effect/wind/crosswind
	numeric_fields = "guard"
	abstract = FALSE
	name = "Встречный ветер"
	summary = "Смягчает дальнюю атаку"
	desc = "Перехватывает часть урона от атаки издалека."
	name_en = "Crosswind"
	summary_en = "Softens ranged hits"
	desc_en = "Absorbs part of the damage from attacks outside melee range."
	events = ARTIFACT_HURT

/datum/artifact_effect/wind/crosswind/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/hit)
	if(user.Adjacent(target))
		return FALSE
	hit["damage"] = max(0, hit["damage"] - number("guard"))
	return TRUE

/datum/artifact_effect/mechanism
	mask_hint = ARTIFACT_MASK_GILDED
	pool_flag = ARTIFACT_POOL_CHAOS
	effect_color = "#CFAB70"
	events = ARTIFACT_USE

/datum/artifact_effect/mechanism/bolt
	numeric_fields = "damage"
	abstract = FALSE
	name = "Выдвижной арбалет"
	summary = "Делает выстрел из складного механизма"
	desc = "Разворачивает механизм и поражает выбранную цель с расстояния до четырёх клеток."
	name_en = "Folding Crossbow"
	summary_en = "Fires a mechanical bolt"
	desc_en = "Unfolds a mechanism and hits a selected target up to four tiles away."
	aimed = TRUE

/datum/artifact_effect/mechanism/bolt/on_trigger(event, mob/living/user, mob/living/target, obj/item/source)
	if(user == target || !artifact_deal_damage(target, number("damage"), count_guard = TRUE))
		return FALSE
	playsound(user, 'sound/items/gem.ogg', 50, TRUE)
	to_chat(user, span_notice(artifact_localize(user, "[source] щёлкает и складывается после выстрела.", "[source] clicks shut after firing.")))
	return TRUE

/datum/artifact_effect/mechanism/overclock
	numeric_fields = "chance duration percent"
	abstract = FALSE
	name = "Двойной ход"
	summary = "Ускоряет движение и усиливает физические удары"
	desc = "Первый такт даёт половину указанного бонуса к скорости и физическому урону. Удачный второй такт доводит бонус до полного. Оба варианта восстанавливают готовность боевых свойств предмета."
	name_en = "Double Stroke"
	summary_en = "Increases speed and physical damage"
	desc_en = "The first beat grants half the listed movement and physical damage bonus. A successful second beat grants the full bonus. Either result resets the item's combat reactions."

/datum/artifact_effect/mechanism/overclock/on_trigger(event, mob/living/user)
	var/double_beat = prob(number("chance"))
	var/factor = double_beat ? percent() : percent() * 0.5
	add_condition(user, "speed", duration(), -factor)
	add_condition(user, "guidance", duration(), factor)
	holder.next_trigger_time = world.time
	var/bonus = round(factor * 100, 0.1)
	to_chat(user, span_notice(artifact_localize(user, "[double_beat ? "Двойной такт" : "Один такт"]! Скорость и физический урон +[bonus]% на [number("duration")] с.", "[double_beat ? "Double beat" : "Single beat"]! Speed and physical damage +[bonus]% for [number("duration")]s.")))
	return TRUE

/datum/artifact_effect/mechanism/jam
	numeric_fields = "control_seconds"
	abstract = FALSE
	name = "Заклинивающая скоба"
	summary = "Мешает цели атаковать"
	desc = "Временно задерживает следующую атаку выбранной цели."
	name_en = "Jamming Brace"
	summary_en = "Interrupts the target's attack"
	desc_en = "Delays the chosen target's next attack."
	aimed = TRUE

/datum/artifact_effect/mechanism/jam/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || user == target)
		return FALSE
	if(!artifact_apply_control(target, ARTIFACT_CONTROL_DELAY, duration("control_seconds")))
		return FALSE
	target.stop_attack(FALSE)
	return TRUE

/datum/artifact_effect/magnet
	mask_hint = ARTIFACT_MASK_AGATE
	pool_flag = ARTIFACT_POOL_CHAOS
	effect_color = "#78AFB7"
	events = ARTIFACT_USE
	aimed = TRUE

/datum/artifact_effect/magnet/draw
	numeric_fields = "distance"
	abstract = FALSE
	name = "Притяжение"
	summary = "Притягивает существо"
	desc = "Подтягивает указанное существо к носителю."
	name_en = "Attraction"
	summary_en = "Pulls a creature toward you"
	desc_en = "Pulls the selected creature toward the wearer."

/datum/artifact_effect/magnet/draw/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || user == target || target.anchored)
		return FALSE
	target.throw_at(get_step(user, get_dir(user, target)), number("distance"), 1, user)
	return TRUE

/datum/artifact_effect/magnet/disarm
	abstract = FALSE
	name = "Железный рывок"
	summary = "Выбивает металл из рук"
	desc = "Выбивает из рук цели металлический предмет в пределах двух клеток."
	name_en = "Stolen Metal"
	summary_en = "Pulls metal from the target's hand"
	desc_en = "Knocks a metal item out of either hand and pulls it closer."

/datum/artifact_effect/magnet/disarm/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || target == user || get_dist(user, target) > 2)
		return FALSE
	for(var/obj/item/item in target.held_items)
		if(artifact_is_metal(item) && target.dropItemToGround(item, silent = FALSE))
			return TRUE
	return FALSE

/datum/artifact_effect/magnet/fetch
	numeric_fields = "distance"
	abstract = FALSE
	name = "Металлическая удочка"
	summary = "Подтягивает свободные металлические вещи"
	desc = "Притягивает свободный металлический предмет на клетку перед носителем."
	name_en = "Magnetic Fetch"
	summary_en = "Pulls in a loose metal item"
	desc_en = "Pulls a loose metal item to the tile in front of the wearer."

/datum/artifact_effect/magnet/fetch/on_trigger(event, mob/living/user, obj/item/target)
	if(!isitem(target) || !isturf(target.loc) || target.anchored || !artifact_is_metal(target))
		return FALSE
	target.throw_at(get_step(user, get_dir(user, target)), number("distance"), 1, user)
	return TRUE

/datum/artifact_effect/sweet
	mask_hint = ARTIFACT_MASK_COMB
	pool_flag = ARTIFACT_POOL_UTILITY
	effect_color = "#E4A492"
	events = ARTIFACT_USE

/datum/artifact_effect/sweet/comfort
	numeric_fields = "stamina duration"
	abstract = FALSE
	name = "Медовая забота"
	summary = "Придаёт сил, сытости и покоя"
	desc = "Восстанавливает выносливость, немного утоляет голод и жажду и ненадолго снижает стресс носителя или выбранного союзника."
	name_en = "Sweet Warmth"
	summary_en = "Restores stamina, warmth and calm"
	desc_en = "Restores stamina, eases hunger and thirst, and briefly relieves stress on the wearer or a chosen ally."
	aimed = TRUE

/datum/artifact_effect/sweet/comfort/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target) || (target != user && !user.ai_targeting_ally_check(target, ignore_neutral = TRUE)))
		return FALSE
	target.adjust_stamina(-number("stamina"))
	if(iscarbon(target))
		target.adjust_nutrition(35)
		target.adjust_hydration(25)
	add_condition(target, "mood", duration(), /datum/stress_event/artifact_mood/sweet_comfort)
	return TRUE

/datum/artifact_effect/sweet/rush
	numeric_fields = "stamina duration percent"
	abstract = FALSE
	name = "Сахарный рывок"
	summary = "Ускоряет и ободряет"
	desc = "Восстанавливает выносливость и временно ускоряет носителя."
	name_en = "Sugar Rush"
	summary_en = "Restores stamina and quickens movement"
	desc_en = "Restores stamina and temporarily speeds up the wearer."

/datum/artifact_effect/sweet/rush/on_trigger(event, mob/living/user)
	user.adjust_stamina(-number("stamina"))
	return add_condition(user, "speed", duration(), -percent())

/datum/artifact_effect/sweet/distract
	numeric_fields = "duration"
	abstract = FALSE
	name = "Сладкая приманка"
	summary = "Сбивает ориентирование"
	desc = "Временно сбивает ориентирование выбранной цели."
	name_en = "Gingerbread Confusion"
	summary_en = "Disorients the chosen creature"
	desc_en = "Temporarily disorients the chosen target."
	pool_flag = ARTIFACT_POOL_CHAOS
	aimed = TRUE

/datum/artifact_effect/sweet/distract/on_trigger(event, mob/living/user, mob/living/target)
	if(target == user || !artifact_living_target(target))
		return FALSE
	target.apply_status_effect(/datum/status_effect/confusion, duration())
	return TRUE

/datum/artifact_effect/luck
	pool_flag = ARTIFACT_POOL_CHAOS
	effect_color = "#E0BD53"
	allowed_categories = ARTIFACT_CAT_WEAPON

/datum/artifact_effect/luck/miss
	numeric_fields = "chance duration damage"
	abstract = FALSE
	name = "Удачная осечка"
	summary = "Промах может усилить следующий удар"
	desc = "При удачном броске после промаха восстанавливает готовность боевых свойств и даёт дополнительный урон на одно попадание до конца срока."
	name_en = "Lucky Miss"
	summary_en = "A miss can empower your next hit"
	desc_en = "A lucky miss resets combat reactions and grants bonus damage on one hit before the opportunity expires."
	events = ARTIFACT_MISS | ARTIFACT_HIT
	var/ready_until = 0

/datum/artifact_effect/luck/miss/on_unequip(mob/living/user, obj/item/source)
	ready_until = 0
	return ..()

/datum/artifact_effect/luck/miss/on_trigger(event, mob/living/user, mob/living/target)
	if(event == ARTIFACT_MISS)
		if(!prob(number("chance")))
			return FALSE
		holder.next_trigger_time = world.time
		ready_until = world.time + duration()
		to_chat(user, span_notice(artifact_localize(user, "Удачная осечка! Следующий удар в течение [number("duration")] с. нанесёт дополнительно [number("damage")] урона.", "Lucky miss! Your next hit within [number("duration")]s deals [number("damage")] extra damage.")))
		return TRUE
	if(world.time >= ready_until || target == user || !artifact_deal_damage(target, number("damage"), count_guard = TRUE))
		return FALSE
	ready_until = 0
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/luck/bonus
	numeric_fields = "chance stamina duration guard"
	abstract = FALSE
	name = "Счастливый случай"
	summary = "Иногда даёт силы и защиту"
	desc = "Попадание может восстановить выносливость и дать временный щит."
	name_en = "Stroke of Luck"
	summary_en = "May grant stamina and a shield"
	desc_en = "A hit can restore stamina and grant a temporary shield."
	events = ARTIFACT_HIT

/datum/artifact_effect/luck/bonus/on_trigger(event, mob/living/user)
	if(!prob(number("chance")))
		return FALSE
	user.adjust_stamina(-number("stamina"))
	return add_condition(user, "shield", duration(), number("guard"))

/datum/artifact_effect/luck/coin
	numeric_fields = "chance percent"
	abstract = FALSE
	name = "Орёл или решка"
	summary = "Может усилить удачное попадание"
	desc = "Успешный бросок добавляет долю нанесённого ударом урона."
	name_en = "Heads or Tails"
	summary_en = "May repeat the damage of a hit"
	desc_en = "A successful roll deals a portion of the hit's damage again."
	events = ARTIFACT_HIT

/datum/artifact_effect/luck/coin/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/hit)
	return prob(number("chance")) && artifact_deal_damage(target, hit["damage"] * percent(), hit["type"])

/datum/artifact_effect/code
	pool_flag = ARTIFACT_POOL_CHAOS
	effect_color = "#79D0A8"
	events = ARTIFACT_USE

/datum/artifact_effect/code/echo_anchor
	automatic_spell_visual = FALSE
	numeric_fields = "duration distance"
	abstract = FALSE
	name = "Эхо-шаг"
	summary = "Сохраняет точку для быстрого возврата"
	desc = "Примените на себя, чтобы оставить якорь, видимый только вам. Примените ещё раз на себя, чтобы вернуться. Если точка занята или далека, можно повторить попытку, пока якорь не растаял."
	name_en = "Echo Step"
	summary_en = "Saves a point for a quick return"
	desc_en = "Target yourself to leave an anchor only you can see. Target yourself again to return. If the tile is blocked or out of range, you can retry until the anchor fades."
	pool_flag = ARTIFACT_POOL_UTILITY
	effect_color = "#3FFF9E"
	activation_hint = ARTIFACT_ACT_MIST
	var/datum/weakref/anchor_ref
	var/list/datum/weakref/anchor_visuals
	var/expire_timer

/datum/artifact_effect/code/echo_anchor/on_unequip(mob/living/user, obj/item/source)
	clear_anchor()
	return ..()

/datum/artifact_effect/code/echo_anchor/Destroy()
	clear_anchor()
	return ..()

/datum/artifact_effect/code/echo_anchor/proc/clear_anchor()
	if(!anchor_ref && !expire_timer && !length(anchor_visuals))
		return
	anchor_ref = null
	clear_artifact_spell_visuals(anchor_visuals)
	anchor_visuals = null
	deltimer(expire_timer)
	expire_timer = null
	if(holder?.activation && holder.wearer)
		holder.activation.localize_button(holder.wearer)
		holder.activation.build_all_button_icons(UPDATE_BUTTON_NAME | UPDATE_BUTTON_ICON)

/datum/artifact_effect/code/echo_anchor/proc/expire_anchor()
	expire_timer = null
	var/mob/living/user = holder?.wearer
	if(user)
		var/turf/saved = anchor_ref?.resolve()
		if(saved)
			play_spell_visual("echo_fade", saved, saved)
		notify_wearer(user, artifact_localize(user, "якорь растаял.", "the anchor faded."), artifact_localize(user, "Путь назад закрылся.", "The way back has closed."))
	clear_anchor()

/datum/artifact_effect/code/echo_anchor/proc/return_instructions(mob/living/user)
	if(!holder.identified)
		return artifact_localize(user, "Примените на себя ещё раз, чтобы вернуться сюда.", "Target yourself again to return here.")
	return artifact_localize(user, "Примените на себя для возврата. Время действия — [number("duration")] с. Дальность — [number("distance")] кл.", "Target yourself to return. Duration — [number("duration")]s. Range — [number("distance")] tiles.")

/datum/artifact_effect/code/echo_anchor/proc/deny_shift(mob/living/user, reason)
	if(expire_timer && holder?.identified)
		var/seconds_left = max(0, ceil(timeleft(expire_timer) / (1 SECONDS)))
		reason += artifact_localize(user, " Якорь погаснет через [seconds_left] с.", " The anchor fades in [seconds_left]s.")
	return fail_activation(reason)

/datum/artifact_effect/code/echo_anchor/on_trigger(event, mob/living/user)
	if(!artifact_shift_eligible(user))
		return deny_shift(user, artifact_localize(user, "Сейчас вы не можете переместиться.", "You cannot shift right now."))
	var/turf/origin = get_turf(user)
	var/area/origin_area = get_area(origin)
	if((origin_area.area_flags & (NO_TELEPORT | HIDDEN_AREA)) || SSmapping.level_trait(origin.z, ZTRAIT_NOPHASE))
		return deny_shift(user, artifact_localize(user, "Отсюда нельзя переместиться.", "You cannot shift from here."))
	var/turf/saved = anchor_ref?.resolve()
	if(!saved)
		clear_anchor()
		anchor_ref = WEAKREF(origin)
		expire_timer = addtimer(CALLBACK(src, PROC_REF(expire_anchor)), duration(), TIMER_STOPPABLE)
		anchor_visuals = play_spell_visual("echo_marker", origin, origin, lifetime = duration())
		if(holder.activation)
			holder.activation.localize_button(user)
			holder.activation.build_all_button_icons(UPDATE_BUTTON_NAME | UPDATE_BUTTON_ICON)
		to_chat(user, span_notice(return_instructions(user)))
		return TRUE
	if(saved == origin)
		return deny_shift(user, artifact_localize(user, "Вы уже в точке возврата.", "You are already at the return point."))
	if(saved.z != origin.z)
		return deny_shift(user, artifact_localize(user, "Точка возврата на другом уровне.", "The return point is on another level."))
	var/distance = get_dist(origin, saved)
	if(distance > number("distance"))
		if(!holder.identified)
			return deny_shift(user, artifact_localize(user, "Подойдите ближе к точке возврата.", "Move closer to the return point."))
		return deny_shift(user, artifact_localize(user, "До якоря [distance] кл. Дальность — [number("distance")] кл.", "The anchor is [distance] tiles away. Range — [number("distance")] tiles."))
	var/area/saved_area = get_area(saved)
	if(!artifact_shift_tile_clear(saved, user))
		return deny_shift(user, artifact_localize(user, "Точка возврата занята или небезопасна.", "The return point is occupied or unsafe."))
	if((saved_area.area_flags & (NO_TELEPORT | HIDDEN_AREA)) || !artifact_execute_shift(user, saved))
		return deny_shift(user, artifact_localize(user, "Путь назад перекрыт.", "The way back is blocked."))
	clear_anchor()
	note_activation_recipient(origin)
	note_activation_recipient(user)
	play_spell_visual(type, origin, user)
	notify_wearer(user, artifact_localize(user, "вы вернулись к якорю.", "you returned to the anchor."), artifact_localize(user, "Вы снова на прежнем месте.", "You are back where you started."))
	return TRUE

/datum/artifact_effect/code/echo_anchor/has_pending_activation()
	return !!anchor_ref?.resolve()

/datum/artifact_effect/code/suppress
	numeric_fields = "duration"
	abstract = FALSE
	name = "Разрыв руны"
	summary = "Заглушает чужие артефакты"
	desc = "Подавляет выбранный артефакт или все артефакты в руках и экипировке цели. Пробуждение недоступно как минимум до конца подавления."
	name_en = "Rune Break"
	summary_en = "Suppresses other artifacts"
	desc_en = "Suppresses one artifact or every artifact held or worn by the target. Awakening stays on cooldown at least until suppression ends."
	aimed = TRUE

/datum/artifact_effect/code/suppress/on_trigger(event, mob/living/user, atom/target)
	var/suppress_time = duration()
	if(isitem(target))
		var/datum/component/artifact/other = target.GetComponent(/datum/component/artifact)
		if(!other || other == holder || !other.suppress_for(suppress_time, delay_activation = TRUE))
			return FALSE
		note_activation_recipient(target)
		return TRUE
	if(!artifact_living_target(target))
		return FALSE
	var/mob/living/victim = target
	var/list/candidates = victim.held_items + victim.get_equipped_items()
	var/list/suppressed = list()
	for(var/obj/item/item in candidates)
		var/datum/component/artifact/other = item.GetComponent(/datum/component/artifact)
		if(!other || other == holder || (other in suppressed))
			continue
		if(other.suppress_for(suppress_time, delay_activation = TRUE))
			suppressed += other
	if(!length(suppressed))
		return FALSE
	note_activation_recipient(victim)
	return TRUE

/datum/artifact_effect/code/relocate
	automatic_spell_visual = FALSE
	numeric_fields = "distance"
	abstract = FALSE
	name = "Сдвиг координат"
	summary = "Перемещает предмет или согласившегося игрока"
	desc = "Сдвигает вас или выбранный предмет на безопасную клетку. Другой игрок должен подтвердить перемещение."
	name_en = "Coordinate Shift"
	summary_en = "Shifts an item or a consenting player"
	desc_en = "Shifts you or a selected item along a safe path. Other players must accept the offer before they move."
	aimed = TRUE
	visualize_aimed_target = FALSE

/datum/artifact_effect/code/relocate/on_trigger(event, mob/living/user, atom/target, obj/item/source, list/offer)
	var/atom/movable/mover = target
	if(!artifact_shift_eligible(mover))
		return FALSE
	var/turf/origin = get_turf(mover)
	var/turf/destination
	var/list/visible_tiles = view(7, user)
	if(offer)
		if(holder.activation?.shift_offer != offer)
			return FALSE
		var/datum/weakref/destination_ref = offer["destination"]
		destination = destination_ref?.resolve()
		if(!destination || destination != artifact_shift_destination(mover, offer["direction"], get_dist(origin, destination), visible_tiles))
			return FALSE
	else
		var/selected_direction
		for(var/direction in shuffle(GLOB.cardinals))
			var/turf/candidate = artifact_shift_destination(mover, direction, number("distance"), visible_tiles)
			if(candidate && (!destination || get_dist(mover, candidate) > get_dist(mover, destination)))
				destination = candidate
				selected_direction = direction
		if(!destination)
			return FALSE
		if(isliving(mover) && mover != user)
			var/mob/living/participant = mover
			var/static/list/russian_directions = list("north" = "на север", "south" = "на юг", "east" = "на восток", "west" = "на запад")
			var/direction_name = LOWER_TEXT(dir2text(selected_direction))
			var/distance = get_dist(origin, destination)
			var/message = artifact_localize(participant, "[user] предлагает переместить вас артефактом на [distance] кл. [russian_directions[direction_name]].", "[user] offers to shift you [distance] tiles [direction_name] with an artifact.")
			offer_shift(user, participant, message, destination, selected_direction)
			return FALSE
	if(!artifact_execute_shift(mover, destination))
		return FALSE
	note_activation_recipient(mover)
	play_spell_visual(type, origin, mover)
	return TRUE

/mob/living
	var/tmp/artifact_shift_next_offer = 0

/// Waiting for another player must not suspend the signal chain or count as a successful cast.
/datum/artifact_effect/code/proc/offer_shift(mob/living/user, mob/living/participant, message, turf/destination, direction)
	if(!holder?.activation || holder.activation.shift_offer || !user.client || !participant.client || world.time < participant.artifact_shift_next_offer)
		return
	participant.artifact_shift_next_offer = world.time + 14 SECONDS
	var/list/offer = list("direction" = direction, "destination" = WEAKREF(destination))
	holder.activation.shift_offer = offer
	to_chat(user, span_notice(artifact_localize(user, "Ожидаю согласия на перемещение.", "Waiting for consent to move.")))
	INVOKE_ASYNC(src, PROC_REF(confirm_shift), WEAKREF(user), WEAKREF(participant), WEAKREF(user.loc), WEAKREF(participant.loc), holder.wear_revision, message, offer)

/datum/artifact_effect/code/proc/confirm_shift(datum/weakref/user_ref, datum/weakref/participant_ref, datum/weakref/origin_ref, datum/weakref/partner_tile_ref, revision, message, list/offer)
	var/mob/living/participant = participant_ref.resolve()
	var/accept = artifact_localize(participant, "Согласиться", "Accept")
	var/decline = artifact_localize(participant, "Отказаться", "Decline")
	var/answer = tgui_alert(participant, message, localized_name(participant), list(decline, accept), timeout = 8 SECONDS)
	if(QDELETED(src) || QDELETED(holder) || holder.wear_revision != revision || holder.activation?.shift_offer != offer)
		return
	var/datum/action/cooldown/artifact_activate/action = holder.activation
	var/mob/living/user = user_ref.resolve()
	participant = participant_ref.resolve()
	if(answer != accept)
		if(user?.client)
			to_chat(user, span_notice(artifact_localize(user, "Перемещение не подтверждено.", "The movement offer was not accepted.")))
	else if(user?.client && user == holder.wearer && user.stat == CONSCIOUS)
		var/valid = participant?.client && user.loc == origin_ref.resolve() && participant.loc == partner_tile_ref.resolve() && (participant in view(activation_range(), user)) && artifact_shift_eligible(participant) && action.IsAvailable()
		if(!valid || !holder.trigger_effects(ARTIFACT_USE, user, participant, offer, src))
			to_chat(user, span_notice(artifact_localize(user, "Условия изменились. Перемещение отменено.", "Conditions changed. The move was cancelled.")))
	if(!QDELETED(action))
		action.shift_offer = null

/proc/artifact_shift_eligible(atom/movable/mover)
	if(QDELETED(mover) || !isturf(mover.loc) || mover.anchored || mover.throwing || mover.pulledby || HAS_TRAIT(mover, TRAIT_NO_TELEPORT))
		return FALSE
	if(isitem(mover))
		return TRUE
	if(!artifact_living_target(mover))
		return FALSE
	var/mob/living/body = mover
	return body.stat == CONSCIOUS && !body.buckled && !body.pulling && body.body_position != LYING_DOWN && !HAS_TRAIT(body, TRAIT_RESTRAINED) && !HAS_TRAIT(body, TRAIT_IMMOBILIZED) && !HAS_TRAIT(body, TRAIT_ANTIMAGIC)

/proc/artifact_shift_destination(atom/movable/mover, direction, distance, list/visible_tiles)
	var/turf/current = get_turf(mover)
	if(!current)
		return null
	var/area/origin_area = get_area(current)
	if((origin_area.area_flags & (NO_TELEPORT | HIDDEN_AREA)) || SSmapping.level_trait(current.z, ZTRAIT_NOPHASE))
		return null
	var/turf/destination
	for(var/step_index in 1 to distance)
		var/turf/next = get_step(current, direction)
		if(!(next in visible_tiles) || get_area(next) != origin_area || !artifact_shift_tile_clear(next, mover))
			break
		destination = current = next
	return destination

/proc/artifact_shift_tile_clear(turf/tile, atom/movable/mover, atom/movable/ignore_occupant)
	if(!isopenturf(tile) || tile.is_transition_turf() || !tile.can_traverse_safely(mover) || istype(tile, /turf/open/water) || istype(tile, /turf/open/lava) || istype(tile, /turf/open/openspace))
		return FALSE
	if(tile.is_blocked_turf(ignore_atoms = ignore_occupant ? list(ignore_occupant) : null))
		return FALSE
	for(var/mob/living/occupant in tile)
		if(occupant != ignore_occupant)
			return FALSE
	return TRUE

/proc/artifact_execute_shift(atom/movable/mover, turf/destination, force_move = FALSE)
	if(!do_teleport(mover, destination, precision = 0, forceMove = force_move, no_effects = TRUE) || mover.loc != destination)
		return FALSE
	playsound(destination, 'sound/items/gem.ogg', 32, TRUE, -3)
	return TRUE

/datum/artifact_effect/code/replay
	abstract = FALSE
	name = "Отголосок жеста"
	summary = "Воспроизводит недавний жест"
	desc = "Повторяет последнюю эмоцию. Иногда предлагает ближайшему зрителю повторить её и ненадолго снижает стресс обоих при согласии."
	name_en = "Echo of a Gesture"
	summary_en = "Repeats the last emote"
	desc_en = "Repeats the last emote. Sometimes asks a nearby witness to join in and briefly eases both participants' stress on acceptance."

/datum/artifact_effect/code/replay/on_trigger(event, mob/living/user)
	var/key = holder?.last_emote?.key
	if(!key)
		return FALSE
	artifact_repeat_emote(user, key)
	if(QDELETED(src) || holder?.wearer != user || !prob(50))
		return TRUE
	var/mob/living/witness
	for(var/mob/living/nearby in viewers(2, user))
		if(nearby == user || !nearby.client || nearby.stat != CONSCIOUS)
			continue
		if(!witness || get_dist(user, nearby) < get_dist(user, witness))
			witness = nearby
	if(witness)
		INVOKE_ASYNC(src, PROC_REF(confirm_replay), WEAKREF(user), WEAKREF(witness), key, holder.wear_revision)
	return TRUE

/datum/artifact_effect/code/replay/proc/confirm_replay(datum/weakref/user_ref, datum/weakref/witness_ref, key, revision)
	var/mob/living/user = user_ref.resolve()
	var/mob/living/witness = witness_ref.resolve()
	if(QDELETED(src) || holder?.wearer != user || !user || !witness?.client)
		return
	var/accept = artifact_localize(witness, "Повторить", "Join in")
	var/decline = artifact_localize(witness, "Отказаться", "Decline")
	var/prompt = artifact_localize(witness, "Повторить за [user] эмоцию «[key]»?", "Repeat the “[key]” emote with [user]?")
	if(tgui_alert(witness, prompt, localized_name(witness), list(decline, accept), timeout = 8 SECONDS) != accept)
		return
	user = user_ref.resolve()
	witness = witness_ref.resolve()
	if(QDELETED(src) || holder?.wearer != user || !user || holder.wear_revision != revision || !witness?.client || witness.stat != CONSCIOUS || !(witness in viewers(2, user)))
		return
	artifact_repeat_emote(user, key)
	artifact_repeat_emote(witness, key)
	if(QDELETED(src) || holder?.wearer != user || holder.wear_revision != revision)
		return
	add_condition(user, "mood", 6 SECONDS, /datum/stress_event/artifact_mood/shared_emote)
	add_condition(witness, "mood", 6 SECONDS, /datum/stress_event/artifact_mood/shared_emote)
	note_activation_recipient(witness)
	var/style = artifact_resolve_activation(holder.settings["activation_style"], pool_flag, activation_hint)
	holder.project_activation(witness, user, style)

/datum/artifact_effect/mirror
	mask_hint = ARTIFACT_MASK_MOSAIC
	pool_flag = ARTIFACT_POOL_CHAOS
	events = ARTIFACT_USE
	effect_color = "#BBC4E5"

/datum/artifact_effect/mirror/reflect
	numeric_fields = "guard percent"
	abstract = FALSE
	name = "Зеркальный ответ"
	summary = "Возвращает часть урона"
	desc = "Возвращает нападающему долю входящего урона до указанного предела."
	name_en = "Reflected Pain"
	summary_en = "Returns some damage to the attacker"
	desc_en = "Returns a portion of incoming damage to the attacker, up to the artifact's limit."
	events = ARTIFACT_HURT

/datum/artifact_effect/mirror/reflect/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/hit)
	return artifact_deal_damage(target, min(number("guard"), hit["damage"] * percent()), hit["type"])

/datum/artifact_effect/mirror/copy
	numeric_fields = "duration"
	abstract = FALSE
	name = "Серебряный отпечаток"
	summary = "Заимствует усиление"
	desc = "Копирует на носителя одно временное усиление цели на оставшееся время в пределах настройки."
	name_en = "Borrowed Reflection"
	summary_en = "Copies a temporary boon"
	desc_en = "Copies one of the target's temporary boons for the time it has left, within the artifact's duration limit."
	aimed = TRUE

/datum/artifact_effect/mirror/copy/on_trigger(event, mob/living/user, mob/living/target)
	if(target == user || !artifact_living_target(target))
		return FALSE
	var/list/boons = list()
	SEND_SIGNAL(target, COMSIG_ARTIFACT_COLLECT_BOONS, boons, FALSE)
	if(!length(boons))
		return FALSE
	var/list/boon = pick(boons)
	return add_condition(user, boon["kind"], min(duration(), boon["duration"]), boon["strength"], tick_interval = boon["interval"])

/datum/artifact_effect/mirror/crack
	numeric_fields = "damage duration percent"
	abstract = FALSE
	name = "Треснувшее отражение"
	summary = "Обращает усиления цели против неё"
	desc = "Бьёт цель осколками. Если на цели есть временные артефактные усиления, урон умножается по их числу (до трёх), обходит временную защиту и делает цель уязвимой к физическому урону."
	name_en = "Cracked Reflection"
	summary_en = "Turns the target's boons against them"
	desc_en = "Strikes the target with shards. If the target has active artifact boons, deals multiplied damage (up to three), bypasses temporary guards, and leaves the target vulnerable to physical damage."
	aimed = TRUE

/datum/artifact_effect/mirror/crack/on_trigger(event, mob/living/user, mob/living/target)
	if(user == target || !artifact_living_target(target))
		return FALSE
	var/list/boons = list()
	SEND_SIGNAL(target, COMSIG_ARTIFACT_COLLECT_BOONS, boons, TRUE)
	var/boon_count = length(boons)
	var/damage = number("damage") * clamp(boon_count, 1, 3)
	var/landed = artifact_deal_damage(target, damage, bypass_temporary_guard = !!boon_count, count_guard = TRUE)
	if(boon_count && add_condition(target, "vulnerability", duration(), 1 + percent()))
		return TRUE
	if(!landed)
		return FALSE
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/mirror/exchange
	numeric_fields = "guard percent"
	abstract = FALSE
	name = "Серебряный размен"
	summary = "Поглощает часть входящего урона"
	desc = "Поглощает часть урона. В ближнем бою возвращает долю поглощённого урона атакующему и ускоряет носителя на две секунды."
	name_en = "Silver Reprieve"
	summary_en = "Absorbs part of an incoming hit"
	desc_en = "Blocks some damage. In melee it reflects a share of the absorbed damage and hastens the wearer for two seconds."
	events = ARTIFACT_HURT

/datum/artifact_effect/mirror/exchange/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/hit)
	var/absorbed = min(hit["damage"], number("guard"))
	if(absorbed <= 0)
		return FALSE
	hit["damage"] -= absorbed
	if(user.Adjacent(target))
		if(artifact_deal_damage(target, absorbed * percent(), hit["type"]))
			note_activation_recipient(target)
		add_condition(user, "speed", 2 SECONDS, -percent())
	return TRUE

/datum/artifact_effect/blast
	pool_flag = ARTIFACT_POOL_CHAOS
	events = ARTIFACT_USE
	effect_color = "#EE824B"

/datum/artifact_effect/blast/micro
	numeric_fields = "radius damage"
	abstract = FALSE
	name = "Микровзрыв"
	summary = "Обжигает ближайших существ"
	desc = "Наносит ожоги существам вокруг носителя."
	name_en = "Microburst"
	summary_en = "Burns creatures near the wearer"
	desc_en = "Scorches nearby creatures when activated."

/datum/artifact_effect/blast/micro/on_trigger(event, mob/living/user)
	return burst(user, user, number("radius"), number("damage"), BURN)

/datum/artifact_effect/blast/shards
	numeric_fields = "radius damage"
	abstract = FALSE
	name = "Осколочный веер"
	summary = "Разбрасывает опасные осколки"
	desc = "Выбрасывает осколки вокруг выбранной точки и наносит физический урон."
	name_en = "Shard Fan"
	summary_en = "Damages creatures near a point"
	desc_en = "Scatters shards around the chosen point, dealing physical damage."
	aimed = TRUE

/datum/artifact_effect/blast/shards/on_trigger(event, mob/living/user, atom/target)
	return burst(user, target, number("radius"), number("damage"), BRUTE)

/datum/artifact_effect/blast/wave
	numeric_fields = "radius distance control_seconds"
	abstract = FALSE
	name = "Ударная волна"
	summary = "Сбивает соседей с ног"
	desc = "Разбрасывает ближайших существ от носителя и сбивает с ног."
	name_en = "Walking Wave"
	summary_en = "Throws nearby creatures off their feet"
	desc_en = "Pushes nearby creatures away from the wearer and knocks them down."

/datum/artifact_effect/blast/wave/on_trigger(event, mob/living/user)
	. = FALSE
	for(var/mob/living/nearby in view(number("radius"), user))
		if(nearby != user && artifact_push(user, nearby, number("distance")))
			artifact_apply_control(nearby, ARTIFACT_CONTROL_KNOCKDOWN, duration("control_seconds"))
			note_activation_recipient(nearby)
			. = TRUE

/datum/artifact_effect/music
	mask_hint = ARTIFACT_MASK_SILK
	pool_flag = ARTIFACT_POOL_UTILITY
	events = ARTIFACT_USE
	effect_color = "#C0A4E7"

/datum/artifact_effect/music/chorus
	numeric_fields = "radius duration guard"
	abstract = FALSE
	name = "Хор отражения"
	summary = "Защищает владельца и союзников"
	desc = "Временно защищает владельца и ближайших союзников."
	name_en = "Shield Chorus"
	summary_en = "Protects nearby allies"
	desc_en = "Temporarily grants armor to the wearer and nearby allies."

/datum/artifact_effect/music/chorus/on_trigger(event, mob/living/user)
	for(var/mob/living/nearby in view(number("radius"), user))
		if(nearby == user || user.ai_targeting_ally_check(nearby, ignore_neutral = TRUE))
			add_condition(nearby, "armor", duration(), number("guard"))
	return TRUE

/datum/artifact_effect/music/combo
	numeric_fields = "damage delay"
	abstract = FALSE
	name = "Третий такт"
	summary = "Усиливает серию ударов"
	desc = "Третий последовательный удар наносит дополнительный урон, если серия ещё не прервалась."
	name_en = "Rhythm of Blows"
	summary_en = "Rewards consecutive strikes"
	desc_en = "A third consecutive successful hit deals extra damage as long as the streak is still active."
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	events = ARTIFACT_HIT
	var/streak = 0
	var/last_strike = 0

/datum/artifact_effect/music/combo/on_trigger(event, mob/living/user, mob/living/target)
	if(world.time > last_strike + duration("delay"))
		streak = 0
	last_strike = world.time
	if(++streak < 3)
		return FALSE
	streak = 0
	return artifact_deal_damage(target, number("damage"))

/datum/artifact_effect/music/combo/on_unequip(mob/living/user, obj/item/source)
	streak = 0
	last_strike = 0
	return ..()

/datum/artifact_effect/music/lullaby
	numeric_fields = "duration"
	abstract = FALSE
	name = "Колыбельная зверей"
	summary = "Усмиряет простых существ"
	desc = "Временно усмиряет выбранное небольшое существо."
	name_en = "Lullaby for a Beast"
	summary_en = "Pacifies a small creature"
	desc_en = "Temporarily pacifies the selected small creature."
	aimed = TRUE

/datum/artifact_effect/music/lullaby/on_trigger(event, mob/living/user, mob/living/simple_animal/target)
	if(!istype(target) || target.client || target.mind)
		return FALSE
	return add_condition(target, "pacify", duration(), 1)

/datum/artifact_effect/bone
	pool_flag = ARTIFACT_POOL_COMBAT
	effect_color = "#E0D1B4"
	events = ARTIFACT_HIT
	allowed_categories = ARTIFACT_CAT_WEAPON

/datum/artifact_effect/bone/pierce
	numeric_fields = "damage"
	abstract = FALSE
	name = "Костяная игла"
	summary = "Бьёт сквозь броню"
	desc = "Обходит временную артефактную броню и щиты. Бонусный урон по обездвиженной или лежащей цели удваивается."
	name_en = "Bone Fang"
	summary_en = "Adds piercing damage"
	desc_en = "Bypasses temporary artifact armor and shields. Bonus damage doubles against immobilized or prone targets."

/datum/artifact_effect/bone/pierce/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	var/vulnerable = HAS_TRAIT(target, TRAIT_IMMOBILIZED) || target.body_position == LYING_DOWN
	if(!artifact_deal_damage(target, number("damage") * (vulnerable ? 2 : 1), bypass_temporary_guard = TRUE))
		return FALSE
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/bone/trauma
	numeric_fields = "damage stamina"
	abstract = FALSE
	name = "Костяной скол"
	summary = "Оставляет ушиб"
	desc = "Оставляет лёгкую ушибленную рану и на секунду сбивает хватку цели."
	name_en = "Echo of Bone"
	summary_en = "Wounds and tires the target"
	desc_en = "Deals a light bruising wound and drains some stamina."

/datum/artifact_effect/bone/trauma/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_deal_damage(target, number("damage")))
		return FALSE
	target.adjust_stamina(number("stamina"))
	return TRUE

/datum/artifact_effect/bone/servant
	automatic_spell_visual = FALSE
	numeric_fields = "duration"
	abstract = FALSE
	name = "Костяная стража"
	summary = "Призывает костяного стража"
	desc = "Временно призывает хрупкого скелета. Одновременно служит один страж."
	name_en = "Bone Guard"
	summary_en = "Summons a skeleton"
	desc_en = "Temporarily summons a weak skeleton. Only one guard can serve at a time."
	pool_flag = ARTIFACT_POOL_UTILITY
	allowed_categories = ARTIFACT_CAT_ALL
	events = ARTIFACT_USE
	var/datum/weakref/minion_ref

/datum/artifact_effect/bone/servant/on_trigger(event, mob/living/user)
	var/turf/spawn_at = get_step(user, user.dir)
	if(HAS_TRAIT(user, TRAIT_ARTIFACT_HAS_MINION) || !isopenturf(spawn_at) || spawn_at.density)
		return FALSE
	var/mob/living/simple_animal/hostile/skeleton/artifact/minion = new(spawn_at, user, duration())
	minion_ref = WEAKREF(minion)
	play_spell_visual(type, user, spawn_at)
	return TRUE

/datum/artifact_effect/bone/servant/on_unequip(mob/living/user, obj/item/source)
	qdel(minion_ref?.resolve())
	minion_ref = null
	return ..()

/mob/living/simple_animal/hostile/skeleton/artifact
	loot = list()
	name = "relic skeleton"
	maxHealth = 35
	health = 35
	melee_damage_lower = 3
	melee_damage_upper = 6
	var/datum/weakref/owner_ref

/mob/living/simple_animal/hostile/skeleton/artifact/Initialize(mapload, mob/user, lifespan = 20 SECONDS)
	. = ..(mapload, user, FALSE)
	if(artifact_living_target(user))
		owner_ref = WEAKREF(user)
		ADD_TRAIT(user, TRAIT_ARTIFACT_HAS_MINION, REF(src))
		add_ally(user)
	QDEL_IN(src, lifespan)

/mob/living/simple_animal/hostile/skeleton/artifact/Destroy()
	var/mob/living/summoner = owner_ref?.resolve()
	if(summoner)
		REMOVE_TRAIT(summoner, TRAIT_ARTIFACT_HAS_MINION, REF(src))
	owner_ref = null
	return ..()

/datum/artifact_effect/absurd
	mask_hint = ARTIFACT_MASK_WATCH
	pool_flag = ARTIFACT_POOL_CHAOS
	events = ARTIFACT_USE
	effect_color = "#EC93BE"

/datum/artifact_effect/absurd/echo
	numeric_fields = "volume"
	abstract = FALSE
	name = "Комната с эхом"
	summary = "Отвечает случайным звуком"
	desc = "Издаёт внезапный звук, сбивает действие ближайшего зверя с ИИ и заставляет одного зрителя оглянуться."
	name_en = "Echo Chamber"
	summary_en = "Answers with a random sound"
	desc_en = "Makes a sudden sound, interrupts the nearest AI-controlled animal and makes one witness look around."

/datum/artifact_effect/absurd/echo/on_trigger(event, mob/living/user)
	var/sample = pick('sound/effects/boing.ogg', 'sound/items/servant_bell.ogg', 'sound/vo/claponce.ogg')
	playsound(user, sample, number("volume"), TRUE, -3)
	var/mob/living/simple_animal/nearest
	var/list/witnesses = list()
	for(var/mob/living/witness in viewers(3, user))
		if(witness == user || witness.stat != CONSCIOUS)
			continue
		if(istype(witness, /mob/living/simple_animal) && !witness.client && !witness.mind && witness.ai_controller && (!nearest || get_dist(user, witness) < get_dist(user, nearest)))
			nearest = witness
		if(witness.client && witness.can_hear() && !HAS_TRAIT(witness, TRAIT_IMMOBILIZED))
			witnesses += witness
	if(nearest)
		nearest.ai_controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
		nearest.ai_controller.CancelActions()
		nearest.stop_attack(FALSE)
		note_activation_recipient(nearest)
	if(length(witnesses))
		var/mob/living/observer = pick(witnesses)
		observer.setDir(get_dir(observer, user))
		note_activation_recipient(observer)
	return TRUE

/datum/artifact_effect/absurd/duck
	numeric_fields = "duration"
	abstract = FALSE
	name = "Утиная минута"
	summary = "Придаёт цели облик утки"
	desc = "Временно придаёт цели облик утки. Цель по-прежнему может действовать."
	name_en = "A Minute as a Duck"
	summary_en = "Disguises the target as a duck"
	desc_en = "Temporarily gives the target the appearance of a duck without interfering with their actions."
	aimed = TRUE

/datum/artifact_effect/absurd/duck/on_trigger(event, mob/living/user, mob/living/target)
	return add_condition(target, "duck", duration(), 1)

/datum/artifact_effect/absurd/chaos
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Невпопад"
	summary = "Устраивает шуточный пируэт или озарение"
	desc = "При активации даёт личный пируэт, звук фанфары или короткое ускорение."
	name_en = "Offbeat"
	summary_en = "Produces a pirouette, a fanfare or a burst of speed"
	desc_en = "Activation gives the wearer a brief spin, a comic fanfare or a short burst of speed."

/datum/artifact_effect/absurd/chaos/on_trigger(event, mob/living/user)
	switch(rand(1, 3))
		if(1)
			user.SpinAnimation(speed = 0.8 SECONDS, loops = 1)
		if(2)
			playsound(user, 'sound/effects/chat_toots/trombone_toot2.ogg', 28, TRUE, -3)
		if(3)
			add_condition(user, "speed", duration(), -percent())
	return TRUE

/datum/artifact_effect/absurd/fanfare
	numeric_fields = "chance volume delay"
	abstract = FALSE
	name = "Карманные фанфары"
	summary = "Сопровождает эмоции случайным звуком"
	desc = "Иногда отмечает жест или эмоцию хлопком, звоном или звуком пружины."
	name_en = "Pocket Fanfare"
	summary_en = "Punctuates emotes with sound"
	desc_en = "An emote may be answered by applause, a bell or a spring."
	events = ARTIFACT_EMOTE
	var/next_fanfare = 0

/datum/artifact_effect/absurd/fanfare/on_trigger(event, mob/living/user)
	if(world.time < next_fanfare || !prob(number("chance")))
		return FALSE
	next_fanfare = world.time + duration("delay")
	var/sample = pick('sound/effects/boing.ogg', 'sound/items/servant_bell.ogg', 'sound/vo/claponce.ogg')
	playsound(user, sample, number("volume"), TRUE, -3)
	return TRUE

/datum/artifact_effect/absurd/court
	numeric_fields = "stamina percent"
	abstract = FALSE
	name = "Карманный судья"
	summary = "Выносит комический вердикт"
	desc = "Оправдание возвращает выносливость и успокаивает. Виновный замедляется и звенит при шагах. За неуважение к суду носитель крутится и может выронить предмет из второй руки."
	name_en = "Pocket Judge"
	summary_en = "Announces a comic verdict"
	desc_en = "Acquittal restores stamina and relieves stress. Guilt slows the wearer and makes steps chime. Contempt makes the wearer spin and drop an off-hand item."

/datum/artifact_effect/absurd/court/on_trigger(event, mob/living/user, atom/target, obj/item/source)
	var/verdict = rand(1, 3)
	var/obj/item/offhand
	switch(verdict)
		if(1)
			user.adjust_stamina(-number("stamina"))
			add_condition(user, "mood", 6 SECONDS, /datum/stress_event/artifact_mood/acquitted)
		if(2)
			add_condition(user, "court_guilt", 6 SECONDS, percent())
		if(3)
			add_condition(user, "mood", 6 SECONDS, /datum/stress_event/artifact_mood/contempt)
			user.SpinAnimation(5, 1)
			offhand = user.get_inactive_held_item()
			if(offhand)
				user.dropItemToGround(offhand)
	for(var/mob/witness in viewers(3, user))
		if(!witness.client)
			continue
		var/announcement
		switch(verdict)
			if(1)
				announcement = artifact_localize(witness, "Оправдан!", "Acquitted!")
			if(2)
				announcement = artifact_localize(witness, "Виновен!", "Guilty!")
			if(3)
				announcement = artifact_localize(witness, "Неуважение к суду!", "Contempt of court!")
		to_chat(witness, span_notice(artifact_localize(witness, "[source] звенит: «[announcement]»", "[source] chimes: “[announcement]”")))
	playsound(user, 'sound/items/servant_bell.ogg', 28, TRUE, -3)
	return TRUE

/datum/artifact_effect/water/mend
	numeric_fields = "burn healing"
	abstract = FALSE
	name = "Живая вода"
	summary = "Залечивает раны выбранной цели"
	desc = "Лечит раны и ожоги выбранной цели. При лечении другого существа остаток целительной силы возвращается носителю."
	name_en = "Living Water"
	summary_en = "Heals the chosen creature"
	desc_en = "Heals wounds and burns. When healing someone else, unused healing flows back to the wearer."
	aimed = TRUE

/datum/artifact_effect/water/mend/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	var/wounds = target.getBruteLoss()
	var/burns = target.getFireLoss()
	if(!wounds && !burns)
		return fail_activation(artifact_localize(user, "У цели нет ран или ожогов.", "The target has no wounds or burns."))
	target.heal_overall_damage(number("healing"), number("burn"))
	if(target.getBruteLoss() + target.getFireLoss() >= wounds + burns)
		return FALSE
	note_activation_recipient(target)
	if(target != user && (wounds < number("healing") || burns < number("burn")))
		var/before = user.getBruteLoss() + user.getFireLoss()
		user.heal_overall_damage(max(0, number("healing") - wounds), max(0, number("burn") - burns))
		var/restored = before - user.getBruteLoss() - user.getFireLoss()
		if(restored > 0)
			note_activation_recipient(user)
			notify_wearer(user, artifact_localize(user, "Обратный поток исцелил вас на [restored].", "The returning stream healed you for [restored]."), artifact_localize(user, "Капли возвращаются и затягивают ваши раны.", "Returning droplets mend your wounds."))
	return TRUE

/datum/artifact_effect/light/lantern
	automatic_spell_visual = FALSE
	numeric_fields = "duration radius"
	abstract = FALSE
	name = "Свет хранителя"
	summary = "Создаёт временный свет над выбранной клеткой"
	desc = "На несколько секунд оставляет источник света в выбранной точке."
	name_en = "Keeper's Light"
	summary_en = "Places a temporary light"
	desc_en = "Leaves a light at a chosen tile for several seconds."
	var/datum/weakref/lantern_ref

/datum/artifact_effect/light/lantern/on_trigger(event, mob/living/user, atom/target)
	var/turf/center = get_turf(target)
	if(!center || lantern_ref?.resolve())
		return FALSE
	var/obj/effect/temp_visual/artifact_lantern/lantern = new(center, duration(), number("radius"))
	lantern_ref = WEAKREF(lantern)
	note_activation_recipient(center)
	play_spell_visual(type, user, center, lifetime = duration())
	return TRUE

/datum/artifact_effect/light/lantern/on_unequip(mob/living/user, obj/item/source)
	qdel(lantern_ref?.resolve())
	lantern_ref = null
	return ..()

/obj/effect/temp_visual/artifact_lantern
	icon = null

/obj/effect/temp_visual/artifact_lantern/Initialize(mapload, lifetime, radius)
	duration = lifetime || 7 SECONDS
	. = ..()
	set_light(radius || 2, 1, 1.2, l_color = "#FFDFA1", l_on = TRUE)

/datum/artifact_effect/charge
	mask_hint = ARTIFACT_MASK_SKY
	pool_flag = ARTIFACT_POOL_UTILITY
	events = ARTIFACT_USE

	effect_color = "#E8CA81"

/datum/artifact_effect/charge/heal
	numeric_fields = "charges burn healing ward_seconds"
	abstract = FALSE
	name = "Заряд исцеления"
	summary = "Лечит раны и ожоги"
	desc = "Тратит заряд на лечение носителя. При здоровье до 50% или суммарных ранах и ожогах от половины запаса здоровья щит смягчит следующий удар на половину вылеченного урона."
	name_en = "Charge of Restoration"
	summary_en = "Spends a charge to heal"
	desc_en = "Spends a charge to heal the wearer. If health is at or below half, or wounds and burns total at least half of maximum health, a brief ward absorbs half the amount restored on the next hit."

/datum/artifact_effect/charge/heal/on_trigger(event, mob/living/user)
	var/injuries = user.getBruteLoss() + user.getFireLoss()
	if(!injuries)
		return fail_activation(artifact_localize(user, "У вас нет ран или ожогов. Заряд сохранён.", "You have no wounds or burns. No charge was spent."))
	// Human health in this build excludes most physical wounds. Count them independently.
	var/emergency = user.health <= user.maxHealth * 0.5 || injuries >= user.maxHealth * 0.5
	user.heal_overall_damage(number("healing"), number("burn"))
	var/restored = injuries - user.getBruteLoss() - user.getFireLoss()
	if(restored <= 0)
		return FALSE
	note_activation_recipient(user)
	var/ward = round(restored * 0.5, 0.1)
	if(emergency && ward > 0 && add_condition(user, "shield", duration("ward_seconds"), ward))
		notify_wearer(user, artifact_localize(user, "Следующий удар ослаблен на [ward] в течение [number("ward_seconds")] с.", "The next hit is reduced by [ward] for [number("ward_seconds")]s."), artifact_localize(user, "Поверх залеченных ран вспыхивает защитная плёнка.", "A protective film flashes over your healed wounds."))
	return TRUE

/datum/artifact_effect/charge/cleanse
	numeric_fields = "charges"
	abstract = FALSE
	name = "Заряд очищения"
	summary = "Снимает временные помехи"
	desc = "Снимает обездвиживание, замедление, дезориентацию и временные проклятия артефактов."
	name_en = "Charge of Cleansing"
	summary_en = "Removes impairments"
	desc_en = "Removes immobilization, slowing, disorientation and temporary artifact curses."

/datum/artifact_effect/charge/cleanse/on_trigger(event, mob/living/user)
	return artifact_clear_impairments(user, TRUE)

/datum/artifact_effect/charge/shield
	automatic_spell_visual = FALSE
	spell_visual_condition = "shield"
	numeric_fields = "charges duration guard"
	abstract = FALSE
	name = "Заряд щита"
	summary = "Защищает от одного удара"
	desc = "Тратит заряд на временную защиту от следующего удара."
	name_en = "Charge of Warding"
	summary_en = "Shields against the next hit"
	desc_en = "Uses a charge to absorb some damage from the next hit before the shield expires."

/datum/artifact_effect/charge/shield/on_trigger(event, mob/living/user)
	return add_condition(user, "shield", duration(), number("guard"))

/datum/artifact_effect/charge/stamina
	numeric_fields = "charges stamina"
	abstract = FALSE
	name = "Заряд силы"
	summary = "Восстанавливает выносливость"
	desc = "Тратит заряд и восполняет выносливость носителя."
	name_en = "Charge of Vigor"
	summary_en = "Restores stamina using a charge"
	desc_en = "Spends a charge to restore stamina."

/datum/artifact_effect/charge/stamina/on_trigger(event, mob/living/user)
	var/fatigue = user.stamina
	if(fatigue <= 0 || HAS_TRAIT(user, TRAIT_NOSTAMINA))
		return fail_activation(artifact_localize(user, "Вы не устали. Заряд сохранён.", "You are not tired. No charge was spent."))
	user.adjust_stamina(-number("stamina"))
	return user.stamina < fatigue

/datum/artifact_effect/charge/mana
	numeric_fields = "charges mana"
	abstract = FALSE
	name = "Заряд маны"
	summary = "Пополняет ману"
	desc = "Тратит заряд и восполняет ману носителя."
	name_en = "Charge of Mana"
	summary_en = "Restores mana using a charge"
	desc_en = "Spends a charge to restore mana."

/datum/artifact_effect/charge/mana/on_trigger(event, mob/living/user)
	if(!user.mana_pool)
		return fail_activation(artifact_localize(user, "У вас нет запаса маны. Заряд сохранён.", "You have no mana pool. No charge was spent."))
	if(user.mana_pool.amount >= user.mana_pool.maximum_mana_capacity)
		return fail_activation(artifact_localize(user, "Мана уже восполнена. Заряд сохранён.", "Your mana is full. No charge was spent."))
	return user.mana_pool.adjust_mana(number("mana")) > 0

/datum/artifact_effect/charge/evade
	numeric_fields = "charges duration"
	abstract = FALSE
	name = "Заряд уклонения"
	summary = "Помогает увернуться от удара"
	desc = "Временно даёт гарантированное уклонение от следующей атаки существа."
	name_en = "Charge of Evasion"
	summary_en = "Grants one brief dodge"
	desc_en = "Temporarily grants a guaranteed dodge against the next creature attack."

/datum/artifact_effect/charge/evade/on_trigger(event, mob/living/user)
	return add_condition(user, "dodge", duration(), 1)

/datum/artifact_effect/passive
	pool_flag = ARTIFACT_POOL_UTILITY
	events = ARTIFACT_WEAR
	effect_color = "#D6CF95"

/datum/artifact_effect/passive/damage
	numeric_fields = "damage"
	abstract = FALSE
	name = "Усиление удара"
	summary = "Усиливает оружие"
	desc = "Повышает силу оружия, пока оно в руках."
	name_en = "Empowered Strike"
	summary_en = "Makes a held weapon stronger"
	desc_en = "Increases weapon force while held."
	allowed_categories = ARTIFACT_CAT_WEAPON

	var/applied_bonus = 0

/datum/artifact_effect/passive/damage/on_equip(mob/living/user, obj/item/source)
	applied_bonus = number("damage")
	shift_force(source, applied_bonus)

/datum/artifact_effect/passive/damage/on_unequip(mob/living/user, obj/item/source)
	shift_force(source, -applied_bonus)
	applied_bonus = 0
	return ..()

/// Keep the current grip and adjust only the force values actually used by that grip.
/datum/artifact_effect/passive/damage/proc/shift_force(obj/item/source, amount)
	var/datum/component/two_handed/grip = source.GetComponent(/datum/component/two_handed)
	if(grip?.force_multiplier)
		source.force += amount * (grip.wielded ? grip.force_multiplier : 1)
		return
	if(grip?.force_unwielded)
		grip.force_unwielded += amount
	if(grip?.force_wielded)
		grip.force_wielded += amount
	source.force += amount

/datum/artifact_effect/passive/penetration
	numeric_fields = "penetration"
	abstract = FALSE
	name = "Твёрдое остриё"
	summary = "Улучшает пробитие брони"
	desc = "Повышает пробитие брони, пока оружие в руках."
	name_en = "Hardened Point"
	summary_en = "Increases armor penetration"
	desc_en = "Increases armor penetration while the weapon is held."
	allowed_categories = ARTIFACT_CAT_WEAPON

	var/applied_bonus = 0

/datum/artifact_effect/passive/penetration/on_equip(mob/living/user, obj/item/source)
	applied_bonus = number("penetration")
	source.armor_penetration += applied_bonus

/datum/artifact_effect/passive/penetration/on_unequip(mob/living/user, obj/item/source)
	source.armor_penetration -= applied_bonus
	applied_bonus = 0
	return ..()

/datum/artifact_effect/passive/armor
	numeric_fields = "guard"
	abstract = FALSE
	name = "Зачарованная защита"
	summary = "Смягчает входящий урон"
	desc = "Смягчает каждый входящий удар. Из нескольких таких зачарований действует самое сильное."
	name_en = "Enchanted Defense"
	summary_en = "Reduces damage while equipped"
	desc_en = "Absorbs part of each hit. Only the strongest copy applies."

/datum/artifact_effect/passive/armor/on_equip(mob/living/user, obj/item/source)
	ADD_TRAIT(user, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
	RegisterSignal(user, COMSIG_ARTIFACT_ADJUST_DAMAGE, PROC_REF(protect))

/datum/artifact_effect/passive/armor/on_unequip(mob/living/user, obj/item/source)
	UnregisterSignal(user, COMSIG_ARTIFACT_ADJUST_DAMAGE)
	REMOVE_TRAIT(user, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
	return ..()

/datum/artifact_effect/passive/armor/proc/protect(datum/source, list/hit)
	SIGNAL_HANDLER
	var/already_blocked = hit["artifact_passive_guard"] || 0
	var/guard = number("guard")
	if(guard > already_blocked)
		hit["damage"] = max(0, hit["damage"] - (guard - already_blocked))
		hit["artifact_passive_guard"] = guard

/datum/artifact_effect/passive/health
	numeric_fields = "health"
	abstract = FALSE
	name = "Крепкое здоровье"
	summary = "Укрепляет здоровье"
	desc = "Повышает максимальное здоровье носителя до снятия предмета."
	name_en = "Stalwart Health"
	summary_en = "Raises maximum health"
	desc_en = "Raises the wearer's maximum health while equipped."

	var/applied_bonus = 0

/datum/artifact_effect/passive/health/on_equip(mob/living/user, obj/item/source)
	applied_bonus = number("health")
	user.maxHealth += applied_bonus
	user.updatehealth()

/datum/artifact_effect/passive/health/on_unequip(mob/living/user, obj/item/source)
	user.maxHealth -= applied_bonus
	applied_bonus = 0
	user.updatehealth()
	return ..()

/datum/artifact_effect/passive/evasion
	numeric_fields = "chance"
	abstract = FALSE
	name = "Лёгкое уклонение"
	summary = "Помогает уклоняться"
	desc = "Иногда позволяет уклониться от атаки существа. Использует перезарядку реактивных свойств."
	name_en = "Light Evasion"
	summary_en = "Helps dodge attacks"
	desc_en = "Can dodge a creature attack. Uses the artifact's reaction cooldown."
	pool_flag = ARTIFACT_POOL_COMBAT
	events = ARTIFACT_HURT

/datum/artifact_effect/passive/evasion/on_trigger(event, mob/living/user, atom/target, obj/item/source, list/hit)
	if(!prob(number("chance")))
		return FALSE
	hit["damage"] = 0
	to_chat(user, span_notice(artifact_localize(user, "Артефакт помогает уклониться.", "The artifact helps you dodge.")))
	return TRUE

/datum/artifact_effect/passive/recovery
	numeric_fields = "burn healing delay"
	abstract = FALSE
	name = "Неспешное восстановление"
	summary = "Постепенно залечивает раны"
	desc = "Постепенно лечит небольшие раны носителя, пока предмет экипирован."
	name_en = "Steady Recovery"
	summary_en = "Gradually heals small wounds"
	desc_en = "Slowly heals small wounds while the item is equipped."
	var/recovery_timer

/datum/artifact_effect/passive/recovery/on_equip(mob/living/user, obj/item/source)
	RegisterSignal(user, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_health_update))
	start_recovery(user)

/datum/artifact_effect/passive/recovery/on_unequip(mob/living/user, obj/item/source)
	UnregisterSignal(user, COMSIG_LIVING_HEALTH_UPDATE)
	deltimer(recovery_timer)
	recovery_timer = null
	return ..()

/datum/artifact_effect/passive/recovery/proc/on_health_update(mob/living/source)
	SIGNAL_HANDLER
	start_recovery(source)

/datum/artifact_effect/passive/recovery/proc/start_recovery(mob/living/user)
	if(!recovery_timer && holder.wearer == user && user.stat != DEAD && (user.getBruteLoss() || user.getFireLoss()))
		recovery_timer = addtimer(CALLBACK(src, PROC_REF(recover)), duration("delay"), TIMER_STOPPABLE)

/datum/artifact_effect/passive/recovery/proc/recover()
	recovery_timer = null
	var/mob/living/user = holder.wearer
	if(!artifact_living_target(user))
		return
	user.heal_overall_damage(number("healing"), number("burn"))
	start_recovery(user)

/datum/artifact_effect/story
	abstract = FALSE
	name = "Память предмета"
	summary = "Хранит памятную запись"
	desc = "Показывает сюжетную запись, вспоминает предыдущего носителя и ненадолго вдохновляет нынешнего."
	name_en = "Item's Memory"
	summary_en = "Preserves an inscription"
	desc_en = "Reveals an inscription, remembers the previous wearer and briefly inspires the current wearer."
	pool_flag = ARTIFACT_POOL_UTILITY
	events = ARTIFACT_USE
	effect_color = "#EBC68B"
	var/datum/weakref/last_wearer_ref
	var/last_wearer_name
	var/previous_wearer_name

/datum/artifact_effect/story/on_equip(mob/living/user, obj/item/source)
	if(!IS_WEAKREF_OF(last_wearer_ref, user))
		previous_wearer_name = last_wearer_name
		last_wearer_ref = WEAKREF(user)
	last_wearer_name = user.name
	return ..()

/datum/artifact_effect/story/on_trigger(event, mob/living/user)
	var/story_text = holder.settings["story_text"]
	to_chat(user, span_notice(length(story_text) ? html_encode(story_text) : artifact_localize(user, "На мгновение вы ощущаете чужое, давно забытое воспоминание.", "For a moment, you sense someone else’s long-forgotten memory.")))
	if(previous_wearer_name)
		var/remembered = html_encode(previous_wearer_name)
		to_chat(user, span_notice(artifact_localize(user, "Память хранит имя прежнего носителя: [remembered].", "The memory holds the name of its previous wearer: [remembered].")))
	add_condition(user, "mood", 8 SECONDS, /datum/stress_event/artifact_mood/inspired)
	return TRUE

/proc/artifact_push(mob/living/user, mob/living/target, tiles, direction, gentle = FALSE, datum/artifact_effect/impact_effect, knockdown_time)
	if(!artifact_living_target(target) || target.anchored || !isturf(target.loc))
		return FALSE
	direction ||= get_dir(user, target)
	if(!direction || (target == user && !gentle))
		return FALSE
	var/turf/destination = get_ranged_target_turf(target, direction, tiles)
	if(!destination || target.loc == destination)
		return FALSE
	var/datum/artifact_condition/impact
	if(impact_effect)
		impact = new(impact_effect, target, "push_impact", 4 SECONDS, knockdown_time)
		LAZYADD(impact_effect.conditions, impact)
	if(!target.throw_at(destination, tiles, 1, user, gentle = gentle))
		if(impact)
			qdel(impact)
		return FALSE
	if(impact_effect)
		impact_effect.note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/proc/burst(mob/living/user, atom/center, radius, damage, damage_type)
	var/turf/tile = get_turf(center)
	if(!tile)
		return FALSE
	. = FALSE
	for(var/mob/living/nearby in view(radius, tile))
		if(nearby != user && artifact_deal_damage(nearby, damage, damage_type, count_guard = TRUE))
			note_activation_recipient(nearby)
			. = TRUE

/proc/artifact_is_metal(obj/item/item)
	return istype(item, /obj/item/ingot) || ispath(item.smeltresult, /obj/item/ingot)

/proc/artifact_clear_impairments(mob/living/target, full)
	if(!artifact_living_target(target))
		return FALSE
	var/list/cleansed = list("remaining" = full ? 100 : 1, "count" = 0)
	SEND_SIGNAL(target, COMSIG_ARTIFACT_CLEANSE, cleansed)
	if(cleansed["remaining"] && HAS_TRAIT(target, TRAIT_IMMOBILIZED))
		target.SetImmobilized(0)
		cleansed["count"]++
	if(full)
		if(target.has_status_effect(/datum/status_effect/confusion))
			target.remove_status_effect(/datum/status_effect/confusion)
			cleansed["count"]++
		if(target.has_status_effect(/datum/status_effect/temporary_blindness))
			target.remove_status_effect(/datum/status_effect/temporary_blindness)
			cleansed["count"]++
	return cleansed["count"] > 0

/datum/stress_event/artifact_mood/acquitted
	desc = "Артефактный суд меня оправдал."
	desc_en = "The artifact court acquitted me."
	stress_change = -3

/datum/stress_event/artifact_mood/contempt
	desc = "Карманный судья застал меня врасплох."
	desc_en = "The pocket judge caught me off guard."
	stress_change = 2

/datum/stress_event/artifact_mood/inspired
	desc = "Память предмета внушает спокойствие."
	desc_en = "The item's memory fills me with calm."
	stress_change = -3

/datum/stress_event/artifact_mood/shared_emote
	desc = "Мы подхватили один и тот же жест."
	desc_en = "We joined in the same gesture."
	stress_change = -2

/datum/stress_event/artifact_mood/sweet_comfort
	desc = "Медовое тепло успокаивает душу."
	desc_en = "Honeyed warmth soothes my spirits."
	stress_change = -3

/datum/stress_event/artifact_mood/hearth_warmth
	desc = "Тепло очага снимает усталость и тревогу."
	desc_en = "The warmth of the hearth eases my weariness."
	stress_change = -3

/datum/artifact_effect/code/swap_position
	automatic_spell_visual = FALSE
	numeric_fields = "distance"
	abstract = FALSE
	name = "Перевёртыш позиции"
	summary = "Меняет две позиции местами"
	desc = "Меняет вас местами со свободным предметом или согласившимся игроком. Обе клетки должны быть безопасны."
	name_en = "Position Swap"
	summary_en = "Exchanges two positions"
	desc_en = "Swaps you with a loose item or a consenting player. Both tiles must be safe."
	aimed = TRUE
	visualize_aimed_target = FALSE
	activation_hint = ARTIFACT_ACT_MIST

/datum/artifact_effect/code/swap_position/activation_range()
	return number("distance")

/datum/artifact_effect/code/swap_position/proc/can_swap(mob/living/user, atom/movable/partner)
	if(!partner || partner == user || !artifact_shift_eligible(user) || !artifact_shift_eligible(partner) || user.loc == partner.loc || !(partner in view(activation_range(), user)))
		return FALSE
	var/turf/origin = user.loc
	var/turf/destination = partner.loc
	if(origin.z != destination.z || SSmapping.level_trait(origin.z, ZTRAIT_NOPHASE))
		return FALSE
	var/area/first = get_area(origin)
	var/area/second = get_area(destination)
	if((first.area_flags | second.area_flags) & (NO_TELEPORT | HIDDEN_AREA))
		return FALSE
	return artifact_shift_tile_clear(origin, partner, user) && artifact_shift_tile_clear(destination, user, partner)

/datum/artifact_effect/code/swap_position/proc/exchange_places(mob/living/user, atom/movable/partner)
	var/turf/origin = user.loc
	var/turf/destination = partner.loc
	// Both tiles were checked with the other participant excluded from occupancy.
	if(!artifact_execute_shift(partner, origin, force_move = TRUE))
		return FALSE
	if(QDELETED(user) || QDELETED(partner) || user.loc != origin || !artifact_execute_shift(user, destination, force_move = TRUE))
		if(!QDELETED(partner) && partner.loc == origin)
			partner.forceMove(destination)
		return FALSE
	note_activation_recipient(partner)
	play_spell_visual(type, origin, destination)
	return TRUE

/datum/artifact_effect/code/swap_position/on_trigger(event, mob/living/user, atom/movable/target, obj/item/source, list/offer)
	if(!can_swap(user, target))
		return FALSE
	if(isitem(target) || (offer && holder.activation?.shift_offer == offer))
		return exchange_places(user, target)
	var/mob/living/partner = target
	var/message = artifact_localize(partner, "[user] предлагает поменяться местами.", "[user] offers to swap positions.")
	offer_shift(user, partner, message, user.loc)
	return FALSE

/datum/artifact_effect/code/pocket_stash
	abstract = FALSE
	name = "Карманный портал"
	summary = "Прячет один небольшой предмет"
	desc = "Применение к небольшому предмету на полу прячет его. Повторное применение на себя возвращает предмет. При снятии артефакта или занятых руках предмет выпадает на пол."
	name_en = "Pocket Portal"
	summary_en = "Hides one small item"
	desc_en = "Target a small loose item to store it and yourself to retrieve it. It drops to the ground when you remove the artifact or have no free hands."
	pool_flag = ARTIFACT_POOL_UTILITY
	aimed = TRUE
	visualize_aimed_target = FALSE
	activation_hint = ARTIFACT_ACT_MIST
	var/datum/weakref/stored_item
	var/datum/weakref/fallback_tile

/datum/artifact_effect/code/pocket_stash/has_pending_activation()
	var/obj/item/item = stored_item?.resolve()
	return item && item.loc == holder?.parent

/datum/artifact_effect/code/pocket_stash/on_trigger(event, mob/living/user, atom/target, obj/item/source)
	if(has_pending_activation())
		if(target != user)
			return FALSE
		var/obj/item/item = stored_item.resolve()
		stored_item = null
		fallback_tile = null
		user.put_in_hands(item, merge_stacks = FALSE)
		note_activation_recipient(user)
		return TRUE
	var/obj/item/item = target
	if(!istype(item) || item == source || !isturf(item.loc) || item.anchored || item.throwing || item.w_class > WEIGHT_CLASS_SMALL)
		return FALSE
	var/turf/origin = item.loc
	item.forceMove(source)
	if(QDELETED(item) || item.loc != source)
		return FALSE
	stored_item = WEAKREF(item)
	fallback_tile = WEAKREF(origin)
	note_activation_recipient(origin)
	return TRUE

/datum/artifact_effect/code/pocket_stash/proc/release_item(obj/item/source, mob/living/user)
	var/obj/item/item = stored_item?.resolve()
	stored_item = null
	var/turf/destination = get_turf(source) || get_turf(user) || fallback_tile?.resolve()
	fallback_tile = null
	if(item && item.loc == source && destination)
		item.forceMove(destination)

/datum/artifact_effect/code/pocket_stash/on_unequip(mob/living/user, obj/item/source)
	release_item(source, user)
	return ..()

/datum/artifact_effect/code/pocket_stash/Destroy()
	release_item(holder?.parent, holder?.wearer)
	return ..()

/datum/artifact_effect/dark/mimicry
	numeric_fields = "duration"
	abstract = FALSE
	name = "Хамелеон"
	summary = "Копирует внешность ближайшего человека"
	desc = "После эмоции временно копирует облик ближайшего человека в двух клетках. Урон или снятие артефакта развеивают маскировку."
	name_en = "Chameleon"
	summary_en = "Copies the nearest person's appearance"
	desc_en = "After an emote, briefly copies the nearest human within two tiles. Damage or removing the artifact ends the disguise."
	events = ARTIFACT_EMOTE

/datum/artifact_effect/dark/mimicry/on_trigger(event, mob/living/user)
	var/mob/living/carbon/human/model
	for(var/mob/living/carbon/human/nearby in view(2, user))
		if(nearby == user || !artifact_living_target(nearby))
			continue
		if(!model || get_dist(user, nearby) < get_dist(user, model))
			model = nearby
	if(!model)
		return FALSE
	clear_conditions()
	var/mutable_appearance/disguise = new(model.appearance)
	return add_condition(user, "mimic", duration(), disguise)

/datum/artifact_effect/dark/shadow_fang
	numeric_fields = "damage duration percent"
	abstract = FALSE
	name = "Клык тени"
	summary = "Усиливает удары из темноты"
	desc = "Если носитель или цель находятся в темноте, попадание наносит дополнительный урон и ненадолго делает носителя полупрозрачным."
	name_en = "Shadow Fang"
	summary_en = "Empowers strikes in darkness"
	desc_en = "When either the wearer or the target stands in darkness, a hit deals bonus damage and briefly turns the wearer translucent."
	pool_flag = ARTIFACT_POOL_COMBAT
	allowed_categories = ARTIFACT_CAT_WEAPON
	events = ARTIFACT_HIT

/datum/artifact_effect/dark/shadow_fang/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	var/turf/user_turf = get_turf(user)
	var/turf/target_turf = get_turf(target)
	var/in_dark = (user_turf && user_turf.get_lumcount() <= LIGHTING_TILE_IS_DARK) || (target_turf && target_turf.get_lumcount() <= LIGHTING_TILE_IS_DARK)
	if(!in_dark)
		return FALSE
	if(!artifact_deal_damage(target, number("damage")))
		return FALSE
	add_condition(user, "stealth", duration(), 1 - percent())
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/blood/crimson_feast
	numeric_fields = "damage stamina"
	abstract = FALSE
	name = "Алая жатва"
	summary = "Питается кровью цели"
	desc = "Если цель кровоточит или стоит в луже крови, удар поглощает кровь на земле, наносит дополнительный урон и возвращает выносливость носителю."
	name_en = "Crimson Harvest"
	summary_en = "Feeds on blood at the target"
	desc_en = "If the target is bleeding or standing in blood, the hit consumes a blood puddle, deals bonus damage, and restores the wearer's stamina."

/datum/artifact_effect/blood/crimson_feast/on_trigger(event, mob/living/user, mob/living/target)
	if(!artifact_living_target(target))
		return FALSE
	var/turf/tile = get_turf(target)
	var/obj/effect/decal/cleanable/blood/puddle = tile ? (locate(/obj/effect/decal/cleanable/blood) in tile) : null
	if(!puddle && target.get_bleed_rate() <= 0)
		return FALSE
	if(!artifact_deal_damage(target, number("damage")))
		return FALSE
	if(!QDELETED(puddle))
		qdel(puddle)
	user.adjust_stamina(-number("stamina"))
	note_activation_recipient(target)
	return TRUE

/datum/artifact_effect/fire/hearth_keeper
	automatic_spell_visual = FALSE
	numeric_fields = "radius duration stamina"
	abstract = FALSE
	name = "Хранитель очага"
	summary = "Разжигает очаг и согревает у огня"
	desc = "По потухшему очагу или костру — подкидывает топливо и зажигает его. По себе или горящему очагу — если рядом горит огонь, восстанавливает выносливость и успокаивает носителя и ближайших союзников."
	name_en = "Hearth Keeper"
	summary_en = "Kindles hearths and warms allies by the fire"
	desc_en = "Target an unlit hearth or fire to refuel and kindle it. Target yourself or a burning fire while near a lit hearth to restore stamina and ease stress for yourself and nearby allies."
	pool_flag = ARTIFACT_POOL_UTILITY
	allowed_categories = ARTIFACT_CAT_ALL
	events = ARTIFACT_USE
	aimed = TRUE

/datum/artifact_effect/fire/hearth_keeper/on_trigger(event, mob/living/user, atom/target)
	if(istype(target, /obj/machinery/light/fueled))
		var/obj/machinery/light/fueled/hearth = target
		if(!hearth.on)
			var/old_fuel = hearth.fueluse
			if(initial(hearth.fueluse) > 0)
				hearth.fueluse = min(initial(hearth.fueluse), max(hearth.fueluse, 0) + 10 MINUTES)
			hearth.fire_act()
			if(!hearth.on)
				hearth.fueluse = old_fuel
				return FALSE
			note_activation_recipient(hearth)
			play_spell_visual(type, hearth, hearth)
			return TRUE
	else if(target != user)
		return FALSE
	var/radius = number("radius")
	var/obj/machinery/light/fueled/lit_hearth
	if(istype(target, /obj/machinery/light/fueled))
		var/obj/machinery/light/fueled/chosen = target
		if(get_dist(user, chosen) > radius)
			return fail_activation(artifact_localize(user, "Подойдите к очагу на [radius] кл. или ближе.", "Move within [radius] tiles of the hearth."))
		lit_hearth = chosen
	if(!lit_hearth)
		for(var/obj/machinery/light/fueled/candidate in view(radius, user))
			if(candidate.on)
				lit_hearth = candidate
				break
	if(!lit_hearth)
		return fail_activation(artifact_localize(user, "Для обогрева нужен горящий очаг в радиусе [radius] кл.", "You need a lit hearth within [radius] tiles to share its warmth."))
	for(var/mob/living/nearby in view(radius, user))
		if(artifact_living_target(nearby) && (nearby == user || user.ai_targeting_ally_check(nearby, ignore_neutral = TRUE)))
			nearby.adjust_stamina(-number("stamina"))
			add_condition(nearby, "mood", duration(), /datum/stress_event/artifact_mood/hearth_warmth)
	play_spell_visual(type, lit_hearth, user, radius = radius)
	return TRUE

/datum/artifact_effect/wind/feather_fall
	numeric_fields = "radius distance"
	abstract = FALSE
	name = "Пёрышко ветра"
	summary = "Смягчает падение с высоты"
	desc = "Пока предмет экипирован, гасит урон и вращение при падении с высоты. Падение с двух и более уровней поднимает вихрь, отталкивающий существ вокруг."
	name_en = "Feather Fall"
	summary_en = "Cushions falls from height"
	desc_en = "While equipped, cancels fall damage and landing spin. Falling two or more levels unleashes a gust that pushes nearby creatures away."
	allowed_categories = ARTIFACT_CAT_ALL
	events = ARTIFACT_WEAR

/datum/artifact_effect/wind/feather_fall/on_equip(mob/living/user, obj/item/source)
	RegisterSignal(user, COMSIG_LIVING_Z_IMPACT, PROC_REF(on_z_impact))

/datum/artifact_effect/wind/feather_fall/on_unequip(mob/living/user, obj/item/source)
	UnregisterSignal(user, COMSIG_LIVING_Z_IMPACT)
	return ..()

/datum/artifact_effect/wind/feather_fall/proc/on_z_impact(mob/living/source, levels, turf/impacted_turf)
	SIGNAL_HANDLER
	if(levels >= 2)
		for(var/mob/living/nearby in view(number("radius"), source))
			if(nearby != source && artifact_push(source, nearby, number("distance")))
				note_activation_recipient(nearby)
	return ZIMPACT_CANCEL_DAMAGE | ZIMPACT_NO_SPIN

/datum/artifact_effect/sweet/tipsy_flask
	numeric_fields = "duration stamina"
	abstract = FALSE
	name = "Хмельной отголосок"
	summary = "Опьяняет цель или протрезвляет носителя"
	desc = "На другом существе усиливает опьянение и кружит голову при сильном хмеле. На себе сжигает часть опьянения, возвращая выносливость."
	name_en = "Tipsy Echo"
	summary_en = "Intoxicates a target or sobers the wearer"
	desc_en = "Intoxicates another creature and makes it dizzy at high drunkenness. Used on yourself, burns away part of your drunkenness to restore stamina."
	pool_flag = ARTIFACT_POOL_CHAOS
	allowed_categories = ARTIFACT_CAT_ALL
	aimed = TRUE

/datum/artifact_effect/sweet/tipsy_flask/on_trigger(event, mob/living/user, mob/living/target)
	if(!iscarbon(target) || !artifact_living_target(target))
		return FALSE
	var/mob/living/carbon/carbon_target = target
	if(carbon_target == user)
		if(carbon_target.drunkenness <= 0)
			return fail_activation(artifact_localize(user, "Вы уже трезвы. Выберите другую цель.", "You are already sober. Choose another target."))
		var/burned = min(carbon_target.drunkenness, 30)
		carbon_target.drunkenness = max(0, carbon_target.drunkenness - burned)
		carbon_target.adjust_stamina(-number("stamina"))
		note_activation_recipient(carbon_target)
		return TRUE
	carbon_target.drunkenness += 15
	if(carbon_target.drunkenness >= 21)
		carbon_target.apply_status_effect(/datum/status_effect/buff/drunk)
		carbon_target.adjust_dizzy(duration())
	note_activation_recipient(carbon_target)
	return TRUE

/datum/artifact_effect/sound/hush_bell
	numeric_fields = "control_seconds"
	abstract = FALSE
	name = "Колокол немоты"
	summary = "Лишает цель голоса"
	desc = "Тихий звон колокольчика временно накладывает немоту на выбранную цель."
	name_en = "Bell of Hush"
	summary_en = "Silences the chosen target"
	desc_en = "A soft chime temporarily silences the selected target."
	pool_flag = ARTIFACT_POOL_CHAOS
	allowed_categories = ARTIFACT_CAT_ALL
	events = ARTIFACT_USE
	aimed = TRUE

/datum/artifact_effect/sound/hush_bell/on_trigger(event, mob/living/user, mob/living/target)
	if(target == user || !artifact_living_target(target))
		return FALSE
	target.adjust_silence(duration("control_seconds"))
	playsound(target, 'sound/items/servant_bell.ogg', 20, TRUE, -4)
	to_chat(target, span_warning(artifact_localize(target, "Тихий звон заглушает ваш голос.", "A soft chime steals away your voice.")))
	note_activation_recipient(target)
	return TRUE
