/// Stands in for a spawned character and notes what a class hands out instead of receiving it.
/// Class hooks run on it while the server starts, so nothing it does may change the world.
/mob/living/carbon/human/dummy/class_codex
	real_name = "Class Recorder"
	/// TRUE during a run. Creation and deletion go through the normal procs.
	var/recording = FALSE
	/// Notes of this run: the first list comes before any menu, each later one follows one menu.
	var/list/segments
	/// Options of each menu met in this run, in order.
	var/list/menus
	/// Option to take in each menu, by position. Menus without one take their first option.
	var/list/answers
	/// FALSE after a run whose spawn hook is still waiting for something.
	var/hook_finished = TRUE
	/// What the body has between runs.
	var/list/known_traits
	var/list/known_verbs
	var/list/known_actions
	/// Traits, verbs and actions of this run that are noted already.
	var/list/noted_changes
	/// The species it was created with, put back before deletion.
	var/datum/species/own_species
	/// Item path = instance, for hooks that look at a worn weapon.
	var/list/worn = list()

/mob/living/carbon/human/dummy/class_codex/Initialize()
	. = ..()
	own_species = dna.species
	QDEL_NULL(attributes)
	attributes = new /datum/attribute_holder/class_codex(src)
	patron = new /datum/patron()
	patron.devotion_holder = /datum/devotion/class_codex
	known_traits = status_traits?.Copy() || list()
	known_verbs = list()
	known_verbs += verbs
	known_actions = actions?.Copy() || list()

/mob/living/carbon/human/dummy/class_codex/Destroy()
	recording = FALSE
	patron = null
	dna?.species = own_species
	own_species = null
	QDEL_LIST_ASSOC_VAL(worn)
	return ..()

// Nobody ever sees it, and a class that changes the body would redraw it on every run.
/mob/living/carbon/human/dummy/class_codex/regenerate_icons()
	return

/mob/living/carbon/human/dummy/class_codex/update_body()
	return

/mob/living/carbon/human/dummy/class_codex/update_body_parts(redraw = FALSE)
	return

/// Dresses as the class and spawns as it. Returns list("outfit" = notes, "spawn" = list of notes per menu, "menus" = options).
/mob/living/carbon/human/dummy/class_codex/proc/record_class(datum/job/job, outfit_type, list/variant, list/new_answers, with_spawn = TRUE)
	segments = list(list())
	menus = list()
	answers = new_answers
	noted_changes = list()
	gender = variant["gender"]
	age = variant["age"]
	dna.species = variant["species"]
	recording = TRUE

	var/datum/outfit/outfit
	if(outfit_type)
		outfit = new outfit_type()
		record_outfit(outfit)
	note_changes()
	. = list("outfit" = segments[1], "menus" = menus)

	segments = list(list())
	if(with_spawn)
		backr = worn_weapon(outfit?.backr)
		backl = worn_weapon(outfit?.backl)
		beltr = worn_weapon(outfit?.beltr)
		beltl = worn_weapon(outfit?.beltl)
		hook_finished = FALSE
		run_spawn_hook(job)
		note_changes()
		backr = null
		backl = null
		beltr = null
		beltl = null
	.["spawn"] = segments
	forget_changes()
	recording = FALSE

/// A hook that waits on something returns here at once and leaves hook_finished FALSE.
/mob/living/carbon/human/dummy/class_codex/proc/run_spawn_hook(datum/job/job)
	set waitfor = FALSE
	job.after_spawn(src, null)
	hook_finished = TRUE

/mob/living/carbon/human/dummy/class_codex/proc/record_outfit(datum/outfit/outfit)
	var/static/list/slots = list(
		"head", "mask", "neck", "glasses", "cloak", "armor", "shirt", "armsleeves", "wrists", "gloves", "pants",
		"shoes", "ring", "backl", "backr", "belt", "beltl", "beltr", "l_hand", "r_hand", "mouth", "choker",
		"earring_l", "earring_r", "legwear_socks", "accessory", "underwear", "bra", "undershirt", "garter",
	)
	outfit.pre_equip(src, FALSE)
	outfit.map_override(src, FALSE)
	for(var/slot in slots)
		var/path = outfit.vars[slot]
		if(ispath(path, /obj/item))
			note("item", path, slot)
	for(var/path in outfit.backpack_contents)
		note("item", path, "Pack", "Packed items", outfit.backpack_contents[path] || 1)
	for(var/path in outfit.scabbards)
		note("item", path, "Sheath", "Scabbards")
	outfit.post_equip(src, FALSE)

/mob/living/carbon/human/dummy/class_codex/proc/worn_weapon(path)
	if(!ispath(path, /obj/item/weapon))
		return null
	if(!worn[path])
		worn[path] = new path()
	return worn[path]

/// Rows follow add_source_rows(): kind, section, key, value, quantity.
/mob/living/carbon/human/dummy/class_codex/proc/note(kind, key, value = "", section = "", quantity = 1)
	var/list/notes = segments[length(segments)]
	var/id = "[kind]|[section]|[key]|[value]"
	var/list/row = notes[id]
	if(!row)
		notes[id] = list(kind, section, key, value, quantity)
	else if(kind == "item")
		row[5] += quantity

/mob/living/carbon/human/dummy/class_codex/proc/note_item(obj/item/given)
	if(!istype(given) || QDELETED(given))
		return
	note("item", given.type, "Gear")
	qdel(given)

/// Traits, verbs and actions reach the body without passing through a proc of ours.
/mob/living/carbon/human/dummy/class_codex/proc/note_changes()
	for(var/trait in status_traits)
		if(!(trait in known_traits) && !(trait in noted_changes))
			noted_changes += trait
			note("trait", trait)
	if(length(verbs) != length(known_verbs))
		for(var/procpath/ability as anything in (verbs - known_verbs - noted_changes))
			noted_changes += ability
			note("option", ability.name, "", "Abilities")
	for(var/datum/action/action as anything in actions)
		if((action in known_actions) || (action in noted_changes))
			continue
		noted_changes += action
		if(istype(action, /datum/action/cooldown/spell))
			note("spell", action.type)
		else
			note("option", action.name, "", "Abilities")

/mob/living/carbon/human/dummy/class_codex/proc/forget_changes()
	noted_changes = null
	QDEL_NULL(inspiration)
	town_watch_recruit_action = null
	for(var/datum/action/action as anything in actions?.Copy())
		if(!(action in known_actions))
			qdel(action)
	if(length(verbs) != length(known_verbs))
		verbs -= (verbs - known_verbs)
	var/list/any_source
	for(var/trait in status_traits?.Copy())
		if(!(trait in known_traits))
			REMOVE_TRAIT(src, trait, any_source)

/// Answers a menu without showing it. Notes taken from here on belong to the chosen option.
/mob/living/carbon/human/dummy/class_codex/proc/answer_menu(list/options)
	note_changes()
	menus += list(options.Copy())
	segments += list(list())
	var/answer = length(answers) >= length(menus) ? answers[length(menus)] : null
	return (answer in options) ? answer : options[1]

/mob/living/carbon/human/dummy/class_codex/select_equippable(user_client, list/selection_list, time_limit, message, title)
	if(!recording)
		return ..()
	if(!length(selection_list))
		return
	for(var/option in selection_list)
		var/list/offered = selection_list[option]
		if(!offered)
			note("option", option, "", message)
			continue
		if(!islist(offered))
			offered = list(offered)
		for(var/path in offered)
			note("item", path, option, message)
	var/choice = answer_menu(selection_list)
	return selection_list[choice] ? choice : null

/// Only the names are noted: each choice is a class of its own, with its own article.
/mob/living/carbon/human/dummy/class_codex/select_outfit(user_client, list/selection_list, time_limit, message, title, clear_existing)
	if(!recording)
		return ..()
	for(var/option in selection_list)
		note("option", option, "", message)

/mob/living/carbon/human/dummy/class_codex/equip_to_slot_if_possible(obj/item/W, slot, qdel_on_fail = FALSE, disable_warning = FALSE, redraw_mob = TRUE, bypass_equip_delay_self = FALSE, initial = FALSE)
	if(!recording)
		return ..()
	note_item(W)
	return TRUE

/mob/living/carbon/human/dummy/class_codex/put_in_hands(obj/item/I, del_on_fail = FALSE, merge_stacks = TRUE, forced = FALSE)
	if(!recording)
		return ..()
	note_item(I)
	return TRUE

/mob/living/carbon/human/dummy/class_codex/adjust_skill_level(skill_type, delta, max_level = null, silent = FALSE)
	if(!recording)
		return ..()
	note("skill", skill_type, "[delta > 0 ? "+" : ""][delta][isnull(max_level) ? "" : " (max [max_level])"]")

/mob/living/carbon/human/dummy/class_codex/adjust_skillrank(skill_type, amt, silent = FALSE)
	adjust_skill_level(canonical_skill_type(skill_type), amt * 10, null, silent)

/mob/living/carbon/human/dummy/class_codex/clamped_adjust_skillrank(skill_type, amt, max_or_silent = null, silent = FALSE)
	adjust_skill_level(canonical_skill_type(skill_type), amt * 10, isnum(max_or_silent) ? max_or_silent * 10 : null, silent)

/mob/living/carbon/human/dummy/class_codex/adjust_skillrank_up_to(skill_type, level, silent = FALSE)
	if(!recording)
		return ..()
	note("skill", canonical_skill_type(skill_type), "min [level * 10]")

/mob/living/carbon/human/dummy/class_codex/adjust_stat_modifier(source, stat_or_list, amount = null)
	if(!recording)
		return ..()
	var/list/changes = islist(stat_or_list) ? stat_or_list : list((stat_or_list) = amount)
	for(var/stat in changes)
		note("stat", stat, "[changes[stat] > 0 ? "+" : ""][changes[stat]]")

/mob/living/carbon/human/dummy/class_codex/add_spell(datum/action/cooldown/spell/spell_type, silent = TRUE, source, override = FALSE)
	if(!recording)
		return ..()
	note("spell", ispath(spell_type) ? spell_type : spell_type.type)

/mob/living/carbon/human/dummy/class_codex/add_quirk(quirk_type, custom_value = null, list/extra_values = null)
	if(!recording)
		return ..()
	note("quirk", quirk_type)
	return TRUE

/mob/living/carbon/human/dummy/class_codex/grant_language(datum/language/dt, body = FALSE)
	if(!recording)
		return ..()
	note("language", dt)

/mob/living/carbon/human/dummy/class_codex/set_patron(datum/patron/new_patron, check_antag = FALSE)
	if(!recording)
		return ..()

/// The real one sets up orders for the whole watch.
/mob/living/carbon/human/dummy/class_codex/grant_town_watch_command(authority_level = null)
	return

/datum/attribute_holder/class_codex/add_sheet(datum/attribute_holder/sheet/to_add, creator_stats = FALSE)
	var/mob/living/carbon/human/dummy/class_codex/recorder = parent
	if(!recorder?.recording)
		return ..()
	recorder.note("sheet", ispath(to_add) ? to_add : to_add.type)

/// Notes which rank of devotion a class gets. The miracles themselves depend on the chosen patron.
/datum/devotion/class_codex
	var/rank

/datum/devotion/class_codex/make_priest()
	rank = "Priest"

/datum/devotion/class_codex/make_templar()
	rank = "Templar"

/datum/devotion/class_codex/make_cleric()
	rank = "Cleric"

/datum/devotion/class_codex/make_acolyte()
	rank = "Acolyte"

/datum/devotion/class_codex/grant_to(mob/living/carbon/human/dummy/class_codex/holder)
	holder.note("option", "Devotion", rank, "Depends on patron")
