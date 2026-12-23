import { afterEach, expect, test } from 'bun:test';
import { cleanup, render } from '@testing-library/react';

import { gameDataAtom, store } from '../events/store';
import { SilverfaceMerchant } from './SilverfaceMerchant';

const settings = {
  clerk_name: 'Albrecht Winter',
  duty_state: 'counter',
  line: '',
  cash: 0,
  can_read: true,
  is_proprietor: false,
  window_mode: 'manage',
  tariff_rate_pct: 10,
  markup_pct: 50,
  sell_imports: true,
  management: { has_custom_rest: false, shop_area_name: 'Guild', schedule_mode: 'always' },
};

afterEach(() => {
  cleanup();
  store.set(gameDataAtom, {});
});

test('officials see the shift orders but not the money of the Merchant', () => {
  store.set(gameDataAtom, settings);
  const view = render(<SilverfaceMerchant />);
  expect(view.getByRole('button', { name: 'Sleep in quarters' })).toBeTruthy();
  expect(view.queryByRole('button', { name: 'Collect Shift Earnings' })).toBeNull();
});
