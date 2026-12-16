/datum/artifact_debuff/fatigue
	numeric_fields = "stamina"
	abstract = FALSE
	name = "Голод выносливости"
	desc = "Результативное попадание или активация отнимает часть выносливости."
	name_en = "Stamina Hunger"
	summary_en = "Drains the wearer's stamina"
	desc_en = "A hit or activation costs the wearer stamina."
	events = ARTIFACT_HIT | ARTIFACT_USE

/datum/artifact_debuff/fatigue/on_trigger(event, mob/living/user)
	user.adjust_stamina(number("stamina"))
	return TRUE

/datum/artifact_debuff/recoil
	numeric_fields = "damage"
	abstract = FALSE
	name = "Горячая отдача"
	desc = "При получении удара или активации обжигает носителя."
	name_en = "Hot Recoil"
	summary_en = "Burns the wearer"
	desc_en = "Taking damage or activating the artifact burns the wearer."
	events = ARTIFACT_HURT | ARTIFACT_USE

/datum/artifact_debuff/recoil/on_trigger(event, mob/living/user)
	return artifact_deal_damage(user, number("damage"), BURN)

/datum/artifact_debuff/lead
	numeric_fields = "percent"
	abstract = FALSE
	name = "Свинцовая тяжесть"
	desc = "Немного замедляет всё время, пока предмет экипирован."
	name_en = "Leaden Weight"
	summary_en = "Slows the wearer"
	desc_en = "Slows the wearer while the item is equipped."
	events = ARTIFACT_WEAR

/datum/artifact_debuff/lead/on_equip(mob/living/user, obj/item/source)
	user.add_movespeed_modifier(REF(src), multiplicative_slowdown = percent())

/datum/artifact_debuff/lead/on_unequip(mob/living/user, obj/item/source)
	user.remove_movespeed_modifier(REF(src))
	return ..()

/datum/artifact_debuff/brittle
	numeric_fields = "percent"
	abstract = FALSE
	name = "Хрупкая защита"
	desc = "Увеличивает получаемый физический урон, пока предмет экипирован."
	name_en = "Brittle Guard"
	summary_en = "Increases physical damage taken"
	desc_en = "Increases physical damage taken while equipped."
	events = ARTIFACT_WEAR

/datum/artifact_debuff/brittle/on_equip(mob/living/user, obj/item/source)
	ADD_TRAIT(user, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
	RegisterSignal(user, COMSIG_ARTIFACT_ADJUST_DAMAGE, PROC_REF(on_damage))

/datum/artifact_debuff/brittle/on_unequip(mob/living/user, obj/item/source)
	UnregisterSignal(user, COMSIG_ARTIFACT_ADJUST_DAMAGE)
	REMOVE_TRAIT(user, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
	return ..()

/datum/artifact_debuff/brittle/proc/on_damage(datum/source, list/hit)
	SIGNAL_HANDLER
	if(hit["type"] == BRUTE)
		hit["damage"] *= 1 + percent()

/datum/artifact_debuff/daze
	numeric_fields = "chance duration"
	abstract = FALSE
	name = "Осадок в глазах"
	desc = "Иногда временно ослепляет носителя при попадании или активации."
	name_en = "Grit in the Eyes"
	summary_en = "May blind the wearer"
	desc_en = "A hit or activation can temporarily blind the wearer."
	events = ARTIFACT_HIT | ARTIFACT_USE

/datum/artifact_debuff/daze/on_trigger(event, mob/living/user)
	if(!prob(number("chance")))
		return FALSE
	user.apply_status_effect(/datum/status_effect/temporary_blindness, duration())
	return TRUE

/datum/artifact_debuff/blood_tax
	numeric_fields = "damage"
	abstract = FALSE
	name = "Кровавая пошлина"
	desc = "Попадание ранит самого носителя."
	name_en = "Blood Tax"
	summary_en = "Wounds the wearer on hit"
	desc_en = "A successful hit also wounds the wearer."
	events = ARTIFACT_HIT

/datum/artifact_debuff/blood_tax/on_trigger(event, mob/living/user)
	return artifact_deal_damage(user, number("damage"))

/datum/artifact_debuff/jam
	numeric_fields = "chance"
	abstract = FALSE
	name = "Непослушное ядро"
	desc = "Иногда прерывает попытку ударить артефактом."
	name_en = "Unruly Core"
	summary_en = "May interrupt attacks"
	desc_en = "Can interrupt a swing with the artifact."
	events = ARTIFACT_ATTACK

/datum/artifact_debuff/jam/on_trigger(event, mob/living/user, atom/target, obj/item/source)
	if(!prob(number("chance")))
		return FALSE
	to_chat(user, span_warning(artifact_localize(user, "Дрожь [source] сбивает ваш замах.", "A tremor in [source] throws off your swing.")))
	return TRUE

/datum/artifact_debuff/vertigo
	numeric_fields = "chance duration delay"
	abstract = FALSE
	name = "Сбитый шаг"
	desc = "При движении иногда ненадолго дезориентирует носителя."
	name_en = "Misstep"
	summary_en = "May disorient the wearer while walking"
	desc_en = "Moving can temporarily disorient the wearer."
	events = ARTIFACT_MOVE
	var/next_stumble = 0

/datum/artifact_debuff/vertigo/on_trigger(event, mob/living/user)
	if(world.time < next_stumble || !prob(number("chance")))
		return FALSE
	next_stumble = world.time + duration("delay")
	user.apply_status_effect(/datum/status_effect/confusion, duration())
	return TRUE

/datum/artifact_debuff/bitter
	numeric_fields = "poison_seconds tick_damage"
	abstract = FALSE
	name = "Горький осадок"
	desc = "При активации временно отравляет носителя."
	name_en = "Bitter Sediment"
	summary_en = "Poisons the wearer on use"
	desc_en = "Activating the artifact temporarily poisons the wearer."
	events = ARTIFACT_USE

/datum/artifact_debuff/bitter/on_trigger(event, mob/living/user)
	return add_condition(user, "poison", duration("poison_seconds"), number("tick_damage"), 1, 1 SECONDS)

/datum/artifact_debuff/hollow
	numeric_fields = "health"
	abstract = FALSE
	name = "Пустой сосуд"
	desc = "Снижает максимальное здоровье, пока предмет экипирован."
	name_en = "Hollow Vessel"
	summary_en = "Lowers maximum health"
	desc_en = "Lowers the wearer's maximum health while equipped."
	events = ARTIFACT_WEAR
	var/health_penalty = 0

/datum/artifact_debuff/hollow/on_equip(mob/living/user, obj/item/source)
	health_penalty = min(number("health"), max(user.maxHealth - 1, 0))
	user.maxHealth -= health_penalty
	user.updatehealth()

/datum/artifact_debuff/hollow/on_unequip(mob/living/user, obj/item/source)
	user.maxHealth += health_penalty
	health_penalty = 0
	user.updatehealth()
	return ..()

/datum/artifact_debuff/heavy_recoil
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Инерция замаха"
	desc = "После попадания хозяину на несколько секунд труднее двигаться."
	name_en = "Momentum"
	summary_en = "Slows the wearer after a strike"
	desc_en = "After a successful hit, the wearer has difficulty moving for a few seconds."
	events = ARTIFACT_HIT

/datum/artifact_debuff/heavy_recoil/on_trigger(event, mob/living/user)
	return add_condition(user, "speed", duration(), percent())

/datum/artifact_debuff/silver_strain
	numeric_fields = "chance stamina"
	abstract = FALSE
	name = "Серебряная усталость"
	desc = "Полученный удар иногда отнимает часть выносливости у носителя."
	name_en = "Silver Strain"
	summary_en = "May tire the wearer after a hit"
	desc_en = "Taking a hit may drain some of the wearer's stamina."
	events = ARTIFACT_HURT
	reacts_to_environment = TRUE

/datum/artifact_debuff/silver_strain/on_trigger(event, mob/living/user)
	if(!prob(number("chance")))
		return FALSE
	user.adjust_stamina(number("stamina"), force_emote = FALSE, energy_loss_mult = 0)
	return TRUE

/datum/artifact_debuff/prism
	numeric_fields = "chance duration"
	abstract = FALSE
	name = "Цветовой сбой"
	desc = "Иногда после полученного удара контуры тела на несколько секунд меняют цвета."
	name_en = "Color Fault"
	summary_en = "Briefly shifts the wearer's colors"
	desc_en = "Taking a hit may briefly change the color of the wearer's silhouette."
	events = ARTIFACT_HURT

/datum/artifact_debuff/prism/on_trigger(event, mob/living/user)
	if(!prob(number("chance")))
		return FALSE
	var/static/list/rose = list(1, 0.2, 0, 0, 0, 0.78, 0, 0, 0.12, 0, 1, 0, 0, 0, 0, 1, 0.04, 0, 0.04, 0)
	var/static/list/green = list(0.78, 0, 0, 0, 0, 1, 0.2, 0, 0, 0, 0.85, 0, 0, 0, 0, 1, 0, 0.06, 0, 0)
	return add_condition(user, "prism", duration(), pick(rose, green))

/datum/artifact_debuff/echo_step
	numeric_fields = "volume chance delay"
	abstract = FALSE
	name = "Чужой шаг"
	desc = "Иногда в движении носителю слышится лишний шаг за спиной."
	name_en = "Stray Footstep"
	summary_en = "Plays a false footstep for the wearer"
	desc_en = "While moving, the wearer may hear an extra step behind them."
	events = ARTIFACT_MOVE
	var/next_echo = 0

/datum/artifact_debuff/echo_step/on_trigger(event, mob/living/user)
	if(world.time < next_echo || !user.client || !user.can_hear() || !prob(number("chance")))
		return FALSE
	next_echo = world.time + duration("delay")
	var/turf/echo_origin = get_step(user, turn(user.dir, 180)) || get_turf(user)
	user.playsound_local(echo_origin, 'sound/foley/footsteps/crawl1.ogg', number("volume"), vary = TRUE)
	to_chat(user, span_warning(artifact_localize(user, "На миг кажется, будто сзади кто-то ступил.", "For a moment, you hear a step behind you.")))
	return TRUE

/datum/artifact_debuff/speech_clank
	numeric_fields = "volume chance delay"
	abstract = FALSE
	name = "Громкое междометие"
	desc = "Изредка отвечает носителю на сказанное тихим скрежетом. Слова персонажа сохраняются."
	name_en = "Loud Interjection"
	summary_en = "Answers speech with a clank"
	desc_en = "Occasionally answers the wearer's speech with a quiet scrape. The spoken words are preserved."
	events = ARTIFACT_SPEECH
	var/next_clank = 0

/datum/artifact_debuff/speech_clank/on_trigger(event, mob/living/user, mob/living/target)
	if(user != target || world.time < next_clank || !prob(number("chance")))
		return FALSE
	next_clank = world.time + duration("delay")
	playsound(user, 'sound/foley/industrial/rollingclicks.ogg', number("volume"), TRUE, -3)
	return TRUE

/datum/artifact_debuff/chatterbox
	numeric_fields = "chance delay"
	abstract = FALSE
	name = "Болтливый клинок"
	summary = "Перебивает носителя репликами"
	desc = "Иногда отвечает на слова носителя короткой репликой, слышной окружающим. У реплик свой интервал."
	name_en = "Chatterbox"
	summary_en = "Chimes in when the wearer speaks"
	desc_en = "Sometimes answers the wearer's words with a short quip that nearby creatures can hear. Quips have their own interval."
	events = ARTIFACT_SPEECH
	var/next_quip = 0

/datum/artifact_debuff/chatterbox/can_trigger(event, mob/living/user, atom/target, value)
	return user == target && world.time >= next_quip && ..()

/datum/artifact_debuff/chatterbox/on_trigger(event, mob/living/user, atom/target, obj/item/source)
	if(!prob(number("chance")))
		return FALSE
	next_quip = world.time + duration("delay")
	var/static/list/quips_ru = list("«Осторожнее размахивай, я не казённый!»", "«Опять мы вляпались…»", "«У него карманы тяжелее твоих!»")
	var/static/list/quips_en = list("“Watch where you swing me!”", "“Here we go again…”", "“His pockets sound heavier than yours!”")
	var/index = rand(1, length(quips_ru))
	var/item_name = html_encode(source.name)
	for(var/mob/listener in get_hearers_in_view(DEFAULT_MESSAGE_RANGE, source))
		var/message = artifact_localize(listener, "<b>[item_name]</b> дребезжит [quips_ru[index]]", "<b>[item_name]</b> rattles [quips_en[index]]")
		listener.show_message(span_purple(message), MSG_AUDIBLE)
	return TRUE

/datum/artifact_debuff/erp_breath
	numeric_fields = "stamina"
	abstract = FALSE
	name = "Сбитое дыхание"
	desc = "При мирном касании согласившейся цели сам носитель ненадолго сбивается с дыхания и слегка устаёт."
	name_en = "Faltering Breath"
	summary_en = "Tires the wearer after contact"
	desc_en = "Peaceful contact with a consenting target briefly catches the wearer's breath and drains a little stamina."
	pool_flag = ARTIFACT_POOL_ERP
	events = ARTIFACT_TOUCH

/datum/artifact_debuff/erp_breath/on_trigger(event, mob/living/user)
	user.adjust_stamina(number("stamina"), force_emote = FALSE, energy_loss_mult = 0)
	to_chat(user, span_notice(artifact_localize(user, "Ваше дыхание на мгновение сбивается.", "Your breathing falters for a moment.")))
	return TRUE

/datum/artifact_debuff/magnetic_fumble
	numeric_fields = "chance"
	abstract = FALSE
	name = "Магнитная неуклюжесть"
	summary = "Может выбить предмет из второй руки"
	desc = "После попадания или промаха носитель иногда роняет предмет из неактивной руки."
	name_en = "Magnetic Fumble"
	summary_en = "May dislodge an off-hand item"
	desc_en = "After a hit or miss, the wearer sometimes drops the item in their inactive hand."
	events = ARTIFACT_HIT | ARTIFACT_MISS

/datum/artifact_debuff/magnetic_fumble/on_trigger(event, mob/living/user)
	var/obj/item/item = user.get_inactive_held_item()
	return item && prob(number("chance")) && user.dropItemToGround(item)

/datum/artifact_debuff/speech_echo
	numeric_fields = "chance"
	abstract = FALSE
	name = "Эхо-повтор"
	summary = "Шёпотом повторяет последнее слово"
	desc = "Через две секунды после реплики носитель может повторить её последнее слово шёпотом."
	name_en = "Speech Echo"
	summary_en = "Whispers the last word again"
	desc_en = "Two seconds after the wearer speaks, they may whisper the last word again."
	events = ARTIFACT_SPEECH
	var/echo_timer

/datum/artifact_debuff/speech_echo/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/speech)
	var/spoken = speech?["text"]
	if(user != target || echo_timer || !istext(spoken) || !prob(number("chance")))
		return FALSE
	var/static/regex/last_word = regex("(\\S+)\\s*$")
	if(!last_word.Find(spoken))
		return FALSE
	var/word = copytext_char(last_word.group[1], 1, 65)
	echo_timer = addtimer(CALLBACK(src, PROC_REF(repeat_word), WEAKREF(user), word), 2 SECONDS, TIMER_STOPPABLE)
	return TRUE

/datum/artifact_debuff/speech_echo/proc/repeat_word(datum/weakref/user_ref, word)
	echo_timer = null
	var/mob/living/user = user_ref.resolve()
	if(!user || holder?.wearer != user || user.stat != CONSCIOUS || world.time < holder.suppressed_until)
		return
	var/previous = GLOB.artifact_repeating_speech
	GLOB.artifact_repeating_speech = TRUE
	user.whisper(word, ignore_spam = TRUE)
	GLOB.artifact_repeating_speech = previous

/datum/artifact_debuff/speech_echo/on_unequip(mob/living/user, obj/item/source)
	deltimer(echo_timer)
	echo_timer = null
	return ..()

/datum/artifact_debuff/speech_echo/Destroy()
	deltimer(echo_timer)
	return ..()

/datum/artifact_debuff/gaze_magnet
	numeric_fields = "chance"
	abstract = FALSE
	name = "Притяжение взглядов"
	summary = "Привлекает внимание при движении"
	desc = "При ходьбе ближайшие живые существа в трёх клетках иногда поворачиваются к носителю."
	name_en = "Gaze Magnet"
	summary_en = "Draws eyes while walking"
	desc_en = "When the wearer walks, nearby living creatures within three tiles may turn to look at them."
	events = ARTIFACT_MOVE

/datum/artifact_debuff/gaze_magnet/on_trigger(event, mob/living/user)
	. = FALSE
	for(var/mob/living/nearby in viewers(3, user))
		if(nearby == user || nearby.stat != CONSCIOUS || HAS_TRAIT(nearby, TRAIT_IMMOBILIZED) || !prob(number("chance")))
			continue
		nearby.setDir(get_dir(nearby, user))
		note_activation_recipient(nearby)
		. = TRUE

/datum/artifact_debuff/sweet_craving
	numeric_fields = "tick_nutrition"
	abstract = FALSE
	name = "Сладкая зависимость"
	summary = "Ускоряет расход сытости"
	desc = "Пока предмет экипирован, носитель быстрее теряет сытость и ощущает тягу к сладкому."
	name_en = "Sweet Craving"
	summary_en = "Increases hunger while equipped"
	desc_en = "While equipped, the item consumes extra nutrition and makes the wearer crave sweets."
	events = ARTIFACT_WEAR
	var/datum/weakref/hunger_owner

/datum/artifact_debuff/sweet_craving/on_equip(mob/living/carbon/user, obj/item/source)
	if(!istype(user) || HAS_TRAIT(user, TRAIT_NOHUNGER))
		return
	hunger_owner = WEAKREF(user)
	user.add_stress(/datum/stress_event/artifact_mood/sweet_hunger)
	var/datum/stress_event/artifact_mood/mood = user.has_stress_type(/datum/stress_event/artifact_mood/sweet_hunger)
	if(mood)
		mood.sources |= REF(src)
	RegisterSignal(user, COMSIG_LIVING_LIFE, PROC_REF(drain_nutrition))

/datum/artifact_debuff/sweet_craving/proc/drain_nutrition(mob/living/carbon/user, seconds_per_tick)
	SIGNAL_HANDLER
	if(!HAS_TRAIT(user, TRAIT_NOHUNGER))
		user.adjust_nutrition(-number("tick_nutrition") * seconds_per_tick)

/datum/artifact_debuff/sweet_craving/proc/clear_hunger()
	var/mob/living/carbon/user = hunger_owner?.resolve()
	hunger_owner = null
	if(!user)
		return
	UnregisterSignal(user, COMSIG_LIVING_LIFE)
	var/datum/stress_event/artifact_mood/mood = user.has_stress_type(/datum/stress_event/artifact_mood/sweet_hunger)
	if(mood)
		mood.sources -= REF(src)
		if(!length(mood.sources))
			user.remove_stress(/datum/stress_event/artifact_mood/sweet_hunger)

/datum/artifact_debuff/sweet_craving/on_unequip(mob/living/user, obj/item/source)
	clear_hunger()
	return ..()

/datum/artifact_debuff/sweet_craving/Destroy()
	clear_hunger()
	return ..()

/datum/stress_event/artifact_mood/sweet_hunger
	desc = "Тянет съесть что-нибудь сладкое."
	desc_en = "I crave something sweet."
	stress_change = 2

/datum/artifact_debuff/unstable_gravity
	abstract = FALSE
	name = "Нестабильная гравитация"
	summary = "Толкает носителя при получении урона"
	desc = "При получении урона носителя отбрасывает на клетку в случайном направлении."
	name_en = "Unstable Gravity"
	summary_en = "Pushes the wearer after damage"
	desc_en = "On taking damage, the wearer is pushed one tile in a random direction."
	events = ARTIFACT_HURT
	reacts_to_environment = TRUE

/datum/artifact_debuff/unstable_gravity/on_trigger(event, mob/living/user)
	return artifact_push(user, user, 1, direction = pick(GLOB.cardinals), gentle = TRUE)

/datum/artifact_debuff/squeaky_censor
	numeric_fields = "chance volume"
	abstract = FALSE
	name = "Писк вместо ругани"
	summary = "Сопровождает крик комичным писком"
	desc = "Громкая реплика носителя иногда сопровождается смешным писком."
	name_en = "Squeaky Censor"
	summary_en = "Adds a squeak to a shout"
	desc_en = "A loud utterance by the wearer is sometimes accompanied by a comical squeak."
	events = ARTIFACT_SPEECH

/datum/artifact_debuff/squeaky_censor/on_trigger(event, mob/living/user, mob/living/target, obj/item/source, list/speech)
	var/spoken = speech?["text"]
	if(user != target || speech?["whisper"] || !istext(spoken) || !(say_test(spoken) in list("2", "3")) || !prob(number("chance")))
		return FALSE
	playsound(user, 'sound/vo/barks/misc/toysqueak1.ogg', number("volume"), TRUE, -3)
	return TRUE

/datum/artifact_debuff/contagious_yawn
	numeric_fields = "chance"
	abstract = FALSE
	name = "Заразная зевота"
	summary = "Передаёт зевок или смешок соседу"
	desc = "Эмоция носителя иногда заставляет его и случайного зрителя в двух клетках зевнуть или рассмеяться."
	name_en = "Contagious Yawn"
	summary_en = "Shares a yawn or laugh with a neighbor"
	desc_en = "An emote sometimes makes the wearer and a witness within two tiles yawn or laugh."
	events = ARTIFACT_EMOTE

/datum/artifact_debuff/contagious_yawn/on_trigger(event, mob/living/user)
	if(!prob(number("chance")))
		return FALSE
	var/list/witnesses = list()
	for(var/mob/living/nearby in viewers(2, user))
		if(nearby != user && nearby.stat == CONSCIOUS)
			witnesses += nearby
	if(!length(witnesses))
		return FALSE
	var/mob/living/witness = pick(witnesses)
	var/key = pick("yawn", "laugh")
	artifact_repeat_emote(user, key)
	artifact_repeat_emote(witness, key)
	note_activation_recipient(witness)
	return TRUE

/datum/artifact_debuff/stumble_miss
	numeric_fields = "chance control_seconds"
	abstract = FALSE
	name = "Зеркальная неудача"
	summary = "При промахе может нарушить равновесие"
	desc = "При промахе носитель иногда спотыкается и позже может сделать следующее действие."
	name_en = "Mirror Stumble"
	summary_en = "May make the wearer stumble on a miss"
	desc_en = "On a miss, the wearer may stumble and have to wait before their next action."
	events = ARTIFACT_MISS

/datum/artifact_debuff/stumble_miss/on_trigger(event, mob/living/user)
	if(!prob(number("chance")))
		return FALSE
	if(!artifact_apply_control(user, ARTIFACT_CONTROL_DELAY, duration("control_seconds")))
		return FALSE
	to_chat(user, span_warning(artifact_localize(user, "Промах сбивает вас с шага.", "The miss makes you stumble.")))
	return TRUE

/datum/artifact_debuff/attention_craving
	numeric_fields = "delay"
	abstract = FALSE
	name = "Жажда внимания"
	summary = "Тихо звенит, когда носитель один"
	desc = "При высоком уровне ощущений предмет вибрирует и тихо звенит, если в трёх клетках нет других живых существ."
	name_en = "Attention Craving"
	summary_en = "Chimes quietly when the wearer is alone"
	desc_en = "At high sensation the item vibrates and chimes softly if nobody else is alive within three tiles."
	pool_flag = ARTIFACT_POOL_ERP
	events = ARTIFACT_AROUSAL
	var/next_alert = 0

/datum/artifact_debuff/attention_craving/on_trigger(event, mob/living/user, atom/target, obj/item/source, level)
	if(level < 50 || world.time < next_alert)
		return FALSE
	for(var/mob/living/nearby in range(3, user))
		if(nearby != user && artifact_living_target(nearby))
			return FALSE
	next_alert = world.time + duration("delay")
	to_chat(user, span_notice(artifact_localize(user, "Предмет тихо дрожит и звенит у вас наедине.", "The item trembles and chimes softly while you are alone.")))
	user.playsound_local(user, 'sound/items/servant_bell.ogg', 12, FALSE)
	return TRUE

/datum/artifact_debuff/color_bleed
	abstract = FALSE
	name = "Отпечаток ауры"
	summary = "После активации выдаёт носителя светом"
	desc = "Успешная ручная активация оставляет на носителе цветной светящийся контур на 15 секунд."
	name_en = "Aura Imprint"
	summary_en = "Reveals the wearer with light after activation"
	desc_en = "Successful manual activation leaves a colored glowing outline on the wearer for 15 seconds."
	events = ARTIFACT_USE

/datum/artifact_debuff/color_bleed/on_trigger(event, mob/living/user)
	return add_condition(user, "aura_trace", 15 SECONDS, holder.mask_color)

/datum/artifact_debuff/dark_dread
	numeric_fields = "delay"
	abstract = FALSE
	name = "Страх темноты"
	summary = "Вызывает дрожь и тревогу во мраке"
	desc = "В темноте при движении на носителя накатывает дрожь и гнетущая тревога."
	name_en = "Dread of the Dark"
	summary_en = "Causes tremors and dread in darkness"
	desc_en = "Moving through darkness triggers tremors and oppressive dread in the wearer."
	events = ARTIFACT_MOVE
	var/next_dread = 0

/datum/artifact_debuff/dark_dread/on_trigger(event, mob/living/user)
	if(world.time < next_dread)
		return FALSE
	var/turf/tile = get_turf(user)
	if(!tile || tile.get_lumcount() > LIGHTING_TILE_IS_DARK)
		return FALSE
	next_dread = world.time + duration("delay")
	user.adjust_jitter(2 SECONDS)
	add_condition(user, "mood", 10 SECONDS, /datum/stress_event/artifact_mood/dark_dread)
	to_chat(user, span_warning(artifact_localize(user, "Темнота вокруг давит на плечи, заставляя вздрогнуть.", "The darkness presses in around you, sending a shiver down your spine.")))
	return TRUE

/datum/stress_event/artifact_mood/dark_dread
	desc = "Мрак вокруг кажется враждебным и удушливым."
	desc_en = "The darkness around me feels hostile and suffocating."
	stress_change = 3
