// RMH: tgui reader for sheets, scrolls, manuscripts and books (RmhBook).
//
// Pages are shown in pages of the same fixed size they were written in, so a
// page that fitted in the writer fits here. Manuscripts and books read alike:
// a title page, then spreads of two pages turned with buttons, and contents
// to jump to a page. A book of one long text is split into pages by the
// client (book_pages.dm).
// With a feather or thorn in hand, a page can be opened in the writer straight
// from the reader, without pulling it out of the manuscript.
//
// The paper, manuscript or book is the tgui host itself. Its reader window
// runs in a /datum/ui_state/rmh_reach, which is how the ui_* procs below tell
// it apart from other windows a subtype may open on the same item.

/// Reach for the reader and the writer: within one tile, held or carried
/// counts, sight is not needed.
/datum/ui_state/rmh_reach
	/// What must stay within reach; the host itself when null.
	var/atom/anchor

/datum/ui_state/rmh_reach/New(atom/anchor)
	. = ..()
	src.anchor = anchor

/datum/ui_state/rmh_reach/can_use_topic(src_object, mob/user)
	var/atom/target = anchor || src_object
	if(QDELETED(target) || !rmh_in_reach(user, target))
		return UI_CLOSE
	return user.shared_ui_interaction(src_object)

GLOBAL_DATUM_INIT(rmh_reach_state, /datum/ui_state/rmh_reach, new)

/// Whether `target` is within one tile of the user, wherever it is carried.
/proc/rmh_in_reach(mob/user, atom/target)
	var/turf/user_turf = get_turf(user)
	var/turf/target_turf = get_turf(target)
	if(!user_turf || !target_turf || user_turf.z != target_turf.z)
		return FALSE
	return get_dist(user_turf, target_turf) <= 1

/obj/item
	/// When a page turned in the reader may rustle again.
	COOLDOWN_DECLARE(rmh_turn_sound)

/// Opens or focuses the reader of this item for the user. With `reach_anchor`,
/// the reader stays open while the user stays near it rather than the item.
/obj/item/proc/rmh_reader_open(mob/user, atom/reach_anchor)
	if(!user?.client || QDELETED(src))
		return FALSE
	if(!rmh_reader_can_read(user, silent = FALSE))
		return FALSE
	var/datum/ui_state/rmh_reach/state = reach_anchor ? new /datum/ui_state/rmh_reach(reach_anchor) : GLOB.rmh_reach_state
	if(!isobserver(user))
		var/reach = state.can_use_topic(src, user)
		if(reach == UI_CLOSE)
			to_chat(user, span_warning("I am too far away to read [src]."))
			return FALSE
		if(reach < UI_UPDATE)
			to_chat(user, span_warning("I can not read [src] like this."))
			return FALSE
	if(SStgui.try_update_ui(user, src))
		return TRUE
	var/datum/tgui/ui = new(user, src, "RmhBook", name)
	ui.set_state(state)
	ui.set_autoupdate(FALSE)
	return ui.open()

/// Whether the user can read this item at all, distance aside.
/obj/item/proc/rmh_reader_can_read(mob/user, silent = TRUE)
	if(QDELETED(src) || !user)
		return FALSE
	if(isobserver(user))
		return TRUE
	return user.can_read(src, silent)

/obj/item/paper/rmh_reader_can_read(mob/user, silent = TRUE)
	return ..() && (!mailer || isobserver(user))

/obj/item/paper/scroll/rmh_reader_can_read(mob/user, silent = TRUE)
	return ..() && (open || isobserver(user))

/obj/item/book/rmh_reader_can_read(mob/user, silent = TRUE)
	return ..() && (open || isobserver(user))

/// Status of the reader window: observers only look, readers need reach.
/obj/item/proc/rmh_reader_status(mob/user, datum/ui_state/state)
	if(!rmh_reader_can_read(user))
		return UI_CLOSE
	if(isobserver(user))
		return UI_UPDATE
	return state.can_use_topic(src, user)

/// Papers read in order; none for a book.
/obj/item/proc/rmh_reader_papers()
	return list()

/obj/item/paper/rmh_reader_papers()
	return list(src)

/obj/item/manuscript/rmh_reader_papers()
	return pages.Copy()

/// Reader data of sheets and manuscripts.
/obj/item/proc/rmh_reader_data(mob/user)
	var/held_tool = FALSE
	if(!isobserver(user))
		var/obj/item/held = user.get_active_held_item()
		held_tool = istype(held, /obj/item/natural/thorn) || istype(held, /obj/item/natural/feather)
	var/list/page_data = list()
	for(var/obj/item/paper/page as anything in rmh_reader_papers())
		page_data += list(list(
			"html" = page.info || "",
			"kind" = page.page_kind,
			"writable" = held_tool && page.rmh_can_write(user),
		))
	var/obj/item/manuscript/manuscript = istype(src, /obj/item/manuscript) ? src : null
	return list(
		"language" = get_preferred_ui_language(user),
		"book" = !!manuscript,
		"title" = name,
		"author" = manuscript?.ckey ? manuscript.author : null,
		"category" = manuscript?.ckey ? manuscript.category : null,
		"pages" = page_data,
		"legacy_html" = null,
	)

/obj/item/proc/rmh_reader_act(action, list/params, datum/tgui/ui)
	var/mob/user = ui.user
	switch(action)
		if("write")
			var/list/all_pages = rmh_reader_papers()
			var/index = text2num("[params["page"]]")
			if(!isnum(index) || index != round(index) || index < 1 || index > length(all_pages))
				return FALSE
			var/obj/item/paper/page = all_pages[index]
			if(!page.rmh_writer_tool(user) || !user.can_perform_action(src, NEED_DEXTERITY|NEED_LITERACY|FORBID_TELEKINESIS_REACH))
				return FALSE
			page.rmh_open_writer(user)
			return FALSE
		if("turn")
			if(COOLDOWN_FINISHED(src, rmh_turn_sound) && !isobserver(user))
				COOLDOWN_START(src, rmh_turn_sound, 0.5 SECONDS)
				playsound(src, 'sound/items/book_page.ogg', 100, TRUE, -1)
			return FALSE
		if("close")
			ui.close()
			return FALSE
	return FALSE

// Paper

/obj/item/paper/proc/rmh_open_reader(mob/user, atom/reach_anchor)
	return rmh_reader_open(user, reach_anchor)

/// Refreshes an open reader only; rmh_open_reader opens it, so a click that
/// reaches interact() does not.
/obj/item/paper/ui_interact(mob/user, datum/tgui/ui)
	SStgui.try_update_ui(user, src, ui)

/obj/item/paper/ui_status(mob/user, datum/ui_state/state)
	if(!istype(state, /datum/ui_state/rmh_reach))
		return ..()
	return rmh_reader_status(user, state)

/obj/item/paper/ui_data(mob/user)
	return rmh_reader_data(user)

/obj/item/paper/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !istype(state, /datum/ui_state/rmh_reach))
		return
	return rmh_reader_act(action, params, ui)

// Manuscript

/obj/item/manuscript/Destroy()
	SStgui.close_uis(src)
	return ..()

/obj/item/manuscript/update_pages()
	. = ..()
	SStgui.update_uis(src)

/obj/item/manuscript/proc/rmh_open_reader(mob/user)
	return rmh_reader_open(user)

/obj/item/manuscript/ui_interact(mob/user, datum/tgui/ui)
	SStgui.try_update_ui(user, src, ui)

/obj/item/manuscript/ui_status(mob/user, datum/ui_state/state)
	if(!istype(state, /datum/ui_state/rmh_reach))
		return ..()
	return rmh_reader_status(user, state)

/obj/item/manuscript/ui_data(mob/user)
	return rmh_reader_data(user)

/obj/item/manuscript/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !istype(state, /datum/ui_state/rmh_reach))
		return
	return rmh_reader_act(action, params, ui)

// Book

/obj/item/book/Destroy()
	SStgui.close_uis(src)
	return ..()

/obj/item/book/proc/rmh_open_reader(mob/user)
	return rmh_reader_open(user)

/obj/item/book/ui_interact(mob/user, datum/tgui/ui)
	SStgui.try_update_ui(user, src, ui)

/obj/item/book/ui_status(mob/user, datum/ui_state/state)
	if(!istype(state, /datum/ui_state/rmh_reach))
		return ..()
	return rmh_reader_status(user, state)

/obj/item/book/ui_data(mob/user)
	var/list/page_data = list()
	var/list/book_pages = rmh_reader_pages()
	for(var/html in book_pages)
		page_data += list(list("html" = html, "kind" = "sheet", "writable" = FALSE))
	return list(
		"language" = get_preferred_ui_language(user),
		"book" = TRUE,
		"title" = name,
		"author" = rmh_reader_author(),
		"category" = category,
		"pages" = page_data,
		"legacy_html" = book_pages ? null : (rmh_legacy_html() || ""),
	)

/obj/item/book/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !istype(state, /datum/ui_state/rmh_reach))
		return
	return rmh_reader_act(action, params, ui)
