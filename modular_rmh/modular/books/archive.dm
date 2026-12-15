// RMH: the printing press archive keeps books and scrolls page by page, and
// keeps private entries apart for each player.
//
// Entries of format 2 have "pages" (one HTML per sheet) and "kind" ("book"
// or "scroll"); entries without "format" are older books of one "text".
// A private entry lives in data/player_generated_books/private/<ckey>/ with a
// title list of its own, so shelves and the archive search never see it, and
// only its owner can print it. Admins see and delete private entries in the
// Manage Books panel.

#define RMH_ENTRY_BOOK "book"
#define RMH_ENTRY_SCROLL "scroll"
#define RMH_PRIVATE_DIR "data/player_generated_books/private"
#define RMH_PRIVATE_TITLES "_book_titles"
/// Most private entries one player may keep.
#define RMH_PRIVATE_LIMIT 20

/// Categories a manuscript or a scroll can be signed with and searched by.
GLOBAL_LIST_INIT(rmh_book_categories, list("Apocrypha & Grimoires", "Myths & Tales", "Legends & Accounts", "Thesis", "Romance & Scandal"))

/// Kind of an archive entry; older entries are books.
/proc/rmh_entry_kind(list/entry)
	return entry?["kind"] == RMH_ENTRY_SCROLL ? RMH_ENTRY_SCROLL : RMH_ENTRY_BOOK

/// A new archive entry: of format 2 if it has pages, else of one long text.
/proc/rmh_make_entry(title, author, author_ckey, icon, category, list/page_list, kind = RMH_ENTRY_BOOK, text)
	var/list/entry = list(
		"book_title" = "[title]",
		"author" = "[author]",
		"author_ckey" = "[author_ckey]",
		"icon" = "[icon]",
		"category" = "[category]",
		"text" = "[text]",
	)
	var/list/archived = rmh_archive_pages(page_list)
	if(archived)
		entry["format"] = 2
		entry["kind"] = kind == RMH_ENTRY_SCROLL ? RMH_ENTRY_SCROLL : RMH_ENTRY_BOOK
		entry["pages"] = archived
		// Readers of the old format see the pages as one text.
		entry["text"] = jointext(archived, "\n")
	return entry

/// Folder of a player's private entries, or null for no ckey.
/proc/rmh_private_dir(player_ckey)
	player_ckey = ckey(player_ckey)
	if(!player_ckey)
		return null
	return "[RMH_PRIVATE_DIR]/[player_ckey]/"

/// Decoded JSON of a file. A file that is not valid JSON runtimes here and gives null.
/proc/rmh_private_decode(path)
	return json_decode(file2text(path))

/// File names of a player's private entries, in the order they were saved.
/proc/rmh_private_titles(player_ckey)
	var/dir = rmh_private_dir(player_ckey)
	if(!dir || !fexists("[dir][RMH_PRIVATE_TITLES].json"))
		return list()
	var/list/titles = rmh_private_decode("[dir][RMH_PRIVATE_TITLES].json")
	return islist(titles) ? titles : list()

/proc/rmh_private_write_titles(player_ckey, list/titles)
	var/dir = rmh_private_dir(player_ckey)
	fdel("[dir][RMH_PRIVATE_TITLES].json")
	text2file(json_encode(titles), "[dir][RMH_PRIVATE_TITLES].json")

/// A private entry of the player, or null.
/proc/rmh_private_load(player_ckey, filename)
	filename = "[filename]" // Only names from the title list are used, so the path is safe.
	if(!filename || filename == RMH_PRIVATE_TITLES || !(filename in rmh_private_titles(player_ckey)))
		return null
	var/path = "[rmh_private_dir(player_ckey)][filename].json"
	if(!fexists(path))
		return null
	var/list/entry = rmh_private_decode(path)
	return islist(entry) ? entry : null

/// Saves a private entry; returns the message for the player.
/proc/rmh_private_save(player_ckey, list/entry)
	var/dir = rmh_private_dir(player_ckey)
	if(!dir)
		return "The press does not know whose entry this is."
	var/filename = url_encode(entry["book_title"])
	if(!filename || LOWER_TEXT(filename) == LOWER_TEXT(RMH_PRIVATE_TITLES))
		return "What a stupid name for an entry."
	var/list/titles = rmh_private_titles(player_ckey)
	// Titles differing only by case share a file on some disks, and text2file appends.
	for(var/existing in titles)
		if(LOWER_TEXT("[existing]") == LOWER_TEXT(filename))
			return "You already keep an entry by this title."
	if(fexists("[dir][filename].json"))
		return "You already keep an entry by this title."
	if(length(titles) >= RMH_PRIVATE_LIMIT)
		return "You keep [RMH_PRIVATE_LIMIT] private entries already. Delete one first."
	entry["visibility"] = "private"
	text2file(json_encode(entry), "[dir][filename].json")
	titles += filename
	rmh_private_write_titles(player_ckey, titles)
	log_game("[player_ckey] saved the private entry [entry["book_title"]]")
	message_admins("Book [html_encode(entry["book_title"])] has been saved as a private entry by [player_ckey]([html_encode(entry["author"])])")
	return "The entry is kept for you alone."

/// Deletes a private entry of the player. TRUE if it was there.
/proc/rmh_private_delete(player_ckey, filename)
	filename = "[filename]" // Only names from the title list are used, so the path is safe.
	var/list/titles = rmh_private_titles(player_ckey)
	if(!filename || !(filename in titles))
		return FALSE
	fdel("[rmh_private_dir(player_ckey)][filename].json")
	titles -= filename
	rmh_private_write_titles(player_ckey, titles)
	log_game("[player_ckey] deleted the private entry [filename]")
	return TRUE

// Admin management of private entries, in the Manage Books panel.

/// Table rows of every private entry on the server, with View and Delete links.
/client/proc/rmh_admin_private_table()
	var/dat = "<h3>Private entries</h3>"
	dat += "<table style='border-collapse: separate; border-spacing: 0 10px; width: 100%;'><tr>"
	for(var/header in list("Owner", "Title", "Author", "Category", "Kind", "Actions"))
		dat += "<th style='padding: 10px 15px; text-align: left; color: #c72222;'>[header]</th>"
	dat += "</tr>"
	var/listed = 0
	for(var/owner_dir in flist("[RMH_PRIVATE_DIR]/"))
		if(copytext(owner_dir, -1) != "/")
			continue
		var/owner = ckey(copytext(owner_dir, 1, -1))
		for(var/filename in rmh_private_titles(owner))
			var/list/entry = rmh_private_load(owner, filename)
			if(!entry)
				continue
			listed++
			var/link = "owner=[owner];id=[url_encode(filename)]"
			dat += "<tr>"
			dat += "<td style='padding: 12px 15px;'>[owner]</td>"
			dat += "<td style='padding: 12px 15px;'>[html_encode(entry["book_title"])]</td>"
			dat += "<td style='padding: 12px 15px;'>[html_encode(entry["author"])]</td>"
			dat += "<td style='padding: 12px 15px;'>[html_encode(entry["category"])]</td>"
			dat += "<td style='padding: 12px 15px;'>[rmh_entry_kind(entry)]</td>"
			dat += "<td style='padding: 12px 15px;'>"
			dat += "<a href='byond://?src=[REF(src)];rmh_private_admin=view;[link]' style='margin-right: 10px;'>View</a>"
			dat += "<a href='byond://?src=[REF(src)];rmh_private_admin=delete;[link]'>Delete</a>"
			dat += "</td></tr>"
	if(!listed)
		dat += "<tr><td colspan='6' style='padding: 20px; text-align: center;'>No private entries found</td></tr>"
	dat += "</table>"
	return dat

/// View and Delete links of the private entry table; the caller checks admin rights.
/client/proc/rmh_admin_private_topic(list/href_list)
	var/owner = ckey(href_list["owner"])
	var/filename = href_list["id"]
	var/list/entry = rmh_private_load(owner, filename)
	if(!entry)
		to_chat(src, span_warning("Private entry not found!"))
		return
	switch(href_list["rmh_private_admin"])
		if("view")
			var/list/pages = rmh_archive_pages(entry["pages"])
			show_book_content(null, list("book_title" = entry["book_title"], "text" = pages ? jointext(pages, "<hr>") : entry["text"]))
		if("delete")
			var/title = entry["book_title"]
			if(alert("Are you sure you want to delete the private entry '[title]' of [owner]?", "Confirm Deletion", "Yes", "No") != "Yes" || !holder)
				return
			if(rmh_private_delete(owner, filename))
				log_admin("[key_name(src)] has deleted the private entry '[title]' of [owner]")
				message_admins("[key_name_admin(src)] has deleted the private entry '[html_encode(title)]' of [owner]")
			manage_books()

/// Fills a player book from an archive entry.
/obj/item/book/playerbook/proc/rmh_load_entry(list/entry)
	player_book_content = entry
	player_book_title = entry["book_title"]
	player_book_author = entry["author"]
	player_book_author_ckey = entry["author_ckey"]
	player_book_icon = entry["icon"] || "basic_book"
	player_book_text = entry["text"]
	player_book_pages = rmh_archive_pages(entry["pages"])
	category = entry["category"]
	update_book_data()

/// A printed copy of an archive entry: a book, or a scroll that can not be written on.
/proc/rmh_print_entry(list/entry, atom/location)
	if(!islist(entry) || !entry["book_title"])
		return null
	if(rmh_entry_kind(entry) == RMH_ENTRY_SCROLL)
		var/obj/item/paper/scroll/scroll = new(location)
		var/list/scroll_pages = rmh_archive_pages(entry["pages"])
		scroll.info = scroll_pages ? scroll_pages[1] : entry["text"]
		scroll.writable = FALSE
		scroll.rmh_title = entry["book_title"]
		scroll.rmh_author = entry["author"]
		scroll.rmh_category = entry["category"]
		scroll.updateinfolinks()
		scroll.update_appearance(UPDATE_ICON_STATE | UPDATE_NAME)
		return scroll
	return new /obj/item/book/playerbook(location, FALSE, null, null, null, null, entry)

// Signed scrolls.

/obj/item/paper/scroll
	/// Title, author and category given with a feather, for the archive.
	var/rmh_title
	var/rmh_author
	var/rmh_category
	/// Who signed the scroll.
	var/rmh_signer_ckey

/obj/item/paper/scroll/update_name()
	. = ..()
	if(open && rmh_title && !mailer && type == /obj/item/paper/scroll)
		name = "scroll - [rmh_title]"

/obj/item/paper/scroll/examine(mob/user)
	. = ..()
	if(rmh_title)
		. += span_info("\"[rmh_title]\" by [rmh_author], [rmh_category].")

/// Right click with a feather gives a written scroll its title, author and category.
/obj/item/paper/scroll/item_interaction_secondary(mob/living/user, obj/item/tool, list/modifiers)
	if(type != /obj/item/paper/scroll || !istype(tool, /obj/item/natural/feather) || user.cmode)
		return ..()
	if(!open || !info)
		to_chat(user, span_warning("I can only title a scroll that is open and written on."))
		return ITEM_INTERACT_BLOCKING
	if(!writable)
		to_chat(user, span_warning("This copy is already titled."))
		return ITEM_INTERACT_BLOCKING
	var/new_title = dd_limittext(SANITIZE_HEAR_MESSAGE(input(user, "Enter the title of the scroll:") as text|null), MAX_CHARTER_LEN)
	var/new_author = dd_limittext(SANITIZE_HEAR_MESSAGE(input(user, "Enter the author's name:") as text|null), MAX_CHARTER_LEN)
	var/new_category = input(user, "Select the category of the scroll:") as null|anything in GLOB.rmh_book_categories
	if(QDELETED(src) || !user.is_holding(tool) || !user.Adjacent(src))
		return ITEM_INTERACT_BLOCKING
	if(!new_title || !new_author || !new_category)
		to_chat(user, span_notice("You must fill out all fields to title the scroll."))
		return ITEM_INTERACT_BLOCKING
	rmh_title = new_title
	rmh_author = new_author
	rmh_category = new_category
	rmh_signer_ckey = user.ckey
	update_appearance(UPDATE_NAME)
	to_chat(user, span_notice("You have titled the scroll."))
	return ITEM_INTERACT_SUCCESS

// The printing press.

/// Archive entry for a manuscript, a player book or a titled scroll, or a reason it has none.
/obj/machinery/printingpress/proc/rmh_entry_for(obj/item/item, mob/user)
	if(istype(item, /obj/item/manuscript))
		var/obj/item/manuscript/manuscript = item
		if(!manuscript.written)
			return "This manuscript has yet to be authored and titled. You'll need to do so before uploading it."
		return rmh_make_entry(manuscript.name, manuscript.author, manuscript.ckey, manuscript.select_icon, manuscript.category, manuscript.rmh_page_html())
	if(istype(item, /obj/item/book/playerbook))
		var/obj/item/book/playerbook/book = item
		return rmh_make_entry(book.player_book_title, book.player_book_author, book.player_book_author_ckey, book.player_book_icon, book.category, book.player_book_pages, RMH_ENTRY_BOOK, book.player_book_text)
	if(item.type == /obj/item/paper/scroll)
		var/obj/item/paper/scroll/scroll = item
		if(!scroll.info)
			return "There is nothing written on this scroll."
		if(!scroll.rmh_title)
			return "Title the scroll with a feather (right click) before uploading it."
		return rmh_make_entry(scroll.rmh_title, scroll.rmh_author, scroll.rmh_signer_ckey || user.ckey, "scroll", scroll.rmh_category, list(scroll.info), RMH_ENTRY_SCROLL)
	return null

/// Offers to keep an item in the public archive or as a private entry.
/// TRUE if the item was one the archive takes.
/obj/machinery/printingpress/proc/rmh_offer_upload(mob/user, obj/item/item)
	var/list/entry = rmh_entry_for(item, user)
	if(isnull(entry))
		return FALSE
	if(!islist(entry))
		to_chat(user, span_notice(entry))
		return TRUE
	var/choice = tgui_alert(user, "Where should [src] keep \"[entry["book_title"]]\"?", "Archive", list("Public archive", "Private entry", "Cancel"))
	if(QDELETED(item) || !user.is_holding(item) || !user.Adjacent(src))
		return TRUE
	switch(choice)
		if("Public archive")
			var/result = SSlibrarian.playerbook2file(entry["text"], entry["book_title"], entry["author"], entry["author_ckey"], entry["icon"], entry["category"], entry["pages"], entry["kind"])
			SSlibrarian.update_books()
			to_chat(user, span_info(result))
		if("Private entry")
			to_chat(user, span_info(rmh_private_save(user.ckey, entry)))
		else
			to_chat(user, span_notice("You decide not to upload [item]."))
	return TRUE

/// The player's private entries, with print and delete links.
/obj/machinery/printingpress/proc/rmh_show_private(mob/user)
	var/list/titles = rmh_private_titles(user.ckey)
	var/dat = "<h3>My private entries</h3>"
	dat += "<p>[length(titles)] of [RMH_PRIVATE_LIMIT]. Only you can print or delete them; a printed copy can be read by anyone who holds it.</p>"
	if(!length(titles))
		dat += "<p>You keep no private entries yet. Give the press a titled manuscript, book or scroll and choose a private entry.</p>"
	else
		dat += "<table style='width: 100%;'><tr><th>Title</th><th>Kind</th><th></th></tr>"
		for(var/filename in titles)
			var/list/entry = rmh_private_load(user.ckey, filename)
			if(!entry)
				continue
			var/link = url_encode(filename)
			dat += "<tr><td>[html_encode(entry["book_title"])]</td><td>[rmh_entry_kind(entry)]</td>"
			dat += "<td><a href='byond://?src=[REF(src)];rmh_private_print=[link]'>Print</a> "
			dat += "<a href='byond://?src=[REF(src)];rmh_private_delete=[link]'>Delete</a></td></tr>"
		dat += "</table>"
	var/datum/browser/popup = new(user, "rmh_private_entries", "My private entries", 460, 500)
	popup.set_content(dat)
	popup.open()

/obj/machinery/printingpress/Topic(href, href_list)
	if(href_list["rmh_private_print"] || href_list["rmh_private_delete"])
		if(printing || !usr.Adjacent(src))
			return
		if(href_list["rmh_private_delete"])
			var/filename = href_list["rmh_private_delete"]
			var/list/entry = rmh_private_load(usr.ckey, filename)
			if(entry && tgui_alert(usr, "Delete \"[entry["book_title"]]\" for good?", "My private entries", list("Delete", "Keep")) == "Delete")
				rmh_private_delete(usr.ckey, filename)
			rmh_show_private(usr)
			return
		if(output_item)
			to_chat(usr, span_warning("There is a finished product in [src]. Use an empty hand to retrieve it."))
			return
		if(!has_paper)
			to_chat(usr, span_warning("[src] requires a blank piece of paper to print."))
			return
		if(!rmh_private_load(usr.ckey, href_list["rmh_private_print"]))
			to_chat(usr, span_notice("This entry doesn't exist."))
			return
		start_printing(usr, "rmh_private", href_list["rmh_private_print"])
		return
	return ..()

/// Prints a private entry of the user; called by start_printing.
/obj/machinery/printingpress/proc/rmh_print_private(mob/user, filename)
	var/list/entry = rmh_private_load(user?.ckey, filename)
	output_item = rmh_print_entry(entry, src)
	if(output_item)
		visible_message(span_notice("[src] hums as it produces [output_item.name]."))
	else
		visible_message(span_warning("[src] smears ink across the paper, the entry has gone from the archive."))

/// Prints a public archive entry: a book, or a scroll for a scroll entry.
/obj/machinery/printingpress/proc/rmh_print_public(mob/user, filename)
	var/list/entry = SSlibrarian.file2playerbook(filename)
	output_item = rmh_print_entry(entry, src)

#undef RMH_ENTRY_BOOK
#undef RMH_ENTRY_SCROLL
#undef RMH_PRIVATE_DIR
#undef RMH_PRIVATE_TITLES
#undef RMH_PRIVATE_LIMIT
