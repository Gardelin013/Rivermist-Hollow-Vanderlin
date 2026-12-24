import type { CSSProperties, ReactNode } from 'react';
import { useState } from 'react';

import type { TradeTooltipFields } from './TradeItemName';
import { obscuredTradeText } from './tradeText';

export { obscuredTradeText } from './tradeText';

export type TradeCategory = {
  id: string;
  name: string;
  kind?: string;
};

export type TradeSubcategoryFields = {
  subcategory_id?: string;
  subcategory_name?: string;
  subcategory_order?: number;
};

export type TradeCatalogRow = TradeTooltipFields & TradeSubcategoryFields & {
  id: string;
  category_id: string;
  name: string;
};

const panelStyle: CSSProperties = {
  display: 'flex',
  flex: '1 1 0',
  minHeight: 0,
  marginTop: '0.75rem',
  borderTop: '1px solid var(--p-ink-faint)',
  color: 'var(--p-ink)',
};

const sidebarStyle: CSSProperties = {
  display: 'flex',
  flexDirection: 'column',
  flex: '0 0 185px',
  padding: '0.75rem 0.75rem 0 0',
  borderRight: '1px solid var(--p-ink-faint)',
  minHeight: 0,
};

export const tradePageStyle: CSSProperties = {
  display: 'flex',
  flexDirection: 'column',
  height: '100%',
  padding: '0.75rem 1rem',
  boxSizing: 'border-box',
  color: 'var(--p-ink)',
  fontFamily: '"Lora", Georgia, serif',
  fontSize: 'var(--p-font-body)',
};

export const tradeButtonStyle: CSSProperties = {
  background: 'var(--p-button-bg)',
  border: '1px solid var(--p-ink-faint)',
  borderRadius: '2px',
  color: 'var(--p-ink)',
  padding: '0.2rem 0.55rem',
  font: 'inherit',
};

export const tradeRowStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  gap: '0.6rem',
  padding: '0.4rem 0',
  borderBottom: '1px dashed var(--p-bg-shadow)',
};

const allGoods = { id: '', name: 'All goods' };

type TradeSubcategory = { id: string; name: string; order: number };

function CategoryButton({ name, active, nested, divider, onSelect }: {
  name: string;
  active: boolean;
  nested?: boolean;
  divider?: boolean;
  onSelect: () => void;
}) {
  return (
    <button
      type="button"
      aria-pressed={active}
      onClick={onSelect}
      style={{
        ...tradeButtonStyle,
        display: 'block',
        width: '100%',
        textAlign: 'left',
        overflowWrap: 'anywhere',
        background: active ? 'var(--p-tab-active-bg)' : 'transparent',
        borderColor: active ? 'var(--p-ink-faint)' : 'transparent',
        boxShadow: divider ? '0 -1px 0 var(--p-ink-faint)' : undefined,
        marginTop: divider ? '0.4rem' : 0,
        fontWeight: active ? 'bold' : 'normal',
        paddingLeft: nested ? '1.4rem' : undefined,
      }}
    >
      {name}
    </button>
  );
}

type TradeCatalogProps<Row extends TradeCatalogRow> = {
  categories: TradeCategory[];
  rows: Row[];
  canRead: boolean;
  allLabel?: string;
  /** Merchant lists render in batches. The button also allows keyboard navigation. */
  moreLabel?: string;
  renderRow: (row: Row, searchCategory?: string) => ReactNode;
};

const batchSize = 24;

export function TradeCatalog<Row extends TradeCatalogRow>({
  categories,
  rows,
  canRead,
  allLabel = allGoods.name,
  moreLabel,
  renderRow,
}: TradeCatalogProps<Row>) {
  const [selectedId, setSelectedId] = useState('');
  const [selectedSubcategoryId, setSelectedSubcategoryId] = useState('');
  const [search, setSearch] = useState('');
  const [limit, setLimit] = useState(batchSize);
  const selected = categories.find((category) => category.id === selectedId);
  const query = canRead ? search.trim().toLowerCase() : '';
  const categoryNames = new Map(categories.map((category) => [category.id, category.name]));
  const subcategories = new Map<string, TradeSubcategory>();
  if (canRead && selected) {
    for (const row of rows) {
      const { subcategory_id: id, subcategory_name: name, subcategory_order: order } = row;
      if (row.category_id === selected.id && id && name && !subcategories.has(id)) {
        subcategories.set(id, { id, name, order: order ?? Number.MAX_SAFE_INTEGER });
      }
    }
  }
  const selectedSubcategory = subcategories.get(selectedSubcategoryId);
  const sortedSubcategories = Array.from(subcategories.values()).sort((a, b) => a.order - b.order || a.name.localeCompare(b.name));
  const selectedLabel = [selected?.name ?? allLabel, selectedSubcategory?.name].filter(Boolean).join(' › ');
  const visibleRows = rows.filter((row) => {
    if (query) {
      return row.name.toLowerCase().includes(query);
    }
    return !selected || (row.category_id === selected.id && (!selectedSubcategory || row.subcategory_id === selectedSubcategory.id));
  });
  const hasMore = !!moreLabel && visibleRows.length > limit;
  const renderedRows = hasMore ? visibleRows.slice(0, limit) : visibleRows;
  const showMore = () => setLimit(limit + batchSize);

  return (
    <div style={panelStyle}>
      <aside style={sidebarStyle} aria-label="Goods categories">
        {canRead && (
          <div style={{ display: 'flex', gap: '0.25rem', marginBottom: '0.5rem' }}>
            <input
              aria-label="Search goods"
              placeholder="Search goods…"
              type="text"
              value={search}
              onChange={(event) => {
                setSearch(event.currentTarget.value);
                setLimit(batchSize);
              }}
              maxLength={100}
              style={{ ...tradeButtonStyle, minWidth: 0, flex: 1 }}
            />
            {!!search && (
              <button
                type="button"
                aria-label="Clear search"
                onClick={() => {
                  setSearch('');
                  setLimit(batchSize);
                }}
                style={tradeButtonStyle}
              >
                ×
              </button>
            )}
          </div>
        )}
        <nav style={{ overflowY: 'auto', minHeight: 0 }} aria-label="Categories">
          {[{ ...allGoods, name: allLabel }, ...categories].map((category, index, list) => {
            const activeParent = (selected?.id ?? '') === category.id;
            const firstCustom = category.kind === 'custom' && list[index - 1]?.kind !== 'custom';
            return (
              <div key={category.id}>
                <CategoryButton
                  name={canRead ? category.name : obscuredTradeText(category.name)}
                  active={!query && activeParent && !selectedSubcategory}
                  divider={firstCustom}
                  onSelect={() => {
                    setSelectedId(category.id);
                    setSelectedSubcategoryId('');
                    setLimit(batchSize);
                  }}
                />
                {activeParent && sortedSubcategories.map((subcategory) => (
                  <CategoryButton
                    key={subcategory.id}
                    name={subcategory.name}
                    active={!query && selectedSubcategory?.id === subcategory.id}
                    nested
                    onSelect={() => {
                      setSelectedSubcategoryId(subcategory.id);
                      setLimit(batchSize);
                    }}
                  />
                ))}
              </div>
            );
          })}
        </nav>
      </aside>
      <section style={{ flex: 1, minWidth: 0, padding: '0.75rem 0 0 1rem', display: 'flex', flexDirection: 'column' }}>
        <h2 style={{ margin: '0 0 0.35rem', fontSize: 'var(--p-font-title)', fontFamily: 'var(--p-title-font)' }}>
          {query ? 'Search results' : canRead ? selectedLabel : obscuredTradeText(selectedLabel)}
          <small style={{ color: 'var(--p-ink-soft)', marginLeft: '0.4rem' }}>({visibleRows.length})</small>
        </h2>
        <div
          key={moreLabel ? JSON.stringify([selected?.id, selectedSubcategory?.id, query]) : undefined}
          style={{ overflowY: 'auto', flex: '1 1 0', minHeight: 0 }}
          onScroll={hasMore ? (event) => {
            const list = event.currentTarget;
            if (list.scrollHeight - list.scrollTop - list.clientHeight < 240) {
              showMore();
            }
          } : undefined}
        >
          {renderedRows.length ? renderedRows.map((row) => {
            const breadcrumb = query
              ? [categoryNames.get(row.category_id), row.subcategory_name].filter(Boolean).join(' › ') || undefined
              : undefined;
            return <div key={row.id}>{renderRow(row, breadcrumb)}</div>;
          }) : (
            <p style={{ color: 'var(--p-ink-soft)' }}>
              {query ? 'No goods match your search.' : 'No goods in this category.'}
            </p>
          )}
          {hasMore && (
            <button type="button" style={tradeButtonStyle} onClick={showMore}>
              {moreLabel}
            </button>
          )}
        </div>
      </section>
    </div>
  );
}
