/// Just keep following the target until the command is interrupted
/datum/ai_behavior/pet_follow_friend
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM

/datum/ai_behavior/pet_follow_friend/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if (QDELETED(target))
		return FALSE
	set_movement_target(controller, target)

/datum/ai_behavior/pet_follow_friend/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if (QDELETED(target))
		finish_action(controller, FALSE, target_key)
		return
	// A beckoned follow ends on its own after a short while.
	var/mob/living/simple_animal/animal = controller.pawn
	if(istype(animal) && animal.check_beckon_follow_end())
		finish_action(controller, TRUE, target_key)
		return
