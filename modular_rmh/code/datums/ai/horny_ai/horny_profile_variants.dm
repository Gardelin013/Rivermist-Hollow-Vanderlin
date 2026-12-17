// Variants: a mob keeps its family's consent flag but hunts and speaks in its own way.
// A controller picks one through horny_profile_type; a variant inherits whatever it does not override.

// --- Elementals ----------------------------------------------------------------------------------

/// Earthen crawlers: low, quick, many-legged, and never alone for long.
/datum/horny_family_profile/elementals/crawler
	has_hands = FALSE
	hurt_limit = 0.6
	notice_time = HORNY_NOTICE_TIME
	seize_move = HORNY_MOVE_POUNCE
	bear_down_bonus = 15
	pounces = TRUE
	pack_call = TRUE
	pack_cap = 4

/datum/horny_family_profile/elementals/crawler/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] clicks its stone legs together and skitters toward [target]."

/datum/horny_family_profile/elementals/crawler/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] clamps its stone legs round [target] and locks in place!"

/datum/horny_family_profile/elementals/crawler/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] springs at [target] in a spray of gravel!"

/datum/horny_family_profile/elementals/crawler/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] knocks [target]'s legs out and clambers on top!"

/datum/horny_family_profile/elementals/crawler/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] scrabbles at [target]'s legs, but [target] keeps [target.p_their()] footing!"

/datum/horny_family_profile/elementals/crawler/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s legs fold under it with a clatter and it lies there, rumbling faintly."

/datum/horny_family_profile/elementals/crawler/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["mount"] = "clambers on and grinds"
	words["hold"] = "locks its stone legs round [target]"
	words["body_tails"] = list(
		list("id" = "legs", "room" = ", stone legs clamped round [target]", "me" = ", stone legs clamped round me"),
		list("id" = "grit", "room" = ", grit scraping [target]'s skin", "me" = ", grit scraping my skin"),
	)
	return words

// --- Infernals -----------------------------------------------------------------------------------

/// Imps: small, quick, cackling in gangs, and gone the moment it hurts.
/datum/horny_family_profile/infernals/imp
	has_hands = TRUE
	breast_squeeze = TRUE
	breast_suck = TRUE
	pain_factor = 1.2
	hurt_limit = 0.3
	break_off = HORNY_BREAK_OFF_FLEE
	strip_damage_chance = 30
	strip_damage_ratio = 0.1
	extra_strip_chance = 60
	bear_down_bonus = 5
	pack_call = TRUE
	pack_cap = 4

/// Imps tease instead of burning.
/datum/horny_family_profile/infernals/imp/on_notice(datum/ai_controller/controller, mob/living/hunter, mob/living/target)
	return

/datum/horny_family_profile/infernals/imp/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] grins a needle-toothed grin at [target] and flicks its barbed tail."

/datum/horny_family_profile/infernals/imp/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] clings to [target] with hot little claws!"

/datum/horny_family_profile/infernals/imp/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] stamps its hooves and shrieks in frustration!"

/datum/horny_family_profile/infernals/imp/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] cackles, smug and spent, and leaves [target] be for now." : "[hunter] giggles to itself, pleased."

/datum/horny_family_profile/infernals/imp/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] yelps, then darts in cackling!"

/datum/horny_family_profile/infernals/imp/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] squeals and scampers out of reach!"

/datum/horny_family_profile/infernals/imp/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] flops over, tail twitching, and whines up at [target]."

/datum/horny_family_profile/infernals/imp/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] hops at [target] with a shriek of glee!"

/datum/horny_family_profile/infernals/imp/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] tangles itself round [target]'s legs and tips [target.p_them()] over!"

/datum/horny_family_profile/infernals/imp/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] points at [target] and cackles, and more cackling answers."

/datum/horny_family_profile/infernals/imp/get_pack_call_hear_message(mob/living/hunter)
	return "I hear shrill cackling, and more of it answering."

/datum/horny_family_profile/infernals/imp/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "hot little cock"
	words["mount"] = "scrambles on top and pushes"
	words["thrusts"] = list("humps", "wriggles", "fucks")
	words["hold"] = "clings to [target] with hot little claws"
	words["body_tails"] = list(
		list("id" = "tail", "room" = ", its barbed tail curling round [target]'s thigh", "me" = ", its barbed tail curling round my thigh"),
		list("id" = "cackle", "room" = ", cackling into [target]'s ear", "me" = ", cackling into my ear"),
	)
	words["hear"] = "cackling and wet slaps"
	return words

/// Infernal watchers: a stare that roots the target where it stands.
/datum/horny_family_profile/infernals/watcher
	pounces = FALSE
	gazes = TRUE
	seize_move = HORNY_MOVE_HOIST

/datum/horny_family_profile/infernals/watcher/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s great eye rolls toward [target] and does not blink."

/datum/horny_family_profile/infernals/watcher/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] holds [target] fast under its burning stare!"

/datum/horny_family_profile/infernals/watcher/get_unsatisfied_message(mob/living/hunter)
	return "[hunter]'s eye narrows to a furious slit!"

/datum/horny_family_profile/infernals/watcher/get_gaze_message(mob/living/hunter, mob/living/target, to_target = FALSE)
	return to_target ? "[hunter]'s eye locks on mine, and my legs will not move!" : "[hunter]'s eye locks on [target], and [target.p_they()] freeze[target.p_s()] in place!"

/datum/horny_family_profile/infernals/watcher/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] stares [target] down onto [target.p_their()] back!"

/datum/horny_family_profile/infernals/watcher/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[target] tears [target.p_their()] eyes away from [hunter]'s stare!"

/datum/horny_family_profile/infernals/watcher/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s eye rolls back and it sinks low, trembling."

// --- Fae -----------------------------------------------------------------------------------------

/// Sprites and glimmerwings: too small to take anyone, so they tease, dart in, and flee when swatted.
/datum/horny_family_profile/fae/small
	breast_squeeze = FALSE
	breast_suck = FALSE
	pain_factor = 1.5
	hurt_limit = 0.3
	break_off = HORNY_BREAK_OFF_FLEE
	restraint_type = null
	seize_move = HORNY_MOVE_POUNCE
	squeeze_fatigue = 0
	pounces = TRUE
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/strip,
	)

/// Hands, mouths and a grind; nothing that goes inside.
/datum/horny_family_profile/fae/small/add_act_choices(list/weighted_actions, mob/living/hunter, mob/living/target)
	var/has_penis = !!hunter.getorganslot(ORGAN_SLOT_PENIS)
	var/has_vagina = !!hunter.getorganslot(ORGAN_SLOT_VAGINA)
	if(has_penis)
		add_weighted_horny_ai_choice(weighted_actions, /datum/sex_action/npc/npc_jerk_over, 2)
		add_weighted_horny_ai_choice(weighted_actions, /datum/sex_action/npc/npc_handjob)
	if(has_vagina)
		add_weighted_horny_ai_choice(weighted_actions, /datum/sex_action/npc/npc_facesitting, 2)
	if(has_penis || has_vagina)
		add_weighted_horny_ai_choice(weighted_actions, /datum/sex_action/npc/npc_body_rub, 2)

/datum/horny_family_profile/fae/small/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] zips round [target] in a glittering loop and giggles."

/datum/horny_family_profile/fae/small/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] settles on [target], light as a moth and twice as hard to brush off!"

/datum/horny_family_profile/fae/small/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] buzzes in an angry little circle!"

/datum/horny_family_profile/fae/small/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] squeaks and zips out of reach!"

/datum/horny_family_profile/fae/small/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] drifts down into the grass, wings fluttering weakly."

/datum/horny_family_profile/fae/small/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] darts straight at [target]!"

/datum/horny_family_profile/fae/small/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] blows a puff of glittering dust in [target]'s face, and [target.p_they()] topple[target.p_s()] over!"

/datum/horny_family_profile/fae/small/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] puffs glittering dust at [target], who sneezes and stays up!"

// --- Abyssal -------------------------------------------------------------------------------------

/// Dream fiends: a dizzying presence, unseen tendrils, and a way of fading out when hurt.
/datum/horny_family_profile/abyssal/dreamfiend
	has_hands = FALSE
	breast_squeeze = FALSE
	breast_suck = FALSE
	pain_factor = 0.5
	break_off = HORNY_BREAK_OFF_SINK
	notice_time = 0
	seize_move = HORNY_MOVE_COIL
	squeeze_fatigue = 6
	lashes = TRUE
	pack_call = FALSE
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/strip,
	)

/// Looking at it is enough to make the world tilt.
/datum/horny_family_profile/abyssal/dreamfiend/on_notice(datum/ai_controller/controller, mob/living/hunter, mob/living/target)
	target.set_dizzy_if_lower(6 SECONDS)
	to_chat(target, span_warning("The world tilts as [hunter] turns toward me."))

/datum/horny_family_profile/abyssal/dreamfiend/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] shifts in a way the eye cannot follow, and turns toward [target]."

/datum/horny_family_profile/abyssal/dreamfiend/get_hold_message(mob/living/hunter, mob/living/target)
	return "Something unseen coils round [target] and holds [target.p_them()] against [hunter]!"

/datum/horny_family_profile/abyssal/dreamfiend/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] warps and twists in on itself, thwarted!"

/datum/horny_family_profile/abyssal/dreamfiend/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] blurs and lets [target] slip away, like the end of a bad dream." : "[hunter] ripples, briefly still."

/datum/horny_family_profile/abyssal/dreamfiend/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] thins like smoke and drifts back from [target]."

/datum/horny_family_profile/abyssal/dreamfiend/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] goes slack and almost solid, open to [target]."

/datum/horny_family_profile/abyssal/dreamfiend/get_lash_message(mob/living/hunter, mob/living/target)
	return "Something unseen hooks [target] and drags [target.p_them()] a step toward [hunter]!"

/datum/horny_family_profile/abyssal/dreamfiend/get_lash_miss_message(mob/living/hunter, mob/living/target)
	return "Something unseen brushes past [target], who staggers clear!"

/datum/horny_family_profile/abyssal/dreamfiend/get_squeeze_message(mob/living/hunter, mob/living/target, to_target = FALSE)
	if(to_target)
		return "Unseen coils tighten round me, and the room spins!"
	return "Unseen coils tighten round [target]!"

/datum/horny_family_profile/abyssal/dreamfiend/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "The floor seems to tilt under [target], and [target.p_they()] go[target.p_es()] down!"

/datum/horny_family_profile/abyssal/dreamfiend/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[target] staggers but keeps [target.p_their()] feet against the dizziness!"

/datum/horny_family_profile/abyssal/dreamfiend/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "writhing cock"
	words["mount"] = "folds round and pushes"
	words["thrusts"] = list("writhes", "pulses", "fucks")
	words["hold"] = "holds [target] in coils that are not quite there"
	words["body_tails"] = list(
		list("id" = "unseen", "room" = ", unseen coils winding [target]'s limbs", "me" = ", unseen coils winding my limbs"),
		list("id" = "tilt", "room" = ", the world tilting round [target]", "me" = ", the world tilting round me"),
	)
	words["spill"] = "shudders out of shape"
	words["spill_room"] = "pulsing cold"
	words["spill_me"] = "something cold pulses"
	words["hear"] = "a wet, wrong rustling"
	return words

// --- Tentacles -----------------------------------------------------------------------------------

/// Kraken arms: suckers, water and a slow drag down. Their arms are no burrow tentacles, so they use the shared acts.
/datum/horny_family_profile/tentacles/kraken
	restraint_type = null
	extra_strip_chance = 35
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/strip,
	)

/datum/horny_family_profile/tentacles/kraken/add_act_choices(list/weighted_actions, mob/living/hunter, mob/living/target)
	add_standard_act_choices(weighted_actions, hunter, target)

/datum/horny_family_profile/tentacles/kraken/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] rises dripping from the water and curls toward [target]."

/datum/horny_family_profile/tentacles/kraken/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] wraps [target] in sucker-lined coils and holds [target.p_them()] fast!"

/datum/horny_family_profile/tentacles/kraken/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] thrashes, churning the water white!"

/datum/horny_family_profile/tentacles/kraken/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] slides back, suckers popping loose one by one."

/datum/horny_family_profile/tentacles/kraken/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] whips round [target]'s legs and drags [target.p_them()] down!"

/datum/horny_family_profile/tentacles/kraken/get_lash_message(mob/living/hunter, mob/living/target)
	return "[hunter] lashes out, suckers catching, and hauls [target] a step closer!"

/datum/horny_family_profile/tentacles/kraken/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "sucker-lined tentacle"
	words["body_tails"] = list(
		list("id" = "suckers", "room" = ", suckers kissing along [target]'s thighs", "me" = ", suckers kissing along my thighs"),
		list("id" = "brine", "room" = ", brine dripping down [target]'s skin", "me" = ", brine dripping down my skin"),
	)
	words["hear"] = "wet suction and lapping water"
	return words

// --- Undead --------------------------------------------------------------------------------------

/// Haunts and shades: a cold embrace that drains the warmth out of the target.
/datum/horny_family_profile/undead/spirit
	has_hands = FALSE
	restraint_type = null
	seize_move = HORNY_MOVE_COIL
	squeeze_fatigue = 6
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/strip,
	)

/datum/horny_family_profile/undead/spirit/get_notice_message(mob/living/hunter, mob/living/target)
	return "The air goes cold as [hunter] drifts toward [target]."

/datum/horny_family_profile/undead/spirit/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] folds round [target] in a freezing embrace!"

/datum/horny_family_profile/undead/spirit/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] lets out a thin, wavering wail!"

/datum/horny_family_profile/undead/spirit/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] dims and sinks low, flickering."

/datum/horny_family_profile/undead/spirit/get_squeeze_message(mob/living/hunter, mob/living/target, to_target = FALSE)
	if(to_target)
		return "The cold of [hunter]'s embrace seeps into my bones."
	return "Frost creeps over [target] where [hunter] holds [target.p_them()]."

/datum/horny_family_profile/undead/spirit/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] passes through [target]'s legs like ice water, and [target.p_they()] crumple[target.p_s()]!"

/datum/horny_family_profile/undead/spirit/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[target] shudders at [hunter]'s touch but stays standing!"

/datum/horny_family_profile/undead/spirit/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] wails, and the wail echoes from nowhere."

/datum/horny_family_profile/undead/spirit/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a thin wail, and it echoes."

/datum/horny_family_profile/undead/spirit/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["mount"] = "sinks onto [target] and pushes"
	words["hold"] = "holds [target] in a freezing embrace"
	words["body_tails"] = list(
		list("id" = "frost", "room" = ", frost blooming on [target]'s skin", "me" = ", frost blooming on my skin"),
		list("id" = "breathless", "room" = ", no breath at all on [target]'s neck", "me" = ", no breath at all on my neck"),
	)
	words["hear"] = "a thin, cold moaning"
	return words

/// Deadite wolves: a wolf's hunt with nothing left to feel pain.
/datum/horny_family_profile/undead/deadite
	has_hands = FALSE
	restraint_type = null
	seize_move = HORNY_MOVE_POUNCE
	bear_down_bonus = 20
	pounces = TRUE
	circles_behind = TRUE
	follows_scent = TRUE
	tie_time = 60 SECONDS
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/strip,
	)

/datum/horny_family_profile/undead/deadite/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s clouded eyes fix on [target], and rotten lips peel back from its teeth."

/datum/horny_family_profile/undead/deadite/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] under its cold, reeking weight!"

/datum/horny_family_profile/undead/deadite/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges at [target], jaws gaping!"

/datum/horny_family_profile/undead/deadite/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams into [target] and bears [target.p_them()] down!"

/datum/horny_family_profile/undead/deadite/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a broken, rattling howl."

/datum/horny_family_profile/undead/deadite/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a broken, rattling howl."

/datum/horny_family_profile/undead/deadite/get_tie_lines(mob/living/hunter, mob/living/target)
	return list(
		"tug" = "[hunter] shifts its cold weight, its knot dragging inside [target].",
		"tug_me" = "[hunter] shifts its cold weight, its knot dragging inside me.",
		"tug_hear" = "I hear a rattling pant.",
		"release" = "[hunter]'s knot goes slack and it pulls free of [target] with a wet pop.",
		"release_me" = "[hunter]'s knot goes slack and it pulls free of me with a wet pop.",
		"release_hear" = "I hear a wet pop and a rattle.",
	)

/datum/horny_family_profile/undead/deadite/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["article"] = "its"
	words["their"] = "its"
	words["them"] = "it"
	words["body"] = "haunches"
	words["mount"] = "mounts from behind and drives"
	words["tied"] = list("room" = "humps in short jerks, its cold knot swollen inside", "me" = "humps in short jerks, its cold knot swollen inside me")
	words["hold"] = "plants its rotting forepaws on [target]'s back"
	words["body_tails"] = list(
		list("id" = "forepaws", "room" = ", rotting forepaws planted on [target]'s back", "me" = ", rotting forepaws planted on my back"),
		list("id" = "stench", "room" = ", the stench of the grave hanging over [target]", "me" = ", the stench of the grave hanging over me"),
	)
	words["hear"] = "rattling pants"
	return words

/// Draggers: long arms out of the dark, and back into it when hurt.
/datum/horny_family_profile/undead/dragger
	has_hands = FALSE
	restraint_type = null
	break_off = HORNY_BREAK_OFF_SINK
	seize_move = HORNY_MOVE_POUNCE
	bear_down_bonus = 15
	lashes = TRUE
	pack_call = FALSE
	prep_step_types = list(
		/datum/horny_prep_step/disarm,
		/datum/horny_prep_step/strip,
	)

/datum/horny_family_profile/undead/dragger/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] unfolds its long arms in the dark and turns toward [target]."

/datum/horny_family_profile/undead/dragger/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s long fingers close round [target] and hold [target.p_them()] fast!"

/datum/horny_family_profile/undead/dragger/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] lets out a low, grinding growl!"

/datum/horny_family_profile/undead/dragger/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] folds back into the shadows."

/datum/horny_family_profile/undead/dragger/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] slumps in a heap of long limbs, twitching."

/datum/horny_family_profile/undead/dragger/get_lash_message(mob/living/hunter, mob/living/target)
	return "A long arm snakes out of the dark, grabs [target] and drags [target.p_them()] a step closer!"

/datum/horny_family_profile/undead/dragger/get_lash_miss_message(mob/living/hunter, mob/living/target)
	return "A long arm snatches at [target] from the dark and misses!"

/datum/horny_family_profile/undead/dragger/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] yanks [target]'s ankles out from under [target.p_them()]!"

/datum/horny_family_profile/undead/dragger/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] grabs at [target]'s ankles, but [target] kicks free!"

/datum/horny_family_profile/undead/dragger/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["article"] = "its"
	words["their"] = "its"
	words["them"] = "it"
	words["mount"] = "folds its long limbs over [target] and pushes"
	words["hold"] = "pins [target] with long, cold fingers"
	words["body_tails"] = list(
		list("id" = "fingers", "room" = ", long fingers wrapped round [target]'s wrists", "me" = ", long fingers wrapped round my wrists"),
		list("id" = "dark", "room" = ", the dark pressing in round [target]", "me" = ", the dark pressing in round me"),
	)
	words["hear"] = "a low, grinding growl"
	return words

// --- Lizards -------------------------------------------------------------------------------------

/// Dragons: too big to circle and too proud to flee.
/datum/horny_family_profile/lizards/dragon
	pain_factor = 0.3
	hurt_limit = 0.7
	flee_limit = 0.85
	break_off = HORNY_BREAK_OFF_ENRAGE
	strip_damage_chance = 70
	strip_damage_ratio = 0.3
	seize_move = HORNY_MOVE_HOIST
	bear_down_bonus = 30
	pounces = FALSE
	circles_behind = FALSE

/datum/horny_family_profile/lizards/dragon/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] lowers its great head toward [target], smoke curling from its nostrils."

/datum/horny_family_profile/lizards/dragon/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] under one clawed foot!"

/datum/horny_family_profile/lizards/dragon/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] roars and beats its wings, scattering dust!"

/datum/horny_family_profile/lizards/dragon/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] rumbles, smug and sated, and leaves [target] in the dust for now." : "[hunter] lets out a long plume of smoke."

/datum/horny_family_profile/lizards/dragon/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] snarls, more insulted than hurt, and surges forward!"

/datum/horny_family_profile/lizards/dragon/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] roars and comes on harder!"

/datum/horny_family_profile/lizards/dragon/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] sinks down, wings sagging, breath coming in hot gusts."

/datum/horny_family_profile/lizards/dragon/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] sweeps [target] off [target.p_their()] feet with its tail and pins [target.p_them()] down!"

/datum/horny_family_profile/lizards/dragon/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s tail sweeps past as [target] leaps clear!"

/datum/horny_family_profile/lizards/dragon/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "great ridged cock"
	words["mount"] = "looms over [target] and drives"
	words["hold"] = "pins [target] under one clawed foot"
	words["body_tails"] = list(
		list("id" = "wings", "room" = ", its wings mantled over [target]", "me" = ", its wings mantled over me"),
		list("id" = "smoke", "room" = ", smoke curling down over [target]", "me" = ", smoke curling down over me"),
	)
	words["spill"] = "roars and drives in to the root"
	words["hear"] = "a deep rumbling roar"
	return words

// --- Beasts --------------------------------------------------------------------------------------

/// Direbears: no pack, no circling; a crushing hug and a temper.
/datum/horny_family_profile/beasts/bear
	pain_factor = 0.8
	hurt_limit = 0.5
	break_off = HORNY_BREAK_OFF_ENRAGE
	seize_move = HORNY_MOVE_COIL
	squeeze_fatigue = 10
	bear_down_bonus = 25
	pounces = FALSE
	circles_behind = FALSE
	pack_call = FALSE

/datum/horny_family_profile/beasts/bear/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] rears up on its hind legs, sniffing toward [target]."

/datum/horny_family_profile/beasts/bear/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] crushes [target] in a bear hug!"

/datum/horny_family_profile/beasts/bear/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] roars and swipes at the air!"

/datum/horny_family_profile/beasts/bear/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] grunts, spent, and lumbers off from [target] for now." : "[hunter] huffs, content."

/datum/horny_family_profile/beasts/bear/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] bellows and charges!"

/datum/horny_family_profile/beasts/bear/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] bellows and comes on harder!"

/datum/horny_family_profile/beasts/bear/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] flops onto its rump, panting, too far gone to hold on."

/datum/horny_family_profile/beasts/bear/get_squeeze_message(mob/living/hunter, mob/living/target, to_target = FALSE)
	if(to_target)
		return "[hunter]'s hug tightens and squeezes the breath out of me!"
	return "[hunter]'s hug tightens round [target]!"

/datum/horny_family_profile/beasts/bear/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] topples onto [target] and flattens [target.p_them()]!"

/datum/horny_family_profile/beasts/bear/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] swipes for [target], who ducks clear!"

/datum/horny_family_profile/beasts/bear/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hold"] = "crushes [target] in a bear hug"
	words["body_tails"] = list(
		list("id" = "hug", "room" = ", its arms locked round [target]", "me" = ", its arms locked round me"),
		list("id" = "fur", "room" = ", thick fur smothering [target]", "me" = ", thick fur smothering me"),
	)
	words["hear"] = "deep grunting"
	return words

/// Giant rats: a squealing swarm that scatters when hurt.
/datum/horny_family_profile/beasts/rat
	pain_factor = 1.5
	hurt_limit = 0.3
	break_off = HORNY_BREAK_OFF_FLEE
	circles_behind = FALSE
	pack_cap = 5

/datum/horny_family_profile/beasts/rat/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s whiskers twitch toward [target], and its teeth chatter."

/datum/horny_family_profile/beasts/rat/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] clings to [target] with sharp little claws!"

/datum/horny_family_profile/beasts/rat/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] squeals and gnaws at the ground!"

/datum/horny_family_profile/beasts/rat/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] squeaks, sated, and scurries off from [target] for now." : "[hunter] grooms its whiskers, satisfied."

/datum/horny_family_profile/beasts/rat/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] squeals and scurries in faster!"

/datum/horny_family_profile/beasts/rat/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] squeals and scurries out of reach!"

/datum/horny_family_profile/beasts/rat/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] rolls over, squeaking, paws twitching."

/datum/horny_family_profile/beasts/rat/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] leaps at [target], teeth bared!"

/datum/horny_family_profile/beasts/rat/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] scrambles up [target]'s legs and topples [target.p_them()]!"

/datum/horny_family_profile/beasts/rat/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a piercing squeal."

/datum/horny_family_profile/beasts/rat/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a piercing squeal, and scrabbling claws answer it."

/datum/horny_family_profile/beasts/rat/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hold"] = "clings to [target]'s back with sharp little claws"
	words["body_tails"] = list(
		list("id" = "claws", "room" = ", sharp little claws digging into [target]'s back", "me" = ", sharp little claws digging into my back"),
		list("id" = "tail", "room" = ", its bare tail lashing", "me" = ", its bare tail lashing against me"),
	)
	words["hear"] = "squeaking and panting"
	return words

/// Moles: up out of the dirt with no warning.
/datum/horny_family_profile/beasts/mole
	notice_time = 0
	circles_behind = FALSE
	follows_scent = FALSE
	pack_call = FALSE
	bear_down_bonus = 25

/datum/horny_family_profile/beasts/mole/get_notice_message(mob/living/hunter, mob/living/target)
	return "The dirt heaves, and [hunter] bursts up right beside [target]!"

/datum/horny_family_profile/beasts/mole/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] with its huge digging claws!"

/datum/horny_family_profile/beasts/mole/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] snuffles angrily and claws at the dirt!"

/datum/horny_family_profile/beasts/mole/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] rolls onto its back, digging claws twitching."

/datum/horny_family_profile/beasts/mole/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges at [target], claws first!"

/datum/horny_family_profile/beasts/mole/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] hooks [target]'s legs with its claws and drags [target.p_them()] down into the dirt!"

/datum/horny_family_profile/beasts/mole/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hold"] = "pins [target] with its huge digging claws"
	words["body_tails"] = list(
		list("id" = "claws", "room" = ", digging claws pinning [target]'s shoulders", "me" = ", digging claws pinning my shoulders"),
		list("id" = "dirt", "room" = ", loose dirt raining onto [target]", "me" = ", loose dirt raining onto me"),
	)
	words["hear"] = "snuffling and panting"
	return words

/// Mimics never hunt; this profile only words the acts of the swallow.
/datum/horny_family_profile/beasts/mimic

/datum/horny_family_profile/beasts/mimic/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["mount"] = "drags [target] against its lid and pushes"
	words["hold"] = "keeps its tongue wound round [target]"
	words["body_tails"] = list(
		list("id" = "tongue", "room" = ", its long tongue wound round [target]'s waist", "me" = ", its long tongue wound round my waist"),
		list("id" = "lid", "room" = ", its lid creaking open and shut", "me" = ", its lid creaking open and shut over me"),
	)
	words["hear"] = "creaking wood and wet slaps"
	return words

/// How much a hellhound's heat stirs its target on the tell.
#define HORNY_HELLHOUND_HEAT 10

/// Hellhounds: a wolf's hunt in smoke and cinders.
/datum/horny_family_profile/beasts/hellhound
	pain_factor = 0.8

/datum/horny_family_profile/beasts/hellhound/on_notice(datum/ai_controller/controller, mob/living/hunter, mob/living/target)
	SEND_SIGNAL(target, COMSIG_SEX_ADJUST_AROUSAL, HORNY_HELLHOUND_HEAT)
	to_chat(target, span_love("Heat rolls off [hunter] in waves, and some of it gets under my skin."))

/datum/horny_family_profile/beasts/hellhound/get_notice_message(mob/living/hunter, mob/living/target)
	return "Embers drift from [hunter]'s jaws as it turns toward [target]."

/datum/horny_family_profile/beasts/hellhound/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] under its smouldering weight!"

/datum/horny_family_profile/beasts/hellhound/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] snarls, sparks spitting from its jaws!"

/datum/horny_family_profile/beasts/hellhound/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] huffs smoke, spent, and leaves [target] be for now." : "[hunter] pants out a puff of smoke, satisfied."

/datum/horny_family_profile/beasts/hellhound/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] launches itself at [target] trailing cinders!"

/datum/horny_family_profile/beasts/hellhound/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] throws its head back and lets out a crackling howl!"

/datum/horny_family_profile/beasts/hellhound/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a crackling howl."

/datum/horny_family_profile/beasts/hellhound/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "burning cock"
	words["body_tails"] = list(
		list("id" = "forepaws", "room" = ", hot forepaws planted on [target]'s back", "me" = ", hot forepaws planted on my back"),
		list("id" = "cinders", "room" = ", cinders drifting onto [target]'s skin", "me" = ", cinders drifting onto my skin"),
	)
	words["spill_room"] = "pumping scalding seed"
	words["spill_me"] = "scalding seed pumps"
	return words

#undef HORNY_HELLHOUND_HEAT

/// Sharks: circling, a nose for blood, and no pack to call.
/datum/horny_family_profile/beasts/shark
	pack_call = FALSE

/datum/horny_family_profile/beasts/shark/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] turns, slow and sure, and starts to circle toward [target]."

/datum/horny_family_profile/beasts/shark/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] with its rough, heavy body!"

/datum/horny_family_profile/beasts/shark/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] thrashes its tail in frustration!"

/datum/horny_family_profile/beasts/shark/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] glides off, sated, and leaves [target] be for now." : "[hunter] flicks its tail, content."

/datum/horny_family_profile/beasts/shark/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] jerks aside, then surges in!"

/datum/horny_family_profile/beasts/shark/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] peels away and begins to circle [target]."

/datum/horny_family_profile/beasts/shark/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] rolls onto its side, gills flaring."

/datum/horny_family_profile/beasts/shark/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges at [target], jaws wide!"

/datum/horny_family_profile/beasts/shark/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hold"] = "pins [target] under its rough, heavy body"
	words["body_tails"] = list(
		list("id" = "hide", "room" = ", its sandpaper hide scraping [target]'s skin", "me" = ", its sandpaper hide scraping my skin"),
		list("id" = "tail", "room" = ", its tail thrashing", "me" = ", its tail thrashing against me"),
	)
	words["hear"] = "thrashing and wet slaps"
	words["hear_acts"] = list(
		"vaginal" = "a sharp gasp and thrashing",
		"anal" = "a strangled grunt and thrashing",
		"throat" = "choking and thrashing",
		"ride" = "a low moan and thrashing",
		"facesitting" = "muffled sounds and thrashing",
		"handjob" = "thrashing and skin on hide",
		"jerk_over" = "thrashing and quick, wet strokes",
		"body_rub" = "rough hide dragging on skin",
	)
	return words

/// Bobcats: a lone stalker that yowls instead of howling.
/datum/horny_family_profile/beasts/bobcat
	pack_call = FALSE
	hurt_limit = 0.35

/datum/horny_family_profile/beasts/bobcat/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] flattens its tufted ears and creeps toward [target], tail twitching."

/datum/horny_family_profile/beasts/bobcat/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] down, claws hooked in!"

/datum/horny_family_profile/beasts/bobcat/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] yowls and lashes its stubby tail!"

/datum/horny_family_profile/beasts/bobcat/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] stretches, sated, and pads away from [target] for now." : "[hunter] purrs, satisfied."

/datum/horny_family_profile/beasts/bobcat/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] spits and springs forward!"

/datum/horny_family_profile/beasts/bobcat/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] hisses, backs off, and begins to circle [target]."

/datum/horny_family_profile/beasts/bobcat/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] rolls onto its back, purring and kneading the air."

/datum/horny_family_profile/beasts/bobcat/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] springs at [target], claws out!"

/datum/horny_family_profile/beasts/bobcat/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hold"] = "hooks its claws into [target]'s shoulders"
	words["body_tails"] = list(
		list("id" = "claws", "room" = ", claws hooked into [target]'s shoulders", "me" = ", claws hooked into my shoulders"),
		list("id" = "scruff", "room" = ", its teeth closed on the scruff of [target]'s neck", "me" = ", its teeth closed on the scruff of my neck"),
	)
	words["hear"] = "yowling and panting"
	return words

/// Oozes: engulf, squeeze, and slop away when hurt.
/datum/horny_family_profile/beasts/ooze
	pain_factor = 0.5
	break_off = HORNY_BREAK_OFF_SINK
	strip_damage_chance = 20
	strip_damage_ratio = 0.1
	seize_move = HORNY_MOVE_COIL
	squeeze_fatigue = 6
	pounces = FALSE
	circles_behind = FALSE
	follows_scent = FALSE
	pack_call = FALSE

/datum/horny_family_profile/beasts/ooze/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] quivers and oozes toward [target]."

/datum/horny_family_profile/beasts/ooze/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] swells over [target] and engulfs [target.p_them()] to the waist!"

/datum/horny_family_profile/beasts/ooze/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] bubbles and churns!"

/datum/horny_family_profile/beasts/ooze/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] slops off [target] and settles into a contented puddle for now." : "[hunter] wobbles, pleased."

/datum/horny_family_profile/beasts/ooze/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] splatters, then surges forward!"

/datum/horny_family_profile/beasts/ooze/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] slops back into a quivering heap."

/datum/horny_family_profile/beasts/ooze/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] goes slack and spreads into a trembling puddle."

/datum/horny_family_profile/beasts/ooze/get_squeeze_message(mob/living/hunter, mob/living/target, to_target = FALSE)
	if(to_target)
		return "[hunter] squeezes round me, warm and heavy!"
	return "[hunter] squeezes round [target]!"

/datum/horny_family_profile/beasts/ooze/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slops over [target]'s legs and pulls [target.p_them()] down!"

/datum/horny_family_profile/beasts/ooze/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[target] slips free of [hunter]'s grasping slime!"

/datum/horny_family_profile/beasts/ooze/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["body"] = "bulk"
	words["mount"] = "flows over [target] and pushes"
	words["thrusts"] = list("pulses", "churns", "fucks")
	words["hold"] = "holds [target] engulfed to the waist"
	words["body_tails"] = list(
		list("id" = "engulf", "room" = ", warm slime engulfing [target]'s hips", "me" = ", warm slime engulfing my hips"),
		list("id" = "drip", "room" = ", slime dripping down [target]'s thighs", "me" = ", slime dripping down my thighs"),
	)
	words["hear"] = "wet squelching"
	words["hear_acts"] = list(
		"vaginal" = "a sharp gasp and wet squelching",
		"anal" = "a strangled grunt and wet squelching",
		"throat" = "choking and wet squelching",
		"ride" = "a low moan and wet squelching",
		"facesitting" = "muffled sounds and squelching",
		"handjob" = "slime sliding on skin",
		"jerk_over" = "quick, wet squelching",
		"body_rub" = "slime dragging on skin",
	)
	return words

/// Bramblesnouts: a squealing charge, tusks and bristles.
/datum/horny_family_profile/beasts/boar
	pain_factor = 0.7
	break_off = HORNY_BREAK_OFF_ENRAGE
	strip_damage_chance = 70
	strip_damage_ratio = 0.3
	bear_down_bonus = 25
	circles_behind = FALSE
	follows_scent = FALSE

/datum/horny_family_profile/beasts/boar/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] paws the ground, snorting, and lowers its tusks at [target]."

/datum/horny_family_profile/beasts/boar/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] with its bristling bulk!"

/datum/horny_family_profile/beasts/boar/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] squeals and gouges the ground with its tusks!"

/datum/horny_family_profile/beasts/boar/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] grunts, spent, and trots off from [target] for now." : "[hunter] snorts, content."

/datum/horny_family_profile/beasts/boar/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] squeals with rage and charges!"

/datum/horny_family_profile/beasts/boar/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] squeals with rage and comes on harder!"

/datum/horny_family_profile/beasts/boar/get_present_message(mob/living/hunter, mob/living/target)
	return "[hunter] drops onto its side, grunting and twitching."

/datum/horny_family_profile/beasts/boar/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] charges at [target], tusks low!"

/datum/horny_family_profile/beasts/boar/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] rams [target] off [target.p_their()] feet!"

/datum/horny_family_profile/beasts/boar/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a shrill squeal."

/datum/horny_family_profile/beasts/boar/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a shrill squeal and grunting answers."

/datum/horny_family_profile/beasts/boar/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "corkscrew cock"
	words["hold"] = "pins [target] with its bristling bulk"
	words["body_tails"] = list(
		list("id" = "bristles", "room" = ", coarse bristles scraping [target]'s back", "me" = ", coarse bristles scraping my back"),
		list("id" = "tusks", "room" = ", its tusks pressing into [target]'s shoulder", "me" = ", its tusks pressing into my shoulder"),
	)
	words["hear"] = "grunting and squealing"
	return words
