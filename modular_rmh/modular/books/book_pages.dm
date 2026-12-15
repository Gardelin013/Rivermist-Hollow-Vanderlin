// RMH: books keep their pages apart, one per sheet they were bound from, and
// read in the page reader (page_reader.dm) like a manuscript.
//
// A player book bound from a manuscript, or printed from an archive entry
// that has "pages", is shown page by page exactly as written. Older books,
// the house books in strings/books and archive entries with only "text", are
// one long text; the reader splits it into pages of the same size.

/// Most pages an archived book may have.
#define RMH_ARCHIVE_MAX_PAGES 64

/obj/item/book/playerbook
	/// Page HTML, one per sheet, or null for a book of one long text.
	var/list/player_book_pages

/// Page HTML of every sheet of the manuscript, in order.
/obj/item/manuscript/proc/rmh_page_html()
	. = list()
	for(var/obj/item/paper/page as anything in pages)
		. += page.info || ""

/// A page list from an archive entry or a manuscript, or null if it has none.
/proc/rmh_archive_pages(list/raw)
	if(!islist(raw) || !length(raw))
		return null
	. = list()
	for(var/page in raw)
		if(length(.) >= RMH_ARCHIVE_MAX_PAGES)
			break
		. += istext(page) ? page : ""

/// Page HTML of the book, one per page, or null if it is one long text.
/obj/item/book/proc/rmh_reader_pages()
	return null

/obj/item/book/playerbook/rmh_reader_pages()
	return player_book_pages

/// The long text of a book without pages of its own.
/obj/item/book/proc/rmh_legacy_html()
	return jointext(pages, "<br>")

/obj/item/book/playerbook/rmh_legacy_html()
	return player_book_text

/obj/item/book/proc/rmh_reader_author()
	return author

/obj/item/book/playerbook/rmh_reader_author()
	return player_book_author

#undef RMH_ARCHIVE_MAX_PAGES
