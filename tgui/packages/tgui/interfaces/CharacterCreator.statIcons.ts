// Standalone SVGs keep gradient IDs local, even when both stat panels are open.
const frames = {
  triangle: 'M36 5 68 61H4Z',
  square: 'M10 10H62V62H10Z',
  diamond: 'M36 3 69 36 36 69 3 36Z',
  inverted: 'M4 11H68L36 67Z',
  octagon: 'M22 5H50L67 22V50L50 67H22L5 50V22Z',
};

function emblem(frame: keyof typeof frames, enamel: string, art: string) {
  const shape = frames[frame];
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 72 72">
    <defs>
      <linearGradient id="gold" x2=".35" y2="1">
        <stop stop-color="#fff3ba"/><stop offset=".35" stop-color="#c88a44"/>
        <stop offset=".55" stop-color="#ffe4a0"/><stop offset="1" stop-color="#96552b"/>
      </linearGradient>
      <linearGradient id="steel" x2=".85" y2=".45">
        <stop stop-color="#68717d"/><stop offset=".38" stop-color="#fffae5"/>
        <stop offset=".66" stop-color="#bdbab1"/><stop offset="1" stop-color="#646574"/>
      </linearGradient>
      <radialGradient id="glass"><stop stop-color="${enamel}"/><stop offset="1" stop-color="#21171d"/></radialGradient>
    </defs>
    <g stroke-linejoin="round" stroke-linecap="round">
      <path d="${shape}" stroke="#160e0c" stroke-width="6" fill="url(#glass)"/>
      <path d="${shape}" stroke="url(#gold)" stroke-width="3" fill="none"/>
      <path d="${shape}" transform="translate(6.48 6.48) scale(.82)" stroke="#d7a364" stroke-width="1.5" fill="none"/>
      <g stroke="#281719" stroke-width="2" fill="url(#gold)">${art}</g>
    </g>
  </svg>`;
  return `data:image/svg+xml,${encodeURIComponent(svg)}`;
}

// Save keys "speed" and "perception" correspond to Dexterity and Wisdom.
export const statIcons: Partial<Record<string, string>> = {
  strength: emblem(
    'triangle',
    '#c43224',
    `
    <g transform="rotate(39 36 36)">
      <path fill="url(#steel)" d="M25 35 20 64Q36 70 52 64L47 35Z"/>
      <path d="M22 55Q36 61 50 55L52 62Q36 68 20 62ZM24 36H48L50 42Q36 48 22 42Z"/>
      <path fill="url(#steel)" d="M25 36 17 26V15L23 13 25 8 33 9 37 6 44 9 51 10 54 21 47 36Z"/>
      <path fill="none" d="M24 13 26 22M33 9 34 20M44 9 43 20M19 24 31 21 47 23M32 46 30 55"/>
      <path fill="url(#steel)" d="M50 32 35 27 37 20 54 22 55 27Z"/>
      <path d="M36 32 42 39 36 44 30 39Z"/>
    </g>`,
  ),
  speed: emblem(
    'square',
    '#5d905d',
    `
    <g transform="rotate(19 36 36)">
      <path fill="#985127" d="M27 8H51L44 36 49 48 47 57H37L34 53Q12 63 5 54L8 48Q24 45 29 34Z"/>
      <path d="M24 7H54L52 17 26 19ZM6 53Q15 58 34 49L48 52V58H37L34 55Q13 65 6 57ZM25 33 46 29 45 35 25 39Z"/>
      <path fill="url(#steel)" d="M38 40Q35 21 66 8L59 20 66 18 55 28 61 27Q52 39 38 40Z"/>
      <path d="M39 38 57 20M20 44 25 51M30 22 45 20M30 27 42 25"/>
      <circle cx="37" cy="38" r="6"/><circle fill="#6ec1a5" cx="37" cy="38" r="3"/>
    </g>`,
  ),
  constitution: emblem(
    'diamond',
    '#398262',
    `
    <path d="M36 9Q48 18 61 16L57 39Q54 51 36 63Q18 51 15 39L11 16Q24 18 36 9Z"/>
    <path fill="url(#steel)" d="M36 15 55 21Q55 46 36 56Q17 46 17 21Z"/>
    <path fill="#ac1626" d="M36 48 22 34C16 23 30 18 36 27C42 18 56 23 50 34Z"/>
    <path fill="#fe6551" stroke="none" d="M36 30 45 25 48 31 36 43 24 30 29 25Z"/>
    <path fill="#900f24" stroke="none" d="M36 30 48 31 36 44Z"/>
    <path stroke="#fff1d2" d="M25 30 29 27"/>
    <path d="M36 8 41 14 36 20 31 14Z"/>`,
  ),
  intelligence: emblem(
    'diamond',
    '#6145ac',
    `
    <g transform="rotate(14 36 36)">
      <path fill="#713933" d="M6 17 36 22 66 17V55Q49 51 36 60Q23 51 6 55Z"/>
      <path d="M10 14Q23 10 36 20Q49 10 62 14V50Q48 47 36 55Q24 47 10 50Z"/>
      <path fill="#ffebba" d="M13 11Q29 10 36 20Q43 10 59 11V45Q45 44 36 53Q27 44 13 45Z"/>
      <path fill="#d2a566" d="M36 20Q43 10 59 11V45Q45 44 36 53Z"/>
      <path stroke="#88542b" d="M18 21 30 25M18 28 30 32M18 35 26 37M43 32 54 28M43 39 51 36"/>
      <path fill="#902839" d="M43 16 50 13V27L46 24 43 29Z"/>
    </g>`,
  ),
  perception: emblem(
    'inverted',
    '#33779b',
    `
    <path fill="url(#steel)" d="M8 5 29 15 36 13 43 15 64 5 57 26 59 36 48 50 36 59 24 50 13 36 15 26Z"/>
    <path d="M12 12 33 24 36 20 39 24 60 12 52 26 36 37 20 26Z"/>
    <path fill="#302024" d="M14 22 33 29 31 41Q14 43 14 22ZM58 22 39 29 41 41Q58 43 58 22Z"/>
    <g fill="#ffd66b"><circle cx="24" cy="32" r="6"/><circle cx="48" cy="32" r="6"/></g>
    <path stroke-width="4" d="M25 31V34M47 31V34"/>
    <path d="M30 39 36 32 42 39 36 51Z"/>
    <path fill="#55badd" d="M36 5 42 13 36 21 30 13Z"/>`,
  ),
  charisma: emblem(
    'triangle',
    '#93409b',
    `
    <path fill="#ae4155" d="M39 42Q38 16 67 5L64 19 57 20 62 24Q57 37 39 42Z"/>
    <path stroke="#ffd889" d="M32 54 60 15"/>
    <g transform="rotate(-16 32 36)">
      <path fill="url(#steel)" d="M9 15Q30 24 51 15L48 39Q44 54 30 59Q16 54 12 39Z"/>
      <path d="M9 14 30 20 51 14 49 24 30 29 11 24Z"/>
      <path fill="#2c1622" d="M15 27 26 32Q18 37 15 27ZM45 27 34 32Q42 37 45 27ZM20 41Q30 46 40 41Q30 57 20 41Z"/>
      <path fill="#ce66c6" d="M30 13 36 21 30 29 24 21Z"/>
    </g>`,
  ),
  endurance: emblem(
    'octagon',
    '#9c4a26',
    `
    <path d="M14 13H20V59H14ZM52 13H58V59H52Z"/>
    <path fill="url(#steel)" d="M20 13H52Q52 29 39 36Q52 43 52 59H20Q20 43 33 36Q20 29 20 13Z"/>
    <path fill="#ffb037" d="M24 22H48L36 36Z M22 56 36 44 50 56Z"/>
    <path stroke="#dc7c24" stroke-width="3" d="M36 35V46"/>
    <path d="M10 7H62L58 16H14ZM10 65H62L58 56H14Z"/>
    <path fill="#ed6333" d="M36 3 42 11 36 18 30 11ZM36 53 42 60 36 68 30 60Z"/>`,
  ),
  fortune: emblem(
    'diamond',
    '#238058',
    `
    <path d="M12 10 26 14Q7 51 36 52Q65 51 46 14L60 10C83 81-11 81 12 10Z"/>
    <path stroke-width="4" d="M15 22H16M56 22H57M14 35H15M57 35H58M20 48H21M51 48H52M35 57H37"/>
    <path fill="#42bf78" d="M36 29C15 16 36 6 36 15C36 6 57 16 36 29C49 8 59 29 50 29C59 29 49 50 36 29C57 42 36 52 36 43C36 52 15 42 36 29C23 50 13 29 22 29C13 29 23 8 36 29Z"/>
    <circle cx="36" cy="29" r="4"/>`,
  ),
};
