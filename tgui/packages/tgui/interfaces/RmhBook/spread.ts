// RMH: the open book drawn behind the reader's spread: the "book" state of
// icons/roguetown/hud/read.dmi, tinted to parchment and sent as an asset
// (modular_rmh/modular/books/book_assets.dm). The page boxes are measured on
// the image at 1x and scaled with it.

export const SPREAD_IMAGE = 'rmh_book_spread.webp';

/** Size of the image at 1x. */
export const SPREAD_SPRITE = { width: 480, height: 240 };
export const SPREAD_SCALE = 2.3;
/** Top-left corners of the clean parchment of each page, at 1x. */
export const SPREAD_PAGES = [
  { x: 84, y: 12 },
  { x: 252, y: 12 },
];

/** A spread length in window pixels. */
export function spreadPx(length: number): number {
  return Math.round(length * SPREAD_SCALE);
}
