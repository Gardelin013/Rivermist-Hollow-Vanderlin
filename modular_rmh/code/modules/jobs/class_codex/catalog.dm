#define COMSIG_CLASS_CODEX_CHANGED "class_codex_changed"

/datum/job/proc/visible_in_character_setup()
	return enabled && (job_flags & JOB_NEW_PLAYER_JOINABLE) && spawn_positions > 0 && (src in SSjob.joinable_occupations)

/datum/job/advclass/proc/codex_available()
	return enabled && class_setup_examine && !closed_on_this_map() && total_positions != 0 && roll_chance > 0

/datum/job/proc/codex_id()
	return md5("[type]")

/datum/controller/subsystem/job
	var/datum/class_catalog/class_catalog
	var/codex_version = 0

/datum/controller/subsystem/job/proc/invalidate_class_codex()
	class_catalog = null
	codex_version++
	SEND_SIGNAL(src, COMSIG_CLASS_CODEX_CHANGED)

/datum/controller/subsystem/job/proc/get_class_catalog()
	if(!class_catalog)
		class_catalog = new
	return class_catalog

/// Only public data belongs here. Sessions store keys so a rebuild releases all cached articles.
/datum/class_catalog
	var/list/index = list()
	var/list/parents = list()
	var/list/children = list()
	var/list/articles = list()
	var/list/spell_descriptions = list()
	var/list/items = list()

/datum/class_catalog/New()
	for(var/list/group as anything in codex_job_groups())
		for(var/title in group["jobs"])
			var/datum/job/job = SSjob.GetJob(title)
			if(!job?.visible_in_character_setup() || !job.class_setup_examine)
				continue
			var/id = job.codex_id()
			if(parents[id])
				if(parents[id] != job)
					stack_trace("Class codex ID collision for [job.type]")
				continue
			parents[id] = job
			if(length(job.jobstats) && length(job.job_subclasses))
				stack_trace("Conflicting job and subclass stats for [job.type]")
			var/list/options = list()
			for(var/category in job.advclass_cat_rolls)
				for(var/datum/job/advclass/registered as anything in SSrole_class_handler.sorted_class_categories[category])
					var/datum/job/advclass/sub = SSjob.GetJobType(registered.type)
					if(sub?.codex_available() && (job.advclass_cat_rolls[category] > 0 || sub.bypass_class_cat_limits || sub.roll_chance < 100))
						options[sub.type] = sub
			var/list/subs = list()
			var/list/lookup = list()
			children[id] = lookup
			var/list/ordered = job.job_subclasses?.Copy() || list()
			ordered |= options
			for(var/path in ordered)
				var/datum/job/advclass/sub = options[path]
				if(!sub || !(path in job.job_subclasses))
					log_world("Class codex: [job.type] [path] [sub ? "category only" : "not offered"]")
				if(!sub)
					continue
				var/sub_id = sub.codex_id()
				if(lookup[sub_id])
					stack_trace("Class codex duplicate [sub.type] for [job.type]")
					continue
				lookup[sub_id] = sub
				subs += list(list("id" = sub_id, "title" = sub.title))
			index += list(list("id" = id, "title" = job.title, "color" = job.selection_color, "group" = group["name"], "subs" = subs))

/proc/codex_job_groups()
	return list(
		list("name" = "Lords", "jobs" = GLOB.lords_positions),
		list("name" = "The Keep", "jobs" = GLOB.keep_positions),
		list("name" = "Town Hall", "jobs" = GLOB.townhall_positions),
		list("name" = "Town Watch", "jobs" = GLOB.townwatch_positions),
		list("name" = "Chapel", "jobs" = GLOB.chapel_positions),
		list("name" = "Scholars", "jobs" = GLOB.scholars_positions),
		list("name" = "Traders", "jobs" = GLOB.traders_positions),
		list("name" = "Tavern", "jobs" = GLOB.tavern_positions),
		list("name" = "Towners", "jobs" = GLOB.town_positions),
		list("name" = "Outsiders", "jobs" = GLOB.outsiders_positions),
		list("name" = "Adventurers", "jobs" = GLOB.adventurers_positions),
		list("name" = "Villains", "jobs" = GLOB.villains_positions),
	)
