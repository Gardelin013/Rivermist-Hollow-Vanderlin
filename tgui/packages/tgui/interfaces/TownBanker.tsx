import { useEffect, useState } from 'react';
import { RestrictedInput } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  Amna,
  CARD_SHADOW,
  cardStyle,
  FONT_LEAD,
  FONT_SMALL,
  type GuildAct,
  headingStyle,
  INK_FAINT,
  INK_SOFT,
  InkButton,
  pageStyle,
  rowStyle,
  rulerStyle,
  SEAL_AMBER,
  SEAL_GREEN,
  SEAL_RED,
  TAB_ACTIVE_BG,
  TITLE,
  TITLE_FONT,
  tabStyle,
  titleStyle,
  t,
  type UiLang,
} from './_common/guildWindow';
import { EliteShopCatalog, type EliteShopData, type EliteShopStaticData } from './EliteShop';
import { type InsuranceData, InsuranceSections } from './RuneInsurance';

type BankerTab = 'account' | 'insurance' | 'armory';

type Banker = {
  name: string;
  title: string;
  mood: string;
  line: string;
  portrait_url?: string | null;
  fallback_sprite?: string | null;
};

type TownBankerData = {
  lang?: UiLang;
  customer_name: string;
  is_noble: BooleanLike;
  has_account: BooleanLike;
  balance: number | null;
  cash_on_counter: number;
  tax_rate_pct: number;
  banker: Banker;
  active_tab: BankerTab;
  insurance: InsuranceData | null;
  elite_shop: EliteShopData | null;
  elite_shop_static?: EliteShopStaticData;
};

const DENOMINATIONS = [
  { id: 'ROLDON', label: 'Roldon (1000a)', value: 1000 },
  { id: 'DANTER', label: 'Danter (100a)', value: 100 },
  { id: 'CENTAUR', label: 'Centaur (50a)', value: 50 },
  { id: 'TARAN', label: 'Taran (10a)', value: 10 },
  { id: 'FANDAR', label: 'Fandar (1a)', value: 1 },
];

const MOOD_COLORS: Record<string, string> = {
  happy: SEAL_GREEN,
  annoyed: SEAL_RED,
  drinking: SEAL_AMBER,
};

const BankerBanner = ({ banker }: { banker: Banker }) => {
  const picture = banker.portrait_url || banker.fallback_sprite;
  const size = banker.portrait_url ? '100%' : '96px';
  return (
    <div style={{ ...cardStyle, display: 'flex', alignItems: 'center', gap: '14px', borderColor: INK_SOFT, flexShrink: 0 }}>
      <div
        style={{
          width: '112px',
          height: '112px',
          flexShrink: 0,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          background: 'rgba(0, 0, 0, 0.12)',
          border: `2px solid ${MOOD_COLORS[banker.mood] || INK_SOFT}`,
          borderRadius: '3px',
          overflow: 'hidden',
          boxShadow: `inset 0 0 8px ${CARD_SHADOW}`,
        }}
      >
        {picture ? (
          <img
            src={picture}
            alt={banker.name}
            style={{ width: size, height: size, objectFit: 'contain', imageRendering: 'pixelated' }}
          />
        ) : (
          <span style={{ color: INK_FAINT }}>?</span>
        )}
      </div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <b style={{ fontFamily: TITLE_FONT, fontSize: '16px', color: TITLE }}>{banker.name}</b>
        {!!banker.title && <span style={{ fontSize: FONT_SMALL, color: INK_SOFT }}> — {banker.title}</span>}
        {!!banker.line && <div style={{ marginTop: '4px', fontStyle: 'italic' }}>&laquo;{banker.line}&raquo;</div>}
      </div>
    </div>
  );
};

type TabProps = { data: TownBankerData; lang: UiLang; act: GuildAct };

const AccountTab = ({ data, lang, act }: TabProps) => {
  const [denomId, setDenomId] = useState('DANTER');
  const [coinCount, setCoinCount] = useState(1);
  const [withdrawal, setWithdrawal] = useState(50);
  const [deposit, setDeposit] = useState(1);
  const cash = data.cash_on_counter;

  useEffect(() => {
    setDeposit((previous) => Math.max(1, Math.min(previous, cash)));
  }, [cash]);

  const hasAccount = data.balance !== null;
  const balance = data.balance ?? 0;
  const denom = DENOMINATIONS.find((entry) => entry.id === denomId) || DENOMINATIONS[1];
  const maxCoins = Math.floor(balance / denom.value);

  return (
    <div style={{ overflowY: 'auto', flex: 1, paddingRight: '4px' }}>
      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Personal Ledger', 'Личный счёт')} — {data.customer_name}
        </div>
        {hasAccount ? (
          <>
            <div style={rowStyle}>
              <span style={{ flex: 1, color: INK_SOFT }}>{t(lang, 'Account Balance', 'Баланс счёта')}</span>
              <Amna lang={lang} amount={balance} color={SEAL_GREEN} large />
            </div>
            <div style={rowStyle}>
              <span style={{ flex: 1, color: INK_SOFT }}>{t(lang, 'Deposit Tax Rate', 'Налог на вклад')}</span>
              <b>
                {data.is_noble
                  ? t(lang, 'Exempt (Noble Privilege)', 'Освобождён (привилегия знати)')
                  : `${data.tax_rate_pct}%`}
              </b>
            </div>
          </>
        ) : (
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '12px' }}>
            <span style={{ color: INK_SOFT }}>
              {t(
                lang,
                'You do not yet hold a Waterdeep Guild Bank account.',
                'У вас ещё нет счёта в банке Гильдии Глубоководья.',
              )}
            </span>
            <InkButton color={SEAL_GREEN} onClick={() => act('open_account')}>
              {t(lang, 'Open Bank Account', 'Открыть счёт')}
            </InkButton>
          </div>
        )}
      </div>

      <div style={cardStyle}>
        <div style={headingStyle}>{t(lang, 'Coins on the Counter', 'Монеты на стойке')}</div>
        <div style={rowStyle}>
          <span style={{ flex: 1, color: INK_SOFT }}>
            {t(
              lang,
              'Hand coins directly to the Banker to place them on the counter. You may deposit them into your account, spend them in the Treasury Armory, or take them back.',
              'Передайте монеты банкиру в руки — они появятся на стойке. Их можно положить на счёт, потратить в сокровищнице казны или забрать обратно.',
            )}
          </span>
          <Amna lang={lang} amount={cash} color={cash > 0 ? SEAL_GREEN : INK_SOFT} large />
        </div>
        <div
          style={{
            display: 'flex',
            flexWrap: 'wrap',
            alignItems: 'center',
            gap: '8px',
            marginTop: '10px',
            justifyContent: 'flex-end',
          }}
        >
          {hasAccount && cash > 0 && (
            <>
              <span style={{ color: INK_SOFT, fontSize: FONT_SMALL }}>{t(lang, 'Amount:', 'Сумма:')}</span>
              <RestrictedInput minValue={1} maxValue={cash} value={deposit} onChange={setDeposit} width="75px" />
              <InkButton
                color={SEAL_GREEN}
                disabled={deposit < 1 || deposit > cash}
                onClick={() => act('deposit_cash', { amount: deposit })}
              >
                {t(lang, 'Deposit', 'Внести')} ({deposit}a)
              </InkButton>
            </>
          )}
          <InkButton
            color={SEAL_GREEN}
            disabled={!hasAccount || cash <= 0}
            onClick={() => act('deposit_cash', { amount: cash })}
          >
            {t(lang, 'Deposit All', 'Внести всё')} ({cash}a)
          </InkButton>
          <InkButton disabled={cash <= 0} onClick={() => act('return_cash')}>
            {t(lang, 'Return Coins', 'Забрать монеты')}
          </InkButton>
        </div>
      </div>

      {hasAccount && (
        <div style={cardStyle}>
          <div style={headingStyle}>{t(lang, 'Withdraw Coins from Account', 'Снять монеты со счёта')}</div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', marginBottom: '10px' }}>
            {DENOMINATIONS.map((entry) => (
              <button
                key={entry.id}
                type="button"
                style={tabStyle(denom.id === entry.id)}
                onClick={() => {
                  setDenomId(entry.id);
                  setCoinCount(1);
                }}
              >
                {entry.label}
              </button>
            ))}
          </div>
          <div style={rowStyle}>
            <span style={{ flex: 1 }}>
              {t(lang, 'Number of', 'Количество монет')} <b>{denom.label}</b> ({t(lang, 'max', 'макс.')} {maxCoins}):
            </span>
            <RestrictedInput
              minValue={1}
              maxValue={Math.max(1, maxCoins)}
              value={coinCount}
              onChange={setCoinCount}
              width="70px"
            />
            <InkButton
              disabled={coinCount < 1 || coinCount > maxCoins}
              onClick={() => act('withdraw_cash', { denomination: denom.id, amount: coinCount })}
            >
              {t(lang, 'Withdraw', 'Снять')} ({coinCount * denom.value}a)
            </InkButton>
          </div>
          <div style={{ ...rowStyle, borderBottom: 'none' }}>
            <span style={{ flex: 1, color: INK_SOFT }}>
              {t(lang, 'Or withdraw exact amount (mixed coins):', 'Или снять точную сумму (разными монетами):')}
            </span>
            <RestrictedInput
              minValue={1}
              maxValue={Math.max(1, balance)}
              value={withdrawal}
              onChange={setWithdrawal}
              width="85px"
            />
            <InkButton
              disabled={withdrawal < 1 || withdrawal > balance}
              onClick={() => act('withdraw_cash', { amount: withdrawal })}
            >
              {t(lang, 'Withdraw', 'Снять')} {withdrawal}a
            </InkButton>
          </div>
        </div>
      )}
    </div>
  );
};

const TABS: { id: BankerTab; en: string; ru: string }[] = [
  { id: 'account', en: 'Bank Account', ru: 'Банковский счёт' },
  { id: 'insurance', en: 'Rune Insurance', ru: 'Рунная страховка' },
  { id: 'armory', en: 'Treasury Armory', ru: 'Сокровищница казны' },
];

export const TownBanker = () => {
  const { act, data } = useBackend<TownBankerData>();
  const lang: UiLang = data.lang === 'ru' ? 'ru' : 'en';
  const cash = data.cash_on_counter;

  return (
    <Window width={900} height={760} theme="parchment">
      <Window.Content>
        <div style={pageStyle}>
          <div style={titleStyle}>{t(lang, 'WATERDEEP GUILD BANK', 'БАНК ГИЛЬДИИ ГЛУБОКОВОДЬЯ')}</div>
          <div style={rulerStyle} />
          <BankerBanner banker={data.banker} />

          <div style={{ ...cardStyle, display: 'flex', alignItems: 'center', gap: '8px', flexShrink: 0 }}>
            <span style={{ color: INK_SOFT }}>{t(lang, 'Account:', 'Счёт:')}</span>
            {data.balance === null ? (
              <b style={{ color: SEAL_RED }}>{t(lang, 'None', 'Нет')}</b>
            ) : (
              <Amna lang={lang} amount={data.balance} color={SEAL_GREEN} />
            )}
            <span style={{ marginLeft: 'auto', color: INK_SOFT }}>{t(lang, 'Cash on Counter:', 'На стойке:')}</span>
            <Amna lang={lang} amount={cash} color={cash > 0 ? SEAL_GREEN : INK_SOFT} />
            {cash > 0 && (
              <InkButton onClick={() => act('return_cash')}>{t(lang, 'Return Coins', 'Забрать')}</InkButton>
            )}
          </div>

          <div
            style={{
              display: 'flex',
              gap: '6px',
              marginBottom: '8px',
              borderBottom: `1px solid ${INK_FAINT}`,
              paddingBottom: '7px',
              flexShrink: 0,
            }}
          >
            {TABS.map((tab) => {
              const active = data.active_tab === tab.id;
              return (
                <InkButton
                  key={tab.id}
                  color={active ? TITLE : INK_SOFT}
                  onClick={() => active || act('select_tab', { tab: tab.id })}
                  style={{
                    fontFamily: TITLE_FONT,
                    fontSize: FONT_LEAD,
                    background: active ? TAB_ACTIVE_BG : 'transparent',
                  }}
                >
                  {t(lang, tab.en, tab.ru)}
                </InkButton>
              );
            })}
          </div>

          {data.active_tab === 'account' && <AccountTab data={data} lang={lang} act={act} />}
          {data.active_tab === 'insurance' && data.insurance && (
            <div style={{ overflowY: 'auto', flex: 1, paddingRight: '4px' }}>
              <InsuranceSections data={data.insurance} lang={lang} act={act} />
            </div>
          )}
          {data.active_tab === 'armory' && data.elite_shop && data.elite_shop_static && (
            <EliteShopCatalog
              data={data.elite_shop}
              staticData={data.elite_shop_static}
              lang={lang}
              act={act}
              cashHint={t(
                lang,
                'Treasury Armory purchases use hard coins handed directly to the Banker — 100% goes straight into the City Treasury. Unspent coins return onto the counter when you leave.',
                'Покупки в сокровищнице оплачиваются наличными монетами из рук — 100% сразу поступает в казну града. Сдача автоматически вернётся на стойку при закрытии окна.',
              )}
            />
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
