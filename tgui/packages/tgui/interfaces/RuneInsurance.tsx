import type { CSSProperties, ReactNode } from 'react';
import { useEffect, useState } from 'react';
import { RestrictedInput } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  FONT_BODY,
  FONT_SMALL,
  type GuildAct,
  INK,
  INK_FAINT,
  INK_SOFT,
  PARCHMENT_SHADOW,
  SERIF,
  TITLE,
  TITLE_FONT,
  t,
  type UiLang,
} from './_common/guildWindow';

type ItemStatus = 'insurable' | 'insured' | 'insured_other' | 'refused';
type PolicyPlace = 'carried' | 'vault' | 'elsewhere';

type ItemRow = {
  ref: string;
  name: string;
  value: number;
  premium: number;
  status: ItemStatus;
  note: string | null;
};

type PolicyRow = {
  name: string;
  value: number;
  place: PolicyPlace;
};

type Claim = {
  tier: number;
  ready: BooleanLike;
  seconds_left: number;
};

type Tier = {
  tier: number;
  name: string;
  wait_seconds: number;
  fee: number;
  available: BooleanLike;
};

export type InsuranceData = {
  rate: number;
  rate_min: number;
  rate_max: number;
  min_premium: number;
  min_premium_arms: number;
  balance: number | null;
  can_set_rate: BooleanLike;
  items: ItemRow[];
  insure_all_cost: number;
  policies: PolicyRow[];
  vault_count: number;
  vault_value: number;
  claims_filed: number;
  claim: Claim | null;
  tiers: Tier[];
};

type SectionProps = { data: InsuranceData; lang: UiLang; act: GuildAct };

const placeLabel = (place: PolicyPlace, lang: UiLang) => {
  if (place === 'carried') return t(lang, 'Carried', 'При себе');
  if (place === 'vault') return t(lang, 'In the vault', 'В хранилище');
  return t(lang, 'Elsewhere', 'Где-то ещё');
};

const tierLabel = (tier: Tier, lang: UiLang) =>
  t(lang, tier.name, ['Обычная', 'Срочная', 'Немедленная'][tier.tier - 1] || tier.name);

const pageStyle: CSSProperties = {
  padding: '14px 20px',
  fontFamily: SERIF,
  color: INK,
  fontSize: FONT_BODY,
  lineHeight: 1.4,
};

const headingStyle: CSSProperties = {
  fontFamily: TITLE_FONT,
  color: TITLE,
  fontSize: '17px',
  fontWeight: 'bold',
  margin: '14px 0 4px 0',
  borderBottom: `1px solid ${INK_FAINT}`,
};

const rowStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  gap: '8px',
  padding: '3px 0',
  borderBottom: `1px dashed ${PARCHMENT_SHADOW}`,
};

const nameCellStyle: CSSProperties = {
  flex: 1,
  minWidth: 0,
  overflow: 'hidden',
  textOverflow: 'ellipsis',
  whiteSpace: 'nowrap',
};

const numberCellStyle: CSSProperties = {
  flex: '0 0 70px',
  textAlign: 'right',
  whiteSpace: 'nowrap',
};

const actionCellStyle: CSSProperties = {
  flex: '0 0 210px',
  textAlign: 'right',
};

const noteStyle: CSSProperties = {
  color: INK_SOFT,
  fontStyle: 'italic',
  fontSize: FONT_SMALL,
  margin: '4px 0',
};

const buttonStyle = (disabled = false): CSSProperties => ({
  fontFamily: SERIF,
  fontSize: FONT_BODY,
  padding: '1px 10px',
  color: disabled ? INK_FAINT : INK,
  background: disabled ? 'transparent' : 'var(--p-button-bg, transparent)',
  border: `1px ${disabled ? 'dashed' : 'solid'} ${disabled ? INK_FAINT : INK_SOFT}`,
  borderRadius: '2px',
  cursor: disabled ? 'default' : 'pointer',
});

const formatTime = (seconds: number) => {
  const minutes = Math.floor(seconds / 60);
  const rest = seconds % 60;
  return `${String(minutes).padStart(2, '0')}:${String(rest).padStart(2, '0')}`;
};

const formatWait = (seconds: number, lang: UiLang) => (seconds > 0 ? formatTime(seconds) : t(lang, 'at once', 'сразу'));

const formatFee = (fee: number, lang: UiLang) =>
  fee > 0 ? `${fee} ${t(lang, 'amna', 'амнов')}` : t(lang, 'free', 'бесплатно');

const InkButton = (props: { disabled?: boolean; title?: string; onClick: () => void; children: ReactNode }) => {
  const { disabled, title, onClick, children } = props;
  return (
    <button type="button" style={buttonStyle(disabled)} disabled={disabled} title={title} onClick={onClick}>
      {children}
    </button>
  );
};

const Heading = (props: { children: ReactNode }) => <div style={headingStyle}>{props.children}</div>;

const AccountSection = ({ data, lang, act }: SectionProps) => {
  const [rate, setRate] = useState(data.rate);
  const [valid, setValid] = useState(true);
  useEffect(() => setRate(data.rate), [data.rate]);
  const inRange = valid && rate >= data.rate_min && rate <= data.rate_max;

  return (
    <>
      <Heading>{t(lang, 'Account', 'Счёт')}</Heading>
      <div style={rowStyle}>
        <span style={nameCellStyle}>{t(lang, 'Balance', 'Баланс')}</span>
        <b>{data.balance === null ? t(lang, 'No account', 'Счёта нет') : `${data.balance} ${t(lang, 'amna', 'амнов')}`}</b>
      </div>
      <div style={rowStyle}>
        <span style={nameCellStyle}>
          {t(
            lang,
            `Premium: ${data.rate}% of an item's value (at least ${data.min_premium}; at least ${data.min_premium_arms} for armor and weapons)`,
            `Взнос: ${data.rate}% от цены вещи (не меньше ${data.min_premium}; для оружия и брони не меньше ${data.min_premium_arms})`,
          )}
        </span>
      </div>
      {!!data.can_set_rate && (
        <div style={rowStyle}>
          <span style={nameCellStyle}>
            {t(lang, 'Set the rate', 'Задать ставку')} ({data.rate_min}–{data.rate_max}%)
          </span>
          <RestrictedInput
            width="60px"
            value={rate}
            minValue={data.rate_min}
            maxValue={data.rate_max}
            onChange={(value: number) => setRate(value)}
            onValidationChange={(isValid: boolean) => setValid(isValid)}
            onEnter={(value: number) => act('set_rate', { rate: value })}
          />
          <InkButton disabled={!inRange} onClick={() => act('set_rate', { rate })}>
            {t(lang, 'Set', 'Задать')}
          </InkButton>
        </div>
      )}
    </>
  );
};

const ItemAction = ({ item, lang, act }: { item: ItemRow; lang: UiLang; act: GuildAct }) => {
  switch (item.status) {
    case 'insured':
      return (
        <InkButton disabled onClick={() => undefined}>
          {t(lang, 'Insured', 'Застраховано')}
        </InkButton>
      );
    case 'refused':
      return (
        <InkButton disabled title={item.note || undefined} onClick={() => undefined}>
          {t(lang, 'Insure', 'Застраховать')}
        </InkButton>
      );
    case 'insured_other':
      return (
        <InkButton
          title={t(
            lang,
            'Someone else holds a policy on this. Insuring it replaces theirs.',
            'На эту вещь есть чужой полис. Новая страховка его заменит.',
          )}
          onClick={() => act('insure', { ref: item.ref })}
        >
          {t(lang, "Insure (replaces another's)", 'Перестраховать (заменит чужой)')}
        </InkButton>
      );
    default:
      return (
        <InkButton onClick={() => act('insure', { ref: item.ref })}>{t(lang, 'Insure', 'Застраховать')}</InkButton>
      );
  }
};

const CarriedSection = ({ data, lang, act }: SectionProps) => {
  const noAccount = data.balance === null;
  return (
    <>
      <Heading>{t(lang, 'What you carry', 'Вещи при себе')}</Heading>
      {data.items.length === 0 ? (
        <div style={noteStyle}>
          {t(lang, 'You carry nothing the Guild could insure.', 'У вас нет вещей, подходящих для страховки.')}
        </div>
      ) : (
        <>
          <div style={{ ...rowStyle, color: INK_SOFT, fontSize: FONT_SMALL }}>
            <span style={nameCellStyle}>{t(lang, 'Item', 'Вещь')}</span>
            <span style={numberCellStyle}>{t(lang, 'Value', 'Цена')}</span>
            <span style={numberCellStyle}>{t(lang, 'Premium', 'Взнос')}</span>
            <span style={actionCellStyle} />
          </div>
          {data.items.map((item) => (
            <div key={item.ref} style={rowStyle}>
              <span style={nameCellStyle} title={item.note || item.name}>
                {item.name}
              </span>
              <span style={numberCellStyle}>{item.value}</span>
              <span style={numberCellStyle}>{item.premium}</span>
              <span style={actionCellStyle}>
                <ItemAction item={item} lang={lang} act={act} />
              </span>
            </div>
          ))}
          <div style={{ marginTop: '6px', textAlign: 'right' }}>
            <InkButton disabled={data.insure_all_cost <= 0 || noAccount} onClick={() => act('insure_all')}>
              {t(lang, 'Insure all', 'Застраховать всё')} ({data.insure_all_cost} {t(lang, 'amna', 'амнов')})
            </InkButton>
          </div>
          {data.insure_all_cost > (data.balance ?? 0) && (
            <div style={noteStyle}>
              {noAccount
                ? t(
                    lang,
                    'Open a bank account to pay insurance premiums.',
                    'Откройте банковский счёт для оплаты страховых взносов.',
                  )
                : t(
                    lang,
                    'Your balance does not cover everything. Only items you can afford will be insured.',
                    'На счёте не хватает на всё. Застрахуется лишь часть вещей в пределах баланса.',
                  )}
            </div>
          )}
        </>
      )}
    </>
  );
};

const PoliciesSection = ({ policies, lang }: { policies: PolicyRow[]; lang: UiLang }) => {
  return (
    <>
      <Heading>{t(lang, 'Your policies', 'Ваши полисы')}</Heading>
      {policies.length === 0 ? (
        <div style={noteStyle}>{t(lang, 'You hold no policies.', 'У вас нет полисов.')}</div>
      ) : (
        <>
          <div style={{ ...rowStyle, color: INK_SOFT, fontSize: FONT_SMALL }}>
            <span style={nameCellStyle}>{t(lang, 'Item', 'Вещь')}</span>
            <span style={numberCellStyle}>{t(lang, 'Insured at', 'Оценка')}</span>
            <span style={{ ...numberCellStyle, flexBasis: '100px' }}>{t(lang, 'Where', 'Где')}</span>
          </div>
          {policies.map((policy, index) => (
            <div key={index} style={rowStyle}>
              <span style={nameCellStyle}>{policy.name}</span>
              <span style={numberCellStyle}>{policy.value}</span>
              <span style={{ ...numberCellStyle, flexBasis: '100px' }}>{placeLabel(policy.place, lang)}</span>
            </div>
          ))}
        </>
      )}
    </>
  );
};

const VaultSection = ({ data, lang, act }: SectionProps) => {
  const { claim, tiers } = data;
  const openTiers = claim ? tiers.filter((tier) => tier.tier > claim.tier) : tiers;

  return (
    <>
      <Heading>{t(lang, 'Vault and claim', 'Хранилище и выдача')}</Heading>
      <div style={rowStyle}>
        <span style={nameCellStyle}>{t(lang, 'In the vault', 'В хранилище')}</span>
        <b>
          {t(
            lang,
            `${data.vault_count} ${data.vault_count === 1 ? 'item' : 'items'}, insured at ${data.vault_value} amna`,
            `${data.vault_count} шт., оценка ${data.vault_value} амнов`,
          )}
        </b>
      </div>
      {claim && !!claim.ready && (
        <div style={rowStyle}>
          <span style={nameCellStyle}>{t(lang, 'Your claim is ready.', 'Ваши вещи готовы к выдаче.')}</span>
          <InkButton onClick={() => act('collect')}>{t(lang, 'Collect', 'Забрать')}</InkButton>
        </div>
      )}
      {claim && !claim.ready && (
        <div style={rowStyle}>
          <span style={nameCellStyle}>{t(lang, 'Claim ready in', 'Выдача через')}</span>
          <b>{formatTime(claim.seconds_left)}</b>
        </div>
      )}
      {!claim?.ready &&
        openTiers.map((tier) => (
          <div key={tier.tier} style={rowStyle}>
            <span style={nameCellStyle}>
              {tierLabel(tier, lang)}: {formatWait(tier.wait_seconds, lang)}
            </span>
            <span style={{ whiteSpace: 'nowrap' }}>{formatFee(tier.fee, lang)}</span>
            <InkButton disabled={!tier.available} onClick={() => act('claim', { tier: tier.tier })}>
              {claim ? t(lang, 'Speed up', 'Ускорить') : t(lang, 'File claim', 'Запросить')}
            </InkButton>
          </div>
        ))}
      <div style={noteStyle}>
        {data.claims_filed > 0
          ? t(
              lang,
              'The Guild has honored your free claim. Every claim now carries a fee.',
              'Бесплатная выдача уже использована. Теперь каждая выдача платная.',
            )
          : t(
              lang,
              'The Guild honors your first claim free of charge at standard speed.',
              'Первая выдача с обычной скоростью бесплатна.',
            )}
      </div>
    </>
  );
};

/** Everything about insurance, shown by the insurance machine and by the guild banker. */
export const InsuranceSections = (props: SectionProps) => (
  <>
    <AccountSection {...props} />
    <CarriedSection {...props} />
    <PoliciesSection policies={props.data.policies} lang={props.lang} />
    <VaultSection {...props} />
  </>
);

export const RuneInsurance = () => {
  const { act, data } = useBackend<InsuranceData>();
  return (
    <Window width={620} height={720} theme="parchment">
      <Window.Content scrollable>
        <div style={pageStyle}>
          <InsuranceSections data={data} lang="en" act={act} />
        </div>
      </Window.Content>
    </Window>
  );
};
