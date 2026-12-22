// Antag-interaction preferences: whether lewd-antagonist mechanics may target
// this character. Opted-out characters read as "warded souls" in-game — they
// are hard targets, not excluded players. (spec §8)

/datum/erp_preference/boolean/lust_magic_targetable
	name = "Lust Magic Targetable"
	description = "Whether lust magic (succubus and similar lewd antagonists, or someone else's Mage Hand) can target you"
	default_value = TRUE
	category = "Antagonists"

/// Whether lust magic may reach this mob. NPCs and saves with nothing stored use the preference's default.
/mob/living/proc/allows_lust_magic()
	refresh_erp_preference_cache()
	var/datum/erp_preference/boolean/lust_magic_targetable/pref = new
	return !!pref.get_value_from_list(cached_erp_preferences)

/datum/erp_preference/boolean/enthrallable
	name = "Can Be Enthralled"
	description = "Whether lewd antagonists can bind your will to theirs"
	default_value = TRUE
	category = "Antagonists"

/datum/erp_preference/boolean/antag_pregnancy
	name = "Antagonist Pregnancy"
	description = "Whether antagonists, such as a gnoll pack holding you captive, can impregnate you through their rites"
	default_value = TRUE
	category = "Antagonists"

/datum/erp_preference/boolean/fatal_drain_ok
	name = "Draining May Kill Me"
	description = "Whether lewd antagonist draining effects are allowed to be lethal (fatal outcomes are always explicit opt-in)"
	default_value = FALSE
	category = "Antagonists"

/datum/erp_preference/boolean/marked_by_gnolls
	name = "Marked by Gnolls"
	description = "Warning: gnoll packs will seek you out. When they pick a quarry to hunt, they pick you first, and gnolls can see your mark. Defeat rules apply when they catch you."
	default_value = FALSE
	category = "Antagonists"

/datum/erp_preference/boolean/marked_by_werewolves
	name = "Marked by Werewolves"
	description = "Warning: werewolves will seek you out. They can sniff out where you are from the start of the round, and can see your mark. Defeat rules apply when they catch you."
	default_value = FALSE
	category = "Antagonists"

/datum/erp_preference/boolean/marked_by_succubi
	name = "Marked by Succubi"
	description = "Warning: succubi will seek you out. Your name shows on their list of marked prey, and they can see your mark. Defeat rules apply when they catch you."
	default_value = FALSE
	category = "Antagonists"
