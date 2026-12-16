export function obscuredTradeText(text: string) {
  return text.replace(/[^\s]/g, '*');
}
