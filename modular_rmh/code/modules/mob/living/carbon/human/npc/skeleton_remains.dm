/// Bones in the stack a crumbled skeleton leaves behind.
#define SKELETON_REMAINS_BONES 4

/// Skeleton bodies have no flesh to rot; they only count down to crumbling.
/datum/component/rot/corpse/skeleton
	wither_time = 30 MINUTES

/datum/component/rot/corpse/skeleton/process()
	if(HAS_TRAIT(parent, TRAIT_STASIS) || HAS_TRAIT(parent, TRAIT_NO_ROT))
		return
	var/mob/living/carbon/body = parent
	if(body.stat != DEAD)
		qdel(src)
		return
	var/amt2add = rot_amount_per_process
	if(last_process)
		amt2add = ((world.time - last_process) / 10) * amt2add
	last_process = world.time
	amount += amt2add
	try_wither()

/mob/living/carbon/human/species/skeleton/spawn_dust(just_ash = FALSE)
	if(just_ash)
		return ..()
	var/obj/item/natural/bundle/bone/bones = new(loc)
	bones.amount = SKELETON_REMAINS_BONES
	bones.update_bundle()
	new /obj/item/skull(loc)

#undef SKELETON_REMAINS_BONES
