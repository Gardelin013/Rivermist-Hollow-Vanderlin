import { afterEach, expect, test } from 'bun:test';
import { cleanup, fireEvent, render } from '@testing-library/react';

import { gameDataAtom, store } from '../events/store';
import { Goldface } from './Goldface';
import { TradeWarehouse } from './TradeWarehouse';

const warehouse = {
  id: 'warehouse-test',
  connected: true,
  node_count: 1,
  categories: [],
  unlisted: [],
  listings: [],
  profit: 42,
};

function expectSelected(button: HTMLElement, selected: boolean) {
  expect(button.getAttribute('aria-pressed')).toBe(String(selected));
  expect(button.style.boxShadow.includes('var(--p-seal-amber)')).toBe(selected);
}

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, {});
});

test('Goldface highlights the open section and the warehouse has no preview action', () => {
  store.set(gameDataAtom, {
    motto: 'GOLDFACE',
    budget: 20,
    can_read: true,
    can_manage_warehouse: true,
    warehouse,
    categories: [],
    rows: [],
  });
  const view = render(<Goldface />);
  const importTab = view.getByRole('button', { name: 'Import' });
  const warehouseTab = view.getByRole('button', { name: 'Warehouse' });
  expectSelected(importTab, true);
  expectSelected(warehouseTab, false);

  fireEvent.click(warehouseTab);
  expectSelected(importTab, false);
  expectSelected(warehouseTab, true);
  expect(view.getByRole('button', { name: 'Collect' })).toBeTruthy();
  expect(view.queryByRole('button', { name: 'Preview SILVERFACE' })).toBeNull();

  fireEvent.click(importTab);
  expectSelected(importTab, true);
  expectSelected(warehouseTab, false);
  expect(view.queryByRole('button', { name: 'Collect' })).toBeNull();
});

test('Nervmaster highlights the current tab as the city and warehouse panes switch', () => {
  store.set(gameDataAtom, { can_read: true, can_manage_city: true, warehouse, treasury: 100 });
  const view = render(<TradeWarehouse />);
  const cityTab = view.getByRole('button', { name: 'City stock' });
  const importsTab = view.getByRole('button', { name: 'Imports & Bounties' });
  const warehouseTab = view.getByRole('button', { name: 'Banker warehouse' });
  expectSelected(cityTab, true);
  expectSelected(importsTab, false);
  expectSelected(warehouseTab, false);

  fireEvent.click(importsTab);
  expectSelected(cityTab, false);
  expectSelected(importsTab, true);
  expect(view.getByRole('heading', { name: 'Special imports' })).toBeTruthy();

  fireEvent.click(warehouseTab);
  expectSelected(importsTab, false);
  expectSelected(warehouseTab, true);
  expect(view.getByText('Storage nodes: 1')).toBeTruthy();
});
