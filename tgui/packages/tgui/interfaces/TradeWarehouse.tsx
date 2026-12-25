import { useState } from 'react';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import { TradeCatalog, obscuredTradeText, tradeButtonStyle, tradePageStyle, tradeRowStyle } from './_common/TradeCatalog';
import type { TradeCategory } from './_common/TradeCatalog';
import { TradeItemName } from './_common/TradeItemName';
import type { TradeItemTooltip, TradeTooltipFields } from './_common/TradeItemName';
import { TradeTabButton } from './_common/TradeTabButton';
import { WarehouseEditor } from './_common/WarehouseEditor';
import type { TradeAction, WarehouseData } from './_common/WarehouseEditor';

type CityStock = TradeTooltipFields & {
  id: string;
  name: string;
  desc: string;
  category: string;
  amount: number;
  limit: number;
  payout: number;
  price: number;
  quality_caps: { key: string; grade: number; amount: number; limit: number; configured: number }[];
  can_import: BooleanLike;
  can_export: BooleanLike;
  revision: number;
  accept_enabled: BooleanLike;
  withdraw_disabled: BooleanLike;
  import_units: number;
  import_price: number;
  export_price: number;
  demand: string;
  auto_eligible: BooleanLike;
  auto_enabled: BooleanLike;
  auto_floor: number;
  auto_batch: number;
  auto_quantity: number;
  auto_price: number;
};

type SpecialImport = TradeTooltipFields & {
  id: string;
  name: string;
  desc: string;
  import_units: number;
  import_price: number;
  pending?: number;
};

type CityBounty = {
  id: string;
  name: string;
  desc: string;
  payout: number;
  percent: BooleanLike;
  collected?: number;
};

type ImportPolicy = {
  enabled: BooleanLike;
  reserve: number;
  cap: number;
  spent: number;
  history: { name: string; reason: string; amount: number; price: number }[];
};

type NervmasterData = {
  treasury?: number;
  can_read: BooleanLike;
  can_manage_city: BooleanLike;
  warehouse?: WarehouseData;
  city_categories?: string[];
  city_rows?: CityStock[];
  /** Static data: catalogue tooltips keyed by a city stock or special import id. */
  tooltips?: Record<string, TradeItemTooltip>;
  special_imports?: SpecialImport[];
  city_bounties?: CityBounty[];
  auto_import?: ImportPolicy;
};

function IntegerSetting({ label, value, min = 0, max, onSave }: {
  label: string;
  value: number;
  min?: number;
  max?: number;
  onSave: (value: number) => void;
}) {
  return (
    <form style={{ display: 'flex', alignItems: 'center', gap: '0.35rem' }} key={value} onSubmit={(event) => {
      event.preventDefault();
      onSave(Number(new FormData(event.currentTarget).get('value')));
    }}>
      <label>
        {label}{' '}
        <input required name="value" type="number" step="1" min={min} max={max} defaultValue={value} style={{ ...tradeButtonStyle, width: 80 }} />
      </label>
      <button type="submit" style={tradeButtonStyle}>Save</button>
    </form>
  );
}

function CityAdmin({ stock, act, canRead, treasury }: { stock: CityStock; act: TradeAction; canRead: boolean; treasury: number }) {
  const [opened, setOpened] = useState(false);
  const setConfig = (field: string, value: number) => act('set_stock_config', { id: stock.id, field, value });
  const batch = { id: stock.id, quantity: stock.import_units, revision: stock.revision };
  const grades = ['Awful', 'Regular', 'Silver', 'Gold', 'Diamond'];
  return (
    <details style={{ borderBottom: '1px dashed var(--p-bg-shadow)', padding: '0.45rem 0' }} onToggle={(event) => {
      if (event.currentTarget.open) {
        setOpened(true);
      }
    }}>
      <summary><TradeItemName {...stock} canRead={canRead} /> · {stock.amount} / {stock.limit} · Sell {stock.payout} a · Buy {stock.price} a</summary>
      {opened && (
        <>
          {canRead && !!stock.desc && <p>{stock.desc}</p>}
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, minmax(0, 1fr))', gap: '0.5rem' }}>
            <IntegerSetting label="Limit" value={stock.limit} min={stock.amount} onSave={(value) => setConfig('limit', value)} />
            <IntegerSetting label="Sell payout" value={stock.payout} onSave={(value) => setConfig('payout', value)} />
            <IntegerSetting label="Buy price" value={stock.price} onSave={(value) => setConfig('price', value)} />
            {stock.quality_caps?.map(({ key, grade, amount, limit, configured }) => (
              <IntegerSetting key={key} label={`${grades[grade]} cap (${amount} / ${limit})`} value={configured}
                onSave={(value) => act('set_stock_config', { id: stock.id, field: 'quality_limit', quality_key: key, value })} />
            ))}
          </div>
          <div style={tradeRowStyle}>
            <button type="button" style={tradeButtonStyle} onClick={() => setConfig('accept_enabled', stock.accept_enabled ? 0 : 1)}>
              {stock.accept_enabled ? 'Close deposits' : 'Open deposits'}
            </button>
            <button type="button" style={tradeButtonStyle} onClick={() => setConfig('withdraw_disabled', stock.withdraw_disabled ? 0 : 1)}>
              {stock.withdraw_disabled ? 'Open withdrawals' : 'Close withdrawals'}
            </button>
          </div>
          {stock.import_units > 0 && (
            <div style={tradeRowStyle}>
              <span>Trade batch: {stock.import_units} · Demand: {stock.demand}</span>
              <button type="button" disabled={!stock.can_import || stock.import_price <= 0 || stock.import_price > treasury} style={tradeButtonStyle} onClick={() => act('import_batch', { ...batch, price: stock.import_price })}>Import ({stock.import_price} a)</button>
              <button type="button" disabled={!stock.can_export} style={tradeButtonStyle} onClick={() => act('export_batch', { ...batch, price: stock.export_price })}>Export ({stock.export_price} a)</button>
            </div>
          )}
        </>
      )}
    </details>
  );
}

function ImportsAndBounties({ imports, bounties, act, canRead, treasury }: {
  imports: SpecialImport[];
  bounties: CityBounty[];
  act: TradeAction;
  canRead: boolean;
  treasury: number;
}) {
  return (
    <div style={{ overflowY: 'auto', minHeight: 0 }}>
      <h2>Special imports</h2>
      {imports.map((entry) => (
        <div key={entry.id} style={tradeRowStyle}>
          <div style={{ flex: 1 }}><TradeItemName {...entry} canRead={canRead} /> · {entry.import_units} per order{entry.pending ? ` · ${entry.pending} pending` : ''}{canRead && !!entry.desc && <div>{entry.desc}</div>}</div>
          {entry.pending ? (
            <button type="button" style={tradeButtonStyle} onClick={() => act('cancel_special_import', { id: entry.id })}>Cancel order</button>
          ) : (
            <button type="button" style={tradeButtonStyle} disabled={entry.import_price <= 0 || entry.import_price > treasury} onClick={() => act('import_batch', { id: entry.id, price: entry.import_price, quantity: entry.import_units })}>Import ({entry.import_price} a)</button>
          )}
        </div>
      ))}
      <h2>Bounties</h2>
      {bounties.map((entry) => (
        <div key={entry.id} style={tradeRowStyle}>
          <div style={{ flex: 1 }}><strong>{canRead ? entry.name : obscuredTradeText(entry.name)}</strong>{entry.collected !== undefined && ` · ${entry.collected} collected`}{canRead && !!entry.desc && <div>{entry.desc}</div>}</div>
          <IntegerSetting label={entry.percent ? 'Payout %' : 'Payout in amna'} value={entry.payout} onSave={(payout) => act('set_bounty', { id: entry.id, payout })} />
        </div>
      ))}
    </div>
  );
}

function AutoImportRow({ stock, canRead, setPolicy }: {
  stock: CityStock;
  canRead: boolean;
  setPolicy: (field: string, value: number, id: string) => void;
}) {
  const [expanded, setExpanded] = useState(false);
  return (
    <details style={{ borderBottom: '1px dashed var(--p-bg-shadow)', padding: '0.45rem 0' }} onToggle={(event) => setExpanded(event.currentTarget.open)}>
      <summary>
        <TradeItemName {...stock} canRead={canRead} /> · {stock.amount} / {stock.limit} · {stock.auto_enabled ? 'Enabled' : 'Disabled'}
        <span style={{ color: 'var(--p-ink-soft)' }}> · {stock.auto_quantity > 0 ? `Projected order: ${stock.auto_quantity} for ${stock.auto_price} a` : 'No order needed'}</span>
      </summary>
      {expanded && (
        <div style={{ ...tradeRowStyle, flexWrap: 'wrap' }}>
          <button type="button" style={tradeButtonStyle} onClick={() => setPolicy('enabled', stock.auto_enabled ? 0 : 1, stock.id)}>{stock.auto_enabled ? 'Disable' : 'Enable'}</button>
          <IntegerSetting label="Target" value={stock.auto_floor} max={stock.limit} onSave={(value) => setPolicy('floor', value, stock.id)} />
          <IntegerSetting label="Batch" value={stock.auto_batch} min={1} max={Math.min(stock.limit, stock.import_units)} onSave={(value) => setPolicy('batch', value, stock.id)} />
        </div>
      )}
    </details>
  );
}

function AutoImport({ policy, stocks, categories, act, canRead }: {
  policy: ImportPolicy;
  stocks: CityStock[];
  categories: TradeCategory[];
  act: TradeAction;
  canRead: boolean;
}) {
  const setPolicy = (field: string, value: number, id?: string) => act('set_auto_import', { id, field, value });
  return (
    <>
      <div style={tradeRowStyle}>
        <button type="button" style={tradeButtonStyle} onClick={() => setPolicy('enabled', policy.enabled ? 0 : 1)}>{policy.enabled ? 'Disable auto-import' : 'Enable auto-import'}</button>
        <span>Spent today: {policy.spent} / {policy.cap} a</span>
      </div>
      <div style={tradeRowStyle}>
        <IntegerSetting label="Treasury reserve" value={policy.reserve} onSave={(value) => setPolicy('reserve', value)} />
        <IntegerSetting label="Daily spending cap" value={policy.cap} onSave={(value) => setPolicy('cap', value)} />
      </div>
      <details style={{ marginTop: '0.5rem', maxHeight: '25%', overflowY: 'auto', flexShrink: 0 }}>
        <summary>Recent auto-imports</summary>
        {(policy.history ?? []).map((entry, index) => <div key={`${index}:${entry.name}`}>{canRead ? entry.name : obscuredTradeText(entry.name)} · {entry.reason}{entry.amount > 0 ? ` · ${entry.reason === 'Delivered' ? 'Received' : 'Requested'} ${entry.amount} for ${entry.price} a` : ''}</div>)}
      </details>
      <TradeCatalog canRead={canRead} categories={categories} rows={stocks.filter((stock) => stock.auto_eligible).map((stock) => ({ ...stock, category_id: stock.category }))} renderRow={(stock) => <AutoImportRow stock={stock} canRead={canRead} setPolicy={setPolicy} />} />
    </>
  );
}

export const TradeWarehouse = () => {
  const { act, data } = useBackend<NervmasterData>();
  const [mode, setMode] = useState(data.can_manage_city ? 'city' : 'warehouse');
  const canRead = !!data.can_read;
  const treasury = data.treasury ?? 0;
  const stocks = (data.city_rows ?? []).map((stock) => ({ ...stock, tooltip: data.tooltips?.[stock.id] }));
  const imports = (data.special_imports ?? []).map((entry) => ({ ...entry, tooltip: data.tooltips?.[entry.id] }));
  const categories = (data.city_categories ?? [...new Set(stocks.map((stock) => stock.category))]).map((name) => ({ id: name, name }));
  const tabs = [
    ...(data.can_manage_city ? [{ id: 'city', name: 'City stock' }, { id: 'imports', name: 'Imports & Bounties' }, { id: 'auto', name: 'Auto-import' }] : []),
    ...(data.warehouse ? [{ id: 'warehouse', name: 'Banker warehouse' }] : []),
  ];
  const selectedMode = tabs.some((tab) => tab.id === mode) ? mode : tabs[0]?.id;

  return (
    <Window width={880} height={760} theme="parchment" hideStatusIcon>
      <Window.Content>
        <div style={tradePageStyle}>
          <div style={tradeRowStyle}>
            <h1 style={{ margin: 0, flex: 1, fontFamily: 'var(--p-title-font)', fontSize: 'var(--p-font-title)' }}>NERVMASTER</h1>
            {!!data.can_manage_city && <strong>Treasury: {data.treasury} a</strong>}
          </div>
          <div style={tradeRowStyle}>
            {tabs.map((tab) => (
              <TradeTabButton key={tab.id} selected={tab.id === selectedMode} onSelect={() => setMode(tab.id)}>
                {tab.name}
              </TradeTabButton>
            ))}
          </div>
          {selectedMode === 'city' && !!data.can_manage_city && (
            <TradeCatalog canRead={canRead} categories={categories} rows={stocks.map((stock) => ({ ...stock, category_id: stock.category }))} renderRow={(stock) => <CityAdmin stock={stock} act={act} canRead={canRead} treasury={treasury} />} />
          )}
          {selectedMode === 'warehouse' && !!data.warehouse && <WarehouseEditor warehouse={data.warehouse} act={act} canRead={canRead} />}
          {selectedMode === 'imports' && <ImportsAndBounties imports={imports} bounties={data.city_bounties ?? []} act={act} canRead={canRead} treasury={treasury} />}
          {selectedMode === 'auto' && !!data.auto_import && <AutoImport policy={data.auto_import} stocks={stocks} categories={categories} act={act} canRead={canRead} />}
        </div>
      </Window.Content>
    </Window>
  );
};
