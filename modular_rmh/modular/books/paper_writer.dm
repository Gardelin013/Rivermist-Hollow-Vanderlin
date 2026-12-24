// RMH: tgui writer for parchment sheets and scrolls.
//
// A sheet is one book page; its text may run on for a second page height,
// which scrolls inside the page. The writer shows the server-built page HTML with
// the draft added in a page of fixed size (RmhBook/BookPage.tsx); the client
// measures it and offers Done only while the text fits. The server keeps hard
// limits of its own, so a forged request can not make a page much larger.
//
// The writer adds to the end of the page or to a %f field, or replaces the
// whole text of the page. To edit, the page keeps the pen markup it was
// written from (rmh_source). Signatures are kept as %s#N tokens that point
// into rmh_signatures, so an edit does not sign the page anew with the
// editor's name, and a token can not be copied to forge a signature.

/// Page kinds, in step with PAGE_SIZES in RmhBook/BookPage.tsx.
#define RMH_PAGE_SHEET "sheet"
#define RMH_PAGE_SCROLL "scroll"
/// Longest draft the writer accepts, in characters typed.
#define RMH_WRITER_MAX_DRAFT 8000
/// Writer modes.
#define RMH_WRITE_APPEND "append"
#define RMH_WRITE_EDIT "edit"
/// Why a page can not be edited, as sent to the writer.
#define RMH_EDIT_LEGACY "legacy"
#define RMH_EDIT_SIGNED "signed"

/obj/item/paper
	/// Which page size this paper is written and read in.
	var/page_kind = RMH_PAGE_SHEET
	/// Hard cap of line-like breaks on one page; the visual check is stricter.
	var/max_page_breaks = 80
	/// Open writer windows, by mob.
	var/tmp/list/rmh_writers
	/// Pen markup the page was written from, html-encoded, signatures as %s#N.
	/// Null when the text did not come from the writer and can not be edited.
	var/rmh_source
	/// Text written into each %f field of rmh_source, by field number as text.
	var/list/rmh_field_fills
	/// Names signed on this page; %s#N is the Nth of them.
	var/list/rmh_signatures
	/// The info that rmh_source was last rendered to. If info changed in some
	/// other way since, the markup no longer matches and editing is refused.
	var/rmh_source_info
	/// Increments on every change made through the writer.
	var/rmh_revision = 0

/obj/item/paper/scroll
	page_kind = RMH_PAGE_SCROLL
	max_page_breaks = 100

/obj/item/paper/Destroy()
	for(var/mob/user as anything in rmh_writers)
		qdel(rmh_writers[user])
	rmh_writers = null
	SStgui.close_uis(src)
	return ..()

/// The feather or thorn the user writes with, if any.
/obj/item/paper/proc/rmh_writer_tool(mob/user)
	var/obj/item/held = user?.get_active_held_item()
	if(istype(held, /obj/item/natural/thorn) || istype(held, /obj/item/natural/feather))
		return held
	return null

/// Whether the user may write on this paper right now, tool aside.
/obj/item/paper/proc/rmh_can_write(mob/user)
	if(!user || !writable || mailer)
		return FALSE
	if(resistance_flags & ON_FIRE)
		return FALSE
	if(user.is_blind() || !user.can_read(src))
		return FALSE
	return TRUE

/obj/item/paper/scroll/rmh_can_write(mob/user)
	return open && ..()

/// Opens (or focuses) the writer of this paper for the user.
/obj/item/paper/proc/rmh_open_writer(mob/user, target = "end")
	if(!rmh_can_write(user))
		return FALSE
	var/reach = GLOB.rmh_reach_state.can_use_topic(istype(loc, /obj/item/manuscript) ? loc : src, user)
	if(reach == UI_CLOSE)
		to_chat(user, span_warning("I am too far away to write on [src]."))
		return FALSE
	if(reach < UI_UPDATE)
		to_chat(user, span_warning("I can not write on [src] like this."))
		return FALSE
	var/datum/rmh_paper_writer/writer = LAZYACCESS(rmh_writers, user)
	if(!writer)
		writer = new(src, user)
		LAZYSET(rmh_writers, user, writer)
	writer.set_target(target)
	writer.ui_interact(user)
	return TRUE

/// Page HTML with `insert` put at the end or into field number `target`.
/obj/item/paper/proc/rmh_compose(insert, target = "end")
	var/base = info || ""
	if(!insert)
		return base
	var/field = text2num(target)
	if(target == "end" || !field)
		return base + insert
	var/start = 1
	for(var/i in 1 to field)
		start = findtext(base, "<span class=\"paper_field\">", start)
		if(!start)
			return base + insert
		if(i < field)
			start++
	var/field_end = findtext(base, "</span>", start)
	if(!field_end)
		return base + insert
	return copytext(base, 1, field_end) + insert + copytext(base, field_end)

/// Line-like breaks in page HTML, for the server-side cap.
/proc/rmh_page_breaks(html)
	if(!html)
		return 0
	var/static/regex/breaks = regex(@"<(br|hr|li|h[1-6]|center|p)\b", "gi")
	var/count = 0
	breaks.next = 1
	while(breaks.Find(html))
		count++
	return count

/// Whether rmh_source still describes the text on the page.
/obj/item/paper/proc/rmh_tracked()
	return !info || (!isnull(rmh_source) && info == rmh_source_info)

/// Pen markup of the whole page, as it is edited: filled fields become text.
/obj/item/paper/proc/rmh_edit_text()
	if(!info || !rmh_tracked())
		return ""
	var/static/regex/field_token = regex(@"%f(?:ield)?(?=\s|$)", "im")
	var/out = ""
	var/pos = 1
	var/number = 0
	while(field_token.Find(rmh_source, pos))
		number++
		out += copytext(rmh_source, pos, field_token.index)
		var/fill = LAZYACCESS(rmh_field_fills, "[number]")
		out += isnull(fill) ? field_token.match : fill
		pos = field_token.index + length(field_token.match)
	return out + copytext(rmh_source, pos)

/// Why the user can not edit this page, or null if they can.
/obj/item/paper/proc/rmh_edit_block(mob/user)
	if(!info)
		return null
	if(!rmh_tracked())
		return RMH_EDIT_LEGACY
	// A page that carries someone else's signature is a signed document.
	for(var/number in rmh_signature_numbers(rmh_edit_text()))
		if(LAZYACCESS(rmh_signatures, number) != user?.real_name)
			return RMH_EDIT_SIGNED
	return null

/// Signature numbers that `text` refers to with %s#N, once each.
/obj/item/paper/proc/rmh_signature_numbers(text)
	. = list()
	var/static/regex/token = regex(@"%s#(\d+)", "i")
	var/pos = 1
	while(token.Find(text, pos))
		var/number = text2num(token.group[1])
		if(number >= 1 && number <= LAZYLEN(rmh_signatures))
			. |= number
		pos = token.index + length(token.match)

/// `text` with every %s#N that `allowed` does not have as often escaped, so
/// a writer can keep or move the signatures on the page but never copy one.
/obj/item/paper/proc/rmh_drop_signature_tokens(text, allowed = "")
	var/static/regex/token = regex(@"%s#(\d+)", "i")
	var/list/budget = list()
	var/pos = 1
	while(token.Find(allowed, pos))
		budget[token.group[1]] = (budget[token.group[1]] || 0) + 1
		pos = token.index + length(token.match)
	var/out = ""
	pos = 1
	while(token.Find(text, pos))
		var/key = token.group[1]
		out += copytext(text, pos, token.index)
		if(budget[key])
			budget[key]--
			out += token.match
		else
			out += "%s&#35;[key]"
		pos = token.index + length(token.match)
	return out + copytext(text, pos)

/// `text` with %s and %sign turned into %s#N tokens for the user's name.
/obj/item/paper/proc/rmh_sign_source(text, mob/user)
	var/static/regex/sign = regex(@"%s(?:ign)?(?=\s|$)", "im")
	if(!user || !sign.Find(text))
		return text
	var/number = LAZYFIND(rmh_signatures, user.real_name)
	if(!number)
		LAZYADD(rmh_signatures, user.real_name)
		number = length(rmh_signatures)
	var/out = ""
	var/pos = 1
	while(sign.Find(text, pos))
		out += copytext(text, pos, sign.index) + "%s#[number]"
		pos = sign.index + length(sign.match)
	return out + copytext(text, pos)

/// Page HTML with the %s#N tokens drawn as the signatures they stand for.
/obj/item/paper/proc/rmh_fill_signatures(html)
	if(!html || !LAZYLEN(rmh_signatures))
		return html
	var/static/regex/token = regex(@"%s#(\d+)", "i")
	var/out = ""
	var/pos = 1
	while(token.Find(html, pos))
		var/number = text2num(token.group[1])
		out += copytext(html, pos, token.index)
		if(number >= 1 && number <= length(rmh_signatures))
			out += "<span class=\"rmh-signature\">[html_encode(rmh_signatures[number])]</span>"
		else
			out += token.match
		pos = token.index + length(token.match)
	return out + copytext(html, pos)

/// Pen markup rendered to page HTML. Counts new fields into `fields`.
/obj/item/paper/proc/rmh_render(source, obj/item/tool, mob/user)
	return rmh_fill_signatures(rmh_apply_aligns(rmh_apply_fonts(parsepencode(source, tool, user, FALSE))))

/// Adds pen markup to the end or to a field. FALSE if it does not fit.
/obj/item/paper/proc/rmh_append_text(text, obj/item/tool, mob/user, target = "end")
	var/tracked = rmh_tracked()
	if(!info)
		rmh_source = ""
		rmh_field_fills = null
		rmh_signatures = null
	var/field = target == "end" ? 0 : text2num(target)
	text = rmh_drop_signature_tokens(text)
	if(field)
		// Fields are numbered in page order, so a field holds no fields.
		var/static/regex/field_token = regex(@"%f(?:ield)?(?=\s|$)", "gim")
		text = field_token.Replace(text, "")
	var/chunk = rmh_sign_source(text, user)
	var/old_fields = fields
	var/html = rmh_render(chunk, tool, user)
	if(isnull(html))
		return FALSE
	var/over = visible_length(info) + visible_length(html) - maxlen
	if(over > 0)
		fields = old_fields
		to_chat(user, span_warning("That is [over] letter\s too long for [src], so nothing was written."))
		return FALSE
	if(field)
		addtofield(field, html)
	else
		info += html
		updateinfolinks()
	if(tracked)
		if(field)
			LAZYINITLIST(rmh_field_fills)
			rmh_field_fills["[field]"] = (rmh_field_fills["[field]"] || "") + chunk
		else
			rmh_source += chunk
		rmh_source_info = info
	return TRUE

/// Replaces the whole page with pen markup. FALSE if it does not fit.
/obj/item/paper/proc/rmh_replace_text(text, obj/item/tool, mob/user)
	text = rmh_drop_signature_tokens(text, rmh_edit_text())
	var/source = rmh_sign_source(text, user)
	var/old_fields = fields
	fields = 0
	var/html = length(trimtext(html_decode(source))) ? rmh_render(source, tool, user) : null
	var/over = visible_length(html) - maxlen
	if(over > 0)
		fields = old_fields
		to_chat(user, span_warning("That is [over] letter\s too long for [src], so nothing was written."))
		return FALSE
	info = html
	rmh_field_fills = null
	if(html)
		rmh_source = source
		rmh_source_info = info
	else
		rmh_source = null
		rmh_source_info = null
		rmh_signatures = null
	updateinfolinks()
	return TRUE

/// Notifies open writers and readers that the page text changed.
/obj/item/paper/proc/rmh_page_changed()
	rmh_revision++
	for(var/mob/user as anything in rmh_writers)
		var/datum/rmh_paper_writer/writer = rmh_writers[user]
		writer.rebuild_preview()
		SStgui.update_uis(writer)
	SStgui.update_uis(src)
	if(istype(loc, /obj/item/manuscript))
		var/obj/item/manuscript/manuscript = loc
		manuscript.update_pages()

/datum/rmh_paper_writer
	var/obj/item/paper/paper
	var/mob/user
	/// RMH_WRITE_APPEND or RMH_WRITE_EDIT.
	var/mode = RMH_WRITE_APPEND
	/// Raw draft as typed, html-encoded. In edit mode, the whole page.
	var/draft = ""
	/// "end" or a field number as text.
	var/target = "end"
	/// Client sequence of the draft the preview was built from.
	var/preview_seq = 0
	/// Page HTML with the draft marked, as last sent to the client.
	var/preview_html = ""
	/// Increments on every write, so the client resets its text box.
	var/revision = 0
	/// Page revision the edit started from; a change since voids the edit.
	var/edit_base = 0

/datum/rmh_paper_writer/New(obj/item/paper/paper, mob/user)
	. = ..()
	src.paper = paper
	src.user = user
	rebuild_preview()

/datum/rmh_paper_writer/Destroy()
	SStgui.close_uis(src)
	if(paper)
		LAZYREMOVE(paper.rmh_writers, user)
	paper = null
	user = null
	return ..()

/datum/rmh_paper_writer/proc/set_target(new_target)
	new_target = "[new_target]"
	var/field = text2num(new_target)
	if(new_target != "end" && (!field || field < 1 || field > min(paper.fields, 15)))
		new_target = "end"
	if(target != new_target)
		target = new_target
		rebuild_preview()

/// Switches between adding text and editing the page. FALSE if refused.
/datum/rmh_paper_writer/proc/set_mode(new_mode)
	if(new_mode != RMH_WRITE_EDIT)
		new_mode = RMH_WRITE_APPEND
	if(new_mode == RMH_WRITE_EDIT && paper.rmh_edit_block(user))
		return FALSE
	if(new_mode == RMH_WRITE_EDIT && mode != RMH_WRITE_EDIT)
		edit_base = paper.rmh_revision
	mode = new_mode
	return TRUE

/// Draft parsed the way it would be written, or null.
/datum/rmh_paper_writer/proc/draft_html()
	if(!length(draft))
		return null
	var/obj/item/tool = paper.rmh_writer_tool(user)
	var/saved_fields = paper.fields
	if(mode == RMH_WRITE_EDIT)
		var/text = paper.rmh_drop_signature_tokens(draft, paper.rmh_edit_text())
		. = length(trimtext(html_decode(text))) ? paper.rmh_render(text, tool, user) : null
	else
		. = paper.rmh_render(paper.rmh_drop_signature_tokens(draft), tool, user)
	paper.fields = saved_fields

/datum/rmh_paper_writer/proc/rebuild_preview()
	var/html = draft_html()
	if(mode == RMH_WRITE_EDIT)
		preview_html = html || ""
	else
		preview_html = paper.rmh_compose(html ? "<span class='RmhPage__draft'>[html]</span>" : null, target)

/datum/rmh_paper_writer/ui_host(mob/user)
	return istype(paper.loc, /obj/item/manuscript) ? paper.loc : paper

/datum/rmh_paper_writer/ui_state(mob/user)
	return GLOB.rmh_reach_state

/datum/rmh_paper_writer/ui_status(mob/user, datum/ui_state/state)
	if(QDELETED(paper) || user != src.user || !paper.rmh_can_write(user))
		return UI_CLOSE
	return ..()

/datum/rmh_paper_writer/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "RmhPaperWriter", paper.name)
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/rmh_paper_writer/ui_close(mob/user)
	. = ..()
	if(!QDELETED(src))
		qdel(src)

/datum/rmh_paper_writer/ui_data(mob/user)
	var/list/signatures = list()
	for(var/number in 1 to LAZYLEN(paper.rmh_signatures))
		signatures += list(list("token" = "%s#[number]", "name" = paper.rmh_signatures[number]))
	return list(
		"language" = get_preferred_ui_language(user),
		"page_kind" = paper.page_kind,
		"page_html" = preview_html,
		"mode" = mode,
		"draft" = html_decode(draft),
		"target" = target,
		"fields" = min(paper.fields, 15),
		"has_tool" = !!paper.rmh_writer_tool(user),
		"preview_seq" = preview_seq,
		"revision" = revision,
		"edit_block" = paper.rmh_edit_block(user),
		"edit_text" = html_decode(paper.rmh_edit_text()),
		"signatures" = signatures,
		"max_draft" = RMH_WRITER_MAX_DRAFT,
	)

/// Html-encoded draft from a client parameter.
/datum/rmh_paper_writer/proc/clean_draft(raw)
	if(!istext(raw))
		return ""
	return html_encode(copytext_char(raw, 1, RMH_WRITER_MAX_DRAFT + 1))

/datum/rmh_paper_writer/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	switch(action)
		if("update_draft")
			var/seq = text2num("[params["seq"]]")
			if(!isnum(seq) || seq <= preview_seq)
				return FALSE // An older preview request, answered already.
			preview_seq = round(seq)
			if(!set_mode(params["mode"]))
				set_mode(RMH_WRITE_APPEND)
				draft = ""
				revision++
			else
				draft = clean_draft(params["draft"])
			set_target(params["target"])
			rebuild_preview()
			return TRUE
		if("write")
			return write(params)
		if("help")
			paper.openhelp(user)
			return FALSE
		if("close")
			ui.close()
			return FALSE
	return FALSE

/// Ends a write: the text box starts over in the add mode.
/datum/rmh_paper_writer/proc/reset_draft()
	mode = RMH_WRITE_APPEND
	draft = ""
	revision++
	rebuild_preview()

/// Writes the draft the client measured. Refuses stale or oversized pages.
/datum/rmh_paper_writer/proc/write(list/params)
	var/obj/item/tool = paper.rmh_writer_tool(user)
	if(!tool)
		to_chat(user, span_warning("I need a feather or a thorn in hand to write."))
		return TRUE
	// The client measured the preview of this exact draft and target.
	if(text2num("[params["seq"]]") != preview_seq || clean_draft(params["draft"]) != draft || "[params["target"]]" != target || "[params["mode"]]" != mode)
		rebuild_preview()
		return TRUE
	if(!params["fits"])
		to_chat(user, span_warning("There is too much text on the page. Shorten it or move it on."))
		return TRUE
	var/editing = mode == RMH_WRITE_EDIT
	if(editing && (paper.rmh_revision != edit_base || paper.rmh_edit_block(user)))
		to_chat(user, span_warning("The page changed while I was correcting it."))
		reset_draft()
		return TRUE
	if(!editing && !length(trimtext(html_decode(draft))))
		return TRUE
	var/html = draft_html()
	if(rmh_page_breaks(editing ? html : paper.rmh_compose(html, target)) > paper.max_page_breaks)
		to_chat(user, span_warning("There is too much text on the page. Shorten it or move it on."))
		return TRUE
	if(editing)
		log_paper("[key_name(user)] rewrote paper [REF(paper)] from [paper.rmh_edit_text()] to [draft]")
		if(!paper.rmh_replace_text(draft, tool, user))
			return TRUE
	else
		log_paper("[key_name(user)] writing to paper [draft]")
		if(!paper.rmh_append_text(draft, tool, user, target))
			return TRUE
	playsound(paper, 'sound/items/write.ogg', 100, FALSE)
	paper.update_appearance(UPDATE_ICON_STATE | UPDATE_NAME)
	draft = ""
	mode = RMH_WRITE_APPEND
	revision++
	paper.rmh_page_changed()
	return TRUE

#undef RMH_PAGE_SHEET
#undef RMH_PAGE_SCROLL
#undef RMH_WRITER_MAX_DRAFT
#undef RMH_WRITE_APPEND
#undef RMH_WRITE_EDIT
#undef RMH_EDIT_LEGACY
#undef RMH_EDIT_SIGNED
