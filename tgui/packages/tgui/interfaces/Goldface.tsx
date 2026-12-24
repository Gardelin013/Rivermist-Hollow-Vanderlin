import { useState } from 'react';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { TradeCatalog, obscuredTradeText, tradeButtonStyle, tradePageStyle, tradeRowStyle } from './_common/TradeCatalog';
import type { TradeCatalogRow, TradeCategory } from './_common/TradeCatalog';
import { TradeItemName } from './_common/TradeItemName';
import { TradeTabButton } from './_common/TradeTabButton';
import { WarehouseEditor } from './_common/WarehouseEditor';
import type { TradeAction, WarehouseData } from './_common/WarehouseEditor';

type VendingRow = TradeCatalogRow & {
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

type VendingCatalog = {
  categories: TradeCategory[];
  rows: VendingRow[];
};

type VendingData = VendingCatalog & {
  motto: string;
  budget: number;
  can_read: BooleanLike;
  locked: BooleanLike;
  is_public: BooleanLike;
  is_proprietor: BooleanLike;
  tariff_rate_pct: number;
  tariff_paid: number;
  tariff_evaded: number;
  dodging: BooleanLike;
  public_margin_pct?: number;
  public_margin_label?: string;
  can_manage_warehouse: BooleanLike;
  warehouse?: WarehouseData;
  resale_tax_rate?: number;
};

function MerchantCatalog({ catalog, canRead, act }: { catalog: VendingCatalog; canRead: boolean; act: TradeAction }) {
  return (
    <TradeCatalog categories={catalog.categories ?? []} rows={catalog.rows ?? []} canRead={canRead} moreLabel="Show more" renderRow={(row, category) => (
      <div style={tradeRowStyle}>
        <div style={{ flex: 1, overflowWrap: 'anywhere' }}>
          <TradeItemName
            {...row}
            canRead={canRead}
            importId={row.source_kind === 'merchant_import' ? row.id : undefined}
            unitPrice={row.source_kind === 'merchant_physical' || row.qty === 1 ? row.price : undefined}
          />
          <div style={{ color: 'var(--p-ink-soft)' }}>
            {!!category && `${category} · `}
            {row.source_kind === 'merchant_physical' ? `Local warehouse · ${row.available_count ?? 1} available` : `Import · ${row.qty ?? 1} items per pack`}
          </div>
        </div>
        <div style={{ textAlign: 'right' }}>
          <strong>{row.price} a</strong>
          {!!row.price_tariff && <div>Import tax {row.price_tariff} a</div>}
          {!!row.price_resale && <div>Resale tax {row.price_resale} a</div>}
        </div>
        <button type="button" style={tradeButtonStyle} disabled={!row.can_buy} title={row.reason} onClick={() => act('buy', {
          row_id: row.id,
          expected_price: row.price,
          expected_revision: row.price_revision,
        })}>Buy</button>
      </div>
    )} />
  );
}

function MerchantWarehouseControls({ data, act }: { data: VendingData; act: TradeAction }) {
  const rate = data.warehouse?.resale_tax_rate ?? data.resale_tax_rate ?? 0;
  const profit = data.warehouse?.profit ?? 0;
  return (
    <div style={tradeRowStyle}>
      <strong>Sales earnings: {profit} a</strong>
      <button type="button" style={tradeButtonStyle} disabled={!profit} onClick={() => act('warehouse_collect')}>Collect</button>
      <form style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }} key={rate} onSubmit={(event) => {
        event.preventDefault();
        act('warehouse_resale_tax', { rate: Number(new FormData(event.currentTarget).get('rate')) });
      }}>
        <label>
          Resale tax %{' '}
          <input name="rate" type="number" min="0" max="100" step="1" required defaultValue={rate} style={{ ...tradeButtonStyle, width: 72 }} />
        </label>
        <button type="submit" style={tradeButtonStyle}>Save</button>
      </form>
    </div>
  );
}

export const Goldface = () => {
  const { act, data } = useBackend<VendingData>();
  const [mode, setMode] = useState<'import' | 'warehouse'>('import');
  const canRead = !!data.can_read;
  const locked = !!data.locked;
  const warehouse = data.can_manage_warehouse ? data.warehouse : undefined;

  return (
    <Window width={880} height={800} theme="parchment" hideStatusIcon>
      <Window.Content>
        <div style={tradePageStyle}>
          <div style={tradeRowStyle}>
            <h1 style={{ margin: 0, flex: 1, fontFamily: 'var(--p-title-font)', fontSize: 'var(--p-font-title)' }}>
              {canRead ? data.motto : obscuredTradeText(data.motto)}
            </h1>
            <span>Funds loaded: {data.budget} a</span>
            <button type="button" style={tradeButtonStyle} disabled={locked || !data.budget} onClick={() => act('refund')}>Refund</button>
            {!!data.is_proprietor && !data.is_public && !locked && (
              <button type="button" style={tradeButtonStyle} onClick={() => act('secrets')}>{canRead ? 'Secrets' : obscuredTradeText('Secrets')}</button>
            )}
          </div>
          {locked ? <p>It is locked.</p> : (
            <>
              <div style={tradeRowStyle}>
                <span>Import tax: {data.tariff_rate_pct}%</span>
                {!!data.public_margin_pct && <span>{data.public_margin_label ?? 'Margin'}: {data.public_margin_pct}%</span>}
                {!!data.is_proprietor && !data.is_public && (
                  <span>{data.dodging ? 'Tax exempt' : 'Tax paid'} · Paid {data.tariff_paid} a · Evaded {data.tariff_evaded} a</span>
                )}
                {!!warehouse && (
                  <div style={{ marginLeft: 'auto', display: 'flex', gap: '0.35rem' }}>
                    <TradeTabButton selected={mode === 'import'} onSelect={() => setMode('import')}>Import</TradeTabButton>
                    <TradeTabButton selected={mode === 'warehouse'} onSelect={() => setMode('warehouse')}>Warehouse</TradeTabButton>
                  </div>
                )}
              </div>
              {mode === 'warehouse' && warehouse ? (
                <WarehouseEditor warehouse={warehouse} act={act} canRead={canRead} controls={<MerchantWarehouseControls data={data} act={act} />} />
              ) : <MerchantCatalog catalog={data} canRead={canRead} act={act} />}
            </>
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
