# Pocket Pixels website

One page, built with Vite and TypeScript, without other libraries or outside requests.

```bash
npm install
npm run dev
npm run build
```

- **Store links:** fill in the two addresses in `src/site.ts`. Until then the page says "Coming to iPhone and Android".
- **Text:** `index.html`; the six shelves are in `src/art.ts`.
- **Art:** `src/art.json` and `public/shots/` come from the app. After changing a game, run this in the repository root:

  ```bash
  flutter test tool/website_art_test.dart
  ```

## Publishing

`.github/workflows/website.yml` builds the page for every push to `main` that touches `website/`, and puts it on GitHub Pages. Pull requests are only built.
Do this once in the repository on GitHub: Settings → Pages → Source: **GitHub Actions**.
