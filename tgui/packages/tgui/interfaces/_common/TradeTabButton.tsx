import type { CSSProperties, ReactNode } from 'react';

import { tradeButtonStyle } from './TradeCatalog';

const selectedTabStyle: CSSProperties = {
  ...tradeButtonStyle,
  background: 'var(--p-bg-deep)',
  border: '1px solid var(--p-ink-soft)',
  boxShadow: 'inset 0 -2px 0 var(--p-seal-amber)',
};

export function TradeTabButton({ selected, onSelect, children }: {
  selected: boolean;
  onSelect: () => void;
  children: ReactNode;
}) {
  return (
    <button
      type="button"
      aria-pressed={selected}
      style={selected ? selectedTabStyle : tradeButtonStyle}
      onClick={onSelect}
    >
      {children}
    </button>
  );
}
