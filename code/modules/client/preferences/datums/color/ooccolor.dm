/datum/preference/color/ooccolor
	savefile_key = "ooccolor"
	savefile_identifier = PREF_PLAYER
	category = "chat"
	can_randomize = FALSE
	should_update_preview = FALSE
	allows_nulls = TRUE
	default_null = TRUE

/datum/preference/color/ooccolor/handle_link(datum/preferences/prefs, mob/user)
	var/new_ooccolor = tgui_color_picker(user, "Choose your OOC colour:", "Game Preference", sanitize_hexcolor(prefs.read_preference(/datum/preference/color/ooccolor), 6, TRUE, GLOB.normal_ooc_colour))
	if(new_ooccolor)
		prefs.write_preference(/datum/preference/color/ooccolor, sanitize_ooccolor(new_ooccolor))
