# Archontellis Rafail Sotirchellis

Personal CV and portfolio website.

**Live site:** https://arsotirchellis.github.io/me/

## Overview

- Single self-contained static page (`index.html`) deployed via GitHub Actions to GitHub Pages (allowlisted static bundle only).
- Downloadable PDF CV (`Archontellis-Rafail-Sotirchellis-CV.pdf`), generated from the page's `@media print` styles via `./scripts/generate-pdf.sh` (headless Chrome over CDP with embedded CID TrueType fonts).
- Typeset design system specification, tokens, and starter template in `design-system/`.

## Local preview & PDF generation

```bash
python3 -m http.server 8123        # open http://127.0.0.1:8123/
./scripts/generate-pdf.sh          # regenerate Archontellis-Rafail-Sotirchellis-CV.pdf
```

## License

Code, scripts, and the Typeset design system are released under the [MIT License](LICENSE). Personal CV text and third-party company logos remain the property of their respective owners.
