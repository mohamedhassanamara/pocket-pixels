import '@fontsource/press-start-2p/latin-400.css';
import '@fontsource-variable/atkinson-hyperlegible-next/wght.css';
import './style.css';
import { art, paintSprite, type Thing } from './art';
import { curveWidth, drawCurve, noteFor } from './curve';
import { startLights } from './lights';
import { Stage, type Zone } from './stage';

const $ = <T extends Element = HTMLElement>(q: string, from: ParentNode = document) => from.querySelector<T>(q)!;
const $$ = <T extends Element = HTMLElement>(q: string, from: ParentNode = document) => [...from.querySelectorAll<T>(q)];

const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const root = document.documentElement;
root.classList.toggle('calm', calm);

// --- sprites -----------------------------------------------------------------

const games = new Map(art.games.map((g) => [g.id, g]));
for (const el of $$<HTMLCanvasElement>('canvas[data-icon]')) paintSprite(el, games.get(el.dataset.icon!)!.icon);
for (const el of $$<HTMLCanvasElement>('canvas[data-thing]')) paintSprite(el, art.things[el.dataset.thing as Thing]);
for (const el of $$<HTMLCanvasElement>('canvas[data-boss]')) {
  const [game, n] = el.dataset.boss!.split('/');
  paintSprite(el, art.campaigns.find((c) => c.game === game)!.bosses[Number(n)].sprite);
}

// --- phones ------------------------------------------------------------------

/** Puts another picture on a phone, with the striped wipe of the app. */
function show(phone: HTMLElement, id: string, alt: string): void {
  const old = $$<HTMLImageElement>('img', phone);
  const next = new Image(180, 320);
  next.alt = alt;
  next.src = `./shots/${id}.png`;
  phone.dataset.now = id;
  const put = () => {
    if (phone.dataset.now !== id) return;
    next.className = 'wipe';
    phone.append(next);
    setTimeout(() => old.forEach((o) => o.remove()), calm ? 0 : 420);
  };
  next.decode().then(put, put);
}

for (const world of $$('.world')) {
  const tiles = $$<HTMLButtonElement>('.tile', world);
  const pick = (tile: HTMLButtonElement) => {
    if (tile.getAttribute('aria-pressed') === 'true') return;
    for (const t of tiles) t.setAttribute('aria-pressed', String(t === tile));
    const g = games.get(tile.dataset.game!)!;
    show($('.phone', world), g.id, `${g.title} on the phone`);
    $('figcaption b', world).textContent = g.title;
    $('figcaption span', world).textContent = g.tagline;
  };
  for (const tile of tiles) {
    tile.addEventListener('click', () => pick(tile));
    tile.addEventListener('pointerenter', (e) => e.pointerType === 'mouse' && pick(tile));
  }
}

const heroPhone = $('.hero__phone');
const reel = ['pixel_quest', 'koi_pond', 'light_flip', 'pixel_rally', 'gem_swap', 'lantern_drift', 'knight_brawl', 'room_shift'];
if (!calm) {
  let n = 0;
  setInterval(() => {
    if (document.hidden || scrollY > innerHeight) return;
    n = (n + 1) % reel.length;
    show(heroPhone, reel[n], `${games.get(reel[n])!.title} running on a phone`);
  }, 3200);
}

// --- layout ------------------------------------------------------------------

const gamesEl = $('.games');
const track = $('.games__track');
const worlds = $$('.world');
const levels = $('.levels');
const curve = $<HTMLCanvasElement>('#curve');
let level = 0;
let curveHigh = 120;
const bosses = $('.bosses');
const parades = $$('.parade');
const stage = new Stage($<HTMLCanvasElement>('#back'), $<HTMLCanvasElement>('#front'), calm);

let pinned = false;
/** Where a pinned part starts and how far it scrolls. */
const span = (el: HTMLElement) => ({ top: el.getBoundingClientRect().top + scrollY, run: el.offsetHeight - innerHeight });
let gamesSpan = { top: 0, run: 1 };
let levelsSpan = { top: 0, run: 1 };
let bossSpan = { top: 0, run: 1 };
let max = 1;

/** On a low screen the curve gets flatter, so that its panel still fits. */
function fitCurve(): void {
  const css = getComputedStyle($('.levels__pin'));
  const room = innerHeight - parseFloat(css.paddingTop) - parseFloat(css.paddingBottom);
  const rest = $('.levels__panel').offsetHeight - curve.offsetHeight;
  const high = pinned ? Math.floor(((room - rest) * curveWidth()) / curve.offsetWidth) - 2 : 120;
  curveHigh = Math.min(120, Math.max(44, high));
  drawCurve(curve, Math.max(1, level), curveHigh);
}

function layout(): void {
  pinned = !calm && innerHeight >= 600;
  root.classList.toggle('pinned', pinned);
  fitCurve();
  gamesSpan = span(gamesEl);
  levelsSpan = span(levels);
  bossSpan = span(bosses);
  max = root.scrollHeight - innerHeight;
  const zones: Zone[] = [];
  for (const el of $$('[data-look]')) {
    const i = worlds.indexOf(el);
    const at =
      pinned && i >= 0
        ? gamesSpan.top + ((i - 0.5) / (worlds.length - 1)) * gamesSpan.run - (i === 0 ? innerHeight * 0.35 : 0)
        : el.getBoundingClientRect().top + scrollY - innerHeight * 0.55;
    zones.push({ at: Math.max(0, at), look: Number(el.dataset.look) });
  }
  zones.sort((a, b) => a.at - b.at);
  stage.resize(max, zones);
}

const clamp = (n: number) => Math.min(1, Math.max(0, n));
let eased = scrollY;

function moveContent(dt: number): void {
  eased = calm ? scrollY : eased + (scrollY - eased) * (1 - Math.exp(-dt * 16));
  if (Math.abs(eased - scrollY) < 0.3) eased = scrollY;

  if (pinned) {
    const t = clamp((eased - gamesSpan.top) / gamesSpan.run) * (worlds.length - 1);
    track.style.transform = `translate3d(${-t * innerWidth}px, 0, 0)`;
    worlds.forEach((w, i) => w.classList.toggle('is-here', Math.abs(t - i) < 0.62 && eased > gamesSpan.top - innerHeight * 0.6));

    const b = clamp((eased - bossSpan.top + innerHeight * 0.6) / (bossSpan.run + innerHeight * 1.1));
    parades.forEach((row, i) => {
      const room = row.scrollWidth - innerWidth;
      const x = i === 0 ? -b * room : -(1 - b) * room;
      row.style.transform = `translate3d(${x}px, 0, 0)`;
      for (const li of row.children as HTMLCollectionOf<HTMLElement>) {
        const at = li.offsetLeft + li.offsetWidth / 2 + x;
        li.classList.toggle('is-lit', at > innerWidth * 0.18 && at < innerWidth * 0.82);
      }
    });
  } else {
    track.style.transform = '';
    for (const row of parades) row.style.transform = '';
  }

  const now = pinned ? 1 + Math.round(clamp((eased - levelsSpan.top + innerHeight * 0.3) / (levelsSpan.run + innerHeight * 0.3)) * 199) : 200;
  if (now !== level) {
    level = now;
    drawCurve(curve, level, curveHigh);
    $('#level').textContent = String(level);
    $('#level-note').textContent = noteFor(level);
  }
}

// A focused tile may be on a shelf that is not on screen yet.
track.addEventListener('focusin', (e) => {
  if (!pinned) return;
  $('.games__pin').scrollLeft = 0;
  const i = worlds.findIndex((w) => w.contains(e.target as Node));
  const to = gamesSpan.top + (i / (worlds.length - 1)) * gamesSpan.run;
  if (Math.abs(scrollY - to) > gamesSpan.run / worlds.length / 2) scrollTo({ top: to });
});

// --- things that come into view ------------------------------------------------

const seen = new IntersectionObserver(
  (all) => all.forEach((e) => e.isIntersecting && e.target.classList.add('is-in')),
  { threshold: 0.35 },
);
for (const el of $$('.more .panel, .struck li, .end .wrap')) seen.observe(el);

startLights($('#board'));

const count = $('.hud__coins b');
const fill = $('.hud__bar i');
stage.onCoins = (n) => {
  count.textContent = String(n);
};
stage.onEnd = () => root.classList.add('is-end');

// --- run -----------------------------------------------------------------------

layout();
addEventListener('resize', layout);
document.fonts.ready.then(layout);
new ResizeObserver(layout).observe($('main'));

let last = performance.now();
function run(t: number): void {
  const dt = Math.min(0.05, (t - last) / 1000);
  last = t;
  moveContent(dt);
  stage.frame(scrollY, dt, t / 1000);
  fill.style.transform = `scaleX(${clamp(scrollY / max)})`;
  requestAnimationFrame(run);
}
requestAnimationFrame(run);
