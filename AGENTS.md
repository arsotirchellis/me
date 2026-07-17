# Personal CV website — arsotirchellis.github.io/me

Personal CV / portfolio of **Archontellis Rafail Sotirchellis** (Associate Director
of Engineering at GWI). A single static page, no build step, no framework.

- **Live site:** https://arsotirchellis.github.io/me/
- **Deployment:** GitHub Pages serves the `main` branch directly. Pushing to
  `main` deploys — there is no CI, build, or preview environment.

## Files

| Path | Purpose |
| --- | --- |
| `index.html` | The whole site: markup, CSS, and JS in one file. |
| `Archontellis-Rafail-Sotirchellis-CV.pdf` | Pre-generated CV download, committed to the repo. The "Download CV" button links to it. |
| `scripts/generate-pdf.sh` | Regenerates the PDF from `index.html` via headless Chrome. |
| `images/companies/` | Company logos shown in the Experience section. |

## Architecture decisions (keep these)

- **One self-contained `index.html`.** No bundler, no CSS/JS files, no npm.
  The only external requests are Google Fonts (Inter). Icons are inline SVG —
  do not reintroduce icon-font CDNs (Font Awesome was removed deliberately).
- **Theming** uses CSS custom properties on `:root` (light) and
  `:root[data-theme="dark"]`. A tiny inline `<script>` in `<head>` sets
  `data-theme` before first paint (system preference, overridden by the
  `theme` key in `localStorage` when the user has clicked the toggle).
  When adding styles, always use the tokens (`--bg`, `--surface`, `--text`,
  `--muted`, `--border`, `--accent`, …) — never hardcoded colors — so both
  themes and print keep working.
- **Scroll-reveal**: sections carry `class="reveal"`; an IntersectionObserver
  adds `.in`. Animations are disabled under `prefers-reduced-motion` and
  forced visible in print. New sections should get `class="reveal"` too.
- **Structured data**: a JSON-LD `Person` block sits at the bottom of the page;
  update it when the job title or links change.

## PDF workflow (important)

The PDF is **not** generated in the browser. It is rendered ahead of time from
the page's `@media print` styles and committed:

```bash
./scripts/generate-pdf.sh
```

- Requires Google Chrome at `/Applications/Google Chrome.app`.
- Output: `Archontellis-Rafail-Sotirchellis-CV.pdf` at the repo root (A4,
  selectable text, working hyperlinks).
- **Run it after every content change to `index.html` and commit the updated
  PDF together with the HTML** — otherwise the downloadable CV goes stale.
- Layout is controlled by the `@media print` block in `index.html`: nav,
  download button, and footer are hidden; light theme is forced; long
  experience cards may flow across pages but individual roles never split.

## Editing content

- **New role at an existing company:** add a `<div class="role">` at the *top*
  of that company's `.roles` list (newest first), with `<h4>` title,
  `<p class="job-duration">` dates, and a `<ul>` of bullets. Close the previous
  role's date range.
- **New company:** copy an existing `.card.experience-block`. Use a 44px logo
  in `images/companies/` (any format, shown on a white chip), or the
  `.logo-fallback` div with initials when there is no logo.
- **Job title changes** must be reflected in four places: `<title>`,
  meta/OG descriptions, the hero eyebrow + tagline, and the JSON-LD block.
- **Projects section (planned):** a commented-out template already exists in
  `index.html` between Experience and Education. When personal
  projects/applications are ready, uncomment it, fill in the cards, and add
  `<a href="#projects">Projects</a>` to the nav. Owner plans to add these soon.
- Keep dates in the `Mon YYYY – Mon YYYY` format used throughout.

## Verifying changes

No tests. Verify visually:

```bash
python3 -m http.server 8123   # then open http://127.0.0.1:8123/
```

Check light **and** dark themes (toggle in the nav), a ~390px-wide mobile
viewport, then regenerate the PDF and eyeball its page breaks.
