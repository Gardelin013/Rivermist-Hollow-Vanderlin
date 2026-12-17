#define TROLL_HEALTH 350
#define CAVETROLL_HEALTH 650
#define BOGTROLL_HEALTH 350
#define MOLE_HEALTH 200
#define BOGBUG_HEALTH 160
#define SPIDER_HEALTH 120
#define VOLF_HEALTH 110
#define SHADE_HEALTH 75
#define ROUS_HEALTH 35
#define ROUSABOM_HEALTH 800

#define FEMALE_MOOBEAST_HEALTH 100
#define MALE_MOOBEAST_HEALTH 150
#define FEMALE_GOTE_HEALTH 80
#define MALE_GOTE_HEALTH 120
#define CALF_HEALTH 20
#define CHICKEN_HEALTH 15
#define FEMALE_SAIGA_HEALTH 150
#define MALE_SAIGA_HEALTH 200

/// Hunger budget of an ordinary animal, and how much it loses every Mob Functions tick (2 seconds).
/// Full to empty takes about 2 hours 13 minutes of idling.
#define ANIMAL_FOOD_MAX 100
#define ANIMAL_FOOD_DRAIN 0.025
/// Meals an animal can have waiting to come out the other end. Each one is a single dropping.
#define ANIMAL_UNDIGESTED_MEALS_MAX 2
/// Sent by the hunger meter when it takes a feed in, not when it refuses one: (atom/food, feed_amount)
#define COMSIG_MOB_ATE_MEAL "ate_meal_hunger_mob"

/// How long a tamed animal follows whoever beckoned it.
#define BECKON_FOLLOW_TIME (20 SECONDS)
/// Blackboard: world.time a beckoned follow ends.
#define BB_BECKON_FOLLOW_UNTIL "BB_beckon_follow_until"
/// Blackboard: the Stay command a beckon interrupted, given back when the follow ends.
#define BB_BECKON_PREVIOUS_COMMAND "BB_beckon_previous_command"

/// Hunger budget a mount carries. Far above the generic animal's so a ride can draw on it.
#define MOUNT_FOOD_MAX 600
/// Hunger a mount loses every Mob Functions tick, kept at the old animal rate.
#define MOUNT_FOOD_DRAIN 0.05
/// Hunger a mount spends per tile carrying a rider, at a walk and at a gallop.
#define MOUNT_RIDE_COST 0.06
#define MOUNT_GALLOP_RIDE_COST 0.15
/// Below this share of its hunger a mount tires and plods, and by how much its move delay grows.
#define MOUNT_TIRED_THRESHOLD 0.25
#define MOUNT_TIRED_SLOWDOWN 2
/// Per-tile chance a starved mount throws its rider: a floor, a climb per minute left empty, and a cap.
#define MOUNT_BUCK_BASE_CHANCE 1
#define MOUNT_BUCK_CHANCE_PER_MINUTE 2
#define MOUNT_BUCK_MAX_CHANCE 20
/// Condition a rider has last been told about, so the warnings fire on change rather than every tile.
#define MOUNT_WARNING_NONE 0
#define MOUNT_WARNING_TIRING 1
#define MOUNT_WARNING_SPENT 2
/// Units of water a mount drinks per swig, and the hunger it restores.
#define MOUNT_DRINK_UNITS 15
#define MOUNT_DRINK_VALUE 30
