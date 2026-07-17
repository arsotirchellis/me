# Design system — "Typeset"

The visual language of arsotirchellis.github.io/me. A page set like a finely
typeset document, not a web app: **minimal, quiet, few colors, pleasant to
read**. This file is the canonical spec; `tokens.css` is the drop-in
implementation; `starter.html` is a blank page already wired up.

> `index.html` stays self-contained by design — it *inlines* these rules
> rather than linking `tokens.css`. When you change one, mirror the other.

## Principles

1. **Typography carries the page.** Hierarchy comes from type — face, size,
   weight, case — never from boxes, backgrounds, or borders around content.
2. **One accent, spent sparingly.** The slate accent appears only in the
   eyebrow, link hovers, and focus rings. If a new element "needs" color,
   it probably needs better type instead.
3. **Hairlines and whitespace separate; nothing contains.** No cards, chips,
   pills, gradients, shadows, or hover-lift effects.
4. **Both themes, equal care.** Light is paper-and-ink; dark is soft
   near-black, never pure black, with a lifted accent for contrast.
5. **Content is the only image.** Company logos are the sole non-token color
   on the page, kept small (32px) on white chips.

## Color

Never hardcode a color in components — always go through the tokens.

| Token | Light | Dark | Print | Role |
| --- | --- | --- | --- | --- |
| `--bg` | `#fcfcfb` | `#14161a` | `#ffffff` | Page ground (paper) |
| `--text` | `#1c1e21` | `#e6e8eb` | `#1c1e21` | Ink — body, headings |
| `--muted` | `#646e7a` | `#99a3af` | `#555d68` | Dates, labels, secondary text |
| `--border` | `#e6e8eb` | `#2a2e35` | `#d9dde3` | Hairlines only (1px) |
| `--accent` | `#3a5a7d` | `#8fb2d6` | `#2c4864` | Eyebrow, link hover, focus |
| `--accent-soft` | `#eaeff4` | `#212a34` | `#eaeff4` | Text selection |

The neutrals carry a slight blue bias toward the accent — that's deliberate;
don't swap in pure greys.

## Typography

Two faces, loaded from Google Fonts:

```
https://fonts.googleapis.com/css2?family=Newsreader:ital,wght@0,400;0,500;0,600;1,400;1,500&family=Source+Sans+3:wght@400;500;600&display=swap
```

- `--serif`: **Newsreader** (fallback Georgia) — the display voice. Used
  *only* for: the name, the italic tagline, company names, the nav brand.
- `--sans`: **Source Sans 3** (fallback system) — everything else.

| Role | Spec |
| --- | --- |
| Display name | serif 600, `clamp(2.2rem, 6vw, 3.2rem)`, ls `-.015em`, lh 1.12, `text-wrap: balance` |
| Tagline | serif italic 400, 1.2rem, muted |
| Company (h3) | serif 500, 1.3rem, ls `-.01em` |
| Role title (h4) | sans 600, 1.02rem |
| Body | sans 400, 17px, lh 1.7 |
| Section label (h2) / eyebrow | sans 600, .78rem, uppercase, ls `.14em`; muted (sections) or accent (eyebrow) |
| Micro label (dt) | sans 600, .72rem, uppercase, ls `.1em`, muted |
| Dates / meta | sans 400, .875rem, muted, `font-variant-numeric: tabular-nums` |
| Secondary lists | .95rem |

## Layout

- Single reading column: `max-width: 720px`, `padding: 0 24px`, centered.
- Sections: `border-top: 1px solid var(--border)`, `padding: 40px 0 48px`,
  `scroll-margin-top: 72px`. The hairline *above* each section is the only
  section decoration.
- **Hanging-date grid** (the signature pattern): `grid-template-columns:
  168px 1fr; gap: 20px` — muted tabular dates left, content right. Used by
  experience roles, education, and the skills `<dl>`. Collapses to one column
  under 620px (dates stack above content).
- Vertical rhythm: 44px between companies, 26px between roles, 6px between
  list items.

## Components

- **Nav** — sticky, `backdrop-filter: blur(10px)` over 88% bg, hairline
  bottom. Brand in serif; links small muted sans; theme toggle is a bare icon
  button.
- **Button** (`.btn`) — the only button. 1px outline in `--text`, 6px radius,
  sans 600 .9rem; hover inverts (ink fill, paper text). One per view is the
  intended dose.
- **Links** — ink underlined with a hairline-colored underline
  (`text-underline-offset: 3px`); hover turns text + underline accent.
  Contact links (`.contact-link`) are muted with a 15px inline SVG icon,
  hover accent, no underline.
- **List markers** — no native bullets in roles: `·` (muted) for first level,
  `–` (border color) for nested. Interests use an em-dash `—` in border color.
- **Icons** — inline SVG only, `currentColor`, 14–17px. No icon fonts.

## Motion

- Scroll-reveal: `.reveal` starts `opacity: 0; translateY(8px)`, transitions
  0.5s ease to `.in` via IntersectionObserver. Subtle is the point.
- Hover transitions ≤ 0.25s, color/background only — nothing moves.
- Everything gated behind `prefers-reduced-motion: reduce`.

## Theming mechanics

Inline in `<head>`, before any paint (prevents flash):

```html
<script>
(function () {
    var stored = null;
    try { stored = localStorage.getItem('theme'); } catch (e) { }
    var dark = stored ? stored === 'dark'
        : window.matchMedia('(prefers-color-scheme: dark)').matches;
    document.documentElement.dataset.theme = dark ? 'dark' : 'light';
})();
</script>
```

The toggle writes `localStorage.theme`; a `change` listener on
`prefers-color-scheme` keeps following the OS until the user chooses.
`color-scheme` is set per theme so form controls and scrollbars match.

## Print

The committed CV PDF renders from `@media print` (see
`../scripts/generate-pdf.sh`): A4, `margin: 14mm 16mm`, 12.5px body, light
tokens forced for both themes, nav/button/footer hidden, `break-inside:
avoid` on roles so entries never split across pages.

## Don'ts

- No cards, chips, pills, badges, gradients, or box shadows.
- No second accent color; semantic color doesn't exist here.
- No new typefaces; no serif for body copy.
- No decorative animation; no parallax.
- Don't put `--accent` on large surfaces — it's a garnish, not a ground.
