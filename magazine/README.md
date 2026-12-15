# SOI print magazine kit

Builds the three files each issue needs, in the same format as the issues before it:

| File | Size | Made by |
|---|---|---|
| `BW_SOI_<MON>_<YY>_Print_file.pdf` (inside pages, B/W) | A5 148×210 mm + 6.35 mm (18 pt) bleed, TrimBox set, no crop marks; page count a multiple of 4 | `kit/content.py` → `kit/build.py` + `kit/mag.css` → `kit/render.py` (Chromium + PyMuPDF), then Ghostscript to grey |
| `4_pages_colour_file_SOI_<MON>_<YY>.pdf` (cover wrap) | 2 spreads of 875.06×631.27 pt: back+front, then the fixed inside covers | `kit/cover.html` shot at 400 dpi by `kit/shot.py`; page 2 is copied from the previous colour file |
| `Announcement_SOI_<MON>_<YY>.pdf` | 360×504 pt | `kit/make_ann.py "<Months>" <issue link> out.pdf` (edits the previous announcement: month line, QR, both links) |

The scripts use absolute paths from the first run (`/home/claude/mag/...`). Change them to your work folder first.
The PDFs, photos and the Word files are not stored here: media lives in R2. The `soi-print-photos` workflow fetches full-size photos.

Steps for a new issue: see the Project doc `claude/SOI-Magazine-Duet-Brief.md`.
