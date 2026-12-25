/// Stop sampling once this many runs in a row show nothing new. Outfits are cheap to look at, spawns create items.
#define CODEX_QUIET_OUTFITS 60
#define CODEX_QUIET_SPAWNS 8
/// The same for a class already caught giving different things, where a rare one may still be missing.
#define CODEX_QUIET_RANDOM 60
/// Hard stop for a class that never settles.
#define CODEX_MAX_RUNS 400
/// A missing row counts as absent when the chance of missing it by bad luck is below this.
#define CODEX_BAD_LUCK 0.02
/// How many copies of a container are opened to tell fixed contents from random ones.
#define CODEX_OPENED_CONTAINERS 6

/// Finds out what every class hands out by running its hooks on a recorder while the server starts.
SUBSYSTEM_DEF(class_codex)
	name = "Class Codex"
	init_order = INIT_ORDER_CLASS_CODEX
	flags = SS_NO_FIRE
	/// Job type = list("spawn" = rows, "outfits" = list(outfit type = rows)). See add_source_rows() for a row.
	var/list/grants = list()
	/// Container type = list("contents" = list(type = amount), "reagents" = list(type = volume) or null when they vary).
	var/list/containers = list()
	/// Species ID = an instance for hooks to look at.
	var/list/species = list()
	/// Job types whose spawn hook waited on something the recorder cannot answer.
	var/list/unfinished = list()
	var/mob/living/carbon/human/dummy/class_codex/recorder

/datum/controller/subsystem/class_codex/Initialize()
	var/datum/class_catalog/catalog = SSjob.get_class_catalog()
	var/already_queued = length(SSgarbage.queues[GC_QUEUE_FILTER])
	for(var/id in catalog.parents)
		get_grants(catalog.parents[id])
		release_deleted(already_queued)
		var/list/subclasses = catalog.children[id]
		for(var/sub_id in subclasses)
			get_grants(subclasses[sub_id])
			release_deleted(already_queued)
	clean_up()
	return ..()

/// Deleted things stay in memory until SSgarbage first fires, after startup. Recording deletes tens of thousands,
/// and the server never gives memory back once it has grown, so let go of what nothing else refers to.
/datum/controller/subsystem/class_codex/proc/release_deleted(already_queued)
	var/list/queue = SSgarbage.queues[GC_QUEUE_FILTER]
	for(var/i in length(queue) to already_queued + 1 step -1)
		// The queue entry itself is the one reference left.
		if(refcount(queue[i][GC_QUEUE_ITEM_REF]) <= 1)
			queue.Cut(i, i + 1)

/// Only the recorded rows are worth keeping for the rest of the round.
/datum/controller/subsystem/class_codex/proc/clean_up()
	QDEL_NULL(recorder)
	species = list()

/// A class that opens after startup is recorded when its article is first read.
/datum/controller/subsystem/class_codex/proc/get_grants(datum/job/job)
	if(!grants[job.type])
		grants[job.type] = record(job)
		if(initialized)
			clean_up()
	return grants[job.type]

/// The first variant is the common case; each of the others changes one thing about it.
/datum/controller/subsystem/class_codex/proc/get_variants(datum/job/job)
	var/list/genders = list(MALE, FEMALE)
	if(length(job.allowed_sexes))
		genders &= job.allowed_sexes
	var/list/species_ids = list()
	for(var/species_id in job.allowed_races)
		if(GLOB.species_list[species_id])
			species_ids += species_id
	if(!length(species_ids) || (SPEC_ID_HUMEN in species_ids))
		species_ids -= SPEC_ID_HUMEN
		species_ids.Insert(1, SPEC_ID_HUMEN)
	for(var/species_id in species_ids)
		if(!species[species_id])
			var/species_type = GLOB.species_list[species_id]
			species[species_id] = new species_type()
	var/gender = length(genders) ? genders[1] : MALE
	var/age = (!length(job.allowed_ages) || (AGE_ADULT in job.allowed_ages)) ? AGE_ADULT : job.allowed_ages[1]

	. = list(list("gender" = gender, "species" = species[species_ids[1]], "age" = age))
	if(length(genders) > 1)
		. += list(list("differs" = "gender", "gender" = genders[2], "species" = species[species_ids[1]], "age" = age))
	if(age != AGE_OLD && (!length(job.allowed_ages) || (AGE_OLD in job.allowed_ages)))
		. += list(list("differs" = "age", "gender" = gender, "species" = species[species_ids[1]], "age" = AGE_OLD))
	for(var/i in 2 to length(species_ids))
		. += list(list("differs" = "species", "gender" = gender, "species" = species[species_ids[i]], "age" = age))

/datum/controller/subsystem/class_codex/proc/record(datum/job/job)
	var/list/variants = get_variants(job)
	// Same rule as dress_up_as_job(): women wear the female outfit when the class has one.
	var/list/outfit_tallies = list()
	var/list/spawn_tallies = list()
	var/list/menus = list()
	for(var/list/variant as anything in variants)
		var/outfit_type = (variant["gender"] == FEMALE && job.outfit_female) ? job.outfit_female : job.outfit
		if(!ispath(outfit_type, /datum/outfit))
			outfit_type = null
		var/datum/class_codex_tally/outfit_tally = new
		var/datum/class_codex_tally/spawn_tally = new
		// A species or age rarely matters, and one look is enough to see that it does.
		var/quick = variant["differs"] && variant["differs"] != "gender"
		var/list/met = sample(job, outfit_type, variant, null, outfit_tally, spawn_tally, quick)
		if(!length(spawn_tallies))
			menus = met
		if(outfit_type)
			if(!outfit_tallies[outfit_type])
				outfit_tallies[outfit_type] = list()
			outfit_tallies[outfit_type][outfit_tally] = variant
		spawn_tallies[spawn_tally] = variant

	var/list/outfits = list()
	for(var/outfit_type in outfit_tallies)
		outfits[outfit_type] = outfit_rows(outfit_tallies[outfit_type])
	return list("spawn" = spawn_rows(job, variants[1], spawn_tallies, menus), "outfits" = outfits)

/// Runs a class until it stops showing anything new. Returns the menus of the last spawn.
/datum/controller/subsystem/class_codex/proc/sample(datum/job/job, outfit_type, list/variant, list/answers, datum/class_codex_tally/outfit_tally, datum/class_codex_tally/spawn_tally, quick = FALSE)
	. = list()
	var/spawn_done = FALSE
	for(var/i in 1 to CODEX_MAX_RUNS)
		if(!recorder)
			recorder = new
		var/list/run = recorder.record_class(job, outfit_type, variant, answers, !spawn_done)
		outfit_tally?.add_run(list(run["outfit"]))
		if(!spawn_done)
			. = run["menus"]
			spawn_tally.add_run(run["spawn"])
			// Most classes add nothing when they spawn, and one run shows it.
			spawn_done = !length(spawn_tally.rows) || spawn_tally.settled(CODEX_QUIET_SPAWNS)
			if(!recorder.hook_finished)
				if(!(job.type in unfinished))
					unfinished += job.type
					stack_trace("[job.type]/after_spawn() waits for something the class codex cannot answer. Ask with browser_input_list() or select_equippable().")
				QDEL_NULL(recorder)
				spawn_done = TRUE
		if(quick || (spawn_done && (!outfit_tally || outfit_tally.settled(CODEX_QUIET_OUTFITS))))
			return

/datum/controller/subsystem/class_codex/proc/outfit_rows(list/tallies)
	. = list()
	/// Section label = slot = rows that can fill it.
	var/list/slots = list()
	for(var/id in all_rows(tallies))
		var/list/row = find_row(tallies, id)
		var/label = variant_label(tallies, id)
		if(row[1] == "item" && !row[2] && row[4] != "Gear")
			if(!slots[label])
				slots[label] = list()
			if(!slots[label][row[4]])
				slots[label][row[4]] = list()
			slots[label][row[4]] += id
			continue
		var/random = usual_rate(tallies, id) < 1
		. += list(labelled(row, label, random, row[2] || (row[1] == "item" ? "Outfit" : null)))
	for(var/label in slots)
		for(var/slot in slots[label])
			var/list/ids = slots[label][slot]
			for(var/id in ids)
				var/section = label ? null : "Base outfit"
				if(length(ids) > 1)
					section = label ? "Random · [slot]" : "Random [slot] · one"
				else if(usual_rate(tallies, id) < 1)
					section = "Random"
				. += list(labelled(find_row(tallies, id), label, FALSE, section))

/datum/controller/subsystem/class_codex/proc/spawn_rows(datum/job/job, list/variant, list/tallies, list/menus)
	. = list()
	var/datum/class_codex_tally/first_choices = tallies[1]
	/// Row ID = options that lead to it, for rows that only some options of a menu give.
	var/list/chosen = list()
	/// Row ID = the tally that saw it.
	var/list/chosen_tallies = list()
	for(var/menu in 1 to length(menus))
		var/list/options = menus[menu]
		var/list/by_option = list()
		for(var/i in 1 to length(options))
			var/datum/class_codex_tally/tally = first_choices
			if(i > 1)
				var/list/answers[menu]
				answers[menu] = options[i]
				tally = new
				sample(job, null, variant, answers, null, tally)
			by_option[options[i]] = tally
		for(var/option in by_option)
			var/datum/class_codex_tally/tally = by_option[option]
			for(var/id in tally.rows)
				if(tally.menu_of[id] != menu)
					continue
				var/given_by = 0
				for(var/other in by_option)
					var/datum/class_codex_tally/other_tally = by_option[other]
					if(other_tally.rows[id])
						given_by++
				if(given_by == length(options))
					continue
				if(!chosen[id])
					chosen[id] = list()
					chosen_tallies[id] = tally
				chosen[id] += option

	for(var/id in all_rows(tallies))
		if(!chosen[id])
			. += list(labelled(find_row(tallies, id), variant_label(tallies, id), usual_rate(tallies, id) < 1))
	for(var/id in chosen)
		var/datum/class_codex_tally/tally = chosen_tallies[id]
		. += list(labelled(tally.rows[id], "Choice · [jointext(chosen[id], " / ")]", tally.rate(id) < 1))

/// A copy of the row under the section it is shown in.
/datum/controller/subsystem/class_codex/proc/labelled(list/row, label, random, section)
	var/static/list/usual_sections = list(
		"item" = "Additional gear",
		"spell" = "Magic",
		"language" = "Languages",
		"trait" = "Traits",
	)
	. = row.Copy(1, 6)
	if(row[2] && !section)
		// A menu names its own section. An option with several possible items gives one of them.
		if(random && row[1] == "item")
			.[4] = "[row[4]] · random model"
			random = FALSE
		section = row[2]
	var/list/parts = list()
	if(label)
		parts += label
	if(random)
		parts += "Random"
	if(section)
		parts += section
	.[2] = jointext(parts, " · ") || usual_sections[row[1]] || "Additional grants"

/datum/controller/subsystem/class_codex/proc/all_rows(list/tallies)
	. = list()
	for(var/datum/class_codex_tally/tally as anything in tallies)
		for(var/id in tally.rows)
			.[id] = TRUE

/datum/controller/subsystem/class_codex/proc/find_row(list/tallies, id)
	for(var/datum/class_codex_tally/tally as anything in tallies)
		if(tally.rows[id])
			return tally.rows[id]

/// How often a row comes up for those who can get it at all.
/datum/controller/subsystem/class_codex/proc/usual_rate(list/tallies, id)
	var/seen = 0
	var/runs = 0
	for(var/datum/class_codex_tally/tally as anything in tallies)
		// One look at a species says nothing about odds.
		if(tally.rows[id] && (tally.runs > 1 || length(tallies) == 1))
			seen += tally.counts[id]
			runs += tally.runs
	return runs ? seen / runs : 1

/// Who gets this row, or null when everyone does. Tallies map to their variants, the common case first.
/datum/controller/subsystem/class_codex/proc/variant_label(list/tallies, id)
	var/rate = usual_rate(tallies, id)
	var/datum/class_codex_tally/common_tally = tallies[1]
	var/list/common = tallies[common_tally]
	var/common_has = !!common_tally.rows[id]
	if(!common_has && !common_tally.lacks(id, rate))
		return null
	var/list/species_with = list()
	var/list/species_without = list()
	for(var/datum/class_codex_tally/tally as anything in tallies)
		var/list/variant = tallies[tally]
		var/has = !!tally.rows[id]
		if(!has && !tally.lacks(id, rate))
			continue
		if(variant["differs"] == "gender" && has != common_has)
			var/list/owner = has ? variant : common
			return owner["gender"] == FEMALE ? "Female" : "Male"
		if(variant["differs"] == "age" && has != common_has)
			return has ? AGE_OLD : "Younger"
		if(tally == common_tally || variant["differs"] == "species")
			var/datum/species/kind = variant["species"]
			if(has)
				species_with += kind.name
			else
				species_without += kind.name
	if(!length(species_with) || !length(species_without))
		return null
	if(length(species_with) <= length(species_without))
		return jointext(species_with, " / ")
	return "Except [jointext(species_without, " / ")]"

/// Opens a few copies of a bag or bottle, because contents are only known once one exists.
/datum/controller/subsystem/class_codex/proc/open_container(container_type)
	if(containers[container_type])
		return containers[container_type]
	var/list/inside
	var/list/reagents
	var/same_reagents = TRUE
	for(var/i in 1 to CODEX_OPENED_CONTAINERS)
		var/obj/item/container = new container_type()
		var/list/found = list()
		for(var/obj/item/thing in container.contents)
			found[thing.type]++
		var/list/found_reagents = list()
		for(var/datum/reagent/reagent as anything in container.reagents?.reagent_list)
			found_reagents[reagent.type] = reagent.volume
		if(i == 1)
			inside = found
			reagents = found_reagents
		else
			for(var/type in inside)
				inside[type] = min(inside[type], found[type])
			same_reagents &&= (length(reagents) == length(found_reagents))
			for(var/type in reagents)
				same_reagents &&= (reagents[type] == found_reagents[type])
		qdel(container)
	for(var/type in inside)
		if(!inside[type])
			inside -= type
	containers[container_type] = list("contents" = inside, "reagents" = same_reagents ? reagents : null)
	return containers[container_type]

/// How often each row came up over a number of runs.
/datum/class_codex_tally
	var/runs = 0
	/// Runs in a row that showed nothing new.
	var/quiet = 0
	/// TRUE once two runs differed.
	var/varies = FALSE
	/// Row ID = row.
	var/list/rows = list()
	/// Row ID = runs it came up in.
	var/list/counts = list()
	/// Row ID = the menu it followed, 0 for none.
	var/list/menu_of = list()

/// Takes the notes of one run: one list for what came before any menu, then one per menu.
/datum/class_codex_tally/proc/add_run(list/segments)
	var/seen = 0
	var/known = length(rows)
	for(var/menu in 0 to length(segments) - 1)
		var/list/notes = segments[menu + 1]
		seen += length(notes)
		for(var/note_id in notes)
			var/id = "[menu]|[note_id]"
			if(!rows[id])
				rows[id] = notes[note_id]
				menu_of[id] = menu
			counts[id]++
	var/something_new = length(rows) > known
	quiet = something_new ? 0 : quiet + 1
	if((runs && something_new) || seen < length(rows))
		varies = TRUE
	runs++

/datum/class_codex_tally/proc/settled(patience)
	return quiet >= (varies ? CODEX_QUIET_RANDOM : patience)

/// TRUE when a row that others see this often would have come up here by now.
/datum/class_codex_tally/proc/lacks(id, rate)
	return !rows[id] && (1 - rate) ** runs < CODEX_BAD_LUCK

/datum/class_codex_tally/proc/rate(id)
	return counts[id] / max(runs, 1)

#undef CODEX_QUIET_OUTFITS
#undef CODEX_QUIET_SPAWNS
#undef CODEX_QUIET_RANDOM
#undef CODEX_MAX_RUNS
#undef CODEX_BAD_LUCK
#undef CODEX_OPENED_CONTAINERS
