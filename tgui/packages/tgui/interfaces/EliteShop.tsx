import type { CSSProperties } from 'react';
import { useEffect, useMemo, useState } from 'react';
import { Input, RestrictedInput } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  Amna,
  badgeStyle,
  CARD_SHADOW,
  cardStyle,
  FONT_LEAD,
  FONT_SMALL,
  type GuildAct,
  INK,
  INK_FAINT,
  INK_SOFT,
  InkButton,
  noteStyle,
  PARCHMENT_SHADOW,
  pageStyle,
  rulerStyle,
  SEAL_AMBER,
  SEAL_GREEN,
  SEAL_RED,
  TAB_ACTIVE_BG,
  TITLE,
  tabStyle,
  titleStyle,
  t,
  type UiLang,
} from './_common/guildWindow';

type OfferText = {
  name: string;
  category: string;
  desc: string;
  item_desc?: string;
  preview?: string | null;
};

/** Standard offers carry only their price and stock. Their texts are sent once, as standard_meta. */
type OfferRow = Partial<OfferText> & {
  id: string;
  cost: number;
  stock: number;
  is_custom?: BooleanLike;
  added_by?: string;
};

type Offer = OfferRow & OfferText;

type HeldItem = {
  ref: string;
  name: string;
  suggested_price: number;
  refusal: string | null;
};

export type EliteShopStaticData = {
  categories?: string[];
  standard_meta?: Record<string, OfferText | undefined>;
};

export type EliteShopData = EliteShopStaticData & {
  lang?: UiLang;
  cash: number;
  offers: OfferRow[];
  can_manage_custom?: BooleanLike;
  held_items?: HeldItem[];
};

const CATEGORY_RU: Record<string, string> = {
  All: 'Все',
  Rings: 'Кольца',
  Amulets: 'Амулеты',
  Weapons: 'Оружие',
  Armor: 'Доспехи',
  Elixirs: 'Эликсиры',
  Scrolls: 'Свитки',
  Custom: 'Особые',
};

const categoryLabel = (category: string, lang: UiLang) => t(lang, category, CATEGORY_RU[category] || category);

const stripHtml = (raw = '') =>
  raw
    .replace(/<\/?br\s*\/?>/gi, '\n')
    .replace(/<[^>]+>/g, '')
    .replace(/\u200e/g, '')
    .trim();

const oneLineStyle: CSSProperties = {
  overflow: 'hidden',
  textOverflow: 'ellipsis',
  whiteSpace: 'nowrap',
};

const itemRowStyle = (selected: boolean, soldOut: boolean): CSSProperties => ({
  display: 'flex',
  alignItems: 'center',
  gap: '10px',
  padding: '7px 8px',
  marginBottom: '4px',
  background: selected ? TAB_ACTIVE_BG : 'transparent',
  border: `1px solid ${selected ? INK_SOFT : 'transparent'}`,
  borderBottom: selected ? `1px solid ${INK_SOFT}` : `1px dashed ${PARCHMENT_SHADOW}`,
  borderRadius: '2px',
  cursor: 'pointer',
  opacity: soldOut ? 0.55 : 1,
});

const Preview = (props: { offer: Offer; box: number; picture: number; missing: string; style?: CSSProperties }) => {
  const { offer, box, picture, missing, style } = props;
  return (
    <div
      style={{
        width: `${box}px`,
        height: `${box}px`,
        flexShrink: 0,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: 'rgba(0, 0, 0, 0.09)',
        border: `1px solid ${INK_FAINT}`,
        borderRadius: '2px',
        ...style,
      }}
    >
      {offer.preview ? (
        <img
          src={offer.preview}
          alt={offer.name}
          style={{
            width: `${picture}px`,
            height: `${picture}px`,
            imageRendering: 'pixelated',
            objectFit: 'contain',
          }}
        />
      ) : (
        <span style={{ color: INK_FAINT, fontSize: FONT_SMALL }}>{missing}</span>
      )}
    </div>
  );
};

/** Lets officials put a held item up for sale. */
const StockForm = (props: { held: HeldItem[]; lang: UiLang; act: GuildAct }) => {
  const { lang, act } = props;
  const [selectedRef, setSelectedRef] = useState<string | null>(null);
  const [price, setPrice] = useState(250);
  const [note, setNote] = useState('');
  const held = props.held.filter((item) => !item.refusal);
  const active = held.find((item) => item.ref === selectedRef) || held[0];

  useEffect(() => {
    if (active) setPrice(active.suggested_price || 250);
  }, [active?.ref]);

  if (!active) {
    return (
      <div style={{ ...cardStyle, ...noteStyle, flexShrink: 0 }}>
        {t(
          lang,
          'Hold an eligible item in your hand to add it to Custom Armory stock. (Custom items are not replenished by restock crates.)',
          'Возьмите подходящий предмет в руку, чтобы выставить его в раздел «Особые». (Такие вещи не пополняются ящиком поставок.)',
        )}
      </div>
    );
  }
  return (
    <div style={{ ...cardStyle, display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: '8px', flexShrink: 0 }}>
      {held.map((item) => (
        <button
          key={item.ref}
          type="button"
          style={tabStyle(active.ref === item.ref)}
          onClick={() => setSelectedRef(item.ref)}
        >
          {item.name}
        </button>
      ))}
      <span style={{ color: INK_SOFT, fontSize: FONT_SMALL }}>{t(lang, 'Price:', 'Цена:')}</span>
      <RestrictedInput minValue={10} maxValue={50000} value={price} onChange={setPrice} width="75px" />
      <Input
        value={note}
        onChange={setNote}
        placeholder={t(lang, 'Optional note...', 'Примечание (необязательно)...')}
        width="180px"
      />
      <InkButton
        color={SEAL_GREEN}
        disabled={price < 10}
        onClick={() => {
          act('add_custom_offer', { ref: active.ref, cost: price, desc: note });
          setNote('');
        }}
      >
        {t(lang, 'Add to Custom Stock', 'Выставить на продажу')}
      </InkButton>
    </div>
  );
};

const OfferDetails = (props: { offer: Offer; cash: number; canManage: boolean; lang: UiLang; act: GuildAct }) => {
  const { offer, cash, canManage, lang, act } = props;
  const [confirming, setConfirming] = useState(false);
  useEffect(() => setConfirming(false), [offer.id, offer.cost]);

  const missing = offer.cost - cash;
  const disabled = offer.stock === 0 || missing > 0;
  const buttonLabel = () => {
    if (offer.stock === 0) return t(lang, 'Out of Stock', 'Нет в наличии');
    if (missing > 0) return t(lang, `Hand over ${missing} more amna`, `Нужно ещё ${missing} амнов`);
    if (confirming) {
      return t(lang, `Confirm Contribution (${offer.cost} amna)`, `Подтвердить (${offer.cost} амнов)`);
    }
    return t(lang, `Acquire for ${offer.cost} amna`, `Приобрести за ${offer.cost} амнов`);
  };
  const buy = () => {
    if (offer.cost >= 500 && !confirming) {
      setConfirming(true);
      return;
    }
    setConfirming(false);
    act('elite_shop_buy', { id: offer.id, price: offer.cost });
  };

  return (
    <>
      <Preview
        offer={offer}
        box={84}
        picture={64}
        missing={t(lang, 'No preview', 'Нет превью')}
        style={{ margin: '0 auto 10px auto', borderColor: INK_SOFT, boxShadow: `inset 0 0 8px ${CARD_SHADOW}` }}
      />
      <div style={{ ...titleStyle, fontSize: '17px', marginBottom: '6px' }}>{offer.name}</div>
      <div style={{ display: 'flex', justifyContent: 'center', gap: '6px', flexWrap: 'wrap', marginBottom: '10px' }}>
        <span style={badgeStyle(INK_SOFT)}>{categoryLabel(offer.category, lang)}</span>
        {!!offer.is_custom && <span style={badgeStyle(INK_SOFT)}>{t(lang, 'Custom Stock', 'Особая позиция')}</span>}
        {offer.stock === 0 && <span style={badgeStyle(SEAL_RED)}>{t(lang, 'Out of Stock', 'Нет в наличии')}</span>}
        {offer.stock > 0 && (
          <span style={badgeStyle(SEAL_AMBER)}>
            {t(lang, `In Stock: ${offer.stock}`, `В наличии: ${offer.stock}`)}
          </span>
        )}
      </div>
      <div style={rulerStyle} />
      {!!offer.desc && <div style={{ marginBottom: '10px', fontWeight: 'bold' }}>{offer.desc}</div>}
      {!!offer.added_by && (
        <div style={{ fontSize: FONT_SMALL, color: SEAL_AMBER, marginBottom: '8px' }}>
          {t(lang, 'Consigned by:', 'Выставлено:')} <b>{offer.added_by}</b>
        </div>
      )}
      {!!stripHtml(offer.item_desc) && (
        <div style={{ ...noteStyle, whiteSpace: 'pre-line', marginBottom: '12px' }}>{stripHtml(offer.item_desc)}</div>
      )}

      <div style={{ marginTop: 'auto', paddingTop: '10px' }}>
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'baseline',
            padding: '6px 0',
            borderTop: `1px dashed ${PARCHMENT_SHADOW}`,
            marginBottom: '8px',
          }}
        >
          <span style={{ color: INK_SOFT }}>{t(lang, 'Contribution (cash):', 'Вклад (наличными):')}</span>
          <Amna lang={lang} amount={offer.cost} large />
        </div>
        <InkButton
          color={confirming ? SEAL_AMBER : SEAL_GREEN}
          disabled={disabled}
          onClick={buy}
          style={{ width: '100%', fontSize: FONT_LEAD }}
        >
          {buttonLabel()}
        </InkButton>
        {confirming && (
          <div style={{ textAlign: 'center', fontSize: FONT_SMALL, color: SEAL_AMBER, marginTop: '4px' }}>
            {t(
              lang,
              `Click again to confirm spending ${offer.cost} amna in cash.`,
              `Нажмите ещё раз для подтверждения вклада в ${offer.cost} амнов.`,
            )}
          </div>
        )}
        {canManage && !!offer.is_custom && (
          <InkButton
            color={SEAL_RED}
            onClick={() => act('remove_custom_offer', { id: offer.id })}
            style={{ width: '100%', marginTop: '6px' }}
          >
            {t(lang, 'Withdraw from Sale (Return to Counter)', 'Снять с продажи (вернуть на стойку)')}
          </InkButton>
        )}
      </div>
    </>
  );
};

/** The Armory's list and details, used by the depot window and by the banker's third tab. */
export const EliteShopCatalog = (props: {
  data: EliteShopData;
  staticData?: EliteShopStaticData;
  lang: UiLang;
  act: GuildAct;
  cashHint: string;
}) => {
  const { data, lang, act, cashHint } = props;
  const { categories = [], standard_meta: texts = {} } = props.staticData || data;
  const [category, setCategory] = useState('All');
  const [search, setSearch] = useState('');
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [stocking, setStocking] = useState(false);
  const canManage = !!data.can_manage_custom;

  const offers: Offer[] = useMemo(
    () => data.offers.map((offer) => ({ name: offer.id, category: 'Custom', desc: '', ...texts[offer.id], ...offer })),
    [data.offers, texts],
  );
  const query = search.trim().toLowerCase();
  const shown = offers.filter(
    (offer) =>
      (category === 'All' || offer.category === category) &&
      [offer.name, offer.desc, offer.category, categoryLabel(offer.category, 'ru')].some((text) =>
        text.toLowerCase().includes(query),
      ),
  );
  const selected = shown.find((offer) => offer.id === selectedId) || shown[0];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', flex: 1, minHeight: 0 }}>
      <div style={{ ...noteStyle, marginBottom: '6px', flexShrink: 0 }}>{cashHint}</div>

      <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '8px', flexShrink: 0 }}>
        <span style={{ color: INK_SOFT, whiteSpace: 'nowrap' }}>{t(lang, 'Search:', 'Поиск:')}</span>
        <Input
          value={search}
          onChange={setSearch}
          placeholder={t(
            lang,
            'Filter by name, stat, or effect...',
            'Фильтр по названию, стату или эффекту...',
          )}
          width="280px"
        />
        {!!search && (
          <button type="button" style={tabStyle(false)} onClick={() => setSearch('')}>
            {t(lang, 'Clear', 'Сброс')}
          </button>
        )}
        <span style={{ marginLeft: 'auto', color: INK_SOFT, fontSize: FONT_SMALL }}>
          {t(lang, `Showing ${shown.length} of ${offers.length}`, `Показано ${shown.length} из ${offers.length}`)}
        </span>
      </div>

      <div style={{ display: 'flex', flexWrap: 'wrap', gap: '5px', marginBottom: '10px', flexShrink: 0 }}>
        {['All', ...categories].map((name) => (
          <button key={name} type="button" style={tabStyle(category === name)} onClick={() => setCategory(name)}>
            {categoryLabel(name, lang)}
          </button>
        ))}
        {canManage && (
          <InkButton
            color={stocking ? SEAL_AMBER : TITLE}
            onClick={() => setStocking(!stocking)}
            style={{ marginLeft: 'auto' }}
          >
            {stocking
              ? t(lang, 'Close Custom Stocking', 'Скрыть форму выставления')
              : t(lang, '+ Stock Held Item', '+ Выставить предмет')}
          </InkButton>
        )}
      </div>
      {canManage && stocking && <StockForm held={data.held_items || []} lang={lang} act={act} />}

      <div style={{ display: 'flex', gap: '14px', flex: 1, minHeight: 0 }}>
        <div
          style={{
            flex: '1 1 56%',
            minWidth: 0,
            overflowY: 'auto',
            paddingRight: '4px',
            borderRight: `1px solid ${PARCHMENT_SHADOW}`,
          }}
        >
          {!shown.length && (
            <div style={{ ...noteStyle, textAlign: 'center', padding: '32px 12px' }}>
              {t(lang, 'No wares match your search.', 'Подходящих позиций не найдено.')}
            </div>
          )}
          {shown.map((offer) => {
            const soldOut = offer.stock === 0;
            const priceColor = data.cash >= offer.cost ? INK : INK_FAINT;
            return (
              <div
                key={offer.id}
                style={itemRowStyle(selected?.id === offer.id, soldOut)}
                onClick={() => setSelectedId(offer.id)}
              >
                <Preview offer={offer} box={36} picture={32} missing="?" />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ ...oneLineStyle, fontWeight: 'bold' }}>{offer.name}</div>
                  <div style={{ ...oneLineStyle, fontSize: FONT_SMALL, color: INK_SOFT }}>{offer.desc}</div>
                </div>
                <div style={{ textAlign: 'right', flexShrink: 0, whiteSpace: 'nowrap' }}>
                  <b style={{ color: soldOut ? SEAL_RED : priceColor }}>{offer.cost}a</b>
                  {offer.stock >= 0 && (
                    <div style={{ fontSize: FONT_SMALL, color: soldOut ? SEAL_RED : SEAL_AMBER }}>
                      {soldOut
                        ? t(lang, 'Sold out', 'Распродано')
                        : t(lang, `${offer.stock} left`, `Ост.: ${offer.stock}`)}
                    </div>
                  )}
                </div>
              </div>
            );
          })}
        </div>

        <div
          style={{
            ...cardStyle,
            flex: '0 0 42%',
            display: 'flex',
            flexDirection: 'column',
            padding: '14px 16px',
            marginBottom: 0,
            overflowY: 'auto',
          }}
        >
          {selected ? (
            <OfferDetails offer={selected} cash={data.cash} canManage={canManage} lang={lang} act={act} />
          ) : (
            <div style={{ ...noteStyle, margin: 'auto', textAlign: 'center' }}>
              {t(
                lang,
                'Select an item from the ledger to inspect it.',
                'Выберите предмет из списка, чтобы осмотреть его.',
              )}
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

export const EliteShop = () => {
  const { act, data } = useBackend<EliteShopData>();
  const lang: UiLang = data.lang === 'ru' ? 'ru' : 'en';
  return (
    <Window width={860} height={680} theme="parchment">
      <Window.Content>
        <div style={pageStyle}>
          <div style={titleStyle}>{t(lang, 'TREASURY ELITE ARMORY', 'СОКРОВИЩНИЦА КАЗНЫ ГРАДА')}</div>
          <div style={{ ...noteStyle, textAlign: 'center', marginBottom: '8px' }}>
            {t(
              lang,
              'Paid in hard coin — 100% flows directly into the City Treasury coffers.',
              'Оплата звонкой монетой — все средства поступают напрямую в казну града.',
            )}
          </div>
          <div style={rulerStyle} />
          <div style={{ ...cardStyle, display: 'flex', alignItems: 'center', gap: '10px', flexShrink: 0 }}>
            <span style={{ color: INK_SOFT }}>{t(lang, 'Your Coins Loaded:', 'Ваши монеты:')}</span>
            <Amna lang={lang} amount={data.cash} color={data.cash > 0 ? SEAL_GREEN : INK_SOFT} large />
            <InkButton disabled={data.cash <= 0} onClick={() => act('return_cash')}>
              {t(lang, 'Return Change', 'Забрать сдачу')}
            </InkButton>
            <span style={{ ...noteStyle, marginLeft: 'auto' }}>
              {t(lang, '100% goes to the City Treasury', '100% вклада идёт в казну града')}
            </span>
          </div>
          <EliteShopCatalog
            data={data}
            lang={lang}
            act={act}
            cashHint={t(
              lang,
              'Insert coins directly into the Treasury Armory Depot to pay. Your coins are held separately and returned automatically when you close this window.',
              'Внесите монеты напрямую в хранилище сокровищницы. Ваши монеты учитываются отдельно и автоматически вернутся при закрытии окна.',
            )}
          />
        </div>
      </Window.Content>
    </Window>
  );
};
