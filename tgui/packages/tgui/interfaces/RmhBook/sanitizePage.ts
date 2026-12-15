// RMH: cleans the HTML of a book page before it reaches the DOM. Pages come
// from the pen parser and also from older texts (preset sheets, house books,
// the archive), so only the markup pages need is kept.
import DOMPurify from 'dompurify';

/** Own instance: its hook must not touch other users of DOMPurify. */
const purifier = DOMPurify(window);

const PAGE_TAGS = [
  'b',
  'i',
  'u',
  's',
  'em',
  'strong',
  'font',
  'span',
  'div',
  'p',
  'br',
  'hr',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'ul',
  'ol',
  'li',
  'center',
  'small',
  'big',
  'sub',
  'sup',
  'table',
  'thead',
  'tbody',
  'tr',
  'td',
  'th',
  'blockquote',
  'pre',
  'img',
];

const PAGE_ATTRS = [
  'class',
  'color',
  'face',
  'size',
  'align',
  'colspan',
  'rowspan',
  'start',
  'src',
  'width',
  'height',
  'alt',
];

/** Attributes kept only on the named tag. */
const TAG_ATTRS: Record<string, string> = {
  src: 'IMG',
  width: 'IMG',
  height: 'IMG',
  alt: 'IMG',
  start: 'OL',
};

/** Classes the page styles know; `rmh-continued` is set by paginate.ts. */
const PAGE_CLASS =
  /^(?:paper_field|rmh-font(?:-[a-z]+)?|rmh-align(?:-[a-z]+)?|rmh-signature|rmh-continued|RmhPage__draft)$/;

/** An http(s) address or a relative asset name; no other scheme. */
const SAFE_SRC = /^(?:https?:\/\/[^\s"'<>]+|(?!\/\/)[\w./%-]+)$/i;

purifier.addHook('uponSanitizeAttribute', (node, event) => {
  const name = event.attrName;
  const tag = TAG_ATTRS[name];
  if (tag && node.nodeName !== tag) {
    event.keepAttr = false;
    return;
  }
  const value = event.attrValue.trim();
  if (name === 'src' && !SAFE_SRC.test(value)) {
    event.keepAttr = false;
  } else if (name === 'start' && !/^\d{1,5}$/.test(value)) {
    event.keepAttr = false;
  } else if (name === 'class') {
    const kept = value.split(/\s+/).filter((item) => PAGE_CLASS.test(item));
    if (kept.length) {
      event.attrValue = kept.join(' ');
    } else {
      event.keepAttr = false;
    }
  }
});

const CONFIG = {
  ALLOWED_TAGS: PAGE_TAGS,
  ALLOWED_ATTR: PAGE_ATTRS,
  ALLOW_DATA_ATTR: false,
  ALLOW_ARIA_ATTR: false,
  ALLOW_UNKNOWN_PROTOCOLS: false,
};

/** Cleaned pages by their source HTML; the oldest are dropped first. */
const cache = new Map<string, string>();
const CACHE_LIMIT = 256;

/** The page HTML with everything a page may not hold removed. */
export function sanitizePage(html: string | null | undefined): string {
  if (!html) {
    return '';
  }
  const known = cache.get(html);
  if (known !== undefined) {
    return known;
  }
  const clean = purifier.sanitize(html, CONFIG);
  if (cache.size >= CACHE_LIMIT) {
    const oldest = cache.keys().next().value;
    if (oldest !== undefined) {
      cache.delete(oldest);
    }
  }
  cache.set(html, clean);
  return clean;
}
