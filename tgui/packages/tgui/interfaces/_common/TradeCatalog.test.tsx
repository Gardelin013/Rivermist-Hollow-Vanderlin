import { afterEach, expect, test } from 'bun:test';
import { cleanup, fireEvent, render, within } from '@testing-library/react';

import { TradeCatalog } from './TradeCatalog';

const categories = [
  { id: 'fruit', name: 'Fruit' },
  { id: 'workshop', name: 'Workshop', kind: 'custom' },
  { id: 'empty', name: 'Store room', kind: 'custom' },
];

const rows = [
  { id: 'city:apple', category_id: 'fruit', name: 'Green apple' },
  { id: 'local:hammer', category_id: 'workshop', name: 'Small hammer' },
];

afterEach(cleanup);

test('search includes other visible categories and clearing restores the selection', () => {
  const view = render(<TradeCatalog categories={categories} rows={rows} canRead renderRow={(row, category) => (
    <span>{row.name}{category && ` · ${category}`}</span>
  )} />);

  fireEvent.click(view.getByRole('button', { name: 'Fruit' }));
  expect(view.queryByText('Small hammer')).toBeNull();
  fireEvent.change(view.getByRole('textbox', { name: 'Search goods' }), { target: { value: '  HAMMER  ' } });
  expect(view.getByText('Small hammer · Workshop')).toBeTruthy();
  expect(view.queryByText('Green apple')).toBeNull();
  fireEvent.click(view.getByRole('button', { name: 'Clear search' }));
  expect(view.getByText('Green apple')).toBeTruthy();
  expect(view.queryByText('Small hammer')).toBeNull();

  fireEvent.click(view.getByRole('button', { name: 'Store room' }));
  expect(view.getByText('No goods in this category.')).toBeTruthy();
});

test('viewers maintain independent filters and unreadable catalogues have no search', () => {
  const view = render(<>
    <div data-testid="first"><TradeCatalog categories={categories} rows={rows} canRead renderRow={(row) => row.name} /></div>
    <div data-testid="second"><TradeCatalog categories={categories} rows={rows} canRead renderRow={(row) => row.name} /></div>
    <div data-testid="unreadable"><TradeCatalog categories={categories} rows={[]} canRead={false} renderRow={() => null} /></div>
  </>);

  const first = within(view.getByTestId('first'));
  const second = within(view.getByTestId('second'));
  fireEvent.change(first.getByRole('textbox', { name: 'Search goods' }), { target: { value: 'unknown' } });
  expect(first.getByText('No goods match your search.')).toBeTruthy();
  expect(second.getByText('Green apple')).toBeTruthy();
  expect(second.getByText('Small hammer')).toBeTruthy();
  expect(within(view.getByTestId('unreadable')).queryByRole('textbox')).toBeNull();
});

const equipmentCategories = [
  { id: 'armor', name: 'Armor' },
  { id: 'weapons', name: 'Weapons' },
  { id: 'banker', name: 'Banker goods', kind: 'custom' },
];

const equipmentRows = [
  { id: 'armor:bracers', category_id: 'armor', name: 'Iron vambraces', subcategory_id: 'bracers', subcategory_name: 'Bracers', subcategory_order: 2 },
  { id: 'armor:helmet', category_id: 'armor', name: 'Sallet', subcategory_id: 'helmets', subcategory_name: 'Helmets', subcategory_order: 1 },
  { id: 'armor:mixed', category_id: 'armor', name: 'Watch kit', subcategory_id: 'mixed', subcategory_name: 'Mixed sets', subcategory_order: 3 },
  { id: 'armor:plain', category_id: 'armor', name: 'Spare padding' },
  { id: 'weapon:staff', category_id: 'weapons', name: 'Oaken quarterstaff', subcategory_id: 'staves', subcategory_name: 'Staves' },
  { id: 'banker:helmet', category_id: 'banker', name: 'Guild helm', subcategory_id: 'helmets', subcategory_name: 'Helmets', subcategory_order: 1 },
];

test('a parent shows every row and nests its nonempty item types in configured order', () => {
  const view = render(<TradeCatalog categories={equipmentCategories} rows={equipmentRows} canRead renderRow={(row) => row.name} />);
  fireEvent.click(view.getByRole('button', { name: 'Armor' }));
  expect(within(view.getByRole('navigation', { name: 'Categories' })).getAllByRole('button').map((button) => button.textContent)).toEqual([
    'All goods', 'Armor', 'Helmets', 'Bracers', 'Mixed sets', 'Weapons', 'Banker goods',
  ]);
  expect(view.getByText('Sallet')).toBeTruthy();
  expect(view.getByText('Iron vambraces')).toBeTruthy();
  expect(view.getByText('Watch kit')).toBeTruthy();
  expect(view.getByText('Spare padding')).toBeTruthy();

  fireEvent.click(view.getByRole('button', { name: 'Mixed sets' }));
  expect(view.getAllByText('Watch kit')).toHaveLength(1);
  expect(view.queryByText('Spare padding')).toBeNull();
  fireEvent.click(view.getByRole('button', { name: 'Helmets' }));
  expect(view.getByText('Sallet')).toBeTruthy();
  expect(view.queryByText('Guild helm')).toBeNull();
  fireEvent.click(view.getByRole('button', { name: 'Banker goods' }));
  fireEvent.click(view.getByRole('button', { name: 'Helmets' }));
  expect(view.getByText('Guild helm')).toBeTruthy();
  expect(view.queryByText('Sallet')).toBeNull();
});

test('search spans parents and clearing restores the selected subcategory', () => {
  const view = render(<TradeCatalog categories={equipmentCategories} rows={equipmentRows} canRead renderRow={(row, breadcrumb) => (
    <span>{row.name}{breadcrumb && ` · ${breadcrumb}`}</span>
  )} />);
  fireEvent.click(view.getByRole('button', { name: 'Armor' }));
  fireEvent.click(view.getByRole('button', { name: 'Helmets' }));
  fireEvent.change(view.getByRole('textbox', { name: 'Search goods' }), { target: { value: 'quarterstaff' } });
  expect(view.getByText('Oaken quarterstaff · Weapons › Staves')).toBeTruthy();
  expect(view.queryByText('Sallet')).toBeNull();
  fireEvent.click(view.getByRole('button', { name: 'Clear search' }));
  expect(view.getByRole('button', { name: 'Helmets' }).getAttribute('aria-pressed')).toBe('true');
  expect(view.getByText('Sallet')).toBeTruthy();
  expect(view.queryByText('Iron vambraces')).toBeNull();
});

test('a vanished subcategory falls back to its parent without leaking unreadable labels', () => {
  const catalog = (rows: typeof equipmentRows, canRead: boolean) => <TradeCatalog categories={equipmentCategories} rows={rows} canRead={canRead} renderRow={(row) => row.name} />;
  const view = render(catalog(equipmentRows, true));
  fireEvent.click(view.getByRole('button', { name: 'Armor' }));
  fireEvent.click(view.getByRole('button', { name: 'Helmets' }));
  view.rerender(catalog(equipmentRows.filter((row) => row.id !== 'armor:helmet'), true));
  expect(view.queryByRole('button', { name: 'Helmets' })).toBeNull();
  expect(view.getByRole('button', { name: 'Armor' }).getAttribute('aria-pressed')).toBe('true');
  expect(view.getByText('Iron vambraces')).toBeTruthy();

  view.rerender(catalog(equipmentRows, false));
  expect(view.queryByRole('button', { name: 'Helmets' })).toBeNull();
  expect(view.queryByRole('button', { name: 'Bracers' })).toBeNull();
  expect(view.queryByRole('textbox', { name: 'Search goods' })).toBeNull();
});
