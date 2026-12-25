/// The codex runs class hooks at startup. A hook that waits for a prompt or changes the world breaks that.
/datum/unit_test/class_codex/Run()
	TEST_ASSERT(!length(SSclass_codex.unfinished), "Spawn hooks the codex could not finish: [jointext(SSclass_codex.unfinished, ", ")]")
	TEST_ASSERT(!istype(SSticker.rulermob, /mob/living/carbon/human/dummy/class_codex), "Recording a class made the recorder the ruler")

	var/datum/class_catalog/catalog = SSjob.get_class_catalog()
	TEST_ASSERT(length(catalog.parents), "The codex lists no roles")
	for(var/id in catalog.parents)
		var/list/jobs = list(catalog.parents[id])
		for(var/sub_id in catalog.children[id])
			jobs += catalog.children[id][sub_id]
		for(var/datum/job/job as anything in jobs)
			var/list/article = catalog.describe_job(job, AGE_ADULT)
			TEST_ASSERT(length(article["groups"]) || length(article["kits"]), "[job.type] has an empty codex article")

	// Three files extend this hook, and each one has to count.
	var/list/burgmeister = SSclass_codex.get_grants(SSjob.GetJobType(/datum/job/burgmeister))
	var/announcement = FALSE
	for(var/list/row as anything in burgmeister["spawn"])
		if(row[3] == "Burgmeister Announcement")
			announcement = TRUE
	TEST_ASSERT(announcement, "The Burgmeister article lost its announcement")
