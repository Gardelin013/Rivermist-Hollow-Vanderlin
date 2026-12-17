// The elemental, infernal, fae and abyssal families. Variants of these and of the older families live in horny_profile_variants.dm.

/// Living vines a dryad or sylph winds round its prey's wrists.
/obj/item/rope/spider_silk/fae_vine
	name = "living vine"
	desc = "A green, supple vine still putting out tendrils. It knots itself tighter when pulled."
	breakouttime = 10 SECONDS
	slipouttime = 30 SECONDS
	color = "#5f8f3a"

// --- Elementals ----------------------------------------------------------------------------------

/// Earthen elementals: slow, nearly numb to pain, and impossible to shake once they have hold.
/datum/horny_family_profile/elementals
	family_flag = HORNY_MOB_TYPE_ELEMENTALS
	pain_factor = 0.2
	hurt_limit = 0.8
	flee_limit = 0.9
	break_off = HORNY_BREAK_OFF_ENRAGE
	notice_time = 2.5 SECONDS
	strip_damage_chance = 70
	strip_damage_ratio = 0.3
	restraint_type = null
	seize_move = HORNY_MOVE_HOIST
	bear_down_bonus = 25
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/strip,
		/datum/horny_prep_step/entomb,
	)

/datum/horny_family_profile/elementals/get_notice_message(mob/living/hunter, mob/living/target)
	return "Gravel trickles from [hunter] as it turns, slow as a landslide, toward [target]."

/datum/horny_family_profile/elementals/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] closes its stone grip on [target] and does not let go!"

/datum/horny_family_profile/elementals/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] grinds in place, dust pouring from its joints!"

/datum/horny_family_profile/elementals/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] settles like a cooling rockfall and leaves [target] be for now." : "[hunter] lets out a low, rumbling groan."

/datum/horny_family_profile/elementals/get_flinch_message(mob/living/hunter, atom/source)
	return "Chips fly from [hunter], and it grinds forward faster!"

/datum/horny_family_profile/elementals/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] rumbles and comes on harder!"

/datum/horny_family_profile/elementals/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] sinks to the ground with a long grinding sigh, its stone gone warm."

/datum/horny_family_profile/elementals/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] lifts [target] like a stone and drops [target.p_them()] flat!"

/datum/horny_family_profile/elementals/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s stone fingers close on air as [target] twists away!"

/datum/horny_family_profile/elementals/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] stamps, and the ground rumbles in answer."

/datum/horny_family_profile/elementals/get_pack_call_hear_message(mob/living/hunter)
	return "I feel the ground rumble underfoot."

/datum/horny_family_profile/elementals/get_act_words(mob/living/user, mob/living/target)
	return list(
		"part" = "stone cock",
		"article" = "its",
		"their" = "its",
		"them" = "it",
		"body" = "bulk",
		"mount" = "settles its weight and grinds",
		"thrusts" = list("grinds", "presses", "drives"),
		"tied" = list("room" = "grinds its swollen stone knot deeper into", "me" = "grinds its swollen stone knot deeper into me"),
		"hold" = "pins [target] under its stone weight",
		"body_tails" = list(
			list("id" = "weight", "room" = ", its weight pressing [target] into the dirt", "me" = ", its weight pressing me into the dirt"),
			list("id" = "grit", "room" = ", grit scraping [target]'s skin", "me" = ", grit scraping my skin"),
		),
		"spill" = "shudders like a rockslide and goes still",
		"spill_room" = "spilling warm, mineral-thick seed",
		"spill_me" = "warm, gritty seed spills",
		"hear" = "grinding stone",
		"hear_acts" = list(
			"vaginal" = "a sharp gasp and grinding stone",
			"anal" = "a strangled grunt and grinding stone",
			"throat" = "choking and a low rumble",
			"ride" = "a low moan and grinding stone",
			"facesitting" = "muffled sounds and a rumble",
			"handjob" = "stone rasping on skin",
			"jerk_over" = "a rumble and quick, rasping strokes",
			"body_rub" = "stone dragging on skin",
		),
	)

// --- Infernals -----------------------------------------------------------------------------------

/// How much a fiend's heat stirs its target on the tell.
#define HORNY_INFERNAL_HEAT 20

/// Fiends and their kin: brimstone, temper and a heat that gets under the target's skin before they touch.
/datum/horny_family_profile/infernals
	family_flag = HORNY_MOB_TYPE_INFERNALS
	has_hands = FALSE
	pain_factor = 0.6
	hurt_limit = 0.6
	break_off = HORNY_BREAK_OFF_ENRAGE
	strip_damage_chance = 50
	strip_damage_ratio = 0.2
	restraint_type = null
	seize_move = HORNY_MOVE_POUNCE
	bear_down_bonus = 20
	pounces = TRUE

/// The heat rolls off the hunter and stirs the target before it closes in.
/datum/horny_family_profile/infernals/on_notice(datum/ai_controller/controller, mob/living/hunter, mob/living/target)
	SEND_SIGNAL(target, COMSIG_SEX_ADJUST_AROUSAL, HORNY_INFERNAL_HEAT)
	to_chat(target, span_love("A wave of heat rolls off [hunter], and it settles low in my belly."))

/datum/horny_family_profile/infernals/get_notice_message(mob/living/hunter, mob/living/target)
	return "The air around [hunter] shimmers with heat as it turns toward [target]."

/datum/horny_family_profile/infernals/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] down, its hide hot as a forge!"

/datum/horny_family_profile/infernals/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] snarls, sparks spitting from its maw!"

/datum/horny_family_profile/infernals/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] cools to a dull glow and leaves [target] smoking for now." : "[hunter] exhales a gust of sulphur, satisfied."

/datum/horny_family_profile/infernals/get_flinch_message(mob/living/hunter, atom/source)
	return "Flames lick up [hunter]'s hide as it charges!"

/datum/horny_family_profile/infernals/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] roars, flames boiling off it, and comes on harder!"

/datum/horny_family_profile/infernals/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] slumps with a hiss of steam, its heat guttering, open to [target]."

/datum/horny_family_profile/infernals/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] leaps at [target] trailing smoke!"

/datum/horny_family_profile/infernals/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams into [target] and bears [target.p_them()] down in a gust of heat!"

/datum/horny_family_profile/infernals/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges, and [target] stumbles clear of the heat!"

/datum/horny_family_profile/infernals/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a crackling howl."

/datum/horny_family_profile/infernals/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a crackling howl, like fire given a voice."

/datum/horny_family_profile/infernals/get_act_words(mob/living/user, mob/living/target)
	return list(
		"part" = "burning cock",
		"article" = "its",
		"their" = "its",
		"them" = "it",
		"body" = "haunches",
		"mount" = "mounts and drives",
		"thrusts" = list("drives", "ruts", "pounds"),
		"tied" = list("room" = "grinds its swollen, searing knot deeper into", "me" = "grinds its swollen, searing knot deeper into me"),
		"hold" = "pins [target] under its hot hide",
		"body_tails" = list(
			list("id" = "heat", "room" = ", heat rolling off it onto [target]'s skin", "me" = ", heat rolling off it onto my skin"),
			list("id" = "sulphur", "room" = ", sulphur on its breath at [target]'s neck", "me" = ", sulphur on its breath at my neck"),
		),
		"spill" = "snarls and slams in to the root",
		"spill_room" = "pumping scalding seed",
		"spill_me" = "scalding seed pumps",
		"hear" = "crackling snarls",
		"hear_acts" = list(
			"vaginal" = "a sharp cry and crackling snarls",
			"anal" = "a strangled grunt and a snarl",
			"throat" = "choking and a hiss of steam",
			"ride" = "a low moan and crackling heat",
			"facesitting" = "muffled sounds and a hiss",
			"handjob" = "hot hide sliding on skin",
			"jerk_over" = "a snarl and quick, wet strokes",
			"body_rub" = "hot hide dragging on skin",
		),
	)

#undef HORNY_INFERNAL_HEAT

// --- Fae -----------------------------------------------------------------------------------------

/// Fae lure rather than chase: a beckoning call pulls the target closer, vines wrap them, and a hurt fae fades away.
/datum/horny_family_profile/fae
	family_flag = HORNY_MOB_TYPE_FAE
	breast_squeeze = TRUE
	breast_suck = TRUE
	pain_factor = 1.2
	hurt_limit = 0.4
	break_off = HORNY_BREAK_OFF_SINK
	strip_damage_chance = 10
	strip_damage_ratio = 0.05
	extra_strip_chance = 50
	restraint_type = /obj/item/rope/spider_silk/fae_vine
	seize_move = HORNY_MOVE_COIL
	squeeze_fatigue = 4
	lashes = TRUE

/datum/horny_family_profile/fae/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] tilts [hunter.p_their()] head at [target] and smiles, sweet as honey and twice as sticky."

/datum/horny_family_profile/fae/get_hold_message(mob/living/hunter, mob/living/target)
	return "Vines curl up out of the ground around [hunter] and wind [target] fast!"

/datum/horny_family_profile/fae/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] pouts, and the leaves around [hunter.p_them()] wilt!"

/datum/horny_family_profile/fae/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] laughs like a brook and lets [target] go, for now." : "[hunter] hums a pleased, wordless tune."

/datum/horny_family_profile/fae/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] gasps, offended, and darts forward!"

/datum/horny_family_profile/fae/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] flickers like a reflection on water and fades back among the leaves."

/datum/horny_family_profile/fae/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] sinks into the grass, flushed and dazed, every vine around [hunter.p_them()] gone limp."

/datum/horny_family_profile/fae/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "Roots snare [target]'s ankles and [hunter] tips [target.p_them()] over into the grass!"

/datum/horny_family_profile/fae/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "Roots grope at [target]'s ankles, but [target] tears free!"

/datum/horny_family_profile/fae/get_lash_message(mob/living/hunter, mob/living/target)
	return "[hunter] crooks a finger and sings a lilting note, and [target]'s feet carry [target.p_them()] a step closer!"

/datum/horny_family_profile/fae/get_lash_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] sings a lilting note at [target], who shakes it off!"

/datum/horny_family_profile/fae/get_squeeze_message(mob/living/hunter, mob/living/target, to_target = FALSE)
	if(to_target)
		return "The vines tighten round me, soft and relentless."
	return "The vines tighten round [target], soft and relentless."

/datum/horny_family_profile/fae/get_bind_lines(mob/living/hunter, mob/living/target)
	return list(
		"start" = "[hunter] coaxes a vine round [target]'s wrists!",
		"start_target" = "[hunter] coaxes a vine round my wrists!",
		"start_hear" = "I hear leaves rustling.",
		"done" = "The vine knots itself round [target]'s wrists!",
		"done_target" = "The vine knots itself round my wrists!",
		"done_hear" = "I hear a vine creak tight.",
	)

/datum/horny_family_profile/fae/get_act_words(mob/living/user, mob/living/target)
	var/their = user.p_their()
	return list(
		"part" = "cock",
		"article" = their,
		"their" = their,
		"them" = user.p_them(),
		"body" = "hips",
		"mount" = "slides on top and eases",
		"thrusts" = list("rocks", "sways", "fucks"),
		"tied" = list("room" = "grinds [their] swollen knot deeper into", "me" = "grinds [their] swollen knot deeper into me"),
		"hold" = "lets the vines hold [target] open",
		"body_tails" = list(
			list("id" = "vines", "room" = ", vines winding round [target]'s thighs", "me" = ", vines winding round my thighs"),
			list("id" = "petals", "room" = ", petals drifting down onto [target]'s skin", "me" = ", petals drifting down onto my skin"),
		),
		"spill" = "laughs breathlessly and presses deep",
		"spill_room" = "spilling sweet seed",
		"spill_me" = "sweet warmth spills",
		"hear" = "rustling leaves and soft laughter",
		"hear_acts" = list(
			"vaginal" = "a sharp gasp and soft laughter",
			"anal" = "a strangled moan and rustling leaves",
			"throat" = "choking and a lilting hum",
			"ride" = "a low moan and soft laughter",
			"facesitting" = "muffled sounds and a giggle",
			"handjob" = "skin sliding on skin and a hum",
			"jerk_over" = "quick, wet strokes and a giggle",
			"body_rub" = "leaves and skin dragging on skin",
		),
	)

// --- Abyssal -------------------------------------------------------------------------------------

/// Deep ones and what swims with them: webbed hands, croaking calls, and a pull toward the water.
/datum/horny_family_profile/abyssal
	family_flag = HORNY_MOB_TYPE_ABYSSAL
	breast_squeeze = TRUE
	breast_suck = TRUE
	pain_factor = 0.8
	hurt_limit = 0.5
	break_off = HORNY_BREAK_OFF_SUBDUE
	restraint_type = null
	seize_move = HORNY_MOVE_HOIST
	bear_down_bonus = 15
	pack_call = TRUE
	pack_cap = 4
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/drag_to_water,
		/datum/horny_prep_step/strip,
	)

/datum/horny_family_profile/abyssal/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s bulging eyes fix on [target], and its throat sac swells."

/datum/horny_family_profile/abyssal/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] wraps webbed hands round [target] and holds on, slick and cold!"

/datum/horny_family_profile/abyssal/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] croaks angrily and slaps the ground!"

/datum/horny_family_profile/abyssal/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] gurgles, sated, and leaves [target] dripping for now." : "[hunter] lets out a deep, contented croak."

/datum/horny_family_profile/abyssal/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] croaks in pain and lurches forward!"

/datum/horny_family_profile/abyssal/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] hisses and goes for [target]'s arms instead!"

/datum/horny_family_profile/abyssal/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] flops onto its back, gills fluttering, open to [target]."

/datum/horny_family_profile/abyssal/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] heaves [target] up by the waist and slaps [target.p_them()] down on the wet ground!"

/datum/horny_family_profile/abyssal/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s slick hands slide off [target]!"

/datum/horny_family_profile/abyssal/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a deep, bubbling croak that carries far."

/datum/horny_family_profile/abyssal/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a deep, bubbling croak, and others answer it."

/datum/horny_family_profile/abyssal/get_act_words(mob/living/user, mob/living/target)
	return list(
		"part" = "slick cock",
		"article" = "its",
		"their" = "its",
		"them" = "it",
		"body" = "hips",
		"mount" = "flops on top and drives",
		"thrusts" = list("pumps", "slaps", "fucks"),
		"tied" = list("room" = "grinds its swollen knot deeper into", "me" = "grinds its swollen knot deeper into me"),
		"hold" = "holds [target] down with webbed hands",
		"body_tails" = list(
			list("id" = "webbed", "room" = ", webbed fingers clamped on [target]'s hips", "me" = ", webbed fingers clamped on my hips"),
			list("id" = "slime", "room" = ", cold slime smearing over [target]'s skin", "me" = ", cold slime smearing over my skin"),
		),
		"spill" = "croaks and shoves in deep",
		"spill_room" = "pumping cold spawn",
		"spill_me" = "cold spawn pumps",
		"hear" = "wet slaps and croaking",
		"hear_acts" = list(
			"vaginal" = "a sharp gasp and wet slaps",
			"anal" = "a strangled grunt and a croak",
			"throat" = "choking and gurgling",
			"ride" = "a low moan and wet slaps",
			"facesitting" = "muffled sounds and gurgling",
			"handjob" = "slick skin sliding on skin",
			"jerk_over" = "a croak and quick, wet strokes",
			"body_rub" = "cold, slick skin dragging on skin",
		),
	)
