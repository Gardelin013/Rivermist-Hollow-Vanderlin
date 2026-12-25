import type { CSSProperties, ReactNode } from 'react';

export type UiLang = 'en' | 'ru';
export type GuildAct = (action: string, params?: Record<string, unknown>) => void;

export const t = (lang: UiLang, en: string, ru: string) => (lang === 'ru' ? ru : en);

// Parchment theme tokens
export const SERIF = '"Lora", Georgia, serif';
export const FONT_SMALL = 'var(--p-font-small)';
export const FONT_BODY = 'var(--p-font-body)';
export const FONT_LEAD = 'var(--p-font-lead)';
export const INK = 'var(--p-ink)';
export const INK_SOFT = 'var(--p-ink-soft)';
export const INK_FAINT = 'var(--p-ink-faint)';
export const PARCHMENT_SHADOW = 'var(--p-bg-shadow)';
export const SEAL_RED = 'var(--p-seal-red)';
export const SEAL_GREEN = 'var(--p-seal-green)';
export const SEAL_AMBER = 'var(--p-seal-amber)';
export const BUTTON_BG = 'var(--p-button-bg)';
export const TITLE = 'var(--p-title)';
export const TITLE_FONT = 'var(--p-title-font)';
export const CARD_BG = 'var(--p-card-bg)';
export const CARD_SHADOW = 'var(--p-card-shadow)';
export const TAB_ACTIVE_BG = 'var(--p-tab-active-bg)';

export const pageStyle: CSSProperties = {
  display: 'flex',
  flexDirection: 'column',
  height: '100%',
  padding: '12px 22px 14px 22px',
  fontFamily: SERIF,
  color: INK,
  fontSize: FONT_BODY,
  lineHeight: 1.45,
  boxSizing: 'border-box',
};

export const titleStyle: CSSProperties = {
  textAlign: 'center',
  fontSize: '20px',
  fontWeight: 'bold',
  fontFamily: TITLE_FONT,
  color: TITLE,
  margin: '0 0 2px 0',
};

export const rulerStyle: CSSProperties = {
  height: '1px',
  background: `linear-gradient(90deg, transparent 0%, ${INK_FAINT} 18%, ${INK_FAINT} 82%, transparent 100%)`,
  border: 'none',
  margin: '5px 0 8px 0',
  flexShrink: 0,
};

export const cardStyle: CSSProperties = {
  background: CARD_BG,
  border: `1px solid ${INK_FAINT}`,
  borderRadius: '2px',
  padding: '10px 14px',
  marginBottom: '10px',
  boxShadow: `1px 1px 4px ${CARD_SHADOW}`,
};

export const headingStyle: CSSProperties = {
  fontFamily: TITLE_FONT,
  color: TITLE,
  fontSize: '15px',
  fontWeight: 'bold',
  margin: '0 0 8px 0',
  borderBottom: `1px solid ${INK_FAINT}`,
  paddingBottom: '3px',
};

export const rowStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  gap: '8px',
  padding: '5px 0',
  borderBottom: `1px dashed ${PARCHMENT_SHADOW}`,
};

/** Small italic remarks under or between rows. */
export const noteStyle: CSSProperties = {
  color: INK_SOFT,
  fontStyle: 'italic',
  fontSize: FONT_SMALL,
};

export const tabStyle = (active: boolean): CSSProperties => ({
  fontFamily: SERIF,
  fontSize: FONT_BODY,
  padding: '3px 10px',
  color: active ? INK : INK_SOFT,
  background: active ? TAB_ACTIVE_BG : 'transparent',
  border: `1px solid ${active ? INK_SOFT : INK_FAINT}`,
  borderRadius: '2px',
  cursor: 'pointer',
  fontWeight: active ? 'bold' : 'normal',
  whiteSpace: 'nowrap',
});

export const badgeStyle = (color: string): CSSProperties => ({
  display: 'inline-block',
  fontSize: FONT_SMALL,
  color,
  border: `1px solid ${color}`,
  borderRadius: '2px',
  padding: '0 6px',
  lineHeight: 1.4,
  whiteSpace: 'nowrap',
});

export const inkButtonStyle = (opts: { color?: string; disabled?: boolean } = {}): CSSProperties => {
  const color = opts.color || INK;
  return {
    fontFamily: SERIF,
    fontSize: FONT_BODY,
    fontWeight: 'bold',
    padding: '4px 12px',
    color,
    background: opts.disabled ? 'transparent' : BUTTON_BG,
    border: opts.disabled ? `1px dashed ${INK_FAINT}` : `1px solid ${color}`,
    borderRadius: '2px',
    cursor: opts.disabled ? 'default' : 'pointer',
    opacity: opts.disabled ? 0.6 : 1,
    whiteSpace: 'nowrap',
  };
};

export const InkButton = (props: {
  children: ReactNode;
  color?: string;
  disabled?: boolean;
  onClick: () => void;
  style?: CSSProperties;
}) => (
  <button
    type="button"
    style={{ ...inkButtonStyle(props), ...props.style }}
    disabled={props.disabled}
    onClick={props.onClick}
  >
    {props.children}
  </button>
);

/** A sum of money, such as "350 amna". */
export const Amna = (props: { lang: UiLang; amount: number | null; color?: string; large?: boolean }) => (
  <b style={{ color: props.color, fontSize: props.large ? FONT_LEAD : undefined }}>
    {props.amount} {t(props.lang, 'amna', 'амнов')}
  </b>
);
