/// Admin-only guide. The legacy paths select the language on first open.
/obj/item/book/artifact_primer
	name = "Руководство артефактора"
	desc = "Составитель — Мира Медная, мастер артефактного дела."
	title = "Руководство артефактора"
	author = "Мира Медная"
	base_icon_state = "book2"
	icon_state = "book2_0"
	unique = TRUE
	override_find_book = TRUE
	var/tmp/spawn_check_timer
	var/initial_language = "ru"

/obj/item/book/artifact_primer/english
	name = "The Artificer’s Primer"
	desc = "Penned by Mira Copper, Master Artificer."
	title = "The Artificer’s Primer"
	author = "Mira Copper"
	base_icon_state = "book5"
	icon_state = "book5_0"
	initial_language = "en"

/obj/item/book/artifact_primer/Initialize(mapload)
	. = ..()
	// Spawn Atom, Create Object and Build Mode set the flag after new() returns.
	spawn_check_timer = addtimer(CALLBACK(src, PROC_REF(check_origin)), 1, TIMER_STOPPABLE)

/obj/item/book/artifact_primer/Destroy()
	if(spawn_check_timer)
		deltimer(spawn_check_timer)
		spawn_check_timer = null
	SStgui.close_uis(src)
	return ..()

/obj/item/book/artifact_primer/proc/check_origin()
	spawn_check_timer = null
	if(!(flags_1 & ADMIN_SPAWNED_1))
		qdel(src)

/obj/item/book/artifact_primer/examine(mob/user)
	. = ..()
	var/read_link = "<a href='byond://?src=[REF(src)];read=1'>"
	. -= "[read_link]Read</a>"
	. += "[read_link][artifact_localize(user, "Читать", "Read")]</a>"

/obj/item/book/artifact_primer/attack_self(mob/user, list/modifiers)
	return read(user)

/obj/item/book/artifact_primer/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(!open)
		SStgui.close_uis(src)

/obj/item/book/artifact_primer/read(mob/user)
	if(!user || !(flags_1 & ADMIN_SPAWNED_1))
		return FALSE
	if(!isobserver(user))
		if(!in_range(user, src) || !user.can_read(src) || !user.can_perform_action(src, NEED_LITERACY | FORBID_TELEKINESIS_REACH))
			return FALSE
		if(!open)
			attack_hand_secondary(user)
	if(ui_status(user, GLOB.default_state) < UI_UPDATE)
		return FALSE
	ui_interact(user)
	if(!isobserver(user))
		SEND_SIGNAL(user, COMSIG_BOOK_READ)
	return TRUE

/obj/item/book/artifact_primer/ui_status(mob/user, datum/ui_state/state)
	if(!(flags_1 & ADMIN_SPAWNED_1))
		return UI_CLOSE
	if(isobserver(user))
		return UI_UPDATE
	if(!open || !in_range(user, src) || !user.can_read(src, TRUE) || !user.can_perform_action(src, NEED_LITERACY | FORBID_TELEKINESIS_REACH))
		return UI_CLOSE
	return ..()

/obj/item/book/artifact_primer/ui_interact(mob/user, datum/tgui/ui)
	if(ui_status(user, GLOB.default_state) < UI_UPDATE)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ArtifactPrimer", title)
		ui.set_autoupdate(FALSE)
		ui.open()

/// The two translations share chapter IDs. Language, search and current page stay local to each reader.
/obj/item/book/artifact_primer/ui_static_data(mob/user)
	var/static/list/chapters = list(
		"cores" = list(
			"ru" = list("Артефактные ядра",
				list("Как получить ядро?", "При ковке [SKILL_LEVEL_NOVICE] разожгите легендарную кузню. Положите рядом по одному слитку серебра и чёрной стали. Выйдите из боевого режима и примените к кузне обычный самоцвет. Перековка занимает 5 секунд и расходует самоцвет и оба слитка."),
				list("Как подобрать самоцвет?", "Сперва выберите направление чар, затем проверьте качество камня. В главе «Самоцветы и склонности» камни перечислены под теми же именами, что и в сумке. По главе «Качество и огранка» определите, какое ядро сумеете выковать."),
				list("Что дают стабильность и выхлоп?", "Стабильность повышает шанс зачарования и уменьшает вероятность искажений. При большом выхлопе чаще выпадает долгая перезарядка. Низкая стабильность и высокий выхлоп повышают риск при разборе."),
			),
			"en" = list("Artifact Cores",
				list("How are cores made?", "Light a legendary forge with [SKILL_LEVEL_NOVICE] Blacksmithing. Place one silver ingot and one blacksteel ingot beside it. Leave combat mode and use an ordinary gem on the forge. Reforging takes 5 seconds and consumes the gem and both ingots."),
				list("Which gem should be used?", "First choose the branch of magic, then examine the quality of the stone. Gem Affinities lists the stones by their inventory names. Quality and Cutting tells you what grade of core you can forge."),
				list("What do stability and exhaust affect?", "Higher stability improves the chance of enchantment and reduces the risk of distortions. High exhaust favours longer cooldowns. Low stability and high exhaust both make extraction more difficult."),
			),
		),
		"gems" = list(
			"ru" = list("Самоцветы и склонности",
				list("Какие камни дают боевое ядро?", "Для направления «Боевой» годятся rontz, raw aoetal, raw onyxa и raw petriamber."),
				list("Какие камни дают прикладное ядро?", "Для направления «Прикладной» берите blortz, gemerald, dorpel, raw joapstone, raw ceruleabaster или fossilized clam. Раковину кладите в кузню целиком."),
				list("Какие камни дают хаотическое ядро?", "Для направления «Хаотический» подойдут saffira, amythortz, toper и raw opaloise."),
				list("Чем полезна склонность?", "Допустим, вы перековали blortz. Выберите на карте резонанса «Прикладной». Без помощника и профильного умения шанс направить первое свойство вырастет с 75% до 85%. Можно выбрать и другое направление, но тогда вы потеряете эти 10 процентных пунктов. Шанс самого зачарования остаётся прежним."),
				list("Перейдут ли чары камня в ядро?", "При перековке камень передаёт ядру склонность. Свойства для установки в гнездо при этом утрачиваются. Два камня одного направления при равном качестве и одинаковой огранке дают мастеру одинаковые возможности."),
			),
			"en" = list("Gem Affinities",
				list("Which stones yield a Combat core?", "Choose rontz, raw aoetal, raw onyxa or raw petriamber for the Combat branch."),
				list("Which stones yield a Utility core?", "Choose blortz, gemerald, dorpel, raw joapstone, raw ceruleabaster or fossilized clam for the Utility branch. Bring the clam to the forge whole."),
				list("Which stones yield a Chaotic core?", "Choose saffira, amythortz, toper or raw opaloise for the Chaotic branch."),
				list("How does affinity help?", "Suppose you have reforged a blortz. Choose Utility on the Resonance Map. Without a helper or a specialist trait, the chance to direct the first property rises from 75% to 85%. You may choose another branch and forgo those 10 percentage points. The chance of enchantment itself stays the same."),
				list("Does the core inherit the gem’s powers?", "Reforging carries the stone’s affinity into the core. Its socketing effects are lost. Two stones of the same affinity, quality and cut offer the smith the same prospects."),
			),
		),
		"gem_quality" = list(
			"ru" = list("Качество и огранка",
				list("Как узнать редкость будущего ядра?", "Смотрите на пометку в названии самоцвета. Камень со сколом (chipped) даёт обычное ядро при ковке [SKILL_LEVEL_NOVICE], с изъяном (flawed) — необычное при [SKILL_LEVEL_APPRENTICE]. Камень без пометки качества даёт редкое ядро при [SKILL_LEVEL_JOURNEYMAN]. Слово raw входит в название камня и само по себе ничего не говорит о качестве."),
				list("Когда стоит брать лучшие камни?", "Безупречный камень (flawless) даёт эпическое ядро при ковке [SKILL_LEVEL_EXPERT], совершенный (perfect) — мифическое при [SKILL_LEVEL_MASTER]. При меньшем навыке редкость ограничена мастерством кузнеца. Например, при ковке [SKILL_LEVEL_JOURNEYMAN] даже из perfect rontz выйдет лишь редкое ядро."),
				list("Как выковать легендарное ядро?", "При ковке [SKILL_LEVEL_LEGENDARY] и выше камень perfect даёт 20% шанса на легендарное ядро. В остальных случаях выйдет мифическое. У легендарного ядра на 10 пунктов больше выхлопа."),
				list("Стоит ли гранить камень?", "Огранка любого рисунка даёт 5 пунктов стабильности, вплоть до 100. Неумелая огранка может понизить качество. Каждый потерянный разряд отнимает 10 пунктов стабильности и добавляет 5 пунктов выхлопа до учёта пределов. Проверьте камень ещё раз перед перековкой."),
			),
			"en" = list("Quality and Cutting",
				list("How can one judge the core’s rarity?", "Read the quality mark in the gem’s name. A chipped stone yields a Common core at [SKILL_LEVEL_NOVICE] Blacksmithing and a flawed stone yields an Uncommon core at [SKILL_LEVEL_APPRENTICE]. A stone without a quality mark yields a Rare core at [SKILL_LEVEL_JOURNEYMAN]. The word raw is part of the stone’s name and tells you nothing of its quality."),
				list("When should the finest gems be used?", "A flawless stone yields an Epic core at [SKILL_LEVEL_EXPERT] Blacksmithing and a perfect stone yields a Mythic core at [SKILL_LEVEL_MASTER]. A smith of lesser skill is limited by their craft. At [SKILL_LEVEL_JOURNEYMAN] Blacksmithing, even a perfect rontz yields only a Rare core."),
				list("How is a Legendary core forged?", "At [SKILL_LEVEL_LEGENDARY] Blacksmithing or higher, a perfect gem has a 20% chance to yield a Legendary core. Otherwise it yields a Mythic core. The Legendary core carries 10 extra points of exhaust."),
				list("Is it worth cutting the stone?", "Any cut adds 5 stability, up to 100. A poor cut may lower the stone’s quality. Each grade lost costs 10 stability and adds 5 exhaust before limits are applied. Examine the stone again before reforging it."),
			),
		),
		"workshops" = list(
			"ru" = list("Кузня и верстак",
				list("Где зачаровывают предметы?", "Для зачарования на обеих станциях нужна ковка [ARTIFACT_INFUSE_SKILL]. Оружие, щиты, броню и украшения зачаровывают на разожжённой легендарной кузне. Одежду без брони, игрушки и обычные предметы — на верстаке изобретателя."),
				list("Как выбрать основу?", "Встаньте рядом со станцией, выйдите из боевого режима и возьмите ядро в активную руку. Держите основу во второй руке или положите её на пол рядом с собой и станцией. Нажмите ЛКМ ядром по станции и выберите основу из списка."),
				list("Почему предмета нет в списке?", "Проверьте, подходит ли предмет для выбранной станции, выньте его из сумки и обновите список. Предмет с действующими чарами можно зачаровать повторно только после извлечения ядра."),
			),
			"en" = list("Forge and Table",
				list("Which station should be used?", "Both stations require [ARTIFACT_INFUSE_SKILL] Blacksmithing for enchantment. Use a lit legendary forge for weapons, shields, armour and jewellery. Use an artificer table for unarmoured clothing, toys and everyday items."),
				list("How is the base selected?", "Stand beside the station, leave combat mode and hold the core in the active hand. Hold the base item in the other hand or place it on the floor within reach of both the station and the crafter. Left-click the station with the core and select the base from the list."),
				list("Why is an item missing from the list?", "Check the station, take the item out of its container and refresh the list. An enchanted item requires extraction before it can receive another core."),
			),
		),
		"enchantment" = list(
			"ru" = list("Зачарование",
				list("Каков шанс успеха?", "За основу берётся стабильность ядра с учётом бонусов мастерской. Предел без профильного умения составляет [ARTIFACT_INFUSE_CAP]%. В кузне с умением «Профессиональный кузнец» и за верстаком с умением «Очки инженера» предел составляет [ARTIFACT_SPECIALIST_CAP]%."),
				list("Как помогают мастер и помощник?", "Профильное умение даёт 5 пунктов стабильности и снижает выхлоп на 5. Помощник даёт ещё 10 пунктов стабильности. При исходной стабильности 75 мастер с нужным умением и помощником получит шанс 90%. Сам помощник предел не повышает."),
				list("Что происходит при неудаче?", "Сверьте прогноз и нажмите «Вплавить ядро». Работа занимает 5 секунд. При неудаче ядро разрушается. Предмет остаётся без изменений. При прерывании работы до броска сохраняются и предмет, и ядро."),
			),
			"en" = list("Enchantment",
				list("What determines success?", "Use the core’s stability after workshop bonuses. The usual limit is [ARTIFACT_INFUSE_CAP]%. Professional Smith at a forge or Engineering Goggles at an artificer table raises the limit to [ARTIFACT_SPECIALIST_CAP]%."),
				list("How do specialists and helpers affect the work?", "The relevant trait adds 5 stability and reduces exhaust by 5. A helper adds another 10 stability. A core with 75 stability gives a specialist with a helper a 90% chance of success. A helper alone cannot raise the limit."),
				list("What happens on failure?", "Check the forecast and select Infuse Core. The work takes 5 seconds. A failed attempt destroys the core and leaves the item unchanged. An interruption before the roll preserves both the item and the core."),
			),
		),
		"resonance" = list(
			"ru" = list("Карта резонанса",
				list("Как задать свойство?", "Выберите направление, школу и условие срабатывания. Сочетание «Прикладной», «Вода» и «Активный» ограничит подбор активными чарами воды. Если список пуст, смените школу или выберите «Любой»."),
				list("Как читать прогноз?", "Сначала проверяется успех зачарования. Только при успехе определяется первое свойство. Вероятность направить его начинается с 75%. Совпадение со склонностью ядра добавляет 10 пунктов, профильное умение — 5, помощник — 10. Предел направленного выбора составляет 95%."),
				list("Почему прогноз совпадения выше?", "Если направленный выбор не удался, случайное свойство всё ещё может подойти. Прогноз совпадения учитывает оба исхода. Остальные свойства определяются отдельно."),
			),
			"en" = list("Resonance Map",
				list("How is a property selected?", "Select a branch, school and trigger. Utility, Water and Active together narrow the selection to active water magic. If the list is empty, change the school or select Any."),
				list("How should the forecast be read?", "The enchantment must succeed before the first property is chosen. Guidance starts at 75%. Matching the core’s affinity adds 10 points, the relevant trait adds 5 and a helper adds 10. Guidance is capped at 95%."),
				list("Why can the match chance be higher?", "If guidance fails, a random property can still match the selection. The match forecast includes both outcomes. Other properties are selected separately."),
			),
		),
		"awakening" = list(
			"ru" = list("Опознание и пробуждение",
				list("Как изучить артефакт?", "Держите предмет в активной руке и примените «Изучить артефакт». Изучение длится 12 секунд. У всех вариантов заклинания общая перезарядка 60 секунд. Чистый лист в другой руке позволяет записать отчёт."),
				list("Когда появляется кнопка?", "У артефакта с активными свойствами кнопка «Пробудить» становится видимой сразу после опознания. До опознания она проявляется за 15–60 минут ношения. Пассивные свойства действуют при выполнении своих условий."),
				list("Как проверить заряды?", "Удерживайте Shift и нажмите ЛКМ по кнопке «Пробудить». Для каждого свойства с ограниченным запасом отображаются оставшиеся заряды и их предел. Здесь же указано время восстановления. Осмотр не расходует заряды."),
			),
			"en" = list("Appraisal and Awakening",
				list("How is an artifact identified?", "Hold the item in the active hand and cast Appraise Artifact. Study takes 12 seconds. All variants share a 60-second cooldown. Hold blank paper in the other hand to record the report."),
				list("When does the button appear?", "Identification immediately reveals Awaken on an artifact with active properties. Before identification it fades in over 15–60 minutes of wear. Passive properties take effect when their conditions are met."),
				list("How are charges checked?", "Hold Shift and left-click Awaken. Each charge-limited property shows its remaining charges and capacity. The same inspection shows the cooldown. Inspecting the button spends no charges."),
			),
		),
		"scrolls" = list(
			"ru" = list("Свитки опознания",
				list("Как изготовить свиток?", "Возьмите эфирный осколок в активную руку. Держите чистый пергамент в другой руке или положите его на пол рядом с собой. Вне боя нажмите осколком ЛКМ по листу. Начертание занимает около 5 секунд и расходует один осколок и один лист."),
				list("Кто может начертать руны?", "Знатоку академического заклинания «Изучить артефакт» достаточно самого заклинания. Остальным нужны Чтение и Математика не ниже [SKILL_LEVEL_JOURNEYMAN] каждое. Если хотя бы один из этих навыков достиг [SKILL_LEVEL_MASTER], получится мастерский свиток."),
				list("Чем отличаются свитки?", "Обычный свиток даёт дворянскую оценку. Вы узнаете редкость, примерную цену и краткие сведения о свойствах. Мастерский свиток действует как заклинание «Изучить артефакт». Чем реже вещь, тем выше должно быть Чтение или Математика читателя, чтобы различить точные числа и скрытые искажения."),
				list("Как получить отчёт?", "Вне боя нажмите свитком ЛКМ по предмету рядом или активируйте свиток, держа предмет в другой руке. Стойте на месте 20 секунд. Если это артефакт, свиток превратится в письменный отчёт. Отдельный лист не нужен. Для уже опознанной вещи можно получить новый отчёт, потратив ещё один свиток."),
				list("Когда свиток сохраняется?", "Если прервать чтение или проверить обычный предмет, руны сохранят силу. В обоих случаях отчёта не будет."),
			),
			"en" = list("Appraisal Scrolls",
				list("How is a scroll made?", "Take an artifact shard in your active hand. Hold blank parchment in the other hand or lay it on the floor beside you. Leave combat mode and left-click the parchment with the shard. Inscription takes about 5 seconds and uses one shard and one sheet."),
				list("Who can inscribe the runes?", "Knowing the academic Appraise Artifact spell is sufficient. Other scribes need at least [SKILL_LEVEL_JOURNEYMAN] in both Reading and Mathematics. Once qualified, a scribe with [SKILL_LEVEL_MASTER] or more in either skill produces a master scroll."),
				list("How do the two scrolls differ?", "An ordinary scroll gives a noble’s appraisal, listing rarity, estimated value and a brief account of the properties. A master scroll works like the Appraise Artifact spell. The rarer the item, the higher the reader’s Reading or Mathematics must be to discern exact figures and hidden distortions."),
				list("How is the report obtained?", "Outside combat, left-click a nearby item with the scroll, or use the scroll in hand while holding the item in the other. Stand still for 20 seconds. If the item is an artifact, the scroll becomes a written report. No extra parchment is needed. A fresh scroll can produce another report on an identified artifact."),
				list("When is the scroll preserved?", "If the reading is interrupted or the item proves ordinary, the runes retain their power. Neither case produces a report."),
			),
		),
		"salvage" = list(
			"ru" = list("Извлечение ядра",
				list("Как разобрать артефакт?", "При инженерии [ARTIFACT_EXTRACT_SKILL] возьмите артефакт и нажмите им ПКМ по верстаку изобретателя вне боя. Выберите извлечение и проверьте шанс сохранить ядро. Разбор занимает 6 секунд."),
				list("От чего зависит сохранность ядра?", "Инженерия и математика снижают риск разрушения. Предел успеха составляет [ARTIFACT_EXTRACT_CAP]% без умения «Очки инженера» и [ARTIFACT_SPECIALIST_CAP]% с ним. Оценщик видит шанс для своих навыков. Перед разбором верстак показывает шанс для исполнителя."),
				list("Что останется после разбора?", "При любом исходе предмет лишается свойств и искажений. Целое ядро сохраняет исходные параметры без бонусов мастерской. При разрушении останется один или два осколка. Для повторного зачарования извлечённым ядром нужен один осколок, который расходуется при успехе."),
			),
			"en" = list("Core Extraction",
				list("How is an artifact dismantled?", "With [ARTIFACT_EXTRACT_SKILL] Engineering, hold the artifact and right-click the artificer table outside combat mode. Choose extraction and check the chance of saving the core. Extraction takes 6 seconds."),
				list("What affects recovery?", "Engineering and Mathematics reduce the risk of breakage. The maximum chance is [ARTIFACT_EXTRACT_CAP]% without Engineering Goggles and [ARTIFACT_SPECIALIST_CAP]% with the trait. An appraisal uses the appraiser’s skills. The table uses the skills of the person doing the work."),
				list("What remains after extraction?", "The item loses all properties and distortions either way. An intact core keeps its original values without workshop bonuses. A broken core yields one or two shards. Reusing a recovered core requires one shard, consumed only on success."),
			),
		),
		"fusion" = list(
			"ru" = list("Слияние и стабилизация",
				list("Как повысить редкость ядра?", "Возьмите два ядра одинаковой редкости. Нажмите ПКМ ядром по разожжённой легендарной кузне. Слияние занимает 6 секунд. Необходимая ковка равна рангу нового ядра, умноженному на 10. Два обычных ядра требуют ковки 20, два мифических — 60."),
				list("Какими будут параметры?", "Из средней стабильности вычитается 5, но итог не опускается ниже 10. К большему выхлопу прибавляется 12, вплоть до 100. Если хотя бы одно ядро было извлечено, при зачаровании потребуется осколок."),
				list("Как стабилизировать ядро?", "При инженерии [ARTIFACT_STABILIZE_SKILL] нажмите ПКМ свободным ядром по верстаку и выберите стабилизацию. Она расходует слиток серебра или осколок, повышает стабильность и снижает выхлоп. Команда «Разбить ядро» уничтожает его и даёт один осколок."),
			),
			"en" = list("Fusion and Stabilization",
				list("How is rarity increased?", "Take two cores of equal rarity and right-click a lit legendary forge with one of them. Fusion takes 6 seconds. Required Blacksmithing equals the new rank multiplied by 10. Two common cores require 20, two mythic cores require 60."),
				list("How are the new values calculated?", "Subtract 5 from the average stability, down to a minimum of 10. Add 12 to the higher exhaust, up to a maximum of 100. If either core was recovered, the result still requires a shard for infusion."),
				list("How is a core stabilized?", "With [ARTIFACT_STABILIZE_SKILL] Engineering, right-click the table with a loose core and select Stabilize. This consumes one silver ingot or shard, raises stability and reduces exhaust. Shatter Core destroys the core and yields one shard."),
			),
		),
		"maintenance" = list(
			"ru" = list("Заряды и искажения",
				list("Как восстановить заряды?", "При инженерии [ARTIFACT_EXTRACT_SKILL] нажмите ПКМ артефактом по верстаку изобретателя. Если часть зарядов потрачена, выберите «Подзарядить». Слиток серебра, осколок или обычный самоцвет полностью восстановит запасы всех свойств."),
				list("Сколько длится перезарядка?", "Для обычного артефакта срок составляет от [ARTIFACT_MIN_ACTIVATION_SECONDS] до [artifact_cooldown_ceiling(ARTIFACT_RARITY_COMMON)] секунд. Для легендарного верхняя граница составляет [artifact_cooldown_ceiling(ARTIFACT_RARITY_LEGENDARY)] секунд. Долгое ношение сокращает срок, а ношение более трёх артефактов увеличивает его."),
				list("Как снять искажение?", "Положите у верстака слиток серебра и один осколок либо самоцвет. Выберите «Снять искажение». Через 6 секунд исчезнет одно случайное искажение. Выхлоп увеличится на 18 пунктов, с умением «Очки инженера» — на 13."),
			),
			"en" = list("Charges and Distortions",
				list("How are charges restored?", "With [ARTIFACT_EXTRACT_SKILL] Engineering, right-click the artificer table with the artifact. If any charges are spent, select Recharge. One silver ingot, a shard or an ordinary gem restores all charge pools."),
				list("How long is the cooldown?", "A common artifact takes [ARTIFACT_MIN_ACTIVATION_SECONDS] to [artifact_cooldown_ceiling(ARTIFACT_RARITY_COMMON)] seconds. The legendary upper limit is [artifact_cooldown_ceiling(ARTIFACT_RARITY_LEGENDARY)] seconds. Attunement shortens the delay. Wearing more than three artifacts increases it."),
				list("How is a distortion purged?", "Place a silver ingot and either a shard or a gem beside the table. Select Purge Distortion. After 6 seconds one random distortion is removed. Exhaust rises by 18 points, or 13 with Engineering Goggles."),
			),
		),
	)
	return list("initialLanguage" = initial_language, "chapters" = chapters)
