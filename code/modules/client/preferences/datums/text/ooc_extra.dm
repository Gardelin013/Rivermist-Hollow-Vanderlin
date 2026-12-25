/datum/preference/text/ooc_extra
	savefile_key = "ooc_extra"
	savefile_identifier = PREF_CHARACTER
	category = "character_ooc"
	can_randomize = FALSE
	maximum_value_length = 0
	should_strip_html = FALSE
	should_update_preview = FALSE

/datum/preference/text/ooc_extra/apply_to_human(mob/living/carbon/human/H, value, datum/preferences/prefs)
	H.ooc_extra = value

/datum/preference/text/ooc_extra/handle_link(datum/preferences/prefs, mob/user)
	to_chat(user, span_notice("Add a link from a suitable host (catbox, etc) to an mp3, mp4, or jpg / png file to have it embed at the bottom of your OOC notes."))
	to_chat(user, span_notice("If the link doesn't show up properly in-game, ensure that it's a direct link that opens properly in a browser."))
	to_chat(user, span_notice("Videos will be shrunk to a ~300x300 square. Keep this in mind."))
	to_chat(user, "<font color ='red'>Abuse of this will get you banned.</font>")
	var/new_extra_link = tgui_input_text(user, "Input the accessory link (https, hosts: gyazo, discord, lensdump, imgbox, catbox). Leave blank to remove it.", "OOC Extra", prefs.read_preference(/datum/preference/text/ooc_extra_link), encode = FALSE)
	if(isnull(new_extra_link))
		return
	new_extra_link = trim(new_extra_link)
	if(!length(new_extra_link))
		if(prefs.read_preference(/datum/preference/text/ooc_extra_link))
			to_chat(user, span_notice("Successfully deleted OOC Extra."))
		prefs.write_preference(/datum/preference/text/ooc_extra, null)
		prefs.write_preference(/datum/preference/text/ooc_extra_link, null)
		prefs.update_menu_data(user)
		return
	var/static/list/valid_extensions = list("jpg", "png", "jpeg", "gif", "mp4", "mp3")
	if(!prefs.is_valid_headshot_link(user, new_extra_link, FALSE, valid_extensions))
		prefs.update_menu_data(user)
		return

	var/list/value_split = splittext(new_extra_link, ".")

	// extension will always be the last entry
	var/extension = value_split[length(value_split)]
	var/info
	if(extension in valid_extensions)
		prefs.write_preference(/datum/preference/text/ooc_extra_link, new_extra_link)
		var/ooc_extra = null
		ooc_extra = "<div align ='center'><center>"
		if(extension == "jpg" || extension == "png" || extension == "jpeg" || extension == "gif")
			ooc_extra += "<br>"
			ooc_extra += "<img src='[prefs.read_preference(/datum/preference/text/ooc_extra_link)]'/>"
			info = "an embedded image."
		else
			switch(extension)
				if("mp4")
					ooc_extra = "<br>"
					ooc_extra += "<video width=["288"] height=["288"] controls=["true"]>"
					ooc_extra += "<source src='[prefs.read_preference(/datum/preference/text/ooc_extra_link)]' type=["video/mp4"]>"
					ooc_extra += "</video>"
					info = "a video."
				if("mp3")
					ooc_extra = "<br>"
					ooc_extra += "<audio controls>"
					ooc_extra += "<source src='[prefs.read_preference(/datum/preference/text/ooc_extra_link)]' type=["audio/mp3"]>"
					ooc_extra += "Your browser does not support the audio element."
					ooc_extra += "</audio>"
					info = "embedded audio."
		ooc_extra += "</center></div>"
		to_chat(user, span_notice("Successfully updated OOC Extra with [info]"))
		log_game("[user] has set their OOC Extra to '[prefs.read_preference(/datum/preference/text/ooc_extra_link)]'.")
		prefs.write_preference(/datum/preference/text/ooc_extra, ooc_extra)
