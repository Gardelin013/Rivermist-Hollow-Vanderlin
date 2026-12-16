import { type ReactNode, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Icon,
  Input,
  LabeledList,
  NoticeBox,
  NumberInput,
  Section,
  Stack,
  Tabs,
  TextArea,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Translation = [english: string, russian: string];
type Translate = (...text: Translation) => string;
type Choices = Record<number, Translation>;
type Option = [id: number, label: string];
type Limits = [min: number, max: number];
type Organ = 'chest' | 'belly' | 'butt';
type CatalogEntry = {
  id: string;
  name: string;
  alternateName: string;
  desc: string;
  trigger: string;
  tag: string;
  pool: number;
  categories: number;
};
type NumericField = {
  id: string;
  label: string;
  min: number;
  max: number;
  rollMax: number;
  value: number | null;
};
type Resonance = {
  id: string;
  title: string;
  first: string;
  second: string;
  color: string;
  icon: string;
  ru: string;
  en: string;
};
type Settings = Record<`${Organ}_size`, number> & {
  activation_style: number;
  resonance: string;
  resonance_ru: string;
  resonance_en: string;
  spell_visibility: number;
  cooldown_seconds: number;
  growth: number;
  height: number;
  story_text: string;
  whisper_word: string;
};
type Data = {
  language: string;
  category: number;
  item_type: string;
  rarity: number;
  pool_flags: number;
  visual_mask: number;
  mask_color: string | null;
  settings: Settings;
  targetName: string | null;
  targetType: string | null;
  status: string | null;
  error: number;
  valid: number;
  canApply: number;
  canSpawn: number;
  effects: string[];
  debuffs: string[];
  effectCatalog: CatalogEntry[];
  debuffCatalog: CatalogEntry[];
  effectNumbers: { id: string; name: string; fields: NumericField[] }[];
  autoActivation: number;
  autoResonance: string | null;
  resonances: Resonance[];
  autoMask: number;
  finishPreviews: {
    masks: Record<string, string>;
    animations: Record<string, string>;
    paletteStart: number;
  };
  cooldownLimits: Limits;
  rollCeiling: number;
  organLimits: Record<Organ, Limits>;
  growthLimit: number;
  heightLimits: Limits;
  growthEffects: string[];
  heightEffect: string;
  morphEffect: string;
  storyEffect: string;
  whisperEffect: string;
  presets: {
    name: string;
    rarity: number;
    itemType: string;
    canApply: number;
  }[];
  presetsReadable: number;
  craftingEnabled: number;
  lootEnabled: number;
  lootChance: number;
};
type SectionProps = {
  data: Data;
  act: ReturnType<typeof useBackend<Data>>['act'];
  t: Translate;
};

const rarities: Translation[] = [
  ['Common', 'Обычный'],
  ['Uncommon', 'Необычный'],
  ['Rare', 'Редкий'],
  ['Epic', 'Эпический'],
  ['Mythic', 'Мифический'],
  ['Legendary', 'Легендарный'],
];

const masks: Choices = {
  0: ['None', 'Без маски'],
  1: ['Soot', 'Копоть'],
  2: ['Soft glow', 'Слабое свечение'],
  4: ['Distortion', 'Искажение'],
  5: ['Brightened sprite', 'Ярче обычного'],
  8: ['Ember', 'Уголёк'],
  9: ['Glagolitic runes', 'Глаголические руны'],
  10: ['Item sparks', 'Искры на предмете'],
  11: ['Match effect or pool', 'По эффекту или пулу'],
  12: ['Pulsing edge', 'Импульс'],
  13: ['Item aura', 'Аура предмета'],
  14: ['Golden seams', 'Золотые швы'],
  15: ['Frost fern', 'Морозный папоротник'],
  16: ['Ripple pool', 'Заводь'],
  17: ['Serpent enamel', 'Змеиная эмаль'],
  18: ['Star chart', 'Карта звёзд'],
  19: ['Amber honeycomb', 'Янтарные соты'],
  20: ['Living filigree', 'Живая филигрань'],
  21: ['Abyssal eyes', 'Очи бездны'],
  22: ['Malachite bands', 'Малахитовый срез'],
  23: ['Plum blossom', 'Сливовый цвет'],
  24: ['Peacock plumes', 'Павлинье перо'],
  25: ['Moonlit glass', 'Лунный витраж'],
};

const spellVisibilityModes: Choices = {
  0: ['Hide until identified', 'Скрывать до опознания'],
  1: ['Always visible', 'Всегда видно'],
  2: ['Always hidden', 'Всегда невидимо'],
};

const activationStyles: Choices = {
  0: ['None', 'Без анимации'],
  1: ['Random on each use', 'Случайная при каждой активации'],
  2: ['Flash', 'Вспышка'],
  3: ['Ring wave', 'Кольцевая волна'],
  4: ['Sigil', 'Сигил'],
  5: ['Eclipse', 'Затмение'],
  6: ['Ivy', 'Плющ'],
  7: ['Sparks', 'Фонтан искр'],
  8: ['Match effect or pool', 'По эффекту или пулу'],
  9: ['Force volley', 'Силовой залп'],
  10: ['Arcane shield', 'Магический щит'],
  12: ['Misty step', 'Туманный шаг'],
  13: ['Hex rune', 'Руна сглаза'],
  14: ['Blessing', 'Благословение'],
  15: ['Counterspell pulse', 'Антимагический импульс'],
  16: ['Classic sparks', 'Классические искры'],
  17: ['Moon moth', 'Лунная моль'],
  18: ['Twin moon koi', 'Карпы двух лун'],
  19: ['Hourglass', 'Песочные часы'],
  20: ['Wild rose', 'Дикая роза'],
  21: ['Ink raven', 'Ворон из туши'],
  22: ['Amethyst cluster', 'Аметистовая друза'],
  23: ['Crown of tides', 'Корона прилива'],
  24: ['Night lotus', 'Ночной лотос'],
};

const pools: [number, ...Translation][] = [
  [1, 'Combat', 'Боевой'],
  [2, 'Utility', 'Утилитарный'],
  [4, 'Chaos', 'Хаотичный'],
  [8, 'ERP', 'ЕРП'],
];

const categories: [number, ...Translation][] = [
  [1, 'Weapon', 'Оружие'],
  [2, 'Armor', 'Броня'],
  [4, 'Clothing', 'Одежда'],
  [8, 'Jewelry', 'Украшение'],
  [16, 'Toy', 'Игрушка'],
  [32, 'Ordinary item', 'Обычный предмет'],
];

const tabs = [
  ['base', 'Base & Rarity', 'База и редкость'],
  ['effects', 'Effects & Distortions', 'Эффекты и искажения'],
  ['resonance', 'Pairs', 'Сочетания'],
  ['visuals', 'Detailed Settings', 'Детальная настройка'],
  ['presets', 'Presets & Global Rules', 'Пресеты и общие настройки'],
];

export function ArtifactConstructor() {
  const { act, data } = useBackend<Data>();
  const [tab, setTab] = useState('base');
  const t: Translate = (en, ru) => (data.language === 'ru' ? ru : en);

  return (
    <Window
      title={t('Artifact Constructor', 'Конструктор артефактов')}
      width={830}
      height={710}
    >
      <Window.Content scrollable>
        <TargetSection data={data} act={act} t={t} />
        {!!data.status && (
          <NoticeBox danger={!!data.error}>{data.status}</NoticeBox>
        )}
        <Tabs>
          {tabs.map(([id, en, ru]) => (
            <Tabs.Tab key={id} selected={tab === id} onClick={() => setTab(id)}>
              {t(en, ru)}
            </Tabs.Tab>
          ))}
        </Tabs>
        {tab === 'base' && <BaseSection data={data} act={act} t={t} />}
        {tab === 'effects' && <EffectsSection data={data} act={act} t={t} />}
        {tab === 'resonance' && (
          <ResonanceSection data={data} act={act} t={t} />
        )}
        {tab === 'visuals' && <VisualSection data={data} act={act} t={t} />}
        {tab === 'presets' && <PresetsSection data={data} act={act} t={t} />}
      </Window.Content>
    </Window>
  );
}

function TargetSection({ data, act, t }: SectionProps) {
  const valid = !!data.valid;
  return (
    <Section
      title={t('Item', 'Предмет')}
      buttons={
        <>
          <Button icon="hand" onClick={() => act('use_held')}>
            {t('Use active hand', 'Из активной руки')}
          </Button>
          <Button icon="crosshairs" onClick={() => act('choose_target')}>
            {t('Choose nearby', 'Выбрать рядом')}
          </Button>
        </>
      }
    >
      <Stack align="center">
        <Stack.Item grow>
          <Box bold>
            {data.targetName || t('No target selected', 'Цель не выбрана')}
          </Box>
          {!!data.targetType && <Box color="label">{data.targetType}</Box>}
        </Stack.Item>
        <Stack.Item>
          <Button.Confirm
            icon="wand-magic-sparkles"
            disabled={!data.canApply}
            confirmContent={t('Replace properties', 'Заменить свойства')}
            onClick={() => act('apply')}
          >
            {t('Apply to target', 'Применить к цели')}
          </Button.Confirm>
          <Button
            icon="plus"
            disabled={!valid || !data.canSpawn}
            onClick={() => act('spawn')}
          >
            {t('Spawn', 'Создать')}
          </Button>
        </Stack.Item>
      </Stack>
      <Box mt={0.5} color={valid ? 'good' : 'average'}>
        <b>
          {data.effects.length}/{data.rarity}
        </b>{' '}
        {t('effects', 'свойств')} ·{' '}
        <b>
          {data.debuffs.length}/{data.rarity}
        </b>{' '}
        {t('distortions', 'искажений')}
      </Box>
    </Section>
  );
}

function BaseSection({ data, act, t }: SectionProps) {
  const category = categories.find(([flag]) => flag === data.category);
  return (
    <Section title={t('Item and rarity', 'Предмет и редкость')}>
      <LabeledList>
        <LabeledList.Item label={t('Spawn type', 'Тип создаваемого предмета')}>
          <TextField
            key={data.item_type}
            value={data.item_type}
            onSave={(value) => act('set_type', { value })}
            width="100%"
            t={t}
          />
        </LabeledList.Item>
        <LabeledList.Item label={t('Category', 'Категория')}>
          {category && t(category[1], category[2])}
        </LabeledList.Item>
        <LabeledList.Item label={t('Rarity', 'Редкость')}>
          <IndexedDropdown
            options={rarities.map(([en, ru], i) => `${i + 1} · ${t(en, ru)}`)}
            current={data.rarity}
            onChange={(value) => act('set_rarity', { value })}
          />
          <Box as="span" ml={1} color="label">
            {t(
              `Up to ${data.rarity} effects. Rarity roll ceiling: ${data.rollCeiling}.`,
              `До ${data.rarity} свойств. Потолок броска редкости: ${data.rollCeiling}.`,
            )}
          </Box>
        </LabeledList.Item>
        <LabeledList.Item label={t('Generation pools', 'Пулы генерации')}>
          {pools.map(([flag, en, ru]) => (
            <Button.Checkbox
              key={flag}
              checked={!!(data.pool_flags & flag)}
              tooltip={t(
                'Allow this pool in the design and random rolls.',
                'Разрешить пул при выборе и случайной генерации.',
              )}
              onClick={() => act('toggle_pool', { pool: flag })}
            >
              {t(en, ru)}
            </Button.Checkbox>
          ))}
        </LabeledList.Item>
        <LabeledList.Item
          label={t('Activation cooldown', 'Перезарядка активации')}
        >
          <NumberInput
            width={7}
            value={data.settings.cooldown_seconds || data.cooldownLimits[0]}
            minValue={data.cooldownLimits[0]}
            maxValue={data.cooldownLimits[1]}
            step={1}
            unit={t('s', 'с')}
            onChange={(value) =>
              act('set_setting', { key: 'cooldown_seconds', value })
            }
          />
          <Button
            ml={1}
            selected={!data.settings.cooldown_seconds}
            tooltip={t(
              'Roll a duration when the artifact is created.',
              'Бросить длительность при создании артефакта.',
            )}
            onClick={() =>
              act('set_setting', { key: 'cooldown_seconds', value: 0 })
            }
          >
            {t('Automatic', 'Автоматически')}
          </Button>
          <Box as="span" ml={1} color="label">
            {data.cooldownLimits[0]}–{data.cooldownLimits[1]} {t('s', 'с')}
          </Box>
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
}

function EffectsSection({ data, act, t }: SectionProps) {
  const [query, setQuery] = useState('');
  const [pool, setPool] = useState(-1);
  const [category, setCategory] = useState(0);
  const poolOptions: Option[] = [
    [-1, t('All pools', 'Все пулы')],
    [0, t('General distortions', 'Общие искажения')],
    ...pools.map(([flag, en, ru]): Option => [flag, t(en, ru)]),
  ];
  const categoryOptions: Option[] = [
    [0, t('This item', 'Этот предмет')],
    [63, t('All categories', 'Все категории')],
    ...categories.map(([flag, en, ru]): Option => [flag, t(en, ru)]),
  ];
  const search = query.toLowerCase().trim().split(/\s+/);
  const matches = (entry: CatalogEntry) => {
    const text = [entry.name, entry.alternateName, entry.tag]
      .join(' ')
      .toLowerCase();
    return (
      (entry.categories & (category || data.category)) !== 0 &&
      (pool === -1 || pool === entry.pool) &&
      search.every((term) => text.includes(term))
    );
  };
  const compatible = (entry: CatalogEntry) =>
    !!(entry.categories & data.category) &&
    (!entry.pool || !!(entry.pool & data.pool_flags));

  return (
    <>
      <Section
        title={t('Catalog filters', 'Фильтры каталога')}
        buttons={
          <Button icon="dice" onClick={() => act('randomize')}>
            {t('Roll effects', 'Случайный набор')}
          </Button>
        }
      >
        <Stack>
          <Stack.Item grow>
            <Input
              fluid
              placeholder={t(
                'Search by name or tag',
                'Поиск по названию или тегу',
              )}
              value={query}
              onChange={setQuery}
            />
          </Stack.Item>
          <Stack.Item>
            <FilterDropdown
              options={poolOptions}
              value={pool}
              onChange={setPool}
            />
          </Stack.Item>
          <Stack.Item>
            <FilterDropdown
              options={categoryOptions}
              value={category}
              onChange={setCategory}
            />
          </Stack.Item>
        </Stack>
      </Section>
      <Stack>
        <Stack.Item basis="53%">
          <EffectPicker
            title={t('Effects', 'Эффекты')}
            catalog={data.effectCatalog}
            selected={data.effects}
            maximum={data.rarity}
            onAdd={(id) => act('add_effect', { id })}
            onRemove={(id) => act('remove_effect', { id })}
            {...{ matches, compatible, t }}
          />
        </Stack.Item>
        <Stack.Item grow>
          <EffectPicker
            title={t('Distortions', 'Искажения')}
            catalog={data.debuffCatalog}
            selected={data.debuffs}
            maximum={data.rarity}
            onAdd={(id) => act('add_debuff', { id })}
            onRemove={(id) => act('remove_debuff', { id })}
            {...{ matches, compatible, t }}
          />
        </Stack.Item>
      </Stack>
    </>
  );
}

function FilterDropdown({
  options,
  value,
  onChange,
}: {
  options: Option[];
  value: number;
  onChange: (id: number) => void;
}) {
  return (
    <Dropdown
      width={13}
      options={options.map(([, label]) => label)}
      selected={options.find(([id]) => id === value)?.[1]}
      onSelected={(label) => {
        const option = options.find(([, name]) => name === label);
        if (option) onChange(option[0]);
      }}
    />
  );
}

function EffectPicker({
  title,
  catalog,
  selected,
  maximum,
  onAdd,
  onRemove,
  matches,
  compatible,
  t,
}: {
  title: string;
  catalog: CatalogEntry[];
  selected: string[];
  maximum: number;
  onAdd: (id: string) => void;
  onRemove: (id: string) => void;
  matches: (entry: CatalogEntry) => boolean;
  compatible: (entry: CatalogEntry) => boolean;
  t: Translate;
}) {
  const available = catalog.filter(
    (entry) => !selected.includes(entry.id) && matches(entry),
  );
  const full = selected.length >= maximum;
  return (
    <Section title={`${title} · ${selected.length}/${maximum}`}>
      {selected.map((id) => {
        const entry = catalog.find((effect) => effect.id === id);
        return (
          <EffectRow key={id} entry={entry || { name: id }}>
            <Button
              icon="minus"
              color="bad"
              tooltip={t('Remove', 'Убрать')}
              onClick={() => onRemove(id)}
            />
          </EffectRow>
        );
      })}
      <Box mt={selected.length ? 1 : 0} height="22rem" overflowY="auto">
        {available.map((entry) => {
          const allowed = compatible(entry);
          const tooltip = !allowed
            ? t(
                'Enable its pool and choose a compatible item category.',
                'Включите пул и выберите совместимую категорию предмета.',
              )
            : full
              ? t(
                  'Rarity limit reached.',
                  'Достигнут предел для этой редкости.',
                )
              : t('Add', 'Добавить');
          return (
            <EffectRow key={entry.id} entry={entry}>
              <Button
                icon="plus"
                tooltip={tooltip}
                disabled={!allowed || full}
                onClick={() => onAdd(entry.id)}
              />
            </EffectRow>
          );
        })}
        {available.length === 0 && (
          <Box color="label">{t('No matching entries', 'Совпадений нет')}</Box>
        )}
      </Box>
    </Section>
  );
}

function EffectRow({
  entry,
  children,
}: {
  entry: Pick<CatalogEntry, 'name'> &
    Partial<Pick<CatalogEntry, 'desc' | 'trigger' | 'tag'>>;
  children: ReactNode;
}) {
  return (
    <Stack mb={0.75} align="start">
      <Stack.Item grow>
        <Box bold>{entry.name}</Box>
        <Box color="label" fontSize={0.9}>
          {entry.desc}
        </Box>
        <Box color="label" fontSize={0.8}>
          {[entry.trigger, entry.tag].filter(Boolean).join(' · ')}
        </Box>
      </Stack.Item>
      <Stack.Item>{children}</Stack.Item>
    </Stack>
  );
}

function ResonanceSection({ data, act, t }: SectionProps) {
  const { effects, settings, autoResonance, resonances, effectCatalog } = data;
  const [inspected, setInspected] = useState('');
  const mode = settings.resonance;
  const active = mode === 'auto' ? autoResonance : mode;
  const current = resonances.find((entry) => entry.id === active);
  const pair =
    resonances.find((entry) => entry.id === inspected) ??
    current ??
    resonances[0];
  if (!pair) {
    return null;
  }
  const entries = [pair.first, pair.second].map((path) =>
    effectCatalog.find((entry) => entry.id === path),
  );
  const missing = (entry: Resonance) =>
    Number(!effects.includes(entry.first)) +
    Number(!effects.includes(entry.second));
  const added = missing(pair);
  const space = data.rarity - effects.length;
  const compatible = entries.every(
    (entry) =>
      entry && entry.pool & data.pool_flags && entry.categories & data.category,
  );
  const fixed = mode === pair.id;
  const canAdd = compatible && added <= space;
  const animate =
    settings.activation_style === 8 && settings.spell_visibility !== 2;
  const pick = (id: string) => {
    setInspected('');
    act('choose_resonance', { id });
  };
  const sentence =
    data.language === 'ru'
      ? (fixed && settings.resonance_ru) || pair.ru
      : (fixed && settings.resonance_en) || pair.en;
  return (
    <>
      <Section
        title={t('Awakening pairs', 'Сочетания при пробуждении')}
        buttons={
          <>
            <Button selected={mode === 'auto'} onClick={() => pick('auto')}>
              {t('Automatic', 'Автоподбор')}
            </Button>
            <Button selected={mode === 'none'} onClick={() => pick('none')}>
              {t('Off', 'Отключить')}
            </Button>
          </>
        }
      >
        <Box color="label">
          {t('Current', 'Сейчас')} ·{' '}
          <Box as="span" bold style={{ color: current?.color }}>
            {mode === 'none'
              ? t('Disabled', 'Отключено')
              : (current?.title ?? t('No complete pair', 'Нет полной пары'))}
          </Box>
          {' · '}
          {t(`Free slots ${space}`, `Свободных мест — ${space}`)}
        </Box>
        <Box mt={0.6}>
          {t(
            'Both powers must succeed in the same awakening. Automatic mode chooses the first matching pair in the list.',
            'Оба свойства должны сработать за одно пробуждение. Автоподбор берёт первую подходящую пару из списка.',
          )}
        </Box>
      </Section>
      <Stack>
        <Stack.Item width="244px">
          <Section title={t('Pairs', 'Пары')} height="370px" scrollable>
            {resonances.map((entry) => (
              <Button
                key={entry.id}
                fluid
                selected={pair.id === entry.id}
                icon={
                  active === entry.id
                    ? 'star'
                    : !missing(entry)
                      ? 'check'
                      : 'plus'
                }
                onClick={() => setInspected(entry.id)}
              >
                {entry.title}
              </Button>
            ))}
          </Section>
        </Stack.Item>
        <Stack.Item grow style={{ minWidth: 0 }}>
          <Section
            title={<Box style={{ color: pair.color }}>{pair.title}</Box>}
            buttons={
              <Button
                icon="play"
                onClick={() => act('preview_resonance', { id: pair.id })}
              >
                {t('Preview on me', 'Показать на мне')}
              </Button>
            }
          >
            <Stack align="center">
              <Stack.Item>
                <img
                  width={64}
                  height={64}
                  alt={pair.title}
                  src={`data:image/png;base64,${pair.icon}`}
                  style={{ imageRendering: 'pixelated' }}
                />
              </Stack.Item>
              <Stack.Item grow style={{ minWidth: 0 }}>
                <Box bold mb={0.5}>
                  {entries.map((entry) => entry?.name).join(' + ')}
                </Box>
                <Box italic style={{ overflowWrap: 'anywhere' }}>
                  {sentence}
                </Box>
              </Stack.Item>
            </Stack>
            <Button
              fluid
              mt={0.8}
              textAlign="center"
              disabled={fixed || !canAdd}
              icon={fixed ? 'check' : 'thumbtack'}
              onClick={() => pick(pair.id)}
            >
              {fixed
                ? t('Pinned', 'Пара закреплена')
                : !compatible
                  ? t('Check item and pools', 'Проверьте основу и пулы')
                  : added > space
                    ? t(
                        `Free up ${added - space} more slot${added - space === 1 ? '' : 's'}`,
                        `Нужно ещё мест — ${added - space}`,
                      )
                    : added
                      ? t(
                          `Add missing powers (${added}) and pin`,
                          `Добавить свойства (${added}) и закрепить`,
                        )
                      : t('Pin this pair', 'Закрепить эту пару')}
            </Button>
            {!animate && (
              <Box color="average" mt={0.6}>
                {t(
                  'For the extra animation select automatic activation and enable spell visuals in Detailed Settings.',
                  'Для анимации пары выберите активацию «По эффекту или пулу» и включите видимость заклинаний в детальной настройке.',
                )}
              </Box>
            )}
          </Section>
          <Section title={t('Wielder message', 'Сообщение носителю')}>
            {fixed ? (
              <LabeledList>
                {(['ru', 'en'] as const).map((lang) => {
                  const key = `resonance_${lang}` as const;
                  return (
                    <LabeledList.Item key={key} label={lang.toUpperCase()}>
                      <TextField
                        key={`${pair.id}-${settings[key]}`}
                        width="100%"
                        maxLength={140}
                        value={settings[key]}
                        placeholder={pair[lang]}
                        onSave={(value) => act('set_setting', { key, value })}
                        t={t}
                      />
                    </LabeledList.Item>
                  );
                })}
              </LabeledList>
            ) : (
              <Box>{data.language === 'ru' ? pair.en : pair.ru}</Box>
            )}
            <Box color="label" mt={0.6}>
              {fixed
                ? t(
                    'Leave a translation blank to use the default. Changing the pinned pair resets both lines.',
                    'Пустая строка вернёт исходный текст. При смене пары обе реплики сбросятся.',
                  )
                : t(
                    'Pin a pair to edit its Russian and English lines.',
                    'Закрепите пару, чтобы изменить реплики на русском и английском.',
                  )}
            </Box>
          </Section>
        </Stack.Item>
      </Stack>
    </>
  );
}

function VisualSection({ data, act, t }: SectionProps) {
  const { effects, settings } = data;
  const set = (key: keyof Settings, value: string | number) =>
    act('set_setting', { key, value });
  const resolvedMask =
    data.visual_mask === 11 ? data.autoMask : data.visual_mask;
  const patterned = resolvedMask >= data.finishPreviews.paletteStart;
  const hasMorph = effects.includes(data.morphEffect);
  const hasPhrase = effects.includes(data.whisperEffect);
  const hasGrowth = data.growthEffects.some((id) => effects.includes(id));
  const hasHeight = effects.includes(data.heightEffect);
  const organSizes: [Organ, string][] = [
    ['chest', t('Breasts', 'Грудь')],
    ['belly', t('Belly', 'Живот')],
    ['butt', t('Buttocks', 'Ягодицы')],
  ];
  return (
    <>
      <EffectNumbersSection data={data} act={act} t={t} />
      <Section title={t('Appearance', 'Внешний вид')}>
        <LabeledList>
          <LabeledList.Item label={t('Mask', 'Маска')}>
            <VisualDropdown
              choices={masks}
              current={data.visual_mask}
              onChange={(value) => act('set_mask', { value })}
              t={t}
            />
            <Button
              ml={1}
              icon="dice"
              tooltip={t(
                'Sparks are chosen manually.',
                'Искры выбираются вручную.',
              )}
              onClick={() => act('roll_mask')}
            >
              {t('Roll a mask', 'Случайная маска')}
            </Button>
            <Button
              icon="eye"
              disabled={!data.targetName}
              onClick={() => act('preview_mask')}
            >
              {t('Preview mask', 'Проверить маску')}
            </Button>
            <FinishStrip
              icons={data.finishPreviews.masks}
              choices={masks}
              current={data.visual_mask}
              onChange={(value) => act('set_mask', { value })}
              t={t}
            />
            {data.visual_mask === 11 && (
              <Box mt={0.5} color="label">
                {t(...masks[data.autoMask])}
              </Box>
            )}
          </LabeledList.Item>
          <LabeledList.Item label={t('Color #RRGGBB', 'Цвет #RRGGBB')}>
            <TextField
              key={data.mask_color || 'auto'}
              value={data.mask_color || ''}
              onSave={(value) => act('set_color', { value })}
              maxLength={7}
              t={t}
            />
            <Button
              mt={0.5}
              selected={!data.mask_color}
              onClick={() => act('set_color', { value: '' })}
            >
              {patterned
                ? t('Original palette', 'Исходная палитра')
                : t('Use the first effect’s color', 'Цвет первого эффекта')}
            </Button>
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section title={t('Activation animation', 'Анимация активации')}>
        <LabeledList>
          <LabeledList.Item label={t('Animation', 'Анимация')}>
            <VisualDropdown
              choices={activationStyles}
              current={settings.activation_style}
              onChange={(value) => set('activation_style', value)}
              t={t}
            />
            <Button
              ml={1}
              icon="play"
              disabled={!settings.activation_style}
              onClick={() => act('preview_activation')}
            >
              {t('Play preview', 'Проверить анимацию')}
            </Button>
            <FinishStrip
              icons={data.finishPreviews.animations}
              choices={activationStyles}
              current={settings.activation_style}
              onChange={(value) => set('activation_style', value)}
              t={t}
            />
            {settings.activation_style === 8 && (
              <Box mt={0.5} color="label">
                {t(...activationStyles[data.autoActivation])}
              </Box>
            )}
            <Box mt={0.5} color="label">
              {t(
                'Manual activation shows the animation on the wearer and recipients.',
                'При ручной активации анимацию видно на носителе и получателях эффекта.',
              )}
            </Box>
          </LabeledList.Item>
          <LabeledList.Item label={t('Spell visuals', 'Визуалы заклинаний')}>
            <VisualDropdown
              choices={spellVisibilityModes}
              current={settings.spell_visibility ?? 0}
              onChange={(value) => set('spell_visibility', value)}
              t={t}
            />
          </LabeledList.Item>
        </LabeledList>
      </Section>
      {effects.includes(data.storyEffect) && (
        <Section title={t('Item’s Memory', 'Память предмета')}>
          <TextField
            key={settings.story_text}
            multiline
            value={settings.story_text}
            onSave={(value) => set('story_text', value)}
            maxLength={600}
            t={t}
          />
        </Section>
      )}
      <Section title={t('ERP settings', 'Настройки ЕРП')}>
        <Box mb={1} color="label">
          {t(
            'Intimate Artifact Magic is opt-in for every participant. Shared effects also respect the target’s incoming magic preference.',
            'Каждый участник включает согласие на интимную магию артефактов. Совместные эффекты также учитывают настройку входящей магии у цели.',
          )}
        </Box>
        {!(hasMorph || hasPhrase || hasGrowth || hasHeight) ? (
          <Box color="label">
            {t(
              'Select a morph or a code phrase effect to edit its parameters.',
              'Выберите морф или свойство с кодовой фразой, чтобы настроить его параметры.',
            )}
          </Box>
        ) : (
          <LabeledList>
            {hasMorph &&
              organSizes.map(([key, label]) => (
                <SizeField
                  key={key}
                  label={label}
                  limits={data.organLimits[key]}
                  value={settings[`${key}_size`]}
                  onChange={(value) => set(`${key}_size`, value)}
                />
              ))}
            {hasGrowth && (
              <SizeField
                label={t('Base growth', 'Базовая прибавка')}
                limits={[1, data.growthLimit]}
                value={settings.growth}
                onChange={(value) => set('growth', value)}
              />
            )}
            {hasHeight && (
              <LabeledList.Item
                label={t('Height multiplier', 'Множитель роста')}
              >
                <NumberInput
                  width={7}
                  value={settings.height}
                  minValue={data.heightLimits[0]}
                  maxValue={data.heightLimits[1]}
                  step={0.05}
                  unit="×"
                  onChange={(value) => set('height', value)}
                />
              </LabeledList.Item>
            )}
            {hasPhrase && (
              <LabeledList.Item label={t('Code phrase', 'Кодовая фраза')}>
                <TextField
                  key={settings.whisper_word}
                  value={settings.whisper_word}
                  onSave={(value) => set('whisper_word', value)}
                  maxLength={36}
                  t={t}
                />
              </LabeledList.Item>
            )}
          </LabeledList>
        )}
      </Section>
    </>
  );
}

function PresetsSection({ data, act, t }: SectionProps) {
  const [name, setName] = useState('');
  const presetName = name.trim();
  const exists = data.presets.some((preset) => preset.name === presetName);
  const disabled = !data.valid || !data.presetsReadable || !presetName;
  const save = () => act('save_preset', { name: presetName });
  return (
    <>
      <Section title={t('Global rules', 'Общие настройки')}>
        <LabeledList>
          <LabeledList.Item label={t('Crafting and loot', 'Крафт и добыча')}>
            <Button.Checkbox
              checked={!!data.craftingEnabled}
              onClick={() =>
                act('set_crafting', { enabled: Number(!data.craftingEnabled) })
              }
            >
              {t('Allow crafting', 'Разрешить крафт')}
            </Button.Checkbox>
            <Button.Checkbox
              checked={!!data.lootEnabled}
              onClick={() =>
                act('set_loot', { enabled: Number(!data.lootEnabled) })
              }
            >
              {t('Generate in loot', 'Создавать в добыче')}
            </Button.Checkbox>
          </LabeledList.Item>
          <LabeledList.Item
            label={t('Chance per loot item', 'Шанс на предмет добычи')}
          >
            <NumberInput
              width={6}
              value={data.lootChance}
              minValue={0.5}
              maxValue={1.5}
              step={0.01}
              unit="%"
              onChange={(value) => act('set_loot_chance', { value })}
            />
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section title={t('Save current design', 'Сохранить текущий артефакт')}>
        {!data.presetsReadable && (
          <NoticeBox danger>
            {t(
              'The preset file is unavailable for writing.',
              'Файл пресетов недоступен для записи.',
            )}
          </NoticeBox>
        )}
        <Stack>
          <Stack.Item grow>
            <Input
              fluid
              placeholder={t('Preset name', 'Имя пресета')}
              value={name}
              onChange={setName}
              maxLength={64}
            />
          </Stack.Item>
          <Stack.Item>
            {exists ? (
              <Button.Confirm
                icon="save"
                disabled={disabled}
                confirmContent={t('Overwrite', 'Перезаписать')}
                onClick={save}
              >
                {t('Save artifact', 'Сохранить артефакт')}
              </Button.Confirm>
            ) : (
              <Button icon="save" disabled={disabled} onClick={save}>
                {t('Save artifact', 'Сохранить артефакт')}
              </Button>
            )}
          </Stack.Item>
        </Stack>
      </Section>
      <Section title={t('Saved presets', 'Сохранённые пресеты')}>
        {data.presets.length === 0 && (
          <Box color="label">
            {t('No saved presets', 'Сохранённых пресетов нет')}
          </Box>
        )}
        {data.presets.map((preset) => (
          <Stack key={preset.name} align="center" mb={1}>
            <Stack.Item grow>
              <Box bold>{preset.name}</Box>
              <Box color="label">
                {t(...rarities[preset.rarity - 1])} · {preset.itemType}
              </Box>
            </Stack.Item>
            <Stack.Item>
              <Button onClick={() => act('load_preset', { name: preset.name })}>
                {t('Load', 'Загрузить')}
              </Button>
              <Button.Confirm
                disabled={!preset.canApply}
                confirmContent={t('Replace properties', 'Заменить свойства')}
                onClick={() => act('apply_preset', { name: preset.name })}
              >
                {t('Apply', 'Применить')}
              </Button.Confirm>
              <Button
                disabled={!data.canSpawn}
                onClick={() => act('spawn_preset', { name: preset.name })}
              >
                {t('Spawn', 'Создать')}
              </Button>
              <Button.Confirm
                icon="trash"
                color="bad"
                confirmContent={t('Delete preset', 'Удалить пресет')}
                onClick={() => act('delete_preset', { name: preset.name })}
              >
                {t('Delete', 'Удалить')}
              </Button.Confirm>
            </Stack.Item>
          </Stack>
        ))}
      </Section>
    </>
  );
}

function EffectNumbersSection({ data, act, t }: SectionProps) {
  return (
    <Section
      title={t('Effect numbers', 'Числа свойств')}
      buttons={
        <Button
          icon="dice"
          disabled={!data.effectNumbers.length}
          onClick={() => act('roll_effect_numbers')}
        >
          {t('Reroll numbers', 'Перебросить числа')}
        </Button>
      }
    >
      {data.effectNumbers.length === 0 && (
        <Box color="label">
          {t(
            'Select an effect with numeric parameters.',
            'Выберите свойство с числовыми параметрами.',
          )}
        </Box>
      )}
      {data.effectNumbers.map((effect) => (
        <Section title={effect.name} key={effect.id}>
          <LabeledList>
            {effect.fields.map((field) => {
              const setValue = (value: number | null) =>
                act('set_effect_number', {
                  id: effect.id,
                  field: field.id,
                  value,
                });
              return (
                <LabeledList.Item key={field.id} label={field.label}>
                  <NumberInput
                    width={7}
                    value={field.value ?? field.min}
                    minValue={field.min}
                    maxValue={field.max}
                    step={1}
                    onChange={setValue}
                  />
                  <Button
                    ml={1}
                    selected={field.value == null}
                    onClick={() => setValue(null)}
                  >
                    {t('Roll on creation', 'Бросок при создании')} {field.min}–
                    {field.rollMax}
                  </Button>
                </LabeledList.Item>
              );
            })}
          </LabeledList>
        </Section>
      ))}
    </Section>
  );
}

function FinishStrip({
  icons,
  choices,
  current,
  onChange,
  t,
}: {
  icons: Record<string, string>;
  choices: Choices;
  current: number;
  onChange: (id: number) => void;
  t: Translate;
}) {
  return (
    <Box mt={0.6} style={{ display: 'flex', flexWrap: 'wrap', gap: '4px' }}>
      {Object.entries(choices).map(([key, label]) => {
        const id = Number(key);
        const image = icons[key];
        const name = t(...label);
        return (
          <Button
            key={id}
            selected={current === id}
            tooltip={name}
            aria-label={name}
            width="40px"
            height="40px"
            m={0}
            p="4px"
            style={{ display: 'grid', placeItems: 'center' }}
            onClick={() => onChange(id)}
          >
            {image ? (
              <img
                src={`data:image/png;base64,${image}`}
                width={32}
                height={32}
                alt={name}
                style={{ imageRendering: 'pixelated' }}
              />
            ) : (
              <Icon
                name={
                  id === 0 ? 'ban' : id === 1 ? 'dice' : 'wand-magic-sparkles'
                }
                size={1.5}
              />
            )}
          </Button>
        );
      })}
    </Box>
  );
}

function VisualDropdown({
  choices,
  current,
  onChange,
  t,
}: {
  choices: Choices;
  current: number;
  onChange: (id: number) => void;
  t: Translate;
}) {
  const labels = Object.entries(choices).map(
    ([id, names]): Option => [Number(id), t(...names)],
  );
  return (
    <Dropdown
      options={labels.map(([, label]) => label)}
      selected={t(...choices[current])}
      onSelected={(choice) => {
        const option = labels.find(([, label]) => label === choice);
        if (option) onChange(option[0]);
      }}
      width={16}
    />
  );
}

function TextField({
  value,
  onSave,
  placeholder,
  width,
  maxLength,
  multiline,
  t,
}: {
  value: string;
  onSave: (text: string) => void;
  placeholder?: string;
  width?: string;
  maxLength?: number;
  multiline?: boolean;
  t: Translate;
}) {
  const [draft, setDraft] = useState(value);
  const save = () => onSave(draft);
  return (
    <Stack>
      <Stack.Item grow>
        {multiline ? (
          <TextArea
            value={draft}
            onChange={setDraft}
            height={7}
            maxLength={maxLength}
          />
        ) : (
          <Input
            width={width}
            placeholder={placeholder}
            value={draft}
            onChange={setDraft}
            onEnter={save}
            maxLength={maxLength}
          />
        )}
      </Stack.Item>
      <Stack.Item>
        <Button icon="check" disabled={draft === value} onClick={save}>
          {t('Apply', 'Применить')}
        </Button>
      </Stack.Item>
    </Stack>
  );
}

function IndexedDropdown({
  options,
  current,
  onChange,
}: {
  options: string[];
  current: number;
  onChange: (id: number) => void;
}) {
  return (
    <Dropdown
      options={options}
      selected={options[current - 1]}
      onSelected={(option) => onChange(options.indexOf(option) + 1)}
      width={16}
    />
  );
}

function SizeField({
  label,
  limits: [min, max],
  value,
  onChange,
}: {
  label: string;
  limits: Limits;
  value: number;
  onChange: (size: number) => void;
}) {
  const options = Array.from({ length: max - min + 1 }, (_, index) =>
    String(index + min),
  );
  return (
    <LabeledList.Item label={label}>
      <Dropdown
        options={options}
        selected={String(value)}
        onSelected={(option) => onChange(Number(option))}
        width={5}
      />
    </LabeledList.Item>
  );
}
