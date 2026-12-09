# me Security & Bug Audit

**Last audit:** 2026-12-09
**Last audit model:** Gemini 4 Neon (XHigh)
**Previous audits:** None (baseline audit)
**Scope:** Full audit (personal CV website, committed PDF deliverable, Typeset design system, PDF generator script, agent skills/governance, git history, and live GitHub Pages deployment) — `origin/main` @ `ba9d4d3`
**Method:** Baseline audit (no prior `AUDIT.md` or `origin/audit`). Full inspection executed across 3 parallel read-only sub-agent tracks covering: (1) frontend HTML/CSS/JS, security, WCAG 2.1 contrast math, accessibility, design-system parity (`index.html`, `design-system/*`), and `images/companies/*`; (2) `scripts/generate-pdf.sh`, committed `Archontellis-Rafail-Sotirchellis-CV.pdf` (font/object/layout/ATS inspection), `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/`, and `.gitignore`; (3) complete git history blob/PII/size inventory, live `https://arsotirchellis.github.io/me/` HTTP headers and Jekyll exposure probing, and GitHub repository security configuration via `gh api`. All 32 findings were deduplicated and independently verified in the main thread against current code, PDF binaries (`pdfinfo`, `pdffonts`, `pdftotext`), WCAG contrast calculations, git pack stats, and live HTTP responses.
**Validation:** Documentation-only audit run (`AUDIT.md` only; `git diff --name-status HEAD origin/main` verified clean of non-`AUDIT.md` diffs; `git diff --check "$(git merge-base origin/main HEAD)"` passed with zero issues). Read-only static checks executed: `bash -n scripts/generate-pdf.sh` (passed), `pdfinfo` / `pdffonts` / `pdftotext` on `Archontellis-Rafail-Sotirchellis-CV.pdf`, Python WCAG contrast & git-blob verification, and live `curl -sI` / `gh api` checks. `scripts/generate-pdf.sh` was intentionally not executed because this run is documentation-only and running it destructively overwrites the committed PDF.
**Found by:** Gemini 4 Neon (XHigh) on 2026-12-09 (`ME-01`–`ME-32`).

> Repository state audited: new branch `audit` created from `origin/main` @ `ba9d4d3c1e72d85e29426d8605010373776dbb97` (`Redesign as minimal typeset document; add Typeset design system`). Note: local `main` (`bf49a6f`) was 2 commits behind `origin/main` with a dirty `.DS_Store` (stashed cleanly before switching to `audit`). Stack: single self-contained static `index.html` (1,062 lines; inline CSS/JS, Google Fonts Newsreader + Source Sans 3, JSON-LD `Person`), pre-generated `Archontellis-Rafail-Sotirchellis-CV.pdf` rendered via headless Chrome (`scripts/generate-pdf.sh`), `design-system/` ("Typeset" spec, `tokens.css`, `starter.html`), vendored `frontend-design` agent skill, served publicly from `main` `/` via legacy GitHub Pages (Jekyll) at `https://arsotirchellis.github.io/me/`.

## Executive Summary

| Severity | Count | Active |
|----------|------:|-------:|
| Critical | 1 | 1 |
| High     | 3 | 3 |
| Medium   | 14 | 14 |
| Low      | 12 | 12 |
| Info     | 2 | 2 |
| **Total** | **32** | **32** |

`arsotirchellis/me` is a public, zero-backend static CV website hosted on GitHub Pages. Because there is no server-side runtime, authentication layer, or third-party JavaScript, classic web-application attack classes (XSS, SQLi, auth bypass, SSRF) are absent from the current `index.html`. Instead, the repository's highest-severity risks sit in **public git history exposure**, **the committed CV PDF deliverable**, **live GitHub Pages publication boundaries**, **accessibility/fallback resilience**, and **repo/script operational hygiene**:

- **ME-01 (Critical — Public Third-Party PII in Git History):** Commit `39f8e9a` (`2023-02-10`, before the repo was repurposed as the owner's CV in `3a315ce`) permanently retains another individual's complete portfolio in this public repository — including two telephone numbers, a physical street address and postal code, an embedded Google Maps iframe with exact coordinates, a university email (`@uniwa.gr`), a `.docx` biographical CV, and 95 personal/copyrighted high-resolution photographs (with EXIF Artist/Copyright and 32 camera body serial numbers).
- **ME-02 (High — 99.6% Repo Bloat):** Those deleted media blobs account for `182.93 MiB` compressed (`185.03 MiB` raw) out of the `183.09 MiB` git pack — over 340× the size of the current `534 KiB` site — and committing regenerated binary PDFs (`501 KiB` → `432 KiB`) continues to accumulate binary history.
- **ME-03 / ME-04 / ME-05 / ME-06 (High & Medium — Broken Committed CV PDF):** The live downloadable `Archontellis-Rafail-Sotirchellis-CV.pdf` failed to embed `Newsreader` or `Source Sans 3` (falling back to Georgia + 57 macOS `.SFNS` Type 3 fonts that account for `~67%` / `288.8 KiB` of the file and strip word spaces in raw text extraction), has severe pagination breaks (orphaned `Microsoft (Subcontractor)` header on Page 2, split `Skills` row, ~75%-blank Page 4), scrambles all `<li>` bullets after subsequent role/degree headings in PDF paint order (ATS parsing hazard), and hides the actual email address and profile URLs on printed paper.
- **ME-07 / ME-08 / ME-09 / ME-10 (Medium — Live GitHub Pages & Repo Security Posture):** Legacy Jekyll serving publishes raw and compiled HTML versions of `/AGENTS.html`, `/CLAUDE.html`, `/scripts/generate-pdf.sh`, `/design-system/starter.html` (`© 2026 Your Name`), and unused `/images/companies/omni_logo.jpeg` at `HTTP 200`; live `200` responses lack HSTS/CSP/`X-Frame-Options`/`X-Content-Type-Options`/`Referrer-Policy` and `index.html` declares no client-side CSP or `referrer` meta; 3 commits expose work email `asotirchellis@gwi.com` and internal workspace name `ars-workspace-gwi`; and GitHub secret scanning, push protection, Dependabot, and `main` branch protection are all disabled.
- **ME-11 / ME-12–ME-18 (Medium — Script Reliability, Accessibility & Governance):** `scripts/generate-pdf.sh` deletes the committed PDF before checking Chrome exists and races Chrome writes with `sleep 1` + `kill`; an unguarded error in the bottom theme script permanently leaves every CV section invisible at `opacity: 0`; the page lacks `<main>`, a skip link, consistent heading levels (`h2` → `h4`), and `aria-pressed` on the theme toggle; light-mode contrast fails WCAG AA in `::selection` (`4.48:1`), translucent `.nav` (`3.96:1`), and link underlines (`1.20:1`/`1.33:1`); `.interests` overflows horizontally at `320px`; JS-disabled mode breaks OS dark mode and double-stacks the theme toggle icons; and the vendored `frontend-design` skill directly contradicts `AGENTS.md` and `design-system/DESIGN.md`.

---

## Critical

### ME-01 — Third-party PII (phones, street address, map coordinates, email) and 95 personal photos permanently retained in public git history

- **Severity:** Critical
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Historical commit `39f8e9a6cab7ca87495cb8f6e3d002a490d6df4d` (`index.html`, `Zoi Kotsampasi_CV.docx`, `photos/*`, `videos/gallery-v2/VIDEO.jpg`, `photos/gallery-p4/.BridgeSort`, 6 `.DS_Store` paths); deleted in `3a315ce7bb3e41d27fc75419917e71c770179cb4` and `c9f83a7209d78add2b6dbf7fc5d664489b555c20`
- **Evidence:**
  - `gh repo view arsotirchellis/me` confirms `visibility: PUBLIC` (`isPrivate: false`).
  - Commit `39f8e9a` (`2023-02-10`, message `init`, 118 files) committed a complete portfolio website for a third party (Zoi Kotsampasi) before the repository was repurposed in commit `3a315ce` (`2025-02-16`, message `CV`). Because Git preserves deleted objects in reachable history, all 118 files remain publicly downloadable from GitHub.
  - Verified third-party PII categories present in `39f8e9a` (raw private values intentionally withheld from this report):
    - `39f8e9a:index.html` (`14,319 B`): full name, Greek biographical copy, **2 telephone numbers** (1 Greek landline + 1 Greek mobile), **physical street address and postal code in Athens**, **embedded Google Maps iframe containing the exact street address and latitude/longitude coordinates**, **university email address (`@uniwa.gr`)**, and Facebook/Instagram profile links.
    - `39f8e9a:Zoi Kotsampasi_CV.docx` (blob `7a17f814`, `18,238 B`): 1-page Greek biographical CV / artist statement (~96 words: full name, academic degrees/institutions, studio founding date, exhibition cities) plus Word XML metadata (`docProps/core.xml`: 3-character `creator` and `lastModifiedBy`, created/modified `2023-01-07`, `Microsoft Office Word` v16.0). Note: the `.docx` itself does not contain the phone numbers, street address, or email — those reside in `39f8e9a:index.html`.
    - `39f8e9a:photos/*` & `39f8e9a:videos/gallery-v2/VIDEO.jpg`: **95 high-resolution JPEG files** (`194,022,528 B` / `185.03 MiB` raw), including mojibake-named portrait `photos/…—†-1.jpg` (`173,833 B`). All 95 JPEGs retain EXIF/XMP/IPTC metadata: **84** carry Artist/Creator & Copyright tags, **32** carry XMP `SerialNumber` (camera body serial numbers), and **94** carry camera make/model/lens/software/timestamps/`OriginalDocumentID`. (0 of 95 have populated GPS coordinates.)
    - `39f8e9a:photos/gallery-p4/.BridgeSort` (blob `bdf5136e`, `698 B`): Adobe Bridge XML listing original Greek filenames and timestamps.
    - 6 macOS `.DS_Store` paths (5 unique blobs: `.DS_Store` [`8,196 B`, tracked until `c9f83a7`], `lity/.DS_Store`, `lity/dist/.DS_Store`, `lity/vendor/.DS_Store`, `photos/.DS_Store`, `videos/.DS_Store` [`6,148 B` each]).
- **Impact:** Permanent, unauthenticated public disclosure of another person's personal contact information (landline, mobile, street address, map coordinates, email), equipment serial numbers, and 95 personal/copyrighted high-resolution photographs on GitHub — creating GDPR/privacy exposure and unauthorized redistribution liability.
- **Verification:** `git show 39f8e9a --stat` lists all 118 added paths; inspecting `git show 39f8e9a:index.html` confirms the contact fields and Maps embed.
- **Fix:**
  - Permanently purge `39f8e9a` (and pre-CV commits) from Git history — either by squashing `origin/main` into a fresh orphan commit (cleanest for a personal CV repo with only 9 commits) or running `git filter-repo` to drop all pre-`3a315ce` trees/commits — and force-push `main`.
  - Contact GitHub Support to purge cached commit/blob views referencing `39f8e9a` (force-pushing alone does not immediately invalidate direct SHA URLs on GitHub).
  - Rotate/clean any local clones (`git gc --prune=now`) after rewriting.
- **Notes:** No secrets or owner private home address/phone were found in any commit (see "Items Checked and Clean"). This finding is strictly about third-party PII left behind when the repository was repurposed.

---

## High

### ME-02 — 99.6% repository bloat (183.09 MiB pack for a 534 KiB static site) from deleted historical media blobs and committed PDF snapshots

- **Severity:** High
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Git pack history (`39f8e9a`, `c9f83a7`, `ba9d4d3`); `Archontellis-Rafail-Sotirchellis-CV.pdf`
- **Evidence:**
  - `git count-objects -vH` reports `size-pack: 183.09 MiB` (`in-pack: 158`, `packs: 1`). GitHub API reports `size: 187921` KB (~`183.5 MiB`).
  - Full `git rev-list --objects --all` blob inventory: `195,857,316 B` (`186.78 MiB`) raw / `192,616,609 B` (`183.69 MiB`) compressed.
  - Current `origin/main` (`ba9d4d3`) tree has only **17 files totaling `546,936 B` (`534.12 KiB` raw / `322.9 KiB` compressed)** — `0.28%` of raw history (`0.17%` of compressed pack size).
  - Historical bloat breakdown:
    - Deleted third-party media (`39f8e9a`, 95 JPEG blobs): **`185.03 MiB` raw / `182.93 MiB` compressed (`99.58%` of compressed blob size)**. Just 9 JPEGs in `photos/gallery-v2/GAIA I_ZOI KOTSAMPASI (*.jpg)` total `140,843,633 B` (`134.32 MiB`), peaking at `19,888,249 B` (`a7dac01a`).
    - Vendored EOL JS/CSS in `39f8e9a` (`lity/` + `lity/vendor/jquery.js` v1.11.2, 4 blobs): `422,213 B` raw / `97,745 B` compressed.
    - Committed CV PDF snapshots: `c9f83a7` (`501,129 B` raw / `320,960 B` compressed) + `ba9d4d3` (`432,383 B` raw) — each content edit re-commits a fresh ~430–500 KiB incompressible binary blob.
- **Impact:** Every fresh clone or CI checkout transfers ~`183 MiB` to obtain a `38 KiB` HTML page. Even after purging `39f8e9a`, the current workflow of committing regenerated PDF binaries on every HTML change causes unbounded linear repository growth.
- **Fix:**
  - Eliminating `39f8e9a` via the history rewrite in `ME-01` immediately shrinks the repository by >99.5% (from ~`183 MiB` to `< 1 MiB`).
  - Long-term, generate `Archontellis-Rafail-Sotirchellis-CV.pdf` inside a GitHub Actions Pages deployment workflow rather than committing binary PDF snapshots into Git (or keep PDF size `< 80 KiB` by fixing `ME-03` if continuing to commit it).
- **Notes:** Closely coupled to `ME-01` in remediation, tracked separately because the ongoing binary-PDF commit model independently reintroduces bloat.

---

### ME-03 — Committed CV PDF fails to embed `Newsreader` and `Source Sans 3`, falling back to Georgia + 57 macOS `.SFNS` Type 3 fonts (~67% bloat and broken raw word spacing)

- **Severity:** High
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf`, `index.html:27`, `scripts/generate-pdf.sh:24-31`
- **Evidence:**
  - `pdffonts Archontellis-Rafail-Sotirchellis-CV.pdf` reports **60 embedded font objects**: 3 CID TrueType Georgia fonts (`Georgia`, `Georgia-Bold`, `Georgia-Italic`) and **57 Type 3 fonts** (`.SFNS-Regular`, `.SFNS-Bold`, `.SFNS-Regular_wdth_opsz_GRAD_wght2580000`, etc.). **Zero** `Newsreader` or `Source Sans 3` fonts are embedded.
  - Raw object breakdown of the `432,383 B` (`884` indirect objects) PDF:
    - `Type3GlyphStream`: `179,531 B` (`41.5%`)
    - `Font/Type3` dictionaries: `88,980 B` (`20.6%`)
    - `ToUnicodeCMap`: `20,293 B` (`4.7%`)
    - **~`288.8 KiB` (`~66.8%`)** is Type 3 system-font outline bloat (plus `17.8 KiB` xref overhead for 884 objects). By comparison, all 3 Georgia CID fonts total `35.4 KiB` (`8.2%`) and all 3 company logos total `32.5 KiB` (`7.5%`).
  - Content streams switch among Type 3 font subsets character-by-character; `pdftotext -raw` concatenates `.SFNS` body words without spaces (`AssociateDirectorofEngineering`, `Leadingtheteamsresponsiblefor...`), while Georgia headings preserve spaces.
  - Root cause: `index.html:27` loads Google Fonts with `&display=swap`, and `scripts/generate-pdf.sh:24-31` runs headless Chrome against `file://$REPO_ROOT/index.html` with a fresh `--user-data-dir` and no font-load synchronization, so Chrome prints immediately using fallback Georgia + macOS `.SFNS` variable fonts (which Skia/PDF rasterizes/outlines as 57 Type 3 fonts).
- **Impact:** The primary downloadable CV deliverable loses its entire "Typeset" typography (`Newsreader` + `Source Sans 3`), balloons to `432 KiB`, renders poorly in PDF viewers lacking Type 3 hinting, and degrades plain-text / ATS parser word tokenization.
- **Fix:**
  - Wait for `document.fonts.ready` before invoking `Page.printToPDF` (via Playwright/Puppeteer/CDP or Chrome `--virtual-time-budget`) and/or self-host static `.woff2`/`.ttf` font subsets so PDF generation works deterministically offline without falling back to macOS `.SFNS`.
  - Add a post-generation assertion in `scripts/generate-pdf.sh` (`pdffonts "$OUT"`) verifying `Newsreader` and `SourceSans3` are embedded and `Type 3` count is `0`.
- **Notes:** Verified directly via `pdffonts` (`60` font lines, `0` Newsreader/Source Sans 3) and `pdfinfo` (`432,383 bytes`).

---

### ME-04 — Committed CV PDF has severe pagination breaks: orphaned `Microsoft (Subcontractor)` header, split `Skills` row, and ~75%-blank Page 4

- **Severity:** High
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf` (Pages 1–4), `index.html:616-625`, `design-system/tokens.css:531-539`
- **Evidence:**
  - Verified directly via `pdfinfo` (`Pages: 4`, A4 `594.96 x 841.92 pts`) and `pdftotext -layout Archontellis-Rafail-Sotirchellis-CV.pdf -`:
    - **Page 1 → Page 2:** `SKILLS` places 4 rows (`LANGUAGES`, `AI & ML`, `INFRASTRUCTURE`, `OBSERVABILITY`) at the bottom of Page 1 and strands the single final row (`FRONTEND | React · Micro-frontends`) alone at the top of Page 2.
    - **Page 2 → Page 3:** The company heading `Microsoft (Subcontractor)   2019 – 2020 · Athens` (`.job-head`) sits **completely orphaned at the bottom of Page 2**, immediately followed by a form feed (`\f`), while its only role (`2019 – 2020   Full-Stack Engineer`) starts at the top of Page 3.
    - **Page 4:** Contains only `EDUCATION` (~8 lines of content, ~75% empty page), and wraps `Athens University of Economics and Business · Graduated Sep` / `2018` onto a single-word widow line.
  - Root cause in `index.html:616-625` (and `design-system/tokens.css:531-539`):
    ```css
    .job-head,
    .role,
    .education .role {
        break-inside: avoid;
    }
    h2 {
        break-after: avoid;
        margin-bottom: 16px;
    }
    ```
    `.job-head` sets `break-inside: avoid` but omits `break-after: avoid;`, and `.skills` has no `break-inside: avoid;`.
- **Impact:** Directly degrades the visual presentation of the live downloadable CV for hiring managers/recruiters (orphaned company heading detached from its job entry across a page break, split 5-row skills table, and a nearly blank trailing 4th page).
- **Fix:**
  - Add `break-after: avoid;` (and legacy `page-break-after: avoid;`) to `.job-head` in both `index.html` and `design-system/tokens.css` (or wrap `.job-head` + first `.role` so a company header can never be orphaned).
  - Add `break-inside: avoid;` to `.skills` (and `#skills` heading + list).
  - Tune `@media print` font size / vertical spacing so the full CV fits cleanly onto 2–3 balanced pages, and inspect rendered PNGs (`pdftoppm`) after regenerating.
- **Notes:** Deduplicates Track 1 (`@media print` missing `break-after: avoid`) and Track 2 (rendered PDF page inspection). Fixing `ME-03` (embedding `Source Sans 3` instead of `.SFNS`) will also change line metrics and should be tuned together with print spacing.

---

## Medium

### ME-05 — PDF content stream scrambles all `<li>` bullets after subsequent role/degree headings (ATS & copy-paste hazard)

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf` (Pages 2–4, content streams `Obj 65`, `Obj 74`, `Obj 81`), `index.html:436-449`, `design-system/tokens.css:308-321`
- **Evidence:**
  - Verified directly with `pdftotext Archontellis-Rafail-Sotirchellis-CV.pdf -` (default reading-order extraction):
    ```text
    Jul 2026 – Present   Associate Director of Engineering
    Apr 2024 – Jul 2026  Engineering Manager
    Apr 2022 – Apr 2024  Senior Software Engineer
    · Leading the teams responsible for GWI's AI infrastructure and products.
    · Led a team of senior backend, frontend, ML, and AI engineers building AI products at GWI.
    ...
    ```
  - On Page 2 (`Obj 65`), all non-positioned blocks (`MCID 7–17`, down to `Microsoft (Subcontractor)`) are emitted first, then `MCID 18–30` jumps back up the page to emit all `<li>` bullets from all three GWI roles in one contiguous lump. The same reordering happens on Page 3 (`Cycom Business Solutions` and `ReportBrain Limited` headings precede their bullets) and Page 4 (`High School Diploma` precedes the `BSc Computer Science` bullets in `pdftotext -raw`).
  - Root cause in `index.html:436-449` and `design-system/tokens.css:308-321`:
    ```css
    .role li {
        position: relative;
        padding-left: 18px;
        ...
    }
    .role li::before {
        content: "·";
        position: absolute;
        left: 2px;
        ...
    }
    ```
    Setting `position: relative` on every `<li>` promotes list items into Chromium's positioned paint layer, which Skia paints after all normal-flow blocks on the page.
- **Impact:** Applicant Tracking Systems (ATS), resume parsers, and plain copy-paste tools that read PDF content stream order (rather than geometry or PDF structure tags) detach every bullet from its corresponding role title and company, garbling parsed work history.
- **Fix:** Replace `position: relative` / `position: absolute` on `.role li` with normal-flow layout — e.g., `display: flex; gap: 10px;` (matching `.interests li` at `index.html:319-331`, which does not scramble) or native `::marker` styling — in both `index.html` and `design-system/tokens.css`.
- **Notes:** Visual layout on screen and in PDF viewers looks normal because coordinates are positioned explicitly; the defect specifically affects PDF content-stream extraction and ATS parsers.

---

### ME-06 — Printed PDF hides email address and profile URLs on paper and exposes HeadlessChrome UA in `/Creator`

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `Archontellis-Rafail-Sotirchellis-CV.pdf` (`Obj 1`, Page 1), `index.html:601-606, 640-642, 695-724`
- **Evidence:**
  - `pdftotext Archontellis-Rafail-Sotirchellis-CV.pdf -` Page 1 shows only the link labels:
    ```text
    GitHub   LinkedIn   X   Email
    ```
  - Because `index.html:601-606` hides `footer` and `index.html:640-642` removes link underlines without printing `href` values, neither `arsotirchellis@gmail.com` nor any GitHub/LinkedIn/X URL appears anywhere in visible text on Page 1–4. (Clickable PDF `/Annot /Link` URIs work in digital viewers, but vanish when printed on paper or parsed as plain text.)
  - Additionally, `pdfinfo` shows `/Creator: Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/149.0.0.0 Safari/537.36` and `/Producer: Skia/PDF m149` with no `/Author`; macOS Spotlight (`mdls`) surfaces that HeadlessChrome UA string as `kMDItemAuthors`.
- **Impact:** Anyone printing the CV on paper or running a text-only ATS parser has no visible email address or profile URL to contact the candidate. The `/Creator` field also leaks build-host OS/browser metadata into Finder/Spotlight author metadata.
- **Fix:**
  - Display the actual email address (and ideally compact handles/URLs, e.g. `arsotirchellis@gmail.com · github.com/arsotirchellis · linkedin.com/in/arsotirchellis`) visibly in `@media print` (via a `.print-only` contact line or `a[href^="mailto:"]::after`).
  - Optionally sanitize PDF `/Info` metadata (`/Author`, `/Creator`) via `qpdf` / `pypdf` / `exiftool` in the generator script.
- **Notes:** Deduplicates Track 1 #9 (part 2) and Track 2 #10.

---

### ME-07 — Non-website repository files publicly served and Jekyll-compiled on live GitHub Pages

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** GitHub Pages configuration (`build_type: legacy`, `source: main /`); `AGENTS.md`, `CLAUDE.md`, `scripts/generate-pdf.sh`, `design-system/DESIGN.md`, `design-system/starter.html`, `design-system/tokens.css`, `images/companies/omni_logo.jpeg`
- **Evidence:**
  - `gh api repos/arsotirchellis/me/pages` reports `"build_type": "legacy"`, `"source": {"branch": "main", "path": "/"}`, with no `_config.yml` `exclude:` and no `.nojekyll`.
  - Verified live via `curl -sI` on `https://arsotirchellis.github.io/me`:
    - `/AGENTS.md` → `HTTP/2 200` (`5,127 B`) and Jekyll-compiled **`/AGENTS.html`** / `/AGENTS` → `HTTP/2 200` (`11,632 B`, with GitHub Primer theme, Open Graph tags, and `<link rel="canonical">`)
    - `/CLAUDE.md` → `HTTP/2 200` (`5,127 B`, symlink dereferenced by Jekyll) and **`/CLAUDE.html`** / `/CLAUDE` → `HTTP/2 200` (`11,632 B`)
    - `/scripts/generate-pdf.sh` → `HTTP/2 200` (`1,237 B`, `application/x-sh`)
    - `/design-system/DESIGN.md` → `HTTP/2 200` and **`/design-system/DESIGN.html`** / `/design-system/DESIGN` → `HTTP/2 200` (`15,265 B`)
    - `/design-system/starter.html` → `HTTP/2 200` (`6,564 B`, live placeholder page reading `"A Display Headline Set in Newsreader"` and `"© 2026 Your Name"`)
    - `/design-system/tokens.css` → `HTTP/2 200` (`9,926 B`)
    - `/images/companies/omni_logo.jpeg` → `HTTP/2 200` (`3,007 B`, unused orphan asset)
  - Dot-prefixed paths (`/.agents/...`, `/.claude/...`, `/.gitignore`) currently return `404` only because Jekyll skips dotfiles by default.
- **Impact:** Internal AI agent instructions, unpublished roadmap notes, local shell scripts, placeholder template HTML (`"© 2026 Your Name"`), and unused images are publicly served as first-class pages under the personal CV URL and eligible for search-engine indexing. Legacy Jekyll builds also add unnecessary build latency for a plain static HTML site.
- **Fix:**
  - Switch GitHub Pages from `legacy` to a GitHub Actions workflow (`actions/upload-pages-artifact` + `actions/deploy-pages`) that packages an explicit allowlist (`index.html`, `Archontellis-Rafail-Sotirchellis-CV.pdf`, active `images/companies/*`, `robots.txt`, `sitemap.xml`, optional `404.html`).
  - If staying on legacy Pages, add a `_config.yml` with `exclude:` listing `AGENTS.md`, `CLAUDE.md`, `AUDIT.md`, `scripts/`, `design-system/`, `README.md`, and remove unused `images/companies/omni_logo.jpeg`. (Note: adding `.nojekyll` alone stops `.md` → `.html` compilation but still serves all raw files.)
- **Notes:** Deduplicates Track 2 #12 (part 2) and Track 3 #3. Note that once `AUDIT.md` is merged to `main`, legacy Jekyll would also publish `/AUDIT.md` and `/AUDIT.html` unless excluded!

---

### ME-08 — Missing HTTP security headers, client-side CSP / `Referrer-Policy`, and unpinned third-party stylesheet (Google Fonts)

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Live `https://arsotirchellis.github.io/me/`; `index.html:4-39, 648, 1029-1059`; `design-system/starter.html:4-29`
- **Evidence:**
  - Live `curl -sI https://arsotirchellis.github.io/me/` (`HTTP/2 200`) omits all standard security response headers:
    - No `Strict-Transport-Security` (absent even though `https_enforced: true` and `http://` redirects `301` → `https://`)
    - No `Content-Security-Policy` (only GitHub's `404` page sends one)
    - No `X-Frame-Options`
    - No `X-Content-Type-Options: nosniff`
    - No `Referrer-Policy`
    - No `Permissions-Policy`
  - `index.html` declares no `<meta http-equiv="Content-Security-Policy">` and no `<meta name="referrer">`.
  - `index.html:26-28` loads an unpinned remote CSS stylesheet from `https://fonts.googleapis.com/css2?...` without Subresource Integrity (Google Fonts serves dynamic UA-specific CSS so static SRI cannot be pinned).
- **Impact:** Reduced defense-in-depth against clickjacking/framing, MIME sniffing, future script/CSS injection regressions, and first-visit HTTP downgrade; every page visit sends visitor IP, User-Agent, and Referer to Google and trusts remote CSS.
- **Fix:**
  - Add `<meta name="referrer" content="strict-origin-when-cross-origin">` (or `no-referrer`) to `index.html` and `starter.html`.
  - Add a `<meta http-equiv="Content-Security-Policy">` policy with `'sha256-...'` hashes for the inline `<script>` blocks (after removing the inline `style=` attribute in `ME-21`), restricting `default-src 'none'`, `img-src 'self' data:`, `style-src 'unsafe-inline' https://fonts.googleapis.com`, `font-src https://fonts.gstatic.com`, `base-uri 'none'`, `form-action 'none'`.
  - Optionally self-host WOFF2 subsets of `Newsreader` and `Source Sans 3` (which also eliminates the third-party dependency and helps `ME-03`). If full HTTP response headers (`HSTS`, `frame-ancestors`, `X-Content-Type-Options`, `Permissions-Policy`) are desired, front the site with Cloudflare Pages or a CDN on a custom domain (GitHub Pages does not support custom headers on `*.github.io`).
- **Notes:** Deduplicates Track 1 #11 and Track 3 #4.

---

### ME-09 — Corporate work email (`asotirchellis@gwi.com`) and internal workspace name (`ars-workspace-gwi`) exposed in public git commit metadata

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** Git commit metadata on `origin/main` (`39f8e9a`, `c9f83a7`, `ba9d4d3`)
- **Evidence:**
  - Verified via `git log origin/main --format='%h | %ad | %an <%ae> | %s' --date=short`:
    - `ba9d4d3 | 2026-07-17 | Archontellis Rafail Sotirchellis <asotirchellis@gwi.com> | Redesign as minimal typeset document; add Typeset design system`
    - `c9f83a7 | 2026-07-17 | Archontellis Rafail Sotirchellis <asotirchellis@gwi.com> | Add frontend-design skill and commit site redesign`
    - `39f8e9a | 2023-02-10 | arsotirchellis <asotirchellis@gwi.com> | init`
  - Commit `c9f83a7`'s body explicitly names an internal/employer workspace: `mirroring the ars-workspace-gwi layout`.
  - Because `asotirchellis@gwi.com` is not linked to the `arsotirchellis` GitHub account, GitHub's commits API returns `"author": null` for those 3 commits.
- **Impact:** Exposes corporate email and internal workspace naming in a public personal repository (increasing targeted phishing / work-personal identity coupling) and breaks GitHub contributor attribution.
- **Fix:**
  - Configure a repo-local identity: `git config user.email "8223314+arsotirchellis@users.noreply.github.com"` (or personal Gmail).
  - Normalize author/committer metadata and scrub `ars-workspace-gwi` from commit messages during the history cleanup for `ME-01`.
- **Notes:** `asotirchellis@gwi.com` does not appear in `index.html` or the PDF; it is confined to git commit metadata.

---

### ME-10 — GitHub repository security features disabled (secret scanning, push protection, Dependabot) and no branch protection on `main`

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** GitHub repository configuration (`github.com/arsotirchellis/me`)
- **Evidence:**
  - Verified via `gh api repos/arsotirchellis/me`:
    - `branches/main/protection`: `HTTP 404 Branch not protected`; `rulesets`: `[]`.
    - `security_and_analysis`: `secret_scanning: disabled`, `secret_scanning_push_protection: disabled`, `secret_scanning_non_provider_patterns: disabled`, `secret_scanning_validity_checks: disabled`, `dependabot_security_updates: disabled`.
    - `dependabot/alerts`: `HTTP 403 Dependabot alerts are disabled for this repository.`
    - Commit signing: 8 of 9 commits on `origin/main` are unsigned (only GitHub's web-created `1c777d3` is verified).
    - `actions/permissions`: `allowed_actions: "all"`, `sha_pinning_required: false`.
- **Impact:** Any accidental force-push, direct push, or secret commit to `main` deploys immediately to live GitHub Pages with no automated secret-leak gate or branch-deletion guard — notable given the repository's history of an accidental bulk commit (`ME-01`).
- **Fix:**
  - Enable GitHub Secret Scanning, Push Protection, and Dependabot alerts (all free for public repositories).
  - After completing the `ME-01` history rewrite, add a `main` branch ruleset preventing force-pushes and branch deletion.
  - Enable SSH/GPG commit signing locally; if adding GitHub Actions workflows, restrict `allowed_actions` and enforce SHA pinning.
- **Notes:** Collaborators (`arsotirchellis` only), deploy keys (`[]`), and webhooks (`[]`) were verified clean.

---

### ME-11 — `scripts/generate-pdf.sh` destroys committed PDF on failure, races Chrome writes with `sleep 1` + `kill`, swallows stderr, and leaks orphan child processes

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `scripts/generate-pdf.sh:11, 15-22, 24-44`
- **Evidence:**
  ```bash
  # scripts/generate-pdf.sh:15-41
  cleanup() {
      kill "$CHROME_PID" 2>/dev/null || true
      wait "$CHROME_PID" 2>/dev/null || true
      rm -rf "$PROFILE" 2>/dev/null || true
  }
  trap cleanup EXIT

  rm -f "$OUT"

  "$CHROME" \
      --headless=new \
      --disable-gpu \
      --user-data-dir="$PROFILE" \
      --no-pdf-header-footer \
      --print-to-pdf="$OUT" \
      "file://$REPO_ROOT/index.html" \
      >/dev/null 2>&1 &
  CHROME_PID=$!

  for _ in $(seq 1 60); do
      if [[ -s "$OUT" ]]; then
          sleep 1 # let the write finish
          echo "Wrote $OUT ($(du -h "$OUT" | cut -f1))"
          exit 0
      fi
      sleep 0.5
  done
  ```
- **Impact:**
  1. **Destructive failure mode:** Line 22 deletes the committed `Archontellis-Rafail-Sotirchellis-CV.pdf` *before* checking whether `$CHROME` exists or works. Because stdout/stderr are discarded (`>/dev/null 2>&1`) and the loop never checks `kill -0 "$CHROME_PID"`, a missing or crashing Chrome binary causes a 30-second blind hang followed by a misleading timeout error while leaving `$OUT` deleted in the working tree.
  2. **Write/truncation race & false success:** As soon as `$OUT` becomes >0 bytes (`line 35`), the script sleeps a fixed 1s and exits `0`, triggering `kill "$CHROME_PID"`. Under slow I/O, Chrome can be killed mid-write, yielding a truncated/corrupt PDF with exit status `0`. Conversely, if Chrome prints an error page (`ERR_FILE_NOT_FOUND`), `[[ -s "$OUT" ]]` still succeeds silently.
  3. **Orphan processes / temp-dir leak:** `kill "$CHROME_PID"` signals only the parent PID, not Chrome's helper/renderer/crashpad child processes. If Chrome ignores `SIGTERM`, `wait "$CHROME_PID"` hangs indefinitely; if children hold `$PROFILE` open, `rm -rf "$PROFILE" 2>/dev/null || true` silently leaks temp directories.
- **Fix:**
  - Validate Chrome exists before touching `$OUT`; render to a temp file inside `$PROFILE` and atomically `mv` into `$OUT` only after validation (`pdfinfo`/`pdffonts`/trailing `%%EOF`).
  - Capture Chrome stderr to a temp log and print it on failure; check `kill -0 "$CHROME_PID"` inside the loop to fail fast.
  - Prefer Playwright/CDP `Page.printToPDF` after awaiting `document.fonts.ready` (eliminating both the `sleep 1` race and `ME-03`), or terminate Chrome's process group cleanly with a `SIGTERM` → `SIGKILL` timeout.
- **Notes:** Related lower-severity script portability/shell defects are tracked in `ME-19`.

---

### ME-12 — Unisolated theme script errors permanently hide all CV sections (`opacity: 0`)

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:506-510, 648, 1029-1059`; `design-system/starter.html:32, 126-156`
- **Evidence:**
  ```html
  <!-- index.html:648 -->
  <script>document.body.classList.add('js');</script>
  ```
  ```js
  // index.html:1031-1045 (identical in design-system/starter.html:128-142)
  document.getElementById('themeToggle').addEventListener('click', function () { ... });

  window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', function (e) { ... });

  // Reveal sections on scroll
  var reveals = document.querySelectorAll('.reveal');
  ```
- **Impact:** Line 648 synchronously adds `.js`, immediately hiding `#about`, `#skills`, `#experience`, and `#education` via `.js .reveal { opacity: 0; transform: translateY(8px); }`. In the footer `<script>`, `#themeToggle` is dereferenced without a null check (breaking any `starter.html` derivative omitting the toggle button) and `MediaQueryList.addEventListener('change', ...)` is called without feature detection (throwing `TypeError` on Safari < 14 and older embedded WebViews that only implement `.addListener`). Any uncaught exception on line 1031 or 1038 aborts the script before `IntersectionObserver` runs on line 1045, leaving **every main content section permanently invisible at `opacity: 0`**.
- **Fix:** Guard `var toggle = document.getElementById('themeToggle'); if (toggle) { ... }`, feature-detect `mq.addEventListener ? mq.addEventListener('change', ...) : mq.addListener && mq.addListener(...)`, and isolate the scroll-reveal logic in its own `try/catch` or separate `<script>` (or add `.js` only after `IntersectionObserver` is successfully constructed).
- **Notes:** Modern browsers (Safari 14+, Chrome, Firefox, Edge) on current `index.html` execute cleanly; the failure triggers on legacy WebViews/Safari < 14 or `starter.html` customizations without `#themeToggle`.

---

### ME-13 — Missing `<main>` landmark, no skip-to-content link, and skipped heading level (`h2` → `h4`)

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:650-675, 976-1000`; `design-system/starter.html:34-124`
- **Evidence:**
  - Document landmarks in `index.html`: `<header>`: 1, `<nav>`: 1, `<main>`: **0**, `<section>`: 4, `<article>`: 5, `<footer>`: 1 (same missing `<main>` in `starter.html`).
  - No skip-to-content link precedes `.nav` (keyboard users must tab through 6 navigation/toggle stops on every load to reach content).
  - Heading outline in `#education` (`index.html:977-996`) jumps directly from `<h2>Education</h2>` to `<h4>BSc Computer Science</h4>` and `<h4>High School Diploma</h4>` with no intervening `<h3>`.
- **Impact:** Violates WCAG 2.1 SC 1.3.1 (Info and Relationships), SC 2.4.1 (Bypass Blocks), and heading hierarchy guidelines. Screen-reader users cannot jump straight to primary content via landmark navigation and encounter an inconsistent heading tree in Education.
- **Fix:** Wrap the primary CV sections in `<main id="main">`, add a visually-hidden-until-focused `<a class="skip-link" href="#main">Skip to content</a>` before `.nav`, and change Education degree headings from `<h4>` to `<h3>` (sharing styles with `.role h4` via a class or `.education .role h3`). Mirror in `starter.html` and `tokens.css`.
- **Notes:** `<header class="hero">` and `<footer>` remain properly scoped inside `.container` if `<main>` wraps the `<section>` elements (or `<header>` + `<section>`s).

---

### ME-14 — Theme toggle lacks programmatic state (`aria-pressed` / dynamic `aria-label`)

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:660, 1031-1042`; `design-system/starter.html:42, 128-139`
- **Evidence:**
  ```html
  <!-- index.html:660 -->
  <button class="theme-toggle" id="themeToggle" type="button" aria-label="Toggle dark mode">
  ```
  The click handler (`index.html:1031-1035`) and `matchMedia` listener (`index.html:1038-1042`) update `document.documentElement.dataset.theme` without updating any ARIA state or label on `#themeToggle`.
- **Impact:** Violates WCAG 2.1 SC 4.1.2 (Name, Role, Value). Assistive technology announces only `"Toggle dark mode, button"` with no indication of whether dark mode is currently active or whether activation succeeded.
- **Fix:** Sync `aria-pressed="true"|"false"` (and/or update `aria-label` between `"Switch to light mode"` and `"Switch to dark mode"`) on initial page load, toggle click, and `matchMedia` `change` in both `index.html` and `starter.html`.
- **Notes:** Both inline SVGs inside the button already set `aria-hidden="true"`, so adding `aria-pressed` cleanly completes accessibility semantics.

---

### ME-15 — WCAG 2.1 AA contrast failures in light `::selection` (`4.48:1`), translucent sticky `.nav` over scrolled text (`3.96:1`), and resting inline link underlines (`1.20:1` / `1.33:1`)

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:47-52, 59-64, 99-105, 112-114, 134, 162-167`; `design-system/tokens.css:17-22, 29-34, 69-75, 82-84, 114, 142-147`
- **Evidence:** Verified directly via WCAG 2.1 relative-luminance math:
  1. **Light `::selection` on `--muted` text (FAIL AA `4.50:1`):** `--muted` `#646e7a` on `--accent-soft` `#eaeff4` = **`4.48:1`** (affects selecting muted dates, labels, tagline, interests, school lines, and footer).
  2. **Light translucent sticky `.nav` over scrolled body text (FAIL AA `4.50:1`):** `.nav` uses `background: color-mix(in srgb, var(--bg) 88%, transparent)` (`index.html:134`). Over `#1c1e21` scrolled ink, the composited background drops to `#e1e1e1`, reducing `.nav-links a` (`#646e7a`, `0.85rem` normal text) contrast to **`3.96:1`**.
  3. **Resting inline link underline indicator (FAIL WCAG 1.4.1 / 1.4.11 `3.00:1`):** `a` (`index.html:99-105`) uses `color: var(--text)` (or `var(--muted)` in `footer a`) with `text-decoration-color: var(--border)`. Contrast of `--border` against `--bg` is **`1.20:1`** in light mode (`#e6e8eb` on `#fcfcfb`) and **`1.33:1`** in dark mode (`#2a2e35` on `#14161a`). Because resting link text matches surrounding body text (`1.00:1` difference), inline links (`Source on GitHub`, `starter.html` / future Projects links) are nearly indistinguishable from plain text until hovered.
- **Fix:**
  - Darken light `--muted` slightly (e.g., `#59626e` gives `6.02:1` on `#fcfcfb`, `5.34:1` on `#eaeff4`, and `4.73:1` over `#e1e1e1`).
  - Raise `.nav` opacity from `88%` to `>= 94%`.
  - Darken resting link `text-decoration-color` to `var(--muted)` or a dedicated `--underline` token with `>= 3.0:1` contrast against `--bg`. Mirror all changes in `design-system/tokens.css` and `DESIGN.md`.
- **Notes:** Static primary/muted/accent text on `--bg` in both themes and print mode all pass AA/AAA (see "Items Checked and Clean").

---

### ME-16 — Horizontal viewport overflow at `320px` width (`.interests` `minmax(280px, 1fr)` fails WCAG 1.4.10 Reflow)

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:93-97, 311-317`
- **Evidence:**
  ```css
  /* index.html:93-97 */
  .container { max-width: 720px; margin: 0 auto; padding: 0 24px; }

  /* index.html:311-317 */
  .interests {
      list-style: none;
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
      gap: 8px 32px;
      margin-top: 4px;
  }
  ```
- **Impact:** At a `320px` CSS viewport width (WCAG 2.1 SC 1.4.10 Reflow baseline), `.container` leaves `320 - 48 = 272px` content width. The hard `280px` grid track minimum forces `8px` horizontal page overflow.
- **Fix:** Change line 314 to `grid-template-columns: repeat(auto-fit, minmax(min(280px, 100%), 1fr));`.
- **Notes:** `AGENTS.md:100` recommends checking a `~390px` mobile viewport, which explains why the `320px` overflow escaped manual checks.

---

### ME-17 — JS-disabled fallback breaks OS dark mode and renders both theme-toggle SVG icons stacked/overflowing

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:10-11, 46-66, 173-199`; `design-system/tokens.css:16-36, 153-179`
- **Evidence:**
  ```css
  /* index.html:58-66 — no @media (prefers-color-scheme: dark) fallback exists */
  :root[data-theme="dark"] { ... }

  /* index.html:196-199 / tokens.css:176-179 */
  :root[data-theme="light"] .icon-sun,
  :root[data-theme="dark"] .icon-moon {
      display: none;
  }
  ```
- **Impact:** When JavaScript is disabled or blocked, `data-theme` is never written to `<html>`:
  1. OS dark-mode users receive the light palette while `<meta name="theme-color" media="(prefers-color-scheme: dark)">` tints the browser chrome dark (`#14161a`).
  2. Neither `.icon-sun` nor `.icon-moon` matches a `display: none` rule, so **both `17px` SVGs render stacked vertically (`34px`)** inside the `32px × 32px` grid button, overflowing it while the button is inert.
- **Fix:** Add `@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) { ... } }` for CSS-only OS dark mode, and hide `.theme-toggle` when JS is absent (`body:not(.js) .theme-toggle { display: none; }`) in both `index.html` and `design-system/tokens.css`.
- **Notes:** Scroll-reveal itself degrades gracefully without JS because `.reveal` is only hidden under `.js .reveal`.

---

### ME-18 — Direct design-rule contradiction between vendored `frontend-design` skill and `AGENTS.md` / `design-system/DESIGN.md`, plus self-editing maintenance directive

- **Severity:** Medium
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `.agents/skills/frontend-design/SKILL.md:3, 13-15, 30-38, 44-53`; `.claude/skills/frontend-design/SKILL.md:3, 9-18`; `AGENTS.md:20-35`; `design-system/DESIGN.md:11-23, 128-134`
- **Evidence:**
  - `.agents/skills/frontend-design/SKILL.md` triggers on any HTML/CSS/UI edit and instructs agents to `"commit to a BOLD aesthetic direction"`, `"unexpected, characterful font choices"`, `"hover states that surprise"`, `"Asymmetry. Overlap. Diagonal flow"`, `"gradient meshes, noise textures, geometric patterns, layered transparencies, dramatic shadows, decorative borders"`, and `"Vary between ... different fonts, different aesthetics"`.
  - `AGENTS.md:20-35` and `design-system/DESIGN.md:11-23, 128-134` forbid every one of those (`"minimal, quiet, few colors"`, `"no cards, no chips, no gradients, no hover-lift effects"`, `"No new typefaces"`, `"Hover transitions ≤ 0.25s, color/background only — nothing moves"`).
  - Neither `AGENTS.md` nor `SKILL.md` establishes precedence (`AGENTS.md` never mentions `.agents/` or `.claude/`).
  - Both canonical and stub `SKILL.md` include a `## Skill Maintenance` section directing agents to edit the skill file whenever they encounter friction — risking unintended mutation of the stub or vendored Apache-2.0 skill during routine CV edits.
- **Impact:** Coding agents working on `index.html` receive directly contradictory design instructions, leading to accidental design-system regressions or unrequested edits to `.agents/` / `.claude/` skill files.
- **Fix:** Remove the generic `frontend-design` skill from this repo now that the Typeset design system is established (or explicitly document in `AGENTS.md` that `design-system/DESIGN.md` overrides `frontend-design` and drop the duplicated `## Skill Maintenance` block from `.claude/skills/frontend-design/SKILL.md`).
- **Notes:** Confirmed in both `.agents/skills/frontend-design/SKILL.md` and `.claude/skills/frontend-design/SKILL.md`.

---

## Low

### ME-19 — `scripts/generate-pdf.sh` unbound `CHROME_PID` under `set -u`, unencoded `file://` URL, and hardcoded macOS-only Chrome path

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `scripts/generate-pdf.sh:8, 10-11, 13, 15-20, 30, 32`
- **Evidence:**
  - `set -euo pipefail` (`:8`) + `trap cleanup EXIT` (`:20`), while `CHROME_PID` is not assigned until `:32`. Any failure or signal between `:20` and `:32` (e.g., `rm -f "$OUT"` failing on `:22`) crashes `cleanup()` on `:16` (`kill "$CHROME_PID"`) with `CHROME_PID: unbound variable`, skipping `rm -rf "$PROFILE"` (`:18`) and masking the original error.
  - Line 30 passes `"file://$REPO_ROOT/index.html"` unencoded; paths containing `#`, `?`, `%`, or spaces can break `file://` URL parsing.
  - Line 11 hardcodes `CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"` with no `${CHROME:-}` env override or Linux/CI (`google-chrome`/`chromium`) fallback.
- **Impact:** Fragile maintainer experience across checkout paths, CI runners, or early failures; leaks temp profile directories on early trap exit.
- **Fix:** Initialize `CHROME_PID=""` before `trap`, guard `[[ -n "${CHROME_PID:-}" ]]`, percent-encode the `file://` URI (e.g., Python `Path.as_uri()`), and allow `${CHROME:-}` override with `command -v google-chrome chromium` fallback.
- **Notes:** `bash -n scripts/generate-pdf.sh` passes syntactically; the unbound variable bug was reproduced under `set -euo pipefail`.

---

### ME-20 — Clicking `.nav-brand` (`href="#top"`) scrolls behind the sticky nav instead of `y = 0`, clipping `.eyebrow` on mobile

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:121-125, 130-147, 548-550, 651-678`; `design-system/starter.html:35-60`
- **Evidence:**
  - `.nav` is `position: sticky; top: 0` (`57px` tall in normal flow) above `<div class="container" id="top">` (`index.html:674`), which has no `scroll-margin-top` (only `section` sets `scroll-margin-top: 72px;`).
  - Clicking `<a class="nav-brand" href="#top">` aligns `<div class="container" id="top">` with viewport `y = 0`, scrolling to `scrollY = 57px` instead of `0`. On mobile (`<= 620px`, `.hero { padding: 52px 0 44px; }`), the top `5px` of `.hero .eyebrow` lands underneath the sticky nav.
- **Impact:** Mild visual clipping and broken "back to top" expectation when clicking the navbar brand link, especially on mobile.
- **Fix:** Remove `id="top"` from `<div class="container">` (per the HTML Living Standard, `href="#top"` scrolls to `y = 0` when no element has `id="top"`), or add `#top { scroll-margin-top: 72px; }`. Mirror in `starter.html`.
- **Notes:** Same markup pattern appears in `design-system/starter.html:37, 56`.

---

### ME-21 — Inline `style="margin-top: 26px;"` breaks `@media print` role spacing in Education and blocks strict `style-src` CSP

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:413-415, 631-633, 993`
- **Evidence:**
  ```html
  <!-- index.html:993 -->
  <div class="role" style="margin-top: 26px;">
  ```
  `.role+.role` already applies `margin-top: 26px;` on screen (`index.html:413-415`) and `margin-top: 16px;` in `@media print` (`index.html:631-633`).
- **Impact:** Inline style specificity `(1,0,0,0)` overrides `@media print`'s `16px` rule (leaving inconsistent vertical spacing in the PDF) and prevents adopting a strict CSP `style-src` without `'unsafe-inline'` for style attributes.
- **Fix:** Remove `style="margin-top: 26px;"` from line 993.
- **Notes:** Purely redundant on screen.

---

### ME-22 — Design system drift between `index.html`, `design-system/tokens.css`, `starter.html`, and `DESIGN.md`

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:10-11, 307-336, 385, 464-483, 598, 616-620`; `design-system/tokens.css:353, 513, 531-534`; `design-system/starter.html:4-29`; `design-system/DESIGN.md:27, 91`; `AGENTS.md:18, 47-48`
- **Evidence:**
  - `AGENTS.md:18` states: `index.html inlines these rules — changes must be mirrored both ways.`
  - `DESIGN.md:91` documents `.interests` (`Interests use an em-dash — in border color`), yet 9 selectors in `index.html` (`.about p`, `.interests`, `.interests li`, `.interests li::before`, `.interests strong`, `.project-title`, `.role .project+.project`, `.education .role h4`, `.edu-school`) are missing from `design-system/tokens.css`.
  - `@media print` differs (`index.html:616-620` includes redundant `.education .role`; `tokens.css:531-534` does not).
  - `starter.html` omits the two `<meta name="theme-color">` tags present in `index.html:10-11`.
  - Both `index.html:385, 598` and `tokens.css:353, 513` hardcode `background: #fff;`, contradicting `DESIGN.md:27` / `AGENTS.md:48` (`Never hardcode a color`). The print `body { background: #fff; }` is redundant with `body { background-color: var(--bg); }` (`--bg: #ffffff`).
- **Impact:** Reuse of `design-system/` produces pages missing documented patterns (`.interests`, `theme-color`), and undocumented divergence weakens the mirroring contract in `AGENTS.md`.
- **Fix:** Mirror `.interests` into `tokens.css`, demarcate CV-only selectors in `index.html`, remove redundant `.education .role` and print `background: #fff;`, introduce `--logo-bg` (or document the logo-chip exception explicitly), and add `theme-color` meta tags to `starter.html`.
- **Notes:** Shared core selectors between `tokens.css` and `index.html` were verified otherwise in sync.

---

### ME-23 — Shared-origin `localStorage` key `'theme'` lacks namespacing and value validation across `arsotirchellis.github.io/*`

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:34-37, 1034, 1040-1041`; `design-system/starter.html:21-24, 131, 137-138`
- **Evidence:**
  ```js
  try { stored = localStorage.getItem('theme'); } catch (e) { }
  var dark = stored ? stored === 'dark'
      : window.matchMedia('(prefers-color-scheme: dark)').matches;
  ```
- **Impact:** All GitHub Pages project sites under `https://arsotirchellis.github.io/*` share a single `localStorage` origin. Any other repo hosted under `arsotirchellis.github.io` writing `'theme'` (e.g. `'system'`, `'auto'`, `'nord'`) collides with this site — forcing light mode and permanently disabling OS `prefers-color-scheme` tracking (`if (!stored)` at `index.html:1041`).
- **Fix:** Namespace the storage key (e.g., `'me:theme'`) and treat `stored` as valid only when `stored === 'dark' || stored === 'light'`. Mirror in `starter.html`.
- **Notes:** All `localStorage` calls are already safely wrapped in `try/catch`.

---

### ME-24 — `target="_blank"` external links omit `noreferrer` (and commented Projects template omits external attributes)

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:695, 702-703, 710, 963, 1004`
- **Evidence:**
  - All 4 active external links (`GitHub`, `LinkedIn`, `X`, `Source on GitHub`) use `target="_blank" rel="noopener"` without `noreferrer`.
  - The commented-out Projects template (`index.html:963`) uses `<a href="https://github.com/arsotirchellis/repo">Source</a>` with neither `target` nor `rel`.
- **Impact:** `rel="noopener"` prevents reverse tabnabbing, but omitting `noreferrer` (paired with no `<meta name="referrer">` in `ME-08`) leaks the `Referer` URL to third-party social platforms.
- **Fix:** Upgrade external `target="_blank"` links to `rel="noopener noreferrer"` (and align the commented Projects template if those links will open in a new tab).
- **Notes:** Low privacy impact because the CV URL itself is public.

---

### ME-25 — `<meta name="theme-color">` ignores manual theme toggles; CSS progressive-enhancement gaps (`color-mix()` fallback, `prefers-reduced-motion` omits `body`)

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:10-11, 31-39, 90, 134, 517-534, 1031-1042`; `design-system/tokens.css:60, 114, 434-451`; `design-system/DESIGN.md:99`
- **Evidence:**
  1. `<meta name="theme-color">` (`index.html:10-11`) is bound statically to `media="(prefers-color-scheme: ...)"` and never updated when the user clicks `#themeToggle`, leaving mobile/Safari browser chrome mismatched against the active theme.
  2. `.nav` (`index.html:134`, `tokens.css:114`) declares only `background: color-mix(in srgb, var(--bg) 88%, transparent);` with no solid fallback — browsers without `color-mix()` (Safari < 16.2, Chrome < 111, Firefox < 113) render a completely transparent sticky header over scrolled text.
  3. `body` sets `transition: background-color .25s ease, color .25s ease;` (`index.html:90`, `tokens.css:60`), but `@media (prefers-reduced-motion: reduce)` (`index.html:517-534`, `tokens.css:434-451`) disables transitions only on `.js .reveal`, `a`, `.btn`, and `.theme-toggle` — omitting `body` and contradicting `DESIGN.md:99`.
- **Impact:** Minor visual/accessibility polish regressions in Safari/mobile chrome, older browsers, and reduced-motion environments.
- **Fix:** Update `<meta name="theme-color">` in the theme-set helper, add `background: var(--bg);` immediately before `color-mix(...)`, and add `body` to the `transition: none;` rule inside `@media (prefers-reduced-motion: reduce)` (mirrored in `tokens.css`).
- **Notes:** Grouped three small theme/CSS progressive-enhancement gaps with low standalone blast radius.

---

### ME-26 — Mobile (`<= 620px`) hides all section navigation with no alternate affordance

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:540-542`; `design-system/tokens.css:457-459`
- **Evidence:**
  ```css
  @media (max-width: 620px) {
      .nav-links {
          display: none;
      }
  ```
- **Impact:** Mobile visitors lose quick-jump links (`About`, `Skills`, `Experience`, `Education`) with no replacement menu or compact secondary row.
- **Fix:** Wrap `.nav-links` onto a compact scrollable row or add a lightweight zero-JS `<details>` menu on narrow viewports (optional if intentional minimalism is preferred, in which case document it in `DESIGN.md`).
- **Notes:** Pure UX/navigation gap; all page content remains reachable by scrolling.

---

### ME-27 — Company logo asset & rendering defects (900×900 `GWI-logo.jpg` dark-mode frame, illegible `Cycom-logo.png`, unused `omni_logo.jpeg`, missing `width`/`height`)

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:380-389, 792, 859, 917`; `images/companies/GWI-logo.jpg`, `images/companies/Cycom-logo.png`, `images/companies/microsoft_logo.jpeg`, `images/companies/omni_logo.jpeg`
- **Evidence:**
  - Verified dimensions via `sips`:
    - `GWI-logo.jpg`: `900×900` px (`17,306 B`) stuffed into a `32×32` CSS box (`26×26` inner area after `1px` border + `2px` padding), embedded at ~3,323 ppi in the PDF; its dark-navy square inside `.company-logo { background: #fff; padding: 2px; }` creates a stark white border in dark mode.
    - `Cycom-logo.png`: `251×127` px (`9,805 B`, ~2:1 aspect ratio) shrinks via `object-fit: contain` to `26×13px`, rendering the `"cycom business solutions ltd"` wordmark illegible.
    - `omni_logo.jpeg`: `100×100` px (`3,007 B`) is completely unreferenced anywhere in the repo, yet publicly published on GitHub Pages (`ME-07`).
  - None of the 3 `<img>` elements (`index.html:792, 859, 917`) specify `width="32" height="32"` attributes.
- **Impact:** Oversized image payload (especially inside the PDF), dark-mode visual artifact on GWI logo, illegible Cycom logo, and orphaned public asset.
- **Fix:** Delete `images/companies/omni_logo.jpeg`, resize `GWI-logo.jpg` to `96×96` (3x retina) or swap to crisp SVGs/icon marks, consider a square Cycom icon mark, and add `width="32" height="32"` to logo `<img>` elements.
- **Notes:** Asset case sensitivity matches Linux/GitHub Pages cleanly.

---

### ME-28 — Fragile `.claude/skills/frontend-design/` plain-text stub indirection and Windows portability of `CLAUDE.md` symlink

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `.claude/skills/frontend-design/SKILL.md:4, 7`; `.claude/skills/frontend-design/LICENSE.txt:1`; `CLAUDE.md` (git mode `120000` → `AGENTS.md`)
- **Evidence:**
  - `.claude/skills/frontend-design/SKILL.md` is a plain-text stub (`Canonical skill content: ../../../.agents/skills/frontend-design/SKILL.md`), not a symlink. Claude Code reads `SKILL.md` verbatim without automatically resolving prose pointers, and any agent resolving `../../../.agents/...` from the repo root instead of `.claude/skills/frontend-design/` escapes 3 levels above the repository. Frontmatter line 4 (`license: Complete terms in LICENSE.txt`) similarly points to a 1-line stub rather than the Apache-2.0 text.
  - Meanwhile, `CLAUDE.md` is a POSIX symlink (`120000 -> AGENTS.md`), which checks out as a literal 9-byte text file containing `AGENTS.md` on Windows hosts without `core.symlinks=true` / Developer Mode.
- **Impact:** Inconsistent agent tooling behavior across platforms and potential skill-loading failure if an agent resolves the relative stub from repo root.
- **Fix:** Replace the `CLAUDE.md` symlink with a regular file using Claude Code's `@AGENTS.md` import directive (portable across macOS/Linux/Windows), and either remove the redundant `frontend-design` skill (`ME-18`) or reference its canonical path relative to repo root.
- **Notes:** On macOS/Linux (and in Jekyll safe mode), both `CLAUDE.md` and the `../../../` relative paths resolve cleanly today.

---

### ME-29 — `AGENTS.md` and `DESIGN.md` documentation inaccuracies (stale "cards" wording, incomplete job-title checklist, typography & date-format mismatches)

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `AGENTS.md:3, 10-18, 23, 27-29, 48, 72, 84-90`; `design-system/DESIGN.md:50, 62`; `index.html:150, 236-240, 298, 861, 880, 919, 937, 955-972`
- **Evidence:**
  - Stale pre-redesign `"cards"` wording left over from commit `c9f83a7`: `AGENTS.md:72` (`"long experience cards"`) and `AGENTS.md:88` (`"fill in the cards"` for Projects), directly contradicting `AGENTS.md:23` (`"no cards"`) and `index.html:955-972` (which uses `<article class="job">`, no cards).
  - `AGENTS.md:84-85` ("Job title changes must be reflected in four places") omits Experience `<h4>` (`index.html:800`), About (`index.html:737-739`), and `AGENTS.md:3` itself (while `.tagline` does not contain the title string and meta/OG descriptions are two separate tags).
  - `AGENTS.md:27-28` omits `.nav-brand` from Newsreader usage (`index.html:150`, documented in `DESIGN.md:50`) and calls section headings `"small-caps"` whereas CSS uses `text-transform: uppercase`.
  - `AGENTS.md:90` says `"Keep dates in the Mon YYYY – Mon YYYY format used throughout"`, whereas `index.html` uses year-only ranges (`2019 – 2020`, `2017 – 2019`, `2013 – 2018`, `2013`) and condensed headers (`Jan – Oct 2015`, `Jul – Sep 2014`).
  - `AGENTS.md:10-18` omits `CLAUDE.md`, `.agents/`, and `.claude/`.
  - `DESIGN.md:62` lists `Dates / meta` as `.875rem` with `tabular-nums`, whereas `.hero-meta` (`index.html:236-240`, `tokens.css:216-220`) is `.95rem` without `tabular-nums`.
- **Impact:** Misleads future contributors or coding agents editing the CV or design system.
- **Fix:** Update `AGENTS.md` and `DESIGN.md` to match the current implementation and remove leftover `"cards"` references.
- **Notes:** Deduplicates Track 1 #19 and Track 2 #11.

---

### ME-30 — Repository governance and SEO/crawl gaps: deleted `LICENSE`, missing `README.md`, minimal `.gitignore`, unconfigured repo metadata, and missing `canonical`/`robots.txt`/`sitemap.xml`/`favicon.ico`/`404.html`

- **Severity:** Low
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `.gitignore:1`; `index.html:13-18`; repo root; GitHub repository metadata; live `https://arsotirchellis.github.io/me/`
- **Evidence:**
  - Apache-2.0 `LICENSE` from `1c777d3` (`11,357 B`) was deleted in `3a315ce`; GitHub reports `license: null` (All Rights Reserved), while `.agents/skills/frontend-design/LICENSE.txt` still contains Apache-2.0 — creating licensing ambiguity for `design-system/`.
  - No `README.md`; GitHub repo `description`, `homepageUrl`, and `topics` are empty; unused `has_wiki` and `has_projects` remain enabled.
  - `.gitignore` contains only `.DS_Store` (`10 B`), leaving local agent/editor files (`.claude/settings.local.json`, `CLAUDE.local.md`, `._*`, `.vscode/`, `.idea/`, `.env*`) unignored in a public repo.
  - `index.html:13-18` lacks `<link rel="canonical">`, `twitter:card`, and `og:image`. Live GitHub Pages returns `HTTP 404` for `/robots.txt`, `/sitemap.xml`, and `/favicon.ico` (9,379 B GitHub generic 404 page; `custom_404: false`).
- **Impact:** Unclear reuse license for the Typeset design system, risk of committing local agent config to a public repo, unpolished GitHub landing page, suboptimal link-preview cards, and unnecessary 404s for standard crawler/favicon requests.
- **Fix:** Add `README.md` and explicit licensing (e.g., MIT/Apache-2.0 for code/design-system with copyright reserved on personal CV text), expand `.gitignore`, populate GitHub repo `description` + `homepage`, disable unused wiki/projects, add `<link rel="canonical" href="https://arsotirchellis.github.io/me/" />`, and include `robots.txt` + `sitemap.xml` (and optional `404.html` / `favicon.ico`) in the deployed Pages artifact.
- **Notes:** Deduplicates Track 1 #18, Track 2 #12 (part 1), and Track 3 #7.

---

## Info

### ME-31 — Adobe Photoshop CS6 / ImageReady XMP and `tEXt` metadata retained in `images/companies/Cycom-logo.png`

- **Severity:** Info
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `images/companies/Cycom-logo.png`
- **Evidence:** Contains a PNG `tEXt` chunk (`Software: Adobe ImageReady`, `25 B`) and an `iTXt` XMP packet (`804 B`: `xmp:CreatorTool="Adobe Photoshop CS6 (Macintosh)"`, `xmpMM:InstanceID`/`DocumentID`/`DerivedFrom` UUIDs) — ~`8.5%` of the `9,805 B` file. No GPS, camera EXIF, or personal author names are present.
- **Impact:** Minor unnecessary payload overhead and legacy tool fingerprinting; no PII or security risk.
- **Fix:** Strip metadata chunks (`oxipng --strip safe` or `pngcrush -rem alla`).
- **Notes:** Verified the other 3 logos (`GWI-logo.jpg`, `microsoft_logo.jpeg`, `omni_logo.jpeg`) contain zero EXIF/XMP/IPTC metadata.

---

### ME-32 — Minor CV copy, screen-reader verbosity, commented placeholder URL, and local repo hygiene notes

- **Severity:** Info
- **Status:** New
- **Last checked:** 2026-12-09
- **Checked with:** Gemini 4 Neon (XHigh)
- **Files:** `index.html:684, 695-717, 733, 792, 859, 917, 944, 963, 997, 1018`; local git state
- **Evidence:**
  - **Voice mismatch (`index.html:944`):** `"Gained my first experiences in agile delivery and collaboration."` is the only first-person singular pronoun (`"my"`) in the CV (About is third-person; all other Experience bullets are telegraphic).
  - **Redundant logo `alt` (`index.html:792, 859, 917`):** `alt="GWI logo"` immediately before `<h3>GWI</h3>` causes screen readers to announce the company name twice (`alt=""` is standard for decorative logos adjacent to visible text).
  - **Unannounced new-tab links (`index.html:695, 702, 710, 1004`):** `target="_blank"` anchors do not indicate `(opens in new tab)` to assistive tech.
  - **Commented placeholder URL (`index.html:963`):** `https://github.com/arsotirchellis/repo` (returns `404`) ships inside the HTML comment for the future Projects section in production bytes.
  - **Public CV PII awareness (`index.html:684, 717, 733, 997, 1018`):** Plaintext `arsotirchellis@gmail.com` (HTML + JSON-LD), birth year (`1995`), dual citizenship, and high school + graduation month/year are public (typical for a CV; noted for awareness).
  - **Local git branch lag:** Local `refs/heads/main` (`bf49a6f`) is 2 commits behind `origin/main` (`ba9d4d3`) with 1 stash preserving a modified `.DS_Store`.
- **Impact:** Cosmetic polish and awareness items only.
- **Fix:** Optionally rephrase line 944 to telegraphic voice, set `alt=""` on company logos, remove placeholder comments before shipping if undesired, and fast-forward local `main` (`git checkout main && git merge --ff-only origin/main`) once ready.
- **Notes:** Deduplicates Track 1 #22 and Track 3 #8 (non-PDF items).

---

## Items Checked and Clean

- **No secrets or credentials in git history:** Scanned all 36 text blobs across all 9 commits on `origin/main` and all commit messages — zero API keys, private keys, tokens, passwords, JWTs, or webhook URLs found.
- **No unintended owner PII in CV history:** Audited all 7 owner CV versions of `index.html` (`3a315ce`–`ba9d4d3`) and both committed PDFs (`c9f83a7`, `ba9d4d3`) — no personal phone number or home street address of the owner was ever committed.
- **No XSS or client-side injection sinks:** Zero `innerHTML`, `outerHTML`, `document.write`, `eval`, `new Function`, URL-parameter DOM writes, or inline `on*` event handlers in `index.html` or `design-system/starter.html`. `localStorage.getItem('theme')` is strictly compared (`=== 'dark'`).
- **`localStorage` exception safety:** All 3 `localStorage` accesses in both `index.html` and `starter.html` are wrapped in `try/catch`.
- **Reverse tabnabbing mitigated:** All 4 active `target="_blank"` anchors in `index.html` include `rel="noopener"`.
- **No third-party JavaScript on live site:** Zero external scripts loaded (historical `html2pdf.js` CDN and vendored jQuery/Lity are gone); Google Fonts is the sole external runtime request.
- **JSON-LD & Schema.org validity:** `index.html:1010-1027` parses as valid JSON and follows Schema.org `Person` / `Organization` / `PostalAddress` / `CollegeOrUniversity` types; `sameAs` links match hero links.
- **PDF structural integrity, link safety & content parity:** `Archontellis-Rafail-Sotirchellis-CV.pdf` has valid `%PDF-1.4` header, intact xref/EOF, `Tagged: yes`, unencrypted, zero JS/Launch/OpenAction objects, zero leaked local filesystem paths (`/Users/...`, `file://`), all 4 `/Annot /Link` URIs valid, all `.reveal` sections visible at opacity `1`, and 100% text parity with `index.html` (`ba9d4d3`).
- **Live deployment parity & HTTPS enforcement:** Live `https://arsotirchellis.github.io/me/` matches `origin/main` (`ba9d4d3`) byte-for-byte for `index.html` (`38,092 B`) and `Archontellis-Rafail-Sotirchellis-CV.pdf` (`432,383 B`); `http://` redirects `301` → `https://`, `https_enforced: true`, and dotfiles (`/.agents/...`, `/.claude/...`, `/.gitignore`) and directory indexes return `404`.
- **Active external links resolve:** `github.com/arsotirchellis`, `github.com/arsotirchellis/me`, `x.com/asotirchellis`, Google Fonts CSS, and `linkedin.com/in/arsotirchellis` (browser UA) all resolve; zero broken asset paths or case-sensitivity mismatches.
- **Core static WCAG 2.1 contrast ratios pass AA/AAA:** Light (`--text`/`--bg` `16.27:1`, `--muted`/`--bg` `5.05:1`, `--accent`/`--bg` `6.96:1`), Dark (`--text`/`--bg` `14.75:1`, `--muted`/`--bg` `7.08:1`, `--accent`/`--bg` `8.20:1`, `--muted`/`--accent-soft` `5.68:1`), Print (`--text`/`--bg` `16.71:1`, `--muted`/`--bg` `6.66:1`, `--accent`/`--bg` `9.47:1`).
- **HTML validity, SVG accessibility & CV chronology:** Balanced tags, zero duplicate IDs, all inline SVGs set `aria-hidden="true"`, `Associate Director of Engineering` at `GWI` is consistent across `<title>`, meta/OG, hero, Experience, and JSON-LD, and all company date spans align with underlying role ranges.
- **Zero populated GPS coordinates in deleted historical JPEGs:** Checked all 95 JPEGs from `39f8e9a`; 26 contain empty/version-only GPS IFDs and 0 contain lat/lon coordinates.
- **GitHub access controls:** Only `arsotirchellis` (`admin`) in collaborators; deploy keys, webhooks, tags, and releases are all empty.
