// RMH: pictures of the book reader and the sheet writer. They come from the
// "book", "scrap" and "scroll" states of icons/roguetown/hud/read.dmi; the
// book is tinted from grey to parchment.
/datum/asset/simple/rmh_books
	assets = list(
		"rmh_book_spread.webp" = 'modular_rmh/icons/books/rmh_book_spread.webp',
		"rmh_page_sheet.webp" = 'modular_rmh/icons/books/rmh_page_sheet.webp',
		"rmh_page_scroll.webp" = 'modular_rmh/icons/books/rmh_page_scroll.webp',
	)

/obj/item/paper/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/rmh_books))

/obj/item/manuscript/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/rmh_books))

/obj/item/book/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/rmh_books))

/datum/rmh_paper_writer/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/rmh_books))
