// Short gestures use the standard emote dispatcher for chat, favourites and keybindings.
/datum/emote/living/social/tilt
	key = "tilt"
	message = "tilts their head to one side."

/mob/living/carbon/human/verb/emote_tilt()
	set name = "Tilt Head"
	set category = "Emotes.Silent"
	emote("tilt", intentional = TRUE)

/datum/emote/living/social/ponder
	key = "ponder"
	message = "rubs their chin in thought."
	free_hands = 1
	pose = TRUE

/mob/living/carbon/human/verb/emote_ponder()
	set name = "Ponder"
	set category = "Emotes.Silent"
	emote("ponder", intentional = TRUE)

/datum/emote/living/social/rubhands
	key = "rubhands"
	message = "rubs their hands in anticipation."
	free_hands = 2
	sound = 'sound/foley/cloth_wipe (1).ogg'

/mob/living/carbon/human/verb/emote_rubhands()
	set name = "Rub Hands"
	set category = "Emotes.Silent"
	emote("rubhands", intentional = TRUE)

/datum/emote/living/social/foottap
	key = "foottap"
	message = "taps their foot impatiently."
	standing = TRUE
	sound = 'modular_rmh/sound/foley/footsteps/heelsteps/wood1.ogg'

/mob/living/carbon/human/verb/emote_foottap()
	set name = "Tap Foot"
	set category = "Emotes.Silent"
	emote("foottap", intentional = TRUE)

/datum/emote/living/social/sideeye
	key = "sideeye"
	message = "casts a suspicious sideways glance."

/mob/living/carbon/human/verb/emote_sideeye()
	set name = "Side Eye"
	set category = "Emotes.Silent"
	emote("sideeye", intentional = TRUE)

/datum/emote/living/social/dustoff
	key = "dustoff"
	message = "brushes the dust off their clothes."
	free_hands = 1
	sound = 'sound/foley/cloth_wipe (3).ogg'

/mob/living/carbon/human/verb/emote_dustoff()
	set name = "Dust Off"
	set category = "Emotes.Silent"
	emote("dustoff", intentional = TRUE)

/datum/emote/living/social/scratchhead
	key = "scratchhead"
	message = "scratches their head in puzzlement."
	free_hands = 1

/mob/living/carbon/human/verb/emote_scratchhead()
	set name = "Scratch Head"
	set category = "Emotes.Silent"
	emote("scratchhead", intentional = TRUE)

/datum/emote/living/social/handheart
	key = "handheart"
	message = "solemnly places a hand over their heart."
	free_hands = 1

/mob/living/carbon/human/verb/emote_handheart()
	set name = "Hand on Heart"
	set category = "Emotes.Silent"
	emote("handheart", intentional = TRUE)

/datum/emote/living/social/beg
	key = "beg"
	message = "holds out both hands in a plea."
	free_hands = 2
	pose = TRUE

/mob/living/carbon/human/verb/emote_beg()
	set name = "Beg"
	set category = "Emotes.Silent"
	emote("beg", intentional = TRUE)

/datum/emote/living/social/flinch
	key = "flinch"
	message = "recoils with a start."

/mob/living/carbon/human/verb/emote_flinch()
	set name = "Flinch"
	set category = "Emotes.Silent"
	emote("flinch", intentional = TRUE)

/datum/emote/living/social/hideface
	key = "hideface"
	message = "hides their face in their hands."
	free_hands = 2

/mob/living/carbon/human/verb/emote_hideface()
	set name = "Hide Face"
	set category = "Emotes.Silent"
	emote("hideface", intentional = TRUE)

/datum/emote/living/social/tsk
	key = "tsk"
	message = "clicks their tongue in disapproval."
	vocal = TRUE
	emote_type = EMOTE_AUDIBLE
	sound = 'sound/misc/click.ogg'

/mob/living/carbon/human/verb/emote_tsk()
	set name = "Tsk"
	set category = "Emotes.Noises"
	emote("tsk", intentional = TRUE)

/datum/emote/living/social/snicker
	key = "snicker"
	message = "stifles a laugh behind one hand."
	free_hands = 1
	vocal = TRUE
	emote_type = EMOTE_AUDIBLE
	voice_key = "chuckle"

/mob/living/carbon/human/verb/emote_snicker()
	set name = "Snicker"
	set category = "Emotes.Noises"
	emote("snicker", intentional = TRUE)

/datum/emote/living/social/doubletake
	key = "doubletake"
	key_third_person = "lookaround"
	message = "glances sharply to one side, then the other."

/mob/living/carbon/human/verb/emote_doubletake()
	set name = "Double Take"
	set category = "Emotes.Silent"
	emote("doubletake", intentional = TRUE)

/datum/emote/living/social/flex
	key = "flex"
	message = "flexes their muscles."
	free_hands = 2

/mob/living/carbon/human/verb/emote_flex()
	set name = "Flex"
	set category = "Emotes.Silent"
	emote("flex", intentional = TRUE)

/datum/emote/living/social/crackneck
	key = "crackneck"
	message = "rolls their neck with an audible crack."
	emote_type = EMOTE_AUDIBLE
	sound = 'modular_rmh/sound/emotes/knuckles.ogg'

/mob/living/carbon/human/verb/emote_crackneck()
	set name = "Crack Neck"
	set category = "Emotes.Noises"
	emote("crackneck", intentional = TRUE)

/datum/emote/living/social/surrender
	key = "surrender"
	message = "raises both hands, palms out."
	free_hands = 2
	pose = TRUE

/mob/living/carbon/human/verb/emote_surrender()
	set name = "Hands Up"
	set category = "Emotes.Silent"
	set desc = "Raise empty hands as a gesture. Use Toggle Yield for actual surrender."
	emote("surrender", intentional = TRUE)

/datum/emote/living/social/fingerwag
	key = "fingerwag"
	message = "wags a finger in disapproval."
	free_hands = 1

/mob/living/carbon/human/verb/emote_fingerwag()
	set name = "Wag Finger"
	set category = "Emotes.Silent"
	emote("fingerwag", intentional = TRUE)

/datum/emote/living/social/money
	key = "money"
	message = "rubs their thumb against their fingertips, expecting payment."
	free_hands = 1

/mob/living/carbon/human/verb/emote_money()
	set name = "Money Gesture"
	set category = "Emotes.Silent"
	emote("money", intentional = TRUE)

/datum/emote/living/social/blowkiss
	key = "blowkiss"
	message = "blows a kiss."
	free_hands = 1
	vocal = TRUE
	emote_type = EMOTE_AUDIBLE
	sound = 'sound/vo/kiss (1).ogg'

/mob/living/carbon/human/verb/emote_blowkiss()
	set name = "Blow Kiss"
	set category = "Emotes.Noises"
	emote("blowkiss", intentional = TRUE)

/datum/emote/living/social/salutecup
	key = "salutecup"
	message = "raises their drink in a toast."
	hands_use_check = TRUE
	emote_type = EMOTE_AUDIBLE
	sound = 'modular_rmh/sound/emotes/clink_drink.ogg'

/mob/living/carbon/human/verb/emote_salutecup()
	set name = "Raise a Toast"
	set category = "Emotes.Noises"
	emote("salutecup", intentional = TRUE)

/datum/emote/living/social/slowblink
	key = "slowblink"
	message = "blinks very slowly."

/mob/living/carbon/human/verb/emote_slowblink()
	set name = "Slow Blink"
	set category = "Emotes.Silent"
	emote("slowblink", intentional = TRUE)

/datum/emote/living/social/crossfingers
	key = "crossfingers"
	message = "crosses their fingers for luck."
	free_hands = 1

/mob/living/carbon/human/verb/emote_crossfingers()
	set name = "Cross Fingers"
	set category = "Emotes.Silent"
	emote("crossfingers", intentional = TRUE)

/datum/emote/living/social/dramatic
	key = "dramatic"
	message = "presses the back of one hand dramatically to their brow."
	free_hands = 1

/mob/living/carbon/human/verb/emote_dramatic()
	set name = "Dramatic Swoon"
	set category = "Emotes.Silent"
	emote("dramatic", intentional = TRUE)

/datum/emote/living/social/pant
	key = "pant"
	message = "pants for breath."
	vocal = TRUE
	emote_type = EMOTE_AUDIBLE
	voice_key = "fatigue"

/mob/living/carbon/human/verb/emote_pant()
	set name = "Pant"
	set category = "Emotes.Noises"
	emote("pant", intentional = TRUE)

/datum/emote/living/social/fsalute
	key = "fsalute"
	message = "offers a salute to their faith."
	free_hands = 1

/mob/living/carbon/human/verb/emote_fsalute()
	set name = "Faith Salute"
	set category = "Emotes.Silent"
	emote("fsalute", intentional = TRUE)

/datum/emote/living/social/iwhistle
	key = "iwhistle"
	message = "lets out an impressed whistle."
	vocal = TRUE
	emote_type = EMOTE_AUDIBLE
	sound = 'sound/vo/male/gen/whistle (1).ogg'

/mob/living/carbon/human/verb/emote_iwhistle()
	set name = "Impressed Whistle"
	set category = "Emotes.Noises"
	emote("iwhistle", intentional = TRUE)

/datum/emote/living/social/wwhistle
	key = "wwhistle"
	message = "whistles appreciatively."
	vocal = TRUE
	emote_type = EMOTE_AUDIBLE
	sound = 'sound/vo/female/gen/whistle (5).ogg'

/mob/living/carbon/human/verb/emote_wwhistle()
	set name = "Wolf Whistle"
	set category = "Emotes.Noises"
	emote("wwhistle", intentional = TRUE)

/datum/emote/living/social/slowturn
	key = "slowturn"
	message = "slowly turns around."
	show_runechat = FALSE
	mute_time = 0.8 SECONDS

/datum/emote/living/social/slowturn/blocked_reason(mob/living/carbon/human/performer)
	if(performer.social_turning)
		return "I'm already turning around."
	if(!performer.can_turn_slowly())
		return "I can't turn around right now."
	return ..()

/mob/living/carbon/human/verb/emote_slowturn()
	set name = "Slow Turn"
	set category = "Emotes.Silent"
	emote("slowturn", intentional = TRUE)

// Prompts, paired activities and exercise are handled by one short-lived session per activity.
/datum/emote/living/social_activity/pat
	key = "pat"
	activity_name = "Pat"

/mob/living/carbon/human/verb/emote_pat()
	set name = "Pat"
	set category = "Emotes.Silent"
	emote("pat", intentional = TRUE)

/datum/emote/living/social_activity/highfive
	key = "highfive"
	activity_name = "High Five"

/mob/living/carbon/human/verb/emote_highfive()
	set name = "High Five"
	set category = "Emotes.Silent"
	emote("highfive", intentional = TRUE)

/datum/emote/living/social_activity/fistbump
	key = "fistbump"
	activity_name = "Fist Bump"

/mob/living/carbon/human/verb/emote_fistbump()
	set name = "Fist Bump"
	set category = "Emotes.Silent"
	emote("fistbump", intentional = TRUE)

/datum/emote/living/social_activity/handgames
	key = "handgames"
	activity_name = "Hand Games"

/mob/living/carbon/human/verb/emote_handgames()
	set name = "Hand Games"
	set category = "Emotes.Silent"
	emote("handgames", intentional = TRUE)

/datum/emote/living/social_activity/pushup
	key = "pushup"
	key_third_person = "pushups"
	activity_name = "Push-ups"

/mob/living/carbon/human/verb/emote_pushup()
	set name = "Push-ups"
	set category = "Emotes.Silent"
	emote("pushup", intentional = TRUE)

/datum/emote/living/social_activity/squat
	key = "squat"
	key_third_person = "squats"
	activity_name = "Squats"

/mob/living/carbon/human/verb/emote_squat()
	set name = "Squats"
	set category = "Emotes.Silent"
	emote("squat", intentional = TRUE)

/datum/emote/living/social_activity/situp
	key = "situp"
	key_third_person = "situps"
	activity_name = "Sit-ups"

/mob/living/carbon/human/verb/emote_situp()
	set name = "Sit-ups"
	set category = "Emotes.Silent"
	emote("situp", intentional = TRUE)
