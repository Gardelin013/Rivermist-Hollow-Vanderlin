/// Each client frame redraws the whole map, so higher fps costs weak PCs proportionally more CPU.
#define DEFAULT_CLIENT_FPS 60

/datum/preference/numeric/clientfps
	savefile_key = "clientfps"
	savefile_identifier = PREF_PLAYER
	category = "performance"
	can_randomize = FALSE
	should_update_preview = FALSE
	minimum = -1
	maximum = 1000
	step = 1

/datum/preference/numeric/clientfps/create_default_value(datum/preferences/prefs)
	return DEFAULT_CLIENT_FPS

/datum/preference/numeric/clientfps/apply_to_client(client/client, value)
	client.fps = (value < 0) ? DEFAULT_CLIENT_FPS : value

/datum/preference/numeric/clientfps/handle_link(datum/preferences/prefs, mob/user)
	var/desiredfps = tgui_input_number(user, "Choose your desired fps. (0 = synced with server tick rate (currently:[world.fps]))", "Character Preference", prefs.read_preference(/datum/preference/numeric/clientfps), maximum, 0)
	if (!isnull(desiredfps))
		prefs.write_preference(/datum/preference/numeric/clientfps, desiredfps)
		prefs.parent.fps = desiredfps

#undef DEFAULT_CLIENT_FPS
