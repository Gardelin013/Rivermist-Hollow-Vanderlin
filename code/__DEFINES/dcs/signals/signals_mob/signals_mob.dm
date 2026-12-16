#define COMSIG_MOB_MOVESPEED_UPDATED "mob_updated_movespeed"
///from base of /mob/Login(): ()
#define COMSIG_MOB_LOGIN "mob_login"
///from base of /mob/Logout(): ()
#define COMSIG_MOB_LOGOUT "mob_logout"
#define COMSIG_MOB_STATCHANGE "mob_statchange"
/// Sent to a visiting merchant when the cargo boat reaches the city dock.
#define COMSIG_MOB_CARGO_DOCKED "mob_cargo_docked"
/// From /mob/proc/ranged_attack_secondary(): (atom/target, list/modifiers)
#define COMSIG_MOB_ATTACK_RANGED_SECONDARY "mob_attack_ranged_secondary"

/// Sent from /proc/do_after if someone starts a do_after action bar.
#define COMSIG_DO_AFTER_BEGAN "mob_do_after_began"
/// Sent from /proc/do_after once a do_after action completes, whether via the bar filling or via interruption.
#define COMSIG_DO_AFTER_ENDED "mob_do_after_ended"
#define COMSIG_PHASE_CHANGE "phase_change"

///from /datum/element/footstep/prepare_step(): (list/steps)
#define COMSIG_MOB_PREPARE_STEP_SOUND "override_mob_stepsound"
/// After shoe and turf overrides; return COMPONENT_HANDLED_FOOTSTEP to replace the sound. (list/steps)
#define COMSIG_MOB_PLAY_PREPARED_STEP "mob_play_prepared_step"
	#define COMPONENT_HANDLED_FOOTSTEP (1<<0)

///from base of mob/can_cast_magic(): (mob/user, magic_flags, charge_cost)
#define COMSIG_MOB_RESTRICT_MAGIC "mob_cast_magic"
///from base of mob/can_block_magic(): (mob/user, casted_magic_flags, charge_cost)
#define COMSIG_MOB_RECEIVE_MAGIC "mob_receive_magic"
	#define COMPONENT_MAGIC_BLOCKED (1<<0)

///from base of mob/swap_hand(): (obj/item/currently_held_item)
#define COMSIG_MOB_SWAPPING_HANDS "mob_swapping_hands"
	#define COMPONENT_BLOCK_SWAP (1<<0)

/// Sent to an item when it becomes the active held item: (mob/living/carbon/holder)
#define COMSIG_ITEM_NOW_ACTIVE "item_now_active"
/// Sent to an item when it stops being the active held item: (mob/living/carbon/holder)
#define COMSIG_ITEM_NOLONGER_ACTIVE "item_nolonger_active"

/// from mob/get_status_tab_items(): (list/items)
#define COMSIG_MOB_GET_STATUS_TAB_ITEMS "mob_get_status_tab_items"

/// from /mob/proc/change_mob_type() : ()
#define COMSIG_PRE_MOB_CHANGED_TYPE "mob_changed_type"
	#define COMPONENT_BLOCK_MOB_CHANGE (1<<0)
/// from /mob/proc/change_mob_type_unchecked() : ()
#define COMSIG_MOB_CHANGED_TYPE "mob_changed_type"
/// After a mob successfully performs an emote: (datum/emote/emote)
#define COMSIG_MOB_EMOTE "mob_emote"

/// Sent from a mob spawner after it creates a mob: (mob/living/spawned_mob)
#define COMSIG_SPAWNER_SPAWNED "spawner_spawned"
/// Sent when a turf-peel spawn should use its default behavior.
#define COMSIG_SPAWNER_SPAWNED_DEFAULT "spawner_spawned_default"
/// Sent from a ghost-role spawner after a ghost receives its new mob: (mob/living/spawned_mob)
#define COMSIG_GHOSTROLE_SPAWNED "ghostrole_spawned"
