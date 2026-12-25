// How fast climaxes come. Harsh sex and AI mobs ignore everything here that would slow them.

/// Share of the full build-up speed everyone has.
#define CLIMAX_PACE 0.5
/// Bodies without a penis: a further share of the build-up, and the most arousal they keep after a climax.
#define SLOW_PACE_BUILD_UP 0.5
#define SLOW_PACE_KEPT_AROUSAL 0.6

/// The sensitivity preference of an organ, and how strongly each choice feels.
#define SENSITIVITY_NAMES list("Numb", "Dull", "Average", "Sensitive", "Very sensitive")
#define SENSITIVITY_MULTIPLIERS list("Numb" = 0.5, "Dull" = 0.75, "Average" = 1, "Sensitive" = 1.35, "Very sensitive" = 1.75)

/// Limits of the recovery preference, in seconds; the lowest is the wait every body has.
#define CLIMAX_RECOVERY_MIN 10
#define CLIMAX_RECOVERY_MAX 600
