import { art, drawSprite, palette, type Sprite, type Thing } from './art';

/**
 * The level the page is played in. Only the ground is in front of the content,
 * so that nothing ever covers a text. Looks and shapes are those of Pixel Quest.
 */

interface Look {
  sky: number;
  glow: number;
  far: number;
  near: number;
  top: number;
  light: number;
  earth: number;
  dark: number;
  shape: number;
  props: Thing[];
}

const looks: Look[] = [
  { sky: 11, glow: 4, far: 10, near: 9, top: 9, light: 8, earth: 15, dark: 2, shape: 0, props: ['tree', 'flower', 'flower'] },
  { sky: 0, glow: 12, far: 1, near: 2, top: 12, light: 13, earth: 2, dark: 1, shape: 1, props: ['gem', 'rock'] },
  { sky: 6, glow: 7, far: 15, near: 14, top: 7, light: 4, earth: 14, dark: 15, shape: 2, props: ['palm', 'rock'] },
  { sky: 11, glow: 12, far: 3, near: 4, top: 4, light: 4, earth: 3, dark: 2, shape: 3, props: ['pine', 'snowman', 'pine'] },
  { sky: 13, glow: 14, far: 12, near: 4, top: 3, light: 4, earth: 2, dark: 1, shape: 4, props: ['flower', 'rock'] },
  { sky: 0, glow: 5, far: 1, near: 1, top: 5, light: 13, earth: 2, dark: 0, shape: 5, props: ['rock'] },
  { sky: 9, glow: 8, far: 0, near: 1, top: 13, light: 4, earth: 5, dark: 1, shape: 4, props: ['gem', 'flower'] },
  { sky: 0, glow: 11, far: 1, near: 2, top: 10, light: 4, earth: 2, dark: 1, shape: 3, props: ['pine', 'pine', 'rock'] },
];

export interface Zone {
  /** Scroll position at which the fox walks into it. */
  at: number;
  look: number;
}

const TILE = 12;
export const GROUND = 22;
const JUMP_EVERY = 132;
const JUMP_HALF = 27;
const JUMP_HIGH = 22;
/** The fox runs this far before the first rock. */
const FIRST_ROCK = 110;
const WIPE = 260;

const mixed = new Map<string, string>();
function mix(a: number, b: number, t: number): string {
  const key = `${a},${b},${t}`;
  let v = mixed.get(key);
  if (!v) {
    const p = (i: number) => [1, 3, 5].map((o) => parseInt(palette[i].slice(o, o + 2), 16));
    const [x, y] = [p(a), p(b)];
    v = `rgb(${x.map((n, i) => Math.round(n + (y[i] - n) * t)).join()})`;
    mixed.set(key, v);
  }
  return v;
}

const mod = (n: number, m: number) => ((n % m) + m) % m;
const dice = (n: number) => mod(Math.sin(n * 127.1 + 11.7) * 43758.5453, 1);

function shape(kind: number, i: number, layer: number): number {
  const o = layer * 17;
  switch (kind) {
    case 1:
      return 20 + (mod((i + o) * 13, 11) < 3 ? 26 : 8) + Math.abs(mod(i + o, 9) - 4) * 3;
    case 2:
      return layer === 0 ? Math.max(6, 58 - Math.abs(mod(i, 46) - 23) * 3) : 16 + Math.sin(i / 9) * 9;
    case 3:
      return 22 + (layer === 0 ? 62 : 34) * (1 - Math.abs(mod(i + o, 24) - 12) / 12);
    case 4:
      return mod(i + o, 21) < 8 ? 40 + mod(Math.floor((i + o) / 21) * 29, 40) : 8;
    case 5:
      return 34 + (mod(i + o, 4) < 2 ? 6 : 0) + (mod(i + o, 28) < 9 ? 30 : 0);
    default:
      return 26 + Math.sin((i + o) / 8) * 14 + Math.sin((i + o) / 3.7) * 4;
  }
}

interface Bit {
  x: number;
  y: number;
  vx: number;
  vy: number;
  life: number;
  color: string;
}

export class Stage {
  coins = 0;
  onCoins: (n: number) => void = () => {};
  onEnd: () => void = () => {};

  private readonly back: CanvasRenderingContext2D;
  private readonly front: CanvasRenderingContext2D;
  private readonly other = document.createElement('canvas').getContext('2d')!;
  private w = 0;
  private h = 0;
  private px = 4;
  private max = 1;
  private zones: Zone[] = [{ at: 0, look: 0 }];
  private scroll = 0;
  private target = 0;
  private left = false;
  private stride = 0;
  private still = 0;
  private up = 0;
  private rung = -1;
  private bits: Bit[] = [];

  constructor(
    back: HTMLCanvasElement,
    front: HTMLCanvasElement,
    private readonly calm: boolean,
  ) {
    this.back = back.getContext('2d', { alpha: false })!;
    this.front = front.getContext('2d')!;
  }

  /** Art pixels the world moves per scrolled CSS pixel. */
  private get pace(): number {
    return 0.62 / this.px;
  }
  private get foxAt(): number {
    return Math.round(this.w * (this.w < 160 ? 0.3 : 0.2));
  }

  resize(max: number, zones: Zone[]): void {
    this.px = innerWidth < 700 ? 3 : 4;
    this.w = Math.ceil(innerWidth / this.px);
    // The large viewport on phones, so that a hiding address bar moves nothing.
    const high = this.back.canvas.clientHeight || innerHeight;
    this.h = Math.ceil(high / this.px);
    for (const c of [this.back, this.front, this.other]) {
      c.canvas.width = this.w;
      c.canvas.height = this.h;
      c.imageSmoothingEnabled = false;
    }
    this.max = Math.max(1, max);
    this.zones = zones;
  }

  /** Moves on to scroll position [to]; call once per frame. */
  frame(to: number, dt: number, time: number): void {
    this.target = Math.min(this.max, Math.max(0, to));
    const before = this.scroll;
    this.scroll += (this.target - this.scroll) * (this.calm ? 1 : 1 - Math.exp(-dt * 14));
    if (Math.abs(this.target - this.scroll) < 0.4) this.scroll = this.target;
    const moved = (this.scroll - before) * this.pace;
    if (Math.abs(moved) > 0.02) {
      this.left = moved < 0;
      this.stride += Math.abs(moved);
      this.still = 0;
    } else {
      this.still += dt;
    }
    // He lands when the page stops: on the ground, or on the rock below him.
    const x = this.foxAt + this.scroll * this.pace;
    if (this.still < 0.1) this.up = this.hop(x);
    else this.up = Math.max(this.toRock(x) < 9 ? 10 : 0, this.up - dt * 70);
    this.collect();
    this.paintBack(time);
    this.paintGround();
    this.paintThings(dt, time);
  }

  /** Distance to the nearest rock, which stands at a fixed step along the way. */
  private toRock(x: number): number {
    const end = this.max * this.pace + this.foxAt - 40;
    const j = Math.max(0, Math.round((x - this.foxAt - FIRST_ROCK) / JUMP_EVERY));
    const rock = this.foxAt + FIRST_ROCK + j * JUMP_EVERY;
    return rock > end ? Infinity : Math.abs(x - rock);
  }

  /** Height of the arc over a rock. */
  private hop(x: number): number {
    const d = this.toRock(x);
    return d < JUMP_HALF ? JUMP_HIGH * (1 - (d / JUMP_HALF) ** 2) : 0;
  }

  private coinX(i: number): number {
    const from = this.foxAt + 30;
    return from + (i / 47) * (this.max * this.pace - 44);
  }

  private collect(): void {
    const x = this.foxAt + this.scroll * this.pace;
    const was = this.coins;
    while (this.coins < 48 && x >= this.coinX(this.coins) - 4) this.coins++;
    if (this.coins !== was) {
      this.onCoins(this.coins);
      if (!this.calm && this.coins - was < 4) this.burst(this.foxAt + 4, this.groundY - 14 - this.up, 5, 0.7);
    }
    const end = this.scroll >= this.max - 6;
    if (end && this.rung < 0) {
      this.rung = 0;
      this.onEnd();
      if (!this.calm) for (let i = 0; i < 6; i++) this.burst(dice(i + 3) * this.w, this.h * 0.25, 14, 1.4);
    } else if (this.scroll < this.max - 200) {
      this.rung = -1;
    }
  }

  private burst(x: number, y: number, n: number, speed: number): void {
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2;
      this.bits.push({
        x,
        y,
        vx: Math.cos(a) * 46 * speed,
        vy: Math.sin(a) * 40 * speed - 40,
        life: 0.5 + Math.random() * 0.8 * speed,
        color: palette[speed < 1 ? 7 : [5, 6, 7, 8, 10, 13][i % 6]],
      });
    }
  }

  private get groundY(): number {
    return this.h - GROUND;
  }

  private paintBack(time: number): void {
    let i = 0;
    while (i < this.zones.length - 1 && this.scroll >= this.zones[i + 1].at) i++;
    const into = (this.scroll - this.zones[i].at) / WIPE;
    const cam = this.calm ? 0 : this.scroll * this.pace;
    const now = looks[this.zones[i].look];
    if (i === 0 || into >= 1 || this.calm) {
      this.sky(this.back, now, cam, time);
      return;
    }
    // The striped wipe of the app, driven by the scroll.
    this.sky(this.back, looks[this.zones[i - 1].look], cam, time);
    this.sky(this.other, now, cam, time);
    const band = 24;
    const high = Math.round(band * into);
    if (high > 0) {
      for (let y = 0; y < this.h; y += band) {
        this.back.drawImage(this.other.canvas, 0, y, this.w, high, 0, y, this.w, high);
      }
    }
  }

  private sky(c: CanvasRenderingContext2D, k: Look, cam: number, time: number): void {
    const { w, h } = this;
    const floor = this.groundY;
    c.fillStyle = palette[k.sky];
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 6; i++) {
      c.fillStyle = mix(k.sky, k.glow, 0.09 * (i + 1));
      c.fillRect(0, floor - 150 + i * 24, w, 200);
    }
    const night = k.sky === 0;
    if (night) {
      for (let i = 0; i < 70; i++) {
        const blink = !this.calm && Math.sin(time * 1.4 + i * 2.3) > 0.86;
        c.fillStyle = blink ? palette[4] : mix(k.sky, 4, 0.45);
        c.fillRect(Math.floor(mod(dice(i) * w * 1.2 - cam * 0.05, w)), Math.floor(dice(i + 90) * (floor - 40)), 1, 1);
      }
    }
    for (let layer = 0; layer < 2; layer++) {
      const shift = cam * (layer === 0 ? 0.18 : 0.4);
      const base = floor - (layer === 0 ? 40 : 14);
      c.fillStyle = layer === 0 ? mix(k.far, k.sky, 0.45) : mix(k.near, k.sky, 0.3);
      for (let x = -mod(shift, 4); x < w; x += 4) {
        const up = Math.round(shape(k.shape, Math.round((x + shift) / 4), layer));
        c.fillRect(Math.floor(x), base - up, 5, h);
      }
    }
    if (!night) {
      // Pale, so that light letters stand out against them.
      c.globalAlpha = 0.5;
      const n = 3 + Math.ceil(w / 90);
      for (let i = 0; i < n; i++) {
        const s = i % 2 === 0 ? 2 : 3;
        const x = mod(i * 97 - cam * (0.06 + 0.03 * s) - (this.calm ? 0 : time * 3), w + 80) - 40;
        drawSprite(c, art.things.cloud, Math.round(x), 18 + ((i * 37) % Math.max(30, floor - 170)), s);
      }
      c.globalAlpha = 1;
    }
  }

  private lookAt(x: number): Look {
    const s = (x - this.foxAt) / this.pace;
    let i = 0;
    while (i < this.zones.length - 1 && s >= this.zones[i + 1].at) i++;
    return looks[this.zones[i].look];
  }

  private paintGround(): void {
    const c = this.front;
    const cam = Math.round(this.scroll * this.pace);
    const floor = this.groundY;
    c.clearRect(0, 0, this.w, this.h);
    for (let t = Math.floor(cam / TILE); t * TILE < cam + this.w; t++) {
      const k = this.lookAt(t * TILE);
      const x = t * TILE - cam;
      c.fillStyle = palette[k.earth];
      c.fillRect(x, floor, TILE, GROUND);
      c.fillStyle = palette[k.top];
      c.fillRect(x, floor, TILE, 4);
      for (let i = 0; i < 3; i++) c.fillRect(x + i * 4 + mod(t, 2), floor + 4, 2, 1 + mod(t * 5 + i, 3));
      c.fillStyle = palette[k.light];
      c.fillRect(x, floor, TILE, 1);
      const n = mod(t * 31, 11);
      c.fillStyle = palette[k.dark];
      if (n < 6) c.fillRect(x + 2 + (n % 5), floor + 11 + (n % 4), 4, 2);
    }
    c.fillStyle = 'rgba(26, 28, 44, 0.35)';
    c.fillRect(this.foxAt - 3, floor, 8 - Math.min(4, Math.floor(this.up / 6)), 1);
  }

  private paintThings(dt: number, time: number): void {
    const c = this.back;
    const cam = Math.round(this.scroll * this.pace);
    const floor = this.groundY;
    // Something grows here now and then, never where he hops.
    for (let t = Math.floor(cam / TILE); t * TILE < cam + this.w; t++) {
      if (dice(t) < 0.72 || this.toRock(t * TILE + 6) < 26) continue;
      const k = this.lookAt(t * TILE);
      const what: Sprite = art.things[k.props[Math.floor(dice(t + 500) * k.props.length)]];
      drawSprite(c, what, t * TILE - cam + 2, floor - what.length);
    }

    const end = this.max * this.pace + this.foxAt;
    for (let x = this.foxAt + FIRST_ROCK; x < end - 40 && x < cam + this.w + 8; x += JUMP_EVERY) {
      if (x > cam - 8) drawSprite(c, art.things.rock, x - cam - 6, floor - 10, 2);
    }

    const bell = Math.round(end + 16 - cam);
    if (bell < this.w + 20) {
      if (this.rung >= 0) this.rung += dt;
      const sway = this.rung >= 0 && this.rung < 2.4 && !this.calm ? Math.round(Math.sin(this.rung * 22) * 2.4) : 0;
      c.fillStyle = palette[15];
      c.fillRect(bell + 24, floor - 32, 3, 32);
      c.fillRect(bell + 6, floor - 32, 21, 3);
      drawSprite(c, art.things.bell, bell + sway + 3, floor - 29);
    }

    const spin = this.calm ? 0 : Math.floor(time * 5) % 4;
    for (let i = this.coins; i < 48; i++) {
      const at = this.coinX(i);
      const x = Math.round(at - cam);
      if (x > this.w) break;
      const y = floor - 13 - Math.round(this.hop(at));
      drawSprite(c, spin === 2 ? art.things.coinThin : art.things.coin, x, y);
    }

    this.fox(c, floor);
    this.paintBits(c, dt);
  }

  private fox(c: CanvasRenderingContext2D, floor: number): void {
    const up = this.calm ? 0 : Math.round(this.up);
    const airborne = up > 0 && !(up === 10 && this.still > 0.1);
    const cheer = this.rung >= 0 && this.rung < 2.4 && !this.calm ? Math.round(Math.abs(Math.sin(this.rung * 7)) * 9) : 0;
    const running = this.still < 0.12;
    const pose = this.calm ? 0 : airborne || cheer > 1 ? 3 : running ? 1 + (Math.floor(this.stride / 6) % 2) : 0;
    const s = art.fox[pose];
    const dy = floor - s.length - up - cheer;
    drawSprite(c, s, this.foxAt - 6, dy, 1, this.left);
  }

  private paintBits(c: CanvasRenderingContext2D, dt: number): void {
    this.bits = this.bits.filter((b) => (b.life -= dt) > 0);
    for (const b of this.bits) {
      b.vy += 130 * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      c.fillStyle = b.color;
      c.fillRect(Math.round(b.x), Math.round(b.y), 2, 2);
    }
  }
}
