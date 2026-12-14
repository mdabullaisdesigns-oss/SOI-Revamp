#!/usr/bin/env python3
"""Copy what the iPhone and iPad app ships with from the website build into ios_app/SOI/Content/.

    python3 site/build_site.py        # makes dist/ (with dist/assets/issue/<slug>.json)
    python3 ios_app/tool/sync_content.py

Nothing copied here is kept in git (ios_app/.gitignore). The layout matches the Flutter app's assets, so both
apps read the same paths: content/issues.json, content/issue/<slug>.json, covers/<slug>.webp, photos/n/…
Cita Pro (site/fonts) goes into SOI/Resources/Fonts beside Plus Jakarta Sans. Run it again whenever the
website build changes.
"""
import os
import shutil
import sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(APP)
DIST = os.path.join(ROOT, sys.argv[sys.argv.index("--dist") + 1] if "--dist" in sys.argv else "dist")
OUT = os.path.join(APP, "SOI", "Content")
FONTS = os.path.join(APP, "SOI", "Resources", "Fonts")


def copy(src_dir, dst_dir, keep=lambda n: True, base=OUT):
    src_dir, dst_dir = os.path.join(ROOT, src_dir), os.path.join(base, dst_dir)
    if not os.path.isdir(src_dir):
        sys.exit(f"missing {src_dir}: build the website first (python3 site/build_site.py)")
    os.makedirs(dst_dir, exist_ok=True)
    n = 0
    for name in sorted(os.listdir(src_dir)):
        p = os.path.join(src_dir, name)
        if os.path.isfile(p) and keep(name):
            shutil.copy2(p, os.path.join(dst_dir, name))
            n += 1
    return n


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    d = os.path.relpath(DIST, ROOT)
    counts = {
        "data": copy(d, "content", lambda n: n == "issues.json"),
        "assets": copy(os.path.join(d, "assets"), "content", lambda n: n in ("articles.json", "quotes.json", "quran.json")),
        "issues": copy(os.path.join(d, "assets", "issue"), "content/issue", lambda n: n.endswith(".json")),
        "issue pictures": copy(os.path.join(d, "assets", "issue", "img"), "content/issue/img"),
        "covers": copy(os.path.join(d, "assets", "covers"), "covers", lambda n: n.endswith(".webp") and "@" not in n),
        "photos": copy(os.path.join(d, "assets", "photos"), "photos", lambda n: n.endswith(".webp")),
        "nature photos": copy(os.path.join(d, "assets", "photos", "n"), "photos/n", lambda n: n.endswith(".webp")),
        "video posters": copy(os.path.join(d, "assets", "photos", "video"), "photos/video"),
        "cita pro": copy(os.path.join("site", "fonts"), "", lambda n: n.startswith("CitaPro-") and n.endswith(".otf"), base=FONTS),
    }
    print("app content:", ", ".join(f"{v} {k}" for k, v in counts.items()))


if __name__ == "__main__":
    main()
