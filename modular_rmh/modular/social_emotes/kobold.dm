// Both kinds of kobold share these gestures. The tongue's Wildtongue list stays separate.
GLOBAL_LIST_INIT(kobold_social_verbs, list(
	/mob/living/carbon/human/proc/emote_tailhug,
	/mob/living/carbon/human/proc/emote_tailthump,
	/mob/living/carbon/human/proc/emote_blep,
	/mob/living/carbon/human/proc/emote_proud,
	/mob/living/carbon/human/proc/emote_yap,
	/mob/living/carbon/human/proc/emote_tiptoe,
	/mob/living/carbon/human/proc/emote_happyhops,
	/mob/living/carbon/human/proc/emote_tailchase,
	/mob/living/carbon/human/proc/emote_inspectrock,
	/mob/living/carbon/human/proc/emote_treasure,
))

/datum/species/kobold/on_species_gain(mob/living/carbon/body, datum/species/old_species, datum/preferences/pref_load)
	. = ..()
	if(ishuman(body))
		add_verb(body, GLOB.kobold_social_verbs)

/datum/species/kobold/on_species_loss(mob/living/carbon/body, datum/species/new_species, pref_load)
	remove_verb(body, GLOB.kobold_social_verbs)
	return ..()

/datum/emote/living/social/tailhug
	key = "tailhug"
	message = "gathers their tail into a tight embrace."
	free_hands = 2
	kobold_only = TRUE
	pose = TRUE
	needs_tail = TRUE

/mob/living/carbon/human/proc/emote_tailhug()
	set name = "Hug Tail"
	set category = "Emotes.Wildtongue"
	emote("tailhug", intentional = TRUE)

/datum/emote/living/social/tailthump
	key = "tailthump"
	message = "thumps their tail against the ground in annoyance."
	kobold_only = TRUE
	needs_tail = TRUE
	emote_type = EMOTE_AUDIBLE
	sound = 'modular_rmh/modular/wildtongue/sound/LizardThump.ogg'

/mob/living/carbon/human/proc/emote_tailthump()
	set name = "Tail Thump"
	set category = "Emotes.Wildtongue"
	emote("tailthump", intentional = TRUE)

/datum/emote/living/social/blep
	key = "blep"
	message = "peeks the tip of their tongue out."
	kobold_only = TRUE
	vocal = TRUE

/mob/living/carbon/human/proc/emote_blep()
	set name = "Blep"
	set category = "Emotes.Wildtongue"
	emote("blep", intentional = TRUE)

/datum/emote/living/social/proud
	key = "proud"
	message = "puffs out their chest and stands as tall as possible."
	kobold_only = TRUE
	standing = TRUE

/mob/living/carbon/human/proc/emote_proud()
	set name = "Puff Up"
	set category = "Emotes.Wildtongue"
	emote("proud", intentional = TRUE)

/datum/emote/living/social/yap
	key = "yap"
	message = "yaps!"
	kobold_only = TRUE
	vocal = TRUE
	emote_type = EMOTE_AUDIBLE
	sound = 'modular_rmh/modular/social_emotes/yap.ogg'

/mob/living/carbon/human/proc/emote_yap()
	set name = "Yap"
	set category = "Emotes.Wildtongue"
	emote("yap", intentional = TRUE)

/datum/emote/living/social/tiptoe
	key = "tiptoe"
	message = "rises onto the tips of their toes."
	kobold_only = TRUE
	standing = TRUE

/mob/living/carbon/human/proc/emote_tiptoe()
	set name = "Tiptoe"
	set category = "Emotes.Wildtongue"
	emote("tiptoe", intentional = TRUE)

/datum/emote/living/social/happyhops
	key = "happyhops"
	message = "hops up and down with delight!"
	kobold_only = TRUE
	standing = TRUE

/mob/living/carbon/human/proc/emote_happyhops()
	set name = "Happy Hops"
	set category = "Emotes.Wildtongue"
	emote("happyhops", intentional = TRUE)

/datum/emote/living/social/tailchase
	key = "tailchase"
	message = "spins around trying to catch their own tail!"
	kobold_only = TRUE
	standing = TRUE
	needs_tail = TRUE

/mob/living/carbon/human/proc/emote_tailchase()
	set name = "Chase Tail"
	set category = "Emotes.Wildtongue"
	emote("tailchase", intentional = TRUE)

/datum/emote/living/social/inspectrock
	key = "inspectrock"
	message = "turns a stone over and gives it a discerning sniff."
	hands_use_check = TRUE
	kobold_only = TRUE
	voice_key = "sniff"

/mob/living/carbon/human/proc/emote_inspectrock()
	set name = "Inspect Rock"
	set category = "Emotes.Wildtongue"
	emote("inspectrock", intentional = TRUE)

/datum/emote/living/social/treasure
	key = "treasure"
	message = "clutches their treasure close to their chest."
	hands_use_check = TRUE
	kobold_only = TRUE

/mob/living/carbon/human/proc/emote_treasure()
	set name = "My Treasure"
	set category = "Emotes.Wildtongue"
	emote("treasure", intentional = TRUE)
