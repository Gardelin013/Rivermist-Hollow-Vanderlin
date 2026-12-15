// RMH: splits the long text of an older book into book pages. Text is laid
// out in a hidden page built like BookPage, and every page takes as much as
// fits: whole blocks first, then words of a block that does not fit. The
// HTML given here must already be sanitised (sanitizePage.ts).
import {
  PAGE_FONT_SIZE,
  PAGE_LINE_HEIGHT,
  PAGE_SAFETY,
  PAGE_SIZES,
} from './BookPage';

/** Upper bound of pages; the last one holds whatever is left and scrolls. */
const MAX_PAGES = 400;

/** An element with more text than this is split without first being laid
 * out whole: far more than a page holds, and laying out a whole long book
 * for every page is slow. */
const WHOLE_TRY_CHARS = 3000;

/** Text of one node looked at for one page; the rest waits for later pages. */
const TEXT_WINDOW = 8000;

/** Class of a list item that goes on from the previous page (RmhBook.scss). */
const CONTINUED_CLASS = 'rmh-continued';

type Measure = {
  text: HTMLDivElement;
  fits: () => boolean;
  dispose: () => void;
  /** Words of text that fitted last time: where the next search starts. */
  hint: number;
};

/** A hidden sheet page with the reader's classes and sizes. */
function makeMeasure(): Measure {
  const size = PAGE_SIZES.sheet;
  const page = document.createElement('div');
  page.className = 'RmhPage RmhPage--sheet';
  page.setAttribute('aria-hidden', 'true');
  Object.assign(page.style, {
    position: 'fixed',
    left: '-10000px',
    top: '0',
    visibility: 'hidden',
    width: `${size.width}px`,
    height: `${size.height}px`,
  });
  const body = document.createElement('div');
  body.className = 'RmhPage__body';
  body.style.fontSize = `${PAGE_FONT_SIZE}px`;
  body.style.lineHeight = String(PAGE_LINE_HEIGHT);
  const text = document.createElement('div');
  text.className = 'RmhPage__text';
  body.appendChild(text);
  page.appendChild(body);
  document.body.appendChild(page);
  return {
    text,
    fits: () =>
      text.scrollHeight <= body.clientHeight - PAGE_SAFETY + 0.5 &&
      text.scrollWidth <= body.clientWidth + 0.5,
    dispose: () => page.remove(),
    hint: 0,
  };
}

/** The rest of a text after its first `taken` characters, or null. */
function textRest(text: string, taken: number): Node | null {
  const rest = text.slice(taken).replace(/^\s+/, '');
  return rest ? document.createTextNode(rest) : null;
}

/**
 * Puts into `parent` as many words of `node` as fit and returns the rest, or
 * null if all of it fitted. The search starts near the count that fitted
 * last time, so each probe lays out about a page of text, not the whole node.
 */
function fillText(parent: Node, node: Node, measure: Measure): Node | null {
  const text = node.textContent || '';
  let part = text;
  if (text.length > TEXT_WINDOW) {
    const cut = text.slice(0, TEXT_WINDOW).search(/\s\S*$/);
    part = text.slice(0, cut > 0 ? cut : TEXT_WINDOW);
  }
  const words = part.split(/(\s+)/);
  const probe = document.createTextNode('');
  parent.appendChild(probe);
  const fitsWords = (count: number) => {
    probe.textContent = words.slice(0, count).join('');
    return measure.fits();
  };
  // `low` words are known to fit, `high` known not to; high > words.length
  // means it is not known yet whether all of them fit.
  let low = 0;
  let high = words.length + 1;
  // A short text is tried whole first: it usually fits.
  const start =
    text.length <= WHOLE_TRY_CHARS
      ? words.length
      : Math.min(Math.max(1, measure.hint), words.length);
  if (fitsWords(start)) {
    low = start;
    for (let step = start; low < words.length; step *= 2) {
      const next = Math.min(words.length, low + step);
      if (!fitsWords(next)) {
        high = next;
        break;
      }
      low = next;
    }
  } else {
    high = start;
    while (high > 1) {
      const next = high >> 1;
      if (fitsWords(next)) {
        low = next;
        break;
      }
      high = next;
    }
  }
  while (high - low > 1 && high <= words.length) {
    const middle = (low + high) >> 1;
    if (fitsWords(middle)) {
      low = middle;
    } else {
      high = middle;
    }
  }
  const head = words.slice(0, low).join('');
  probe.textContent = head;
  if (!low) {
    parent.removeChild(probe);
  } else {
    measure.hint = low;
  }
  if (low === words.length && part.length === text.length) {
    return null;
  }
  return textRest(text, head.length);
}

/** The tail of a list split between pages goes on as the same list: a cut
 * item without its marker, a numbered list counting on. */
function continueList(head: Node, tail: Node, cut: boolean): void {
  const first = tail.firstChild;
  if (cut && first instanceof HTMLLIElement) {
    first.classList.add(CONTINUED_CLASS);
  }
  if (tail instanceof HTMLOListElement && head instanceof HTMLOListElement) {
    const items = head.querySelectorAll(':scope > li').length;
    tail.start = (head.start || 1) + items - (cut ? 1 : 0);
  }
}

/**
 * Puts into `parent` as much of `node` as fits and returns the rest, or null
 * if all of it fitted. `parent` is in the measured page.
 */
function fill(parent: Node, node: Node, measure: Measure): Node | null {
  if (node.nodeType === Node.TEXT_NODE) {
    return fillText(parent, node, measure);
  }
  if ((node.textContent || '').length <= WHOLE_TRY_CHARS) {
    parent.appendChild(node);
    if (measure.fits()) {
      return null;
    }
    parent.removeChild(node);
  }
  if (node.nodeType !== Node.ELEMENT_NODE || !node.childNodes.length) {
    return node; // An image, a rule or a break: it goes whole to the next page.
  }
  // Split the element: the head keeps what fits, the tail the rest.
  const head = node.cloneNode(false);
  const tail = node.cloneNode(false);
  parent.appendChild(head);
  const children = Array.from(node.childNodes);
  let index = 0;
  // A child that was cut in two: part of it is on this page already.
  let cut = false;
  for (; index < children.length; index++) {
    const rest = fill(head, children[index], measure);
    if (rest) {
      cut = rest !== children[index];
      tail.appendChild(rest);
      index++;
      break;
    }
  }
  for (; index < children.length; index++) {
    tail.appendChild(children[index]);
  }
  if (!head.childNodes.length) {
    // Nothing of it fits here; the tail holds all of its children now.
    parent.removeChild(head);
    return tail;
  }
  continueList(head, tail, cut);
  return tail.childNodes.length ? tail : null;
}

/**
 * Puts into `parent` the first piece of `node` that can not be split further
 * (a word, an image, a rule), with the elements around it, and returns the
 * rest or null. Used on an empty page that `fill` could not put anything on.
 */
function forceFirst(parent: Node, node: Node): Node | null {
  if (node.nodeType === Node.TEXT_NODE) {
    const text = node.textContent || '';
    const word = /^\s*\S+/.exec(text)?.[0] ?? text;
    parent.appendChild(document.createTextNode(word));
    return textRest(text, word.length);
  }
  if (node.nodeType !== Node.ELEMENT_NODE || !node.firstChild) {
    parent.appendChild(node);
    return null;
  }
  const head = node.cloneNode(false);
  const tail = node.cloneNode(false);
  parent.appendChild(head);
  const children = Array.from(node.childNodes);
  const rest = forceFirst(head, children[0]);
  if (rest) {
    tail.appendChild(rest);
  }
  for (const child of children.slice(1)) {
    tail.appendChild(child);
  }
  continueList(head, tail, !!rest);
  return tail.childNodes.length ? tail : null;
}

/** Page HTML of a long, sanitised text, each part fitting one sheet. */
export function paginate(html: string): string[] {
  if (!html) {
    return [''];
  }
  const source = new DOMParser().parseFromString(html, 'text/html').body;
  const queue: Node[] = Array.from(source.childNodes);
  const measure = makeMeasure();
  const pages: string[] = [];
  const turnPage = () => {
    pages.push(measure.text.innerHTML);
    measure.text.innerHTML = '';
  };
  try {
    while (queue.length) {
      if (pages.length >= MAX_PAGES - 1) {
        // The last page takes everything left; it scrolls in the reader.
        for (const node of queue) {
          measure.text.appendChild(node);
        }
        queue.length = 0;
        break;
      }
      const node = queue.shift() as Node;
      let rest = fill(measure.text, node, measure);
      if (!rest) {
        continue;
      }
      if (!measure.text.childNodes.length) {
        // Not even a part of it fits an empty page: its first piece takes the
        // page anyway, and the text goes on after it.
        rest = forceFirst(measure.text, rest);
        if (measure.fits()) {
          if (rest) {
            queue.unshift(rest);
          }
          continue;
        }
      }
      turnPage();
      if (rest) {
        queue.unshift(rest);
      }
    }
    if (measure.text.childNodes.length || !pages.length) {
      turnPage();
    }
  } finally {
    measure.dispose();
  }
  return pages;
}
