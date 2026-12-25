//LEWD WINE
/datum/reagent/consumable/ethanol/beer/emberwine
	name = "Emberwine"
	boozepwr = 10
	taste_description = "searing sweetness"
	taste_mult = 0.5
	quality = DRINK_VERYGOOD
	metabolization_rate = 0.02 * REAGENTS_METABOLISM
	overdose_threshold = 16
	addiction_threshold = 24
	var/addiction_permanent = TRUE
	color = "#721a46"

/datum/reagent/consumable/ethanol/beer/emberwine/on_mob_metabolize(mob/living/carbon/human/C)
	.=..()
	if(!HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 5)

/datum/reagent/consumable/ethanol/beer/emberwine/on_mob_end_metabolize(mob/living/carbon/human/C)
	.=..()
	if(!HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, -5)

/datum/reagent/consumable/ethanol/beer/emberwine/on_mob_life(mob/living/carbon/human/C)
	// Lust-fed beings feel only the wine.
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return ..()
	var/high_message = pick(
		"Your stomach feels hot.",
		"Your skin feels prickly to the touch.",
		"Your loins throb involuntarily.",
		"Your heart beats irregularly.",
		"You feel cold sweat running down your neck.",)

	switch(current_cycle)
		if(0 to 19)
			current_cycle++
			return

		if(20)
			to_chat(C, "<span class='aphrodisiac'>You feel a warm glow spreading through your stomach.</span>")
			C.playsound_local(C,'modular_rmh/sound/effects/heartbeat.ogg',100)

		if(21 to 25)
			SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 5)

		if(26 to INFINITY)
			C.apply_status_effect(/datum/status_effect/debuff/emberwine)

			if(prob(8))
				if(C.silent || !C.can_speak())
					C.emote("sexmoangag", forced = TRUE)
				else
					C.emote("sexmoanlight", forced = TRUE)

				to_chat(C, "<span class='love_high'>[high_message]</span>")

				if(istype(C.wear_armor, /obj/item/clothing))
					var/obj/item/clothing/CL = C.wear_armor

					switch(CL.armor_class)
						if(AC_HEAVY)
							C.Immobilize(30)
							C.set_eye_blur(5)
							to_chat(C, "<span class='warning'>Your armor chaffs uncomfortably against your skin and makes it difficult to breathe.</span>")

						if(AC_MEDIUM)
							C.Immobilize(15)
							C.set_eye_blur(2)
							to_chat(C, "<span class='warning'>Your armor chaffs uncomfortably against your skin.</span>")

	return ..()

/datum/reagent/consumable/ethanol/beer/emberwine/overdose_start(mob/living/carbon/human/C)
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return
	if(current_cycle < 20)
		current_cycle = 20
		to_chat(C, "<span class='aphrodisiac'>You feel a warm glow spreading through your stomach.</span>")
		sleep(10)

	to_chat(C, "<span class='aphrodisiac'>The glow in your stomach spreads, rushing to your head and warming your face.</span>")
	metabolization_rate = 0.1 * REAGENTS_METABOLISM
	SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 10)

	if(C.silent || !C.can_speak())
		C.emote("sexmoangag", forced = TRUE)
	else
		C.emote("sexmoanlight", forced = TRUE)

/datum/reagent/consumable/ethanol/beer/emberwine/overdose_process(mob/living/carbon/human/C)
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return
	if(prob(5))
		if(C.silent || !C.can_speak())
			C.emote("sexmoangag", forced = TRUE)
		else
			C.emote("sexmoanmed", forced = TRUE)

		SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 5)

/datum/reagent/consumable/ethanol/beer/emberwine/addiction_act_stage3(mob/living/carbon/human/C)
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return
	SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 5)

	C.gain_lasting_craving()

	if(prob(20))
		to_chat(C, span_danger("I have an intense craving for Emberwine."))


/datum/reagent/consumable/ethanol/beer/emberwine/addiction_act_stage4(mob/living/carbon/human/C)
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return
	SEND_SIGNAL(C, COMSIG_SEX_SET_AROUSAL, 40)

	if(prob(10))
		to_chat(C, span_boldannounce("The feeling in your loins has subsided to a dull ache. I NEED TO scratch the itch..."))

//APHRODISIAC
/datum/reagent/consumable/aphrodisiac
	name = "Aphrodisiac"
	taste_description = "sweetness"
	description = "A powerful aphrodisiac that causes high sexual desire."
	reagent_state = LIQUID
	color = "#FF00B4"
	metabolization_rate = 0.02 * REAGENTS_METABOLISM
	overdose_threshold = 10

/datum/reagent/consumable/aphrodisiac/on_mob_metabolize(mob/living/carbon/human/C)
	.=..()
	if(!HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 10)

/datum/reagent/consumable/aphrodisiac/on_mob_end_metabolize(mob/living/carbon/human/C)
	.=..()
	if(!HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, -10)
	C.set_lewd_haze(FULLSCREEN_HAZE_APHRODISIAC, /atom/movable/screen/fullscreen/lewd/haze_violet, FALSE)

/datum/reagent/consumable/aphrodisiac/on_mob_delete(mob/living/L)
	L.set_lewd_haze(FULLSCREEN_HAZE_APHRODISIAC, /atom/movable/screen/fullscreen/lewd/haze_violet, FALSE)
	return ..()

/datum/reagent/consumable/aphrodisiac/on_mob_life(mob/living/carbon/human/C)
	// Lust-fed beings shrug off mortal aphrodisiacs.
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return ..()
	var/high_message = pick(
	"A dull heat coils low in your abdomen.",
	"Your skin feels strangely sensitive, like every brush lingers.",
	"Your breath catches for no clear reason.",
	"A slow pulse beats somewhere it shouldn't.",
	"You feel uncomfortably aware of your own body.",
	"Warmth pools beneath your ribs, spreading lazily.",
	"A shiver crawls up your spine despite the heat.",
	"Your muscles tense, then relax against your will.",
	"Your heartbeat feels louder than it should.",
	"A faint flush creeps across your skin.")

	switch(current_cycle)
		if(0 to 19)
			current_cycle++
			return

		if(20)
			to_chat(C, "<span class='aphrodisiac'>Something warm unfurls within you.</span>")
			C.playsound_local(C,'modular_rmh/sound/effects/heartbeat.ogg',100)

		if(21 to 25)
			SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 10)

		if(26 to INFINITY)
			C.apply_status_effect(/datum/status_effect/debuff/aphrodisiac)

			if(prob(8))
				if(C.silent || !C.can_speak())
					C.emote("sexmoangag", forced = TRUE)
				else
					C.emote("sexmoanlight", forced = TRUE)

				to_chat(C, "<span class='love_high'>[high_message]</span>")

				if(istype(C.wear_armor, /obj/item/clothing))
					var/obj/item/clothing/CL = C.wear_armor

					switch(CL.armor_class)
						if(AC_HEAVY)
							C.Immobilize(30)
							C.set_eye_blur(5)
							to_chat(C, "<span class='warning'>Your armor presses tight, every movement suddenly suffocating.</span>")

						if(AC_MEDIUM)
							C.Immobilize(15)
							C.set_eye_blur(2)
							to_chat(C, "<span class='warning'>Your armor rubs uncomfortably against your sensitized skin.</span>")

	return ..()

/datum/reagent/consumable/aphrodisiac/overdose_start(mob/living/carbon/human/C)
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return
	C.set_lewd_haze(FULLSCREEN_HAZE_APHRODISIAC, /atom/movable/screen/fullscreen/lewd/haze_violet, TRUE)
	if(current_cycle < 20)
		current_cycle = 20
		to_chat(C, "<span class='aphrodisiac'>A wave of heat crashes over you, making it hard to focus.</span>")
		sleep(10)

	to_chat(C, "<span class='aphrodisiac'>Your focus drifts for a heartbeat too long.</span>")
	metabolization_rate = 0.1 * REAGENTS_METABOLISM
	SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 15)

	if(C.silent || !C.can_speak())
		C.emote("sexmoangag", forced = TRUE)
	else
		C.emote("sexmoanlight", forced = TRUE)

/datum/reagent/consumable/aphrodisiac/overdose_process(mob/living/carbon/human/C)
	if(HAS_TRAIT(C, TRAIT_LUSTFUL_STAMINA))
		return
	C.set_lewd_haze(FULLSCREEN_HAZE_APHRODISIAC, /atom/movable/screen/fullscreen/lewd/haze_violet, TRUE)
	if(prob(5))
		if(C.silent || !C.can_speak())
			C.emote("sexmoangag", forced = TRUE)
		else
			C.emote("sexmoanmed", forced = TRUE)

		SEND_SIGNAL(C, COMSIG_SEX_ADJUST_AROUSAL, 10)

	C.gain_lasting_craving()

/datum/alch_cauldron_recipe/aphrodisiac
	recipe_name = "Aphrodisiac"
	smells_like = "sweetness"
	output_reagents = list(/datum/reagent/consumable/aphrodisiac = 20)
	required_essences = list(
		/datum/thaumaturgical_essence/life = 2,
		/datum/thaumaturgical_essence/chaos = 2,
		/datum/thaumaturgical_essence/energia = 1,)

/obj/item/reagent_containers/glass/bottle/vial/aphrodisiac
	name = "pink cordial"
	desc = "An unmarked vial of sticky pink liquid that smells of sugar and roses. A sweet cordial, by the look of it."
	fancy = TRUE
	list_reagents = list(/datum/reagent/consumable/aphrodisiac = 25)
	disguised_reagent = /datum/reagent/consumable/aphrodisiac
	true_name = "strong aphrodisiac (one sip only)"
	true_desc = "My alchemy knows this brew: a strong aphrodisiac. One sip stirs a slow, lasting heat. A second sip on top of it is an overdose: the mind clouds, and a lovefiend's craving takes root that never leaves."

// ---- Disguised brews ----

/obj/item/reagent_containers/glass/bottle
	/// Reagent that marks this bottle as a disguised brew; trained alchemists see the true label while it is inside.
	var/datum/reagent/disguised_reagent
	/// Name a trained alchemist sees.
	var/true_name
	/// Description a trained alchemist sees.
	var/true_desc

/// Whether this viewer has the alchemy training to see through a disguised brew.
/proc/sees_through_disguised_brew(mob/user)
	if(!isliving(user))
		return FALSE
	return user.get_skill_level(/datum/attribute/skill/craft/alchemy) >= SKILL_RANK_JOURNEYMAN

/// Whether this viewer sees the true label: the brew is still inside, unrelabelled, and they know alchemy.
/obj/item/reagent_containers/glass/bottle/proc/shows_true_label(mob/user)
	if(!disguised_reagent || labelled || !reagents?.has_reagent(disguised_reagent))
		return FALSE
	return sees_through_disguised_brew(user)

/obj/item/reagent_containers/glass/bottle/get_examine_name(mob/user, use_article = TRUE)
	if(!shows_true_label(user))
		return ..()
	return use_article ? "\a <b>[true_name]</b>" : "<b>[true_name]</b>"

/obj/item/reagent_containers/glass/bottle/get_examine_desc(mob/user)
	if(!shows_true_label(user))
		return ..()
	return true_desc

/obj/item/reagent_containers/glass/bottle/get_over_text_content(mob/user)
	if(!shows_true_label(user))
		return ..()
	return true_name

/datum/reagent/consumable/lactation_inducer
	name = "Lactation Inducer"
	taste_description = "warm cream"
	description = "A mild reagent that encourages milk production while present in the body."
	reagent_state = LIQUID
	color = "#fff3d6"
	metabolization_rate = 0.04 * REAGENTS_METABOLISM

/datum/reagent/consumable/lactation_inducer/on_mob_life(mob/living/carbon/human/C)
	. = ..()
	if(!ishuman(C))
		return
	if(C.get_erp_pref(/datum/erp_preference/boolean/allow_forced_lactation))
		C.add_fluid_modifier(/datum/fluid_modifier/induced_lactation, FLUID_SOURCE_LACTATION_INDUCER)
	else
		C.remove_fluid_modifier(/datum/fluid_modifier/induced_lactation, FLUID_SOURCE_LACTATION_INDUCER)

/datum/reagent/consumable/lactation_inducer/on_mob_end_metabolize(mob/living/C)
	. = ..()
	C.remove_fluid_modifier(/datum/fluid_modifier/induced_lactation, FLUID_SOURCE_LACTATION_INDUCER)

/datum/supply_pack/narcotics/aphrodisiac
	name = "Aphrodisiac"
	cost = 25
	contains = /obj/item/reagent_containers/glass/bottle/vial/aphrodisiac

//Sleeping potion
/datum/reagent/sleep_potion
	name = "Sleep Potion"
	description = "A powerful sedative."
	taste_description = "bitterness"
	reagent_state = LIQUID
	color = "#000067"

/datum/reagent/sleep_potion/on_mob_life(mob/living/carbon/human/C, efficiency)
	. = ..()
	switch(current_cycle)
		if(1 to 6)
			return

		if(7)
			to_chat(C, span_warning("You feel overwhelmingly sleepy."))
			C.apply_status_effect(/datum/status_effect/debuff/sleepytime)
			C.emote("yawn", forced = TRUE)
			return

		if(8 to 16)
			C.set_eye_blur(10)

			if(prob(10 * efficiency))
				C.emote("yawn", forced = TRUE)

			return

		if(17)
			to_chat(C, span_notice("Your eyes finally close as sleep takes you."))
			C.Sleeping(600)
			return

		if(18 to INFINITY)
			return

/datum/alch_cauldron_recipe/sleep_potion
	recipe_name = "Sleep Potion"
	smells_like = "bitterness"
	output_reagents = list(/datum/reagent/sleep_potion = 20)
	required_essences = list(
		/datum/thaumaturgical_essence/void = 4,
		/datum/thaumaturgical_essence/water = 3,
		/datum/thaumaturgical_essence/frost = 2,)

/obj/item/reagent_containers/glass/bottle/vial/sleep_potion
	name = "Sleep Potion"
	desc = "A vial of deep blue draught with a bitter smell that makes you drowsy. The label shows a closed eye and warns: soon after one sip, the drinker grows heavy-eyed and falls asleep for about a minute. Drink it only where you are safe."
	fancy = TRUE
	list_reagents = list(/datum/reagent/sleep_potion = 25)

/datum/supply_pack/narcotics/sleep_potion
	name = "Sleep Potion"
	cost = 15
	contains = /obj/item/reagent_containers/glass/bottle/vial/sleep_potion


//Destroy clothes potion

/datum/reagent/destroy_clothes
	name = "Destroy Clothes Potion"
	description = "A corrosive alchemical liquid that dissolves unprotected clothing without harming the wearer."
	taste_description = "burning bitterness"
	reagent_state = LIQUID
	color = "#6a00ffc6"

/datum/reagent/destroy_clothes/on_mob_life(mob/living/carbon/human/C, efficiency)
	. = ..()
	if(!C)
		return

	if(C.underwear)
		var/obj/item/clothing/undies/U = C.underwear
		C.dropItemToGround(U)
		qdel(U)
		C.visible_message(
			span_danger("[C]'s underwear dissolves away!"),
			span_danger("Your underwear suddenly dissolves!")
		)
		playsound(src, 'modular_rmh/sound/effects/dissolve.ogg', 100)

/datum/reagent/destroy_clothes/reaction_mob(mob/living/M, method = TOUCH, reac_volume)
	if(!ishuman(M))
		return
	if(method != TOUCH)
		return

	var/mob/living/carbon/human/H = M

	var/list/clothes = list(
		H.shoes,
		H.gloves,
		H.wear_mask,
		H.mouth,
		H.cloak,
		H.wear_armor,
		H.wear_pants,
		H.wear_shirt,
		H.wear_wrists,
		H.belt,
		H.head
	)

	for(var/obj/item/clothing/C in clothes)
		if(!C)
			continue

		var/armor_class = 0
		if(istype(C, /obj/item/clothing) && C.armor_class)
			armor_class = C.armor_class

		switch(armor_class)
			if(AC_HEAVY)
				continue
			if(AC_MEDIUM)
				C.take_damage(damage_amount = C.max_integrity * 0.5, sound_effect = FALSE)
				continue
			else
				H.dropItemToGround(C)
				qdel(C)

	if(H.underwear)
		var/obj/item/clothing/undies/U = H.underwear
		H.dropItemToGround(U)
		qdel(U)
		H.visible_message(
			span_danger("[H]'s underwear dissolves away!"),
			span_danger("Your underwear suddenly dissolves!")
		)

	H.visible_message(
		span_danger("[H]'s clothing dissolves!"),
		span_danger("Your clothing dissolves!")
	)
	playsound(src, 'modular_rmh/sound/effects/dissolve.ogg', 100)

/datum/reagent/destroy_clothes/reaction_obj(obj/O, reac_volume)
	if(!istype(O, /obj/item/clothing))
		return

	var/obj/item/clothing/C = O
	var/armor_class = 0
	if(istype(C, /obj/item/clothing) && C.armor_class)
		armor_class = C.armor_class

	switch(armor_class)
		if(AC_HEAVY)
			return
		if(AC_MEDIUM)
			C.take_damage(damage_amount = C.max_integrity * 0.5, sound_effect = FALSE)
			return
		else
			C.visible_message(span_danger("[C.name] sizzles and dissolves!"))
			qdel(C)
	playsound(src, 'modular_rmh/sound/effects/dissolve.ogg', 100)

/obj/item/reagent_containers/glass/bottle/vial/destroy_clothes
	name = "Destroy Clothes Potion"
	desc = "A vial of violet liquid that eats away at cloth and leather. The label warns: splashed on a person, it dissolves every garment short of medium armour, belts included, and half-ruins medium armour; heavy armour holds. Swallowed, it dissolves their underwear. It does not burn skin, but what it dissolves is gone for good."
	fancy = TRUE
	list_reagents = list(/datum/reagent/destroy_clothes = 10)

/datum/supply_pack/narcotics/destroy_clothes
	name = "Destroy Clothes Potion"
	cost = 150
	contains = /obj/item/reagent_containers/glass/bottle/vial/destroy_clothes

/datum/alch_cauldron_recipe/destroy_clothes
	recipe_name = "Destroy Clothes Potion"
	smells_like = "bitterness"
	output_reagents = list(/datum/reagent/destroy_clothes = 10)
	required_essences = list(
	/datum/thaumaturgical_essence/fire = 6,
		/datum/thaumaturgical_essence/chaos = 4,
		/datum/thaumaturgical_essence/crystal = 2,)

//Paralyze Potion
/datum/reagent/paralyze_potion
	name = "Paralyze Potion"
	description = "A viscous liquid that temporarily immobilizes a target."
	taste_description = "thick and metallic"
	reagent_state = LIQUID
	color = "#B0B0B0CC"

/datum/reagent/paralyze_potion/on_mob_life(mob/living/carbon/human/C, efficiency)
	. = ..()
	switch(current_cycle)
		if(1 to 5)
			return

		if(6)
			to_chat(C, span_warning("Your muscles begin to stiffen!"))
			return

		if(7 to 11)
			if(prob(30 * efficiency))
				C.emote("tremble", forced = TRUE)
			return

		if(12)
			var/paralyze_duration = pick(600, 900)
			C.Paralyze(paralyze_duration)
			to_chat(C, span_warning("You are completely paralyzed!"))
			return

		if(13 to INFINITY)
			return

/obj/item/reagent_containers/glass/bottle/vial/paralyze_potion
	name = "Paralyze Potion"
	desc = "A vial of thick, metallic grey liquid. The label shows a stiff, fallen figure and warns: some twenty breaths after one sip, the drinker's muscles stiffen; soon after, they cannot move at all for a minute or more."
	fancy = TRUE
	list_reagents = list(/datum/reagent/paralyze_potion = 10)

/datum/supply_pack/narcotics/paralyze_potion
	name = "Paralyze Potion"
	cost = 150
	contains = /obj/item/reagent_containers/glass/bottle/vial/paralyze_potion

/datum/alch_cauldron_recipe/paralyze_potion
	recipe_name = "Paralyze Potion"
	smells_like = "metallic"
	output_reagents = list(/datum/reagent/paralyze_potion = 10)
	required_essences = list(
	/datum/thaumaturgical_essence/order = 4,
		/datum/thaumaturgical_essence/frost = 3,
		/datum/thaumaturgical_essence/void = 2,)

//anti preg alchemy recipe

/datum/alch_cauldron_recipe/anti_preg_potion
	recipe_name = "Pregnancy Removal Potion"
	smells_like = "disgusting"
	output_reagents = list(/datum/reagent/medicine/antipregnancy = 18)
	required_essences = list(
		/datum/thaumaturgical_essence/poison = 3,
		/datum/thaumaturgical_essence/cycle = 2
	)

/datum/supply_pack/medicine/antipregpot
	name = "Pregnancy Removal Potion"
	cost = 30
	contains = list(
					/obj/item/reagent_containers/glass/bottle/antipregnancy,
					/obj/item/reagent_containers/glass/bottle/antipregnancy,
					/obj/item/reagent_containers/glass/bottle/antipregnancy,
				)

/obj/item/reagent_containers/glass/bottle/antipregnancy
	name = "Pregnancy Removal Potion"
	desc = "A bottle of murky, foul-smelling draught. The label shows a cradle struck through and reads: a few sips end a pregnancy, with nausea while it works. More than one bottle at once poisons the drinker."
	fancy = TRUE
	list_reagents = list(/datum/reagent/medicine/antipregnancy = 45)

/datum/reagent/medicine/antipregnancy
	name = "Pregnancy Removal Potion"
	description = "Ends a pregnancy, with nausea while it works."
	reagent_state = LIQUID
	taste_description = "worries"
	overdose_threshold = 60
	metabolization_rate = REAGENTS_METABOLISM
	alpha = 200

/datum/reagent/medicine/antipregnancy/on_mob_life(mob/living/carbon/M)
	for(var/obj/item/organ/genitals/filling_organ/forgan in M.internal_organs)
		if(forgan.pregnant)
			to_chat(M, "I feel something shift within my [pick(forgan.altnames)]... I am no longer pregnant.")
			forgan.clear_conventional_pregnancy()
	if(end_gnoll_ritual_pregnancy(M))
		to_chat(M, span_notice("Gorellik's renewal loosens and fades from within me."))
	M.add_nausea(1)
	..()
	. = 1

/datum/reagent/medicine/antipregnancy/overdose_process(mob/living/carbon/M)
	M.add_nausea(9)
	M.adjustToxLoss(3, 0)
