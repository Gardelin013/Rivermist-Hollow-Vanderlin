// RMH: one book page of fixed size. The writer and every reader render pages
// through this component, so text that was measured to fit while writing fits
// again when it is read.
import {
  type CSSProperties,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
} from 'react';
import { resolveAsset } from '../../assets';
import { sanitizePage } from './sanitizePage';

export type PageKind = 'sheet' | 'scroll';

/** Parchment drawn under each kind of page (book_assets.dm). */
const PAGE_IMAGES: Record<PageKind, string> = {
  sheet: 'rmh_page_sheet.webp',
  scroll: 'rmh_page_scroll.webp',
};

/** Outer page size in px. The parchment pictures (rmh_page_*.webp) are drawn
 * at exactly these sizes: redraw them when a size changes. */
export const PAGE_SIZES: Record<PageKind, { width: number; height: number }> = {
  sheet: { width: 312, height: 486 },
  scroll: { width: 380, height: 1300 },
};

/** Text a page may hold, in heights of the page: past the first height the
 * text scrolls inside the page. */
const PAGE_CAPACITY: Record<PageKind, number> = {
  sheet: 2,
  scroll: 1,
};

/** Text size and leading of a page; fixed so that measuring is stable. */
export const PAGE_FONT_SIZE = 16;
export const PAGE_LINE_HEIGHT = 1.4;
/** Free space kept at the end of the text room: half a line. */
export const PAGE_SAFETY = (PAGE_FONT_SIZE * PAGE_LINE_HEIGHT) / 2;

/** Faces a page can be drawn in (interface/fonts/fonts.css): the page's own,
 * the faces of pen markup (.rmh-font-* in RmhBook.scss) and signatures. */
const PAGE_FACES = [
  'Pterra',
  'ALOT Gutenberg B',
  'Deutsch Gothic',
  'Marck Script',
  'Comforter Brush',
  'Kamelia',
  'VizaviTYGRA',
  'Kautiva Cyrillic',
];

/** Longest wait for the faces; a face that never arrives is drawn as Georgia. */
const FACE_TIMEOUT = 3000;

let facesLoading: Promise<void> | null = null;

/** Resolves once every page face has loaded, failed, or timed out. Text is
 * measured only after this, so that it is not measured in a fallback face. */
export function loadPageFaces(): Promise<void> {
  if (facesLoading) {
    return facesLoading;
  }
  const fonts = (document as Document & { fonts?: FontFaceSet }).fonts;
  if (!fonts?.load) {
    facesLoading = Promise.resolve();
    return facesLoading;
  }
  const loads = PAGE_FACES.map((face) =>
    fonts.load(`${PAGE_FONT_SIZE}px "${face}"`).catch(() => []),
  );
  const timeout = new Promise<void>((resolve) =>
    setTimeout(resolve, FACE_TIMEOUT),
  );
  facesLoading = Promise.race([Promise.all(loads).then(() => {}), timeout]);
  return facesLoading;
}

export type PageMeasure = {
  /** Text needs more room than the page gives it. */
  overflow: boolean;
  /** Text is taller than the page and scrolls inside it. */
  scrolls: boolean;
  /** Used share of the writable height, 0..1+. */
  fill: number;
  /** Writable height in px, without the safety margin. */
  limit: number;
};

export function pageKind(kind?: string): PageKind {
  return kind === 'scroll' ? 'scroll' : 'sheet';
}

type Props = {
  html: string;
  kind?: PageKind;
  /** Called after every layout change of the text with the new measure. */
  onMeasure?: (measure: PageMeasure) => void;
  /** Writer view: draw the dashed line where the writable area ends and
   * frame a page that overflows it, and keep the draft in sight. */
  showLimit?: boolean;
  className?: string;
};

export function BookPage(props: Props) {
  const { html, kind = 'sheet', onMeasure, showLimit, className } = props;
  const body = useRef<HTMLDivElement>(null);
  const text = useRef<HTMLDivElement>(null);
  const [measure, setMeasure] = useState<PageMeasure>({
    overflow: false,
    scrolls: false,
    fill: 0,
    limit: 0,
  });
  const report = useRef(onMeasure);
  report.current = onMeasure;

  const remeasure = () => {
    const bodyNode = body.current;
    const textNode = text.current;
    if (!bodyNode || !textNode) {
      return;
    }
    const limit = Math.max(
      1,
      bodyNode.clientHeight * PAGE_CAPACITY[kind] - PAGE_SAFETY,
    );
    const used = textNode.scrollHeight;
    const next: PageMeasure = {
      overflow:
        used > limit + 0.5 || textNode.scrollWidth > textNode.clientWidth + 0.5,
      scrolls: used > bodyNode.clientHeight,
      fill: used / limit,
      limit,
    };
    setMeasure((previous) =>
      previous.overflow === next.overflow &&
      previous.scrolls === next.scrolls &&
      Math.abs(previous.fill - next.fill) < 0.001 &&
      previous.limit === next.limit
        ? previous
        : next,
    );
    report.current?.(next);
  };

  const clean = useMemo(() => sanitizePage(html), [html]);

  useLayoutEffect(remeasure, [clean, kind]);

  // The writer scrolls to the end of the draft when it is below the page.
  useLayoutEffect(() => {
    const bodyNode = body.current;
    const draft = text.current?.querySelector('.RmhPage__draft');
    if (!showLimit || !bodyNode || !draft) {
      return;
    }
    const below =
      draft.getBoundingClientRect().bottom -
      bodyNode.getBoundingClientRect().bottom;
    if (below > 0) {
      bodyNode.scrollTop += Math.ceil(below);
    }
  }, [clean, showLimit]);

  // The page faces arrive as assets; measure again once they have loaded.
  useEffect(() => {
    const fonts = (document as Document & { fonts?: FontFaceSet }).fonts;
    if (!fonts) {
      return;
    }
    let alive = true;
    const again = () => alive && remeasure();
    loadPageFaces().then(again);
    fonts.addEventListener?.('loadingdone', again);
    return () => {
      alive = false;
      fonts.removeEventListener?.('loadingdone', again);
    };
  }, []);

  // Below the first page height the line would itself make the page scroll.
  const limitShown =
    showLimit &&
    measure.limit > 0 &&
    (measure.scrolls || PAGE_CAPACITY[kind] === 1);
  const size = PAGE_SIZES[kind];
  const classes = ['RmhPage', `RmhPage--${kind}`];
  if (measure.overflow && showLimit) {
    classes.push('RmhPage--overflow');
  }
  if (className) {
    classes.push(className);
  }
  return (
    <div
      className={classes.join(' ')}
      style={
        {
          width: `${size.width}px`,
          height: `${size.height}px`,
          '--rmh-page-image': `url(${resolveAsset(PAGE_IMAGES[kind])})`,
        } as CSSProperties
      }
    >
      <div
        className="RmhPage__body"
        ref={body}
        style={{
          fontSize: `${PAGE_FONT_SIZE}px`,
          lineHeight: PAGE_LINE_HEIGHT,
        }}
      >
        <div
          className="RmhPage__text"
          ref={text}
          dangerouslySetInnerHTML={{ __html: clean }}
        />
        {limitShown && (
          <div
            className="RmhPage__limit"
            style={{ top: `${measure.limit}px` }}
          />
        )}
      </div>
    </div>
  );
}
