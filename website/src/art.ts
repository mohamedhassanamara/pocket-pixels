import data from './art.json' with { type: 'json' };

export type Sprite = string[];
export type Thing = keyof typeof data.things;

export const art = data;
export const palette = data.palette;

export const categories = [
  { id: 'calm', name: 'Calm', line: 'Slow games for loud days. No timer, no way to lose.', accent: 10, look: 3 },
  { id: 'focus', name: 'Focus', line: 'Short drills that ask for all of your attention.', accent: 6, look: 2 },
  { id: 'memory', name: 'Memory', line: 'Look once, then find out what you kept.', accent: 12, look: 1 },
  { id: 'play', name: 'Play', line: 'Puzzles and arcade games, made for a bus stop.', accent: 8, look: 4 },
  { id: 'adventure', name: 'Adventure', line: 'Eight campaigns with a map, a story and an ending.', accent: 11, look: 5 },
  { id: 'casino', name: 'Casino', line: 'Play chips only. They cost nothing and buy nothing.', accent: 13, look: 6 },
] as const;

/** Draws a sprite grid: a hex digit is a palette colour, a dot is nothing. */
export function drawSprite(
  c: CanvasRenderingContext2D,
  sprite: Sprite,
  x: number,
  y: number,
  scale = 1,
  flip = false,
): void {
  for (let r = 0; r < sprite.length; r++) {
    const row = sprite[r];
    for (let i = 0; i < row.length; ) {
      const g = row[i];
      let n = 1;
      while (row[i + n] === g) n++;
      if (g !== '.') {
        c.fillStyle = palette[parseInt(g, 16)];
        const at = flip ? row.length - i - n : i;
        c.fillRect(x + at * scale, y + r * scale, n * scale, scale);
      }
      i += n;
    }
  }
}

/** Fills a canvas element with one sprite at its natural size. */
export function paintSprite(el: HTMLCanvasElement, sprite: Sprite): void {
  el.width = Math.max(...sprite.map((r) => r.length));
  el.height = sprite.length;
  drawSprite(el.getContext('2d')!, sprite, 0, 0);
}
