/datum/asset/simple/class_codex
	assets = list("rmh-class-codex.html" = 'modular_rmh/code/modules/jobs/class_codex/rmh-class-codex.html')

/datum/class_codex/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/class_codex))

/datum/preferences
	var/datum/class_codex/class_codex

/datum/preferences/proc/open_class_codex(mob/user, datum/job/job)
	if(user?.client?.prefs != src || !SSclass_codex?.initialized)
		return
	var/datum/class_catalog/catalog = SSjob.get_class_catalog()
	if(!length(catalog.index))
		return
	var/id = job?.codex_id()
	if(!catalog.parents[id])
		id = catalog.index[1]["id"]
	if(QDELETED(class_codex))
		class_codex = new
	class_codex.visit(id)
	class_codex.ui_interact(user)

/datum/class_codex
	var/list/history = list()
	var/position = 0

/datum/class_codex/New()
	RegisterSignal(SSjob, COMSIG_CLASS_CODEX_CHANGED, PROC_REF(refresh_catalog))

/datum/class_codex/proc/refresh_catalog()
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(update_static_data_for_all_viewers)), 1, TIMER_UNIQUE)

/datum/class_codex/ui_state(mob/user)
	return GLOB.always_state

/datum/class_codex/ui_status(mob/user, datum/ui_state/state)
	if(user?.client?.prefs?.class_codex != src)
		return UI_CLOSE
	return ..()

/datum/class_codex/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ClassCodex", "CLASS CODEX", 1280, 840)
		ui.set_autoupdate(FALSE)
		if(!ui.open() && !QDELETED(src))
			ui_close(user)

/datum/class_codex/ui_close(mob/user)
	. = ..()
	if(user?.client?.prefs?.class_codex == src)
		user.client.prefs.class_codex = null
	qdel(src)

/datum/class_codex/ui_static_data(mob/user)
	var/datum/class_catalog/catalog = SSjob.get_class_catalog()
	return list("ru" = user.client.prefs.character_creator_lang == "ru", "catalog" = catalog.index, "version" = SSjob.codex_version)

/datum/class_codex/proc/visit(job_id, sub_id)
	var/datum/class_catalog/catalog = SSjob.get_class_catalog()
	if(!istext(job_id) || !catalog.parents[job_id] || (!isnull(sub_id) && (!istext(sub_id) || !catalog.children[job_id][sub_id])))
		job_id = null
		sub_id = null
	else if(isnull(sub_id))
		var/list/options = catalog.children[job_id]
		if(length(options))
			sub_id = options[1]
	if(position && history[position]["jobId"] == job_id && history[position]["subId"] == sub_id)
		return FALSE
	history.Cut(position + 1)
	history += list(list("jobId" = job_id, "subId" = sub_id))
	if(length(history) > 60)
		history.Cut(1, 2)
	position = length(history)
	return TRUE

/datum/class_codex/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui.user?.client?.prefs?.class_codex != src)
		return FALSE
	switch(action)
		if("visit")
			return visit(params["jobId"], params["subId"])
		if("back")
			if(position > 1)
				position--
				return TRUE
		if("forward")
			if(position < length(history))
				position++
				return TRUE
	return FALSE

/datum/class_codex/ui_data(mob/user)
	var/datum/class_catalog/catalog = SSjob.get_class_catalog()
	var/list/page = history[position]
	var/id = page["jobId"]
	var/sub_id = page["subId"]
	var/datum/job/job = catalog.parents[id]
	var/datum/job/advclass/sub = job && sub_id ? catalog.children[id][sub_id] : null
	. = list("back" = position > 1, "forward" = position < length(history), "jobId" = null, "subId" = null, "parent" = null, "child" = null)
	if(!job?.visible_in_character_setup() || !job.class_setup_examine || (sub_id && !sub?.codex_available()))
		return
	.["jobId"] = id
	.["subId"] = sub_id
	.["parent"] = catalog.article(job, user)
	if(sub)
		.["child"] = catalog.article(sub, user)

#undef COMSIG_CLASS_CODEX_CHANGED
