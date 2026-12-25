import { type ReactNode, useEffect, useState } from 'react';
import { RestrictedInput } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  TradeCatalog,
  obscuredTradeText,
  tradeButtonStyle,
  tradePageStyle,
  tradeRowStyle,
} from './_common/TradeCatalog';
import type { TradeCatalogRow, TradeCategory } from './_common/TradeCatalog';
import {
  badgeStyle,
  CARD_BG,
  CARD_SHADOW,
  cardStyle,
  FONT_LEAD,
  FONT_SMALL,
  headingStyle,
  INK,
  INK_FAINT,
  INK_SOFT,
  SEAL_AMBER,
  SEAL_GREEN,
  SEAL_RED,
  TAB_ACTIVE_BG,
  TITLE,
  TITLE_FONT,
  t,
  type UiLang,
} from './_common/guildWindow';
import { TradeItemName } from './_common/TradeItemName';
import { TradeTabButton } from './_common/TradeTabButton';
import { WarehouseEditor } from './_common/WarehouseEditor';
import type { TradeAction, WarehouseData } from './_common/WarehouseEditor';

type DutyState =
  | 'counter'
  | 'resting'
  | 'sleeping'
  | 'returning'
  | 'recalled'
  | 'waiting'
  | 'fetching'
  | 'buyback';
type ClerkTab = 'counter' | 'manage' | 'warehouse';

type ActiveOrderInfo = {
  buyer_name: string;
  phase: 'to_storage' | 'rummaging' | 'to_counter';
  total_qty: number;
  total_cost: number;
  items: string[];
};

type CartItem = {
  row_id: string;
  name: string;
  source_kind: 'merchant_import' | 'merchant_physical';
  price: number;
  revision: string | number;
  qty: number;
  max_qty: number;
  added_seq: number;
};

type SilverfaceRow = TradeCatalogRow & {
  source_kind: 'merchant_import' | 'merchant_physical';
  qty?: number;
  available_count?: number;
  price: number;
  price_tariff?: number;
  price_resale?: number;
  price_revision: string | number;
  can_buy: BooleanLike;
  reason?: string;
};

type CategoryToggle = {
  id: string;
  enabled: BooleanLike;
};

type SalesLogEntry = {
  buyer: string;
  item: string;
  price: number;
  time: string;
};

type ManagementData = {
  has_custom_rest: BooleanLike;
  shop_area_name?: string;
  counter_table_detected?: BooleanLike;
  schedule_mode?: 'always' | 'day';
  // The rest is sent only to the Merchant.
  markup_min: number;
  markup_max: number;
  shift_earnings: number;
  shift_tax_pct: number;
  shift_tax_est: number;
  shift_net_est: number;
  sales_count: number;
  total_gross_sales: number;
  total_paid_to_merchant: number;
  total_tax_to_treasury: number;
  sales_log?: SalesLogEntry[];
  category_toggles: CategoryToggle[];
};

type DossierData = {
  desc: string;
  strengths: string;
  weaknesses: string;
  likes: string;
  dislikes: string;
  favored: string;
  disliked: string;
  gift_hint: string;
  can_apologize: BooleanLike;
};

type SilverfaceData = {
  lang?: UiLang;
  clerk_name: string;
  clerk_title?: string | null;
  personality_id?: string | null;
  duty_state: DutyState;
  active_order?: ActiveOrderInfo | null;
  line: string;
  portrait?: string | null;
  portrait_url?: string | null;
  cash: number;
  can_read: BooleanLike;
  is_proprietor: BooleanLike;
  window_mode?: 'trade' | 'manage';
  initial_tab?: ClerkTab;
  haggle_mod_pct?: number;
  haggle_seconds_left?: number;
  gift_bonus?: number;
  gift_seconds_left?: number;
  dossier?: DossierData | null;
  tariff_rate_pct: number;
  markup_pct: number;
  sell_imports: BooleanLike;
  resale_tax_rate?: number;
  categories?: TradeCategory[];
  rows?: SilverfaceRow[];
  management?: ManagementData;
  warehouse?: WarehouseData;
};

const DUTY_BADGES: Record<DutyState, { en: string; ru: string; color: string }> = {
  counter: { en: 'At Counter', ru: 'За прилавком', color: SEAL_GREEN },
  fetching: { en: 'Fetching Order', ru: 'Собирает заказ', color: SEAL_AMBER },
  buyback: { en: 'Storing Buyback', ru: 'Выкупает вещи', color: SEAL_AMBER },
  sleeping: { en: 'Sleeping', ru: 'Спит', color: SEAL_AMBER },
  waiting: { en: 'Awaiting orders', ru: 'Ждёт приказа', color: SEAL_AMBER },
  recalled: { en: 'Answering the bell', ru: 'Идёт на звонок', color: SEAL_AMBER },
  returning: { en: 'Returning to Post', ru: 'Возвращается', color: SEAL_AMBER },
  resting: { en: 'Resting / Off Duty', ru: 'На отдыхе', color: SEAL_RED },
};

const CART_ANIMATION_CSS = `
@keyframes sfCartSlideIn {
  0% {
    opacity: 0;
    transform: translateY(-8px) scale(0.98);
    background-color: rgba(184, 134, 11, 0.28);
  }
  65% {
    opacity: 1;
    transform: translateY(0) scale(1);
    background-color: rgba(184, 134, 11, 0.14);
  }
  100% {
    opacity: 1;
    transform: translateY(0) scale(1);
    background-color: transparent;
  }
}
@keyframes sfOrderPulse {
  0%, 100% { opacity: 0.72; }
  50% { opacity: 1; }
}
.sf-cart-panel {
  transition: flex-basis 240ms ease, max-width 240ms ease, opacity 200ms ease, padding 200ms ease;
}
.sf-cart-row {
  animation: sfCartSlideIn 340ms ease-out;
}
.sf-order-pulse {
  animation: sfOrderPulse 1.5s ease-in-out infinite;
}
`;

function ClerkCatalog({
  data,
  lang,
  canRead,
  act,
}: {
  data: SilverfaceData;
  lang: UiLang;
  canRead: boolean;
  act: TradeAction;
}) {
  const atCounter = data.duty_state === 'counter';
  const isFetching = data.duty_state === 'fetching';
  const [cart, setCart] = useState<CartItem[]>([]);
  const [seq, setSeq] = useState<number>(1);

  // Sync cart prices/revisions when catalog updates; drop items that vanished
  useEffect(() => {
    const rowsById = new Map((data.rows ?? []).map((r) => [r.id, r]));
    setCart((prev) =>
      prev
        .map((item) => {
          const live = rowsById.get(item.row_id);
          if (!live) return null;
          const maxQty =
            live.source_kind === 'merchant_physical'
              ? Math.max(1, live.available_count ?? 1)
              : 10;
          return {
            ...item,
            name: live.name,
            price: live.price,
            revision: live.price_revision,
            max_qty: maxQty,
            qty: Math.min(item.qty, maxQty),
          };
        })
        .filter((x): x is CartItem => x !== null),
    );
  }, [data.rows]);

  const totalQty = cart.reduce((sum, item) => sum + item.qty, 0);
  const totalCost = cart.reduce((sum, item) => sum + item.price * item.qty, 0);
  const canAffordCart = totalCost > 0 && data.cash >= totalCost;

  const addToCart = (row: SilverfaceRow) => {
    if (!atCounter || totalQty >= 25) return;
    const maxQty =
      row.source_kind === 'merchant_physical'
        ? Math.max(1, row.available_count ?? 1)
        : 10;
    const nextSeq = seq + 1;
    setSeq(nextSeq);
    setCart((prev) => {
      const idx = prev.findIndex((c) => c.row_id === row.id);
      if (idx >= 0) {
        const existing = prev[idx];
        if (existing.qty >= maxQty) return prev;
        const copy = [...prev];
        copy[idx] = {
          ...existing,
          price: row.price,
          revision: row.price_revision,
          qty: existing.qty + 1,
          max_qty: maxQty,
          added_seq: nextSeq,
        };
        return copy;
      }
      if (prev.length >= 15) return prev;
      return [
        ...prev,
        {
          row_id: row.id,
          name: row.name,
          source_kind: row.source_kind,
          price: row.price,
          revision: row.price_revision,
          qty: 1,
          max_qty: maxQty,
          added_seq: nextSeq,
        },
      ];
    });
  };

  const adjustQty = (rowId: string, delta: number) => {
    setCart((prev) =>
      prev
        .map((item) => {
          if (item.row_id !== rowId) return item;
          const next = item.qty + delta;
          if (next <= 0) return null;
          return { ...item, qty: Math.min(next, item.max_qty) };
        })
        .filter((x): x is CartItem => x !== null),
    );
  };

  const handleCheckout = () => {
    if (!atCounter || !canAffordCart || cart.length === 0) return;
    act('checkout_cart', {
      items: cart.map((item) => ({
        row_id: item.row_id,
        qty: item.qty,
        expected_price: item.price,
        expected_revision: item.revision,
      })),
    });
  };

  const orderPhaseLabel = (phase: ActiveOrderInfo['phase']) => {
    if (phase === 'rummaging') {
      return t(
        lang,
        'Rummaging through the stockroom crates...',
        'Роется в ящиках на складе...',
      );
    }
    if (phase === 'to_counter') {
      return t(
        lang,
        'Bringing your order back to the counter...',
        'Несёт собранный заказ обратно к прилавку...',
      );
    }
    return t(
      lang,
      'Heading to the stockroom shelves...',
      'Идёт на склад за товарами...',
    );
  };

  const showCartPane = cart.length > 0 || isFetching;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', flex: 1, minHeight: 0 }}>
      <style>{CART_ANIMATION_CSS}</style>

      {isFetching && data.active_order && (
        <div
          className="sf-order-pulse"
          style={{
            ...cardStyle,
            borderColor: SEAL_AMBER,
            background: TAB_ACTIVE_BG,
            flexShrink: 0,
          }}
        >
          <div style={{ fontWeight: 'bold', color: TITLE, marginBottom: '3px' }}>
            {orderPhaseLabel(data.active_order.phase)}
          </div>
          <div style={{ fontSize: FONT_SMALL, color: INK_SOFT }}>
            {t(lang, 'Order:', 'Заказ:')} {data.active_order.items.join(', ')} (
            <b>{data.active_order.total_cost} a</b>)
          </div>
        </div>
      )}

      {!atCounter && !isFetching && (
        <div
          style={{
            ...cardStyle,
            borderColor: SEAL_AMBER,
            color: SEAL_AMBER,
            fontStyle: 'italic',
            flexShrink: 0,
          }}
        >
          {t(
            lang,
            'This clerk is currently off duty. Call them back to the counter to resume citizen sales.',
            'Приказчик сейчас не за прилавком. Позовите его обратно на пост, чтобы возобновить торговлю.',
          )}
        </div>
      )}

      <div style={{ display: 'flex', gap: '12px', flex: 1, minHeight: 0 }}>
        {/* Left: Catalog */}
        <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column' }}>
          <TradeCatalog
            categories={data.categories ?? []}
            rows={data.rows ?? []}
            canRead={canRead}
            moreLabel={t(lang, 'Show more', 'Показать ещё')}
            renderRow={(row, category) => {
              const inCart = cart.find((c) => c.row_id === row.id);
              const maxQty =
                row.source_kind === 'merchant_physical'
                  ? Math.max(1, row.available_count ?? 1)
                  : 10;
              const atLimit = (inCart?.qty ?? 0) >= maxQty || totalQty >= 25;
              return (
                <div style={tradeRowStyle}>
                  <div style={{ flex: 1, overflowWrap: 'anywhere' }}>
                    <TradeItemName
                      {...row}
                      canRead={canRead}
                      importId={row.source_kind === 'merchant_import' ? row.id : undefined}
                      unitPrice={
                        row.source_kind === 'merchant_physical' || row.qty === 1
                          ? row.price
                          : undefined
                      }
                    />
                    <div style={{ color: INK_SOFT }}>
                      {!!category && `${category} · `}
                      {row.source_kind === 'merchant_physical'
                        ? t(
                            lang,
                            `Local warehouse · ${row.available_count ?? 1} available`,
                            `Склад торговца · в наличии ${row.available_count ?? 1}`,
                          )
                        : t(
                            lang,
                            `Import · ${row.qty ?? 1} item(s) per pack`,
                            `Импорт · ${row.qty ?? 1} шт. в партии`,
                          )}
                    </div>
                  </div>
                  <div style={{ textAlign: 'right' }}>
                    <strong>{row.price} a</strong>
                    {!!row.price_tariff && (
                      <div style={{ fontSize: FONT_SMALL, color: INK_SOFT }}>
                        {t(lang, 'Import tax', 'Налог импорта')} {row.price_tariff} a
                      </div>
                    )}
                    {!!row.price_resale && (
                      <div style={{ fontSize: FONT_SMALL, color: INK_SOFT }}>
                        {t(lang, 'Resale tax', 'Налог перепродажи')} {row.price_resale} a
                      </div>
                    )}
                  </div>
                  <button
                    type="button"
                    style={{
                      ...tradeButtonStyle,
                      borderColor: inCart ? SEAL_GREEN : undefined,
                      color: inCart ? SEAL_GREEN : undefined,
                      whiteSpace: 'nowrap',
                    }}
                    disabled={!atCounter || atLimit || row.price <= 0}
                    title={row.reason}
                    onClick={() => addToCart(row)}
                  >
                    {inCart
                      ? t(lang, `+ Cart (${inCart.qty})`, `+ В корзину (${inCart.qty})`)
                      : t(lang, '+ Cart', '+ В корзину')}
                  </button>
                </div>
              );
            }}
          />
        </div>

        {/* Right: Animated Growing Shopping Cart Order List */}
        <div
          className="sf-cart-panel"
          style={{
            flex: showCartPane ? '0 0 285px' : '0 0 0px',
            maxWidth: showCartPane ? '285px' : '0px',
            opacity: showCartPane ? 1 : 0,
            overflow: 'hidden',
            display: 'flex',
            flexDirection: 'column',
            background: CARD_BG,
            border: showCartPane ? `1px solid ${INK_SOFT}` : '0px solid transparent',
            borderRadius: '2px',
            padding: showCartPane ? '10px 12px' : '0px',
            boxShadow: showCartPane ? `1px 1px 6px ${CARD_SHADOW}` : 'none',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', marginBottom: '6px' }}>
            <div style={{ ...headingStyle, margin: 0, borderBottom: 'none', flex: 1 }}>
              {t(lang, 'Order List', 'Корзина заказа')} ({totalQty})
            </div>
            {cart.length > 0 && (
              <button
                type="button"
                style={{ ...tradeButtonStyle, fontSize: FONT_SMALL, padding: '2px 6px' }}
                onClick={() => setCart([])}
              >
                {t(lang, 'Clear', 'Очистить')}
              </button>
            )}
          </div>
          <div
            style={{
              height: '1px',
              background: INK_FAINT,
              marginBottom: '8px',
              flexShrink: 0,
            }}
          />

          <div style={{ flex: 1, overflowY: 'auto', minHeight: 0, paddingRight: '2px' }}>
            {cart.length === 0 ? (
              <div
                style={{
                  color: INK_SOFT,
                  fontStyle: 'italic',
                  fontSize: FONT_SMALL,
                  textAlign: 'center',
                  padding: '16px 4px',
                }}
              >
                {isFetching
                  ? t(
                      lang,
                      'Clerk is fetching your order from the stockroom...',
                      'Приказчик собирает ваш заказ на складе...',
                    )
                  : t(lang, 'Add goods to your order list.', 'Добавьте товары в список заказа.')}
              </div>
            ) : (
              cart.map((item) => (
                <div
                  key={`${item.row_id}-${item.added_seq}`}
                  className="sf-cart-row"
                  style={{
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '4px',
                    padding: '6px 4px',
                    borderBottom: `1px dashed ${INK_FAINT}`,
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'flex-start', gap: '6px' }}>
                    <span style={{ flex: 1, fontWeight: 'bold', fontSize: FONT_SMALL }}>
                      {canRead ? item.name : obscuredTradeText(item.name)}
                    </span>
                    <button
                      type="button"
                      style={{
                        ...tradeButtonStyle,
                        padding: '0 5px',
                        fontSize: FONT_SMALL,
                        color: SEAL_RED,
                        borderColor: SEAL_RED,
                      }}
                      onClick={() => adjustQty(item.row_id, -item.qty)}
                    >
                      ✕
                    </button>
                  </div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '5px' }}>
                    <button
                      type="button"
                      style={{ ...tradeButtonStyle, padding: '0 6px', fontSize: FONT_SMALL }}
                      onClick={() => adjustQty(item.row_id, -1)}
                    >
                      -
                    </button>
                    <span style={{ minWidth: '20px', textAlign: 'center', fontWeight: 'bold' }}>
                      {item.qty}
                    </span>
                    <button
                      type="button"
                      style={{ ...tradeButtonStyle, padding: '0 6px', fontSize: FONT_SMALL }}
                      disabled={item.qty >= item.max_qty || totalQty >= 25}
                      onClick={() => adjustQty(item.row_id, 1)}
                    >
                      +
                    </button>
                    <span style={{ marginLeft: 'auto', fontWeight: 'bold', color: INK }}>
                      {item.price * item.qty} a
                    </span>
                  </div>
                </div>
              ))
            )}
          </div>

          <div
            style={{
              marginTop: '8px',
              paddingTop: '8px',
              borderTop: `1px solid ${INK_FAINT}`,
              flexShrink: 0,
            }}
          >
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '6px' }}>
              <span style={{ color: INK_SOFT }}>{t(lang, 'Total:', 'Итого:')}</span>
              <strong style={{ color: canAffordCart ? SEAL_GREEN : INK, fontSize: FONT_LEAD }}>
                {totalCost} a
              </strong>
            </div>
            {cart.length > 0 && data.cash < totalCost && (
              <div
                style={{
                  fontSize: FONT_SMALL,
                  color: SEAL_RED,
                  marginBottom: '6px',
                  fontStyle: 'italic',
                }}
              >
                {t(
                  lang,
                  `Hand over ${totalCost - data.cash} more amna to confirm.`,
                  `Доложите ещё ${totalCost - data.cash} амнов на стойку.`,
                )}
              </div>
            )}
            <button
              type="button"
              style={{
                ...tradeButtonStyle,
                width: '100%',
                padding: '6px 10px',
                fontWeight: 'bold',
                borderColor: canAffordCart && atCounter ? SEAL_GREEN : INK_FAINT,
                color: canAffordCart && atCounter ? SEAL_GREEN : INK_SOFT,
              }}
              disabled={!atCounter || !canAffordCart || cart.length === 0}
              onClick={handleCheckout}
            >
              {isFetching
                ? t(lang, 'Fetching Order...', 'Приказчик на складе...')
                : t(lang, 'Confirm Order (Fetch)', 'Подтвердить заказ')}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}

/** A plain trade button, outlined and coloured when it marks a state. */
function OrderButton(props: {
  color?: string;
  current?: boolean;
  disabled?: boolean;
  onClick: () => void;
  children: ReactNode;
}) {
  return (
    <button
      type="button"
      style={{
        ...tradeButtonStyle,
        fontWeight: props.current ? 'bold' : 'normal',
        ...(props.color && { borderColor: props.color }),
        ...(props.color && !props.current && { color: props.color }),
      }}
      disabled={props.disabled}
      onClick={props.onClick}
    >
      {props.children}
    </button>
  );
}

type ManagementProps = {
  data: SilverfaceData;
  mgmt: ManagementData;
  lang: UiLang;
  act: TradeAction;
};

const DUTY_ORDERS = [
  { state: 'counter', action: 'cmd_counter', color: SEAL_GREEN, en: 'Return to Counter', ru: 'Встать за прилавок' },
  { state: 'resting', action: 'cmd_rest', color: SEAL_AMBER, en: 'Walk on floors 2 and 3', ru: 'Прогулка по 2-му и 3-му этажам' },
  { state: 'sleeping', action: 'cmd_sleep', color: SEAL_AMBER, en: 'Sleep in quarters', ru: 'Отправить спать в спальню' },
];

function ManagementPanel({ data, mgmt, lang, act }: ManagementProps) {
  const daytimeOnly = mgmt.schedule_mode === 'day';
  return (
    <div style={{ overflowY: 'auto', flex: 1, paddingRight: '4px' }}>
      {/* Duty & Rest Controls */}
      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Duty & Quarters Orders', 'Приказы по смене и отдыху')}
        </div>
        {['resting', 'recalled', 'waiting'].includes(data.duty_state) && (
          <div style={{ marginBottom: '8px', color: INK_SOFT }}>
            {t(
              lang,
              'Only the Merchant can call the clerk back with the shop bell. The clerk waits 15 minutes for orders. Choose “Return to Counter” to open the shop.',
              'Только торговец может вызвать приказчика с прогулки звонком. Приказчик подождёт 15 минут. Чтобы открыть торговлю, выберите «Встать за прилавок».',
            )}
          </div>
        )}
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '8px', marginBottom: '8px' }}>
          {DUTY_ORDERS.map((order) => {
            const current = data.duty_state === order.state;
            return (
              <OrderButton
                key={order.state}
                current={current}
                color={current ? order.color : undefined}
                disabled={current}
                onClick={() => act(order.action)}
              >
                {t(lang, order.en, order.ru)}
              </OrderButton>
            );
          })}
          <div style={{ marginLeft: 'auto' }}>
            <OrderButton color={daytimeOnly ? SEAL_AMBER : SEAL_GREEN} onClick={() => act('toggle_schedule')}>
              {daytimeOnly
                ? t(lang, 'Schedule: Day Only', 'График: Днём (ночью спит)')
                : t(lang, 'Schedule: 24/7', 'График: 24/7')}
            </OrderButton>
          </div>
        </div>
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '8px', alignItems: 'center' }}>
          <OrderButton onClick={() => act('rescan_shop')}>
            {t(lang, 'Auto-Detect Shop & Table', 'Найти лавку и стол')}
          </OrderButton>
          <OrderButton onClick={() => act('set_counter_post')}>
            {t(lang, 'Bind Clerk Tile as Counter Post', 'Запомнить место прилавка')}
          </OrderButton>
          <OrderButton onClick={() => act('set_rest_spot')}>
            {t(lang, 'Set this room as bedroom', 'Назначить здесь спальню')}
          </OrderButton>
        </div>
        <div style={{ marginTop: '6px', fontSize: FONT_SMALL, color: INK_SOFT, fontStyle: 'italic' }}>
          {t(lang, 'Shop:', 'Лавка:')} <b>{mgmt.shop_area_name || t(lang, 'Current Area', 'Текущая зона')}</b> ·{' '}
          {mgmt.counter_table_detected
            ? t(lang, 'Counter table detected.', 'Стол-прилавок найден.')
            : t(lang, 'No counter table detected nearby.', 'Стол-прилавок рядом не найден.')}{' '}
          ·{' '}
          {mgmt.has_custom_rest
            ? t(lang, 'Bedroom assigned.', 'Спальня назначена.')
            : t(lang, 'Find a free bed in the guild.', 'Спать на свободной кровати в гильдии.')}
        </div>
      </div>
      {!!data.is_proprietor && <OwnerPanel data={data} mgmt={mgmt} lang={lang} act={act} />}
    </div>
  );
}

/** Money and stock belong to the Merchant. Other officials see only the shift orders above. */
function OwnerPanel({ data, mgmt, lang, act }: ManagementProps) {
  const [markupInput, setMarkupInput] = useState<number>(data.markup_pct);

  useEffect(() => {
    setMarkupInput(data.markup_pct);
  }, [data.markup_pct]);

  return (
    <>
      {/* Discuss Business / Prices / Stock */}
      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Discuss with Clerk', 'Обсудить дела с приказчиком')}
        </div>
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '8px' }}>
          <OrderButton onClick={() => act('chat_business')}>
            {t(lang, 'How is business?', 'Как идёт торговля?')}
          </OrderButton>
          <OrderButton onClick={() => act('chat_prices')}>
            {t(lang, 'Discuss prices & taxes', 'Обсудить цены и налоги')}
          </OrderButton>
          <OrderButton onClick={() => act('chat_goods')}>
            {t(lang, 'Discuss stocked goods', 'Обсудить ассортимент')}
          </OrderButton>
        </div>
      </div>

      {/* Shift Earnings & Heavy Treasury Tax Payout */}
      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Shift Earnings & Treasury Tax', 'Выручка за смену и налог казны')}
        </div>
        <div style={tradeRowStyle}>
          <span style={{ flex: 1, color: INK_SOFT }}>
            {t(lang, 'Accumulated shift earnings (gross):', 'Накоплено за смену (грязными):')}
          </span>
          <strong>{mgmt.shift_earnings} a</strong>
        </div>
        <div style={tradeRowStyle}>
          <span style={{ flex: 1, color: INK_SOFT }}>
            {t(
              lang,
              `Heavy clerk shift tax to City Treasury (${mgmt.shift_tax_pct}%):`,
              `Повышенный налог за работу приказчика в казну (${mgmt.shift_tax_pct}%):`,
            )}
          </span>
          <strong style={{ color: SEAL_RED }}>-{mgmt.shift_tax_est} a</strong>
        </div>
        <div style={tradeRowStyle}>
          <span style={{ flex: 1 }}>
            <strong>{t(lang, 'Net payout to Merchant:', 'Чистыми торговцу на руки:')}</strong>
          </span>
          <strong style={{ color: SEAL_GREEN, fontSize: FONT_LEAD }}>
            {mgmt.shift_net_est} a
          </strong>
          <OrderButton
            color={SEAL_GREEN}
            disabled={mgmt.shift_earnings <= 0}
            onClick={() => act('collect_shift_earnings')}
          >
            {t(lang, 'Collect Shift Earnings', 'Забрать выручку')}
          </OrderButton>
        </div>
        <div
          style={{
            marginTop: '6px',
            fontSize: FONT_SMALL,
            color: INK_SOFT,
            display: 'flex',
            gap: '16px',
            flexWrap: 'wrap',
          }}
        >
          <span>
            {t(lang, 'Sales:', 'Сделок:')} <b>{mgmt.sales_count}</b>
          </span>
          <span>
            {t(lang, 'Paid to Merchant:', 'Выплачено торговцу:')} <b>{mgmt.total_paid_to_merchant} a</b>
          </span>
          <span>
            {t(lang, 'Sent to Treasury:', 'Ушло в казну:')} <b>{mgmt.total_tax_to_treasury} a</b>
          </span>
        </div>
      </div>

      {/* Pricing & Goods Configuration */}
      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Prices & Allowed Goods', 'Наценка и разрешённые товары')}
        </div>
        <div style={{ ...tradeRowStyle, marginBottom: '8px' }}>
          <span style={{ flex: 1 }}>
            {t(
              lang,
              `Counter service markup (${mgmt.markup_min}%–${mgmt.markup_max}%):`,
              `Наценка прилавка (${mgmt.markup_min}%–${mgmt.markup_max}%):`,
            )}
          </span>
          <RestrictedInput
            minValue={mgmt.markup_min}
            maxValue={mgmt.markup_max}
            value={markupInput}
            onChange={(val) => setMarkupInput(val)}
            width="70px"
          />
          <span>%</span>
          <button
            type="button"
            style={tradeButtonStyle}
            onClick={() => act('set_markup', { markup: markupInput })}
          >
            {t(lang, 'Apply', 'Сохранить')}
          </button>
        </div>

        <div style={{ ...tradeRowStyle, marginBottom: '8px' }}>
          <span style={{ flex: 1 }}>
            {t(lang, 'Public Guild Import Packs:', 'Публичные партии импорта Гильдии:')}
          </span>
          <OrderButton color={data.sell_imports ? SEAL_GREEN : SEAL_RED} onClick={() => act('toggle_imports')}>
            {data.sell_imports
              ? t(lang, 'Enabled (Click to Pause)', 'Включены (выключить)')
              : t(lang, 'Paused (Click to Enable)', 'Выключены (включить)')}
          </OrderButton>
        </div>

        <div style={{ fontSize: FONT_SMALL, color: INK_SOFT, marginBottom: '6px' }}>
          {t(
            lang,
            'Allowed import categories for this clerk:',
            'Разрешённые категории импорта для этого приказчика:',
          )}
        </div>
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '5px' }}>
          {mgmt.category_toggles.map((cat) => (
            <button
              key={cat.id}
              type="button"
              style={{
                ...tradeButtonStyle,
                background: cat.enabled ? TAB_ACTIVE_BG : 'transparent',
                borderColor: cat.enabled ? SEAL_GREEN : INK_FAINT,
                color: cat.enabled ? INK : INK_SOFT,
                opacity: cat.enabled ? 1 : 0.65,
              }}
              onClick={() => act('toggle_category', { category: cat.id })}
            >
              {cat.enabled ? '✓ ' : '✕ '}
              {cat.id}
            </button>
          ))}
        </div>
      </div>

      {/* Recent Shift Sales Log */}
      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Recent Shift Sales', 'Журнал последних продаж')}
        </div>
        {!mgmt.sales_log || mgmt.sales_log.length === 0 ? (
          <div style={{ fontSize: FONT_SMALL, color: INK_SOFT, fontStyle: 'italic' }}>
            {t(lang, 'No sales recorded this shift yet.', 'За эту смену продаж пока не было.')}
          </div>
        ) : (
          <div style={{ maxHeight: '170px', overflowY: 'auto' }}>
            {mgmt.sales_log.map((entry, idx) => (
              <div
                key={`${entry.time}-${entry.item}-${idx}`}
                style={{
                  ...tradeRowStyle,
                  fontSize: FONT_SMALL,
                  padding: '3px 0',
                }}
              >
                <span style={{ color: INK_SOFT, minWidth: '38px' }}>{entry.time}</span>
                <span style={{ flex: 1 }}>
                  <b>{entry.buyer}</b> - {entry.item}
                </span>
                <strong style={{ color: entry.price < 0 ? SEAL_RED : SEAL_GREEN }}>{entry.price} a</strong>
              </div>
            ))}
          </div>
        )}
      </div>
    </>
  );
}

function ClerkWarehouseControls({
  data,
  lang,
  act,
}: {
  data: SilverfaceData;
  lang: UiLang;
  act: TradeAction;
}) {
  const rate = data.warehouse?.resale_tax_rate ?? data.resale_tax_rate ?? 0;
  return (
    <div style={tradeRowStyle}>
      <span style={{ flex: 1, color: INK_SOFT }}>
        {t(
          lang,
          'Local warehouse items sold by this clerk add their net revenue to Shift Earnings.',
          'Складские товары, проданные приказчиком, идут в сменную выручку (выдаются с налогом казны).',
        )}
      </span>
      <form
        style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }}
        key={rate}
        onSubmit={(event) => {
          event.preventDefault();
          act('warehouse_resale_tax', {
            rate: Number(new FormData(event.currentTarget).get('rate')),
          });
        }}
      >
        <label>
          {t(lang, 'Resale tax %', 'Налог перепродажи %')}{' '}
          <input
            name="rate"
            type="number"
            min="0"
            max="100"
            step="1"
            required
            defaultValue={rate}
            style={{ ...tradeButtonStyle, width: 68 }}
          />
        </label>
        <button type="submit" style={tradeButtonStyle}>
          {t(lang, 'Save', 'Сохранить')}
        </button>
      </form>
    </div>
  );
}

const DOSSIER_ROWS = [
  { key: 'strengths', en: 'Strengths:', ru: 'Сильные стороны:', color: SEAL_GREEN },
  { key: 'weaknesses', en: 'Weaknesses:', ru: 'Слабые стороны:', color: SEAL_AMBER },
  { key: 'likes', en: 'Likes:', ru: 'Любит:', color: SEAL_GREEN },
  { key: 'dislikes', en: 'Dislikes:', ru: 'Не любит:', color: SEAL_RED },
  { key: 'favored', en: 'Favored:', ru: 'Симпатия:', color: INK_SOFT },
  { key: 'disliked', en: 'Hostile / Wary:', ru: 'Неприязнь:', color: SEAL_RED },
] as const;

function ClerkDossierCard({
  dossier,
  lang,
  giftBonus,
  giftMins,
}: {
  dossier: DossierData;
  lang: UiLang;
  giftBonus: number;
  giftMins: number;
}) {
  return (
    <div
      style={{
        ...cardStyle,
        marginTop: '8px',
        marginBottom: 0,
        padding: '8px 12px',
        borderColor: INK_SOFT,
        background: 'rgba(60, 42, 24, 0.06)',
        fontSize: FONT_SMALL,
        flexShrink: 0,
      }}
    >
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: '8px',
          marginBottom: '4px',
          borderBottom: '1px dashed rgba(60, 42, 24, 0.25)',
          paddingBottom: '3px',
        }}
      >
        <b style={{ fontFamily: TITLE_FONT, color: TITLE, letterSpacing: '0.03em' }}>
          {t(lang, 'Dossier', 'Досье')}
        </b>
        {giftBonus > 0 ? (
          <span style={{ ...badgeStyle(SEAL_GREEN), fontWeight: 'bold' }}>
            {t(
              lang,
              `Gift Charm Bonus: +${giftBonus} (${giftMins}m)`,
              `Бонус от подарка: +${giftBonus} (${giftMins}м)`,
            )}
          </span>
        ) : (
          <span style={{ color: INK_SOFT, fontStyle: 'italic' }}>{dossier.gift_hint}</span>
        )}
      </div>
      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '4px 16px', color: INK }}>
        {DOSSIER_ROWS.map((row) => (
          <div key={row.key}>
            <b style={{ color: row.color }}>{t(lang, row.en, row.ru)}</b> {dossier[row.key]}
          </div>
        ))}
      </div>
    </div>
  );
}

export const SilverfaceMerchant = () => {
  const { act, data } = useBackend<SilverfaceData>();
  const lang: UiLang = data.lang === 'ru' ? 'ru' : 'en';
  const canRead = !!data.can_read;
  const isManageMode = data.window_mode === 'manage';
  const [manageTab, setManageTab] = useState<'manage' | 'warehouse'>('manage');

  useEffect(() => {
    if (!isManageMode) {
      setManageTab('manage');
    }
  }, [isManageMode]);

  const haggleMod = data.haggle_mod_pct ?? 0;
  const haggleMins = Math.max(1, Math.ceil((data.haggle_seconds_left ?? 0) / 60));
  const giftBonus = data.gift_bonus ?? 0;
  const giftMins = Math.max(1, Math.ceil((data.gift_seconds_left ?? 0) / 60));

  const badge = DUTY_BADGES[data.duty_state];

  return (
    <Window width={900} height={760} theme="parchment">
      <Window.Content>
        <div style={tradePageStyle}>
          {/* Clerk Portrait & Speech Banner */}
          <div
            style={{
              ...cardStyle,
              display: 'flex',
              alignItems: 'center',
              gap: '14px',
              borderColor: INK_SOFT,
              flexShrink: 0,
            }}
          >
            <div
              style={{
                width: '80px',
                height: '80px',
                flexShrink: 0,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                background: 'rgba(0, 0, 0, 0.1)',
                border: `2px solid ${badge.color}`,
                borderRadius: '3px',
              }}
            >
              {data.portrait_url || data.portrait ? (
                <img
                  src={data.portrait_url || data.portrait || ''}
                  alt={data.clerk_name}
                  style={{
                    width: '72px',
                    height: '72px',
                    objectFit: 'contain',
                    imageRendering: 'pixelated',
                  }}
                />
              ) : (
                <span style={{ color: INK_FAINT }}>?</span>
              )}
            </div>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                <b style={{ fontFamily: TITLE_FONT, fontSize: '17px', color: TITLE }}>
                  {canRead ? data.clerk_name : obscuredTradeText(data.clerk_name)}
                </b>
                {canRead && data.clerk_title && (
                  <span style={{ fontSize: FONT_SMALL, color: INK_SOFT }}>
                    {data.clerk_title}
                  </span>
                )}
                <span style={badgeStyle(badge.color)}>{t(lang, badge.en, badge.ru)}</span>
              </div>
              {!!data.line && (
                <div style={{ marginTop: '4px', fontStyle: 'italic', color: INK }}>
                  &laquo;{data.line}&raquo;
                </div>
              )}
            </div>
          </div>

          {/* Separated Settings Mode vs Trade Storefront Mode */}
          {isManageMode ? (
            <>
              <div style={{ display: 'flex', gap: '6px', marginBottom: '8px', flexShrink: 0 }}>
                <TradeTabButton
                  selected={manageTab === 'manage'}
                  onSelect={() => setManageTab('manage')}
                >
                  {t(lang, 'Shift, Prices & Orders', 'Смена, цены и приказы')}
                  {!!data.management?.shift_earnings &&
                    ` (${data.management.shift_earnings}a)`}
                </TradeTabButton>
                {!!data.warehouse && (
                  <TradeTabButton
                    selected={manageTab === 'warehouse'}
                    onSelect={() => setManageTab('warehouse')}
                  >
                    {t(lang, 'Local Warehouse', 'Склад торговца')}
                  </TradeTabButton>
                )}
              </div>
              {manageTab === 'warehouse' && data.warehouse ? (
                <WarehouseEditor
                  warehouse={data.warehouse}
                  act={act}
                  canRead={canRead}
                  controls={<ClerkWarehouseControls data={data} lang={lang} act={act} />}
                />
              ) : (
                data.management && (
                  <ManagementPanel data={data} mgmt={data.management} lang={lang} act={act} />
                )
              )}
            </>
          ) : (
            <>
              {/* Persistent Counter Cash & Rates Strip */}
              <div style={{ ...tradeRowStyle, ...cardStyle, flexShrink: 0 }}>
                <span>
                  <span style={{ color: INK_SOFT }}>
                    {t(lang, 'Your balance:', 'Ваш баланс:')}{' '}
                  </span>
                  <b style={{ color: data.cash > 0 ? SEAL_GREEN : INK_SOFT }}>{data.cash} a</b>
                </span>
                <button
                  type="button"
                  style={tradeButtonStyle}
                  title={t(lang, 'One stack at a time, active hand first', 'По одной стопке, сначала из активной руки')}
                  disabled={data.duty_state !== 'counter'}
                  onClick={() => act('deposit')}
                >
                  {t(lang, 'Add coins from hand', 'Внести из руки')}
                </button>
                <button
                  type="button"
                  style={tradeButtonStyle}
                  title={t(lang, 'Take your coins in hand. Extra stacks go on the counter.', 'Взять монеты в руки. Лишние стопки останутся на прилавке.')}
                  disabled={data.cash <= 0 || data.duty_state !== 'counter'}
                  onClick={() => act('refund')}
                >
                  {t(lang, 'Refund', 'Забрать монеты')}
                </button>
                <span style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap', color: INK_SOFT, fontSize: FONT_SMALL }}>
                  {haggleMod !== 0 && (
                    <span style={{ ...badgeStyle(haggleMod < 0 ? SEAL_GREEN : SEAL_RED), fontWeight: 'bold' }}>
                      {haggleMod < 0
                        ? t(lang, `Discount: ${haggleMod}% (${haggleMins}m)`, `Скидка: ${haggleMod}% (${haggleMins}м)`)
                        : t(lang, `Surcharge: +${haggleMod}% (${haggleMins}m)`, `Наценка (торг): +${haggleMod}% (${haggleMins}м)`)}
                    </span>
                  )}
                  <span>
                    {t(lang, 'Markup', 'Наценка')}: <b>{data.markup_pct}%</b> ·{' '}
                    {t(lang, 'Import tax', 'Налог импорта')}: <b>{data.tariff_rate_pct}%</b>
                  </span>
                </span>
              </div>

              <ClerkCatalog data={data} lang={lang} canRead={canRead} act={act} />

              {data.dossier && (
                <ClerkDossierCard
                  dossier={data.dossier}
                  lang={lang}
                  giftBonus={giftBonus}
                  giftMins={giftMins}
                />
              )}
            </>
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
