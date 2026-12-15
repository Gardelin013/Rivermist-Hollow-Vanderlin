// RMH: reader of a sheet, a scroll, a manuscript or a book. Pages are drawn
// by BookPage at the size they were written in. Manuscripts and books read
// alike: a title page, then spreads of two pages turned with buttons or the
// arrow keys; the page number opens the contents, which jump to any page.
// The long text of an older book is split into pages here (paginate.ts).
import './locale';
import '../../styles/interfaces/RmhScribeStand.scss';
import '../../styles/interfaces/RmhBook.scss';
import { useEffect, useMemo, useRef, useState } from 'react';
import { Box, Button } from 'tgui-core/components';
import { resolveAsset } from '../../assets';
import { useBackend } from '../../backend';
import { Window } from '../../layouts';
import { RmhLocaleProvider, useRmhText } from '../RmhScribeStand/locale';
import { BookPage, loadPageFaces, PAGE_SIZES, pageKind } from './BookPage';
import { paginate } from './paginate';
import { sanitizePage } from './sanitizePage';
import { SPREAD_IMAGE, SPREAD_PAGES, SPREAD_SPRITE, spreadPx } from './spread';

type Page = {
  html: string;
  kind: string;
  /** The reader holds a pen and may open this page in the writer. */
  writable: boolean;
};

type Data = {
  language?: string;
  book: boolean;
  title: string;
  author: string | null;
  category: string | null;
  pages: Page[];
  /** Long text of a book without pages of its own, or null. */
  legacy_html: string | null;
};

/** Room around the pages: window padding, header and footer. */
const FRAME_WIDTH = 64;
/** Title bar and padding around a lone page. */
const FRAME_HEIGHT = 64;
/** The row under a page with the pen button. */
const FOOTER_HEIGHT = 36;
/** Page numbers and the turning buttons under a spread. */
const NAV_HEIGHT = 80;
/** The open book behind a spread, drawn at its pixel scale. */
const SPREAD_WIDTH = spreadPx(SPREAD_SPRITE.width);
const SPREAD_HEIGHT = spreadPx(SPREAD_SPRITE.height);
/** Tallest window for a scroll; the scroll page scrolls inside it. */
const SCROLL_WINDOW_HEIGHT = 900;

export function RmhBook() {
  const { data } = useBackend<Data>();
  const sheet = PAGE_SIZES.sheet;
  let width = sheet.width + FRAME_WIDTH;
  const single = data.pages[0];
  let height =
    sheet.height + FRAME_HEIGHT + (single?.writable ? FOOTER_HEIGHT : 0);
  // Only a scroll is taller than its window; a sheet or a book fits whole.
  const isScroll = !data.book && !!single && pageKind(single.kind) === 'scroll';
  if (data.book) {
    width = SPREAD_WIDTH + FRAME_WIDTH;
    height = SPREAD_HEIGHT + FRAME_HEIGHT + NAV_HEIGHT;
  } else if (isScroll) {
    height = SCROLL_WINDOW_HEIGHT;
  }
  return (
    <RmhLocaleProvider language={data.language}>
      <Window
        width={width}
        height={height}
        theme="rmh-lawbook"
        title={data.title}
        centered
      >
        <Window.Content scrollable={isScroll}>
          {data.book ? <Book /> : <Single />}
        </Window.Content>
      </Window>
    </RmhLocaleProvider>
  );
}

/** One sheet or scroll. */
function Single() {
  const { act, data } = useBackend<Data>();
  const t = useRmhText();
  const page = data.pages[0];
  if (!page) {
    return null;
  }
  return (
    <Box className="RmhBook RmhBook--single">
      <BookPage html={page.html} kind={pageKind(page.kind)} scrollOnOverflow />
      {!!page.writable && (
        <Box className="RmhBook__footer">
          <Button icon="feather" onClick={() => act('write', { page: 1 })}>
            {t('Писать на странице')}
          </Button>
        </Box>
      )}
    </Box>
  );
}

/** Text of the first heading of a page, or its first words. */
function pageLabel(html: string): string {
  if (!html) {
    return '';
  }
  const doc = new DOMParser().parseFromString(html, 'text/html');
  const heading = doc.querySelector('h1, h2, h3, h4, h5');
  const text = (heading?.textContent || doc.body.textContent || '')
    .replace(/\s+/g, ' ')
    .trim();
  return text.length > 48 ? `${text.slice(0, 47)}…` : text;
}

/** One leaf of the open book: the title page or a numbered page. */
type Leaf =
  | { title: true }
  | { title?: false; number: number; html: string; writable: boolean };

/** Pause after the last face load before the text is laid out again. */
const RELAYOUT_DELAY = 150;

/** The pages of a long text, laid out once the page faces have loaded, and
 * again if a face arrives later and the layout changes. */
function useLegacyPages(html: string | null): string[] | null {
  const [pages, setPages] = useState<string[] | null>(null);
  const clean = useMemo(
    () => (html === null ? null : sanitizePage(html)),
    [html],
  );
  useEffect(() => {
    if (clean === null) {
      setPages(null);
      return;
    }
    let alive = true;
    let laidOut: string[] | null = null;
    let timer: ReturnType<typeof setTimeout> | null = null;
    const layOut = () => {
      timer = null;
      if (!alive) {
        return;
      }
      const next = paginate(clean);
      if (
        laidOut &&
        laidOut.length === next.length &&
        laidOut.every((page, index) => page === next[index])
      ) {
        return;
      }
      laidOut = next;
      setPages(next);
    };
    const later = () => {
      if (laidOut === null) {
        return; // The first layout waits for loadPageFaces.
      }
      if (timer !== null) {
        clearTimeout(timer);
      }
      timer = setTimeout(layOut, RELAYOUT_DELAY);
    };
    setPages(null);
    loadPageFaces().then(layOut);
    const fonts = (document as Document & { fonts?: FontFaceSet }).fonts;
    fonts?.addEventListener?.('loadingdone', later);
    return () => {
      alive = false;
      if (timer !== null) {
        clearTimeout(timer);
      }
      fonts?.removeEventListener?.('loadingdone', later);
    };
  }, [clean]);
  return pages;
}

/** A manuscript or a book: a title page, spreads of two pages, contents. */
function Book() {
  const { act, data } = useBackend<Data>();
  const t = useRmhText();
  const legacy = useLegacyPages(data.legacy_html);
  const [spread, setSpread] = useState(0);
  const [contents, setContents] = useState(false);
  const pageInput = useRef<HTMLInputElement>(null);

  const pages: Page[] = useMemo(
    () =>
      data.legacy_html === null
        ? data.pages
        : (legacy || []).map((html) => ({
            html,
            kind: 'sheet',
            writable: false,
          })),
    [data.pages, data.legacy_html, legacy],
  );
  const hasTitle = !!(data.author || data.category);
  const leaves: Leaf[] = useMemo(() => {
    const list: Leaf[] = hasTitle ? [{ title: true }] : [];
    pages.forEach((page, index) => {
      list.push({
        number: index + 1,
        html: page.html,
        writable: !!page.writable,
      });
    });
    return list;
  }, [pages, hasTitle]);
  const labels = useMemo(
    () => pages.map((page) => pageLabel(page.html)),
    [pages],
  );
  const spreads = Math.max(1, Math.ceil(leaves.length / 2));
  const current = Math.min(spread, spreads - 1);
  const offset = hasTitle ? 1 : 0;

  const turn = (to: number) => {
    const next = Math.max(0, Math.min(spreads - 1, to));
    if (next !== current) {
      act('turn'); // The page rustles for those around.
    }
    setSpread(next);
    setContents(false);
  };

  /** Opens the spread with page `number`, counted from 1. */
  const goTo = (number: number) => {
    if (Number.isFinite(number) && number >= 1 && number <= pages.length) {
      turn(Math.floor((number - 1 + offset) / 2));
    }
  };

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.target instanceof HTMLInputElement && event.key !== 'Escape') {
        return; // The page number field takes its own keys.
      }
      if (event.key === 'ArrowLeft') {
        turn(current - 1);
      } else if (event.key === 'ArrowRight') {
        turn(current + 1);
      } else if (event.key === 'Escape') {
        setContents(false);
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [current, spreads]);

  if (data.legacy_html !== null && !legacy) {
    return (
      <Box className="RmhBook">
        <Box className="RmhBook__wait">{t('Раскладываю страницы…')}</Box>
      </Box>
    );
  }

  const shown = leaves.slice(current * 2, current * 2 + 2);
  const numbers = shown.flatMap((leaf) => (leaf.title ? [] : [leaf.number]));
  let where = t('Титульный лист');
  if (numbers.length > 1) {
    where = t('Стр. {0} из {1}', `${numbers[0]}–${numbers[1]}`, pages.length);
  } else if (numbers.length) {
    where = t('Стр. {0} из {1}', numbers[0], pages.length);
  }

  return (
    <Box className="RmhBook">
      <Box
        className="RmhBook__spread"
        style={{
          width: `${SPREAD_WIDTH}px`,
          height: `${SPREAD_HEIGHT}px`,
          backgroundImage: `url(${resolveAsset(SPREAD_IMAGE)})`,
        }}
      >
        {shown.map((leaf, side) => {
          const place = {
            left: `${spreadPx(SPREAD_PAGES[side].x)}px`,
            top: `${spreadPx(SPREAD_PAGES[side].y)}px`,
          };
          return leaf.title ? (
            <Box key="title" className="RmhBook__page" style={place}>
              <Box
                className="RmhPage RmhPage--sheet RmhPage--onSpread RmhBook__titlePage"
                style={{
                  width: `${PAGE_SIZES.sheet.width}px`,
                  height: `${PAGE_SIZES.sheet.height}px`,
                }}
              >
                <Box className="RmhBook__bookTitle">{data.title}</Box>
                {data.author && (
                  <Box className="RmhBook__bookAuthor">{data.author}</Box>
                )}
                {data.category && (
                  <Box className="RmhBook__bookCategory">{data.category}</Box>
                )}
              </Box>
            </Box>
          ) : (
            <Box key={leaf.number} className="RmhBook__page" style={place}>
              <BookPage
                html={leaf.html}
                kind="sheet"
                className="RmhPage--onSpread"
                scrollOnOverflow
              />
            </Box>
          );
        })}
        {contents && (
          <Box className="RmhBook__contents">
            <Box className="RmhBook__contentsTitle">{t('Оглавление')}</Box>
            <Box className="RmhBook__goto">
              <label>
                {t('Перейти к странице')}{' '}
                <input
                  ref={pageInput}
                  type="number"
                  min={1}
                  max={pages.length}
                  autoFocus
                  onKeyDown={(event) => {
                    if (event.key === 'Enter') {
                      goTo(Number(pageInput.current?.value));
                    }
                  }}
                />
              </label>
              <Button
                icon="arrow-right"
                onClick={() => goTo(Number(pageInput.current?.value))}
              >
                {t('Перейти')}
              </Button>
            </Box>
            {pages.map((page, index) => {
              const target = Math.floor((index + offset) / 2);
              return (
                <button
                  type="button"
                  key={index}
                  className={
                    target === current
                      ? 'RmhBook__entry RmhBook__entry--current'
                      : 'RmhBook__entry'
                  }
                  onClick={() => turn(target)}
                >
                  <span className="RmhBook__entryNumber">{index + 1}</span>
                  <span className="RmhBook__entryLabel">
                    {labels[index] || t('пустая страница')}
                  </span>
                </button>
              );
            })}
          </Box>
        )}
      </Box>
      <Box
        className="RmhBook__pageFooters"
        style={{ width: `${SPREAD_WIDTH}px` }}
      >
        {shown.map((leaf, side) =>
          leaf.title ? null : (
            <Box
              key={leaf.number}
              className="RmhBook__pageFooter"
              style={{
                left: `${spreadPx(SPREAD_PAGES[side].x)}px`,
                width: `${PAGE_SIZES.sheet.width}px`,
              }}
            >
              <span>{leaf.number}</span>
              {!!leaf.writable && (
                <Button
                  compact
                  icon="feather"
                  onClick={() => act('write', { page: leaf.number })}
                >
                  {t('Писать на странице')}
                </Button>
              )}
            </Box>
          ),
        )}
      </Box>
      <Box className="RmhBook__nav">
        <Button
          icon="chevron-left"
          disabled={current <= 0}
          onClick={() => turn(current - 1)}
        >
          {t('Назад')}
        </Button>
        <Button
          className="RmhBook__number"
          selected={contents}
          disabled={!pages.length}
          tooltip={t('Оглавление')}
          onClick={() => setContents(!contents)}
        >
          {where}
        </Button>
        <Button
          iconPosition="right"
          icon="chevron-right"
          disabled={current >= spreads - 1}
          onClick={() => turn(current + 1)}
        >
          {t('Вперёд')}
        </Button>
      </Box>
    </Box>
  );
}
