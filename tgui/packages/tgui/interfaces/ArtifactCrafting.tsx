import {
  Box,
  Button,
  Input,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Translation = [english: string, russian: string];
type Translate = (...text: Translation) => string;

type CraftingCore = {
  name: string;
  rarity: number;
  stability: number;
  exhaust: number;
  affinityPool: number;
  affinityLabel: string;
};

type CraftingStation = {
  name: string;
  isForge: boolean;
};

type CraftingItem = {
  ref: string;
  name: string;
  category: string;
};

type CraftingProfile = {
  creationChance: number;
  directionChance: number;
  blacksmithing: number;
  requiredBlacksmithing: number;
  canChooseTrigger: boolean;
  effectiveStability: number;
  effectiveExhaust: number;
  debuffChance: number;
  floorBonusPercent: number;
  isSmith: boolean;
  isEngineer: boolean;
  helperName: string | null;
  rollFloor: number;
  rollCeiling: number;
  cooldownMin: number;
  cooldownMax: number;
};

type ArtifactCraftingData = {
  language: 'ru' | 'en';
  core: CraftingCore;
  station: CraftingStation;
  items: CraftingItem[];
  selectedItem: string | null;
  selectedPool: number;
  selectedEvent: number;
  selectedSchool: string;
  customName: string;
  maskColor: string;
  profile: CraftingProfile;
  preview: {
    events: Record<string, number>;
    matches: string[];
    matchChance: number | null;
  };
  needsShard: boolean;
  hasShard: boolean;
  waitingForHelper: boolean;
};

type SectionProps = {
  data: ArtifactCraftingData;
  act: ReturnType<typeof useBackend<ArtifactCraftingData>>['act'];
  t: Translate;
};

type PoolNodeDef = {
  id: number;
  en: string;
  ru: string;
  color: string;
  angleDeg: number;
};

type SchoolNodeDef = {
  id: string;
  pool: number;
  en: string;
  ru: string;
  angleDeg: number;
  labelDx: number;
  labelDy: number;
};

const MAP_SIZE = 420;
const MAP_CENTER = 210;
const INNER_RADIUS = 78;
const OUTER_RADIUS = 158;
const DEFAULT_CORE_COLOR = '#EBC68B';

const toPoint = (
  angleDeg: number,
  radius: number,
): { x: number; y: number } => {
  const rad = (angleDeg * Math.PI) / 180;
  return {
    x: MAP_CENTER + radius * Math.cos(rad),
    y: MAP_CENTER + radius * Math.sin(rad),
  };
};

const POOL_NODES: PoolNodeDef[] = [
  { id: 1, en: 'Combat', ru: 'Боевой', color: '#E67040', angleDeg: -90 },
  { id: 2, en: 'Utility', ru: 'Прикладной', color: '#78B986', angleDeg: 30 },
  { id: 4, en: 'Chaotic', ru: 'Хаотический', color: '#B387DA', angleDeg: 150 },
];

const SCHOOL_NODES: SchoolNodeDef[] = [
  // Combat (pool 1): -135° .. -45°, step 18°
  {
    id: '/datum/artifact_effect/fire/',
    pool: 1,
    en: 'Fire',
    ru: 'Пламя',
    angleDeg: -135,
    labelDx: -6,
    labelDy: -16,
  },
  {
    id: '/datum/artifact_effect/ice/',
    pool: 1,
    en: 'Ice',
    ru: 'Мороз',
    angleDeg: -117,
    labelDx: -6,
    labelDy: -17,
  },
  {
    id: '/datum/artifact_effect/lightning/',
    pool: 1,
    en: 'Lightning',
    ru: 'Молния',
    angleDeg: -99,
    labelDx: -5,
    labelDy: -17,
  },
  {
    id: '/datum/artifact_effect/blood/',
    pool: 1,
    en: 'Blood',
    ru: 'Кровь',
    angleDeg: -81,
    labelDx: 5,
    labelDy: -17,
  },
  {
    id: '/datum/artifact_effect/bone/',
    pool: 1,
    en: 'Bone',
    ru: 'Кость',
    angleDeg: -63,
    labelDx: 6,
    labelDy: -17,
  },
  {
    id: '/datum/artifact_effect/edge/',
    pool: 1,
    en: 'Edge',
    ru: 'Клинок',
    angleDeg: -45,
    labelDx: 6,
    labelDy: -16,
  },
  // Utility (pool 2): -12° .. 72°, step 21°
  {
    id: '/datum/artifact_effect/water/',
    pool: 2,
    en: 'Water',
    ru: 'Вода',
    angleDeg: -12,
    labelDx: 0,
    labelDy: -15,
  },
  {
    id: '/datum/artifact_effect/wind/',
    pool: 2,
    en: 'Wind',
    ru: 'Ветер',
    angleDeg: 9,
    labelDx: 0,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/light/',
    pool: 2,
    en: 'Light',
    ru: 'Свет',
    angleDeg: 30,
    labelDx: 0,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/plant/',
    pool: 2,
    en: 'Nature',
    ru: 'Природа',
    angleDeg: 51,
    labelDx: 4,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/music/',
    pool: 2,
    en: 'Sound',
    ru: 'Звук',
    angleDeg: 72,
    labelDx: 2,
    labelDy: 18,
  },
  // Chaotic (pool 4): 105° .. 195°, step 18°
  {
    id: '/datum/artifact_effect/dark/',
    pool: 4,
    en: 'Shadow',
    ru: 'Тень',
    angleDeg: 105,
    labelDx: 0,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/mirror/',
    pool: 4,
    en: 'Mirror',
    ru: 'Зеркало',
    angleDeg: 123,
    labelDx: -6,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/mechanism/',
    pool: 4,
    en: 'Mechanism',
    ru: 'Механизм',
    angleDeg: 141,
    labelDx: -8,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/arcane/',
    pool: 4,
    en: 'Arcane',
    ru: 'Эфир',
    angleDeg: 159,
    labelDx: -6,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/sweet/',
    pool: 4,
    en: 'Sweet',
    ru: 'Хмель',
    angleDeg: 177,
    labelDx: 0,
    labelDy: 18,
  },
  {
    id: '/datum/artifact_effect/code/',
    pool: 4,
    en: 'Shift',
    ru: 'Сдвиг',
    angleDeg: 195,
    labelDx: 0,
    labelDy: -15,
  },
];

const BACKGROUND_STARS: [x: number, y: number, r: number, opacity: number][] = [
  [24, 30, 1.1, 0.55],
  [58, 18, 0.8, 0.35],
  [104, 24, 1.0, 0.45],
  [158, 16, 0.7, 0.3],
  [264, 18, 0.9, 0.4],
  [318, 28, 1.2, 0.5],
  [378, 22, 0.8, 0.35],
  [398, 62, 1.0, 0.45],
  [354, 68, 0.7, 0.3],
  [32, 82, 0.9, 0.4],
  [76, 128, 0.8, 0.3],
  [18, 138, 1.1, 0.5],
  [386, 124, 0.9, 0.38],
  [342, 134, 0.7, 0.28],
  [28, 206, 0.8, 0.32],
  [112, 178, 0.7, 0.25],
  [308, 176, 0.8, 0.28],
  [402, 204, 1.1, 0.48],
  [24, 274, 0.9, 0.36],
  [124, 294, 0.7, 0.25],
  [298, 292, 0.8, 0.26],
  [394, 282, 1.0, 0.42],
  [32, 344, 1.2, 0.52],
  [66, 386, 0.8, 0.34],
  [124, 398, 1.0, 0.42],
  [212, 396, 1.1, 0.48],
  [298, 396, 0.9, 0.38],
  [364, 382, 1.2, 0.5],
  [398, 342, 0.8, 0.35],
  [172, 114, 0.7, 0.25],
  [254, 118, 0.7, 0.26],
  [168, 304, 0.8, 0.28],
  [248, 312, 0.7, 0.25],
  [84, 246, 0.7, 0.24],
  [334, 244, 0.8, 0.26],
];

const COMPASS_ANGLES = [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330];
const SECTOR_DIVIDER_ANGLES = [-30, 90, 210];

const RARITIES: Translation[] = [
  ['Common', 'Обычный'],
  ['Uncommon', 'Необычный'],
  ['Rare', 'Редкий'],
  ['Epic', 'Эпический'],
  ['Mythic', 'Мифический'],
  ['Legendary', 'Легендарный'],
];

const EVENT_OPTIONS: [event: number, en: string, ru: string][] = [
  [0, 'Any', 'Любой'],
  [1, 'Hit', 'Удар'],
  [2, 'Active', 'Активный'],
  [4, 'Defense', 'Защита'],
  [128, 'Passive', 'Пассивный'],
];

const COLOR_PALETTE: [hex: string, en: string, ru: string][] = [
  ['#E67040', 'Ember', 'Уголь'],
  ['#82D6F4', 'Frost', 'Мороз'],
  ['#E5D668', 'Solar', 'Солнце'],
  ['#8166AB', 'Void', 'Пустота'],
  ['#BE4B69', 'Crimson', 'Багрянец'],
  ['#78B986', 'Verdant', 'Изумруд'],
  ['#EDD393', 'Gold', 'Золото'],
];

const getChanceColor = (chance: number): string => {
  if (chance >= 70) {
    return 'good';
  }
  if (chance >= 40) {
    return 'average';
  }
  return 'bad';
};

const getRarityShort = (rarity: number, t: Translate): string => {
  const entry = RARITIES[rarity - 1];
  if (!entry) {
    return `R${rarity}`;
  }
  return `R${rarity} · ${t(...entry)}`;
};

export function ArtifactCrafting() {
  const { act, data } = useBackend<ArtifactCraftingData>();
  const t: Translate = (en, ru) => (data.language === 'ru' ? ru : en);

  return (
    <Window
      title={t('Artifact Infusion', 'Инфузия артефакта')}
      width={828}
      height={724}
    >
      <Window.Content>
        <Stack fill>
          <Stack.Item width="428px">
            <StarMapPanel data={data} act={act} t={t} />
          </Stack.Item>
          <Stack.Item grow>
            <ForgingPanel data={data} act={act} t={t} />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}

function StarMapPanel({ data, act, t }: SectionProps) {
  const {
    core,
    selectedPool,
    selectedSchool,
    selectedEvent,
    maskColor,
    profile,
    preview,
    selectedItem,
  } = data;

  const selectedPoolDef = POOL_NODES.find((p) => p.id === selectedPool) ?? null;
  const selectedSchoolDef =
    SCHOOL_NODES.find((s) => s.id === selectedSchool) ?? null;
  const activePoolColor = selectedPoolDef?.color ?? DEFAULT_CORE_COLOR;
  const coreColor = maskColor || activePoolColor;
  const supports = (key: string | number, event: number) => {
    const mask = preview.events[key];
    return (
      !!selectedItem &&
      !!profile.canChooseTrigger &&
      mask !== undefined &&
      (!event || !!(mask & event))
    );
  };
  const unavailable = !selectedItem
    ? t('Choose a base item first', 'Сначала выберите основу')
    : t(
        'No match for this item and trigger. Try Any.',
        'Нет сочетания для этой основы и события. Попробуйте «Любой».',
      );

  const poolCoords = new Map<number, { x: number; y: number }>();
  for (const pool of POOL_NODES) {
    poolCoords.set(pool.id, toPoint(pool.angleDeg, INNER_RADIUS));
  }

  return (
    <Section
      fill
      title={t('Resonance Star Map', 'Звёздная карта резонанса')}
      buttons={
        <Box color="label" fontSize="11px">
          {selectedPool === 0
            ? t('Mixed', 'Смешанный')
            : t(selectedPoolDef?.en ?? '', selectedPoolDef?.ru ?? '')}
        </Box>
      }
    >
      <Stack vertical fill>
        <Stack.Item>
          <svg
            viewBox={`0 0 ${MAP_SIZE} ${MAP_SIZE}`}
            width="100%"
            style={{
              display: 'block',
              borderRadius: '6px',
              userSelect: 'none',
            }}
          >
            <defs>
              <radialGradient id="starfield-bg" cx="50%" cy="50%" r="70%">
                <stop offset="0%" stopColor="#1c162b" />
                <stop offset="65%" stopColor="#11101f" />
                <stop offset="100%" stopColor="#090b12" />
              </radialGradient>
              <radialGradient id="core-halo" cx="50%" cy="50%" r="50%">
                <stop offset="0%" stopColor={coreColor} stopOpacity="0.65" />
                <stop offset="55%" stopColor={coreColor} stopOpacity="0.22" />
                <stop offset="100%" stopColor={coreColor} stopOpacity="0" />
              </radialGradient>
              {POOL_NODES.map((pool) => (
                <radialGradient
                  key={`grad-${pool.id}`}
                  id={`pool-halo-${pool.id}`}
                  cx="50%"
                  cy="50%"
                  r="50%"
                >
                  <stop offset="0%" stopColor={pool.color} stopOpacity="0.6" />
                  <stop
                    offset="60%"
                    stopColor={pool.color}
                    stopOpacity="0.18"
                  />
                  <stop offset="100%" stopColor={pool.color} stopOpacity="0" />
                </radialGradient>
              ))}
            </defs>

            {/* Night sky backdrop */}
            <rect
              x={0}
              y={0}
              width={MAP_SIZE}
              height={MAP_SIZE}
              rx={8}
              fill="url(#starfield-bg)"
              stroke="#2e2845"
              strokeWidth={1.2}
            />

            {/* Static background stars */}
            {BACKGROUND_STARS.map(([x, y, r, opacity], idx) => (
              <circle
                key={`bg-${idx}`}
                cx={x}
                cy={y}
                r={r}
                fill={idx % 3 === 0 ? '#f6e7c8' : '#d6dcf5'}
                opacity={opacity}
              />
            ))}

            {/* Astrolabe decorative outer ring & ticks */}
            <circle
              cx={MAP_CENTER}
              cy={MAP_CENTER}
              r={194}
              fill="none"
              stroke="#4d446c"
              strokeWidth={0.7}
              opacity={0.28}
            />
            {COMPASS_ANGLES.map((deg) => {
              const p1 = toPoint(deg, 189);
              const p2 = toPoint(deg, 196);
              return (
                <line
                  key={`tick-${deg}`}
                  x1={p1.x}
                  y1={p1.y}
                  x2={p2.x}
                  y2={p2.y}
                  stroke="#6f6594"
                  strokeWidth={0.8}
                  opacity={0.35}
                />
              );
            })}

            {/* Sector divider rays */}
            {SECTOR_DIVIDER_ANGLES.map((deg) => {
              const outer = toPoint(deg, 190);
              return (
                <line
                  key={`div-${deg}`}
                  x1={MAP_CENTER}
                  y1={MAP_CENTER}
                  x2={outer.x}
                  y2={outer.y}
                  stroke="#534973"
                  strokeWidth={0.7}
                  strokeDasharray="2 6"
                  opacity={0.28}
                />
              );
            })}

            {/* Inner & outer orbital rings */}
            <circle
              cx={MAP_CENTER}
              cy={MAP_CENTER}
              r={INNER_RADIUS}
              fill="none"
              stroke="#796ca1"
              strokeWidth={1}
              strokeDasharray="3 4"
              opacity={0.45}
            />
            <circle
              cx={MAP_CENTER}
              cy={MAP_CENTER}
              r={OUTER_RADIUS}
              fill="none"
              stroke="#625885"
              strokeWidth={1}
              strokeDasharray="2 5"
              opacity={0.38}
            />

            {/* Lines: Pool -> School stars */}
            {SCHOOL_NODES.map((school) => {
              const poolDef = POOL_NODES.find((p) => p.id === school.pool);
              const poolPt = poolCoords.get(school.pool);
              if (!poolDef || !poolPt) {
                return null;
              }
              const starPt = toPoint(school.angleDeg, OUTER_RADIUS);
              const isSelected = selectedSchool === school.id;
              const isPoolActive = selectedPool === school.pool;

              return (
                <g key={`edge-school-${school.id}`}>
                  {isSelected && (
                    <line
                      x1={poolPt.x}
                      y1={poolPt.y}
                      x2={starPt.x}
                      y2={starPt.y}
                      stroke={poolDef.color}
                      strokeWidth={4.5}
                      strokeLinecap="round"
                      opacity={0.3}
                    />
                  )}
                  <line
                    x1={poolPt.x}
                    y1={poolPt.y}
                    x2={starPt.x}
                    y2={starPt.y}
                    stroke={isSelected ? '#ffffff' : poolDef.color}
                    strokeWidth={isSelected ? 1.8 : isPoolActive ? 1.1 : 0.8}
                    opacity={
                      isSelected
                        ? 0.95
                        : !profile.canChooseTrigger
                          ? 0.14
                          : isPoolActive
                            ? 0.48
                            : 0.24
                    }
                  />
                </g>
              );
            })}

            {/* Lines: Core -> Pool nodes */}
            {POOL_NODES.map((pool) => {
              const pt = poolCoords.get(pool.id);
              if (!pt) {
                return null;
              }
              const isSelected = selectedPool === pool.id;

              return (
                <g key={`edge-pool-${pool.id}`}>
                  {isSelected && (
                    <line
                      x1={MAP_CENTER}
                      y1={MAP_CENTER}
                      x2={pt.x}
                      y2={pt.y}
                      stroke={pool.color}
                      strokeWidth={6}
                      strokeLinecap="round"
                      opacity={0.32}
                    />
                  )}
                  <line
                    x1={MAP_CENTER}
                    y1={MAP_CENTER}
                    x2={pt.x}
                    y2={pt.y}
                    stroke={isSelected ? pool.color : '#8a7fb0'}
                    strokeWidth={isSelected ? 2.2 : 1.1}
                    opacity={isSelected ? 0.95 : 0.35}
                  />
                </g>
              );
            })}

            {/* 17 Outer School Stars */}
            {SCHOOL_NODES.map((school) => {
              const poolDef = POOL_NODES.find((p) => p.id === school.pool);
              if (!poolDef) {
                return null;
              }
              const pt = toPoint(school.angleDeg, OUTER_RADIUS);
              const isSelected = selectedSchool === school.id;
              const isPoolActive = selectedPool === school.pool;
              const interactive = supports(school.id, selectedEvent);
              const label = t(school.en, school.ru);
              const poolLabel = t(poolDef.en, poolDef.ru);

              return (
                <g
                  key={school.id}
                  style={{
                    cursor: interactive ? 'pointer' : 'not-allowed',
                  }}
                  opacity={
                    interactive
                      ? isSelected
                        ? 1
                        : isPoolActive
                          ? 0.92
                          : 0.68
                      : 0.28
                  }
                  onClick={
                    interactive
                      ? () =>
                          act('select_school', {
                            school: isSelected ? '' : school.id,
                          })
                      : undefined
                  }
                >
                  <title>
                    {interactive
                      ? `${label} (${poolLabel})${
                          isSelected
                            ? t(' — click to clear', ' — клик для сброса')
                            : ''
                        }`
                      : `${label} — ${unavailable}`}
                  </title>
                  {isSelected && (
                    <circle
                      cx={pt.x}
                      cy={pt.y}
                      r={16}
                      fill={`url(#pool-halo-${poolDef.id})`}
                    />
                  )}
                  <circle
                    cx={pt.x}
                    cy={pt.y}
                    r={isSelected ? 6.8 : isPoolActive ? 4.8 : 4}
                    fill={isSelected ? '#ffffff' : poolDef.color}
                    stroke={poolDef.color}
                    strokeWidth={isSelected ? 2 : 1}
                  />
                  {isSelected && (
                    <circle
                      cx={pt.x}
                      cy={pt.y}
                      r={10.5}
                      fill="none"
                      stroke={poolDef.color}
                      strokeWidth={1}
                      strokeDasharray="2 2"
                      opacity={0.9}
                    />
                  )}
                  <text
                    x={pt.x + school.labelDx}
                    y={pt.y + school.labelDy}
                    textAnchor="middle"
                    fontSize={10.5}
                    fontWeight={isSelected ? 700 : 500}
                    fill={isSelected ? '#ffffff' : '#d5d2e8'}
                    style={{ pointerEvents: 'none' }}
                  >
                    {label}
                  </text>
                </g>
              );
            })}

            {/* 3 Inner Pool Nodes */}
            {POOL_NODES.map((pool) => {
              const pt = poolCoords.get(pool.id);
              if (!pt) {
                return null;
              }
              const isSelected = selectedPool === pool.id;
              const isAffinity = core.affinityPool === pool.id;
              const interactive = supports(pool.id, selectedEvent);
              const label = t(pool.en, pool.ru);

              return (
                <g
                  key={`pool-${pool.id}`}
                  opacity={interactive ? 1 : 0.45}
                  style={{ cursor: interactive ? 'pointer' : 'not-allowed' }}
                  onClick={
                    interactive
                      ? () => act('select_pool', { pool: pool.id })
                      : undefined
                  }
                >
                  <title>
                    {label}
                    {!interactive
                      ? ` — ${unavailable}`
                      : isAffinity &&
                        t(' — Core affinity (+10)', ' — Склонность ядра (+10)')}
                  </title>
                  {isSelected && (
                    <circle
                      cx={pt.x}
                      cy={pt.y}
                      r={26}
                      fill={`url(#pool-halo-${pool.id})`}
                    />
                  )}
                  {isAffinity && (
                    <circle
                      cx={pt.x}
                      cy={pt.y}
                      r={isSelected ? 18 : 15.5}
                      fill="none"
                      stroke="#EBC68B"
                      strokeWidth={1.3}
                      strokeDasharray="3 2.5"
                      opacity={0.95}
                    />
                  )}
                  <circle
                    cx={pt.x}
                    cy={pt.y}
                    r={isSelected ? 12.5 : 9.5}
                    fill={pool.color}
                    stroke={isSelected ? '#ffffff' : '#1b1629'}
                    strokeWidth={isSelected ? 2 : 1.4}
                  />
                  <circle
                    cx={pt.x}
                    cy={pt.y}
                    r={isSelected ? 4.2 : 2.8}
                    fill="#ffffff"
                    opacity={isSelected ? 0.9 : 0.55}
                  />
                  <text
                    x={pt.x}
                    y={pt.y + 23}
                    textAnchor="middle"
                    fontSize={10.5}
                    fontWeight={isSelected ? 700 : 600}
                    fill={isSelected ? '#ffffff' : pool.color}
                    style={{ pointerEvents: 'none' }}
                  >
                    {label}
                  </text>
                </g>
              );
            })}

            {/* Central Core Star */}
            <g
              style={{ cursor: selectedItem ? 'pointer' : 'default' }}
              onClick={
                selectedItem ? () => act('select_pool', { pool: 0 }) : undefined
              }
            >
              <title>
                {`${core.name} (R${core.rarity}) — ${t(
                  'Click to reset to Mixed',
                  'Кликните, чтобы сбросить на «Смешанный»',
                )}`}
              </title>
              <circle
                cx={MAP_CENTER}
                cy={MAP_CENTER}
                r={36}
                fill="url(#core-halo)"
              />
              {/* 4-point star sparkle behind core */}
              <path
                d={`M ${MAP_CENTER} ${MAP_CENTER - 23} L ${MAP_CENTER + 4} ${MAP_CENTER - 4} L ${MAP_CENTER + 23} ${MAP_CENTER} L ${MAP_CENTER + 4} ${MAP_CENTER + 4} L ${MAP_CENTER} ${MAP_CENTER + 23} L ${MAP_CENTER - 4} ${MAP_CENTER + 4} L ${MAP_CENTER - 23} ${MAP_CENTER} L ${MAP_CENTER - 4} ${MAP_CENTER - 4} Z`}
                fill={coreColor}
                opacity={0.35}
              />
              <circle
                cx={MAP_CENTER}
                cy={MAP_CENTER}
                r={15.5}
                fill={coreColor}
                stroke={selectedPool === 0 ? '#ffffff' : '#2a223d'}
                strokeWidth={selectedPool === 0 ? 2 : 1.5}
              />
              <circle
                cx={MAP_CENTER}
                cy={MAP_CENTER}
                r={12}
                fill="#14111f"
                opacity={0.55}
              />
              <text
                x={MAP_CENTER}
                y={MAP_CENTER + 4}
                textAnchor="middle"
                fontSize={11}
                fontWeight={700}
                fill="#ffffff"
                style={{ pointerEvents: 'none' }}
              >
                R{core.rarity}
              </text>
              <text
                x={MAP_CENTER}
                y={MAP_CENTER + 29}
                textAnchor="middle"
                fontSize={10.5}
                fontWeight={600}
                fill={selectedPool === 0 ? '#ffffff' : '#c9c3de'}
                style={{ pointerEvents: 'none' }}
              >
                {t('Core', 'Ядро')}
              </text>
            </g>
          </svg>
        </Stack.Item>

        {/* Selected Path Row */}
        <Stack.Item mt={0.8}>
          <Box
            px={1}
            py={0.6}
            style={{
              backgroundColor: 'rgba(20, 16, 33, 0.7)',
              border: '1px solid rgba(120, 108, 164, 0.35)',
              borderRadius: '4px',
            }}
          >
            <Box as="span" color="label" mr={0.6}>
              {t('Path:', 'Путь:')}
            </Box>
            <Box as="span" bold style={{ color: coreColor }}>
              {t('Core', 'Ядро')}
            </Box>
            <Box as="span" color="label" mx={0.5}>
              →
            </Box>
            <Box
              as="span"
              bold
              style={{
                color: selectedPoolDef ? selectedPoolDef.color : '#d5d2e8',
              }}
            >
              {selectedPoolDef
                ? t(selectedPoolDef.en, selectedPoolDef.ru)
                : t('Mixed', 'Смешанный')}
            </Box>
            {selectedSchoolDef && (
              <>
                <Box as="span" color="label" mx={0.5}>
                  →
                </Box>
                <Box as="span" bold color="white">
                  {t(selectedSchoolDef.en, selectedSchoolDef.ru)}
                </Box>
              </>
            )}
          </Box>
        </Stack.Item>

        {/* Trigger Style Row */}
        <Stack.Item mt={0.8}>
          <Box fontSize="11px" color="label" mb={0.4}>
            {t('Trigger Style', 'Характер срабатывания')}
          </Box>
          <Stack>
            {EVENT_OPTIONS.map(([event, en, ru]) => (
              <Stack.Item key={event} grow>
                <Button
                  fluid
                  textAlign="center"
                  selected={selectedEvent === event}
                  disabled={!supports(selectedSchool || selectedPool, event)}
                  onClick={() => act('select_event', { event })}
                >
                  {t(en, ru)}
                </Button>
              </Stack.Item>
            ))}
          </Stack>
        </Stack.Item>
        <Stack.Item grow mt={0.6} style={{ minHeight: 0 }}>
          <Section
            fill
            scrollable
            title={t(
              `Possible properties · ${preview.matches.length}`,
              `Подходящие свойства · ${preview.matches.length}`,
            )}
          >
            {preview.matches.length ? (
              <Box fontSize="12px" lineHeight={1.45}>
                {preview.matches.join('  ·  ')}
              </Box>
            ) : (
              <Box color="average">{unavailable}</Box>
            )}
          </Section>
        </Stack.Item>
      </Stack>
    </Section>
  );
}

function ForgingPanel({ data, act, t }: SectionProps) {
  return (
    <Stack vertical fill>
      <Stack.Item>
        <CoreMasterSection data={data} act={act} t={t} />
      </Stack.Item>
      <Stack.Item grow style={{ minHeight: 0 }}>
        <BaseItemSection data={data} act={act} t={t} />
      </Stack.Item>
      <Stack.Item>
        <AppearanceSection data={data} act={act} t={t} />
      </Stack.Item>
      <Stack.Item>
        <ForecastSection data={data} act={act} t={t} />
      </Stack.Item>
    </Stack>
  );
}

function CoreMasterSection({ data, act, t }: SectionProps) {
  const { core, station, profile } = data;

  return (
    <Section
      title={t('Core & Crafter', 'Ядро и мастер')}
      buttons={
        <Button
          icon="sync"
          tooltip={t('Refresh nearby items', 'Обновить список предметов')}
          onClick={() => act('refresh')}
        />
      }
    >
      <Box bold mb={0.3}>
        {core.name}
      </Box>
      <Box fontSize="11px" color="label" mb={0.5}>
        {getRarityShort(core.rarity, t)} · {t('Stab.', 'Стаб.')}:{' '}
        <Box as="span" color="white" bold>
          {core.stability}%
        </Box>{' '}
        · {t('Exh.', 'Выхлоп')}:{' '}
        <Box as="span" color="white" bold>
          {core.exhaust}%
        </Box>
      </Box>
      <Box fontSize="11px" color="label">
        {t('Affinity', 'Склонность')}:{' '}
        <Box as="span" color="gold" bold>
          {core.affinityLabel}
        </Box>{' '}
        · {station.name}
      </Box>
      <Box fontSize="11px" color="label" mt={0.3}>
        {t('Blacksmithing', 'Ковка')}{' '}
        <Box as="span" bold color={profile.canChooseTrigger ? 'good' : 'bad'}>
          {profile.blacksmithing}
        </Box>{' '}
        · {t('Required', 'Необходимо')} {profile.requiredBlacksmithing}
      </Box>

      <Stack mt={0.6} align="center">
        <Stack.Item grow>
          <Button
            fluid
            textAlign="center"
            icon={profile.helperName ? 'user-check' : 'user-plus'}
            disabled={data.waitingForHelper}
            tooltip={
              profile.helperName
                ? t('Continue alone', 'Продолжить без помощника')
                : t(
                    'Ask a nearby specialist for up to +10 stability and guidance.',
                    'Пригласить специалиста рядом. До +10 к стабильности и направлению.',
                  )
            }
            onClick={() =>
              act(profile.helperName ? 'release_helper' : 'invite_helper')
            }
          >
            {data.waitingForHelper
              ? t('Waiting for an answer…', 'Ждём ответа…')
              : profile.helperName
                ? t(
                    `Release · ${profile.helperName}`,
                    `Отпустить · ${profile.helperName}`,
                  )
                : t('Invite helper', 'Позвать помощника')}
          </Button>
        </Stack.Item>
        {(!!profile.isSmith || !!profile.isEngineer) && (
          <Stack.Item>
            <Box fontSize="11px" color="good">
              {profile.isSmith
                ? t('Forge bonus', 'Бонус кузни')
                : t('Goggles', 'Очки инженера')}
            </Box>
          </Stack.Item>
        )}
      </Stack>
    </Section>
  );
}

function BaseItemSection({ data, act, t }: SectionProps) {
  const { items, selectedItem } = data;

  return (
    <Section fill scrollable title={t('Base Item', 'Предмет-основа')}>
      {items.length === 0 ? (
        <NoticeBox mb={0} fontSize="11px">
          {t(
            'No eligible items found nearby or in hand. Click Refresh.',
            'Подходящие предметы не найдены рядом или в руках. Нажмите обновить.',
          )}
        </NoticeBox>
      ) : (
        <Stack vertical>
          {items.map((item) => (
            <Stack.Item key={item.ref}>
              <Button
                fluid
                selected={item.ref === selectedItem}
                onClick={() => act('select_item', { ref: item.ref })}
              >
                {item.name}{' '}
                <Box as="span" color="label" fontSize="11px">
                  [{item.category}]
                </Box>
              </Button>
            </Stack.Item>
          ))}
        </Stack>
      )}
    </Section>
  );
}

function AppearanceSection({ data, act, t }: SectionProps) {
  const { customName, maskColor } = data;
  const normalizedColor = maskColor ? maskColor.toUpperCase() : '';

  return (
    <Section title={t('Appearance', 'Оформление')}>
      <Input
        fluid
        mb={0.8}
        maxLength={48}
        value={customName}
        placeholder={t('Custom name (optional)', 'Своё название (опционально)')}
        onChange={(value) => act('set_name', { value })}
      />
      <Stack align="center">
        <Stack.Item>
          <Button
            selected={!normalizedColor}
            tooltip={t('Automatic aura color', 'Автоматический цвет ауры')}
            onClick={() => act('set_color', { value: '' })}
          >
            {t('Auto', 'Авто')}
          </Button>
        </Stack.Item>
        {COLOR_PALETTE.map(([hex, en, ru]) => {
          const isSelected = normalizedColor === hex;
          return (
            <Stack.Item key={hex}>
              <Button
                tooltip={`${t(en, ru)} (${hex})`}
                onClick={() => act('set_color', { value: hex })}
                style={{
                  width: '22px',
                  height: '22px',
                  minWidth: '22px',
                  padding: 0,
                  borderRadius: '50%',
                  backgroundColor: hex,
                  border: isSelected
                    ? '2px solid #ffffff'
                    : '1px solid rgba(255, 255, 255, 0.25)',
                  boxShadow: isSelected ? `0 0 8px ${hex}` : 'none',
                }}
              />
            </Stack.Item>
          );
        })}
      </Stack>
    </Section>
  );
}

function ForecastSection({ data, act, t }: SectionProps) {
  const { profile, selectedItem, preview, needsShard, hasShard } = data;
  const chance = preview.matchChance;

  return (
    <Section title={t('Infusion Forecast', 'Прогноз инфузии')}>
      <ProgressBar
        value={profile.creationChance / 100}
        color={getChanceColor(profile.creationChance)}
      >
        {t('Enchantment success', 'Успех зачарования')} ·{' '}
        {profile.creationChance}%
      </ProgressBar>
      <Box mt={0.4} mb={0.6} color="average" fontSize="12px">
        {t(
          'Failure destroys the core. The item is kept.',
          'При неудаче ядро сгорит, предмет сохранится.',
        )}
      </Box>
      <LabeledList>
        {chance != null && (
          <LabeledList.Item
            label={t(
              'First property match on success',
              'Совпадение 1-го свойства при успехе',
            )}
          >
            {chance}%
          </LabeledList.Item>
        )}
        <LabeledList.Item label={t('Stability', 'Стабильность')}>
          {profile.effectiveStability}% · {t('Exhaust', 'Выхлоп')}{' '}
          {profile.effectiveExhaust}%
        </LabeledList.Item>
        <LabeledList.Item
          label={t('At least one distortion', 'Хотя бы одно искажение')}
        >
          {profile.debuffChance}%
        </LabeledList.Item>
        <LabeledList.Item label={t('Base roll', 'Базовый бросок')}>
          {profile.rollFloor}–{profile.rollCeiling}
          {profile.floorBonusPercent > 0 && (
            <Box as="span" ml={0.5} color="good">
              (+{profile.floorBonusPercent}%)
            </Box>
          )}
        </LabeledList.Item>
        <LabeledList.Item label={t('If active', 'При пробуждении')}>
          {profile.cooldownMin}–{profile.cooldownMax} {t('s', 'с')}
        </LabeledList.Item>
      </LabeledList>
      <Box mt={0.4} color="label" fontSize="11px">
        {t(
          'Individual properties have their own limits.',
          'У отдельных свойств свои пределы.',
        )}
      </Box>
      {!!needsShard && (
        <Box mt={0.4} color={hasShard ? 'good' : 'average'} fontSize="12px">
          {hasShard
            ? t(
                'Successful reinfusion consumes 1 shard.',
                'Успешная повторная инфузия потратит 1 осколок.',
              )
            : t(
                'Place 1 shard by the station and refresh.',
                'Положите 1 осколок у станции и обновите список.',
              )}
        </Box>
      )}
      <Button
        mt={1}
        fluid
        textAlign="center"
        color="good"
        icon="fire"
        fontSize={1.15}
        lineHeight={2.1}
        disabled={
          !selectedItem ||
          !preview.matches.length ||
          !hasShard ||
          data.waitingForHelper
        }
        onClick={() => act('craft')}
      >
        {t('Infuse Core', 'Вплавить ядро')}
      </Button>
    </Section>
  );
}
