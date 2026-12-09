# Personal CV website — arsotirchellis.github.io/me

Personal CV / portfolio of **Archontellis Rafail Sotirchellis** (Associate Director
of Engineering at GWI). A single static page, no build step, no framework.

- **Live site:** https://arsotirchellis.github.io/me/
- **Deployment:** GitHub Actions (`.github/workflows/pages.yml`) packages an
  explicit allowlist of public site assets on pushes to `main` and deploys to
  GitHub Pages. Non-site files (`AGENTS.md`, `CLAUDE.md`, `README.md`,
  `AUDIT.md`, `scripts/`, `design-system/`) are never published.

## Files

| Path | Purpose |
| --- | --- |
| `index.html` | The whole site: markup, CSS, and JS in one file. |
| `Archontellis-Rafail-Sotirchellis-CV.pdf` | Pre-generated CV download, committed to the repo. The "Download CV" button links to it. |
| `scripts/generate-pdf.sh` | Regenerates and validates the PDF from `index.html` via headless Chrome (CDP). |
| `images/companies/` | Active company logos shown in the Experience section (`GWI-logo.jpg`, `microsoft_logo.jpeg`, `Cycom-logo.png`). |
| `design-system/` | The "Typeset" design system: `DESIGN.md` (canonical spec), `tokens.css` (drop-in stylesheet), `starter.html` (blank wired-up page). `index.html` inlines `tokens.css` followed by a clearly-marked CV-local section — shared changes must be mirrored both ways. |
| `404.html`, `robots.txt`, `sitemap.xml`, `favicon.ico` | Deployed site metadata and error page. |
| `.github/workflows/pages.yml` | Allowlisted GitHub Pages deployment workflow (SHA-pinned actions). |
| `AGENTS.md`, `CLAUDE.md`, `README.md`, `LICENSE` | Repository documentation, agent instructions (`CLAUDE.md` imports `@AGENTS.md`), and MIT license. |

## Design direction (keep this)

The page is set like a finely typeset document, not a web app: **minimal,
quiet, few colors**. Hairlines and whitespace separate sections — no cards, no
chips, no gradients, no hover-lift effects. Don't add visual chrome; add
hierarchy through type.

- **Type:** Newsreader (serif) for the name, italic tagline, company names,
  and `.nav-brand`; Source Sans 3 for everything else. Section headings are
  uppercase letter-spaced labels (`text-transform: uppercase`). Dates use
  `font-variant-numeric: tabular-nums`.
- **Color:** paper, ink, muted blue-grey, hairline border, accessible link
  underline (`--underline`), and **one** slate accent (`--accent`) used
  sparingly — eyebrow, link hover, focus rings. Company logos are the only
  other color on the page (`--logo-bg` for non-bleed marks).
- **Layout:** a single ~720px reading column wrapped in `<main id="main">`
  with a focus-visible `.skip-link`. Experience uses a hanging-date grid
  (`.role`: 168px muted date column + content). Skills are a `<dl>` of
  definition rows, values separated by middots.

## Architecture decisions (keep these)

- **One self-contained `index.html`.** No bundler, no CSS/JS files, no npm.
  The only external requests are Google Fonts (Newsreader + Source Sans 3).
  Icons are inline SVG — do not reintroduce icon-font CDNs (Font Awesome was
  removed deliberately).
- **CSP & security metadata:** `<meta http-equiv="Content-Security-Policy">`
  pins exact SHA-256 hashes for every inline `<script>` block (no
  `'unsafe-inline'` in `script-src`). If you edit any inline `<script>` in
  `index.html` or `design-system/starter.html`, recompute and update its
  `'sha256-...'` hash in the CSP `<meta>` tag (running `./scripts/generate-pdf.sh`
  will fail if any CSP violation is logged in Chrome).
- **Theming** uses CSS custom properties on `:root` (light),
  `:root[data-theme="dark"]`, and `@media (prefers-color-scheme: dark)`
  (JS-disabled fallback). A tiny inline `<script>` in `<head>` sets
  `data-theme` and `<meta name="theme-color">` before first paint using the
  namespaced `'me:theme'` key in `localStorage` (validated against
  `'dark' | 'light'`). Always use CSS custom properties (`--bg`, `--text`,
  `--muted`, `--border`, `--underline`, `--accent`, `--accent-soft`,
  `--logo-bg`) — never hardcode colors — so light, dark, and print all work.
- **Scroll-reveal**: sections carry `class="reveal"`; an isolated
  IntersectionObserver adds `.in` (with a `try/catch` fallback so script
  errors can never leave sections hidden). Animations and `body` transitions
  are disabled under `prefers-reduced-motion` and forced visible in print.
  New sections should get `class="reveal"` too.
- **List markers**: `.role ul` uses normal-flow CSS `list-style-type` /
  `::marker` (never `position: relative` / `position: absolute`), which keeps
  Chromium's PDF paint order aligned with DOM order for ATS parsers.
- **Structured data**: a JSON-LD `Person` block sits at the bottom of the page;
  update it when the job title or links change.

## PDF workflow (important)

The PDF is **not** generated in the browser. It is rendered ahead of time from
the page's `@media print` styles and committed:

```bash
./scripts/generate-pdf.sh
```

- Uses headless Chrome/Chromium via CDP (auto-discovers macOS Chrome or Linux
  `google-chrome`/`chromium`, or set `CHROME=/path/to/chrome`), serves the repo
  over ephemeral localhost HTTP, requests static TrueType weights from Google
  Fonts so Skia/PDF embeds clean CID TrueType fonts (zero Type 3 outlines),
  waits for `document.fonts.ready`, checks for zero JS/CSP console errors,
  sanitizes PDF `/Info` metadata, validates with `pdffonts`/`pdfinfo`, and
  atomically replaces `Archontellis-Rafail-Sotirchellis-CV.pdf`.
- **Run it after every content change to `index.html` and commit the updated
  PDF together with the HTML** — otherwise the downloadable CV goes stale.
- Layout is controlled by the `@media print` block in `index.html`: nav,
  download button, skip-link, and footer are hidden; `.print-only` spans
  reveal full email and profile URLs; light theme is forced; `h2` and
  `.job-head` set `break-after: avoid`; `.skills`, `.job-head`, and `.role`
  set `break-inside: avoid`.

## Editing content

- **New role at an existing company:** add a `<div class="role">` at the *top*
  of that company's roles (newest first): a `.role-dates` cell, then a `<div>`
  with `<h4>` title and a `<ul>` of bullets. Close the previous role's date
  range.
- **New company:** copy an existing `<article class="job">` — a `.job-head`
  (optional 32px-tall `alt=""` logo from `images/companies/` with explicit
  `width`/`height`, serif `<h3>`, right-aligned `.company-duration`) followed
  by `.role` blocks. Companies without a logo simply omit the `<img>`.
- **Education entries:** use `<h3>` for degree titles (directly under `<h2>Education</h2>`)
  to preserve strict heading hierarchy.
- **Job title changes** must be reflected in all places:
  1. `<title>`
  2. `<meta name="description">`, `<meta property="og:description">`, and `<meta name="twitter:description">`
  3. Hero `.eyebrow`
  4. About bio paragraph (if role scope changes)
  5. Experience top role `<h4>`
  6. JSON-LD `jobTitle`
  7. `AGENTS.md` intro line
- **Date formats:** use `Mon YYYY – Mon YYYY` (or `Mon YYYY – Present`) for
  recent roles where months matter, `YYYY – YYYY` for earlier roles/degrees,
  and condensed `Mon – Mon YYYY` in `.company-duration` for same-year
  internships.
- **Projects section (planned):** when personal projects/applications are
  ready, insert a `<section id="projects" class="reveal">` between Experience
  and Education using `<article class="job">` + `.role` blocks (no cards) and
  add `<a href="#projects">Projects</a>` to `.nav-links`:

  ```html
  <section id="projects" class="reveal">
      <h2>Projects</h2>
      <article class="job">
          <div class="job-head">
              <h3>Project name</h3>
              <span class="company-duration">2026</span>
          </div>
          <div class="role">
              <div class="role-dates"><a href="https://github.com/arsotirchellis/project" target="_blank" rel="noopener noreferrer">Source<span class="sr-only"> (opens in new tab)</span></a></div>
              <div>
                  <ul>
                      <li>One-sentence description of what it does and why it exists.</li>
                      <li>Technologies: Go, React.</li>
                  </ul>
              </div>
          </div>
      </article>
  </section>
  ```

## Verifying changes

Verify visually and structurally before committing:

```bash
python3 -m http.server 8123   # then open http://127.0.0.1:8123/
./scripts/generate-pdf.sh     # also verifies zero CSP/JS errors + CID fonts
```

Check light **and** dark themes (toggle in the nav), a `320px`–`390px` mobile
viewport (zero horizontal overflow), then eyeball the rendered PDF pages
(`pdftoppm -png`).
