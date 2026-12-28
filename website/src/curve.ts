import { art, drawSprite, palette } from './art';

const N = 200;

export function noteFor(level: number): string {
  const place = (level - 1) % 20;
  if (place === 19) return level === N ? 'The last Gate' : `The Gate of World ${level / 20}`;
  if (place % 10 === 4) return 'A breather';
  if (place === 9) return 'A spike';
  return `World ${Math.ceil(level / 20)} of 10`;
}

/** Width of the drawing in art pixels. */
export const curveWidth = () => N * (innerWidth > 760 ? 2 : 1) + 16;

/** The 200 difficulties as a skyline [h] high that fills up to [level], fox on top. */
export function drawCurve(el: HTMLCanvasElement, level: number, h: number): void {
  const bar = innerWidth > 760 ? 2 : 1;
  const w = curveWidth();
  if (el.width !== w || el.height !== h) {
    el.width = w;
    el.height = h;
  }
  const c = el.getContext('2d')!;
  c.clearRect(0, 0, w, h);
  const tall = (i: number) => 8 + Math.round(art.difficulty[i] * (h - 32));
  for (let i = 0; i < N; i++) {
    const place = i % 20;
    const done = i < level;
    const up = tall(i);
    c.fillStyle = palette[!done ? 2 : place === 19 ? 7 : place % 10 === 4 ? 10 : place === 9 ? 5 : 11];
    c.fillRect(8 + i * bar, h - up, place === 19 && bar > 1 ? bar - 1 : bar, up);
  }
  drawSprite(c, art.fox[level % 2 === 0 ? 1 : 2], 8 + (level - 1) * bar - 6, h - tall(level - 1) - 13);
}
