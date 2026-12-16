import { afterEach, expect, mock, test } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';
import { WarehouseEditor } from './WarehouseEditor';
import type { WarehouseData } from './WarehouseEditor';

afterEach(cleanup);

test('owner rows show the saved asking price through each listing state', () => {
  const listingDefaults = {
    category_id: 'goods',
    revision: 1,
    item_present: true,
  };
  const warehouse: WarehouseData = {
    id: 'warehouse',
    connected: true,
    categories: [{ id: 'goods', name: 'Local goods' }],
    unlisted: [],
    listings: [
      { ...listingDefaults, id: 'draft', name: 'Draft lot', state: 'draft', price: 25 },
      { ...listingDefaults, id: 'published', name: 'Public lot', state: 'published', price: 50 },
      { ...listingDefaults, id: 'unavailable', name: 'Missing lot', state: 'unavailable', price: 75, item_present: false },
      { ...listingDefaults, id: 'unpriced', name: 'Unpriced lot', state: 'draft', price: null },
    ],
    profit: 0,
  };
  const view = render(<WarehouseEditor warehouse={warehouse} act={() => {}} canRead />);

  expect(view.getAllByText('Asking price')).toHaveLength(3);
  expect(view.getByText('25 a')).toBeTruthy();
  expect(view.getByText('50 a')).toBeTruthy();
  expect(view.getByText('75 a')).toBeTruthy();
});

test('a grouped draft submits the selected quantity and unit price', () => {
  const warehouse: WarehouseData = {
    id: 'warehouse',
    connected: true,
    categories: [{ id: 'goods', name: 'Local goods' }],
    unlisted: [{ id: 'log', name: 'Small log', available_count: 5 }],
    listings: [],
    profit: 0,
  };
  const act = mock(() => {});
  const view = render(<WarehouseEditor warehouse={warehouse} act={act} canRead />);
  expect(view.getByText('5 available')).toBeTruthy();
  fireEvent.change(view.getByRole('spinbutton', { name: 'Quantity for Small log' }), { target: { value: '3' } });
  fireEvent.change(view.getByRole('spinbutton', { name: 'Unit price in amna' }), { target: { value: '8' } });
  fireEvent.change(view.getByLabelText('Listing name'), { target: { value: 'Logs' } });
  fireEvent.submit(view.getByRole('button', { name: 'Add item as draft' }).closest('form')!);
  expect(act).toHaveBeenCalledWith('warehouse_listing_create', { item_id: 'log', category_id: 'goods', quantity: 3, name: 'Logs', price: 8 });
});
