#define TEMPERATURE_DAMAGE_COEFFICIENT      1.5
#define BODYTEMP_NORMAL                     37      // Normal body temperature in Celsius
#define BODYTEMP_AUTORECOVERY_DIVISOR       22
#define BODYTEMP_AUTORECOVERY_MINIMUM       1       // 1 degree per tick minimum recovery
#define BODYTEMP_COLD_DIVISOR               12
#define BODYTEMP_HEAT_DIVISOR               30
#define BODYTEMP_COOLING_MAX                -5      // Max 5 degrees cooling per tick
#define BODYTEMP_HEATING_MAX                3       // Max 3 degrees heating per tick
#define BODYTEMP_MAX_TEMPERATURE            80      // Death from heat
#define BODYTEMP_MIN_TEMPERATURE            -10     // Death from cold
#define BODYTEMP_HEAT_DAMAGE_LIMIT          49
#define BODYTEMP_COLD_DAMAGE_LIMIT          10

#define AMBIENT_COMFORT_MIN             18      // Below this, you feel cool
#define AMBIENT_COMFORT_MAX             26      // Above this, you feel warm

//RMH EDITED START
/// Body temperature above which heatstroke builds.
#define BODYTEMP_HEATSTROKE_LIMIT 41
/// Degrees below its cold limit over which an item's warmth fades from full to none.
#define COLD_PROTECTION_FADE_SPAN 15
/// Cold and heat from the surroundings stop dealing damage at this fraction of max health. Fire is not limited.
#define ENVIRONMENT_TEMPERATURE_HEALTH_FLOOR 0.5

// Clothing warmth categories, see modular_rmh/modular/temperature/clothing_warmth.dm
#define CLOTHING_WARMTH_LIGHT 1
#define CLOTHING_WARMTH_NORMAL 2
#define CLOTHING_WARMTH_PADDED 3
#define CLOTHING_WARMTH_FUR 4
#define CLOTHING_WARMTH_METAL 5

/// Exposure time at which each frostbite or heatstroke stage starts.
#define EXPOSURE_STAGE_1 (1 MINUTES)
#define EXPOSURE_STAGE_2 (4 MINUTES)
#define EXPOSURE_STAGE_3 (8 MINUTES)
/// Exposure stops building here, so recovery never takes longer than this allows.
#define EXPOSURE_MAX (10 MINUTES)
// Body temperatures at which the body's own sense of warmth changes, for the self-check.
// Below BODYTEMP_COLD_DAMAGE_LIMIT it is freezing, above BODYTEMP_HEATSTROKE_LIMIT overheating.
#define BODYTEMP_FEELS_COLD 26
#define BODYTEMP_FEELS_CHILLY 34
#define BODYTEMP_FEELS_HOT 39
/// Change of body temperature per life tick from which the body notices that it is cooling or warming.
#define BODYTEMP_NOTICEABLE_TREND 0.1
/// Least time between two messages about breath turning to vapour.
#define BREATH_VAPOUR_MESSAGE_COOLDOWN (4 MINUTES)
/// Highest body temperature that comforts such as a fire, drink, food, bedding or company warm a body to.
#define COMFORT_WARMTH_CAP (BODYTEMP_NORMAL + 1)
//RMH EDITED END
