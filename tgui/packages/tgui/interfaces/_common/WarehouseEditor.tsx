import type { FormEvent, ReactNode } from 'react';
import { useState } from 'react';
import type { BooleanLike } from 'tgui-core/react';

import { TradeCatalog, tradeButtonStyle, tradeRowStyle } from './TradeCatalog';
import type { TradeCategory } from './TradeCatalog';
import { TradeItemName } from './TradeItemName';
import type { TradeTooltipFields } from './TradeItemName';

export type TradeAction = (action: string, params?: Record<string, unknown>) => void;

type WarehouseItem = TradeTooltipFields & {
  available_count?: number;
  id: string;
  name: string;
};

type WarehouseListing = WarehouseItem & {
  category_id: string;
  price: number | null;
  revision: number;
  state: 'draft' | 'published' | 'unavailable';
  item_present: BooleanLike;
  original_name?: string;
};

export type WarehouseData = {
  id: string;
  connected: BooleanLike;
  node_count?: number;
  categories: TradeCategory[];
  unlisted: WarehouseItem[];
  listings: WarehouseListing[];
  profit: number;
  resale_tax_rate?: number;
};

const statusNames = {
  unlisted: 'Unlisted',
  draft: 'Drafts',
  published: 'Published',
  unavailable: 'Unavailable',
};

function categoryOptions(categories: TradeCategory[]) {
  return categories.map((category) => <option key={category.id} value={category.id}>{category.name}</option>);
}

function CategoryEditor({ categories, act }: { categories: TradeCategory[]; act: TradeAction }) {
  return (
    <details style={{ margin: '0.5rem 0', maxHeight: '35%', overflowY: 'auto', flexShrink: 0 }}>
      <summary>Manage categories</summary>
      <form style={tradeRowStyle} onSubmit={(event) => {
        event.preventDefault();
        const form = event.currentTarget;
        act('warehouse_category_create', { name: new FormData(form).get('name') });
        form.reset();
      }}>
        <input required name="name" aria-label="New category name" placeholder="Category name" maxLength={64} style={tradeButtonStyle} />
        <button type="submit" style={tradeButtonStyle}>New category</button>
      </form>
      {categories.map((category) => (
        <form key={`${category.id}:${category.name}`} style={tradeRowStyle} onSubmit={(event) => {
          event.preventDefault();
          act('warehouse_category_rename', { category_id: category.id, name: new FormData(event.currentTarget).get('name') });
        }}>
          <input required name="name" aria-label={`Rename ${category.name}`} defaultValue={category.name} maxLength={64} style={tradeButtonStyle} />
          <button type="submit" style={tradeButtonStyle}>Rename</button>
          <button type="button" style={tradeButtonStyle} onClick={() => act('warehouse_category_delete', { category_id: category.id })}>Delete empty category</button>
        </form>
      ))}
    </details>
  );
}

function ListingEditor({ listing, category, categories, act, canRead }: {
  listing: WarehouseListing;
  category?: string;
  categories: TradeCategory[];
  act: TradeAction;
  canRead: boolean;
}) {
  const actionParams = { listing_id: listing.id, revision: listing.revision };
  const save = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const formData = new FormData(event.currentTarget);
    const price = formData.get('price');
    act('warehouse_listing_edit', {
      ...actionParams,
      name: formData.get('name'),
      category_id: formData.get('category'),
      price: price ? Number(price) : null,
    });
  };

  return (
    <div style={{ ...tradeRowStyle, display: 'block' }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: '0.45rem' }}>
        <div style={{ flex: 1, overflowWrap: 'anywhere' }}>
          <TradeItemName {...listing} canRead={canRead} /> · {statusNames[listing.state]}
          {!!listing.original_name && <div>Original: {listing.original_name}</div>}
          {!!category && <div>{category}</div>}
          {typeof listing.price === 'number' && (
            <div>Asking price <strong>{listing.price} a</strong>{(listing.available_count ?? 0) > 1 && ' per unit'}</div>
          )}
        </div>
        {listing.state === 'draft' && (
          <button type="button" disabled={!listing.price || !listing.item_present} style={tradeButtonStyle} onClick={() => act('warehouse_listing_publish', actionParams)}>Publish</button>
        )}
        {listing.state === 'published' && (
          <button type="button" style={tradeButtonStyle} onClick={() => act('warehouse_listing_unpublish', actionParams)}>Unpublish to edit</button>
        )}
        {listing.state === 'unavailable' && !!listing.item_present && (
          <button type="button" style={tradeButtonStyle} onClick={() => act('warehouse_listing_unpublish', actionParams)}>Return to draft</button>
        )}
        <button type="button" style={tradeButtonStyle} onClick={() => act('warehouse_listing_remove', actionParams)}>Remove listing</button>
      </div>
      {listing.state === 'draft' && (
        <form key={listing.revision} onSubmit={save} style={{ display: 'flex', flexWrap: 'wrap', gap: '0.4rem', marginTop: '0.4rem' }}>
          <input required name="name" aria-label="Listing name" defaultValue={listing.name} maxLength={64} style={tradeButtonStyle} />
          <select name="category" aria-label="Listing category" defaultValue={listing.category_id} style={tradeButtonStyle}>{categoryOptions(categories)}</select>
          <input name="price" type="number" min="1" max="100000" step="1" aria-label="Listing price in amna" placeholder="Price in amna" defaultValue={listing.price ?? ''} style={{ ...tradeButtonStyle, width: 108 }} />
          <button type="submit" style={tradeButtonStyle}>Save draft</button>
        </form>
      )}
    </div>
  );
}

export function WarehouseEditor({ warehouse, act, controls, canRead }: {
  warehouse: WarehouseData;
  act: TradeAction;
  controls?: ReactNode;
  canRead: boolean;
}) {
  const [status, setStatus] = useState('all');
  const categories = warehouse.categories ?? [];
  const unlisted = (warehouse.unlisted ?? []).map((item) => ({ ...item, category_id: '', state: 'unlisted' as const }));
  const listings = warehouse.listings ?? [];
  const rows = [...unlisted, ...listings].filter((row) => status === 'all' || row.state === status);

  return (
    <>
      <div style={tradeRowStyle}>
        <span style={{ flex: 1 }}>{warehouse.connected ? `Storage nodes: ${warehouse.node_count ?? 1}` : 'No linked storage nodes'}</span>
        <label>
          Status{' '}
          <select style={tradeButtonStyle} value={status} onChange={(event) => setStatus(event.currentTarget.value)}>
            <option value="all">All items</option>
            {Object.entries(statusNames).map(([id, label]) => <option key={id} value={id}>{label}</option>)}
          </select>
        </label>
      </div>
      {controls}
      <CategoryEditor categories={categories} act={act} />
      <TradeCatalog categories={categories} rows={rows} allLabel="All items" canRead={canRead} renderRow={(row, category) => {
        if (row.state !== 'unlisted') {
          return <ListingEditor listing={row} category={category} categories={categories} act={act} canRead={canRead} />;
        }
        return (
          <form style={{ ...tradeRowStyle, flexWrap: 'wrap' }} onSubmit={(event) => {
            event.preventDefault();
            const fields = new FormData(event.currentTarget);
            const price = fields.get('price');
            act('warehouse_listing_create', {
              item_id: row.id,
              category_id: fields.get('category'),
              quantity: Number(fields.get('quantity') ?? 1),
              name: fields.get('name') || undefined,
              price: price ? Number(price) : undefined,
            });
          }}>
            <div style={{ flex: 1 }}>
              <TradeItemName {...row} canRead={canRead} />
              {!!row.available_count && row.available_count > 1 && <div>{row.available_count} available</div>}
            </div>
            {!!row.available_count && row.available_count > 1 && (
              <input name="quantity" type="number" step="1" min="1" max={row.available_count}
                aria-label={`Quantity for ${row.name}`} defaultValue={1} required style={{ ...tradeButtonStyle, width: 52 }} />
            )}
            <input name="name" aria-label="Listing name" maxLength={64} placeholder="Listing name" style={tradeButtonStyle} />
            <input name="price" type="number" step="1" min="1" max="100000" aria-label="Unit price in amna"
              placeholder="Unit price" style={{ ...tradeButtonStyle, width: 80 }} />
            <select name="category" aria-label={`Category for ${row.name}`} required style={tradeButtonStyle}>{categoryOptions(categories)}</select>
            <button type="submit" style={tradeButtonStyle} disabled={!categories.length}>Add item as draft</button>
          </form>
        );
      }} />
    </>
  );
}
