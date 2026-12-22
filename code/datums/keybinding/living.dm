/datum/keybinding/living
	category = CATEGORY_HUMAN
	weight = WEIGHT_MOB

/datum/keybinding/living/can_use(client/user)
	return isliving(user.mob)

/datum/keybinding/living/swap_left
	hotkey_keys = list("Q")
	name = "swap_left"
	full_name = "Swap to left hand"
	description = ""

/datum/keybinding/living/swap_left/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/M = user.mob
	if(!isliving(M))
		return
	if(M.atkswinging)
		M.stop_attack()
	if(M.active_hand_index == 1)
		var/obj/item/I = M.get_active_held_item()
		if(I)
			I.Click()
	else
		M.swap_hand(1)
	return TRUE

/datum/keybinding/living/swap_right
	hotkey_keys = list("E")
	name = "swap_right"
	full_name = "Swap to right hand"
	description = ""

/datum/keybinding/living/swap_right/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/M = user.mob
	if(!isliving(M))
		return
	if(M.atkswinging)
		M.stop_attack()
	if(M.active_hand_index == 2)
		var/obj/item/I = M.get_active_held_item()
		if(I)
			I.Click()
	else
		M.swap_hand(2)
	return TRUE

/datum/keybinding/living/swap_hands
	hotkey_keys = list()
	classic_keys = list()
	name = "swap_hands"
	full_name = "Swap hands"
	description = ""

/datum/keybinding/living/swap_hands/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/M = user.mob
	if(!isliving(M))
		return
	if(M.atkswinging)
		M.stop_attack()
	M.swap_hand()
	return TRUE

/datum/keybinding/living/activate_inhand
	hotkey_keys = list()
	classic_keys = list()
	name = "activate_inhand"
	full_name = "Activate in-hand"
	description = "Uses whatever item you have in-hand"

/datum/keybinding/living/activate_inhand/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/M = user.mob
	if(!isliving(M))
		return
	M.mode()
	return TRUE



/datum/keybinding/living/drop_item
	hotkey_keys = list("Z")
	classic_keys = list("Z")
	name = "drop_item"
	full_name = "Drop Item"
	description = ""

/datum/keybinding/living/drop_item/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/M = user.mob
	if(!isliving(M))
		return
	if(M.atkswinging)
		M.stop_attack()
	var/obj/item/I = M.get_active_held_item()
	if(I)
		user.mob.dropItemToGround(I, silent = FALSE)
	return TRUE

/datum/keybinding/living/sprint
	hotkey_keys = list()
	name = "sprint"
	full_name = "Sprint"
	description = "Sprinting can be dangerous to your health if you aren't careful."

/datum/keybinding/living/sprint/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/M = user.mob
	if(!isliving(M))
		return
	if(M.m_intent == MOVE_INTENT_RUN)
		M.toggle_rogmove_intent(MOVE_INTENT_WALK)
	else
		M.toggle_rogmove_intent(MOVE_INTENT_RUN)
	return TRUE

/datum/keybinding/living/sneak
	hotkey_keys = list()
	name = "sneak"
	full_name = "Sneak"
	description = "Press this hotkey to sneak around, which has many uses."

/datum/keybinding/living/sneak/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/M = user.mob
	var/mob/living/carbon/humie = user.mob
	if(!isliving(M))
		return
	if(humie.has_status_effect(/datum/status_effect/debuff/stealthcd))
		to_chat(user, span_danger("I need to wait a bit longer to enter stealth again!"))
		return
	if(M.m_intent == MOVE_INTENT_SNEAK)
		M.toggle_rogmove_intent(MOVE_INTENT_WALK)
	else
		M.toggle_rogmove_intent(MOVE_INTENT_SNEAK)
	return TRUE


/datum/keybinding/living/submit
	hotkey_keys = list("ShiftX")
	name = "yield"
	full_name = "Yield"
	description = "Yield to your enemy, which may save your life or end it quicker."

/datum/keybinding/living/submit/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!istype(L))
		return
	L.stop_all_doing()
	// The yield dialog waits for an answer; keep it out of the key handler.
	INVOKE_ASYNC(L, TYPE_VERB_REF(/mob/living, toggle_submit))
	return TRUE

/datum/keybinding/living/toggle_compliance
	hotkey_keys = list()
	name = "toggle_compliance"
	full_name = "Toggle Compliance"
	description = "Stop or start resisting grabs, ties and strips."

/datum/keybinding/living/toggle_compliance/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!istype(L))
		return
	L.toggle_compliance()
	return TRUE


/datum/keybinding/living/resist
	hotkey_keys = list("X")
	name = "cancelresist"
	full_name = "Cancel/Resist"
	description = "Stop an action such as a charged attack or spam this to resist against a grab."

/datum/keybinding/living/resist/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!istype(L))
		return FALSE
	L.stop_all_doing()
	L.resist()
	return TRUE

/datum/keybinding/living/defendtoggle
	hotkey_keys = list("C")
	name = "defendtoggle"
	full_name = "Combat Mode"
	description = "Initiates combat mode. Enables certain RMB intents. Allows to dodge and parry."

/datum/keybinding/living/defendtoggle/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!isliving(L))
		return
	L.toggle_cmode()

/datum/keybinding/living/dodgeparry
	hotkey_keys = list("ShiftC")
	name = "dodgeparry"
	full_name = "Dodge/Parry"
	description = "Change between dodging and parrying."

/datum/keybinding/living/dodgeparry/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!istype(L))
		return FALSE
	L.def_intent_change(L.d_intent == INTENT_DODGE ? INTENT_PARRY : INTENT_DODGE)
	return TRUE

/datum/keybinding/living/restd
	hotkey_keys = list("V")
	name = "standrest"
	full_name = "Toggle Stand/Rest"
	description = "Toggle between standing and laying on the floor."
	var/lastrest = 0

/datum/keybinding/living/restd/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!istype(L))
		return FALSE
	if(!lastrest || world.time > lastrest + 15)
		L.toggle_rest()
		lastrest = world.time
		return TRUE
	else
		return FALSE

/datum/keybinding/living/standu
	hotkey_keys = list()
	name = "stand"
	full_name = "Stand Up"
	description = "Stand up from a prone position."
	var/lastrest = 0

/datum/keybinding/living/standu/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!istype(L))
		return FALSE
	if(!lastrest || world.time > lastrest + 15)
		L.stand_up()
		lastrest = world.time
		return TRUE
	else
		return FALSE

/datum/keybinding/living/rest
	hotkey_keys = list()
	name = "rest"
	full_name = "Lay Down"
	description = "Lay down on the floor."
	var/lastrest = 0

/datum/keybinding/living/rest/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	if(!istype(L))
		return FALSE
	if(!lastrest || world.time > lastrest + 15)
		L.lay_down()
		lastrest = world.time
		return TRUE
	else
		return FALSE

/datum/keybinding/living/lookup
	hotkey_keys = list("ShiftF")
	name = "lookup"
	full_name = "Look up"
	description = "Look at what's above you, if you are under an open space."
	var/lastrest = 0

/datum/keybinding/living/lookup/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/L = user.mob
	var/turf/open/water/current_water = get_turf(L)
	if(istype(current_water) && HAS_TRAIT(L, TRAIT_MOVE_SWIMMING))
		current_water.try_z_swim(L, going_up = TRUE)
		return FALSE
	if(!lastrest || world.time > lastrest + 15)
		L.look_up()
		lastrest = world.time
		return TRUE
	else
		return FALSE

/datum/keybinding/living/pixelshift
	hotkey_keys = list("B")
	name = "pixel_shift"
	full_name = "Pixel-Shift"
	description = "Hold: movement keys shift and Q/E rotate. Use your empty hand with a grab in the other hand to pose the grabbed person."

/datum/keybinding/living/pixelshift/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	user.mob.AddComponent(/datum/component/pixel_shift)
	SEND_SIGNAL(user.mob, COMSIG_KB_LIVING_PIXEL_SHIFT_DOWN)


/datum/keybinding/living/pixelshift/up(client/user, turf/target)
	. = ..()
	SEND_SIGNAL(user.mob, COMSIG_KB_LIVING_ITEM_PIXEL_SHIFT_UP)

/datum/keybinding/living/layer_shift_up
	hotkey_keys = list("CtrlShiftNortheast") // Ctrl+Shift+PageUp
	name = "layer_shift_up"
	full_name = "Layer up"
	description = "Draw your character one step above others on the same tile, up to 5 steps. Resets when you move, stand up or lie down."

/datum/keybinding/living/layer_shift_up/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/shifter = user.mob
	if(shifter.stat >= UNCONSCIOUS)
		return FALSE
	shifter.shift_layer(1)
	return TRUE

/datum/keybinding/living/layer_shift_down
	hotkey_keys = list("CtrlShiftSoutheast") // Ctrl+Shift+PageDown
	name = "layer_shift_down"
	full_name = "Layer down"
	description = "Draw your character one step below others on the same tile, down to 5 steps. Resets when you move, stand up or lie down."

/datum/keybinding/living/layer_shift_down/down(client/user, turf/target, mousepos_x, mousepos_y)
	. = ..()
	var/mob/living/shifter = user.mob
	if(shifter.stat >= UNCONSCIOUS)
		return FALSE
	shifter.shift_layer(-1)
	return TRUE

/datum/keybinding/living/view_pet_data
	hotkey_keys = list("Shift")
	name = "view_pet_commands"
	full_name = "View Pet Commands"
	description = "Hold down to see all the commands you can give your pets!"
	keybind_signal = COMSIG_KB_LIVING_VIEW_PET_COMMANDS

/datum/keybinding/living/swim_up
	hotkey_keys = list("ShiftR")
	name = "swim_up"
	full_name = "Swim Up"
	description = "Attempt to swim upwards"

/datum/keybinding/living/swim_up/down(client/user)
	. = ..()
	var/mob/living/L = user.mob
	var/turf/open/water/current_water = get_turf(L)
	if(istype(current_water))
		current_water.try_z_swim(L, going_up = TRUE)

/datum/keybinding/living/swim_down
	hotkey_keys = list("ShiftV")
	name = "swim_down"
	full_name = "Swim Down"
	description = "Attempt to swim downwards"

/datum/keybinding/living/swim_down/down(client/user)
	. = ..()
	var/mob/living/L = user.mob
	var/turf/open/water/current_water = get_turf(L)
	if(istype(current_water))
		current_water.try_z_swim(L, going_up = FALSE)
