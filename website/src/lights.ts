/** Light Flip, by the rules of the app: a press flips a cell and its four neighbours. */
const SIZE = 4;
const CELLS = SIZE * SIZE;
/** Presses that make each board out of an empty one. */
const boards = [
  [5, 10],
  [1, 6, 12],
  [0, 7, 9, 14],
];

const press = Array.from({ length: CELLS }, (_, i) => {
  let m = 1 << i;
  if (i >= SIZE) m |= 1 << (i - SIZE);
  if (i < CELLS - SIZE) m |= 1 << (i + SIZE);
  if (i % SIZE > 0) m |= 1 << (i - 1);
  if (i % SIZE < SIZE - 1) m |= 1 << (i + 1);
  return m;
});

/** Fewest presses that turn everything off. */
export function par(lights: number): number {
  let best = CELLS;
  for (let set = 0; set < 1 << CELLS; set++) {
    let left = lights;
    let n = 0;
    for (let s = set; s; s &= s - 1) {
      left ^= press[31 - Math.clz32(s & -s)];
      n++;
    }
    if (left === 0 && n < best) best = n;
  }
  return best;
}

export function startLights(root: HTMLElement): void {
  const $ = (id: string) => document.getElementById(id)!;
  let round = 0;
  let lights = 0;
  let moves = 0;
  let goal = 0;

  const cells = Array.from({ length: CELLS }, (_, i) => {
    const b = document.createElement('button');
    b.type = 'button';
    b.className = 'light';
    b.addEventListener('click', () => tap(i));
    root.append(b);
    return b;
  });

  function show(): void {
    cells.forEach((b, i) => {
      const on = ((lights >> i) & 1) === 1;
      b.setAttribute('aria-pressed', String(on));
      b.setAttribute('aria-label', `Row ${Math.floor(i / SIZE) + 1}, column ${(i % SIZE) + 1}, light ${on ? 'on' : 'off'}`);
    });
    $('moves').textContent = String(moves);
    $('par').textContent = String(goal);
  }

  function deal(): void {
    lights = boards[round].reduce((a, i) => a ^ press[i], 0);
    goal = par(lights);
    moves = 0;
    root.classList.remove('is-done');
    $('again').textContent = 'Start over';
    show();
  }

  function tap(i: number): void {
    if (lights === 0) return;
    lights ^= press[i];
    moves++;
    show();
    if (lights !== 0) {
      $('try-say').textContent = '';
      return;
    }
    root.classList.add('is-done');
    $('try-say').textContent = moves <= goal ? 'All dark, and in par. Light Flip has 200 of these.' : `All dark in ${moves}. Par was ${goal}.`;
    $('again').textContent = 'Another one';
  }

  $('again').addEventListener('click', () => {
    if (lights === 0) round = (round + 1) % boards.length;
    $('try-say').textContent = '';
    deal();
  });
  deal();
}
