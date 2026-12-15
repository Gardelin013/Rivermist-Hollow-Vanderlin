// RMH: faces a writer may choose for parts of a page. Pen markup
// -~key~text~- draws the text in the face `key`. Only faces shipped with the
// game and able to write Cyrillic are offered, so every reader lays the page
// out exactly as the writer measured it.
//
// The datums put the font files into the shared tgui assets; their faces are
// declared in interface/fonts/fonts.css and styled in RmhBook.scss
// (.rmh-font-<key>), where the toolbar of the writer lists them too.

/datum/font/rmh_gutenberg
	name = "ALOT Gutenberg B"
	font_family = 'interface/fonts/ALOT Gutenberg B Normal.ttf'

/datum/font/rmh_deutsch_gothic
	name = "Deutsch Gothic"
	font_family = 'interface/fonts/Deutsch Gothic.ttf'

/datum/font/rmh_marck_script
	name = "Marck Script"
	font_family = 'interface/fonts/MarkScript-Regular.ttf'

/datum/font/rmh_comforter_brush
	name = "Comforter Brush"
	font_family = 'interface/fonts/Comforter Brush.otf'

/datum/font/rmh_kamelia
	name = "Kamelia"
	font_family = 'interface/fonts/Kamelia.ttf'

/datum/font/rmh_vizavi
	name = "VizaviTYGRA"
	font_family = 'interface/fonts/VizaviTYGRA.ttf'

/// Face of genuine %s signatures (.rmh-signature); pen markup can not choose it.
/datum/font/rmh_signature
	name = "Kautiva Cyrillic"
	font_family = 'interface/fonts/Kautiva Cyrillic Black.ttf'

/// Keys of the faces of pen markup -~key~text~-. "book" is the page's own face.
GLOBAL_LIST_INIT(rmh_page_fonts, list("book", "gothic", "fraktur", "script", "brush", "elder", "rough"))

/// Page HTML with each -~key~text~- of a known face drawn in that face.
/// Unknown keys are left as they were typed.
/proc/rmh_apply_fonts(html)
	if(!html || !findtext(html, "-~"))
		return html
	// group 1 - face key, group 2 - the text; [\S\s\n] lets it span lines.
	var/static/regex/font_block = regex(@"-~([a-z]+)~([\S\s\n]+?)~-", "")
	var/out = ""
	var/pos = 1
	while(font_block.Find(html, pos))
		out += copytext(html, pos, font_block.index)
		var/key = font_block.group[1]
		if(key in GLOB.rmh_page_fonts)
			out += "<span class=\"rmh-font rmh-font-[key]\">[font_block.group[2]]</span>"
		else
			out += font_block.match
		pos = font_block.index + length(font_block.match)
	return out + copytext(html, pos)

// RMH: alignment of parts of a page. Pen markup -@key@text@- sets the text
// in a block aligned by `key`; plain text stays aligned to the left. Styled
// in RmhBook.scss (.rmh-align-<key>) and offered by the writer's toolbar.
GLOBAL_LIST_INIT(rmh_page_aligns, list("center", "right", "justify"))

/// Page HTML with each -@key@text@- of a known alignment set in a block
/// aligned that way. Unknown keys are left as they were typed.
/proc/rmh_apply_aligns(html)
	if(!html || !findtext(html, "-@"))
		return html
	// group 1 - alignment key, group 2 - the text; [\S\s\n] lets it span lines.
	var/static/regex/align_block = regex(@"-@([a-z]+)@([\S\s\n]+?)@-", "")
	var/out = ""
	var/pos = 1
	while(align_block.Find(html, pos))
		out += copytext(html, pos, align_block.index)
		pos = align_block.index + length(align_block.match)
		var/key = align_block.group[1]
		if(!(key in GLOB.rmh_page_aligns))
			out += align_block.match
			continue
		out += "<div class=\"rmh-align rmh-align-[key]\">[align_block.group[2]]</div>"
		// The block already ends its line: a break typed right after it
		// would leave an empty line under it.
		if(findtext(html, "<br>", pos, pos + 4))
			pos += 4
	return out + copytext(html, pos)
