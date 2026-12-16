// ==================== STOCKPILE WITHDRAW ONLY ====================

/obj/structure/fake_machine/stockpile_withdraw
	parent_type = /obj/structure/fake_machine/stockpile
	name = "stockpile extractor"
	desc = "Terminal for withdrawing items from the town stockpile."
	icon_state = "submit"
	stockpile_title = "STOCKPILE EXTRACTOR"
	extractor_only = TRUE

/obj/structure/fake_machine/stockpile_withdraw/attackby(obj/item/P, mob/user, params)
	if(istype(P, /obj/item/coin))
		return ..()

	playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
	say("TAKING ONLY YOUR COINS! NOT YOUR TRASH!")
	return

/obj/structure/fake_machine/stockpile_withdraw/play_stockpile_delivery()
	. = ..()
	flick("submit_anim", src)
