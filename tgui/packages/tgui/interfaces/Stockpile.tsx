//RMH EDITED - new file: TGUI parchment storefront for the TOWN STOCKPILE
//and the STOCKPILE EXTRACTOR (/obj/structure/fake_machine/stockpile and
///obj/structure/fake_machine/stockpile_withdraw). Shares the parchment theme.
import { useState } from 'react';
import type { CSSProperties } from 'react';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { TradeCatalog, tradePageStyle, tradeRowStyle } from './_common/TradeCatalog';
import type { TradeCatalogRow, TradeCategory } from './_common/TradeCatalog';
import { TradeItemName } from './_common/TradeItemName';
import type { TradeItemTooltip, TradeTooltipFields } from './_common/TradeItemName';

// ---------------------------------------------------------------------------
// Types (match stockpile ui_data)
// ---------------------------------------------------------------------------
type StockVariant = {
  key: string;
  name: string;
  grade?: number | null;
  held: number;
  limit: number;
  payout: number;
  price: number;
};

type StockItem = TradeTooltipFields & {
  ref: string;
  name: string;
  desc: string;
  category: string;
  held: number;
  limit?: number | null;
  price: number;
  payout?: number;
  accept_enabled?: BooleanLike;
  oversupply?: number | null;
  quality_key?: string;
  revision?: number;
  variants?: StockVariant[];
  disabled: BooleanLike;
  affordable: BooleanLike;
};

type Bounty = {
  id: string;
  name: string;
  payout: number;
  percent: BooleanLike;
};

type StockpileData = {
  title: string;
  budget: number;
  can_read: BooleanLike;
  is_full: BooleanLike;
  items: StockItem[];
  /** Static data: catalogue tooltips keyed by a stock row's ref. */
  tooltips?: Record<string, TradeItemTooltip>;
  categories?: string[];
  local_categories?: TradeCategory[];
  local_rows?: LocalItem[];
  bounties?: Bounty[];
};

type LocalItem = TradeCatalogRow & {
  available_count?: number;
  price: number;
  revision: number;
};

type ActFn = (action: string, params?: Record<string, unknown>) => void;

// ---------------------------------------------------------------------------
// Parchment style tokens (consume --p-* vars from the parchment theme)
// ---------------------------------------------------------------------------
const SERIF = '"Lora", Georgia, serif';
const FONT_SMALL = 'var(--p-font-small)';
const FONT_BODY = 'var(--p-font-body)';
const FONT_LEAD = 'var(--p-font-lead)';
const INK = 'var(--p-ink)';
const INK_SOFT = 'var(--p-ink-soft)';
const INK_FAINT = 'var(--p-ink-faint)';
const PARCHMENT_SHADOW = 'var(--p-bg-shadow)';
const SEAL_RED = 'var(--p-seal-red)';
const SEAL_GREEN = 'var(--p-seal-green)';
const SEAL_AMBER = 'var(--p-seal-amber)';
const BUTTON_BG = 'var(--p-button-bg)';
const TITLE = 'var(--p-title)';
const TITLE_FONT = 'var(--p-title-font)';

const titleStyle: CSSProperties = {
  textAlign: 'center',
  fontSize: '20px',
  fontWeight: 'bold',
  fontFamily: TITLE_FONT,
  color: TITLE,
  margin: '0 0 8px 0',
};

const fieldRowStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  padding: '5px 0',
  borderBottom: `1px dashed ${PARCHMENT_SHADOW}`,
  fontSize: FONT_BODY,
};

const inkButtonStyle = (opts: { color?: string; disabled?: boolean } = {}): CSSProperties => {
  const col = opts.color || INK;
  return {
    fontFamily: SERIF,
    fontSize: FONT_LEAD,
    fontWeight: 'bold',
    padding: '2px 10px',
    color: col,
    background: opts.disabled ? 'transparent' : BUTTON_BG,
    border: opts.disabled ? `1px dashed ${INK_FAINT}` : `1px solid ${col}`,
    borderRadius: '2px',
    cursor: opts.disabled ? 'default' : 'pointer',
    opacity: opts.disabled ? 0.7 : 1,
    whiteSpace: 'nowrap',
  };
};

const starsIfIlliterate = (text: string, canRead: boolean) =>
  canRead ? text : text.replace(/[A-Za-z0-9]/g, '*');

const Amna = (props: { value: number }) => (
  <span>
    {props.value}
    <span style={{ color: INK_SOFT, fontSize: FONT_SMALL }}>{' a'}</span>
  </span>
);

const payoutStyle: CSSProperties = {
  color: SEAL_GREEN,
  fontWeight: 'bold',
  whiteSpace: 'nowrap',
};

const PayoutLabel = ({ payout }: { payout: number }) => (
  <span style={payoutStyle}>
    Pays: <Amna value={payout} />
  </span>
);

// ---------------------------------------------------------------------------
// Components
// ---------------------------------------------------------------------------
const StoredRow = (props: { budget: number; bounties: Bounty[]; canRead: boolean; compact: boolean; toggleCompact: () => void; act: ActFn }) => {
  const { budget, bounties, canRead, compact, toggleCompact, act } = props;
  return (
    <div style={fieldRowStyle}>
      <div role="group" aria-label="Stockpile balance" style={{ display: 'flex', alignItems: 'baseline', flexWrap: 'wrap', gap: '0.25rem 0.75rem', flex: 1, minWidth: 0 }}>
        <span style={{ color: SEAL_AMBER }}>Stored Amna</span>
        <strong><Amna value={budget} /></strong>
        {bounties.length > 0 && (
          <div style={{ display: 'flex', alignItems: 'baseline', flexWrap: 'wrap', gap: '0.25rem 0.5rem', borderLeft: `1px solid ${INK_FAINT}`, paddingLeft: '0.75rem' }}>
            <span style={{ color: SEAL_AMBER }}>Bounties</span>
            {bounties.map((bounty) => {
              const label = starsIfIlliterate(bounty.name, canRead);
              return (
                <span key={bounty.id} title={label} style={{ color: SEAL_GREEN }}>
                  {bounties.length > 1 && `${label} `}
                  <strong>{bounty.percent ? `${bounty.payout}%` : <Amna value={bounty.payout} />}</strong>
                </span>
              );
            })}
          </div>
        )}
      </div>
      <div style={{ display: 'flex', gap: '6px' }}>
        <button type="button" style={inkButtonStyle({ disabled: budget <= 0 })} disabled={budget <= 0} onClick={() => act('change')}>
          Withdraw as Coin
        </button>
        <button type="button" style={inkButtonStyle()} onClick={toggleCompact}>
          {compact ? 'Detailed view' : 'Compact view'}
        </button>
      </div>
    </div>
  );
};

const WithdrawButton = (props: { item: StockItem; canRead: boolean; act: ActFn }) => {
  const { item, canRead, act } = props;
  if (item.disabled && !item.quality_key) {
    return <span style={{ color: INK_FAINT, fontStyle: 'italic', fontSize: FONT_LEAD }}>Withdrawing Disabled</span>;
  }
  const blocked = !!item.disabled || !item.affordable || item.held <= 0;
  return (
    <button
      type="button"
      style={inkButtonStyle({ disabled: blocked, color: blocked ? undefined : SEAL_GREEN })}
      disabled={blocked}
      onClick={() => act('withdraw', {
        ref: item.ref,
        price: item.price,
        ...(item.quality_key && { quality_key: item.quality_key, revision: item.revision }),
      })}
      title={canRead ? `Withdraw ${item.name} for ${item.price}a` : undefined}
    >
      {item.quality_key ? 'Buy' : 'Withdraw'} (<Amna value={item.price} />)
    </button>
  );
};

const qualityLabels = ['Awful', 'Regular', 'Silver', 'Gold', 'Diamond'];
const qualityColors = [INK_FAINT, INK, '#6d717b', '#a16c1b', '#226598'];

const StockRow = (props: { item: StockItem; budget: number; compact: boolean; canRead: boolean; isFull: boolean; searchCategory?: string; act: ActFn }) => {
  const { item, budget, compact, canRead, isFull, searchCategory, act } = props;
  const oversupply = item.oversupply;
  return (
    <>
      <div style={tradeRowStyle}>
        <div style={{ flex: 1, minWidth: 0, overflowWrap: 'anywhere' }}>
          <TradeItemName {...item} canRead={canRead} />
          {!!searchCategory && <div style={{ color: INK_SOFT }}>{searchCategory} · City stock</div>}
          {!compact && !!item.desc && <div style={{ color: INK_SOFT }}>{starsIfIlliterate(item.desc, canRead)}</div>}
          {isFull && !compact && !!item.accept_enabled && oversupply != null && item.limit == null && (
            <div style={{ color: INK_SOFT }}>
              Oversupply at {oversupply}
              {item.held >= oversupply && <span style={{ color: SEAL_RED }}> · Oversupplied</span>}
            </div>
          )}
        </div>
        <div style={{ color: item.held ? SEAL_AMBER : SEAL_RED, textAlign: 'right' }}>
          {item.held}{typeof item.limit === 'number' ? ` / ${item.limit}` : ''}
          {!item.held && <div>Out of stock</div>}
        </div>
        {isFull && item.payout !== undefined && (
          item.accept_enabled
            ? <PayoutLabel payout={item.payout} />
            : <span style={inkButtonStyle({ disabled: true })}>Deposits closed</span>
        )}
        <WithdrawButton item={item} canRead={canRead} act={act} />
      </div>
      {item.variants?.map((variant) => (
        <div key={variant.key} style={{ ...tradeRowStyle, paddingLeft: '1.25rem' }}>
          <span style={{ flex: 1, color: variant.grade == null ? undefined : qualityColors[variant.grade] }}>
            {variant.name}
            {variant.grade != null && ` · ${qualityLabels[variant.grade]}`}
          </span>
          <span>{variant.held} / {variant.limit}</span>
          {isFull && !!item.accept_enabled && <PayoutLabel payout={variant.payout} />}
          <WithdrawButton item={{
            ...item,
            ...variant,
            quality_key: variant.key,
            affordable: budget >= variant.price,
          }} canRead={canRead} act={act} />
        </div>
      ))}
    </>
  );
};

// ---------------------------------------------------------------------------
// Root
// ---------------------------------------------------------------------------
export const Stockpile = () => {
  const { act, data } = useBackend<StockpileData>();
  const canRead = !!data.can_read;
  const isFull = !!data.is_full;
  const [compact, setCompact] = useState(false);
  const stockItems = (data.items ?? []).map((item) => ({ ...item, tooltip: data.tooltips?.[item.ref] }));
  const bounties = isFull ? data.bounties ?? [] : [];
  const labels = data.categories ?? [...new Set(stockItems.map((item) => item.category || 'City stock'))];
  const categories = [
    ...labels.map((label) => ({ id: `city:${label}`, name: label })),
    ...(data.local_categories ?? []).map((category) => ({ ...category, kind: 'custom' })),
  ];
  const rows = [
    ...stockItems.map((item) => ({ id: `city:${item.ref}:${item.category}`, category_id: `city:${item.category || 'City stock'}`, name: item.name, stock: item })),
    ...(data.local_rows ?? []).map((item) => ({ ...item, local: item })),
  ];

  return (
    <Window width={780} height={720} theme="parchment" hideStatusIcon>
      <Window.Content>
        <div style={tradePageStyle}>
          <div style={titleStyle}>{starsIfIlliterate(data.title, canRead)}</div>
          <StoredRow budget={data.budget} bounties={bounties} canRead={canRead} compact={compact} toggleCompact={() => setCompact(!compact)} act={act} />
          {isFull && (
            <div style={{ color: INK_SOFT, marginTop: '0.5rem' }}>Use an item on the stockpile to sell it. Right-click the stockpile to sell goods on its tile.</div>
          )}
          <TradeCatalog categories={categories} rows={rows} canRead={canRead} renderRow={(row, category) => {
            if ('stock' in row) {
              return <StockRow item={row.stock} budget={data.budget} compact={compact} canRead={canRead} isFull={isFull} searchCategory={category} act={act} />;
            }
            const { local } = row;
            const blocked = data.budget < local.price;
            return (
              <div style={tradeRowStyle}>
                <div style={{ flex: 1 }}>
                  <TradeItemName {...local} canRead={canRead} unitPrice={local.price} />
                  <div style={{ color: INK_SOFT }}>{category && `${category} · `}Local warehouse · {local.available_count ?? 1} available</div>
                </div>
                <button type="button" disabled={blocked} style={inkButtonStyle({ disabled: blocked, color: SEAL_GREEN })}
                  onClick={() => act('buy_local', { listing_id: local.id, revision: local.revision, price: local.price })}>
                  Buy (<Amna value={local.price} />)
                </button>
              </div>
            );
          }} />
        </div>
      </Window.Content>
    </Window>
  );
};
