/datum/erp_preference/boolean/come_undone
	name = "Come Undone Easily"
	description = "On: any climax of yours can bring on the harsh aftereffects (the Undoing), however tender the sex. Off: only a brutal or unrelenting pace, a partner in combat mode, and monsters bring them on"
	default_value = FALSE
	category = "General"

// It only affects the player who sets it, so it can change at any time.
/datum/erp_preference/boolean/come_undone/get_edit_lock_reason(mob/user, datum/preferences/prefs)
	return null
