import { useEffect, useId, useRef, useState } from 'react';
import { Floating, Icon } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../../backend';
import type { ExamineItem } from '../ExaminePanelData';
import { obscuredTradeText } from './tradeText';
import { WeaponDamageAndIntents, WeaponProperties } from './WeaponTooltipDetails';

type ArmorRating = {
  label: string;
  value: number;
  max: number;
  group: 'Absorption' | 'Block' | 'Resist';
};

export type TradeItemTooltip = Partial<Omit<ExamineItem, 'name' | 'price'>> & {
  name: string;
  qty?: number;
  isWeapon?: BooleanLike;
  armor?: ArmorRating[];
  coverage?: string[];
};

export type TradeTooltipFields = {
  tooltip?: TradeItemTooltip;
  tooltip_items?: TradeItemTooltip[];
  tooltip_random?: BooleanLike;
};

const qualityLabels: Record<number, string> = {
  4: 'Fine',
  5: 'Flawless',
  6: 'Masterwork',
};

const armorGroups: ArmorRating['group'][] = ['Absorption', 'Block', 'Resist'];

// Match armor_tier_color() and colorgrade_rating_html() in the in-game examine.
const armorTierColors = ['#808080', '#c0a739', '#e3e63c', '#1a9c00', '#339dff', '#c757af'];

function ArmorRatings({ armor }: { armor: ArmorRating[] }) {
  return (
    <dl className="TradeTooltip__armor">
      {armorGroups.map((group) => {
        const ratings = armor.filter((rating) => rating.group === group);
        if (!ratings.length) {
          return null;
        }
        return (
          <div key={group}>
            <dt>{group}</dt>
            <dd>
              {ratings.map((rating) => {
                const filled = Math.max(0, Math.min(rating.max, rating.value));
                const label = `${rating.label} ${group.toLowerCase()}: tier ${rating.value} of ${rating.max}`;
                return (
                  <span key={rating.label} className="TradeTooltip__rating" title={label} style={{ color: armorTierColors[rating.value] ?? '#ff00ff' }}>
                    {rating.label}{' '}
                    <span role="img" aria-label={label}>
                      {'●'.repeat(filled)}<span className="TradeTooltip__emptyPips">{'○'.repeat(rating.max - filled)}</span>
                    </span>
                  </span>
                );
              })}
            </dd>
          </div>
        );
      })}
    </dl>
  );
}

function ItemDetails({ item, unitPrice }: { item: TradeItemTooltip; unitPrice?: number }) {
  const subtitle = qualityLabels[item.quality ?? -1];
  const isWeapon = !!item.isWeapon;
  const hasWeight = typeof item.weight === 'number' && item.weight > 0;
  const hasPrice = unitPrice != null && unitPrice > 0;
  const sprite = item.icon && <img className="TradeTooltip__icon" alt="" src={item.icon} />;
  const properties = [item.armorClassLabel, item.weaponCategory, ...(item.tags ?? [])].filter(Boolean);

  return (
    <div className={isWeapon ? 'TradeTooltip__item TradeTooltip__item--weapon' : 'TradeTooltip__item'}>
      {isWeapon && sprite}
      <div className="TradeTooltip__heading">
        <div>
          <div className="TradeTooltip__name">
            {item.name}
            {!!item.qty && item.qty > 1 && ` × ${item.qty}`}
          </div>
          {!!subtitle && <div className="TradeTooltip__subtitle">{subtitle}</div>}
        </div>
        {!isWeapon && sprite}
      </div>
      {isWeapon && <WeaponDamageAndIntents weaponDamage={item.weaponDamage} intents={item.intents} />}
      {!!item.desc && (
        <div className="TradeTooltip__description"><Icon name="scroll" mr={0.5} />{item.desc}</div>
      )}
      {!isWeapon && !!item.weaponDamage && <div className="TradeTooltip__damage">{item.weaponDamage.force} Damage</div>}
      {!isWeapon && !!item.intents?.length && (
        <div className="TradeTooltip__meta">
          <Icon name="award" mr={0.5} />
          {item.intents.map((intent) => intent.name.toUpperCase()).join(' · ')}
        </div>
      )}
      {isWeapon && (!!item.weaponCategory || !!item.tags?.length) && (
        <div className="TradeTooltip__properties">
          <WeaponProperties weaponCategory={item.weaponCategory} tags={item.tags} />
        </div>
      )}
      {!isWeapon && !!properties.length && (
        <div className="TradeTooltip__meta"><Icon name="shield-halved" mr={0.5} />{properties.join(' · ')}</div>
      )}
      {!!item.armor?.length && <ArmorRatings armor={item.armor} />}
      {!!item.coverage?.length && (
        <div className="TradeTooltip__meta">
          <Icon name="person" mr={0.5} />
          Covers {item.coverage.join(', ')}
        </div>
      )}
      {!!item.specialAttack && (
        <div className="TradeTooltip__special">
          <Icon name="burst" mr={0.5} />
          {item.specialAttack.name} · {item.specialAttack.desc}
        </div>
      )}
      {isWeapon ? (
        (hasWeight || hasPrice) && (
          <div className="TradeTooltip__footer TradeTooltip__footer--weapon">
            {hasWeight && (
              <span role="img" aria-label={`Weight ${item.weight}`}>
                <Icon name="weight-hanging" mr={0.5} />
                {item.weight}
              </span>
            )}
            {hasPrice && (
              <span>
                <Icon name="coins" mr={0.5} />
                {unitPrice} amna
              </span>
            )}
          </div>
        )
      ) : hasWeight && (
        <div className="TradeTooltip__footer"><Icon name="weight-hanging" mr={0.5} />Weight {item.weight}</div>
      )}
    </div>
  );
}

function ItemDetailsTrigger({ name, details, random, unitPrice, importId }: {
  name: string;
  details?: TradeItemTooltip[];
  random: boolean;
  unitPrice?: number;
  importId?: string;
}) {
  const id = useId();
  const [open, setOpen] = useState(false);
  const hasWeapons = details?.some((item) => item.isWeapon);
  const singleItem = details?.length === 1 && (details[0].qty ?? 1) === 1 && !random;
  const focused = useRef(false);
  const closeTimer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);

  const show = () => {
    clearTimeout(closeTimer.current);
    setOpen(true);
  };

  const leave = () => {
    if (!focused.current) {
      if (!details) {
        setOpen(false);
        return;
      }
      clearTimeout(closeTimer.current);
      // Give the pointer time to cross the gap into a scrollable tooltip.
      closeTimer.current = setTimeout(() => setOpen(false), 120);
    }
  };

  useEffect(() => () => clearTimeout(closeTimer.current), []);

  useEffect(() => {
    if (!open) {
      return;
    }
    const dismiss = (event: Event) => {
      if (event instanceof KeyboardEvent && event.key !== 'Escape') {
        return;
      }
      if (event.type === 'scroll' && event.target instanceof Node && document.getElementById(id)?.contains(event.target)) {
        return;
      }
      if (event instanceof KeyboardEvent) {
        event.stopPropagation();
      }
      clearTimeout(closeTimer.current);
      setOpen(false);
    };
    window.addEventListener('keydown', dismiss, true);
    window.addEventListener('scroll', dismiss, true);
    return () => {
      window.removeEventListener('keydown', dismiss, true);
      window.removeEventListener('scroll', dismiss, true);
    };
  }, [open, id]);

  return (
    <Floating
      handleOpen={open && !!details?.length}
      placement="right-start"
      contentClasses="TradeTooltip__floating"
      content={open && !!details?.length && (
        <div
          id={id}
          role="tooltip"
          className={hasWeapons ? 'TradeTooltip TradeTooltip--weapons' : 'TradeTooltip'}
          onPointerEnter={show}
          onPointerLeave={leave}
        >
          {details.length > 1 && (
            <div className="TradeTooltip__pack">
              {random ? 'One of the following items' : 'Pack contents'}
            </div>
          )}
          {details.map((item, index) => <ItemDetails key={`${item.name}:${index}`} item={item} unitPrice={singleItem ? unitPrice : undefined} />)}
        </div>
      )}
    >
      <button
        type="button"
        className="TradeTooltip__trigger"
        aria-describedby={open && details?.length ? id : undefined}
        onPointerEnter={show}
        onPointerLeave={leave}
        onFocus={() => {
          focused.current = true;
          show();
        }}
        onBlur={() => {
          focused.current = false;
          clearTimeout(closeTimer.current);
          setOpen(false);
        }}
        onClick={(event) => {
          event.stopPropagation();
          show();
        }}
      >
        {name}
        {open && !details && importId && <RequestPreview rowId={importId} />}
      </button>
    </Floating>
  );
}

// Scrolling across several names should not send an action for each one.
function RequestPreview({ rowId }: { rowId: string }) {
  const { act } = useBackend();
  useEffect(() => {
    const timer = setTimeout(() => act('import_preview', { row_id: rowId }), 150);
    return () => clearTimeout(timer);
  }, [act, rowId]);
  return null;
}

type ImportPreview = { id: string; items: TradeItemTooltip[] };

function ImportItemName({ name, rowId, unitPrice }: {
  name: string;
  rowId: string;
  unitPrice?: number;
}) {
  const { data } = useBackend<{ import_preview?: ImportPreview }>();
  // Partial replies arrive independently of the catalog. Keep each reply on its own row.
  const preview = data.import_preview;
  const [items, setItems] = useState<TradeItemTooltip[]>();
  useEffect(() => {
    if (preview?.id === rowId) {
      setItems(preview.items);
    }
  }, [preview, rowId]);
  return (
    <ItemDetailsTrigger
      name={name}
      details={items}
      importId={rowId}
      random={false}
      unitPrice={unitPrice}
    />
  );
}

export function TradeItemName({ name, canRead, tooltip, tooltip_items, tooltip_random, unitPrice, importId }: TradeTooltipFields & {
  name: string;
  canRead: boolean;
  unitPrice?: number;
  importId?: string;
}) {
  if (!canRead) {
    return <strong>{obscuredTradeText(name)}</strong>;
  }
  const details = tooltip_items?.length ? tooltip_items : tooltip && [tooltip];
  if (!details?.length) {
    if (importId) {
      return <ImportItemName key={importId} name={name} rowId={importId} unitPrice={unitPrice} />;
    }
    return <strong>{name}</strong>;
  }
  return (
    <ItemDetailsTrigger
      name={name}
      details={details}
      random={!!tooltip_random}
      unitPrice={unitPrice}
    />
  );
}
