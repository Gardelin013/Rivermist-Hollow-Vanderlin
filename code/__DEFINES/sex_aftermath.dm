// Aftereffects of sex. Weariness is bodily tiredness from any climax; Undoing is loss of self from harsh ones.

/// Steps of the Weariness ladder.
#define WEARINESS_TIER_TENDER 1
#define WEARINESS_TIER_SPENT 2
#define WEARINESS_TIER_WORN_OUT 3
/// Steps of the Undoing ladder.
#define UNDOING_TIER_REELING 1
#define UNDOING_TIER_CUM_BRAINED 2
#define UNDOING_TIER_ORGASM_BROKEN 3

/// Why a climax counts as harsh. Any of these feeds the Undoing.
#define UNDOING_SOURCE_FORCE (1 << 0)
#define UNDOING_SOURCE_SPEED (1 << 1)
/// A player partner drove it in combat mode, by the same rule as a horny defeat.
#define UNDOING_SOURCE_COMBAT (1 << 2)
#define UNDOING_SOURCE_MOB (1 << 3)
/// The climaxer's own Come Undone preference.
#define UNDOING_SOURCE_CHOICE (1 << 4)

/// Act settings from which the pace alone is harsh.
#define UNDOING_FORCE_MIN SEX_FORCE_EXTREME
#define UNDOING_SPEED_MIN SEX_SPEED_EXTREME

#define WEARINESS_MAX 100
#define WEARINESS_PER_CLIMAX 15
/// Extra for a climax that follows the last one within the window.
#define WEARINESS_QUICK_WINDOW (2 MINUTES)
#define WEARINESS_QUICK_GAIN 8
#define WEARINESS_RECENT_WINDOW (5 MINUTES)
#define WEARINESS_RECENT_GAIN 4
/// Extra for someone who sets a harsh pace on their partner.
#define WEARINESS_EXERTION_GAIN 6
#define WEARINESS_DECAY_PER_MINUTE 2
/// Arousal a spent body loses per second while it is no higher than the limit.
#define WEARINESS_AROUSAL_DRAIN 0.25
#define WEARINESS_AROUSAL_DRAIN_LIMIT 60

#define UNDOING_MAX 120
#define UNDOING_PER_CLIMAX 14
/// Extra for a climax that follows the last one within the window.
#define UNDOING_QUICK_WINDOW (45 SECONDS)
#define UNDOING_QUICK_GAIN 10
#define UNDOING_SOON_WINDOW (2 MINUTES)
#define UNDOING_SOON_GAIN 7
#define UNDOING_RECENT_WINDOW (4 MINUTES)
#define UNDOING_RECENT_GAIN 4
/// Extra for a climax long held back, and for one at very high arousal.
#define UNDOING_PENT_UP_EDGING 50
#define UNDOING_PENT_UP_GAIN 4
#define UNDOING_HIGH_AROUSAL 240
#define UNDOING_HIGH_AROUSAL_GAIN 4
#define UNDOING_DECAY_PER_MINUTE 8
/// Undoing at which a craving takes root.
#define UNDOING_BREAKING_POINT 110

/// Added to every step of both ladders for nymphomaniacs, who take more to wear down.
#define AFTERMATH_NYMPH_LEEWAY 10
/// Both ladders fade this many times faster lying down and asleep, unless an act is running.
#define AFTERMATH_LYING_MULT 2
#define AFTERMATH_SLEEP_MULT 5
/// Undoing one hug takes away, and the least time between two that count.
#define AFTERCARE_EASE 15
#define AFTERCARE_COOLDOWN (30 SECONDS)

/// Edging built up since the last climax from which its lack aches, and the charge at which the ache fades.
#define UNRELIEVED_ACHE_START 35
#define UNRELIEVED_ACHE_END 20
/// The same build-up from which every touch is too much, and the least time between two such spells.
#define UNRELIEVED_OVERSTIMULATED 75
#define OVERSTIMULATION_COOLDOWN (5 MINUTES)
