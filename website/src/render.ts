import { art, categories } from './art.ts';
import { stores } from './site.ts';

const esc = (s: string) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('"', '&quot;');

export function renderWorlds(): string {
  return categories
    .map((c, n) => {
      const games = art.games.filter((g) => g.category === c.id);
      const first = games[0];
      return `
      <article class="world" id="${c.id}" data-look="${c.look}" style="--accent: var(--c${c.accent})">
        <div class="panel world__text">
          <h3>${c.name}</h3>
          <p>${c.line}</p>
          <ul class="tiles">
            ${games
              .map(
                (g, i) => `<li><button type="button" class="tile" data-game="${g.id}" style="--i: ${i}" aria-pressed="${i === 0}">
              <canvas data-icon="${g.id}" width="16" height="16" aria-hidden="true"></canvas><span>${esc(g.title)}</span></button></li>`,
              )
              .join('')}
          </ul>
        </div>
        <figure class="world__shot">
          <div class="phone"><img src="./shots/${first.id}.png" width="180" height="320" alt="${esc(first.title)} on the phone" ${n > 0 ? 'loading="lazy"' : ''}></div>
          <figcaption aria-live="polite"><b>${esc(first.title)}</b><span>${esc(first.tagline)}</span></figcaption>
        </figure>
      </article>`;
    })
    .join('');
}

/** Two rows, twenty-four bosses each: one from every world of every campaign. */
export function renderBosses(): string {
  const all = art.campaigns.flatMap((c) => c.bosses.map((b, i) => ({ ...b, key: `${c.game}/${i}`, i })));
  const rows = [all.filter((b) => b.i % 2 === 0), all.filter((b) => b.i % 2 === 1)];
  return rows
    .map(
      (row) => `<ul class="parade">${row
        .map((b) => `<li><canvas data-boss="${b.key}" aria-hidden="true"></canvas><span>${esc(b.name)}</span></li>`)
        .join('')}</ul>`,
    )
    .join('');
}

export function renderStores(): string {
  const live = stores.filter((s) => s.url);
  return live.length
    ? live.map((s) => `<a class="btn btn--go" href="${esc(s.url)}">${s.label}</a>`).join('')
    : '<p class="soon">Coming to iPhone and Android</p>';
}
