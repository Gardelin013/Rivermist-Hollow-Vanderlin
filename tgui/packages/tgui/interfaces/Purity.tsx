import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { TradeCatalog, obscuredTradeText, tradeButtonStyle, tradePageStyle, tradeRowStyle } from './_common/TradeCatalog';
import type { TradeCatalogRow, TradeCategory } from './_common/TradeCatalog';
import { TradeItemName } from './_common/TradeItemName';

type PurityRow = TradeCatalogRow & {
  price: number;
  price_revision: string;
  can_buy: BooleanLike;
};

type PurityData = {
  budget: number;
  can_read: BooleanLike;
  can_use: BooleanLike;
  can_change_tax: BooleanLike;
  tax_exempt: BooleanLike;
  categories: TradeCategory[];
  rows: PurityRow[];
};

export const Purity = () => {
  const { act, data } = useBackend<PurityData>();
  const canRead = !!data.can_read;

  return (
    <Window width={760} height={680} theme="parchment" hideStatusIcon>
      <Window.Content>
        <div style={tradePageStyle}>
          <div style={tradeRowStyle}>
            <h1 style={{ margin: 0, flex: 1, fontFamily: 'var(--p-title-font)', fontSize: 'var(--p-font-title)' }}>
              {canRead ? 'PURITY' : obscuredTradeText('PURITY')}
            </h1>
            <span>Stored amna: {data.budget} a</span>
            <button type="button" style={tradeButtonStyle} disabled={!data.can_use || !data.budget} onClick={() => act('refund')}>
              Refund
            </button>
            {!!data.can_change_tax && (
              <button type="button" style={tradeButtonStyle} onClick={() => act('secrets')}>
                {canRead ? `Secrets: ${data.tax_exempt ? 'tax exempt' : 'tax paid'}` : obscuredTradeText('Secrets')}
              </button>
            )}
          </div>
          {data.can_use ? (
            <TradeCatalog categories={data.categories} rows={data.rows} canRead={canRead} renderRow={(row, category) => (
              <div style={tradeRowStyle}>
                <div style={{ flex: 1 }}>
                  <TradeItemName {...row} canRead={canRead} />
                  {!!category && <div style={{ color: 'var(--p-ink-soft)' }}>{category}</div>}
                </div>
                <button type="button" style={tradeButtonStyle} disabled={!row.can_buy} onClick={() => act('buy', {
                  row_id: row.id,
                  expected_price: row.price,
                  expected_revision: row.price_revision,
                })}>
                  Buy ({row.price} a)
                </button>
              </div>
            )} />
          ) : <p>PURITY is unavailable.</p>}
        </div>
      </Window.Content>
    </Window>
  );
};
