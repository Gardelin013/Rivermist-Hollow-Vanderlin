// RMH: page writer helpers and the pen markup it relies on.
#if defined(UNIT_TESTS) || defined(SPACEMAN_DMM)
/datum/unit_test/rmh_pen_markup
/datum/unit_test/rmh_pen_markup/Run()
	var/numbered = parsemarkdown("1. first\n2. second\nafter")
	TEST_ASSERT(findtext(numbered, "<ol><li>first</li>"), "A numbered list did not open: [numbered]")
	TEST_ASSERT(findtext(numbered, "<li>second</li>"), "The second numbered item is missing: [numbered]")
	TEST_ASSERT(findtext(numbered, "</ol>after"), "The numbered list was not closed before plain text: [numbered]")
	var/coloured = parsemarkdown("-=862F20red\nink=- plain")
	TEST_ASSERT(findtext(coloured, "<font color='#862F20'>red"), "A colour block was not parsed: [coloured]")
	TEST_ASSERT(findtext(coloured, "ink</font> plain"), "A colour block did not close: [coloured]")
	var/not_hex = parsemarkdown("-=zz\"><=- text")
	TEST_ASSERT(!findtext(not_hex, "<font color"), "A non-hex colour was accepted: [not_hex]")
	var/gothic = rmh_apply_fonts(parsemarkdown("-~gothic~old\nwords~- plain"))
	TEST_ASSERT(findtext(gothic, "<span class=\"rmh-font rmh-font-gothic\">old<br>words</span> plain"), "A face block was not parsed: [gothic]")
	var/unknown = rmh_apply_fonts("-~comic~text~-")
	TEST_ASSERT_EQUAL(unknown, "-~comic~text~-", "An unknown face was accepted.")
	var/centred = rmh_apply_aligns(parsemarkdown("-@center@Title\nline@-\nrest"))
	TEST_ASSERT(findtext(centred, "<div class=\"rmh-align rmh-align-center\">Title<br>line</div>rest"), "An alignment block was not parsed: [centred]")
	var/sideways = rmh_apply_aligns("-@left2@text@-")
	TEST_ASSERT_EQUAL(sideways, "-@left2@text@-", "An unknown alignment was accepted.")

/datum/unit_test/rmh_page_compose
/datum/unit_test/rmh_page_compose/Run()
	var/obj/item/paper/sheet = allocate(/obj/item/paper)
	sheet.info = "Name: <span class=\"paper_field\"></span>; age: <span class=\"paper_field\"></span>."
	sheet.fields = 2
	TEST_ASSERT_EQUAL(sheet.rmh_compose("X", "end"), sheet.info + "X", "Writing at the end did not append.")
	TEST_ASSERT_EQUAL(sheet.rmh_compose("Ann", "1"), "Name: <span class=\"paper_field\">Ann</span>; age: <span class=\"paper_field\"></span>.", "Field 1 got the text in the wrong place.")
	TEST_ASSERT_EQUAL(sheet.rmh_compose("30", "2"), "Name: <span class=\"paper_field\"></span>; age: <span class=\"paper_field\">30</span>.", "Field 2 got the text in the wrong place.")
	TEST_ASSERT_EQUAL(sheet.rmh_compose("Y", "7"), sheet.info + "Y", "A missing field did not fall back to the end.")
	TEST_ASSERT_EQUAL(sheet.rmh_compose(null, "end"), sheet.info, "An empty draft changed the page.")
	TEST_ASSERT_EQUAL(rmh_page_breaks("a<br>b<BR/><hr><li>c<h2>d</h2><center>e</center><b>no</b>"), 6, "Page breaks were miscounted.")
	var/obj/item/paper/scroll/scroll = allocate(/obj/item/paper/scroll)
	TEST_ASSERT(scroll.max_page_breaks > sheet.max_page_breaks, "A scroll is not taller than a sheet.")

/datum/unit_test/rmh_page_edit
/datum/unit_test/rmh_page_edit/Run()
	var/mob/ann = allocate(/mob)
	ann.real_name = "Ann"
	var/mob/bob = allocate(/mob)
	bob.real_name = "Bob"
	var/obj/item/paper/sheet = allocate(/obj/item/paper)
	TEST_ASSERT(sheet.rmh_append_text("Name: %f", null, ann), "Text was not written.")
	TEST_ASSERT(sheet.rmh_append_text("Ann %s", null, ann, "1"), "A field was not filled.")
	TEST_ASSERT_EQUAL(sheet.rmh_edit_text(), "Name: Ann %s#1", "A filled field did not become text of the page.")
	TEST_ASSERT_NULL(sheet.rmh_edit_block(ann), "The signer could not correct her own page.")
	TEST_ASSERT_EQUAL(sheet.rmh_edit_block(bob), "signed", "Someone else could correct a signed page.")
	TEST_ASSERT(sheet.rmh_append_text(" %s#1", null, bob), "Text with a copied signature was not written.")
	TEST_ASSERT(findtext(sheet.rmh_source, " %s&#35;1"), "A copied signature token was kept: [sheet.rmh_source]")
	TEST_ASSERT(sheet.rmh_replace_text("New %s#1 %s#1", null, ann), "The page was not corrected.")
	TEST_ASSERT_EQUAL(sheet.rmh_source, "New %s#1 %s&#35;1", "A signature could be doubled by an edit.")
	TEST_ASSERT(findtext(sheet.info, "<span class=\"rmh-signature\">Ann</span>"), "A kept signature was not drawn: [sheet.info]")
	var/obj/item/paper/forged = allocate(/obj/item/paper)
	var/fake_face = forged.rmh_render(html_encode("-~signature~x~-"), null, bob)
	TEST_ASSERT(!findtext(fake_face, "rmh-signature"), "Pen markup chose the signature face: [fake_face]")
	var/fake_script = forged.rmh_render(html_encode("-~script~*Ann*~-"), null, bob)
	TEST_ASSERT(!findtext(fake_script, "rmh-signature"), "Pen markup drew a signature: [fake_script]")
	TEST_ASSERT(sheet.rmh_append_text(" -~script~*Ann*~-", null, bob), "Script text was not written.")
	TEST_ASSERT_EQUAL(length(splittext(sheet.info, "rmh-signature")), 2, "A forged name was drawn as a signature: [sheet.info]")
	TEST_ASSERT(sheet.rmh_replace_text("", null, ann), "The page was not erased.")
	TEST_ASSERT_NULL(sheet.info, "An erased page kept text.")
	TEST_ASSERT_NULL(sheet.rmh_edit_block(bob), "An erased page stayed locked.")
	var/obj/item/paper/legacy = allocate(/obj/item/paper)
	legacy.info = "Written elsewhere."
	TEST_ASSERT_EQUAL(legacy.rmh_edit_block(ann), "legacy", "Text from elsewhere could be corrected.")

/datum/unit_test/rmh_archive_entries
/datum/unit_test/rmh_archive_entries/Run()
	var/list/book_entry = rmh_make_entry("Tales", "Ann", "ann", "book1", "Thesis", list("<b>one</b>", "two"))
	TEST_ASSERT_EQUAL(book_entry["format"], 2, "A paged entry is not of format 2.")
	TEST_ASSERT_EQUAL(rmh_entry_kind(book_entry), "book", "A book entry is not a book.")
	TEST_ASSERT_EQUAL(length(book_entry["pages"]), 2, "The pages of a book entry were lost.")
	TEST_ASSERT_EQUAL(book_entry["text"], "<b>one</b>\ntwo", "Old readers do not get the pages as one text.")
	var/list/old_entry = rmh_make_entry("Old", "Bob", "bob", "book1", "Thesis", null, "book", "long text")
	TEST_ASSERT_NULL(old_entry["format"], "A book of one text was given a format.")
	TEST_ASSERT_EQUAL(rmh_entry_kind(list("text" = "x")), "book", "An old entry is not a book.")
	var/list/many = list()
	for(var/i in 1 to 80)
		many += "page [i]"
	TEST_ASSERT_EQUAL(length(rmh_archive_pages(many)), 64, "The page cap of the archive does not hold.")
	TEST_ASSERT_NULL(rmh_archive_pages(list()), "An empty page list was archived.")

	var/obj/item/book/playerbook/book = rmh_print_entry(book_entry, run_loc_floor_bottom_left)
	allocated += book
	TEST_ASSERT(istype(book), "A book entry did not print as a book.")
	TEST_ASSERT_EQUAL(length(book.rmh_reader_pages()), 2, "A printed book lost its pages.")
	TEST_ASSERT_EQUAL(book.name, "Tales", "A printed book lost its title.")

	var/list/scroll_entry = rmh_make_entry("Fable", "Ann", "ann", "scroll", "Myths & Tales", list("Once upon a time"), "scroll")
	var/obj/item/paper/scroll/scroll = rmh_print_entry(scroll_entry, run_loc_floor_bottom_left)
	allocated += scroll
	TEST_ASSERT(istype(scroll), "A scroll entry did not print as a scroll.")
	TEST_ASSERT_EQUAL(scroll.info, "Once upon a time", "A printed scroll lost its text.")
	TEST_ASSERT(!scroll.writable, "A printed scroll can be written on.")

/datum/unit_test/rmh_private_entries
/datum/unit_test/rmh_private_entries/Run()
	var/owner = "rmhunittestowner"
	var/stranger = "rmhunitteststranger"
	fdel(rmh_private_dir(owner))
	fdel(rmh_private_dir(stranger))
	var/list/entry = rmh_make_entry("My Diary", "Ann", owner, "book1", "Thesis", list("dear diary"))
	rmh_private_save(owner, entry)
	var/list/titles = rmh_private_titles(owner)
	TEST_ASSERT_EQUAL(length(titles), 1, "A private entry was not kept.")
	TEST_ASSERT_EQUAL(rmh_private_load(owner, titles[1])?["visibility"], "private", "A private entry is not marked private.")
	TEST_ASSERT_NULL(rmh_private_load(stranger, titles[1]), "Someone else could load a private entry.")
	TEST_ASSERT(!rmh_private_delete(stranger, titles[1]), "Someone else could delete a private entry.")
	TEST_ASSERT(!(titles[1] in SSlibrarian.get_player_book_titles()), "A private entry reached the shelves.")
	TEST_ASSERT_NULL(rmh_private_load(owner, "../[LOWER_TEXT(owner)]"), "A path outside the title list was loaded.")
	rmh_private_save(owner, entry)
	TEST_ASSERT_EQUAL(length(rmh_private_titles(owner)), 1, "Two private entries got the same title.")
	TEST_ASSERT(rmh_private_delete(owner, titles[1]), "The owner could not delete a private entry.")
	TEST_ASSERT_EQUAL(length(rmh_private_titles(owner)), 0, "A deleted private entry is still listed.")
	fdel(rmh_private_dir(owner))
	fdel(rmh_private_dir(stranger))
#endif
