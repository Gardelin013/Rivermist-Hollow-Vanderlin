// Редкость ограничивает количество свойств и верхнюю границу числовых бросков.
#define ARTIFACT_RARITY_COMMON     1
#define ARTIFACT_RARITY_UNCOMMON   2
#define ARTIFACT_RARITY_RARE       3
#define ARTIFACT_RARITY_EPIC       4
#define ARTIFACT_RARITY_MYTHIC     5
#define ARTIFACT_RARITY_LEGENDARY  6

// Effective skill values. Infusion uses Blacksmithing, table services use Engineering.
#define ARTIFACT_INFUSE_SKILL 55
#define ARTIFACT_EXTRACT_SKILL SKILL_LEVEL_EXPERT
#define ARTIFACT_STABILIZE_SKILL SKILL_LEVEL_LEGENDARY

// Success caps in percent. Guidance for the first property is a separate roll.
#define ARTIFACT_INFUSE_CAP 55
#define ARTIFACT_EXTRACT_CAP 65
#define ARTIFACT_SPECIALIST_CAP 95

// Пуллы эффектов (битфлаги)
#define ARTIFACT_POOL_COMBAT   (1<<0)
#define ARTIFACT_POOL_UTILITY  (1<<1)
#define ARTIFACT_POOL_CHAOS    (1<<2)
#define ARTIFACT_POOL_ERP      (1<<3)
#define ARTIFACT_POOL_STANDARD (ARTIFACT_POOL_COMBAT | ARTIFACT_POOL_UTILITY | ARTIFACT_POOL_CHAOS)
#define ARTIFACT_POOL_ALL      (ARTIFACT_POOL_STANDARD | ARTIFACT_POOL_ERP)

// Категории предметов (битфлаги совместимости)
#define ARTIFACT_CAT_WEAPON    (1<<0)
#define ARTIFACT_CAT_ARMOR     (1<<1)
#define ARTIFACT_CAT_CLOTHING  (1<<2)
#define ARTIFACT_CAT_JEWELRY   (1<<3)
#define ARTIFACT_CAT_TOY       (1<<4)
#define ARTIFACT_CAT_MUNDANE   (1<<5)
#define ARTIFACT_CAT_ALL       (ARTIFACT_CAT_WEAPON | ARTIFACT_CAT_ARMOR | ARTIFACT_CAT_CLOTHING | ARTIFACT_CAT_JEWELRY | ARTIFACT_CAT_TOY | ARTIFACT_CAT_MUNDANE)
#define ARTIFACT_CAT_FORGE     (ARTIFACT_CAT_WEAPON | ARTIFACT_CAT_ARMOR | ARTIFACT_CAT_JEWELRY)
#define ARTIFACT_CAT_BENCH     (ARTIFACT_CAT_CLOTHING | ARTIFACT_CAT_TOY | ARTIFACT_CAT_MUNDANE)

// Идентификаторы масок сохраняются в пресетах.
#define ARTIFACT_MASK_NONE      0
#define ARTIFACT_MASK_DIRTY     1 // Очень грязный объект
#define ARTIFACT_MASK_GLOW      2 // Слабое свечение
#define ARTIFACT_MASK_OLD_BEAT  3 // Старый пресет «Биение»
#define ARTIFACT_MASK_DISTORT   4 // Искажение (wave/ripple)
#define ARTIFACT_MASK_BRIGHT    5 // Ярче обычного
#define ARTIFACT_MASK_OLD_SEAL  6
#define ARTIFACT_MASK_OLD_PRISM 7
#define ARTIFACT_MASK_EMBER   8
#define ARTIFACT_MASK_RUNE    9
#define ARTIFACT_MASK_SPARKS 10
#define ARTIFACT_MASK_AUTO 11
#define ARTIFACT_MASK_LEGACY_PULSE 12
#define ARTIFACT_MASK_OBJECT_AURA 13
// Keep the patterned finishes contiguous. These ids are part of saved presets.
#define ARTIFACT_MASK_GILDED 14
#define ARTIFACT_MASK_FERN 15
#define ARTIFACT_MASK_TIDES 16
#define ARTIFACT_MASK_SCALE 17
#define ARTIFACT_MASK_SKY 18
#define ARTIFACT_MASK_COMB 19
#define ARTIFACT_MASK_VINE 20
#define ARTIFACT_MASK_WATCH 21
#define ARTIFACT_MASK_AGATE 22
#define ARTIFACT_MASK_PETAL 23
#define ARTIFACT_MASK_SILK 24
#define ARTIFACT_MASK_MOSAIC 25
#define ARTIFACT_MASK_MAX ARTIFACT_MASK_MOSAIC

#define ARTIFACT_ACT_NONE    0
#define ARTIFACT_ACT_RANDOM  1
#define ARTIFACT_ACT_FLASH   2
#define ARTIFACT_ACT_RING    3
#define ARTIFACT_ACT_SIGIL   4
#define ARTIFACT_ACT_ECLIPSE 5
#define ARTIFACT_ACT_IVY     6
#define ARTIFACT_ACT_SPARKS  7
#define ARTIFACT_ACT_AUTO    8
#define ARTIFACT_ACT_MISSILE 9
#define ARTIFACT_ACT_SHIELD  10
#define ARTIFACT_ACT_OLD_FIRE 11
#define ARTIFACT_ACT_MIST    12
#define ARTIFACT_ACT_HEX     13
#define ARTIFACT_ACT_BLESS   14
#define ARTIFACT_ACT_COUNTER 15
#define ARTIFACT_ACT_LEGACY_SPARKS 16
#define ARTIFACT_ACT_MOTH 17
#define ARTIFACT_ACT_KOI 18
#define ARTIFACT_ACT_GLASS 19
#define ARTIFACT_ACT_ROSE 20
#define ARTIFACT_ACT_RAVEN 21
#define ARTIFACT_ACT_GEODE 22
#define ARTIFACT_ACT_CROWN 23
#define ARTIFACT_ACT_LOTUS 24
#define ARTIFACT_ACT_MAX ARTIFACT_ACT_LOTUS

#define ARTIFACT_SPELL_UNTIL_IDENTIFIED 0
#define ARTIFACT_SPELL_ALWAYS_VISIBLE 1
#define ARTIFACT_SPELL_ALWAYS_HIDDEN 2

#define ARTIFACT_VFX_ICON 'modular_rmh/modular/artifacts/artifact_effects.dmi'

#define ARTIFACT_MAX_BREASTS_SIZE 8
#define ARTIFACT_MAX_BELLY_SIZE 4
#define ARTIFACT_MAX_BUTT_SIZE 4
#define ARTIFACT_MIN_HEIGHT 1.25
#define ARTIFACT_MAX_HEIGHT 2.5

// Уровни способности опознания
#define APPRAISE_ACADEMIC  (1<<0) // Академия и Библиотекарь (всё кроме ядра и выхлопа)
#define APPRAISE_INVENTOR  (1<<1) // Изобретатель (инфузия, ядро, выхлоп + описание свойства)
#define APPRAISE_NOBLE     (1<<2) // Дворяне и Консорт (эффект и цена)

// Трейт защиты от двойного морфа пола/тела
#define TRAIT_ARTIFACT_MORPHED "artifact_morphed"
#define TRAIT_ARTIFACT_DAMAGE_RECEIVER "artifact_damage_receiver"
#define TRAIT_ARTIFACT_WEAKENED "artifact_weakened"
#define TRAIT_ARTIFACT_GUIDED "artifact_guided"
#define TRAIT_ARTIFACT_HAS_MINION "artifact_has_minion"

// Путь сохранения админских пресетов
#define ARTIFACT_PRESETS_FILE "data/artifact_presets.json"
#define ARTIFACT_PRESETS_BACKUP "data/artifact_presets.json.bak"
#define ARTIFACT_PRESETS_STAGE "data/artifact_presets.json.tmp"

#define ARTIFACT_HIT (1<<0)
#define ARTIFACT_USE (1<<1)
#define ARTIFACT_HURT (1<<2)
#define ARTIFACT_TOUCH (1<<3)
#define ARTIFACT_MOVE (1<<4)
#define ARTIFACT_WHISPER (1<<5)
#define ARTIFACT_MISS (1<<6)
#define ARTIFACT_WEAR (1<<7)
#define ARTIFACT_AROUSAL (1<<8)
#define ARTIFACT_ATTACK (1<<9)
#define ARTIFACT_SPEECH (1<<10)
#define ARTIFACT_EMOTE (1<<11)

#define COMSIG_ARTIFACT_ADJUST_DAMAGE "artifact_adjust_damage"
#define COMSIG_ARTIFACT_OUTGOING_DAMAGE "artifact_outgoing_damage"
#define COMSIG_ARTIFACT_PROJECTILE_DAMAGE "artifact_projectile_damage"
#define COMSIG_ARTIFACT_ERP_PREF_CHANGED "artifact_consent_changed"
#define COMSIG_ARTIFACT_COLLECT_BOONS "artifact_collect_boons"
#define COMSIG_ARTIFACT_CLEANSE "artifact_cleanse"
#define ARTIFACT_REACTION_COOLDOWN (1.5 SECONDS)
#define ARTIFACT_MIN_ACTIVATION_SECONDS 20
#define ARTIFACT_MAX_ACTIVATION_SECONDS 900
#define ARTIFACT_MIN_ROLLED_NUMBER 2
#define ARTIFACT_MAX_ROLLED_NUMBER 68
#define ARTIFACT_EXTRA_EFFECT_CHANCE 45
#define ARTIFACT_USE_RANGE 4

#define ARTIFACT_CONTROL_ROOT 1
#define ARTIFACT_CONTROL_KNOCKDOWN 2
#define ARTIFACT_CONTROL_DELAY 3
#define ARTIFACT_MAX_CONTROL_SECONDS 3
#define ARTIFACT_CONTROL_RECOVERY (3 SECONDS)
#define ARTIFACT_MAX_POISON_PER_TICK 5
