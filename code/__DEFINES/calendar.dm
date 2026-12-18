// The Calendar of Harptos: 12 months of 30 days in three tendays each, and 5 festival days between months.
// One session advances the date by one tenday. See modular_rmh/modular/calendar/calendar_date.dm.
#define CALENDAR_EPOCH_YEAR 1504
/// The name the Roll of Years gives CALENDAR_EPOCH_YEAR. Change both together.
#define CALENDAR_YEAR_NAME "Year of the Conquering Queen"
#define CALENDAR_ERA_SUFFIX "DR"
#define CALENDAR_MONTHS_PER_YEAR 12
#define CALENDAR_DAYS_IN_MONTH 30
#define CALENDAR_DAYS_IN_TENDAY 10
/// Day of the month a festival day is kept as: it follows day 30 of the month before it.
#define CALENDAR_FESTIVAL_DAY 31
#define CALENDAR_DAYS_IN_YEAR 365
#define CALENDAR_MONTHS_PER_SEASON 3

// Calendar season names, as returned by get_season_from_month()/get_current_season().
#define SEASON_SPRING "Spring"
#define SEASON_SUMMER "Summer"
#define SEASON_AUTUMN "Autumn"
#define SEASON_WINTER "Winter"

// Season phase names, as returned by get_season_phase_from_month()/get_current_season_phase().
#define SEASON_PHASE_EARLY "Early"
#define SEASON_PHASE_MID "Mid"
#define SEASON_PHASE_LATE "Late"

// Season modes read from the season_mode config entry. A forced mode uses one of the SEASON_* values.
#define SEASON_MODE_ROLLING "rolling"
#define SEASON_MODE_REAL "real"

// Holiday decorations, read from the holiday_decor config entry. A forced mode uses the id of a holiday.
#define HOLIDAY_DECOR_AUTO "auto"
#define HOLIDAY_DECOR_OFF "off"
/// Id of the winter holidays, see /datum/decor_holiday/winter.
#define DECOR_HOLIDAY_WINTER "winter"
