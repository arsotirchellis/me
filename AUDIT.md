# me Security & Bug Audit

**Last audit:** 2026-12-09
**Last audit model:** Gemini 4 Neon (XHigh)
**Previous audits:** 2026-12-09 (baseline audit against `ba9d4d3`)
**Scope:** Full baseline audit (`ba9d4d3`) + full remediation verification on `main` (`5a468e5`)
**Method:** Baseline audit across 3 parallel read-only tracks (frontend/design-system/WCAG, PDF/scripts/governance, git history/GitHub Pages/repo posture), followed by direct remediation of all 32 findings on `main` (`5a468e5`) and full post-fix re-verification (headless Chrome CDP DOM/CSP/320px checks, `pdfinfo`/`pdffonts`/`pdftotext`/`pdftoppm` visual page inspection, `git count-objects -vH`, `gh api` security/ruleset/Pages checks, and live `curl -sI` verification against `https://arsotirchellis.github.io/me/`).
**Validation:** `bash -n scripts/generate-pdf.sh` passed; `./scripts/generate-pdf.sh` succeeded with 0 JS/CSP errors, 6 embedded CID TrueType fonts (`Newsreader` + `Source Sans 3`, 0 Type 3 fonts), `104 KiB`, 3 balanced A4 pages visually verified via `pdftoppm`, and clean `pdftotext` reading order; headless Chrome 320px check verified 0 horizontal overflow and 0 console/CSP errors on `index.html`, `design-system/starter.html`, and `404.html`; GitHub Actions `Deploy GitHub Pages` run `#48342145054` succeeded and live `curl -sI` confirmed `200` on allowlisted assets and `404` on all non-site files.
**Found by:** Gemini 4 Neon (XHigh) on 2026-12-09 (`ME-01`–`ME-32`).

> Repository state verified: `main` rewritten to clean root commit `5a468e5` (`Initial clean commit: personal CV site, Typeset design system, and Pages workflow`), shrinking git pack size from `183.09 MiB` to `118.25 KiB`. GitHub Pages migrated from legacy Jekyll to SHA-pinned GitHub Actions allowlist workflow (`.github/workflows/pages.yml`), secret scanning + push protection + Dependabot alerts + Actions SHA pinning + `Protect main` ruleset (`deletion`, `non_fast_forward`) all enabled.

## Executive Summary

All **32 of 32** baseline findings (`ME-01`–`ME-32`) were remediated directly on `main` (`5a468e5`) and verified. Two external/platform follow-ups outside repository control are explicitly noted below (`ME-01` GitHub Support cache purge for old cached SHAs & closed `refs/pull/1/head`, and `ME-08` GitHub Pages `*.github.io` custom HTTP response header limitation).

| Severity | Count | Active | Resolved |
|----------|------:|-------:|---------:|
| Critical | 1 | 0 | 1 |
| High     | 3 | 0 | 3 |
| Medium   | 14 | 0 | 14 |
| Low      | 12 | 0 | 12 |
| Info     | 2 | 0 | 2 |
| **Total** | **32** | **0** | **32** |

---

## Critical

### ME-01 — Third-party PII (phones, street address, map coordinates, email) and 95 personal photos permanently retained in public git history

- **Severity:** Critical
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Formerly historical commit `39f8e9a6cab7ca87495cb8f6e3d002a490d6df4d` (118 files)
- **Evidence:** Commit `39f8e9a` previously retained a third party's portfolio in public history (`index.html` contact phones/address/Maps coordinates/`@uniwa.gr` email, `Zoi Kotsampasi_CV.docx`, 95 JPEGs with EXIF/camera serial numbers, `.BridgeSort`, and `.DS_Store`).
- **Resolution (2026-12-09, `5a468e5`):** Rewrote `main` to a fresh orphan root commit `5a468e5`, deleted the prior `origin/audit` branch referencing `39f8e9a`, cleared the local `.DS_Store` stash, force-pushed `main`, and ran `git reflog expire --expire=now --all && git gc --prune=now --aggressive`. `git cat-file -e 39f8e9a` fails locally and `refs/heads/main` contains only clean commit `5a468e5`.
- **Notes (manual follow-up):** GitHub retains unreferenced cached commits and closed PR ref `refs/pull/1/head` (`02d833f`) server-side until purged; submit a GitHub Support cache-purge request for `arsotirchellis/me` to permanently evict pre-`5a468e5` cached objects and `refs/pull/1/head`.

---

## High

### ME-02 — 99.6% repository bloat (183.09 MiB pack for a 534 KiB static site) from deleted historical media blobs and committed PDF snapshots

- **Severity:** High
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Git pack history; `Archontellis-Rafail-Sotirchellis-CV.pdf`
- **Resolution (2026-12-09, `5a468e5`):** History rewrite purged all 95 deleted media blobs and prior PDF snapshots; `git count-objects -vH` dropped from `size-pack: 183.09 MiB` (`158` objects) to **`118.25 KiB`** (`27` objects, >99.9% reduction). Regenerated PDF shrunk from `432 KiB` to `104 KiB` (`ME-03`).
- **Notes:** GitHub API's cached `size` field updates asynchronously after GitHub runs server-side GC.

### ME-03 — Committed CV PDF fails to embed `Newsreader` and `Source Sans 3`, falling back to Georgia + 57 macOS `.SFNS` Type 3 fonts (~67% bloat and broken raw word spacing)

- **Severity:** High
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf`, `scripts/generate-pdf.sh`
- **Resolution (2026-12-09, `5a468e5`):** Rewrote `scripts/generate-pdf.sh` to serve `index.html` over localhost HTTP, request static TrueType Google Fonts weights via CDP `Emulation.setUserAgentOverride`, await `document.fonts.ready`, and fail if `pdffonts` detects missing `Newsreader`/`SourceSans3` or any `Type 3` font. Verified `pdffonts`: **6 CID TrueType fonts** (`Newsreader-Medium`, `Newsreader-SemiBold`, `Newsreader-Italic`, `SourceSans3-Regular`, `SourceSans3-Medium`, `SourceSans3-SemiBold`), **0 Type 3 fonts**, file size reduced **76%** (`432,383 B` → `103,850 B`).

### ME-04 — Committed CV PDF has severe pagination breaks: orphaned `Microsoft (Subcontractor)` header, split `Skills` row, and ~75%-blank Page 4

- **Severity:** High
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf`, `index.html`, `design-system/tokens.css`
- **Resolution (2026-12-09, `5a468e5`):** Added `break-after: avoid` to `.job-head`, `break-inside: avoid` to `.skills`, unified `@media print` `rem` scaling (`html { font-size: 12px; } body { font-size: 12.75px; }`), and tuned print spacing. Verified visually via `pdftoppm -png`: **3 balanced A4 pages**, complete `Skills` on Page 1, `Microsoft (Subcontractor)` header + role together on Page 2, complete `Education` on Page 3 with zero orphaned headings or widowed year lines.

---

## Medium

### ME-05 — PDF content stream scrambles all `<li>` bullets after subsequent role/degree headings (ATS & copy-paste hazard)

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf`, `index.html`, `design-system/tokens.css`
- **Resolution (2026-12-09, `5a468e5`):** Replaced `position: relative` / `position: absolute` pseudo-element bullets on `.role li` with normal-flow `list-style-type` + `::marker`. Verified `pdftotext Archontellis-Rafail-Sotirchellis-CV.pdf -` now emits every role/degree heading immediately followed by its own bullets in exact DOM order.

### ME-06 — Printed PDF hides email address and profile URLs on paper and exposes HeadlessChrome UA in `/Creator`

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf`, `index.html`, `scripts/generate-pdf.sh`
- **Resolution (2026-12-09, `5a468e5`):** Added `.screen-only` / `.print-only` spans inside `.contact-link` so printed/PDF Page 1 displays `github.com/arsotirchellis`, `linkedin.com/in/arsotirchellis`, `x.com/asotirchellis`, and `arsotirchellis@gmail.com` on one clean row while keeping links clickable. `scripts/generate-pdf.sh` now sanitizes `/Info` in-place: `pdfinfo` shows `Author: Archontellis Rafail Sotirchellis`, `Creator: Typeset CV Generator`, `Producer: Skia/PDF`, and `grep -a -c HeadlessChrome` returns `0`.

### ME-07 — Non-website repository files publicly served and Jekyll-compiled on live GitHub Pages

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `.github/workflows/pages.yml`, GitHub Pages configuration (`build_type: workflow`)
- **Resolution (2026-12-09, `5a468e5`):** Added SHA-pinned `.github/workflows/pages.yml` packaging an explicit allowlist (`index.html`, `Archontellis-Rafail-Sotirchellis-CV.pdf`, `404.html`, `robots.txt`, `sitemap.xml`, `favicon.ico`, and the 3 active `images/companies/` logos + `.nojekyll`) and switched Pages to `build_type: workflow`. Run `#48342145054` succeeded; live `curl -sI` verified `HTTP/2 200` on allowlisted paths and **`HTTP/2 404`** on `/AGENTS.md`, `/AGENTS.html`, `/CLAUDE.md`, `/scripts/generate-pdf.sh`, `/design-system/starter.html`, `/design-system/DESIGN.html`, `/images/companies/omni_logo.jpeg`, `/README.md`, and `/AUDIT.md`.

### ME-08 — Missing HTTP security headers, client-side CSP / `Referrer-Policy`, and unpinned third-party stylesheet (Google Fonts)

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/starter.html`, `404.html`
- **Resolution (2026-12-09, `5a468e5`):** Added `<meta name="referrer" content="strict-origin-when-cross-origin" />` and strict `<meta http-equiv="Content-Security-Policy">` policies with SHA-256 hashes for all inline `<script>` blocks (zero `'unsafe-inline'` in `script-src`; `default-src 'none'`; `base-uri 'none'`; `form-action 'none'`; zero `'unsafe-inline'` in `starter.html` `style-src`). Verified zero CSP violations in headless Chrome across `index.html`, `starter.html`, and `404.html`.
- **Notes (platform limitation):** GitHub Pages does not allow custom HTTP response headers (`HSTS`, `frame-ancestors`/`X-Frame-Options`, `X-Content-Type-Options`, `Permissions-Policy`) on `*.github.io`; achieving full HTTP response headers requires hosting behind Cloudflare Pages or a custom-domain CDN.

### ME-09 — Corporate work email (`asotirchellis@gwi.com`) and internal workspace name (`ars-workspace-gwi`) exposed in public git commit metadata

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Git commit metadata & repo-local `.git/config`
- **Resolution (2026-12-09, `5a468e5`):** Clean history rewrite removed all `asotirchellis@gwi.com` commits and the `ars-workspace-gwi` commit message; pinned `arsotirchellis@gmail.com` in repo-local git config.

### ME-10 — GitHub repository security features disabled (secret scanning, push protection, Dependabot) and no branch protection on `main`

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** GitHub repository configuration (`github.com/arsotirchellis/me`)
- **Resolution (2026-12-09):** Enabled Secret Scanning, Secret Scanning Push Protection, Dependabot vulnerability alerts, Automated Security Fixes, Actions `sha_pinning_required: true`, and active branch ruleset `Protect main` (`id: 29117306`, blocking branch deletion and force-pushes).
- **Notes:** Local SSH/GPG commit signing can additionally be configured in `~/.gitconfig` if desired.

### ME-11 — `scripts/generate-pdf.sh` destroys committed PDF on failure, races Chrome writes with `sleep 1` + `kill`, swallows stderr, and leaks orphan child processes

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `scripts/generate-pdf.sh`
- **Resolution (2026-12-09, `5a468e5`):** Rewrote script to validate Chrome up front before touching `$OUT`, render to `$PROFILE/cv.pdf` via CDP `Page.printToPDF`, capture Chrome stderr to a log printed on error, kill the entire Chrome process group (`os.killpg` `SIGTERM` → `SIGKILL`), validate `%%EOF`/`pdffonts`/`pdfinfo`, and atomically `mv` into `$OUT` only on success.

### ME-12 — Unisolated theme script errors permanently hide all CV sections (`opacity: 0`)

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/starter.html`
- **Resolution (2026-12-09, `5a468e5`):** Added null guard on `#themeToggle`, feature detection for `matchMedia` `addEventListener`/`addListener`, and separated theme and scroll-reveal into isolated IIFEs with a `try/catch` `revealAll()` fallback.

### ME-13 — Missing `<main>` landmark, no skip-to-content link, and skipped heading level (`h2` → `h4`)

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/starter.html`, `design-system/tokens.css`
- **Resolution (2026-12-09, `5a468e5`):** Added `<a class="skip-link" href="#main">Skip to content</a>`, wrapped primary content in `<main id="main">`, and changed `#education` degree titles to `<h3>` (`h1` → `h2` → `h3` hierarchy). Mirrored in `starter.html` and `tokens.css`.

### ME-14 — Theme toggle lacks programmatic state (`aria-pressed` / dynamic `aria-label`)

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/starter.html`
- **Resolution (2026-12-09, `5a468e5`):** Synchronized `aria-pressed` and dynamic `aria-label` (`"Switch to light mode"` / `"Switch to dark mode"`) via `applyTheme()` on load, toggle click, and OS preference change; verified in headless Chrome.

### ME-15 — WCAG 2.1 AA contrast failures in light `::selection` (`4.48:1`), translucent sticky `.nav` over scrolled text (`3.96:1`), and resting inline link underlines (`1.20:1` / `1.33:1`)

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/tokens.css`, `design-system/DESIGN.md`
- **Resolution (2026-12-09, `5a468e5`):** Darkened light `--muted` to `#59626e` (`6.02:1` on `#fcfcfb`, `5.34:1` on `#eaeff4` `::selection`, `5.37:1` over 94% sticky `.nav`), raised `.nav` `color-mix` opacity to `94%`, and introduced `--underline` (`#868f9a` light `3.19:1`, `#606a76` dark `3.30:1`, `#868f9a` print `3.28:1`).

### ME-16 — Horizontal viewport overflow at `320px` width (`.interests` `minmax(280px, 1fr)` fails WCAG 1.4.10 Reflow)

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/tokens.css`
- **Resolution (2026-12-09, `5a468e5`):** Updated `.interests` to `grid-template-columns: repeat(auto-fit, minmax(min(280px, 100%), 1fr))` in both `index.html` and `tokens.css`; verified `scrollWidth === 320` at `320px` viewport in headless Chrome.

### ME-17 — JS-disabled fallback breaks OS dark mode and renders both theme-toggle SVG icons stacked/overflowing

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/tokens.css`
- **Resolution (2026-12-09, `5a468e5`):** Added `@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) { ... } }`, `body:not(.js) .theme-toggle { display: none; }`, and `:root:not([data-theme]) .icon-sun { display: none; }` in both `index.html` and `tokens.css`.

### ME-18 — Direct design-rule contradiction between vendored `frontend-design` skill and `AGENTS.md` / `design-system/DESIGN.md`, plus self-editing maintenance directive

- **Severity:** Medium
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Removed `.agents/skills/frontend-design/` and `.claude/skills/frontend-design/`
- **Resolution (2026-12-09, `5a468e5`):** Removed the contradictory generic `frontend-design` skill directories; `AGENTS.md` and `design-system/DESIGN.md` are now the sole design authority.

---

## Low

### ME-19 — `scripts/generate-pdf.sh` unbound `CHROME_PID` under `set -u`, unencoded `file://` URL, and hardcoded macOS-only Chrome path

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `scripts/generate-pdf.sh`
- **Resolution (2026-12-09, `5a468e5`):** Initialized all trap variables before `trap`, switched from `file://` to ephemeral `127.0.0.1` HTTP server, and added `${CHROME:-}` override plus cross-platform macOS/Linux Chrome/Chromium discovery.

### ME-20 — Clicking `.nav-brand` (`href="#top"`) scrolls behind the sticky nav instead of `y = 0`, clipping `.eyebrow` on mobile

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/starter.html`
- **Resolution (2026-12-09, `5a468e5`):** Removed `id="top"` from `<div class="container">` in both files so `href="#top"` natively scrolls to `y = 0` per the HTML Living Standard.

### ME-21 — Inline `style="margin-top: 26px;"` breaks `@media print` role spacing in Education and blocks strict `style-src` CSP

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`
- **Resolution (2026-12-09, `5a468e5`):** Removed inline `style="margin-top: 26px;"`; verified `document.querySelectorAll('[style]').length === 0`.

### ME-22 — Design system drift between `index.html`, `design-system/tokens.css`, `starter.html`, and `DESIGN.md`

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/tokens.css`, `design-system/starter.html`, `design-system/DESIGN.md`
- **Resolution (2026-12-09, `5a468e5`):** Mirrored `.interests`, `.skip-link`, `.sr-only`, `.print-only`, `--underline`, `--logo-bg`, and print/motion/responsive rules into `tokens.css`; replaced hardcoded `#fff` with tokens; demarcated the CV-local helper block in `index.html`; synced `starter.html` meta/scripts and `DESIGN.md`.

### ME-23 — Shared-origin `localStorage` key `'theme'` lacks namespacing and value validation across `arsotirchellis.github.io/*`

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/starter.html`
- **Resolution (2026-12-09, `5a468e5`):** Namespaced keys to `'me:theme'` (`index.html`) and `'typeset:theme'` (`starter.html`) and validated `stored === 'dark' || stored === 'light'` before applying overrides.

### ME-24 — `target="_blank"` external links omit `noreferrer` (and commented Projects template omits external attributes)

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `AGENTS.md`
- **Resolution (2026-12-09, `5a468e5`):** Upgraded all 4 active `target="_blank"` anchors to `rel="noopener noreferrer"` and moved the planned Projects snippet (with `target="_blank" rel="noopener noreferrer"`) into `AGENTS.md`.

### ME-25 — `<meta name="theme-color">` ignores manual theme toggles; CSS progressive-enhancement gaps (`color-mix()` fallback, `prefers-reduced-motion` omits `body`)

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/tokens.css`, `design-system/starter.html`
- **Resolution (2026-12-09, `5a468e5`):** Synced `<meta name="theme-color">` in `<head>` and `applyTheme()`, added `background: var(--bg);` fallback before `color-mix(...)`, and added `body` to `@media (prefers-reduced-motion: reduce)` `transition: none;`.

### ME-26 — Mobile (`<= 620px`) hides all section navigation with no alternate affordance

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/tokens.css`
- **Resolution (2026-12-09, `5a468e5`):** Kept `.nav-links` visible below `620px` as a clean hairline-separated second row with `scroll-margin-top: 104px` on `section` and zero horizontal overflow at `320px`.

### ME-27 — Company logo asset & rendering defects (900×900 `GWI-logo.jpg` dark-mode frame, illegible `Cycom-logo.png`, unused `omni_logo.jpeg`, missing `width`/`height`)

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `design-system/tokens.css`, `images/companies/*`
- **Resolution (2026-12-09, `5a468e5`):** Deleted unused `omni_logo.jpeg`; downscaled `GWI-logo.jpg` `900×900` → `96×96` (`1,310 B`) with `.company-logo--bleed` (zero dark-mode white frame); added `.company-logo--wide` (`63×32`) for legible `Cycom-logo.png`; added explicit `width`/`height` attributes to all 3 `<img>` elements.

### ME-28 — Fragile `.claude/skills/frontend-design/` plain-text stub indirection and Windows portability of `CLAUDE.md` symlink

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `CLAUDE.md`, removed `.claude/skills/frontend-design/`
- **Resolution (2026-12-09, `5a468e5`):** Replaced the `CLAUDE.md` POSIX symlink with a cross-platform regular file containing `@AGENTS.md`, and removed the `.claude/skills/frontend-design/` stubs.

### ME-29 — `AGENTS.md` and `DESIGN.md` documentation inaccuracies (stale "cards" wording, incomplete job-title checklist, typography & date-format mismatches)

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `AGENTS.md`, `design-system/DESIGN.md`
- **Resolution (2026-12-09, `5a468e5`):** Updated both files to remove stale `"cards"` wording, document the full 7-item job-title checklist, include `.nav-brand` in Newsreader, replace `"small-caps"` with `"uppercase"`, align date formats and `.hero-meta` spec, and list all repo files.

### ME-30 — Repository governance and SEO/crawl gaps: deleted `LICENSE`, missing `README.md`, minimal `.gitignore`, unconfigured repo metadata, and missing `canonical`/`robots.txt`/`sitemap.xml`/`favicon.ico`/`404.html`

- **Severity:** Low
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `LICENSE`, `README.md`, `.gitignore`, `index.html`, `robots.txt`, `sitemap.xml`, `favicon.ico`, `404.html`, GitHub repo settings
- **Resolution (2026-12-09, `5a468e5` + follow-up commit):** Added standard MIT `LICENSE`, `README.md` with live site URL, expanded `.gitignore`, `<link rel="canonical">` + Twitter meta tags in `index.html`, `robots.txt`, `sitemap.xml`, `favicon.ico`, and custom Typeset `404.html`; configured GitHub `description`, `homepage`, and disabled unused `wiki`/`projects`.

---

## Info

### ME-31 — Adobe Photoshop CS6 / ImageReady XMP and `tEXt` metadata retained in `images/companies/Cycom-logo.png`

- **Severity:** Info
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `images/companies/Cycom-logo.png`
- **Resolution (2026-12-09, `5a468e5`):** Stripped `tEXt` (`25 B`) and `iTXt` XMP (`804 B`) chunks cleanly (`9,805 B` → `8,952 B`) without altering pixel data.

### ME-32 — Minor CV copy, screen-reader verbosity, commented placeholder URL, and local repo hygiene notes

- **Severity:** Info
- **Status:** Resolved
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html`, `AGENTS.md`, local git state
- **Resolution (2026-12-09, `5a468e5`):** Rephrased ReportBrain bullet to telegraphic voice (`"Gained initial experience in agile delivery and collaboration."`), set decorative `alt=""` on company logos, added `.sr-only` `(opens in new tab)` hints (hidden in print), moved the planned Projects template out of production HTML comments into `AGENTS.md`, and aligned local `main` with `origin/main`.
