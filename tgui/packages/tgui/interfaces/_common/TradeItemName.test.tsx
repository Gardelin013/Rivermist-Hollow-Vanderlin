import { afterEach, expect, test } from 'bun:test';
import { cleanup, fireEvent, render, waitFor, within } from '@testing-library/react';

import { TradeItemName } from './TradeItemName';
import type { TradeItemTooltip } from './TradeItemName';

const armor: TradeItemTooltip = {
  name: 'Iron vest',
  desc: 'A riveted vest.',
  armor: [{ label: 'Blunt', value: 3, max: 5, group: 'Absorption' }],
  coverage: ['chest', 'groin'],
};

afterEach(cleanup);

test('focus reveals the armor card and Escape dismisses it', async () => {
  const view = render(<TradeItemName name="Iron vest" tooltip={armor} canRead />);
  const trigger = view.getByRole('button', { name: 'Iron vest' });
  fireEvent.focus(trigger);
  const tooltip = await view.findByRole('tooltip');
  expect(trigger.getAttribute('aria-describedby')).toBe(tooltip.id);
  expect(tooltip.textContent).toContain('A riveted vest.');
  expect(within(tooltip).getByRole('img', { name: 'Blunt absorption: tier 3 of 5' }).textContent).toBe('●●●○○');
  expect(tooltip.textContent).toContain('Covers chest, groin');

  fireEvent.keyDown(trigger, { key: 'Escape' });
  await waitFor(() => expect(view.queryByRole('tooltip')).toBeNull());
});

test('unreadable goods and goods without details have no tooltip trigger', () => {
  const view = render(<>
    <TradeItemName name="Iron vest" tooltip={armor} canRead={false} />
    <TradeItemName name="Wooden stick" canRead />
  </>);
  expect(view.queryByText('Iron vest')).toBeNull();
  expect(view.getByText('Wooden stick')).toBeTruthy();
  expect(view.queryByRole('button')).toBeNull();
  expect(view.queryByRole('tooltip')).toBeNull();
});

test('hover identifies random items and carries no purchase action', async () => {
  const view = render(<TradeItemName
    name="Instruments"
    canRead
    tooltip_random
    tooltip_items={[{ name: 'Flute' }, { name: 'Lute' }]}
  />);
  fireEvent.pointerOver(view.getByRole('button', { name: 'Instruments' }));
  const tooltip = await view.findByRole('tooltip');
  expect(tooltip.textContent).toContain('One of the following items');
  expect(tooltip.textContent).toContain('Flute');
  expect(tooltip.textContent).toContain('Lute');
  expect(within(tooltip).queryByRole('button')).toBeNull();
});

test('a weapon tooltip shows damage, proficiency and description in examine order', async () => {
  const view = render(<TradeItemName name="Steel Dadao" canRead unitPrice={30} tooltip={{
    name: 'Steel Dadao',
    isWeapon: true,
    desc: 'A heavy eastern blade.',
    weaponDamage: { force: 21 },
    weaponCategory: 'Sabre',
    intents: [{ name: 'cut', grip: 'normal' }, { name: 'chop', grip: 'gripped' }],
    tags: ['Versatile'],
    weight: 1.2,
  }} />);
  fireEvent.focus(view.getByRole('button', { name: 'Steel Dadao' }));
  const tooltip = await view.findByRole('tooltip');
  expect(tooltip.textContent).toMatch(/21 Damage.*Proficiency.*CUT.*CHOP.*A heavy eastern blade.*Sabre.*Versatile.*30 amna/);
  const blade = within(tooltip);
  expect(blade.getByText('CUT').style.color).not.toBe(blade.getByText('CHOP').style.color);
  expect(blade.getByLabelText('Weight 1.2')).toBeTruthy();
});
